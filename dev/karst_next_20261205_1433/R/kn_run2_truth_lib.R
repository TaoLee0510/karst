# kn_run2_truth_lib.R -- the truth object of a two-time-point data set (D1 9.1; design/RECORD_SPEC.md section 3), the
# node table with its event partners (D1 3.0), and the per-data-set large-edge counts (D3 finding F10). Step RUN-2.
#
# Pure functions on objects already read; the caller (R/kn_run2_truth.R) reads the data set and the population through
# the split guard. Needs, loaded by the caller: the landscape evaluator (rv_landscape_parts, rv_grf_style; from
# landscape/code/sim via R/kn_task_common.R) and R/kn_measures.R (km_seed, km_group_of, km_component_class,
# km_check_truth, km_edge_truth).
#
# Copied (originals not edited; sha256 on 2026-12-12):
#   [T1] benchmark/benchmark_rc/Code/rc/own/benchmark/sparse_two_timepoint/score.R
#        eb0fd8873a398a254138539a6c3144d2cdbb96f0faa25e53fe915b360a2b86d4: stt_one_step_neighbours, stt_scoring_nodes
#        (renamed kn_run2_stt_*; bodies unchanged except the helper names)
#   [T2] benchmark/benchmark_rc/Code/rc/own/benchmark/sparse_two_timepoint/landscape.R
#        dcf09ee7151e55fa57cf7c7ecd08db9871e521dc1dbec466ec6c2ef94a4faf65: stt_parse_karyotypes, stt_format_karyotypes
#   [T3] the generator caps of R/kn_qualify.R (KNQ$caps) and the true-rate formula of R/kn_population_task.R (rate_of)

kn_run2_stt_parse_karyotypes <- function(labels) {
  parts <- strsplit(as.character(labels), ".", fixed = TRUE)
  n_chr <- lengths(parts)
  if (length(unique(n_chr)) != 1L) stop("Karyotype labels have inconsistent dimensions.", call. = FALSE)
  matrix(as.numeric(unlist(parts, use.names = FALSE)), ncol = n_chr[[1L]], byrow = TRUE,
         dimnames = list(as.character(labels), NULL))
}
kn_run2_stt_format_karyotypes <- function(karyotypes) {
  karyotypes <- as.matrix(karyotypes)
  do.call(paste, c(as.data.frame(karyotypes), sep = "."))
}
kn_run2_stt_one_step_neighbours <- function(karyotypes, min_cn, max_cn) {
  karyotypes <- as.matrix(karyotypes)
  n_chr <- ncol(karyotypes)
  out <- vector("list", 2L * n_chr)
  for (chr in seq_len(n_chr)) {
    for (direction in c(-1, 1)) {
      moved <- karyotypes
      moved[, chr] <- moved[, chr] + direction
      keep <- moved[, chr] >= min_cn & moved[, chr] <= max_cn
      out[[2L * (chr - 1L) + (direction + 3L) / 2L]] <- moved[keep, , drop = FALSE]
    }
  }
  out <- do.call(rbind, out)
  out[!duplicated(kn_run2_stt_format_karyotypes(out)), , drop = FALSE]
}
kn_run2_stt_scoring_nodes <- function(counts, min_cn = 1L, max_cn = 8L, d1_cap = 2000L, d2_cap = 2000L, seed = 1L) {
  counts <- as.matrix(counts)
  observed <- rownames(counts)[rowSums(counts) > 0]
  d0 <- kn_run2_stt_parse_karyotypes(observed)
  shell1 <- kn_run2_stt_one_step_neighbours(d0, min_cn, max_cn)
  labels1 <- setdiff(kn_run2_stt_format_karyotypes(shell1), observed)
  d1 <- kn_run2_stt_parse_karyotypes(labels1)
  shell2 <- kn_run2_stt_one_step_neighbours(d1, min_cn, max_cn)
  labels2 <- setdiff(kn_run2_stt_format_karyotypes(shell2), c(observed, labels1))
  shell_sizes <- c(d1 = length(labels1), d2 = length(labels2))
  old_seed <- if (exists(".Random.seed", envir = .GlobalEnv)) get(".Random.seed", envir = .GlobalEnv) else NULL
  set.seed(seed)
  subsample <- function(labels, cap) {
    if (length(labels) <= cap) return(labels)
    labels <- sort(labels)
    labels[sort(sample.int(length(labels), cap))]
  }
  labels1 <- subsample(labels1, d1_cap)
  labels2 <- subsample(labels2, d2_cap)
  if (is.null(old_seed)) rm(".Random.seed", envir = .GlobalEnv) else assign(".Random.seed", old_seed, envir = .GlobalEnv)
  nodes <- data.frame(
    karyotype = c(observed, labels1, labels2),
    distance = rep(0:2, c(length(observed), length(labels1), length(labels2))),
    stringsAsFactors = FALSE
  )
  nodes$count_t0 <- 0
  nodes$count_t1 <- 0
  nodes$count_t0[seq_along(observed)] <- counts[observed, 1L]
  nodes$count_t1[seq_along(observed)] <- counts[observed, 2L]
  attr(nodes, "shell_sizes") <- shell_sizes
  nodes
}

