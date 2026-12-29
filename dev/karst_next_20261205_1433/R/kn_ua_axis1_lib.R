# kn_ua_axis1_lib.R -- pure functions of line UA, step 1.2s part B: the six items of the landscape error (design/D_UA_STAGE1_r4.md part 6, sha256 dd24d655; 1.2, 1.3, 8). A new file. It reads no file.
# Needs, sourced by the caller before the functions are CALLED: R/kn_measures.R, R/kn_forecast_measures.R (fm_boot_indices, fm_interval), R/kn_run2_lib.R, R/kn_l2d_a4_score_lib_Ver3.R (.ka4s_rowmed),
# R/kn_l2d_gap_lib.R, R/kn_ua_s1_lib.R (KUS, kus_summary, kus_boot_key, kus_interval_of), R/kn_l2d_lib_Ver3.R (l2d_skeleton, l2d_arm_cols, l2d_gsteps, l2d_levels, l2d_split_levels, l2d_view).

# l2d_skeleton() of R/kn_l2d_lib_Ver3.R asks the O-L1e library for a reference karyotype (kl1e_ref) and uses it for the column is_ref only, which no item of part 6 reads. That library is not sourced
# (nothing of line O-L1e is opened): a stand-in that gives no reference.
if (!exists("kl1e_ref", mode = "function")) kl1e_ref <- function(domain, nodes) list(ref = NA_character_)

KAX <- list(
  version = "UA stage 1 part B Ver1 (design/D_UA_STAGE1_r4.md dd24d655)",
  # sourced files that are not in the gap experiment's code list: pinned here
  pins = c(`R/kn_l2d_lib_Ver3.R` = "0308946d1523654055c8861f0c66e5b41720e847d3bea52f53f339af6fc36ebd",
           `R/kn_d4_table_lib.R` = "abc156d65584d06987a0eac9a5db54bcf85b04531f115deffd5cffa4dfb7e6e3"),
  purpose = "UA-s1-axis1", format = "ua_axis1_v1", chunk = 100L,
  own_tables = "results/run2/tables", own_table = "tasks_run2_fit_baseline.tsv", table_manifest = "run2_tables_manifest.tsv",
  cpl_tables = c("tasks_l2d_cpl_first.tsv", "tasks_l2d_cpl_main.tsv"),
  run2_root = "results/run2", own_data = "results",
  cells = "results/run2/truth_counts/truthfull/truth_cells.tsv",                         # truth_cells.tsv as stage 1 of line L2d (kd4_join_truth_cells)
  cells_sha256 = "d9648fca7a28a83e12b2f9fc7fb7e00ea04aecb906cfe28f991aae7de211537c",
  lib_of = c(own = "lib_d2_base", cpl = "lib_l2d_form3"),                                # the karst library of the stored default fits
  cpl_variant = "L2d-U0",
  own_sets = c("own_pool3", "bg-G", "bg-MG"), sets = c("own_pool3", "bg-G", "bg-MG", "cpl_old15"),
  n_cpl_bases = 15L, spec_bases = c(own_pool3 = 23L, `bg-G` = 9L, `bg-MG` = 12L),
  lit = c("lit1", "lit2", "lit3"),
  min_units_base = 20L, min_ds_base = 3L, min_edges = 5L, min_bases = 6L,
  classes = c("far0", "far1", "far2-4", "far5-19", "far20+"),
  nodes_main = c(item1 = "bench", item2 = "bench", item3 = "study", item4 = "study", item5 = "study", item6 = "bench"),
  item2_line = 0.10, item2_horizon_days = 70,
  check63 = list(units = 612L, bases = 11L, median = 0.147, total = 22594L),
  # A unit of item 3 needs finite predictions in the arm that is read ("read"), or in both arms ("both", as stage 1); the check of 6.3 is always made with "both".
  item3_unit_arms = "read"
)

kax_defect <- function(msg) kl2g_defect(msg)

# The set of a data set of the fit tables (NA: not a set of part 6). Own: by the condition id's group; coupled: the five levels (hinge twin left out).
kax_set_of_own <- function(condition_id, rate_id) {
  g <- l2d_group_label(condition_id)
  out <- ifelse(g %in% KL2D$driver_groups, "own_pool3", ifelse(g %in% c("bg-G", "bg-MG"), g, NA_character_))
  out[!(rate_id %in% c(KAX$lit, "r1"))] <- NA_character_
  out
}
kax_set_of_cpl <- function(condition_id) {
  c <- as.character(condition_id)
  ifelse(grepl("^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25)(-chr-x2)?$", c), "cpl_old15", NA_character_)
}

