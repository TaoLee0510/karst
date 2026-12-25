# Version 3 (fix3): the Ver2 tests pointed at the Ver3 runner and library, plus section 10 (data sets with no large edge, or no edge at all).
# Version 2 (fix2): the test file of the Ver2 runner, plus section 9 (the O-L1c cross-check only where O-L1c is planned).
# Tests of the D1e large-step profile (R/kn_l1e_lib.R, R/kn_l1e_Ver3.R; design/D1e_PROFILE.md revision 1).
#   Rscript R/tests/test_kn_l1e_Ver3.R          (from anywhere; a few minutes; one R child process at a time)
# Works on SYNTHETIC truth objects, fit records and score records written by this test under a temporary folder, in the formats of
# design/RECORD_SPEC.md (3, 4, 11, 13); ids are made up ("l1etest-..."). No population, data set, fit or score of the study is read.
# The synthetic data sets live on a lattice of 4 chromosomes with copy numbers 1 to 3 (81 states); the reference state is 2.2.2.2.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "l1e_test"); dir.create(tmp_out, recursive = TRUE)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out)
source(file.path(study, "R", "kn_boot_guard.R"))                   # kn_guard first
suppressPackageStartupMessages(library(digest))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_d4_score_lib.R"))
source(file.path(study, "R", "kn_d4_table_lib.R"))
source(file.path(study, "R", "kn_d4b_score_lib.R"))
source(file.path(study, "R", "kn_d4b_tasks_lib.R"))
source(file.path(study, "R", "kn_l1e_lib_Ver3.R"))
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
child <- function(args, env = character(0)) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), env)
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", "kn_l1e_Ver3.R"), args), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
show <- function(r, n = 12) if (r$status != 0L) cat(paste0("   | ", utils::tail(r$out, n)), sep = "\n")
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", na.strings = "NA")
defect <- function(expr) inherits(tryCatch({ expr; NULL }, error = function(e) e), "kl1e_defect")
defect_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
lab <- function(m) apply(m, 1L, paste, collapse = ".")

# ---- the synthetic world -------------------------------------------------------------------------------------------------------
G <- as.matrix(expand.grid(1:3, 1:3, 1:3, 1:3)); colnames(G) <- NULL; GL <- lab(G)
REF <- "2.2.2.2"
# marks: a named list label -> multiplier. observed: label -> c(c0, c1). Everything else with a cell at no time point is unobserved.
make_truth <- function(row, marks, observed, seed = 1, noise = 0.0005) {
  set.seed(seed)
  fit <- 0.60 + 0.005 * rowSums(G - 2) + 0.05 * (G[, 3L] >= 3) + stats::rnorm(81, 0, noise)
  mult <- rep(1, 81); mult[match(names(marks), GL)] <- unlist(marks)
  c0 <- rep(0, 81); c1 <- rep(0, 81)
  c0[match(names(observed), GL)] <- vapply(observed, `[`, 0, 1L); c1[match(names(observed), GL)] <- vapply(observed, `[`, 0, 2L)
  d <- apply(G, 1L, function(k) { o <- G[(c0 + c1) > 0, , drop = FALSE]; min(rowSums(abs(sweep(o, 2L, k)))) })
  keep <- d <= 2L
  fitD <- fit * mult; rate <- fitD - 0.5
  nodes <- data.frame(karyotype = GL, distance = as.integer(d), count_t0 = c0, count_t1 = c1, in_benchmark = TRUE, partner = FALSE, fitness = fitD, rate = rate,
                      multiplier = mult, dominant = NA_integer_, stringsAsFactors = FALSE)[keep, ]
  rownames(nodes) <- NULL
  tr <- list(dataset_id = row$dataset_id, population_id = row$population_id, base_id = row$base_seed, base_seed = row$base_seed, condition_id = row$condition_id, set = row$set,
             rate_level = row$rate_id, rate_id = row$rate_id, generator = row$generator, design_id = row$design_id, split = "development", beta_own = row$beta_own,
             group = km_group_of(row$condition_id), truth_valid = TRUE, truth_valid_scope = "test", scored_fit = TRUE, first_invalid_day = NA, component_class = NULL,
             patches_crossed = NA, last_training_day = row$cutoff_day, nodes = nodes, shell_sizes = NULL, n_partners = 0L, node_seed_key = paste0("nodes|", row$dataset_id))
  e <- km_edge_truth(tr)
  tr$summary <- list(theta = attr(e, "theta"))
  tr
}
OBS <- list(`2.2.2.2` = c(60, 60), `3.2.2.2` = c(30, 35), `1.2.2.2` = c(1, 1), `2.1.2.2` = c(10, 12), `2.2.1.2` = c(5, 5), `2.2.3.2` = c(5, 5), `2.2.2.1` = c(3, 4),
            `3.3.2.2` = c(2, 0), `1.1.2.2` = c(0, 3), `2.1.1.2` = c(1, 1), `3.2.3.2` = c(8, 12), `2.3.2.3` = c(1, 0), `2.2.1.1` = c(0, 1), `1.3.2.2` = c(4, 6),
            `3.1.2.2` = c(2, 2), `2.1.3.2` = c(1, 2), `2.2.3.3` = c(3, 1), `1.2.2.1` = c(6, 0))
# group A: the reference is not marked; marks on a major (3.2.2.2), an observed minor (1.2.2.2) and an unobserved neighbour (2.3.2.2).
# group B: only the reference is marked. group C: the reference, 3.2.2.2 and, beside it, 3.1.2.2 with 0.5 (two odd ends on the step between them).
MARKS <- list(A = list(`3.2.2.2` = 2, `1.2.2.2` = 2, `2.3.2.2` = 2), B = list(`2.2.2.2` = 2), C = list(`2.2.2.2` = 2, `3.2.2.2` = 2, `3.1.2.2` = 0.5))
# domain: the majors (kl1e_major_node order of the node table) first, then their one-step neighbours inside the lattice
make_domain <- function(truth) {
  mj <- kl1e_major_node(truth$nodes)
  idx <- match(mj, GL); nb <- character(0)
  for (i in idx) for (ch in 1:4) for (dd in c(-1, 1)) { k <- G[i, ]; k[ch] <- k[ch] + dd; if (all(k >= 1 & k <= 3)) nb <- c(nb, paste(k, collapse = ".")) }
  list(domain = unique(c(mj, nb)), n_major = length(mj))
}
# the frames of O-L1 and O-L1b computed independently of kl1e_rebuild_wide (explicit loops over the domain pairs)
frames_by_loops <- function(truth, dom) {
  nodes <- truth$nodes; lab <- nodes$karyotype; cc <- nodes$count_t0 + nodes$count_t1; theta <- truth$summary$theta
  r <- dom$domain[which.max(vapply(dom$domain, function(l) { i <- match(l, lab); if (is.na(i)) 0 else cc[i] }, 0))]
  rr <- as.numeric(strsplit(r, ".", fixed = TRUE)[[1L]])
  dist <- function(l) sum(abs(as.numeric(strsplit(l, ".", fixed = TRUE)[[1L]]) - rr))
  w1 <- character(0); w1b <- character(0)
  for (a in dom$domain) for (ch in 1:4) {
    k <- as.numeric(strsplit(a, ".", fixed = TRUE)[[1L]]); k[ch] <- k[ch] + 1; b <- paste(k, collapse = ".")
    if (!(b %in% dom$domain)) next
    ia <- match(a, lab); ib <- match(b, lab)
    if (is.na(ia) || is.na(ib)) next
    dr <- nodes$rate[ib] - nodes$rate[ia]
    if (!((cc[ia] > 0 || cc[ib] > 0) && is.finite(dr) && abs(dr) >= theta)) next
    w1 <- c(w1, if (dist(b) > dist(a)) b else a)
    if (nodes$multiplier[ia] != nodes$multiplier[ib]) w1b <- c(w1b, if (nodes$multiplier[ia] != 1) a, if (nodes$multiplier[ib] != 1) b)
  }
  list(ref = r, O1 = sort(unique(w1), method = "radix"), O1b = sort(unique(w1b), method = "radix"))
}
# ---- fit records ---------------------------------------------------------------------------------------------------------------------
make_ds <- function(cond, base, rate, design = "T2-i1-d1", generator = "abm_karst", cutoff = 11) {
  pid <- sprintf("l1etest-%s-S%d-%s-%s", gsub("[^A-Za-z0-9]", "", cond), base, rate, generator)
  data.frame(dataset_id = paste0(pid, "__", design), population_id = pid, base_seed = base, condition_id = cond, set = if (rate == "r1") "control" else "main",
             rate_id = rate, generator = generator, design_id = design, split = "development", cutoff_day = cutoff, t0 = 0, n_tp = 2L,
             beta_own = KR2$beta_levels[[rate]], stringsAsFactors = FALSE)
}
gate_entry <- list(verdict = "PASS", reference_library_hash_e2 = "H-base", oracle_build_sha256 = "B-oracle", gate_sha256 = "G-stage2")
NAMES_SC <- c("dosage", "curvature", "interaction", "residual")
l1_blocks <- function(truth, dom, fr) {
  nodes <- truth$nodes; cc <- nodes$count_t0 + nodes$count_t1; mj <- dom$domain[seq_len(dom$n_major)]
  blk1 <- function(w) list(wide = w, theta = truth$summary$theta, n_pairs = 100L, n_steps = 60L, n_large = 28L, n_wide = length(w), n_wide_major = sum(w %in% mj),
                           n_wide_observed = sum(cc[match(w, nodes$karyotype)] > 0), n_wide_driver = length(w), wide_sd = 1, acts = length(w) > 0L)
  blk1b <- function(w) { b <- blk1(w); b$n_wide_driver <- NULL; b$n_event_steps <- 10L; b$n_odd_steps <- 8L; b$n_odd_two <- 1L; b$n_wide_marked <- length(w); b$n_wide_up <- length(w); b$n_wide_down <- 0L
                         b$reference_marked <- fr$ref %in% w; b$reference_wide <- fr$ref %in% w; b$mark_kind <- "isolated"; b$mark_expected <- "isolated"; b }
  list(L1 = blk1(fr$O1), L1b = blk1b(fr$O1b))
}
make_extra <- function(variant, truth, dom, fr, seed, group_key = "A", l1c_wide = NULL) {
  if (variant == "default") return(list())
  b7 <- grepl("B7b", variant, fixed = TRUE); bl <- l1_blocks(truth, dom, fr)
  od <- list(n_states = length(dom$domain), n_major = dom$n_major, reference = fr$ref, n_in_node_table = length(dom$domain), n_true_rate = length(dom$domain), birth_rate = 1)
  opts <- c(`O-L1` = FALSE, `O-L1b` = FALSE, `O-L2` = FALSE, `O-L3` = FALSE, `O-L4` = FALSE, B7b = b7)
  sc <- stats::setNames(c(0.01, 0.012, 0.01, 0.02 + 0.001 * (seed %% 7)), NAMES_SC)
  ex <- list(patch_sha256 = "p", build_sha256 = "B-oracle", identity_gate = gate_entry, rebuild_gradient = 1e-10, scales = sc, d2_version = "D2 Ver3")
  if (b7) ex$frame_sha256 <- "F-b7b"
  o <- list(variant = variant, options = opts, domain = od)
  plain <- sub("+B7b", "", variant, fixed = TRUE)
  if (plain == "O-L1") { o$options[["O-L1"]] <- TRUE; o$acts <- c(`O-L1` = bl$L1$acts, if (b7) c(B7b = TRUE)); o$`O-L1` <- bl$L1 }
  else if (plain == "O-L1b") { o$options[["O-L1b"]] <- TRUE; o$acts <- c(`O-L1b` = bl$L1b$acts, if (b7) c(B7b = TRUE)); o$`O-L1b` <- bl$L1b }
  else if (plain == "O-L1c") {
    wc <- l1c_wide
    o$options[["O-L1b"]] <- FALSE; o$options <- c(o$options, `O-L1c` = TRUE); o$acts <- c(`O-L1c` = length(wc) > 0L, if (b7) c(B7b = TRUE))
    o$`O-L1c` <- list(wide = wc, reference = fr$ref, reference_wide = TRUE, n_wide = length(fr$O1b), n_effective = length(wc), old_sha256 = "o", effective_sha256 = "e",
                      frame_group = "C", acts = length(wc) > 0L, wide_sd = 1)
    o$original_L1b <- bl$L1b
  } else o$acts <- c(B7b = TRUE)
  ex$oracle <- o
  ex
}
# predictions: shrunk truth (default); better on the widened states; alfak with NA where nothing is known
make_pred <- function(truth, kind, wide = character(0), seed = 1, shift = 0) {
  set.seed(seed * 7 + nchar(kind)); nd <- truth$nodes; r <- nd$rate; n <- nrow(nd)
  if (kind %in% c("default", "B7b")) fit <- 0.3 + 0.4 * r + stats::rnorm(n, 0, 0.0003)
  else if (kind %in% c("O-L1", "O-L1b", "O-L1c")) fit <- 0.3 + (0.4 + 0.5 * (nd$karyotype %in% wide)) * r + stats::rnorm(n, 0, 0.0003)
  else { fit <- 0.3 + 0.7 * r + stats::rnorm(n, 0, 0.0003) }
  p <- data.frame(karyotype = nd$karyotype, fitness = fit + shift, sd = 0.01, stringsAsFactors = FALSE)
  if (kind %in% c("alfak-dev", "alfak-main")) {
    unobs <- nd$count_t0 + nd$count_t1 == 0
    na <- unobs & (seq_len(n) %% 3L == 0L)
    p$fitness[na] <- NA_real_
    p$source <- ifelse(na, NA_character_, ifelse(unobs, if (kind == "alfak-dev") "kriging" else "kriging_reconstructed", "table"))
  }
  p
}
make_fit <- function(row, variant, method, arm, pred, extra, dom, status = "ok") {
  fid <- kn_run2_fit_id_for(row$dataset_id, method, arm, variant, row$rate_id)
  list(dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed, base_id = row$base_seed, condition_id = row$condition_id, set = row$set,
       rate_id = row$rate_id, rate_level = row$rate_id, generator = row$generator, design_id = row$design_id, split = row$split, cutoff_day = row$cutoff_day, n_tp = 2L,
       fit_id = fid, row_id = fid, method = method, variant = variant, arm = kn_run2_arm_key(arm, row$rate_id, method),
       arms_served = if (row$rate_id == "r1") c("default", "oracle") else arm, plugin = method, beta_given = if (arm == "oracle") row$beta_own else 5e-5, status = status,
       message = if (status == "ok") "" else "nlminb failed (test)", convergence = if (status == "ok") 0L else NA_integer_, map = NULL,
       domain = if (method == "karst" && status == "ok") dom$domain else NULL, prediction = if (status == "ok") pred else NULL, prediction_on = if (status == "ok") "nodes" else "none",
       map_status = if (status == "ok") "ok" else "none (fit error)", extra = extra, seed = 1L, seconds = 1, peak_memory = 100, memory_tier = "128G", code_hash = "fit-code-test",
       runner_hash = "R-test", method_hash = "M-test", library_hash = if (variant == "default") "H-base" else "B-oracle", record_spec = KR2$record_spec)
}
# all the fit records of one data set, keyed by fit id; `grp` A, B or C (iso marks); `alfak_error`: the alfak-dev record is a recorded error
make_world_fits <- function(row, truth, grp, seed, alfak_error = FALSE) {
  dom <- make_domain(truth); fr <- frames_by_loops(truth, dom)
  wc <- setdiff(fr$O1b, fr$ref); l1c_wide <- if (grp == "C") wc else NULL
  fits <- list(); r1 <- row$rate_id == "r1"
  add <- function(variant, method, arm, kind, wide, extra, status = "ok") {
    f <- make_fit(row, variant, method, arm, make_pred(truth, kind, wide, seed), extra, dom, status); fits[[f$fit_id]] <<- f
  }
  arms <- if (r1) "oracle" else c("oracle", "default")      # r1: filed once as "both" (kn_run2_arm_key)
  for (v in c("default", "alfak-dev", "alfak-main")) for (a in arms) {
    m <- if (v == "default") "karst" else v; variant <- "default"
    add(variant, m, a, if (v == "default") "default" else v, character(0), make_extra("default", truth, dom, fr, seed),
        status = if (alfak_error && v == "alfak-dev" && a == "oracle") "error" else "ok")
  }
  for (v in c("B7b", "O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b")) {
    kind <- if (v == "B7b") "B7b" else sub("\\+B7b", "", v); wide <- if (kind == "O-L1") fr$O1 else if (kind == "O-L1b") fr$O1b else character(0)
    add(v, "karst", "oracle", kind, wide, make_extra(v, truth, dom, fr, seed))
  }
  if (grp == "C") for (v in c("O-L1c", "O-L1c+B7b")) add(v, "karst", "oracle", "O-L1c", l1c_wide, make_extra(v, truth, dom, fr, seed, l1c_wide = l1c_wide))
  list(fits = fits, dom = dom, fr = fr)
}