KR2T <- list(
  caps = list(abm_karst = c(1L, 8L), abm_alfak = c(1L, .Machine$integer.max)),   # [T3] DEFINITION 7
  dt = 0.1, n_chr = 22L, cn_lo = 1L, cn_hi = 8L, d_cap = 2000L, share_R = 0.01,   # DEFINITION 7, 9.0, 9.7
  min_large = 5L                                                                  # D1 6: an edge statistic needs 5 edges
)

# The mixture that carries the gate and the components: the landscape itself, or a driver layer's background.
kn_run2_gated <- function(landscape) if (identical(landscape$family, "V")) landscape$background else landscape
kn_run2_softmax <- function(landscape) { g <- kn_run2_gated(landscape); identical(g$family, "M") && identical(g$gate, "softmax") }

# The landscape's own copy-number rule per chromosome (a driver layer keeps its background's, DEFINITION 7).
kn_run2_rule <- function(landscape, n_chr = KR2T$n_chr) {
  pick <- function(x, a) if (length(x[[a]])) as.integer(x[[a]]) else NULL
  lo <- pick(landscape, "min_cn"); hi <- pick(landscape, "max_cn")
  if (identical(landscape$family, "V")) { if (is.null(lo)) lo <- pick(landscape$background, "min_cn"); if (is.null(hi)) hi <- pick(landscape$background, "max_cn") }
  list(lo = if (is.null(lo)) rep(NA_integer_, n_chr) else lo, hi = if (is.null(hi)) rep(NA_integer_, n_chr) else hi)
}
# Bounds of DEFINITION 9.0: lo_c = max(1, min_cn_c), hi_c = min(8, max_cn_c).
kn_run2_bounds <- function(landscape, n_chr = KR2T$n_chr) {
  r <- kn_run2_rule(landscape, n_chr)
  list(lo = as.integer(pmax(KR2T$cn_lo, r$lo, na.rm = TRUE)), hi = as.integer(pmin(KR2T$cn_hi, r$hi, na.rm = TRUE)))
}
# Viable for its generator: the simulator's caps and the landscape's rule (DEFINITION 7).
kn_run2_viable <- function(K, landscape, generator) {
  cap <- KR2T$caps[[generator]]; r <- kn_run2_rule(landscape, ncol(K))
  rlo <- ifelse(is.na(r$lo), -.Machine$integer.max, r$lo); rhi <- ifelse(is.na(r$hi), .Machine$integer.max, r$hi)
  n <- nrow(K)
  rowSums(K < cap[1L] | K > cap[2L]) == 0L &
    rowSums(K < matrix(rlo, n, ncol(K), byrow = TRUE) | K > matrix(rhi, n, ncol(K), byrow = TRUE)) == 0L
}
# True rate per day (DEFINITION 7; the formula of R/kn_population_task.R): NA when f <= 0 or not finite.
kn_run2_true_rate <- function(f, generator, beta) {
  b <- if (generator == "abm_alfak") 1 - beta else 1
  ifelse(is.finite(f) & f > 0, log(1 + KR2T$dt * f * b) / KR2T$dt, NA_real_)
}
# Ruggedness of each component of the gated mixture (D1 5.1): GRF component 1 / wavelength, other families the index.
kn_run2_component_class <- function(landscape) {
  if (!kn_run2_softmax(landscape)) return(NULL)
  g <- kn_run2_gated(landscape)
  J <- as.integer(g$J)
  if (length(g$wavelengths) == J) return(km_component_class(1 / g$wavelengths))
  sp <- as.character(g$comp_specs)
  if (length(sp) == J && all(startsWith(sp, "G:"))) return(km_component_class(1 / as.numeric(sub("^G:", "", sp))))
  km_component_class(seq_len(J))
}