# ---- the fit domain (spec 6, "karyotype classes") -------------------------------------------------------------------------------------------

# `domain_fn(counts, dt)`: the pinned package's sparse_joint_domain (labels, n_major, dropped, counts). The domain must equal the record's as a set; where a fit object is stored, the field `dropped`
# (every observed karyotype outside the domain) must equal the computed one. `dropped` of part 6: has a training cell and is not in the domain.
kax_domain <- function(counts, rec_domain, domain_fn, dt, label = "", stored_dropped = NULL) {
  d <- domain_fn(counts, dt)
  dom <- as.character(unlist(rec_domain))
  if (!length(dom)) kax_defect(paste(label, "the fit record holds no domain"))
  if (!setequal(d$labels, dom)) kax_defect(sprintf("%s: the domain of the pinned package differs from the record's (%d and %d states, %d common)", label, length(d$labels), length(dom), length(intersect(d$labels, dom))))
  if (!is.null(stored_dropped) && !setequal(as.character(stored_dropped), as.character(d$dropped))) kax_defect(paste(label, "the dropped karyotypes of the stored fit object differ from the computed ones"))
  total <- rowSums(as.matrix(d$counts))
  list(domain = dom, majors = as.character(d$labels[seq_len(d$n_major)]), total = total,
       dropped = as.character(d$dropped)[total[as.character(d$dropped)] > 0])
}

# The node table's counts are the data set's: the karyotypes with cells are the observed nodes, with the same counts.
kax_check_nodes <- function(nodes, counts, label = "") {
  counts <- as.matrix(counts)
  tot <- rowSums(counts); counts <- counts[tot > 0, , drop = FALSE]
  o <- nodes[nodes$count_t0 + nodes$count_t1 > 0, , drop = FALSE]
  m <- match(rownames(counts), o$karyotype)
  if (nrow(o) != nrow(counts) || anyNA(m) || any(o$count_t0[m] != counts[, 1L]) || any(o$count_t1[m] != counts[, ncol(counts)])) kax_defect(paste(label, "the node table's counts differ from the data set's"))
  invisible(TRUE)
}

# ---- item 1 (spec 6.1) ------------------------------------------------------------------------------------------------------------------------

# Truth and prediction centred as in km_whole_landscape (benchmark nodes with a finite rate, km_reference_weights; a node without a prediction scores relative fitness 0; a fit without a prediction
# for every reference karyotype is 0 everywhere). Sums for the nodes with training cells ("counted") and for all benchmark nodes.
kax_item1 <- function(nodes, prediction, dropped) {
  b <- nodes[nodes$in_benchmark & is.finite(nodes$rate), , drop = FALSE]
  w <- km_reference_weights(b)
  fit <- as.numeric(prediction$fitness)[match(b$karyotype, as.character(prediction$karyotype))]
  avail <- is.finite(fit)
  truth_rel <- b$rate - sum(w * b$rate)
  if (all(avail[w > 0])) { pred_rel <- fit - sum((w * fit)[w > 0]); pred_rel[!avail] <- 0 } else pred_rel <- rep(0, nrow(b))
  err <- pred_rel - truth_rel
  cells <- (b$count_t0 + b$count_t1) > 0
  drop <- b$karyotype %in% dropped
  data.frame(n_cells = sum(cells), n_cells_drop = sum(cells & drop), sse_cells = sum(err[cells]^2), sse_cells_drop = sum(err[cells & drop]^2), sst_cells_drop = sum(truth_rel[cells & drop]^2),
             n_all = nrow(b), n_all_drop = sum(drop), sse_all = sum(err^2), sse_all_drop = sum(err[drop]^2))
}
# The values of a data set from the sums. Without a dropped node the shares are 0 and the ratio does not exist.
kax_item1_values <- function(x) {
  share <- function(n, k) ifelse(n > 0, k / n, NA_real_)
  sshare <- function(k, sse_drop, sse) ifelse(k == 0, 0, ifelse(sse > 0, sse_drop / sse, NA_real_))
  data.frame(share_dropped_counted = share(x$n_cells, x$n_cells_drop), share_sqerr_counted = sshare(x$n_cells_drop, x$sse_cells_drop, x$sse_cells),
             rmse_rel_zero_counted = ifelse(x$n_cells_drop > 0 & x$sst_cells_drop > 0, sqrt(x$sse_cells_drop / x$sst_cells_drop), NA_real_),
             share_dropped_allnodes = share(x$n_all, x$n_all_drop), share_sqerr_allnodes = sshare(x$n_all_drop, x$sse_all_drop, x$sse_all))
}

# ---- item 2 (spec 6.2) ------------------------------------------------------------------------------------------------------------------------