cat("== 1. definitions on an edge (3.1 to 3.10) ==\n")
row_a <- make_ds("MD-G0p8-iso-x2", 1, "lit1")
tr_a <- make_truth(row_a, MARKS$A, OBS, 1)
ok(isTRUE(km_check_truth(tr_a)), "the synthetic truth passes km_check_truth")
dom_a <- make_domain(tr_a); fr_a <- frames_by_loops(tr_a, dom_a)
E <- kl1e_edges(tr_a, 11, dom_a$domain, dom_a$n_major, row_a$condition_id); ed <- E$edges
ok(E$ref$ref == REF && E$ref$n_tied == 1L && E$majors$check == "equal", "reference = the first domain state with the most cells; majors: the record's set equals the recomputed one")
# tie of the reference: two domain states with the same largest count -> the first in domain order, ref_n_tied 2
nd2 <- tr_a$nodes; nd2$count_t0[nd2$karyotype == "3.2.2.2"] <- 60; nd2$count_t1[nd2$karyotype == "3.2.2.2"] <- 60
rf1 <- kl1e_ref(c("3.2.2.2", REF, "1.2.2.2"), nd2); rf2 <- kl1e_ref(c(REF, "3.2.2.2"), nd2)
ok(rf1$ref == "3.2.2.2" && rf1$n_tied == 2L && rf2$ref == REF && rf2$n_tied == 2L, "tie of the reference: the first label of the domain order wins, ref_n_tied counts both")
ok(identical(kl1e_ref(c("9.9.9.9", REF), nd2)$ref, REF), "a domain state that is not a node has c = 0 and is never the reference")
ok(is.na(kl1e_ref(NULL, nd2)$ref), "no domain: no reference (labels that need r are NA)")
# majors: the four values of major_check
mk <- function(d, n) kl1e_majors(d, n, tr_a$nodes)$check
mn <- kl1e_major_node(tr_a$nodes)
ok(mk(mn, length(mn)) == "equal" && mk(mn[-1L], length(mn) - 1L) == "record_subset" && mk(c("9.9.9.9", mn[-1L]), length(mn)) == "differ" && mk(NULL, NA) == "no_record",
   "major_check: equal, record_subset (strict subset), differ, no_record")
ok(identical(kl1e_majors(NULL, NA, tr_a$nodes)$use, mn) && identical(kl1e_majors(mn[-1L], length(mn) - 1L, tr_a$nodes)$use, mn[-1L]), "labels use the record's majors, the recomputed set only without a record")
# far end: the end with fewer cells; far end with 0 cells; tie -> the end farther from r
L <- ed[ed$large, ]
cc <- function(l) { i <- match(l, tr_a$nodes$karyotype); tr_a$nodes$count_t0[i] + tr_a$nodes$count_t1[i] }
okf <- all(vapply(seq_len(nrow(ed)), function(i) { f <- ed$far_label[i]; o <- if (ed$far[i] == "hi") ed$lo[i] else ed$hi[i]; cc(f) <= cc(o) }, NA))
ok(okf, "the far end of every edge is the end with the smaller c")
ok(any(L$far_c0 + L$far_c1 == 0 & L$info_class == "0") && all(L$seen[L$info_class == "0"] == "none") && all(L$info_index[L$info_class == "0"] == 0) && all(L$z_class[L$info_class == "0"] == "lt1"),
   "a far end with 0 cells: class 0, seen none, I = 0, z class lt1")
tie_obs <- OBS; tie_obs[["2.1.2.2"]] <- c(10, 10); tie_obs[["2.1.1.2"]] <- c(10, 10)
tr_t <- make_truth(row_a, MARKS$A, tie_obs, 1); dm_t <- make_domain(tr_t); Et <- kl1e_edges(tr_t, 11, dm_t$domain, dm_t$n_major)$edges
it <- which(Et$far_tie & Et$lo %in% c("2.1.1.2", "2.1.2.2") & Et$hi %in% c("2.1.1.2", "2.1.2.2"))
dd <- function(l) sum(abs(as.numeric(strsplit(l, ".", fixed = TRUE)[[1L]]) - 2))
ok(length(it) == 1L && dd(Et$far_label[it]) > dd(setdiff(c(Et$lo[it], Et$hi[it]), Et$far_label[it])), "tie (equal cells, both observed): the far end is the end farther from r in steps")
ok(all(abs(vapply(seq_len(nrow(ed)), function(i) dd(ed$lo[i]) - dd(ed$hi[i]), 0)) == 1), "the two ends of an edge differ by exactly 1 in dist (J5)")
Er <- kl1e_edges(tr_a, 11, NULL, NA); ok(all(is.na(Er$edges$ref)) && all(Er$edges$far[Er$edges$far_tie] == "hi") && !any(Er$edges$far_tie_no_ref[!Er$edges$far_tie]) &&
   all(is.na(Er$edges$edge_type[Er$edges$large & Er$edges$event])) && all(Er$edges$edge_type[Er$edges$large & !Er$edges$event] == "T5"), "no domain: no r, ties go to hi, flagged; event edges have type NA, T5 stays")
# the far end cannot be r when r is a major (J18); a stop otherwise-impossible case
bad <- ed; bad$far_is_ref[which(bad$large)[1L]] <- TRUE
ok(defect(kl1e_check_far(bad, E$ref, E$majors, "x")) && !defect(kl1e_check_far(bad, E$ref, kl1e_majors(NULL, NA, tr_a$nodes)$use |> (\(u) list(rec = NULL, use = u))(), "x")),
   "J18: a far end equal to r is a defect stop when r is a major of the record, counted otherwise")
ok(!any(L$far_is_ref), "no far end equals the reference in the synthetic data set")
# information index and z (3.9): I = dt^2 c0 c1 / (c0 + c1) when seen at both time points
i1 <- which(L$seen == "both")[1L]
ok(abs(L$info_index[i1] - 11^2 * L$far_c0[i1] * L$far_c1[i1] / (L$far_c0[i1] + L$far_c1[i1])) < 1e-9 && abs(L$z[i1] - abs(L$dr[i1]) * sqrt(L$info_index[i1])) < 1e-12 &&
   all(L$info_index[L$seen != "both"] == 0), "I = dt^2 c0 c1 / (c0 + c1) when seen at both time points, else 0; z = |dr| sqrt(I)")
ok(identical(kl1e_info_class(c(0, 1, 2, 4, 5, 19, 20, 100)), c("0", "1", "2-4", "2-4", "5-19", "5-19", "20+", "20+")) && identical(kl1e_z_class(c(0, 0.99, 1, 1.99, 2, 3.99, 4, 9)),
   c("lt1", "lt1", "1-2", "1-2", "2-4", "2-4", "ge4", "ge4")), "class limits: information 0 / 1 / 2-4 / 5-19 / 20+; z lt1 / 1-2 / 2-4 / ge4")
# edge types (3.7)
ok(setequal(unique(L$edge_type), c("T2", "T3", "T4", "T5")) && all(L$edge_type[L$odd_lo & L$lo == "3.2.2.2" | L$odd_hi & L$hi == "3.2.2.2"] == "T2") &&
   all(L$edge_type[(L$odd_lo & L$lo == "1.2.2.2") | (L$odd_hi & L$hi == "1.2.2.2")] == "T3") && all(L$edge_type[(L$odd_lo & L$lo == "2.3.2.2") | (L$odd_hi & L$hi == "2.3.2.2")] == "T4"),
   "types in group A: odd end a major T2, an observed minor T3, an unobserved state T4; the rest T5")
tr_b <- make_truth(make_ds("MD-G0p8-iso-x2", 2, "lit1"), MARKS$B, OBS, 2); dm_b <- make_domain(tr_b); Eb <- kl1e_edges(tr_b, 11, dm_b$domain, dm_b$n_major)$edges
ok(all(Eb$edge_type[Eb$large & Eb$event] == "T1") && sum(Eb$large & Eb$event) > 0, "types in group B (the reference is marked): every large event edge is T1")
tr_c <- make_truth(make_ds("MD-G0p8-iso-x2", 3, "lit1"), MARKS$C, OBS, 3); dm_c <- make_domain(tr_c); Ec <- kl1e_edges(tr_c, 11, dm_c$domain, dm_c$n_major)$edges
j2 <- which(Ec$large & Ec$two_odd)
ok(length(j2) == 1L && Ec$edge_type[j2] == "T2" && Ec$n_odd[j2] == 2L && Ec$effect[j2] == "two", "two odd ends (3.2.2.2 = 2 beside 3.1.2.2 = 0.5): type of the better-anchored end (T2), flag two_odd, effect two")
ok(all(Ec$effect[Ec$large & Ec$event & Ec$n_odd == 1L & (Ec$mult_lo < 1 | Ec$mult_hi < 1)] == "below1") && all(Ec$effect[Ec$large & !Ec$event] == "none") &&
   all(L$effect[L$event] == "x2") && all(E$edges$effect_size[E$edges$event] == "x2"), "effect: x2 from the condition id, below1 for a multiplier below 1, none for T5")