# Event partners (D1 3.0, M-D only): every one-step neighbour k' of an observed karyotype k inside the bounds whose
# driver multiplier differs from k's and that is not already a benchmark node. Returns labels.
kn_run2_partners <- function(observed, landscape, style, benchmark) {
  if (!identical(landscape$family, "V") || !length(observed)) return(character(0))
  b <- kn_run2_bounds(landscape)
  K <- kn_run2_stt_parse_karyotypes(observed)
  mk <- rv_landscape_parts(landscape, K, style)$multiplier
  out <- character(0)
  for (chr in seq_len(ncol(K))) for (d in c(-1L, 1L)) {
    M <- K; M[, chr] <- M[, chr] + d
    keep <- M[, chr] >= b$lo[chr] & M[, chr] <= b$hi[chr]
    if (!any(keep)) next
    mm <- rv_landscape_parts(landscape, M[keep, , drop = FALSE], style)$multiplier
    hit <- mm != mk[keep]
    if (any(hit)) out <- c(out, kn_run2_stt_format_karyotypes(M[keep, , drop = FALSE][hit, , drop = FALSE]))
  }
  setdiff(unique(out), benchmark)
}

# patches_crossed (DEFINITION 9.7): distinct dominant components over the karyotypes that hold at least 1% of the cells
# on a record day up to the last training day, inside the bounds; NA without a softmax gate or with no such karyotype.
kn_run2_patches_crossed <- function(pop, landscape, style, last_day) {
  if (!kn_run2_softmax(landscape)) return(NA_integer_)
  days <- suppressWarnings(as.numeric(names(pop$snapshots)))
  R <- character(0)
  for (i in which(is.finite(days) & days <= last_day)) {
    s <- pop$snapshots[[i]]
    if (!length(s) || sum(s) <= 0) next
    R <- union(R, names(s)[s / sum(s) >= KR2T$share_R])
  }
  if (!length(R)) return(NA_integer_)
  K <- kn_run2_stt_parse_karyotypes(R); b <- kn_run2_bounds(landscape)
  inside <- rowSums(K < matrix(b$lo, nrow(K), ncol(K), byrow = TRUE) | K > matrix(b$hi, nrow(K), ncol(K), byrow = TRUE)) == 0L
  if (!any(inside)) return(NA_integer_)
  length(unique(rv_landscape_parts(landscape, K[inside, , drop = FALSE], style)$dominant))
}

# The truth object (D1 9.1 with the names of design/RECORD_SPEC.md 3). ds: the data set (R/kn_dataset_task.R output);
# pop: its population (R/kn_population_task.R output); row: the task row. Two time points only.
kn_run2_truth_object <- function(ds, pop, row) {
  if (is.null(ds$counts) || ncol(ds$counts) != 2L) stop("a truth object needs a two-time-point data set with counts", call. = FALSE)
  landscape <- pop$landscape; gen <- row$generator; style <- rv_grf_style(gen)
  beta <- as.numeric(pop$row$beta)
  nodes <- kn_run2_stt_scoring_nodes(ds$counts, KR2T$cn_lo, KR2T$cn_hi, KR2T$d_cap, KR2T$d_cap, seed = km_seed(paste0("nodes|", row$dataset_id)))
  shell <- attr(nodes, "shell_sizes")
  nodes$in_benchmark <- TRUE; nodes$partner <- FALSE
  pt <- kn_run2_partners(nodes$karyotype[nodes$distance == 0L], landscape, style, nodes$karyotype)
  if (length(pt)) nodes <- rbind(nodes, data.frame(karyotype = pt, distance = 1L, count_t0 = 0, count_t1 = 0, in_benchmark = FALSE, partner = TRUE, stringsAsFactors = FALSE))
  K <- kn_run2_stt_parse_karyotypes(nodes$karyotype)
  storage.mode(K) <- "integer"
  parts <- rv_landscape_parts(landscape, K, style)
  viable <- kn_run2_viable(K, landscape, gen)
  nodes$fitness <- ifelse(viable, parts$fitness, NA_real_)
  nodes$rate <- kn_run2_true_rate(nodes$fitness, gen, beta)
  nodes$multiplier <- as.numeric(parts$multiplier)
  nodes$dominant <- if (kn_run2_softmax(landscape)) as.integer(parts$dominant) else NA_integer_
  nodes$distance <- as.integer(nodes$distance)
  rownames(nodes) <- NULL
  last_day <- max(ds$days)
  truth <- list(dataset_id = row$dataset_id, population_id = row$population_id, base_id = row$base_seed, base_seed = row$base_seed,
                condition_id = row$condition_id, set = row$set, rate_level = row$rate_id, rate_id = row$rate_id, generator = gen,
                design_id = row$design_id, split = row$split, beta_own = beta, group = km_group_of(row$condition_id),
                truth_valid = isTRUE(ds$scored_fit), truth_valid_scope = "data set (DESIGN 11 consequence 3: scored_fit); cell labels of consequence 4 in run2_truth_cells.tsv",
                scored_fit = isTRUE(ds$scored_fit), first_invalid_day = ds$first_invalid_day,
                component_class = kn_run2_component_class(landscape),
                patches_crossed = kn_run2_patches_crossed(pop, landscape, style, last_day), last_training_day = last_day,
                nodes = nodes, shell_sizes = shell, n_partners = length(pt), node_seed_key = paste0("nodes|", row$dataset_id))
  km_check_truth(truth)
  truth$summary <- kn_run2_truth_summary(truth)
  truth
}