# parent: cells of the last training time point by karyotype (positive only); map_k: the karyotypes of K's map (NULL: no map).
kax_item2 <- function(parent, map_k, dropped, nodes) {
  out <- data.frame(status = "ok", value = NA_real_, share_all = NA_real_, off_cells = NA_real_, off_dropped_cells = NA_real_, all_cells = sum(parent), n_kar = NA_integer_, n_no_rate = NA_integer_,
                    sd70 = NA_real_, stringsAsFactors = FALSE)
  if (is.null(map_k)) { out$status <- "no_map"; return(out) }
  keys <- names(parent)
  off <- !(keys %in% as.character(map_k))
  od <- off & keys %in% dropped
  out$off_cells <- sum(parent[off]); out$off_dropped_cells <- sum(parent[od])
  out$share_all <- out$off_dropped_cells / out$all_cells                                     # beside: every data set with a map (0 when no cell is off it)
  if (out$off_cells > 0) out$value <- out$off_dropped_cells / out$off_cells else out$status <- "no_off"
  r <- nodes$rate[match(keys[od], nodes$karyotype)]; w <- unname(parent[od])
  ok <- is.finite(r)
  out$n_kar <- sum(ok); out$n_no_rate <- sum(!ok)
  if (any(ok)) { r <- r[ok]; w <- w[ok]; m <- sum(w * r) / sum(w); out$sd70 <- sqrt(sum(w * (r - m)^2) / sum(w)) * KAX$item2_horizon_days }
  out
}

# ---- the edge table of items 4 and 5 ---------------------------------------------------------------------------------------------------------

# The truth object's edge table (km_edge_truth). A truth object without `multiplier` gets NA there (the coupled landscapes; item 3 is then not read on them). theta must be the object's own.
kax_edges <- function(truth, label = "") {
  if (!("multiplier" %in% names(truth$nodes))) truth$nodes$multiplier <- rep(NA_real_, nrow(truth$nodes))
  e <- km_edge_truth(truth)
  th <- as.numeric(truth$summary$theta)
  if (length(th) == 1L && is.finite(th) && !isTRUE(abs(th - attr(e, "theta")) <= 1e-12)) kax_defect(paste(label, "theta of the edge table differs from the truth object's summary"))
  e
}

# ---- item 3 (spec 6.3) ------------------------------------------------------------------------------------------------------------------------

# Units, sides, classes, levels of design/D2d_PROFILE_r4.md 3.1 to 3.5 (primary status) for one data set, one prediction `Fv` that is read and the predictions `preds` that decide which units exist.
kax_units <- function(nodes, domain, majors, preds, Fv, beta_given, theta, dt) {
  sk <- l2d_skeleton(list(nodes = nodes), domain, list(use = majors, check = "equal"), preds, dt)
  u <- sk$units
  if (!nrow(u)) return(NULL)
  U <- cbind(u, l2d_arm_cols(u, Fv, beta_given, KL2D$birth_rate_default, domain, as.character(nodes$karyotype)), stringsAsFactors = FALSE)
  gg <- l2d_gsteps(U, 0); U$g_gain <- gg$g_gain; U$g_loss <- gg$g_loss
  lp <- l2d_levels(U, "primary", gg$g_gain, gg$g_loss)
  for (k in c("n_lev", "lev_fit", "levn_fit", "levg_fit", "lev_true")) U[[paste0(k, "_p")]] <- lp[[k]]
  U <- cbind(U, l2d_split_levels(U), stringsAsFactors = FALSE)
  U$theta <- theta
  list(U = U, V = l2d_view(U, "primary"))
}

# Counts of one data set: per node set (study: partner nodes included; bench: both edges between benchmark nodes) and cell (event, onesided, event_loose): the denominators and counts of
# "wrongly low" (p - t <= -theta) and "wrong sign" (p t < 0 among |t| >= theta) at the side without cells.
kax_item3 <- function(x) {
  cells <- c("event", "onesided", "event_loose")
  zero <- expand.grid(nodes = c("study", "bench"), cell = cells, stringsAsFactors = FALSE)
  zero$n_low_den <- zero$n_low <- zero$n_sign_den <- zero$n_sign <- 0L
  if (is.null(x)) return(zero)
  U <- x$U; V <- x$V; th <- U$theta
  informed <- U$marked_side %in% "informed"; marked <- U$marked_side %in% c("informed", "both")
  elig <- list(event = V$in_m4 & informed, onesided = V$in_m4,
               event_loose = V$onesided & marked & is.finite(V$p_unf) & is.finite(V$t_unf))
  err <- V$p_unf - V$t_unf
  for (i in seq_len(nrow(zero))) {
    e <- elig[[zero$cell[i]]] & (if (zero$nodes[i] == "bench") U$all_base else TRUE)
    lo <- e & is.finite(err) & is.finite(th)
    sg <- e & is.finite(V$p_unf) & is.finite(V$t_unf) & is.finite(th) & abs(V$t_unf) >= th
    zero$n_low_den[i] <- sum(lo, na.rm = TRUE); zero$n_low[i] <- sum((err <= -th)[which(lo)])
    zero$n_sign_den[i] <- sum(sg, na.rm = TRUE); zero$n_sign[i] <- sum((V$p_unf * V$t_unf < 0)[which(sg)])
  }
  zero
}