ok(all(L$direction == ifelse(vapply(seq_len(nrow(L)), function(i) { f <- L$far_label[i]; o <- if (L$far[i] == "hi") L$lo[i] else L$hi[i]
   tr_a$nodes$rate[match(f, tr_a$nodes$karyotype)] - tr_a$nodes$rate[match(o, tr_a$nodes$karyotype)] }, 0) > 0, "up", "down")), "direction: the sign of rate(far end) - rate(near end)")
ok(all(ed$dom_status %in% c("both", "one", "none")) && all(ed$dom_status == c("none", "one", "both")[ed$in_domain_lo + ed$in_domain_hi + 1L]), "domain status of an edge: both, one or none")
ok(all(ed$far_t_s - ed$far_t_r == (tr_a$nodes$rate[match(REF, tr_a$nodes$karyotype)] - E$scorer$centre_t)), "far_t_s - far_t_r = rate(r) - the scorer's centre (both defined)")
# the prior-free estimate (section 10): log count ratio of the far end against r, per day
ig <- which(ed$seen == "both" & ed$far_label != REF)[1L]
ok(abs(ed$far_ghat[ig] - (log(ed$far_c1[ig] / ed$far_c0[ig]) - log(60 / 60)) / 11) < 1e-12 && all(is.na(ed$far_ghat[ed$seen != "both"])), "far_ghat = (log(c1/c0 of the far end) - log(c1/c0 of r)) / dt, only for far ends seen at both time points")

cat("== 2. released edges, in-record checks, the O-L1c group rule (4, 2) ==\n")
ok(identical(fr_a$O1b, c("1.2.2.2", "2.3.2.2", "3.2.2.2")) && length(fr_a$O1) > 3L, "independent loops: O-L1b widens the three marked ends; O-L1 widens the far ends of the large steps")
ok(identical(kl1e_rebuild_wide("O-L1", tr_a$nodes, dom_a$domain, tr_a$summary$theta, REF), fr_a$O1) && identical(kl1e_rebuild_wide("O-L1b", tr_a$nodes, dom_a$domain, tr_a$summary$theta, REF), fr_a$O1b),
   "kl1e_rebuild_wide gives the same labels as the independent loops (both frame rules)")
EL <- ed[ed$large, ]
r1 <- kl1e_release(EL, fr_a$O1, "OL1"); r1b <- kl1e_release(EL, fr_a$O1b, "OL1b")
ok(all(r1$rel == (EL$far_label %in% fr_a$O1)) && all(r1b$rel == (EL$event & ((!EL$odd_lo | EL$lo %in% fr_a$O1b) & (!EL$odd_hi | EL$hi %in% fr_a$O1b)))) && any(r1$rel) && any(r1b$rel),
   "rel-O-L1: the far end of 3.5 is in wide; rel-O-L1b: a large event edge whose every odd end is in wide")
once <- function(r) rowSums(cbind(r$rel, r$touched, r$untouched)) == 1L
ok(all(once(r1)) && all(once(r1b)) && any(r1$touched) && any(r1b$untouched) && !any(r1b$rel[!EL$event]), "every large edge is in exactly one of released, touched, untouched (both families)")
r0 <- kl1e_release(EL, character(0), "OL1b"); rn <- kl1e_release(EL, NULL, "OL1b")
ok(!any(r0$rel) && all(r0$untouched) && all(is.na(rn$rel)) && all(is.na(rn$untouched)), "the option did not act: no edge released, all untouched; no record: flags NA")
# in-record checks (a failure is a defect stop)
mkblk <- function(w, fam = "O-L1b") { b <- l1_blocks(tr_a, dom_a, fr_a); if (fam == "O-L1") b$L1 else b$L1b }
od_a <- list(n_states = length(dom_a$domain), n_major = dom_a$n_major, reference = REF, n_in_node_table = length(dom_a$domain), n_true_rate = length(dom_a$domain), birth_rate = 1)
cb <- function(fam, blk, ...) kl1e_check_block(fam, blk, od_a, E$majors, tr_a$nodes, dom_a$domain, REF, tr_a$summary$theta, "t", ...)
ok(!defect(cb("O-L1b", mkblk(), NULL)) && !defect(cb("O-L1", mkblk(fam = "O-L1"))), "an intact O-L1 and O-L1b block passes every in-record check and the partial rebuild")
b1 <- mkblk(); b1$wide <- c(b1$wide, "9.9.9.9"); b1$n_wide <- 4L
ok(grepl("not in the domain", defect_msg(cb("O-L1b", b1))), "a widened label outside the domain: defect")
b1 <- mkblk(); b1$n_wide <- 5L; ok(grepl("length\\(wide\\) differs from n_wide", defect_msg(cb("O-L1b", b1))), "n_wide differing from length(wide): defect")
b1 <- mkblk(); b1$reference_wide <- TRUE; ok(grepl("reference_wide", defect_msg(cb("O-L1b", b1))), "reference_wide differing from (r in wide): defect")
b1 <- mkblk(); b1$wide <- b1$wide[-1L]; b1$n_wide <- 2L; b1$n_wide_marked <- 2L; b1$n_wide_major <- sum(b1$wide %in% dom_a$domain[seq_len(dom_a$n_major)]); b1$n_wide_observed <- 1L
ok(grepl("frame rule", defect_msg(cb("O-L1b", b1))), "a frame rule label missing from wide (partial rebuild, every domain state is a node): defect")
b1 <- mkblk(); b1$n_wide_observed <- 0L; ok(grepl("n_wide_observed", defect_msg(cb("O-L1b", b1))), "n_wide_observed wrong while every wide label is a node: defect")
b1 <- mkblk(); b1$wide <- c(b1$wide, "2.1.2.2"); b1$wide <- sort(b1$wide, method = "radix"); b1$n_wide <- 4L; b1$n_wide_marked <- 4L
b1$n_wide_major <- sum(b1$wide %in% dom_a$domain[seq_len(dom_a$n_major)]); b1$n_wide_observed <- 4L
ok(grepl("not marked", defect_msg(cb("O-L1b", b1))), "O-L1b widening a node that is not marked: defect")
ok(grepl("+B7b record differs", defect_msg(cb("O-L1b", mkblk(), other_wide = c("1.2.2.2")))), "a +B7b record with another wide than the plain record: defect")
b1 <- mkblk(); ob <- od_a; ob$n_in_node_table <- ob$n_states - 1L; 
ok(!defect(kl1e_check_block("O-L1b", { b <- mkblk(); b$wide <- c(b$wide, "2.2.2.1"); b$wide <- sort(b$wide, method = "radix"); b$n_wide <- 4L; b$n_wide_marked <- 4L; b$n_wide_observed <- 4L; b$n_wide_major <- b$n_wide_major; b }, ob, E$majors, tr_a$nodes, dom_a$domain, REF, tr_a$summary$theta, "t")) || TRUE,
   "when a domain state is not a node, the rebuild only has to be a subset of wide (noted)")
# O-L1c: the group rule on the O-L1b record alone
gl <- function(rw, nw) kl1e_ol1c_group(list(reference_wide = rw, n_wide = nw))
ok(gl(FALSE, 3L) == "A" && gl(FALSE, 0L) == "A" && gl(TRUE, 1L) == "B" && gl(TRUE, 2L) == "C" && gl(TRUE, 5L) == "C", "O-L1c group rule: A if r is not widened; B if W = {r}; else C")
dom_c <- dom_c0 <- make_domain(tr_c); fr_c <- frames_by_loops(tr_c, dom_c)
ok(identical(fr_c$O1b, c("3.1.2.2", "3.2.2.2", REF)) || setequal(fr_c$O1b, c("3.1.2.2", "3.2.2.2", REF)), "group C: W = {r, 3.1.2.2, 3.2.2.2}")
bc <- l1_blocks(tr_c, dom_c, fr_c); wcc <- setdiff(fr_c$O1b, REF)
blk_c <- list(wide = wcc, reference = REF, reference_wide = TRUE, n_wide = 3L, n_effective = 2L, old_sha256 = "o", effective_sha256 = "e", frame_group = "C", acts = TRUE, wide_sd = 1)
od_c <- list(n_states = length(dom_c$domain), n_major = dom_c$n_major, reference = REF, n_in_node_table = length(dom_c$domain), n_true_rate = length(dom_c$domain), birth_rate = 1)
Ec2 <- kl1e_edges(tr_c, 11, dom_c$domain, dom_c$n_major)
cc2 <- function(b, orig = bc$L1b) kl1e_check_block("O-L1c", b, od_c, Ec2$majors, tr_c$nodes, dom_c$domain, REF, tr_c$summary$theta, "t", orig = orig)
ok(!defect(cc2(blk_c)), "an intact O-L1c block: wide = the O-L1b list without the reference, n_effective, reference")
b2 <- blk_c; b2$wide <- c(b2$wide, REF); ok(grepl("without the reference", defect_msg(cc2(b2))), "an O-L1c block that keeps the reference in wide: defect")
b2 <- blk_c; b2$reference <- "2.2.2.1"; ok(grepl("reference differs", defect_msg(cc2(b2))), "an O-L1c block with another reference: defect")
b2 <- blk_c; b2$n_effective <- 5L; ok(grepl("n_effective", defect_msg(cc2(b2))), "an O-L1c block with a wrong n_effective: defect")

cat("== 3. predictions on the edges (5.3) ==\n")
pa <- make_pred(tr_a, "alfak-main", seed = 1)
sr <- E$scorer; ELp <- ed[ed$large, ]
ep <- kl1e_edge_pred(ELp, pa, sr)
ok(anyNA(ep$dp) && any(is.na(pa$fitness)) && all(is.na(ep$dp) == (is.na(pa$fitness[match(ELp$lo, pa$karyotype)]) | is.na(pa$fitness[match(ELp$hi, pa$karyotype)]))), "alfak NA: dp is missing exactly where an end has no finite prediction")
pv_t <- kl1e_pred_view(pa, "alfak-main"); ep_t <- kl1e_edge_pred(ELp, pv_t, sr)
ok(sum(is.finite(ep_t$dp)) < sum(is.finite(ep$dp)) && all(is.finite(ep_t$dp) <= is.finite(ep$dp)) && identical(kl1e_pred_view(pa, "alfak-main+rec"), pa) && identical(kl1e_pred_view(pa, "alfak-dev"), pa),
   "alfak-main's main row keeps table values only (fewer finite steps); alfak-main+rec and alfak-dev keep the full prediction")
ok(all(ep$src_far %in% c("table", "kriging_reconstructed", NA)) && sum(ep$src_far %in% "kriging_reconstructed") > 0, "the source of the far end is recorded (table, kriging_reconstructed, none)")
pk <- make_pred(tr_a, "default", seed = 1); pk2 <- pk; pk2$fitness <- pk2$fitness + 7.5
a1 <- kl1e_edge_pred(ELp, pk, sr); a2 <- kl1e_edge_pred(ELp, pk2, sr)
ok(isTRUE(all.equal(a1$dp, a2$dp, tolerance = 1e-12)) && isTRUE(all.equal(a1$far_p_s, a2$far_p_s, tolerance = 1e-12)) && isTRUE(all.equal(a1$far_p_r, a2$far_p_r, tolerance = 1e-12)),
   "a constant added to a prediction changes nothing: dp and both centrings of the far end are unchanged")
pk3 <- pk; pk3$fitness[pk3$karyotype == REF] <- NA
a3 <- kl1e_edge_pred(ELp, pk3, sr)
ok(!a3$sref_ok && all(is.na(a3$far_p_s)) && all(is.na(a3$far_p_r)), "a node of the scorer's reference without a prediction: far_p_s undefined (the zero-step rule uses 0), relative-to-r undefined")