# Per data set: theta, edges, large edges in the three sets of D1 3.2 (all, obs, unobs) and event edges, and whether each
# set reaches D1's 5 edges (F10). Large edges count where dr is finite.
kn_run2_truth_summary <- function(truth) {
  e <- km_edge_truth(truth)
  lg <- !is.na(e$large) & e$large
  data.frame(theta = attr(e, "theta"), n_edges = nrow(e), n_edges_nonpositive = attr(e, "n_edges_nonpositive"),
             n_large_all = sum(lg), n_large_obs = sum(lg & e$both_observed), n_large_unobs = sum(lg & e$n_observed == 1L),
             n_event = sum(e$event, na.rm = TRUE), n_large_partner = sum(lg & !e$base),
             ok_all = sum(lg) >= KR2T$min_large, ok_obs = sum(lg & e$both_observed) >= KR2T$min_large,
             ok_unobs = sum(lg & e$n_observed == 1L) >= KR2T$min_large,
             n_nodes = nrow(truth$nodes), n_observed = sum(truth$nodes$distance == 0L), n_partners = truth$n_partners, stringsAsFactors = FALSE)
}

# Count table of F10 from per-data-set summaries `s` (columns dataset_id, base_seed, condition_id, rate_id, generator,
# truth_valid and the ok_* flags). Per D1 judged group x rate set (lit1, lit2, lit3, lit1-3 pooled, lit4 and r1 beside)
# x edge set: data sets and base landscapes with a usable value; reachable when at least `min_base` base landscapes
# and `min_ds` data sets (D1 6: 10 and 20). judged = the level-rule cells (D1 4.2: groups of L1..L4, lit1-3).
kn_run2_truth_counts <- function(s, level_groups, min_base = 10L, min_ds = 20L) {
  s$group <- km_group_of(s$condition_id)
  sets <- list(lit1 = "lit1", lit2 = "lit2", lit3 = "lit3", `lit1-3` = c("lit1", "lit2", "lit3"), lit4 = "lit4", r1 = "r1")
  judged_groups <- unique(unlist(level_groups))
  out <- list()
  for (g in sort(unique(stats::na.omit(s$group)))) for (rs in names(sets)) for (es in c("all", "obs", "unobs")) {
    d <- s[s$group %in% g & s$rate_id %in% sets[[rs]], , drop = FALSE]
    ok <- d[[paste0("ok_", es)]] & d$truth_valid
    nb <- length(unique(d$base_seed[ok])); nd <- sum(ok)
    lv <- paste(names(level_groups)[vapply(level_groups, function(x) g %in% x, NA)], collapse = ",")
    out[[length(out) + 1L]] <- data.frame(group = g, rate_set = rs, edge_set = es, levels_judged_here = lv,
                                          judged = rs == "lit1-3" && es == "all" && nzchar(lv),
                                          n_datasets = nrow(d), n_truth_valid = sum(d$truth_valid), n_datasets_usable = nd,
                                          n_base = length(unique(d$base_seed)), n_base_usable = nb,
                                          reachable = nb >= min_base && nd >= min_ds, stringsAsFactors = FALSE)
  }
  r <- do.call(rbind, out); rownames(r) <- NULL
  r
}