# ---- item 4 (spec 6.4) ------------------------------------------------------------------------------------------------------------------------

# A risen major: a major with no cell at the first time point. Sums over the large edges with a finite true step (size share) and, for R-large, with a finite fitted step too.
kax_item4 <- function(edges, dp, majors, nodes) {
  risen <- majors[nodes$count_t0[match(majors, nodes$karyotype)] %in% 0]
  er <- edges$lo %in% risen | edges$hi %in% risen
  large <- edges$large %in% TRUE & is.finite(edges$dr)
  do.call(rbind, lapply(c("study", "bench"), function(n) {
    sel <- if (n == "bench") edges$base else rep(TRUE, nrow(edges))
    a <- large & sel; ok <- a & is.finite(dp); r <- ok & er; o <- ok & !er
    data.frame(nodes = n, n_risen_majors = length(risen), n_large = sum(a), abs_all = sum(abs(edges$dr[a])), abs_risen = sum(abs(edges$dr[a & er])),
               sq_all = sum(edges$dr[a]^2), sq_risen = sum(edges$dr[a & er]^2), n_r = sum(r), pr_r = sum(dp[r] * edges$dr[r]), rr_r = sum(edges$dr[r]^2),
               n_o = sum(o), pr_o = sum(dp[o] * edges$dr[o]), rr_o = sum(edges$dr[o]^2), stringsAsFactors = FALSE)
  }))
}

# ---- item 5 (spec 6.5) ------------------------------------------------------------------------------------------------------------------------

kax_far_class <- function(cells) as.character(cut(cells, c(-Inf, 0, 1, 4, 19, Inf), labels = KAX$classes))
# Sums by the class of the far end (the end with fewer training cells, all time points). Large edges: study = every edge, bench = base edges. Small edges: base edges that are not large, both.
kax_item5 <- function(edges, dp, nodes) {
  total <- nodes$count_t0 + nodes$count_t1
  cls <- kax_far_class(pmin(total[edges$lo_i], total[edges$hi_i]))
  fin <- is.finite(dp) & is.finite(edges$dr)
  small <- edges$base & edges$large %in% FALSE & fin
  do.call(rbind, lapply(c("study", "bench"), function(n) {
    large <- edges$large %in% TRUE & fin & (if (n == "bench") edges$base else TRUE)
    do.call(rbind, lapply(KAX$classes, function(k) {
      a <- large & cls == k; s <- small & cls == k
      data.frame(nodes = n, class = k, n_L = sum(a), pr_L = sum(dp[a] * edges$dr[a]), rr_L = sum(edges$dr[a]^2),
                 n_S = sum(s), e2_S = sum((dp[s] - edges$dr[s])^2), rr_S = sum(edges$dr[s]^2), stringsAsFactors = FALSE)
    }))
  }))
}

# ---- item 6 (spec 6.6) ------------------------------------------------------------------------------------------------------------------------