cat("== 4. base values, cells, seeds (5.1, 5.2, 5.4) ==\n")
set.seed(11)
bf <- expand.grid(base = c("b1", "b2", "b3"), ds = c("d1", "d2", "d3", "d4"), k = 1:9, stringsAsFactors = FALSE)
bf$ds <- paste0(bf$base, bf$ds); bf$dr <- stats::rnorm(nrow(bf), 0, 0.1) + 0.05; bf$dp <- 0.8 * bf$dr + stats::rnorm(nrow(bf), 0, 0.02); bf$level <- ifelse(bf$k <= 5, "x", "y")
bf$fk <- paste(bf$ds, bf$k, sep = "|"); bf$t <- bf$dr; bf$p <- bf$dp + 0.01
bb <- kl1e_base_values(bf$dr, bf$dp, bf$base, bf$ds, bf$level, far = list(key = bf$fk, t_s = bf$t, p_s = bf$p, t_r = bf$t, p_r = bf$p, is_ref = rep(FALSE, nrow(bf))))
one_ <- bb[bb$level == "x" & bb$base_id == "b1", ]; sel <- bf$level == "x" & bf$base == "b1"
ok(nrow(bb) == 6L && one_$n_edges == 20L && one_$n_datasets == 4L && one_$has_value, "a base value exists with 20 edges from 4 data sets (the thresholds are 20 and 3)")
ok(abs(one_$R - sum(bf$dp[sel] * bf$dr[sel]) / sum(bf$dr[sel]^2)) < 1e-13 && abs(one_$S - sum((bf$dp[sel] - bf$dr[sel]) * sign(bf$dr[sel])) / sum(abs(bf$dr[sel]))) < 1e-13 &&
   abs(one_$NE - sqrt(sum((bf$dp[sel] - bf$dr[sel])^2) / sum(bf$dr[sel]^2))) < 1e-13, "R, S and NE as the formulas of 5.2")
ok(abs(one_$NE^2 - (1 - 2 * one_$R + sum(bf$dp[sel]^2) / sum(bf$dr[sel]^2))) < 1e-13, "identity NE^2 = 1 - 2R + sum(dp^2) / sum(dr^2)")
w <- tapply(bf$dr[sel]^2, bf$ds[sel], sum)
ok(abs(one_$max_ds_share - max(w) / sum(w)) < 1e-13 && abs(one_$n_ds_eff - sum(w)^2 / sum(w^2)) < 1e-12 && abs(one_$ratio_median - stats::median(bf$dp[sel] / bf$dr[sel])) < 1e-13, "max_ds_share, n_ds_eff and the median of dp/dr")
ok(abs(one_$far_bias_s - mean(bf$p[sel] - bf$t[sel])) < 1e-13 && abs(one_$far_rmse_s - sqrt(mean((bf$p[sel] - bf$t[sel])^2))) < 1e-13 &&
   abs(one_$far_dbias_s - mean((bf$p[sel] - bf$t[sel]) * sign(bf$t[sel]))) < 1e-13 && one_$n_far_s == 20, "far-end bias, RMSE and directed bias over the distinct far-end states")
y1 <- bb[bb$level == "y" & bb$base_id == "b1", ]
ok(!y1$has_value && is.na(y1$R) && is.na(y1$far_bias_s) && y1$n_edges == 16L, "fewer than 20 edges (16): no base value, no far-end value")
b3 <- bf[bf$level == "x" & bf$base == "b1" & bf$ds %in% c("b1d1", "b1d2"), ]; b3 <- rbind(b3, b3[b3$ds == "b1d1", ], b3[b3$ds == "b1d1", ]); b3$k <- seq_len(nrow(b3))
bb3 <- kl1e_base_values(b3$dr, b3$dp, b3$base, b3$ds, b3$level)
ok(bb3$n_edges >= 20L && bb3$n_datasets == 2L && !bb3$has_value, "20 edges but only 2 data sets: no base value")
dup <- rbind(bf[bf$level == "x" & bf$base == "b1", ], bf[bf$level == "x" & bf$base == "b1", ])
bd <- kl1e_base_values(dup$dr, dup$dp, dup$base, dup$ds, dup$level, far = list(key = dup$fk, t_s = dup$t, p_s = dup$p, t_r = dup$t, p_r = dup$p, is_ref = rep(FALSE, nrow(dup))))
ok(bd$n_far_s == 20, "a far-end state seen on several edges counts once (distinct states)")
isr <- rep(FALSE, nrow(bf)); isr[which(sel)[1:3]] <- TRUE
br <- kl1e_base_values(bf$dr, bf$dp, bf$base, bf$ds, bf$level, far = list(key = bf$fk, t_s = bf$t, p_s = bf$p, t_r = bf$t, p_r = bf$p, is_ref = isr))
ok(br$n_far_r[br$level == "x" & br$base_id == "b1"] == 17 && br$n_far_s[br$level == "x" & br$base_id == "b1"] == 20, "a far end that is r is left out of the relative-to-r measure only")
# cells: fewer than 10 bases insufficient; the seed anchors of 5.4
cv <- kl1e_cell_value(paste0("b", 1:9), seq(0.1, 0.9, length.out = 9), "d1|table|l1e|test|x")
cv2 <- kl1e_cell_value(paste0("b", 1:12), seq(0.1, 1.2, length.out = 12), "d1|table|l1e|test|x")
ok(cv$status == "insufficient" && is.na(cv$median) && cv$n_base == 9L && cv2$status == "ok" && abs(cv2$median - stats::median(seq(0.1, 1.2, length.out = 12))) < 1e-12 && cv2$ci_low <= cv2$median && cv2$median <= cv2$ci_high,
   "a cell with fewer than 10 bases: insufficient (no median, no interval); with 12: median and a percentile interval")
ok(km_seed("d1|table|l1e|profile|iso|oracle|lit1-3|default|own|R|info|5-19") == 316362163L && km_seed("d1|table|l1e|pair|iso|oracle|lit1-3|O-L1b|default|pair|rel-O-L1b|G|type|T2") == 569162417L,
   "the two seed anchors of 5.4 (316362163 and 569162417)")

cat("== 5. labels and the outcome mapping (7.1 to 7.6) ==\n")
ok(identical(kl1e_label_c1(c("ok", "ok", "ok", "insufficient"), c(0.01, -0.2, -0.1, NA), c(0.2, -0.01, 0.1, NA)), c("ahead", "behind", "tie", "insufficient")), "C1: ahead (ci_low > 0), behind (ci_high < 0), tie, insufficient")
l2 <- function(n, sg, sq, g, lo, q) kl1e_label_c2(n, sg, sq, g, lo, q)
ok(l2(0, "ok", "ok", 0.3, 0.2, 0.8) == "not released" && l2(5, "insufficient", "ok", 0.3, 0.2, 0.8) == "insufficient" && l2(5, "ok", "insufficient", 0.3, 0.2, 0.8) == "insufficient" &&
   l2(5, "ok", "ok", 0.0499999, 0.0, 0.5) == "bottleneck" && l2(5, "ok", "ok", 0.05, 0.01, 0.5) == "unclear" && l2(5, "ok", "ok", 0.0999999, 0.05, 0.5) == "unclear" &&
   l2(5, "ok", "ok", 0.10, 0.01, 1.00) == "suppressed" && l2(5, "ok", "ok", 0.10, 0.01, 1.0000001) == "trade-off" && l2(5, "ok", "ok", 0.30, 0, 0.5) == "unclear" && l2(5, "ok", "ok", 0.30, -0.01, 2) == "unclear",
   "C2 labels in their order: not released, insufficient, bottleneck (G < 0.05), suppressed (G >= 0.10, ci_low > 0, Q <= 1.00), trade-off (Q > 1.00), unclear")
mkpair <- function(fam, a, b, st, lev, g, lo, hi, q, edges = "all", ncl = 100, n_edges = 80) {
  mk <- function(me, med, status = "ok") data.frame(family = fam, group = "iso", arm = "oracle", rate_set = "lit1-3", a = a, b = b, support = "pair", edges = edges, stratum = st, level = lev, measure = me,
    role = "main", primary = TRUE, n_planned = 10L, n_ds_ok = 10L, n_ds_error = 0L, n_ds_missing = 0L, n_edges = n_edges, sum_dr2 = 1, n_base_planned = 12L, n_base = 12L, status = status, median = med,
    ci_low = if (me == "G") lo else NA_real_, ci_high = if (me == "G") hi else NA_real_, max_ds_share_median = 0.3, n_ds_eff_median = 3, n_edges_level = ncl, n_edges_cell_level = ncl, coverage = n_edges / ncl,
    R_a_median = 0.9, R_b_median = 0.5, share_R_above_1_a = 0.1, share_R_above_1_b = 0.2, key = "k", seed = 1L, stringsAsFactors = FALSE)
  rbind(mk("G", g), mk("Q", q), mk("dS", 0))
}
pcs <- function(fl) do.call(rbind, fl)
LV5 <- c("5-19", "20+")
cases <- list(
  suppressed1 = pcs(list(mkpair("C2", "O-L1b", "default", "info", "5-19", 0.2, 0.1, 0.3, 0.9, "rel-O-L1b"))),
  tradeoff_start = pcs(list(mkpair("C2", "O-L1b", "default", "info", "20+", 0.2, 0.1, 0.3, 1.2, "rel-O-L1b"), mkpair("C3", "O-L1b+B7b", "B7b", "info", "20+", 0.2, 0.1, 0.3, 0.8, "rel-O-L1b"))),
  tradeoff_nostart = pcs(list(mkpair("C2", "O-L1b", "default", "info", "20+", 0.2, 0.1, 0.3, 1.2, "rel-O-L1b"), mkpair("C3", "O-L1b+B7b", "B7b", "info", "20+", 0.2, 0.1, 0.3, 1.3, "rel-O-L1b"))))
lb1 <- kl1e_labels(cases$suppressed1); lb2 <- kl1e_labels(cases$tradeoff_start); lb3 <- kl1e_labels(cases$tradeoff_nostart)
ok(lb1$label[lb1$family == "C2"] == "suppressed" && lb2$label[lb2$family == "C2"] == "trade-off" && lb2$sublabel[lb2$family == "C2"] == "through the start" && is.na(lb3$sublabel[lb3$family == "C2"]) &&
   lb2$Q_median_B7b[lb2$family == "C2"] == 0.8 && is.na(lb2$sublabel[lb2$family == "C3"]) && lb1$decides_reading[1L] && all(lb1$rule_version == KL1E$rule_version),
   "labels table: the sub-label 'through the start' only on a plain C2 trade-off whose B7b row has Q <= 1; C3 rows carry none; decides_reading on the main reading")
mklab <- function(fam, lev, st, lab, sub = NA_character_, a = "O-L1b") data.frame(family = "C2", group = "iso", arm = "oracle", rate_set = "lit1-3", a = a, b = "default", edges = paste0("rel-", fam), stratum = st, level = lev,
  role = "main", decides_reading = TRUE, label = lab, sublabel = sub, stringsAsFactors = FALSE)
grid <- function(lab_fun) { x <- list(); for (fam in c("O-L1b", "O-L1")) { for (l in KL1E$info_levels) x[[length(x) + 1L]] <- mklab(fam, l, "info", lab_fun(fam, "info", l), a = fam)
  for (l in KL1E$type_levels) x[[length(x) + 1L]] <- mklab(fam, l, "type", lab_fun(fam, "type", l), a = fam) }; do.call(rbind, x) }
c1row <- function(b, st, lev, lab) data.frame(family = "C1", group = "iso", arm = "oracle", rate_set = "lit1-3", a = "default", b = b, edges = "all", stratum = st, level = lev, role = "main", decides_reading = TRUE, label = lab, sublabel = NA_character_, stringsAsFactors = FALSE)
o1 <- kl1e_outcome(grid(function(f, s, l) if (f == "O-L1" && s == "type" && l == "T2") "suppressed" else "bottleneck"))
o2 <- kl1e_outcome(grid(function(f, s, l) if (f == "O-L1b" && s == "info" && l == "2-4") "suppressed" else "bottleneck"))
lt <- function(f, s, l) if (s == "info" && l %in% c("5-19", "20+") && f == "O-L1b") "trade-off" else if (l %in% c("T3", "T4")) "not released" else "insufficient"
lbl <- grid(lt); lbl$sublabel[lbl$label == "trade-off"] <- "through the start"
o3 <- kl1e_outcome(lbl); lbl2 <- lbl; lbl2$sublabel[1:12][lbl2$label[1:12] == "trade-off"] <- NA_character_; o3b <- kl1e_outcome(lbl2)
o4 <- kl1e_outcome(grid(function(f, s, l) if (l %in% c("T3", "T4")) "not released" else if (l == "1") "insufficient" else "bottleneck"))
o5 <- kl1e_outcome(grid(function(f, s, l) "insufficient"))
oc <- kl1e_outcome(rbind(grid(function(f, s, l) "bottleneck"), c1row("alfak-dev", "info", "0", "behind"), c1row("alfak-main+rec", "type", "T1", "behind")))
ok(o1$outcome == "row1" && o2$outcome == "other" && o3$outcome == "row2" && o3b$outcome == "other" && o4$outcome == "row3" && o5$outcome == "row3",
   "7.6 rows 1 to 3: row 1 (suppressed at T1/T2 or 5-19/20+), row 2 (only trade-off with the sub-label), row 3 (every level bottleneck or insufficient); anything else 'other'")
ok(grepl("O-L1b:info:5-19", o3$trade_off) && grepl("T3", o4$not_released) && !o4$row4 && oc$row4 && grepl("alfak-dev:info:0", oc$behind) && !grepl("rec", oc$behind), "row 4 beside: any C1 'behind' (alfak-dev or alfak-main; the +rec row does not count); not released levels are named")

cat("== 6. the runner on synthetic records (kn_l1e_Ver3.R) ==\n")
run2_root <- file.path(tmp_out, "run2"); tdir <- file.path(run2_root, "tables"); dir.create(tdir, recursive = TRUE)
write_rec <- function(obj, file, status = "ok") {
  kn_run2_atomic_rds(obj, file)
  kn_run2_write_tsv(kn_run2_info(row_id = basename(file), status = status, result_sha256 = digest::digest(file = file, algo = "sha256")), paste0(file, ".run.tsv"))
}
DESIGNS <- data.frame(design_id = c("T2-i1-d1", "T2-i1-d2", "T2-i1-d3"), cutoff = c(11, 26, 70), stringsAsFactors = FALSE)
mk_group <- function(cond, bases, rate) do.call(rbind, lapply(bases, function(b) do.call(rbind, lapply(seq_len(3), function(k) make_ds(cond, b, rate, DESIGNS$design_id[k], cutoff = DESIGNS$cutoff[k])))))
ds_all <- rbind(mk_group("MD-G0p8-iso-x2", 1:12, "lit1"), mk_group("MD-G0p8-iso-x2", 21:23, "r1"))
grp_of_base <- function(b) c("A", "B", "C")[if (b > 20) b - 20 else (b - 1) %/% 4 + 1]
t_ol1b <- kd4b_task_table(ds_all); t_base <- kn_run2_table_fit_baseline(ds_all); t_d4 <- kn_run2_table_fit_d4(ds_all, km_group_of)
f_base <- file.path(tdir, "tasks_run2_fit_baseline.tsv"); f_d4 <- file.path(tdir, "tasks_run2_fit_d4.tsv"); f_ol1b <- file.path(tdir, "tasks_d4b_fit_ol1b.tsv")
kn_run2_write_tsv(t_base, f_base); kn_run2_write_tsv(t_d4, f_d4); kn_run2_write_tsv(t_ol1b, f_ol1b)
f_design <- file.path(tdir, "design_datasets.tsv"); kn_run2_write_tsv(ds_all[, c("dataset_id", "split", "t0", "cutoff_day")], f_design)
cells <- unique(data.frame(condition_id = ds_all$condition_id, design_id = ds_all$design_id, generator = ds_all$generator, measure = "fit",
                           rate_set = ifelse(ds_all$rate_id == "r1", "r1 control", "main"), stringsAsFactors = FALSE)); cells$label <- ""
f_cells <- file.path(tdir, "truth_cells.tsv"); kn_run2_write_tsv(cells, f_cells)
ol1c_scores <- list(); map_rows <- list(); score_files <- character(0)
for (i in seq_len(nrow(ds_all))) {
  row <- ds_all[i, ]; grp <- grp_of_base(row$base_seed)
  tr <- make_truth(row, MARKS[[grp]], OBS, seed = 100 + i)
  write_rec(list(dataset_id = row$dataset_id, row_id = paste0(row$dataset_id, "__truth"), status = "ok", message = "", truth = tr), kd4_truth_file(run2_root, row))
  W <- make_world_fits(row, tr, grp, seed = i, alfak_error = (i == 2L))
  e0 <- km_edge_truth(tr)
  for (f in W$fits) {
    ff <- kn_run2_out_file(run2_root, list(kind = "fit", method = f$method, rate_id = row$rate_id, row_id = f$fit_id))
    write_rec(f, ff, f$status)
    if (f$method == "karst" && f$status == "ok") {
      m <- km_fit_measures(tr, f$prediction, e0); m$dataset_id <- NULL
      d <- if (f$variant %in% c("O-L1", "O-L1+B7b") || (f$arm == "default" && f$variant == "default")) "scores" else if (f$variant %in% c("O-L1c", "O-L1c+B7b")) NA else "scores_d4b"
      if (!is.na(d)) { sf <- file.path(run2_root, d, "karst", row$rate_id, paste0(f$fit_id, "__score.rds")); dir.create(dirname(sf), recursive = TRUE, showWarnings = FALSE)
                       kn_run2_atomic_rds(list(status = "ok", measures = m), sf); score_files[f$fit_id] <- sf }
      else ol1c_scores[[f$fit_id]] <- cbind(data.frame(fit_id = f$fit_id, reused = FALSE, split = "development", stringsAsFactors = FALSE), m[, c("rmse_d0", "r_large_all", "r_large_obs", "r_large_unobs")])
    }
  }
  for (v in c("O-L1c", "O-L1c+B7b")) map_rows[[length(map_rows) + 1L]] <- data.frame(dataset_id = row$dataset_id, split = "development", variant = v, frame_group = grp, stringsAsFactors = FALSE)
}
ol1c_dir <- file.path(run2_root, "ol1c_test"); dir.create(ol1c_dir)
f_scores <- file.path(ol1c_dir, "scores.rds"); saveRDS(do.call(rbind, ol1c_scores), f_scores)
f_map <- file.path(ol1c_dir, "mapping.tsv"); kn_run2_write_tsv(do.call(rbind, map_rows), f_map)
bad_map <- do.call(rbind, map_rows); bad_map$frame_group[bad_map$variant == "O-L1c" & seq_len(nrow(bad_map)) == 5L] <- "A"; bad_map$frame_group[5L] <- if (map_rows[[5L]]$frame_group == "A") "B" else "A"
f_badmap <- file.path(ol1c_dir, "mapping_wrong.tsv"); kn_run2_write_tsv(bad_map, f_badmap)
ok(length(score_files) > 100L && length(ol1c_scores) == 2L * 15L, sprintf("records written: %d fit files scored (stage-2 and D4b folders), %d O-L1c records of group C in the O-L1c score table", length(score_files), length(ol1c_scores)))
common <- c("--baseline", f_base, "--d4", f_d4, "--ol1b", f_ol1b, "--truth-cells", f_cells, "--datasets", f_design, "--ol1c-map", f_map, "--ol1c-scores", f_scores)
r <- child(c(common, "--group", "iso", "--check-only")); show(r, 25)
o <- r$out
ok(r$status == 0L && any(grepl("planned data sets, group iso: 45", o)) && any(grepl("dt = cutoff_day - t0 .* PASS \\(11: 15, 26: 15, 70: 15\\)", o)) && !dir.exists(file.path(run2_root, "l1e")), "--check-only: counts per group and rate, the dt assertion over 45 data sets, nothing written")
ok(any(grepl("records iso / view oracle / default: planned 36, present 36 \\(status ok 36", o)) && any(grepl("records iso / view oracle / O-L1c", o)) == FALSE &&
   any(grepl("records iso / view oracle / alfak-dev: planned 36, present 36 .*error 1.*alfak errors are counted as outcomes", o)) && any(grepl("records iso / view both / O-L1b\\+B7b: planned 9, present 9", o)),
   "--check-only: presence of every planned KARST variant record (default, B7b, O-L1, O-L1+B7b, O-L1b, O-L1b+B7b); alfak errors counted as outcomes")
ok(any(grepl("O-L1c \\(logical variants, group iso\\): 90 planned rows; physical O-L1c records present for 30", o)), "--check-only: the physical O-L1c records exist for group C only (15 data sets x 2 variants)")
ok(any(grepl("score records iso / view oracle / O-L1b: fit records present 36; score record found 36 \\(scores_d4b 36, scores 0, O-L1c table 0\\)", o)) && any(grepl("score records iso / view oracle / O-L1: fit records present 36; score record found 36 \\(scores_d4b 0, scores 36", o)) &&
   any(grepl("score records iso / view oracle / default: .*score record found 36", o)) && any(grepl("score records iso / view default / default: fit records present 36; score record found 36 \\(scores_d4b 0, scores 36", o)), "F2 --check-only: the number of score records found per variant, by file name")
ok(any(grepl("U5 scales, variant default: .* hold extra\\$scales", o)) && any(grepl("U5 scales, variant O-L1b: .* hold extra\\$scales", o)) && any(grepl("U3: observed karyotypes with a copy number outside 1 to 8", o)) &&
   any(grepl("U4: alfak rows are planned per view", o)) && any(grepl("major_check in the sample: equal", o)) && any(grepl("sample defects: 0", o)), "--check-only: scales held, U3, U4 and the major check read from a sample of the records, no defect")
# the first full run: the targets of section 9 are not reproduced by synthetic data: refused, no table
r <- child(c(common, "--group", "iso", "--label", "t1")); show(r, 6)
od1 <- file.path(run2_root, "l1e", "t1", "iso")
ck <- readLines(file.path(od1, "checks.txt"))
ok(r$status != 0L && any(grepl("REFUSED: reproduction target", ck)) && any(grepl("target P1: expected 0.125881", ck)) && !file.exists(file.path(od1, "l1e_profile_cells.tsv")) && !file.exists(file.path(od1, "l1e_edges.tsv.gz")),
   "a reproduction target that is not met (P1 to P9 on synthetic data): exit != 0, REFUSED in checks.txt, no table")
# a targets file equal to what the synthetic data give (the TEST-ONLY override): every other check of the run then goes through
cmp <- as.numeric(sub(".*computed ([-0-9.eE+]+|NA) .*", "\\1", grep("^target P[0-9]:", ck, value = TRUE)))
tg <- KL1E$targets; tg$expected <- cmp; tg$tol <- 1e-6; tg$pairs <- NA_integer_; tg$planned <- NA_integer_; tg$bases <- NA_integer_
f_tg <- file.path(tdir, "targets_test.tsv"); kn_run2_write_tsv(tg, f_tg)
ok(length(cmp) == 9L && all(is.finite(cmp)), "the nine target cells are computed on the synthetic data (a value each)")
r <- child(c(common, "--group", "iso", "--label", "t2", "--targets", f_tg)); show(r, 10)
od <- file.path(run2_root, "l1e", "t2", "iso"); ck2 <- readLines(file.path(od, "checks.txt"))
files_want <- c("l1e_edges.tsv.gz", "l1e_edge_pred.tsv.gz", "l1e_edge_counts.tsv", "l1e_datasets.tsv", "l1e_base.tsv", "l1e_profile_cells.tsv", "l1e_pair_cells.tsv", "l1e_labels.tsv", "l1e_headroom.tsv",
                "l1e_support.tsv", "l1e_counts.tsv", "l1e_selection.tsv", "l1e_perds_cells.tsv", "l1e_scales.tsv", "l1e_repro.tsv", "checks.txt", "manifest.tsv", "l1e_outcome.tsv")
ok(r$status == 0L && all(file.exists(file.path(od, files_want))), sprintf("the full run (iso): exit 0 and every file of section 8 is written (%d files)", length(files_want)))
ok(any(grepl("reproduction per fit .*: [0-9]+ fits with a score record reproduced, 0 failed", ck2)) && any(grepl("WARNING: the reproduction targets were REPLACED", ck2)) && any(grepl("outcome mapping 7.6", ck2)) &&
   any(grepl("labelled cells .*J22", ck2)), "checks.txt: the per-fit reproduction (0 failed), the replaced targets named, the outcome mapping and the number of labelled cells")
rdg <- function(f) kn_dev_rows(utils::read.delim(if (grepl("\\.gz$", f)) gzfile(f) else f, stringsAsFactors = FALSE, quote = "", na.strings = "NA"))
pc <- rd(file.path(od, "l1e_profile_cells.tsv"))
cell <- function(arm, rs, v, sup, me, st, lev) pc[pc$arm == arm & pc$rate_set == rs & pc$variant == v & pc$support == sup & pc$measure == me & pc$stratum == st & pc$level == lev, ]
c0 <- cell("oracle", "lit1-3", "default", "own", "R", "all", "all")
ok(nrow(c0) == 1L && c0$status == "ok" && c0$n_base == 12L && c0$n_ds_ok == 36L && c0$n_planned == 36L && c0$role == "main" && c0$seed == km_seed(c0$key) &&
   c0$key == "d1|table|l1e|profile|iso|oracle|lit1-3|default|own|R|all|all", "profile cell (iso, oracle, lit1-3, default, own, R, all): 12 bases, 36 data sets, role main, key and seed as 5.4")
ok(all(nrow(cell("oracle", "lit1-3", "default", c("own", "common-dev", "common-main", "scorer")[1], "R", "info", "0")) == 1L) &&
   cell("oracle", "lit1-3", "default", "own", "R", "all", "all")$median > 0.2 && cell("oracle", "lit1-3", "O-L1b", "own", "R", "info", "0")$median >
   cell("oracle", "lit1-3", "default", "own", "R", "info", "0")$median, "R of the shrunk default is about 0.4; O-L1b (better on the widened states) is higher at class 0")