# err = (p_N - p_K) - (t_N - t_K) for a major K and a one-step neighbour N that is a benchmark node, in the fit domain and not a major, both with a finite true rate (K a benchmark node too).
# A neighbour of two majors counts once for each. The value of a data set: the median of err, for neighbours with and without training cells apart.
kax_item6 <- function(nodes, prediction, domain, majors) {
  pred <- stats::setNames(as.numeric(prediction$fitness), as.character(prediction$karyotype))
  total <- stats::setNames(nodes$count_t0 + nodes$count_t1, nodes$karyotype)
  rate <- stats::setNames(nodes$rate, nodes$karyotype)
  bench <- nodes$karyotype[nodes$in_benchmark %in% TRUE & is.finite(nodes$rate)]
  err <- numeric(0); has <- logical(0)
  K <- majors[majors %in% bench & is.finite(pred[majors])]
  if (length(K)) {
    M <- km_parse_karyotypes(K); n_chr <- ncol(M)
    rows <- rep(seq_along(K), each = n_chr); chrom <- rep(seq_len(n_chr), length(K))
    Mr <- unname(M[rows, , drop = FALSE])
    for (delta in c(1, -1)) {
      N <- l2d_shift_labels(Mr, chrom, delta)
      ok <- N %in% bench & N %in% domain & !(N %in% majors) & is.finite(pred[N])
      k <- K[rows[ok]]; n <- N[ok]
      err <- c(err, unname((pred[n] - pred[k]) - (rate[n] - rate[k])))
      has <- c(has, unname(total[n] > 0))
    }
  }
  data.frame(med_cells = if (any(has)) stats::median(err[has]) else NA_real_, n_cells = sum(has),
             med_nocells = if (any(!has)) stats::median(err[!has]) else NA_real_, n_nocells = sum(!has))
}
# 2 x beta x interval x f0: f0 the cell-weighted true division rate (`fitness` of the node table) of the cells of the last training time point.
kax_bcast <- function(nodes, beta, interval) {
  if (length(beta) != 1L) kax_defect("the truth object names no single beta_own")
  use <- nodes$count_t1 > 0 & is.finite(nodes$fitness)
  if (!any(use)) return(NA_real_)
  2 * beta * interval * sum(nodes$count_t1[use] * nodes$fitness[use]) / sum(nodes$count_t1[use])
}

# ---- one data set -------------------------------------------------------------------------------------------------------------------------------

# Everything of one data set for one arm. `truth`: the truth object's `truth`; `fit`: a status-ok fit record with a prediction; `dom`: kax_domain(); `counts`: the data set's counts.
kax_arm_items <- function(truth, fit, dom, counts, interval, edges, preds_all, label = "") {
  nodes <- truth$nodes
  pred <- fit$prediction
  Fv <- l2d_pred_vec(fit)
  parent <- kl2g_parent(counts)
  dp <- km_edge_dp(edges, pred)
  th <- attr(edges, "theta")
  multiplier <- "multiplier" %in% names(nodes)
  preds <- if (KAX$item3_unit_arms == "both") preds_all else list(read = Fv)
  item3 <- if (multiplier && !is.null(preds)) kax_item3(kax_units(nodes, dom$domain, dom$majors, preds, Fv, as.numeric(fit$beta_given), th, interval)) else NULL
  list(item1 = kax_item1(nodes, pred, dom$dropped),
       item2 = kax_item2(parent, if (is.null(fit$map)) NULL else fit$map$k, dom$dropped, nodes),
       item3 = item3,
       item4 = kax_item4(edges, dp, dom$majors, nodes),
       item5 = kax_item5(edges, dp, nodes),
       item6 = cbind(kax_item6(nodes, pred, dom$domain, dom$majors), bcast = kax_bcast(nodes, as.numeric(truth$beta_own), interval)))
}

# The rows of the check of 6.3 (the frame of stage 1: fits of both arms ok; true-rate arm; units need finite predictions of both arms).
kax_item3_stage1 <- function(truth, fit_oracle, fit_default, dom, interval, edges) {
  if (!("multiplier" %in% names(truth$nodes))) return(NULL)
  preds <- list(oracle = l2d_pred_vec(fit_oracle), default = l2d_pred_vec(fit_default))
  kax_item3(kax_units(truth$nodes, dom$domain, dom$majors, preds, preds$oracle, as.numeric(fit_oracle$beta_given), attr(edges, "theta"), interval))
}

# ---- base values and summaries ----------------------------------------------------------------------------------------------------------------

# One reading of one quantity: `base`, `value` one row per data set (within = mean) or per base (pooled quantities). Median over bases, mean beside, interval of the median when 6 or more bases.
kax_row <- function(set, item, cell, nodes, arm, rates, quantity, base, value, n_units = NA_integer_, n_datasets = NA_integer_, role) {
  key <- kus_boot_key(set, paste(paste0("item", item), cell, nodes, arm, rates, sep = ":"))
  s <- kus_summary(base, value, key, within = "mean")
  data.frame(set = set, item = item, cell = cell, nodes = nodes, arm = arm, rates = rates, quantity = quantity, role = role, n_datasets = n_datasets, n_units = n_units,
             n_bases = s$n_bases, median = s$median, mean = s$mean, lo = s$lo, hi = s$hi, interval = if (s$n_bases >= KAX$min_bases) "shown" else "not shown (fewer than 6 bases)",
             stringsAsFactors = FALSE)
}