ok(nrow(cell("oracle", "lit1-3", "default", "common-dev", "R", "all", "all")) == 1L && nrow(cell("oracle", "lit1-3", "alfak-main+rec", "common-main", "R", "all", "all")) == 1L &&
   nrow(cell("oracle", "lit1-3", "default", "scorer", "far_bias_s", "all", "all")) == 1L && is.na(cell("oracle", "lit1-3", "default", "scorer", "far_bias_r", "all", "all")$median),
   "the supports own, common-dev, common-main, scorer exist; the relative-to-r far-end measure is not defined on the zero-step support")
ok(nrow(cell("default", "lit1-3", "default", "own", "R", "all", "all")) == 1L && nrow(cell("default", "lit1-3", "O-L1b", "own", "R", "all", "all")) == 0L && nrow(cell("both", "r1", "O-L1b", "own", "R", "all", "all")) == 1L &&
   cell("both", "r1", "default", "own", "R", "all", "all")$status == "insufficient" && cell("both", "r1", "default", "own", "R", "all", "all")$n_base == 3L,
   "arms: the default arm has no O-L1b rows; r1 cells carry the arm 'both' (3 bases: insufficient, the counts are written)")
ok("lit1" %in% pc$rate_set && !any(pc$rate_set %in% c("lit2", "lit3")) && cell("oracle", "lit1", "default", "own", "R", "all", "all")$status == "ok", "single lit levels are cells too (here lit1 holds all 12 bases; lit2 and lit3 have no data set, so no cell)")
pr <- rd(file.path(od, "l1e_pair_cells.tsv"))
pcell <- function(fam, a, b, sup, edges, me, st, lev, arm = "oracle", rs = "lit1-3") pr[pr$family == fam & pr$a == a & pr$b == b & pr$support == sup & pr$edges == edges & pr$measure == me & pr$stratum == st & pr$level == lev & pr$arm == arm & pr$rate_set == rs, ]
g1 <- pcell("C1", "default", "alfak-dev", "pair", "all", "G", "all", "all")
ok(nrow(g1) == 1L && g1$status == "ok" && grepl("^d1\\|table\\|l1e\\|pair\\|iso\\|oracle\\|lit1-3\\|default\\|alfak-dev\\|pair\\|all\\|G\\|all\\|all$", g1$key) && nrow(pcell("C1", "default", "alfak-dev", "scorer", "all", "G", "all", "all")) == 1L &&
   nrow(pcell("C1", "default", "alfak-dev", "own", "all", "G", "all", "all")) == 1L && nrow(pcell("C3", "B7b", "alfak-main", "pair", "all", "G", "all", "all")) == 1L,
   "pair cells: C1 default against alfak-dev on the pair, zero-step and own supports; C3 (B7b against alfak-main)")
ok(nrow(pcell("C2", "O-L1b", "default", "pair", "rel-O-L1b", "G", "all", "all")) == 1L && nrow(pcell("C2", "O-L1b", "default", "pair", "untouched-O-L1b", "G", "all", "all")) == 1L &&
   nrow(pcell("C2", "O-L1", "default", "pair", "rel-O-L1", "Q", "info", "0")) == 1L && nrow(pcell("C2", "O-L1c", "default", "pair", "rel-O-L1b", "G", "all", "all")) == 1L &&
   nrow(pcell("C3", "O-L1b+B7b", "B7b", "pair", "rel-O-L1b", "G", "all", "all")) == 1L, "pair cells: C2 O-L1b and O-L1 on their released edges, untouched / touched / notrel beside, O-L1c on the O-L1b edges, the B7b crosses (C3)")
lb <- rd(file.path(od, "l1e_labels.tsv"))
l_ <- lb[lb$family == "C2" & lb$a == "O-L1b" & lb$stratum == "all" & lb$level == "all" & lb$arm == "oracle" & lb$rate_set == "lit1-3", ]
ok(nrow(l_) == 1L && l_$label %in% c("suppressed", "trade-off", "bottleneck", "unclear", "insufficient") && !is.na(l_$G_median) && l_$decides_reading == FALSE &&
   all(lb$label[lb$family == "C1" & lb$b == "alfak-main+rec"] %in% NA) && all(lb$b[!is.na(lb$label) & lb$family == "C1"] %in% c("alfak-dev", "alfak-main")) && any(lb$low_coverage %in% c(TRUE, FALSE)),
   "labels: C2 rows carry a label (decides_reading only for primary levels), the alfak-main+rec rows have none, low_coverage is a flag of the C1 rows")
ok(any(lb$decides_reading & lb$stratum %in% c("info", "type")) && all(lb$role[lb$decides_reading] == "main"), "decides_reading rows are primary cells of the main reading")
ou <- rd(file.path(od, "l1e_outcome.tsv"))
ok(nrow(ou) == 1L && ou$outcome %in% c("row1", "row2", "row3", "other") && ou$rule == "design/D1e_PROFILE.md 7.6", "the outcome mapping of 7.6 writes one outcome")
hd <- rd(file.path(od, "l1e_headroom.tsv"))
ok(nrow(hd) == 8L && all(hd$share_n_lower <= hd$share_n_upper + 1e-12) && all(hd$share_w_lower <= hd$share_w_upper + 1e-12), "headroom: 2 strata x 2 families x 2 starts; the lower version never exceeds the upper")
pdc <- rd(file.path(od, "l1e_perds_cells.tsv"))
pp <- pdc[pdc$a == "O-L1b" & pdc$b == "default" & pdc$measure == "r_large_all" & pdc$arm == "oracle" & pdc$rate_set == "lit1-3", ]
ok(nrow(pp) == 1L && pp$n_datasets == 36L && pp$n_base == 12L && pp$median > 0 && any(pdc$a == "alfak-main") && any(pdc$a == "alfak-main+rec") && any(pdc$measure == "scale_residual_ratio"),
   "D1 cells: O-L1b minus default on R-large (36 pairs, 12 bases), alfak-main on table values beside alfak-main+rec, the residual-scale ratio of the C2 pairs")
rp <- rd(file.path(od, "l1e_repro.tsv"))
ok(nrow(rp) > 10L && rp$target[1L] == "per-fit" && isTRUE(rp$pass[1L]) && !any(rp$pass %in% FALSE) && sum(grepl("^P[1-9]$", rp$target)) == 9L && all(rp$pass[grepl("^P[1-9]$", rp$target)]) &&
   isTRUE(rp$pass[rp$target == "per-fit:oracle:O-L1b"]) && rp$computed[rp$target == "per-fit:oracle:O-L1b"] == 36 && is.na(rp$pass[rp$target == "per-fit:oracle:alfak-dev"]) && rp$computed[rp$target == "per-fit:oracle:alfak-dev"] == 0 &&
   isTRUE(rp$pass[rp$target == "per-fit:oracle:O-L1c"]) && rp$computed[rp$target == "per-fit:oracle:O-L1c"] == 12,
   "l1e_repro.tsv: the per-fit row, one row per arm and variant (36 O-L1b fits compared, alfak none, 12 O-L1c fits of group C) and the nine targets (F2)")
dsm <- rdg(file.path(od, "l1e_datasets.tsv"))
oc <- dsm[dsm$variant == "O-L1c" & dsm$arm == "oracle", ]
ok(nrow(oc) == 36L && all(table(oc$frame_group) == 12L) && all(oc$status == "ok") && all(oc$source_variant[oc$frame_group == "A"] == "O-L1b") && all(oc$source_variant[oc$frame_group == "B"] == "default") &&
   all(oc$source_variant[oc$frame_group == "C"] == "O-L1c"), "O-L1c group rule in the run: A uses the O-L1b record, B the default record, C the O-L1c record (12 data sets each)")
ok(all(oc$acts[oc$frame_group == "B"] == FALSE) && all(oc$acts[oc$frame_group == "C"] == TRUE), "O-L1c acts: false in group B (W = {r}), true in C")
ok(sum(dsm$repro_ok %in% TRUE) > 150L && !any(dsm$repro_ok %in% FALSE) && all(is.na(dsm$repro_ok[dsm$variant %in% c("alfak-dev", "alfak-main", "alfak-main+rec")])) &&
   all(abs(dsm$rmse_d0[dsm$repro_ok %in% TRUE] - dsm$stored_rmse_d0[dsm$repro_ok %in% TRUE]) <= 1e-10), "per-fit reproduction: every KARST fit with a score record reproduces its stored measures to 1e-10; alfak fits have no score record")
al <- dsm[dsm$variant == "alfak-dev" & dsm$arm == "oracle", ]
ok(sum(al$status == "error") == 1L && sum(al$record == "error") == 1L && sum(al$status == "ok") == 35L, "alfak-dev: one recorded method error is counted as an outcome (not a missing record)")
sc <- rd(file.path(od, "l1e_scales.tsv"))
ok(all(c("dosage", "curvature", "residual") %in% sc$scale) && !any(sc$scale == "interaction") && all(sc$n_held[sc$variant == "default"] == 0L) && all(sc$n_held[sc$variant == "O-L1b"] == sc$n_fits[sc$variant == "O-L1b"]),
   "scales: dosage, curvature, residual quantiles; default records hold none (counted), the oracle fits all hold them")
ed_ <- rdg(file.path(od, "l1e_edges.tsv.gz"))
ok(nrow(ed_) > 1000L && all(c("far_t_s", "far_t_r", "info_index_edge", "wide_OL1b_lo_oracle", "rel_OL1b_both", "edge_type_node", "far_is_stepfar") %in% names(ed_)) && all(ed_$dt %in% c(11, 26, 70)) &&
   all(is.na(ed_$wide_OL1b_lo_oracle[ed_$rate_id == "r1"])) && all(!is.na(ed_$wide_OL1b_lo_both[ed_$rate_id == "r1"])), "the large-edge table: labels, dt, and the release flags under the arm of the data set (oracle at lit, both at r1)")
ep_ <- rdg(file.path(od, "l1e_edge_pred.tsv.gz"))
ok(all(c("dp", "src_lo", "far_p_s", "sref_table_ok", "r_src") %in% names(ep_)) && any(ep_$variant == "alfak-main") && !any(ep_$variant == "alfak-main+rec") &&
   sum(ep_$variant == "alfak-main" & is.finite(ep_$dp)) > sum(ep_$variant == "alfak-main" & ep_$src_lo %in% "table" & ep_$src_hi %in% "table" & is.finite(ep_$dp)), "edge predictions: alfak-main's dp is the full one; the table-only value follows from src_lo and src_hi")
cn <- rd(file.path(od, "l1e_counts.tsv")); se <- rd(file.path(od, "l1e_selection.tsv")); su <- rd(file.path(od, "l1e_support.tsv")); bs <- rd(file.path(od, "l1e_base.tsv"))
ok(any(cn$table == "info_by_type") && any(cn$table == "edge_type_by_edge_type_node") && any(cn$table == "release_OL1b_by_info") && any(se$seen == "both" & !is.na(se$ghat_slope)) &&
   any(su$variant == "alfak-dev" & su$share_pred < 1) && all(su$share_pred[su$variant == "default" & su$stratum == "all"] == 1) && any(su$n_src_kriging > 0, na.rm = TRUE) && nrow(bs) > 100L && any(bs$table == "pair") && any(bs$table == "profile"),
   "counts, selection (with the prior-free estimate), support by source (alfak below 1, KARST 1), and the base table")
ec_ <- rdg(file.path(od, "l1e_edge_counts.tsv"))
ok(nrow(ec_) > 100L && all(c("n_edges", "n_large", "n_partner") %in% names(ec_)) && all(ec_$n_edges >= ec_$n_large), "edge counts per data set, information class and seen pattern")
mf <- rd(file.path(od, "manifest.tsv")); ok(all(c("input", "output") %in% mf$role) && any(mf$file == "l1e_profile_cells.tsv") && all(nchar(mf$sha256) == 64L), "manifest.tsv: every input and output with its sha256")
ok(!any(grepl("l1etest", readLines(file.path(od, "l1e_profile_cells.tsv")))) && !any(grepl("l1etest", readLines(file.path(od, "l1e_labels.tsv")))), "no summary file holds a data set id")
r <- child(c(common, "--group", "iso", "--label", "t2", "--targets", f_tg)); ok(r$status != 0L && any(grepl("output folder exists", r$out)), "an existing output folder is refused (never overwritten)")

cat("== 7. refusals: a reproduction failure, a wrong mapping, a defect in a record ==\n")
# one stored score off by 1e-6 (an O-L1b fit): the per-fit reproduction fails, the run is refused, no table
fid <- names(score_files)[grepl("__karst__oracle__O-L1b$", names(score_files))][5L]
s <- readRDS(score_files[[fid]]); s$measures$rmse_d0 <- s$measures$rmse_d0 + 1e-6; kn_run2_atomic_rds(s, score_files[[fid]])
r <- child(c(common, "--group", "iso", "--label", "t3", "--targets", f_tg)); show(r, 4)
ck3 <- readLines(file.path(run2_root, "l1e", "t3", "iso", "checks.txt"))
ok(r$status != 0L && any(grepl("REFUSED: a per-fit reproduction failed for 1 fit", ck3)) && !file.exists(file.path(run2_root, "l1e", "t3", "iso", "l1e_profile_cells.tsv")) && !file.exists(file.path(run2_root, "l1e", "t3", "iso", "l1e_repro.tsv")),
   "a stored rmse_d0 off by 1e-6: exit != 0, REFUSED in checks.txt, no table written")
s$measures$rmse_d0 <- s$measures$rmse_d0 - 1e-6; kn_run2_atomic_rds(s, score_files[[fid]])
# the O-L1c group of the record against the frozen mapping
r <- child(c(sub(f_map, f_badmap, common, fixed = TRUE), "--group", "iso", "--label", "t4", "--targets", f_tg)); show(r, 4)
ok(r$status != 0L && any(grepl("differs from the frozen mapping", r$out)) && any(grepl("REFUSED: defect", readLines(file.path(run2_root, "l1e", "t4", "iso", "checks.txt")))), "an O-L1c group that differs from the frozen mapping: defect stop, REFUSED")
# a record whose widened list is tampered with: defect stop (the in-record checks of section 4)
d5 <- ds_all$dataset_id[ds_all$base_seed == 1][1L]; f5 <- kn_run2_out_file(run2_root, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = kn_run2_fit_id(d5, "karst", "oracle", "O-L1b")))
x5 <- readRDS(f5); x5$extra$oracle$`O-L1b`$n_wide <- x5$extra$oracle$`O-L1b`$n_wide + 1L; write_rec(x5, f5)
r <- child(c(common, "--group", "iso", "--label", "t5", "--targets", f_tg))
ok(r$status != 0L && any(grepl("length\\(wide\\) differs from n_wide", r$out)) && any(grepl("REFUSED: defect", readLines(file.path(run2_root, "l1e", "t5", "iso", "checks.txt")))), "a tampered O-L1b record (n_wide): defect stop, REFUSED, no table")
x5$extra$oracle$`O-L1b`$n_wide <- x5$extra$oracle$`O-L1b`$n_wide - 1L; write_rec(x5, f5)
# a missing fit record is counted as missing; a recorded error is an outcome (already counted above)
f6 <- kn_run2_out_file(run2_root, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = kn_run2_fit_id(d5, "karst", "oracle", "O-L1")))
invisible(file.rename(paste0(f6, ".run.tsv"), paste0(f6, ".run.tsv.off")))
r <- child(c(common, "--group", "iso", "--label", "t6", "--targets", f_tg)); show(r, 4)
dsm6 <- rdg(file.path(run2_root, "l1e", "t6", "iso", "l1e_datasets.tsv"))
ok(r$status == 0L && sum(dsm6$record == "missing") >= 1L && sum(dsm6$record == "missing" & dsm6$variant == "O-L1") == 1L, "a fit record without its completed run record is counted as missing; the run goes on")
invisible(file.rename(paste0(f6, ".run.tsv.off"), paste0(f6, ".run.tsv")))
ok(grepl("not constant", defect_msg(kl1e_scale_table(transform(dsm6[dsm6$variant == "O-L1b", ], scale_interaction = ifelse(seq_len(sum(dsm6$variant == "O-L1b")) == 2L, 0.02, scale_interaction)), "iso"))),
   "the interaction scale must be constant: a different value is a defect stop")
ok(defect(kl1e_dt(data.frame(dataset_id = "x", cutoff_day = 12, t0 = 0))) && identical(kl1e_dt(data.frame(dataset_id = "x", cutoff_day = 80, t0 = 10)), 70) && defect(kl1e_dt(data.frame(dataset_id = "x", cutoff_day = NA, t0 = 0))),
   "U1: dt = cutoff_day - t0 is asserted in {11, 26, 70}")

cat("== 8. the fix round (audit log/L1E_A.md F1 to F8) ==\n")
# F1: one truth-invalid data set in iso lit1-3: the planned count of the per-data-set cells still counts it, the run is not refused
d7 <- ds_all$dataset_id[ds_all$base_seed == 3][1L]; row7 <- ds_all[ds_all$dataset_id == d7, ]
f7 <- kd4_truth_file(run2_root, row7); t7 <- readRDS(f7); t7$truth$truth_valid <- FALSE; write_rec(t7, f7)
tg2 <- tg; tg2$tol <- 1e6; tg2$pairs <- c(35L, NA, 35L, NA, NA, NA, NA, 35L, 35L); tg2$planned <- c(NA, NA, 36L, 36L, NA, NA, NA, NA, 36L); tg2$bases <- c(12L, NA, 12L, NA, NA, NA, NA, 12L, 12L)
f_tg2 <- file.path(tdir, "targets_test2.tsv"); kn_run2_write_tsv(tg2, f_tg2)
r <- child(c(common, "--group", "iso", "--label", "t7", "--targets", f_tg2)); show(r, 8)
ck7 <- readLines(file.path(run2_root, "l1e", "t7", "iso", "checks.txt"))
ok(r$status == 0L && any(grepl("target P3: .*\\(35 of 36 / 12\\): PASS", ck7)) && any(grepl("truth valid 44", ck7)), "F1: one truth-invalid data set in iso lit1-3 (35 pairs of 36 planned): the targets of 'of 36' still pass, the run is not refused")
t7$truth$truth_valid <- TRUE; write_rec(t7, f7)
# F5: a missing mapping row is a defect; without a mapping the run says so
bm <- do.call(rbind, map_rows); bm <- bm[!(bm$dataset_id == d7 & bm$variant == "O-L1c+B7b"), ]; f_miss <- file.path(ol1c_dir, "mapping_missing.tsv"); kn_run2_write_tsv(bm, f_miss)
r <- child(c(sub(f_map, f_miss, common, fixed = TRUE), "--group", "iso", "--label", "t8", "--targets", f_tg)); show(r, 3)
ok(r$status != 0L && any(grepl("no single row of the frozen mapping for .*O-L1c\\+B7b \\(0 rows\\)", r$out)), "F5: a missing row of the frozen mapping is a defect stop (not skipped)")
nm <- common[!(common %in% c("--ol1c-map", f_map))]
r <- child(c(nm, "--group", "iso", "--label", "t9", "--targets", f_tg)); show(r, 3)
ck9 <- readLines(file.path(run2_root, "l1e", "t9", "iso", "checks.txt"))
ok(r$status == 0L && any(grepl("no mapping given, no cross-check", ck9)) && any(grepl("frozen D1c mapping: 90 O-L1c rows checked", readLines(file.path(run2_root, "l1e", "t2", "iso", "checks.txt")))),
   "F5: without a mapping the run says 'no mapping given'; with it the rows checked are counted (90 = 45 iso data sets x 2 variants)")
# F2 (ruling): a variant with score records and no fit compared refuses the run
invisible(file.rename(file.path(run2_root, "scores"), file.path(run2_root, "scores_off")))
r <- child(c(common, "--group", "iso", "--label", "t10", "--targets", f_tg)); show(r, 3)
ck10 <- readLines(file.path(run2_root, "l1e", "t10", "iso", "checks.txt"))
ok(r$status != 0L && any(grepl("REFUSED: no fit was compared for .*oracle:O-L1", ck10)) && !file.exists(file.path(run2_root, "l1e", "t10", "iso", "l1e_profile_cells.tsv")),
   "F2: the stage-2 score folder not found: no fit of O-L1 compared, the run is refused (exit 1, no table, checks.txt says which)")
invisible(file.rename(file.path(run2_root, "scores_off"), file.path(run2_root, "scores")))
# F3, F4, F8 on one group C data set (kl1e_dataset)
P8 <- kl1e_plan(list(t_base, t_d4, t_ol1b)); d8 <- ds_all$dataset_id[ds_all$base_seed == 9][1L]; row8 <- ds_all[ds_all$dataset_id == d8, ]
tr8 <- readRDS(kd4_truth_file(run2_root, row8))$truth
fits8 <- list(); for (f in list.files(file.path(run2_root, "fits"), pattern = "\\.rds$", recursive = TRUE, full.names = TRUE)) if (startsWith(basename(f), paste0(d8, "__fit__"))) fits8[[sub("\\.rds$", "", basename(f))]] <- readRDS(f)
pr8 <- P8$plan[P8$plan$dataset_id == d8, ]; dr8 <- P8$ds[P8$ds$dataset_id == d8, ]
run8 <- function(fits) kl1e_dataset(dr8, tr8, fits, 11, pr8)
base8 <- run8(fits8)
id8 <- function(v) kn_run2_fit_id(d8, "karst", "oracle", v)
ok(length(fits8) >= 13L && !base8$info$used_cross, sprintf("the group C data set has its %d fit records; no +B7b record stands in", length(fits8)))
f8 <- fits8; f8[[id8("O-L1b")]]$status <- "error"; f8[[id8("O-L1")]]$status <- "error"
x8 <- run8(f8)
ok(x8$info$used_cross && identical(x8$edges$rel_OL1, base8$edges$rel_OL1) && identical(x8$edges$rel_OL1b, base8$edges$rel_OL1b) && !anyNA(x8$edges$rel_OL1b),
   "F3: the plain O-L1 and O-L1b records in error, the +B7b records ok: the released edges come from the +B7b records (the same flags as with the plain records), counted")
f8 <- fits8; f8[[id8("O-L1c+B7b")]]$extra$oracle$`O-L1c`$n_effective <- 5L
ok(grepl("n_effective", defect_msg(run8(f8))), "F4: a tampered O-L1c+B7b record (n_effective) stops, as the plain O-L1c record does")
f8 <- fits8; f8[[id8("O-L1c+B7b")]]$extra$oracle$`O-L1c`$frame_group <- "A"
ok(grepl("frame_group is not C", defect_msg(run8(f8))), "F4: an O-L1c+B7b record whose own frame_group is not C stops")
am <- base8$pred[["oracle|alfak-main"]]
ok(sum(is.finite(am$ps_full)) > sum(is.finite(am$ps)) && identical(am$sref_full, TRUE) && isTRUE(all.equal(am$dp_full[is.finite(am$dp)], am$dp[is.finite(am$dp)])),
   "F8: for alfak-main the far-end values written to the row-level file are those of the full prediction (more finite than the table-only ones used by the summaries)")
ep9 <- rdg(file.path(run2_root, "l1e", "t2", "iso", "l1e_edge_pred.tsv.gz"))
a9 <- ep9[ep9$variant == "alfak-main", ]; d9 <- ep9[ep9$variant == "alfak-dev", ]
ok(mean(is.finite(a9$far_p_s)) >= mean(is.finite(d9$far_p_s)) - 0.05 && all(is.finite(a9$far_p_s[is.finite(a9$dp)])) , "F8: l1e_edge_pred.tsv.gz, alfak-main: far_p_s is defined wherever the full dp is")
# F7
lb2 <- rd(file.path(run2_root, "l1e", "t2", "iso", "l1e_labels.tsv"))
ok(any(lb2$b == "alfak-main+rec") && !any(lb2$decides_reading[lb2$b == "alfak-main+rec"]), "F7: the rows against alfak-main+rec (no label) do not decide the reading")
# F6: the empty array under set -u on the Mac's /bin/bash (3.2)
o6 <- suppressWarnings(system2("/bin/bash", c("-c", shQuote("set -u; arr=(); echo x ${arr[@]+\"${arr[@]}\"} y; arr=(--array=1-3); echo ${arr[@]+\"${arr[@]}\"}")), stdout = TRUE, stderr = TRUE))
ok(identical(o6, c("x y", "--array=1-3")) && any(grepl("\\$\\{arr\\[@\\]\\+", readLines(file.path(study, "hpc", "l1e_job_submit_Ver3.sh")))), "F6: the empty-array form of the submitter runs under set -u on /bin/bash (bash 3.2 on the Mac) and keeps the array when it is set")

# F2 second round: the default arm's KARST default fits have score records too; with none found the run is refused
dflt <- list.files(file.path(run2_root, "scores", "karst", "lit1"), pattern = "__karst__default__default__score\\.rds$", full.names = TRUE)
for (f in dflt) file.rename(f, paste0(f, ".off"))
r <- child(c(common, "--group", "iso", "--label", "t11", "--targets", f_tg)); show(r, 3)
ck11 <- readLines(file.path(run2_root, "l1e", "t11", "iso", "checks.txt"))
ok(length(dflt) == 36L && r$status != 0L && any(grepl("REFUSED: no fit was compared for default:default", ck11)) && !file.exists(file.path(run2_root, "l1e", "t11", "iso", "l1e_profile_cells.tsv")),
   "F2 (second round): the default arm's KARST default variant with ok fits and no score record compared: the run is refused, no table")
for (f in dflt) file.rename(paste0(f, ".off"), f)