# Pooled share by base: given with at least 20 units from at least 3 data sets. `x`: one row per data set: base, den, num.
kax_pooled <- function(x) {
  x <- x[x$den > 0, , drop = FALSE]
  if (!nrow(x)) return(data.frame(base = character(0), value = numeric(0), den = integer(0), n_ds = integer(0)))
  a <- stats::aggregate(x[, c("den", "num")], list(base = x$base), sum)
  a$n_ds <- as.integer(table(x$base)[a$base])
  a <- a[a$den >= KAX$min_units_base & a$n_ds >= KAX$min_ds_base, , drop = FALSE]
  data.frame(base = a$base, value = a$num / a$den, den = a$den, n_ds = a$n_ds, stringsAsFactors = FALSE)
}
# Sums by base of the numeric columns `cols`.
kax_sums <- function(x, cols) if (!nrow(x)) x[, c("base", cols), drop = FALSE] else stats::aggregate(x[, cols, drop = FALSE], list(base = x$base), sum)

# The readings of a set: arm, rates and the rate ids of the rates. Own sets: the true-rate arm on lit1-3 (main) and each, the default arm beside, r1 (one run, `both`); coupled: lit2.
kax_readings <- function(set) {
  if (set == "cpl_old15") return(data.frame(arm = c("oracle", "default"), rates = "lit2", role = c("main", "beside"), stringsAsFactors = FALSE))
  r <- expand.grid(rates = c("lit1-3", KAX$lit), arm = c("oracle", "default"), stringsAsFactors = FALSE)[, c("arm", "rates")]
  r$role <- ifelse(r$arm == "oracle" & r$rates == "lit1-3", "main", "beside")
  rbind(r, data.frame(arm = "both", rates = "r1", role = "beside"))
}
kax_rate_ids <- function(rates) if (rates == "lit1-3") KAX$lit else rates