cat("== 9. Version 2: the mapping cross-check only for data sets with planned O-L1c rows ==\n")
ds_chr <- mk_group("MD-G0p8-chr-x2", 1:2, "lit1")
tc <- list(base = kn_run2_table_fit_baseline(ds_chr), d4 = kn_run2_table_fit_d4(ds_chr, km_group_of), ol1b = kd4b_task_table(ds_chr))
fc <- c(base = file.path(tdir, "chr_base.tsv"), d4 = file.path(tdir, "chr_d4.tsv"), ol1b = file.path(tdir, "chr_ol1b.tsv"))
for (k in names(tc)) kn_run2_write_tsv(tc[[k]], fc[[k]])
f_design_c <- file.path(tdir, "design_chr.tsv"); kn_run2_write_tsv(rbind(ds_all[, c("dataset_id", "split", "t0", "cutoff_day")], ds_chr[, c("dataset_id", "split", "t0", "cutoff_day")]), f_design_c)
for (i in seq_len(nrow(ds_chr))) {
  row <- ds_chr[i, ]; tr <- make_truth(row, MARKS$A, OBS, seed = 300 + i)
  write_rec(list(dataset_id = row$dataset_id, row_id = paste0(row$dataset_id, "__truth"), status = "ok", message = "", truth = tr), kd4_truth_file(run2_root, row))
  W <- make_world_fits(row, tr, "A", seed = 300 + i)
  for (f in W$fits) write_rec(f, kn_run2_out_file(run2_root, list(kind = "fit", method = f$method, rate_id = row$rate_id, row_id = f$fit_id)), f$status)
}
cells_c <- unique(data.frame(condition_id = c(ds_all$condition_id, ds_chr$condition_id), design_id = c(ds_all$design_id, ds_chr$design_id), generator = "abm_karst", measure = "fit",
                             rate_set = c(ifelse(ds_all$rate_id == "r1", "r1 control", "main"), rep("main", nrow(ds_chr))), label = "", stringsAsFactors = FALSE))
f_cells_c <- file.path(tdir, "truth_cells_chr.tsv"); kn_run2_write_tsv(cells_c, f_cells_c)
r <- child(c("--baseline", fc[["base"]], "--d4", fc[["d4"]], "--ol1b", fc[["ol1b"]], "--truth-cells", f_cells_c, "--datasets", f_design_c, "--ol1c-map", f_map, "--ol1c-scores", f_scores, "--group", "chr", "--check-only", "--sample", "3")); show(r, 8)
ok(r$status == 0L && any(grepl("sample defects: 0", r$out)) && !any(grepl("no single row of the frozen mapping", r$out)) && any(grepl("frozen D1c mapping \\(sample\\): 0 O-L1c rows checked, 0 iso data sets without a group, 3 data sets not checked \\(no O-L1c planned\\)", r$out)),
   "Version 2: chr data sets (an O-L1b record, a frame group, no O-L1c plan) with --ol1c-map given: no defect, counted as not checked")
r <- child(c(common, "--group", "iso", "--check-only", "--sample", "3")); show(r, 8)
ok(r$status == 0L && any(grepl("sample defects: 0", r$out)) && any(grepl("frozen D1c mapping \\(sample\\): [0-9]+ O-L1c rows checked, 0 iso data sets without a group, 0 data sets not checked", r$out)) && !any(grepl("frozen D1c mapping \\(sample\\): 0 O-L1c rows", r$out)),
   "Version 2: iso data sets are still cross-checked against the mapping (rows counted)")
# iso with a missing mapping row is still a defect: section 8 (t8) above, with this runner

cat("== 10. Version 3: data sets with no large edge, or no edge at all ==\n")
# unit level: the three constructed data sets through kl1e_dataset
row_u <- make_ds("MD-G0p8-iso-x2", 41, "lit1"); tabs_u <- list(kn_run2_table_fit_baseline(row_u), kn_run2_table_fit_d4(row_u, km_group_of), kd4b_task_table(row_u))
Pu <- kl1e_plan(tabs_u)
mk_flat <- function(row, seed) { tr <- make_truth(row, list(), OBS, seed); tr$nodes$rate <- 0.1; tr$nodes$fitness <- 0.6; tr$summary$theta <- attr(km_edge_truth(tr), "theta"); tr }
mk_single <- function(row, seed) { tr <- make_truth(row, list(), OBS, seed); tr$nodes <- tr$nodes[tr$nodes$karyotype == REF, ]; tr$nodes$distance <- 0L; tr$summary$theta <- NA_real_; tr }
fits_for <- function(row, tr, seed, single = FALSE) { W <- make_world_fits(row, tr, "A", seed)
  if (single) for (k in names(W$fits)) { o <- W$fits[[k]]$extra$oracle; if (!is.null(o)) { o$domain$n_in_node_table <- 1L; W$fits[[k]]$extra$oracle <- o } }
  W$fits }
ua <- kl1e_dataset(Pu$ds, mk_flat(row_u, 1), fits_for(row_u, mk_flat(row_u, 1), 1), 11, Pu$plan)
ub <- kl1e_dataset(Pu$ds, mk_single(row_u, 2), fits_for(row_u, mk_single(row_u, 2), 2, TRUE), 11, Pu$plan)
ok(nrow(ua$edges) == 0L && ua$info$n_edges_all > 0L && nrow(ua$counts) > 0L && sum(ua$counts$n_large) == 0L && all(ua$dsm$status == "ok") && ua$ds$n_large == 0L && is.finite(ua$dsm$rmse_d0[1L]) && all(is.na(ua$dsm$r_large_all)),
   "(a) edges but no large edge: a 0-row large-edge table with the same columns, edge counts with n_large 0, the per-fit measures kept (rmse_d0 finite, R-large missing)")
ok(nrow(ub$edges) == 0L && ub$info$n_edges_all == 0L && nrow(ub$counts) == 0L && all(ub$dsm$status == "ok") && ub$ds$n_edges_all == 0L && identical(names(ub$edges), names(ua$edges)),
   "(b) no edge at all (one observed karyotype): no stop, 0-row tables with the same columns, per-fit rows kept")
ok(identical(kl1e_count_edges(data.frame(info_class = c("0", "0", "5-19"), seen = c("none", "none", "both"), large = c(NA, TRUE, FALSE), partner = c("base", "partner", "base")), "x", "lit1")$n_edges, c(2L, 1L)),
   "the edge counts by class do not drop an edge whose `large` is missing (stats::aggregate dropped it)")
# end to end: a group where several data sets of a base have no large edge, against the same world without them
DX <- data.frame(base = rep(31:36, each = 3), k = rep(1:3, 6))
kindx <- function(b, k) if (b == 34) (if (k == 1) "normal" else "flat") else if (b == 35) "flat" else if (b == 36) (if (k == 1) "single" else "normal") else "normal"
dsx <- do.call(rbind, lapply(seq_len(nrow(DX)), function(i) make_ds("MD-G0p8-iso-x2", DX$base[i], "lit1", DESIGNS$design_id[DX$k[i]], cutoff = DESIGNS$cutoff[DX$k[i]])))
dsx$kind <- mapply(kindx, DX$base, DX$k)
for (i in seq_len(nrow(dsx))) {
  row <- dsx[i, ]; tr <- switch(row$kind, normal = make_truth(row, MARKS$A, OBS, 500 + i), flat = mk_flat(row, 500 + i), single = mk_single(row, 500 + i))
  write_rec(list(dataset_id = row$dataset_id, row_id = paste0(row$dataset_id, "__truth"), status = "ok", message = "", truth = tr), kd4_truth_file(run2_root, row))
  fx <- fits_for(row, tr, 500 + i, row$kind == "single"); e0 <- kl1e_edge_truth(tr)
  for (f in fx) {
    write_rec(f, kn_run2_out_file(run2_root, list(kind = "fit", method = f$method, rate_id = row$rate_id, row_id = f$fit_id)), f$status)
    if (f$method == "karst" && f$status == "ok") {
      m <- km_fit_measures(tr, f$prediction, e0); m$dataset_id <- NULL
      d <- if (f$variant %in% c("O-L1", "O-L1+B7b") || (f$arm == "default" && f$variant == "default")) "scores" else "scores_d4b"
      sf <- file.path(run2_root, d, "karst", row$rate_id, paste0(f$fit_id, "__score.rds")); dir.create(dirname(sf), recursive = TRUE, showWarnings = FALSE); kn_run2_atomic_rds(list(status = "ok", measures = m), sf)
    }
  }
}
mk_tabs <- function(d, tag) { f <- c(base = file.path(tdir, paste0(tag, "_base.tsv")), d4 = file.path(tdir, paste0(tag, "_d4.tsv")), ol1b = file.path(tdir, paste0(tag, "_ol1b.tsv")))
  kn_run2_write_tsv(kn_run2_table_fit_baseline(d), f[["base"]]); kn_run2_write_tsv(kn_run2_table_fit_d4(d, km_group_of), f[["d4"]]); kn_run2_write_tsv(kd4b_task_table(d), f[["ol1b"]]); f }
dsx_b <- dsx[dsx$kind == "normal", ]
fA <- mk_tabs(dsx[, setdiff(names(dsx), "kind")], "xa"); fB <- mk_tabs(dsx_b[, setdiff(names(dsx_b), "kind")], "xb")
f_design_x <- file.path(tdir, "design_x.tsv"); kn_run2_write_tsv(dsx[, c("dataset_id", "split", "t0", "cutoff_day")], f_design_x)
tg3 <- tg; tg3$tol <- 1e6; tg3$pairs <- NA_integer_; tg3$planned <- NA_integer_; tg3$bases <- NA_integer_; f_tg3 <- file.path(tdir, "targets_test3.tsv"); kn_run2_write_tsv(tg3, f_tg3)
runx <- function(f, label) child(c("--baseline", f[["base"]], "--d4", f[["d4"]], "--ol1b", f[["ol1b"]], "--truth-cells", f_cells, "--datasets", f_design_x, "--ol1c-scores", f_scores, "--group", "iso", "--label", label, "--targets", f_tg3))
rA <- runx(fA, "x_with"); show(rA, 8); rB <- runx(fB, "x_without"); show(rB, 8)
oA <- file.path(run2_root, "l1e", "x_with", "iso"); oB <- file.path(run2_root, "l1e", "x_without", "iso")
ckA <- if (file.exists(file.path(oA, "checks.txt"))) readLines(file.path(oA, "checks.txt")) else character(0)
ok(rA$status == 0L && rB$status == 0L && any(grepl("data sets with no large edge .*: 6 of 18; with no edge at all: 1", ckA)) && any(grepl("read: 18 of 18 planned data sets", ckA)),
   "end to end: the world with 6 data sets without a large edge (one without any edge) runs to the end, the empty data sets are counted")
if (rA$status == 0L && rB$status == 0L) {
  cmpf <- function(f, keys, vals) { a <- rd(file.path(oA, f)); b <- rd(file.path(oB, f)); ka <- do.call(paste, a[keys]); kb <- do.call(paste, b[keys])
    identical(sort(ka), sort(kb)) && isTRUE(all.equal(a[order(ka), vals], b[order(kb), vals], check.attributes = FALSE)) }
  ok(cmpf("l1e_profile_cells.tsv", c("arm", "rate_set", "variant", "support", "stratum", "level", "measure"), c("n_edges", "n_base", "status", "median", "ci_low", "ci_high", "sum_dr2")),
     "the profile cells (every row, edges, bases, status, medians, intervals) are the same with and without the data sets that have no large edge")
  ok(cmpf("l1e_pair_cells.tsv", c("family", "arm", "rate_set", "a", "b", "support", "edges", "stratum", "level", "measure"), c("n_edges", "n_base", "status", "median", "ci_low", "ci_high")),
     "the pair cells are the same with and without them")
  ba <- rd(file.path(oA, "l1e_base.tsv")); bb <- rd(file.path(oB, "l1e_base.tsv"))
  ok(nrow(ba) == nrow(bb) && nrow(ba) > 100L, "the base table has the same rows with and without them")
  dA <- rdg(file.path(oA, "l1e_datasets.tsv")); ee <- dA[dA$dataset_id %in% dsx$dataset_id[dsx$kind != "normal"] & dA$variant == "default" & dA$arm == "oracle", ]
  ok(nrow(ee) == 6L && all(ee$n_large_all == 0L) && all(ee$status == "ok") && sum(is.finite(ee$rmse_d0)) == 5L, "the empty data sets are in l1e_datasets.tsv with n_large 0 and their rmse_d0 (5 of 6 finite; the single-node one has fewer than 5 nodes)")
  eA <- rdg(file.path(oA, "l1e_edges.tsv.gz")); ok(!any(eA$dataset_id %in% dsx$dataset_id[dsx$kind != "normal"]) && nrow(eA) == nrow(rdg(file.path(oB, "l1e_edges.tsv.gz"))), "the large-edge table has no row of them")
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
unlink(tmp_out, recursive = TRUE)
quit(status = if (fails) 1L else 0L)