# `meta`: one row per data set and arm: dataset_id, set, base, rate_id, interval, arm, status. `it`: list(item1 ... item6, item3) of long tables with dataset_id, arm.
# Returns list(item1, item2, item3, item4, item5, item6, item6_beside) of rows.
kax_tables <- function(meta, it, multiplier_sets = KAX$sets) {
  out <- list()
  add <- function(name, row) out[[name]][[length(out[[name]]) + 1L]] <<- row
  ok <- meta[meta$status == "ok", , drop = FALSE]
  key <- paste(ok$dataset_id, ok$arm)
  join <- function(t) { j <- match(paste(t$dataset_id, t$arm), key); t <- t[!is.na(j), , drop = FALSE]; t$set <- ok$set[j[!is.na(j)]]; t$base <- ok$base[j[!is.na(j)]]; t$rate_id <- ok$rate_id[j[!is.na(j)]]; t$interval <- ok$interval[j[!is.na(j)]]; t }
  J <- lapply(it, function(t) if (is.null(t) || !nrow(t)) NULL else join(t))
  v1 <- if (is.null(J$item1)) NULL else cbind(J$item1, kax_item1_values(J$item1))
  for (set in KAX$sets) {
    rd <- kax_readings(set)
    for (i in seq_len(nrow(rd))) {
      arm <- rd$arm[i]; rates <- rd$rates[i]; role <- rd$role[i]; ids <- kax_rate_ids(rates)
      pick <- function(t) if (is.null(t)) NULL else t[t$set == set & t$arm == arm & t$rate_id %in% ids, , drop = FALSE]
      main <- function(item, nodes) if (role == "main" && nodes == KAX$nodes_main[[paste0("item", item)]]) "main" else "beside"
      # items 1 and 2
      x <- pick(v1)
      if (!is.null(x)) for (cell in c("counted", "allnodes")) for (q in c("share_dropped", "share_sqerr", if (cell == "counted") "rmse_rel_zero")) {
        y <- x[[paste0(q, "_", cell)]]
        add("item1", kax_row(set, 1L, cell, "bench", arm, rates, q, x$base, y, n_datasets = sum(is.finite(y)), role = if (cell == "counted") main(1, "bench") else "beside"))
      }
      x <- pick(J$item2)
      if (!is.null(x)) {
        add("item2", kax_row(set, 2L, "all", "bench", arm, rates, "share_dropped_of_off_map", x$base, x$value, n_datasets = sum(is.finite(x$value)), role = main(2, "bench")))
        add("item2", kax_row(set, 2L, "all", "bench", arm, rates, "share_dropped_off_of_all_start", x$base, x$share_all, n_datasets = sum(is.finite(x$share_all)), role = "beside"))
        add("item2", kax_row(set, 2L, "all", "bench", arm, rates, "sd_true_rate_x70", x$base, x$sd70, n_datasets = sum(is.finite(x$sd70)), role = "beside"))
      }
      # item 3
      x <- pick(J$item3)
      if (!is.null(x) && set %in% multiplier_sets) {
        x <- x[x$frame == "arm", , drop = FALSE]
        cells <- if (set %in% c("bg-G", "bg-MG")) "onesided" else c("event", "onesided", "event_loose")
        for (nodes in c("study", "bench")) for (cell in cells) for (q in c("wrongly_low", "wrong_sign")) {
          y <- x[x$nodes == nodes & x$cell == cell, , drop = FALSE]
          y$den <- if (q == "wrongly_low") y$n_low_den else y$n_sign_den; y$num <- if (q == "wrongly_low") y$n_low else y$n_sign
          b <- kax_pooled(y)
          add("item3", kax_row(set, 3L, cell, nodes, arm, rates, q, b$base, b$value, n_units = sum(b$den), n_datasets = sum(b$n_ds), role = if (cell == "event" || set %in% c("bg-G", "bg-MG")) main(3, nodes) else "beside"))
        }
      }
      # item 4
      x <- pick(J$item4)
      if (!is.null(x)) for (nodes in c("study", "bench")) {
        s <- kax_sums(x[x$nodes == nodes, , drop = FALSE], c("n_large", "abs_all", "abs_risen", "sq_all", "sq_risen", "n_r", "pr_r", "rr_r", "n_o", "pr_o", "rr_o"))
        nds <- length(unique(x$dataset_id[x$nodes == nodes]))
        row <- function(q, k, value) { k <- which(k); add("item4", kax_row(set, 4L, "all", nodes, arm, rates, q, s$base[k], value[k], n_datasets = nds, role = main(4, nodes))) }
        big <- s$n_large >= KAX$min_edges
        row("size_share_abs", big & s$abs_all > 0, s$abs_risen / s$abs_all)
        row("size_share_sq", big & s$sq_all > 0, s$sq_risen / s$sq_all)
        rr <- s$n_r >= KAX$min_edges & s$rr_r > 0; ro <- s$n_o >= KAX$min_edges & s$rr_o > 0
        row("r_large_risen_end", rr, s$pr_r / s$rr_r)
        row("r_large_other", ro, s$pr_o / s$rr_o)
        row("deficit_other_minus_risen", rr & ro, s$pr_o / s$rr_o - s$pr_r / s$rr_r)
      }
      # item 5
      x <- pick(J$item5)
      if (!is.null(x)) for (nodes in c("study", "bench")) {
        y <- x[x$nodes == nodes, , drop = FALSE]
        total <- kax_sums(y, c("n_S", "e2_S"))
        for (k in KAX$classes) {
          s <- kax_sums(y[y$class == k, , drop = FALSE], c("n_L", "pr_L", "rr_L", "n_S", "e2_S", "rr_S"))
          nds <- length(unique(y$dataset_id))
          row <- function(q, base, value) add("item5", kax_row(set, 5L, k, nodes, arm, rates, q, base, value, n_datasets = nds, role = main(5, nodes)))
          a <- s$n_L >= KAX$min_edges & s$rr_L > 0
          row("r_large", s$base[a], (s$pr_L / s$rr_L)[a])
          a <- s$n_S >= KAX$min_edges & s$rr_S > 0
          row("r_small", s$base[a], sqrt(s$e2_S / s$rr_S)[a])
          t <- total[total$n_S >= KAX$min_edges & total$e2_S > 0, , drop = FALSE]
          e <- s$e2_S[match(t$base, s$base)]; e[is.na(e)] <- 0                                       # an empty class counts as 0
          row("share_of_small_sqerr", t$base, e / t$e2_S)
        }
      }
    }
    # item 6: rate x training interval (own), training interval (coupled)
    rd6 <- if (set == "cpl_old15") rd else rd[rd$rates != "lit1-3", , drop = FALSE]
    for (i in seq_len(nrow(rd6))) {
      arm <- rd6$arm[i]; rates <- rd6$rates[i]; role <- if (arm == "oracle") "main" else "beside"
      x <- if (is.null(J$item6)) NULL else J$item6[J$item6$set == set & J$item6$arm == arm & J$item6$rate_id %in% kax_rate_ids(rates), , drop = FALSE]
      if (is.null(x)) next
      for (dt in KUS$intervals) {
        y <- x[x$interval == dt, , drop = FALSE]
        for (w in c("cells", "nocells")) {
          m <- y[[paste0("med_", w)]]
          add("item6", kax_row(set, 6L, paste0("int", dt, ":", w), "bench", arm, rates, "median_step_error", y$base, m, n_units = sum(y[[paste0("n_", w)]]), n_datasets = sum(is.finite(m)), role = role))
        }
        add("item6_beside", kax_row(set, 6L, paste0("int", dt), "bench", arm, rates, "two_beta_interval_f0", y$base, y$bcast, n_datasets = sum(is.finite(y$bcast)), role = "beside"))
      }
    }
  }
  lapply(out, function(l) { x <- do.call(rbind, l); rownames(x) <- NULL; x })
}

# The rule of item 2 (spec 6.2): the point value (median over bases) of the true-rate arm, lit1-3 (own_pool3) and lit2 (cpl_old15), is at least 10%. Returns the table of part A (set, median) and the rule.
kax_item2_rule <- function(item2) {
  if (is.null(item2)) item2 <- data.frame(set = character(0), arm = character(0), rates = character(0), quantity = character(0), median = numeric(0), mean = numeric(0), n_bases = integer(0), lo = numeric(0), hi = numeric(0))
  pick <- function(set, rates) {
    r <- item2[item2$set == set & item2$arm == "oracle" & item2$rates == rates & item2$quantity == "share_dropped_of_off_map", , drop = FALSE]
    if (nrow(r) > 1L) kax_defect(paste("more than one main row of item 2 for", set))
    if (!nrow(r)) data.frame(set = set, median = NA_real_, mean = NA_real_, n_bases = 0L, lo = NA_real_, hi = NA_real_) else r[, c("set", "median", "mean", "n_bases", "lo", "hi")]
  }
  x <- rbind(pick("own_pool3", "lit1-3"), pick("cpl_old15", "lit2"))
  x$line <- KAX$item2_line
  x$at_least_line <- ifelse(is.na(x$median), "not read", ifelse(x$median >= KAX$item2_line, "yes", "no"))
  rownames(x) <- NULL
  x
}

# The check of 6.3: stratum marked_side = informed (cell event) and all one-sided units with a level, wrongly low, on the frame of stage 1, pooled by base. `s1`: the stage1 rows of item 3 joined to
# base (own_pool3, lit1-3, study units). Returns the table found / expected.
kax_check63 <- function(s1) {
  one <- function(cell) { y <- s1[s1$cell == cell & s1$nodes == "study", , drop = FALSE]; y$den <- y$n_low_den; y$num <- y$n_low; kax_pooled(y) }
  e <- one("event"); a <- one("onesided")
  found <- c(units = sum(e$den), bases = nrow(e), median = if (nrow(e)) stats::median(e$value) else NA_real_, total = sum(a$den))
  want <- unlist(KAX$check63)[names(found)]
  same <- c(found[["units"]] == want[["units"]], found[["bases"]] == want[["bases"]], isTRUE(round(found[["median"]], 3) == want[["median"]]), found[["total"]] == want[["total"]])
  data.frame(item = names(found), found = unname(found), expected = unname(want), equal = ifelse(same, "yes", "no"), stringsAsFactors = FALSE)
}

# ---- the files of each step ---------------------------------------------------------------------------------------------------------------------

KAX_DEPS <- list(
  base = c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_l2d_gap_lib.R", "R/kn_l2d_gap_io.R", "R/kn_e2_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R"),
  tables = c("R/kn_l2d_lib_Ver3.R"),
  profile = c("R/kn_l2d_lib_Ver3.R", "R/kn_d4_table_lib.R"),
  score = c("R/kn_l2d_lib_Ver3.R", "R/kn_l2d_a4_score_lib_Ver3.R")
)
kax_deps <- function(mode) unique(c(KAX_DEPS$base, KAX_DEPS[[mode]]))
kax_code_files <- function(mode) {
  own <- switch(mode, tables = , profile = c("R/kn_ua_axis1_profile.R", "R/kn_ua_axis1_pkg.R"), score = "R/kn_ua_axis1_score.R", stop("unknown mode ", mode))
  c(own, "R/kn_ua_axis1_lib.R", "R/kn_ua_s1_lib.R", "R/kn_ua_kh.R", "R/kn_ua_s1_io.R", kax_deps(mode))
}
# Every sourced file of earlier stages has the pinned sha256 (the gap experiment's code list, else KAX$pins). Called before the files are sourced.
kax_check_files <- function(study, mode) {
  deps <- kax_deps(mode)
  kus_check_gap(study, setdiff(deps, names(KAX$pins)), KUS$gap_list, KUS$gap_list_sha256)
  for (f in intersect(deps, names(KAX$pins)))
    if (!identical(digest::digest(file = file.path(study, f), algo = "sha256"), unname(KAX$pins[[f]]))) stop("a sourced file differs from its pinned sha256: ", f, call. = FALSE)
  invisible(TRUE)
}
