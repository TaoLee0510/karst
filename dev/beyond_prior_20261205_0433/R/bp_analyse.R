# Step 1 of the beyond-prior study: from fits to the attribution table, the
# interaction table, the code-0 sensitivity, the H1-H4 table and the step-3
# rule (PLAN_Ver4.md, section 6; G0 conditions C4, C5; plan log 11:38, 12:19,
# 14:28, 14:32; brief W1.3). Written by W1.3 (claude-opus-5-5). Needs
# R/bp_measures.R and the driver study's helpers (bp_source_drv()).
#
# Layers:
#   1. Labels: every fit configuration of the task table gets a label
#      (bp_label()); a fit with `prediction_e1` gives a second, E1 label.
#   2. Per data set (bp_dataset_task()): fit health and every measure of every
#      label, long format.
#   3. Collect (bp_analyse()): completeness, platform, cells, per-landscape
#      values, the landscape bootstrap, the tables, the rule. TSV output.
#
# Fix round after W1.4b (14:32): AU-1 (rule on P-A only), AU-2 (inflation
# names, in bp_measures.R), AU-3 (G1 scored on its source's nodes, paired with
# the source), AU-4 (TB-O scenario_role), AU-5 (platform and build per fit,
# one each), AU-6 (paths, in scripts/bp_analysis.R), AU-10 (C1 not an oracle
# for P0; P4's C1 judged on A1), AU-11 (pooled cell: number with both
# effects), AU-16 (extract failure = failed). W1.4a rulings A2-A6 (14:28).

# ---- 1. Labels and places -------------------------------------------------------------------

# Label of a fit configuration: variant, "_level" when there is one, "@base"
# for a crossed variant (base A0 or A1). A0, A1, X1-X3 have no base suffix.
bp_label <- function(variant, base, level) {
  variant <- as.character(variant)
  lv <- ifelse(is.na(level) | !nzchar(as.character(level)), "", paste0("_", level))
  no_base <- is.na(base) | !nzchar(as.character(base)) | variant %in% c("A0", "A1") | grepl("^X[0-9]", variant)
  paste0(variant, lv, ifelse(no_base, "", paste0("@", base)))
}

# The variant part of a label (no level, no base): "B5_1e-5@A1" -> "B5".
bp_label_variant <- function(label) sub("[_@].*$", "", label)

# The label without its base: "B5_1e-5@A1" -> "B5_1e-5".
bp_label_key <- function(label) sub("@.*$", "", label)

# The base of a label: "A0" or "A1" after "@"; A1 and X* labels sit on A1
# (A1 on A0); A0 has none.
bp_label_base <- function(label) {
  ifelse(grepl("@", label), sub("^.*@", "", label),
         ifelse(label == "A0", NA_character_, ifelse(label == "A1", "A0", ifelse(grepl("^X", label), "A1", "A0"))))
}

# Place of a label (plan section 6): A1 -> P0; B -> P1; C -> P4; D -> P5;
# E -> P3; F -> P2; A0 the default; H and X are not places.
bp_place <- function(label) {
  v <- bp_label_variant(label)
  out <- rep(NA_character_, length(v))
  out[v == "A1"] <- "P0"
  out[grepl("^B", v)] <- "P1"
  out[grepl("^C", v)] <- "P4"
  out[grepl("^D", v)] <- "P5"
  out[grepl("^E", v)] <- "P3"
  out[grepl("^F", v)] <- "P2"
  out[grepl("^H", v)] <- "H"
  out[grepl("^X", v)] <- "X"
  out[v == "A0"] <- "default"
  out
}

# Oracles of each place in criterion 2 (plan section 6; B2 uses the true age,
# counted as P1's second oracle, timing (b) only; ruling 12:19 item 3). Since
# Tao's choice of 15:04, P1's oracle is B7b (the full initial-state oracle);
# B7 stays as the "oracle for present states only", a P1 variant reported
# beside it and allowed in criterion 1, but not a context of criterion 2.
bp_oracles <- c(A1 = "P0", B7b = "P1", B2 = "P1", C1 = "P4", D1 = "P5")

# What a label stands for, written beside it in the tables (15:04: X1-X3
# contain B7b, not B7).
bp_label_meaning <- function(label) {
  m <- c(X1 = "A1 + B7b", X2 = "A1 + B7b + C1", X3_noE1 = "A1 + B7b + C1 + D1", X3 = "A1 + B7b + C1 + D1 + E1",
         A0 = "default", A1 = "driver known (P0 oracle)")
  key <- bp_label_key(label)
  out <- unname(m[label])
  out[is.na(out) & bp_label_variant(label) == "B7b"] <- "full initial-state oracle (P1 oracle in criterion 2)"
  out[is.na(out) & bp_label_variant(label) == "B7"] <- "initial-state oracle for present states only"
  out[is.na(out) & grepl("^G1:", label)] <- paste("G1 (depth x100) fit", sub("^G1:", "", label[is.na(out) & grepl("^G1:", label)]))
  out[is.na(out)] <- ""
  out
}

# The label for the E1 predictions of a fit (prediction_e1): A0 -> "E1@A0",
# A1 -> "E1@A1", X3 -> "X3" (X3 = A1 + B7b + C1 + D1 + E1); the plain
# prediction of the X3 fit is "X3_noE1". NA for any other label.
bp_e1_label <- function(label) ifelse(label %in% c("A0", "A1"), paste0("E1@", label), ifelse(label == "X3", "X3", NA_character_))
bp_plain_label <- function(label) ifelse(label == "X3", "X3_noE1", label)

# History as a candidate identity (ruling A5 of 14:28): "interval" when the
# chosen history equals the interval (days), else the number of divisions
# (history x birth_rate). D1 and X3 change birth_rate and so their candidate
# set in days; in divisions their non-interval candidates match the default's.
bp_history_key <- function(history, interval, birth_rate) {
  ifelse(!is.finite(history), NA_character_,
         ifelse(abs(history - interval) < 1e-6 * max(1, interval), "interval",
                sprintf("%.6g div", history * ifelse(is.finite(birth_rate), birth_rate, 1))))
}

# ---- 2. Per data set ------------------------------------------------------------------------

# One row describing a data set. TB-D and G1 data sets have the driver
# study's fields (G1: depth_label "main_x100" / "sparse_x100" and
# base_dataset_id, W1.2); TB-O data sets have scenario and scenario_role
# (AU-4). depth_base = depth_label without "_x100". test: "P-A" (driver, arms
# A1-A3, main depth, T15/T50/T85, c1 visible at the second time point), "P-B"
# (driver, arms A1-A3, sparse depth, T50), else NA. source_id: the TB-D data
# set a G1 data set was drawn from (AU-3), else the data set itself.
bp_dataset_info <- function(ds, set, rules = bp_rules) {
  g <- function(x) if (is.null(x) || !length(x)) NA else x[[1L]]
  vis <- if (!is.null(ds$truth$visibility_t1)) g(ds$truth$visibility_t1) else NA_character_
  arm <- as.character(g(ds$arm))
  effect <- if (!is.na(arm) && arm %in% names(rules$effects)) unname(rules$effects[[arm]]) else NA_real_
  role <- as.character(g(ds$role))
  tp <- as.character(g(ds$timepoint_label))
  depth <- as.character(g(ds$depth_label))
  depth_base <- sub("_x100$", "", depth)
  test <- NA_character_
  if (identical(role, "driver") && !is.na(effect)) {
    if (identical(depth_base, "main") && tp %in% rules$pa_labels && identical(vis, "visible")) test <- "P-A"
    if (identical(depth_base, "sparse") && identical(tp, rules$pb_label)) test <- "P-B"
  }
  src <- if (!is.null(ds$source_id)) ds$source_id else if (!is.null(ds$base_dataset_id)) ds$base_dataset_id else ds$dataset_id
  cls <- if (!is.null(ds$scenario_class)) ds$scenario_class else ds$scenario_role
  data.frame(dataset_id = as.character(ds$dataset_id), set = set, landscape_id = as.character(g(ds$landscape_id)),
             source_id = as.character(g(src)), timing = as.character(g(ds$timing)), arm = arm, effect = effect, role = role,
             timepoint_label = tp, depth_label = depth, depth_base = depth_base, visibility_c1 = as.character(vis),
             interval = as.numeric(g(ds$interval)), scenario = as.character(g(ds$scenario)),
             scenario_class = as.character(g(cls)), test = test,
             n_major = NA_integer_, major_unseen_t0 = NA, absent_t1_share = NA_real_, absent_t1_class = NA_character_,
             stringsAsFactors = FALSE)
}

# The scored nodes of a node table: the benchmark_set rows (TB-D, G1: the
# favoured-step partners appended by the driver study are for the edge
# measures only); every row where there is no benchmark_set column.
bp_scored_nodes <- function(ds) {
  n <- ds$nodes
  if (!is.null(n$benchmark_set)) n <- n[n$benchmark_set %in% TRUE, , drop = FALSE]
  rownames(n) <- NULL
  n
}

# The sidecar of a result file (W1.2's runner: <output without .rds>.prov.rds),
# or NULL.
bp_read_sidecar <- function(path) {
  if (is.na(path)) return(NULL)
  p <- sub("[.]rds$", ".prov.rds", path)
  if (file.exists(p)) readRDS(p) else NULL
}

# Everything per data set. `fit_rows`: the task-table rows of this data set
# (columns label, path). `read_fit`: function(path) returning the stored
# record or NULL (default: readRDS when the file exists). G1 data sets (they
# have `base_nodes`) are scored on their TB-D source's node table with
# `prediction_base` (AU-3, decision of this fix round): the same karyotypes,
# truth and edges as the source, so a G1 value minus the source's value is the
# effect of depth alone. Their majors and inflation come from the G1 fit's own
# states (major-level recovery uses its own `prediction` for the majors).
# Returns list(info, fits, values, scales, kind_domain).
bp_dataset_task <- function(ds, set, fit_rows, read_fit = NULL, rules = bp_rules) {
  if (is.null(read_fit)) read_fit <- function(p) if (!is.na(p) && file.exists(p)) readRDS(p) else NULL
  info <- bp_dataset_info(ds, set, rules)
  id <- info$dataset_id
  is_g1 <- !is.null(ds$base_nodes)
  sds <- ds
  if (is_g1) sds$nodes <- ds$base_nodes
  scored <- bp_scored_nodes(sds)
  is_driver <- identical(info$role, "driver") && !is.null(ds$driver) && length(ds$driver$chr) > 0L
  edges <- if (is_driver) dl_edge_table(sds) else NULL
  fav <- if (is_driver) edges[edges$favoured, , drop = FALSE] else NULL
  needed <- unique(c(scored$karyotype, if (is_driver) c(fav$lo, fav$hi)))
  truth <- stats::setNames(c(sds$nodes$truth_rate, ds$nodes$truth_rate), c(sds$nodes$karyotype, ds$nodes$karyotype))
  truth <- truth[!duplicated(names(truth))]

  # Fit records: plain (G1: base), and E1 where the stored record has a
  # prediction_e1 field (a NULL there = E1 failed); no E1 label on G1 (its E1
  # predictions are on the G1 node table, not the source's).
  recs <- list()
  for (i in seq_len(nrow(fit_rows))) {
    path <- fit_rows$path[[i]]
    raw <- read_fit(path)
    side <- if (!is.null(raw)) bp_read_sidecar(path) else NULL
    lab <- fit_rows$label[[i]]
    is_b8 <- identical(bp_label_variant(lab), "B8")
    r <- bp_fit_record(raw, bp_plain_label(lab), if (is_g1) "base" else "plain", side)
    r$fit_label <- lab
    r$prediction_own <- raw$prediction
    recs[[r$label]] <- bp_fit_status(r, needed, is_b8)
    e1 <- bp_e1_label(lab)
    if (!is_g1 && !is.na(e1) && !is.null(raw) && "prediction_e1" %in% names(raw)) {
      r1 <- bp_fit_record(raw, e1, "e1", side)
      r1$fit_label <- lab
      r1$prediction_own <- raw$prediction
      if (isTRUE(r1$available) && is.null(r1$prediction) && identical(r1$status, "ok") && !isTRUE(r1$extract_failed)) {
        r1$failed <- TRUE
        r1$fail_reason <- "no prediction_e1 stored"
      } else r1 <- bp_fit_status(r1, needed)
      recs[[e1]] <- r1
    }
  }

  # Kinds of pair from the reference domain: the A0 fit's states when that fit
  # is available and has states, else each fit's own domain. The data set's
  # flags for the splits of rulings A2 and A4 come from the same states.
  ref_states <- if (!is.null(recs$A0) && isTRUE(recs$A0$available) && !is.null(recs$A0$extract$states)) recs$A0$extract$states else NULL
  flag_states <- ref_states
  if (is.null(flag_states)) for (f in recs) if (isTRUE(f$available) && !is.null(f$extract$states)) { flag_states <- f$extract$states; break }
  if (!is.null(flag_states)) {
    info$n_major <- sum(flag_states$major)
    info$major_unseen_t0 <- any(flag_states$major & flag_states$count_t0 == 0)
    a <- bp_absent_t1_share(flag_states, ds)
    info$absent_t1_share <- a
    info$absent_t1_class <- bp_absent_t1_class(a)
  }

  fits <- list()
  values <- list()
  scales <- list()
  for (lab in names(recs)) {
    f <- recs[[lab]]
    base_lab <- bp_label_base(lab)
    b <- if (!is.na(base_lab)) recs[[base_lab]] else NULL
    hk <- bp_history_key(f$history, info$interval, f$birth_rate)
    hb <- if (!is.null(b) && isTRUE(b$available)) bp_history_key(b$history, info$interval, b$birth_rate) else NA_character_
    tied <- isTRUE(f$history_tied) || isTRUE(b$history_tied)
    fits[[lab]] <- data.frame(dataset_id = id, label = lab, fit_label = f$fit_label, kind = f$kind,
                              available = f$available, status = f$status, failed = f$failed, fail_reason = f$fail_reason,
                              b8_nan_average = isTRUE(f$b8_nan_average),
                              convergence = f$convergence, code1 = isTRUE(f$convergence == 1L), seconds = f$seconds,
                              history = f$history, history_key = hk, base_label = base_lab, history_key_base = hb,
                              history_tied = tied,
                              # Ruling A3: a switch is not counted where the candidates tie.
                              history_switch = if (!is.na(hk) && !is.na(hb) && !tied) hk != hb else NA,
                              initial_state = if (is.null(f$initial_state)) NA_character_ else f$initial_state,
                              cpu_model = f$cpu_model, host = f$host, build_hash = f$build_hash, so_hash = f$so_hash,
                              stringsAsFactors = FALSE)
    if (!isTRUE(f$available) || isTRUE(f$failed) || isTRUE(f$b8_nan_average)) next
    add <- function(measure, value, n = NA_real_) {
      values[[length(values) + 1L]] <<- data.frame(dataset_id = id, label = lab, measure = measure, value = as.numeric(value),
                                                   n = as.numeric(n), stringsAsFactors = FALSE)
    }
    is_plain <- lab == bp_plain_label(f$fit_label)
    if (is_plain && !is.null(f$extract$scales)) {
      sb <- bp_scales_at_bound(f$extract$scales, rules)
      if (nrow(sb)) scales[[lab]] <- cbind(data.frame(dataset_id = id, label = lab, stringsAsFactors = FALSE), sb)
    }
    st <- f$extract$states
    if (is_driver) {
      if (!is.null(st)) {
        major_pred <- if (is_g1) f$prediction_own else f$prediction
        mr <- bp_major_recovery(st, major_pred, truth, ds$driver)
        add("major_recovery", mr$major_recovery, mr$n_fav_major + mr$n_ref_major)
        add("major_true_diff", mr$true_diff)
        inf <- bp_inflation(st, ds$driver, rules)
        for (m in c("inflation_primary", "inflation_fav_majors", "inflation_risers", "inflation_risers_favoured")) add(m, inf[[m]])
        add("n_risers", inf$n_risers)
        add("counted_fav_domain_t0", inf$counted_fav_domain_t0)
        add("expected_fav_domain_t0", inf$expected_fav_domain_t0)
      }
      dom <- if (!is.null(ref_states)) ref_states else st
      kinds <- if (!is.null(dom)) bp_pair_kind(fav, dom) else rep(NA_character_, nrow(fav))
      em <- bp_edge_measures(edges, f$prediction, kinds)
      for (j in seq_len(nrow(em))) add(em$measure[[j]], em$value[[j]], em$n[[j]])
    }
    bs <- bp_benchmark_scores(scored, f$prediction, rules)
    for (j in seq_len(nrow(bs))) add(bs$measure[[j]], bs$value[[j]])
  }
  list(info = info, fits = do.call(rbind, fits), values = if (length(values)) do.call(rbind, values) else NULL,
       scales = if (length(scales)) do.call(rbind, scales) else NULL, identity = bp_identity_pairs(recs, id),
       kind_domain = if (is.null(ref_states)) "own" else "A0")
}

# Fit pairs with the same arguments (W1.4b AN-1; ruling of 15:1x: kept as a
# free identity check, reported in fit health): X1 = A1 + B7b against B7b@A1;
# B5 at 1e-5 against B3 (same never-seen level), on A0 and on A1. Per data set
# where both fits are available: identical() of the predictions and of the
# extract's states, and the largest absolute difference of the predictions.
bp_identity_pairs_list <- list(c("X1", "B7b@A1"), c("B5_1e-5@A0", "B3@A0"), c("B5_1e-5@A1", "B3@A1"))
bp_identity_pairs <- function(recs, id) {
  rows <- lapply(bp_identity_pairs_list, function(p) {
    a <- recs[[p[[1L]]]]
    b <- recs[[p[[2L]]]]
    if (is.null(a) || is.null(b) || !isTRUE(a$available) || !isTRUE(b$available)) return(NULL)
    pa <- a$prediction
    pb <- b$prediction
    d <- if (!is.null(pa) && !is.null(pb)) suppressWarnings(max(abs(bp_lookup(pa, pb$karyotype) - as.numeric(pb$fitness)), na.rm = TRUE)) else NA_real_
    data.frame(dataset_id = id, label_a = p[[1L]], label_b = p[[2L]],
               identical_prediction = identical(pa, pb), identical_states = identical(a$extract$states, b$extract$states),
               max_abs_prediction_diff = if (is.finite(d)) d else NA_real_, stringsAsFactors = FALSE)
  })
  rows <- Filter(Negate(is.null), rows)
  if (length(rows)) do.call(rbind, rows) else NULL
}

# Share of the data set's cells at the second time point that lie on domain
# states absent from the true population at the first time point (Tao's
# reporting rule (1) of 15:44 for B7b): sum of count_t1 over the domain states
# (`states`: the A0 fit's) not in names(truth$frequency_t0) with a positive
# frequency, over all cells at the second time point. NA without a true t0
# population (TB-O).
bp_absent_t1_share <- function(states, ds) {
  f <- ds$truth$frequency_t0
  if (is.null(f) || is.null(ds$counts)) return(NA_real_)
  present <- names(f)[f > 0]
  total <- sum(ds$counts[, ncol(ds$counts)])
  if (!(total > 0)) return(NA_real_)
  sum(states$count_t1[!states$karyotype %in% present]) / total
}
# Classes of that share: "0%" (exactly 0), "1-9%" (above 0, below 10%),
# "10-39%" (10% to below 40%), ">=40%".
bp_absent_t1_class <- function(share) {
  ifelse(is.na(share), NA_character_, ifelse(share == 0, "0%", ifelse(share < 0.10, "1-9%", ifelse(share < 0.40, "10-39%", ">=40%"))))
}
bp_absent_classes <- c("0%", "1-9%", "10-39%", ">=40%")

# Labels whose code-0 sensitivity is a selected subset (rule (3) of 15:44):
# B7b and X1-X3 (the absent-riser data sets give code 1 under B7b).
bp_selected_code0 <- function(label) {
  !is.na(label) & (bp_label_variant(label) == "B7b" | label %in% c("X1", "X2", "X3", "X3_noE1"))
}
bp_selected_note <- "selected subset (drops absent-riser data sets)"

# ---- 3. Landscape values and the bootstrap ------------------------------------------------

# Draws of landscape indices: n_boot x n, after set.seed(seed) with the
# generator fixed (as the driver study's dl_set_seed()). Cached by n: every
# cell with n landscapes uses the same draws, as if the seed were set before
# each cell.
bp_draw_cache <- new.env(parent = emptyenv())
bp_draws <- function(n, n_boot = bp_rules$n_boot, seed = bp_rules$boot_seed) {
  key <- paste(n, n_boot, seed)
  if (!is.null(bp_draw_cache[[key]])) return(bp_draw_cache[[key]])
  old_kind <- RNGkind()
  on.exit(RNGkind(old_kind[[1L]], old_kind[[2L]], old_kind[[3L]]), add = TRUE)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(seed)
  d <- matrix(sample.int(n, n * n_boot, replace = TRUE), nrow = n_boot)
  assign(key, d, envir = bp_draw_cache)
  d
}

# Median over landscapes with a 95% percentile interval. `v`: one value per
# landscape of the cell, NA for a landscape with a data set in the cell and no
# value. Every landscape of `v` is resampled (the driver study's finding F9);
# each draw's median is over the drawn landscapes with a value; quantile type
# 7 at 2.5% and 97.5%. n = landscapes with a value; enough = n >= 10.
bp_boot_median <- function(v, rules = bp_rules) {
  n_all <- length(v)
  k <- sum(!is.na(v))
  out <- data.frame(n_landscapes = k, n_resampled = n_all, median = NA_real_, ci_low = NA_real_, ci_high = NA_real_,
                    enough = k >= rules$min_landscapes)
  if (!k) return(out)
  d <- bp_draws(n_all, rules$n_boot, rules$boot_seed)
  m <- matrix(v[d], nrow = nrow(d))
  boot <- if (requireNamespace("matrixStats", quietly = TRUE)) matrixStats::rowMedians(m, na.rm = TRUE) else
    apply(m, 1L, stats::median, na.rm = TRUE)
  q <- stats::quantile(boot, c(0.025, 0.975), na.rm = TRUE, names = FALSE, type = 7)
  out$median <- stats::median(v, na.rm = TRUE)
  out$ci_low <- q[[1L]]
  out$ci_high <- q[[2L]]
  out
}

# Per-landscape values of a cell. `rows`: info rows of the cell's data sets
# (dataset_id, landscape_id, effect); `x`: values named by dataset_id (NA
# where missing). Not pooled: each landscape's mean over its data sets of the
# cell. Pooled (ruling 2 of 14:32, AU-11): each landscape's mean, per effect,
# over its data sets, then the mean over the effects it has among the pooled
# ones; attribute "n_both" = landscapes with a value in every pooled effect.
# Every landscape with a data set in the cell is kept (NA when it has no
# value). Returns a named numeric vector, sorted by landscape id.
bp_landscape_values <- function(rows, x, pooled = FALSE) {
  if (!nrow(rows)) return(structure(stats::setNames(numeric(), character()), n_both = NA_integer_))
  v <- unname(x[rows$dataset_id])
  lands <- sort(unique(rows$landscape_id))
  per <- function(sel) vapply(lands, function(l) bp_mean_na(v[sel & rows$landscape_id == l]), numeric(1))
  if (!pooled) return(structure(stats::setNames(per(rep(TRUE, nrow(rows))), lands), n_both = NA_integer_))
  effs <- sort(unique(rows$effect))
  m <- vapply(effs, function(e) per(rows$effect == e), numeric(length(lands)))
  if (is.null(dim(m))) m <- matrix(m, nrow = length(lands))
  structure(stats::setNames(apply(m, 1L, bp_mean_na), lands), n_both = sum(rowSums(!is.na(m)) == ncol(m)))
}

# ---- Cells ----------------------------------------------------------------------------------

# The cells of a set: list of list(timing, effect, test, rows, pooled).
#   driver data (TB-D, G1): timing x effect x test, and per timing x test the
#     pooled x1.3 + x2 cell (effect "pooled_1.3_2");
#   controls (TB-D, G1): per timing, and all;
#   TB-O: per scenario, and pooled core, pooled stress (each landscape's mean
#     over the class's scenarios).
bp_cells <- function(info, kind = c("driver", "control", "tbo"), rules = bp_rules) {
  kind <- match.arg(kind)
  cells <- list()
  addc <- function(timing, effect, test, rows, pooled) {
    cells[[length(cells) + 1L]] <<- list(timing = timing, effect = effect, test = test, rows = rows, pooled = pooled)
  }
  if (kind == "driver") {
    d <- info[!is.na(info$test), , drop = FALSE]
    for (tm in sort(unique(d$timing))) for (ts in c("P-A", "P-B")) {
      for (e in sort(unique(d$effect))) {
        r <- d[d$timing == tm & d$test == ts & d$effect == e, , drop = FALSE]
        if (nrow(r)) addc(tm, as.character(e), ts, r, FALSE)
      }
      r <- d[d$timing == tm & d$test == ts & d$effect %in% rules$pooled_effects, , drop = FALSE]
      if (nrow(r)) addc(tm, "pooled_1.3_2", ts, r, TRUE)
    }
  } else if (kind == "control") {
    d <- info
    for (tm in sort(unique(d$timing))) addc(tm, NA_character_, "control", d[d$timing == tm, , drop = FALSE], FALSE)
    addc("all", NA_character_, "control", d, FALSE)
  } else {
    d <- info
    for (sc in sort(unique(d$scenario))) {
      r <- d[d$scenario == sc, , drop = FALSE]
      addc(NA_character_, NA_character_, sc, r, FALSE)
    }
    for (cl in sort(unique(stats::na.omit(d$scenario_class)))) {
      r <- d[d$scenario_class %in% cl, , drop = FALSE]
      r$effect <- match(r$scenario, sort(unique(r$scenario)))   # pool over scenarios as over effects
      addc(NA_character_, NA_character_, paste0("pooled_", cl), r, TRUE)
    }
  }
  cells
}

# ---- Paired values ----------------------------------------------------------------------------

# Lookup of the value of (dataset_id, label, measure): a list by label, then
# by measure, of numeric vectors named by dataset_id (fast to subset by id).
bp_value_index <- function(values) {
  if (is.null(values) || !nrow(values)) return(list())
  lapply(split(values, values$label), function(v) {
    lapply(split(v, v$measure), function(w) stats::setNames(w$value, w$dataset_id))
  })
}
bp_has <- function(idx, ids, label, measure) {
  v <- idx[[label]][[measure]]
  !is.null(v) && any(ids %in% names(v))
}
bp_get <- function(idx, ids, label, measure) {
  v <- idx[[label]][[measure]]
  if (is.null(v)) return(rep(NA_real_, length(ids)))
  unname(v[ids])
}

# Convergence code 0 and scored, per (dataset_id, label): a list by label of
# logical vectors named by dataset_id.
bp_conv_index <- function(fits) {
  ok <- (fits$convergence %in% 0L) & (fits$available %in% TRUE) & !(fits$failed %in% TRUE)
  lapply(split(data.frame(id = fits$dataset_id, ok = ok, stringsAsFactors = FALSE), fits$label),
         function(x) stats::setNames(x$ok, x$id))
}
bp_code0 <- function(cidx, ids, label) {
  v <- cidx[[label]]
  if (is.null(v)) return(rep(FALSE, length(ids)))
  unname(v[ids]) %in% TRUE
}

# Per data set paired statistic of `with` against `without` on `measure`:
# type "diff": v_with - v_without; type "ratio": v_with / v_without (RMSE
# ratio). NA unless both values exist. `code0`: also NA unless both fits have
# convergence code 0. `without` NULL: the level of `with`.
bp_paired <- function(idx, cidx, ids, with, without, measure, type = "diff", code0 = FALSE) {
  a <- bp_get(idx, ids, with, measure)
  if (code0) a[!bp_code0(cidx, ids, with)] <- NA_real_
  if (is.null(without)) return(stats::setNames(a, ids))
  b <- bp_get(idx, ids, without, measure)
  if (code0) b[!bp_code0(cidx, ids, without)] <- NA_real_
  out <- if (type == "ratio") ifelse(is.finite(a) & is.finite(b) & b > 0, a / b, NA_real_) else a - b
  stats::setNames(out, ids)
}

# Interaction per data set: (V@A0 - A0) - (V@A1 - A1); code0: all four fits code 0.
bp_interaction_values <- function(idx, cidx, ids, key, measure, code0 = FALSE) {
  g0 <- bp_paired(idx, cidx, ids, paste0(key, "@A0"), "A0", measure, "diff", code0)
  g1 <- bp_paired(idx, cidx, ids, paste0(key, "@A1"), "A1", measure, "diff", code0)
  g0 - g1
}

# One summary row of a cell for a per-data-set vector `x`; n_both: in a
# pooled cell, the landscapes with a value in both effects (AU-11).
bp_cell_stat <- function(cell, x, rules = bp_rules) {
  lv <- bp_landscape_values(cell$rows, x, cell$pooled)
  b <- bp_boot_median(lv, rules)
  b$n_pairs <- sum(is.finite(x[cell$rows$dataset_id]))
  b$n_both <- attr(lv, "n_both")
  b
}

# ---- Measure lists and splits -----------------------------------------------------------------

bp_driver_measures <- c("major_recovery", "driver_part_all", "m1_all",
                        paste0("driver_part_", bp_rules$pair_kinds),
                        "inflation_primary", "inflation_fav_majors", "inflation_risers", "inflation_risers_favoured")
bp_score_measures <- function(rules = bp_rules) {
  as.vector(outer(c("rmse_rel_zero", "spearman", "edge_sign_accuracy", "coverage95"), paste0("_d", rules$distances), paste0))
}

# Subsets of the data sets for a label (rulings A2 and A4 of 14:28): every
# label gets "all"; B4 under balance (B4b, labels B4_balance@*) also
# "major_unseen_t0" and "no_major_unseen_t0" (a major with no cell at the
# first time point, from the A0 fit's states); F1 also "n_major_1" and
# "n_major_ge2". Returns a named list of functions info -> logical.
bp_subsets <- function(label) {
  out <- list(all = function(i) rep(TRUE, nrow(i)))
  if (grepl("^B4_balance@", label)) {
    out$major_unseen_t0 <- function(i) i$major_unseen_t0 %in% TRUE
    out$no_major_unseen_t0 <- function(i) i$major_unseen_t0 %in% FALSE
  }
  if (grepl("^F1@", label)) {
    out$n_major_1 <- function(i) i$n_major %in% 1L
    out$n_major_ge2 <- function(i) !is.na(i$n_major) & i$n_major >= 2L
  }
  # Rule (1) of 15:44: B7b (and the X runs, which contain it) by the class of
  # t1 cells on states absent at t0.
  if (bp_selected_code0(label)) {
    for (cl in bp_absent_classes) {
      local({
        k <- cl
        out[[paste0("absent_t1_", k)]] <<- function(i) i$absent_t1_class %in% k
      })
    }
  }
  out
}

# ---- Tables -----------------------------------------------------------------------------------

# Rows of the attribution (or levels) table for one set and kind of cell.
# comparisons: data frame with, without (without NA for levels). Each label is
# also reported on its subsets (bp_subsets()).
bp_table_rows <- function(info, kind, comparisons, measures, idx, cidx, analysis, set_name, rules = bp_rules) {
  rows <- list()
  subset_names <- unique(unlist(lapply(unique(comparisons$with), function(l) names(bp_subsets(l)))))
  for (sub in subset_names) {
    comp <- comparisons[vapply(comparisons$with, function(l) sub %in% names(bp_subsets(l)), logical(1)), , drop = FALSE]
    if (!nrow(comp)) next
    sel <- bp_subsets(comp$with[[1L]])[[sub]](info)
    cells <- bp_cells(info[sel, , drop = FALSE], kind, rules)
    for (cell in cells) {
      ids <- cell$rows$dataset_id
      for (j in seq_len(nrow(comp))) {
        with <- comp$with[[j]]
        without <- comp$without[[j]]
        for (m in measures) {
          # Skip a comparison when one side has no value of this measure in the
          # cell (a label not run on this set, or a measure it does not have).
          if (!bp_has(idx, ids, with, m)) next
          if (!is.na(without) && !bp_has(idx, ids, without, m)) next
          type <- if (grepl("^rmse_d", m)) "ratio" else "diff"
          x <- bp_paired(idx, cidx, ids, with, if (is.na(without)) NULL else without, m, type, analysis == "code0")
          s <- bp_cell_stat(cell, x, rules)
          lw <- bp_landscape_values(cell$rows, bp_paired(idx, cidx, ids, with, NULL, m, "diff", analysis == "code0"), cell$pooled)
          lo <- if (is.na(without)) NULL else
            bp_landscape_values(cell$rows, bp_paired(idx, cidx, ids, without, NULL, m, "diff", analysis == "code0"), cell$pooled)
          rows[[length(rows) + 1L]] <- data.frame(
            analysis = analysis, set = set_name, subset = sub, label = with, label_meaning = bp_label_meaning(with),
            note = if (analysis == "code0" && (bp_selected_code0(with) || bp_selected_code0(without))) bp_selected_note else "",
            place = bp_place(with), comparator = without,
            statistic = if (is.na(without)) "level" else if (type == "ratio") "ratio" else "paired_difference",
            measure = m, timing = cell$timing, effect = cell$effect, test = cell$test,
            n_landscapes = s$n_landscapes, n_resampled = s$n_resampled, n_both_effects = s$n_both, n_pairs = s$n_pairs,
            median = s$median, ci_low = s$ci_low, ci_high = s$ci_high,
            status = if (s$enough) "ok" else "not enough data",
            median_with = suppressWarnings(stats::median(lw, na.rm = TRUE)),
            median_without = if (is.null(lo)) NA_real_ else suppressWarnings(stats::median(lo, na.rm = TRUE)),
            stringsAsFactors = FALSE)
        }
      }
    }
  }
  if (!length(rows)) return(NULL)
  out <- do.call(rbind, rows)
  out$median_with[!is.finite(out$median_with)] <- NA_real_
  out$median_without[!is.finite(out$median_without)] <- NA_real_
  out$diff_of_medians <- out$median_with - out$median_without
  out
}

# The comparisons of the attribution table: every label against A0 and
# against A1 (not itself), and the level of every label.
bp_comparisons <- function(labels) {
  labs <- setdiff(labels, NA)
  rows <- list(data.frame(with = labs, without = NA_character_, stringsAsFactors = FALSE))
  for (c in c("A0", "A1")) if (c %in% labs) rows[[length(rows) + 1L]] <- data.frame(with = setdiff(labs, c), without = c, stringsAsFactors = FALSE)
  do.call(rbind, rows)
}

# Interaction table: for each crossed key (labels key@A0 and key@A1 both
# present), per cell and measure, the median of (V@A0 - A0) - (V@A1 - A1)
# with its interval. in_plan_table: a P1 variant (the plan's table) or another
# (extra).
bp_interaction_rows <- function(info, labels, measures, idx, cidx, analysis, set_name, rules = bp_rules) {
  keys <- unique(bp_label_key(labels[grepl("@A0$", labels)]))
  keys <- keys[paste0(keys, "@A1") %in% labels]
  cells <- bp_cells(info, "driver", rules)
  rows <- list()
  for (cell in cells) for (key in keys) for (m in measures) {
    ids <- cell$rows$dataset_id
    x <- bp_interaction_values(idx, cidx, ids, key, m, analysis == "code0")
    s <- bp_cell_stat(cell, x, rules)
    g0 <- bp_cell_stat(cell, bp_paired(idx, cidx, ids, paste0(key, "@A0"), "A0", m, "diff", analysis == "code0"), rules)
    g1 <- bp_cell_stat(cell, bp_paired(idx, cidx, ids, paste0(key, "@A1"), "A1", m, "diff", analysis == "code0"), rules)
    rows[[length(rows) + 1L]] <- data.frame(
      analysis = analysis, set = set_name, key = key, key_meaning = bp_label_meaning(paste0(key, "@A0")),
      note = if (analysis == "code0" && bp_selected_code0(paste0(key, "@A0"))) bp_selected_note else "", place = bp_place(paste0(key, "@A0")),
      in_plan_table = bp_place(paste0(key, "@A0")) == "P1", measure = m,
      timing = cell$timing, effect = cell$effect, test = cell$test,
      n_landscapes = s$n_landscapes, n_resampled = s$n_resampled, n_both_effects = s$n_both,
      median = s$median, ci_low = s$ci_low, ci_high = s$ci_high,
      status = if (s$enough) "ok" else "not enough data",
      gain_on_A0 = g0$median, gain_on_A0_ci_low = g0$ci_low, gain_on_A0_ci_high = g0$ci_high,
      gain_on_A1 = g1$median, gain_on_A1_ci_low = g1$ci_low, gain_on_A1_ci_high = g1$ci_high,
      stringsAsFactors = FALSE)
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# ---- The step-3 rule ------------------------------------------------------------------------

# Measures of criterion 1 per place (plan section 6): major-level recovery and
# the driver part of M1 over all pairs; for P0 also the driver study's M1_all.
bp_c1_measures <- function(place) {
  if (identical(place, "P0")) c("major_recovery", "driver_part_all", "m1_all") else c("major_recovery", "driver_part_all")
}

# Candidates of criterion 1 (label, comparator): every label of P1-P5 on A0
# against A0, and A1 against A0 (P0); except C1 (ruling 1 of 14:32, AU-10):
# P4's oracle gain for C1 is C1 on A1 against A1 (the form of the effect
# beyond knowing the driver); C1 on A0 against A0 is reported outside the rule.
bp_candidates <- function(labels) {
  lab <- labels[(grepl("@A0$", labels) & bp_place(labels) %in% paste0("P", 1:5)) | labels == "A1"]
  cmp <- rep("A0", length(lab))
  c1 <- bp_label_key(lab) == "C1"
  lab[c1] <- "C1@A1"
  cmp[c1] <- "A1"
  out <- data.frame(label = lab, comparator = cmp, stringsAsFactors = FALSE)
  out[out$label %in% labels | out$label == "A1", , drop = FALSE]
}

# The contexts of criterion 2 for a candidate of a place: each is "with
# another place's oracle on": the candidate's gain measured on top of that
# oracle (with) against the oracle alone (without). From the crossed runs and
# X1-X3 (plan section 6; rules of 11:38, 12:19 item 3, 14:32 item 1).
#   P0 (A1): O@A1 vs O@A0 for O in {B7b, B2, D1}; X1 vs B7b@A0. C1 is NOT
#     another place's oracle for P0 (it carries the driver's chromosome,
#     reference and direction).
#   P1-P5 (V@A0): V@A1 vs A1 (P0's oracle on); B7b: X2 vs C1@A1; D1: X3_noE1 vs
#     X2; E1: X3 vs X3_noE1.
#   C1 (judged on A1): X2 vs X1 (A1 + B7b on); its A1 context is criterion 1 itself.
#   (Since 15:04 X1-X3 contain B7b; B7, the oracle for present states only,
#   has only the A1 context.)
bp_contexts <- function(label, labels) {
  place <- bp_place(label)
  key <- bp_label_key(label)
  out <- list()
  addx <- function(context, with, without) out[[length(out) + 1L]] <<- data.frame(context = context, with = with, without = without,
                                                                                    stringsAsFactors = FALSE)
  if (place == "P0") {
    for (o in setdiff(names(bp_oracles)[bp_oracles != "P0"], "C1")) {
      addx(paste0(o, " on (", bp_oracles[[o]], " oracle)"), paste0(o, "@A1"), paste0(o, "@A0"))
    }
    if ("X1" %in% labels) addx("B7b on (P1 oracle), via X1 = A1 + B7b", "X1", "B7b@A0")
  } else if (key == "C1") {
    addx("A1 + B7b on (P0, P1 oracles)", "X2", if ("X1" %in% labels) "X1" else "B7b@A1")
  } else {
    addx("A1 on (P0 oracle)", paste0(key, "@A1"), "A1")
    if (key == "B7b") addx("A1 + C1 on (P0, P4 oracles)", "X2", "C1@A1")
    if (key == "D1") addx("A1 + B7b + C1 on (P0, P1, P4 oracles)", "X3_noE1", "X2")
    if (key == "E1") addx("A1 + B7b + C1 + D1 on (P0, P1, P4, P5 oracles)", "X3", "X3_noE1")
  }
  do.call(rbind, out)
}

# The step-3 rule, per place and timing, on TB-D's driver data, pooled
# x1.3 + x2 cells (C5c), main analysis, test P-A only (ruling 12:19 item 2,
# AU-1; `tests = "P-B"` gives the table reported beside it, which does not
# decide).
#   Criterion 1 for a candidate (bp_candidates(); measure of bp_c1_measures()):
#   the paired gain against its comparator has median >= 0.10 and ci_low > 0,
#   with >= 10 landscapes.
#   Criterion 2 (explained away, log 11:38): for each context of
#   bp_contexts(), the candidate's gain with that oracle on, same measure,
#   timing, test and pooled cell:
#     "not run"          no fit of `with` or `without` in the cell;
#     "not enough data"  fewer than 10 landscapes (counts as not passed);
#     "explained away"   median < 0.05 or ci_low <= 0;
#     "holds"            otherwise.
#   Criterion 2 holds when no context is "explained away" or "not enough
#   data", and at least one context "holds".
#   A candidate passes with both; a place passes a timing when one of its
#   candidates passes; a place passes when it passes in either timing.
# Returns list(candidates, contexts, places, verdict).
bp_step3 <- function(info, idx, cidx, labels, fits, rules = bp_rules, tests = "P-A") {
  cells <- Filter(function(c) identical(c$effect, "pooled_1.3_2") && c$test %in% tests, bp_cells(info, "driver", rules))
  cands <- bp_candidates(labels)
  have_fit <- function(label, ids) any(fits$dataset_id %in% ids & fits$label == label & fits$available)
  cand <- list()
  ctx <- list()
  for (cell in cells) {
    ids <- cell$rows$dataset_id
    for (k in seq_len(nrow(cands))) {
      lab <- cands$label[[k]]
      cmp <- cands$comparator[[k]]
      place <- bp_place(lab)
      for (m in bp_c1_measures(place)) {
        s <- bp_cell_stat(cell, bp_paired(idx, cidx, ids, lab, cmp, m), rules)
        c1 <- isTRUE(s$enough) && isTRUE(s$median >= rules$gain_c1 - rules$eps) && isTRUE(s$ci_low > 0)
        cx <- bp_contexts(lab, labels)
        status <- character()
        for (j in seq_len(nrow(cx))) {
          run <- have_fit(cx$with[[j]], ids) && have_fit(cx$without[[j]], ids)
          g <- if (run) bp_cell_stat(cell, bp_paired(idx, cidx, ids, cx$with[[j]], cx$without[[j]], m), rules) else
            data.frame(n_landscapes = 0L, n_resampled = 0L, median = NA_real_, ci_low = NA_real_, ci_high = NA_real_, enough = FALSE,
                       n_pairs = 0L, n_both = NA_integer_)
          st <- if (!run) "not run" else if (!g$enough) "not enough data" else
            if (g$median < rules$gain_c2 - rules$eps || g$ci_low <= 0) "explained away" else "holds"
          status <- c(status, st)
          ctx[[length(ctx) + 1L]] <- data.frame(place = place, label = lab, measure = m, timing = cell$timing, test = cell$test,
                                                context = cx$context[[j]], with = cx$with[[j]], with_meaning = bp_label_meaning(cx$with[[j]]),
                                                without = cx$without[[j]], without_meaning = bp_label_meaning(cx$without[[j]]),
                                                n_landscapes = g$n_landscapes, n_resampled = g$n_resampled, n_both_effects = g$n_both,
                                                median = g$median, ci_low = g$ci_low, ci_high = g$ci_high, status = st,
                                                borderline = isTRUE(abs(g$median - rules$gain_c2) < 0.005) || isTRUE(abs(g$ci_low) < 0.005),
                                                stringsAsFactors = FALSE)
        }
        c2 <- !any(status %in% c("explained away", "not enough data")) && any(status == "holds")
        cand[[length(cand) + 1L]] <- data.frame(
          place = place, label = lab, label_meaning = bp_label_meaning(lab), comparator = cmp, measure = m, timing = cell$timing, test = cell$test,
          n_landscapes = s$n_landscapes, n_resampled = s$n_resampled, n_both_effects = s$n_both,
          gain = s$median, ci_low = s$ci_low, ci_high = s$ci_high,
          c1_status = if (!s$enough) "not enough data" else if (c1) "pass" else "fail",
          c1_borderline = isTRUE(abs(s$median - rules$gain_c1) < 0.005) || isTRUE(abs(s$ci_low) < 0.005),
          c2_contexts = paste(paste0(cx$context, ": ", status), collapse = "; "),
          c2_status = if (c2) "pass" else if (any(status == "explained away")) "explained away" else
            if (any(status == "not enough data")) "not evaluable (not enough data)" else "not evaluable (no context run)",
          pass = c1 && c2, stringsAsFactors = FALSE)
      }
    }
  }
  cand <- if (length(cand)) do.call(rbind, cand) else NULL
  ctx <- if (length(ctx)) do.call(rbind, ctx) else NULL
  places <- list()
  for (p in paste0("P", 0:5)) for (tm in sort(unique(info$timing[!is.na(info$test)]))) {
    x <- if (is.null(cand)) NULL else cand[cand$place == p & cand$timing == tm, , drop = FALSE]
    if (is.null(x) || !nrow(x)) {
      places[[length(places) + 1L]] <- data.frame(place = p, timing = tm, n_candidates = 0L, n_c1 = 0L, n_pass = 0L,
                                                  pass = FALSE, best_label = NA_character_, best_comparator = NA_character_,
                                                  best_measure = NA_character_, best_test = NA_character_, best_gain = NA_real_,
                                                  best_ci_low = NA_real_, best_ci_high = NA_real_, best_c2 = NA_character_,
                                                  note = "no candidate fits", stringsAsFactors = FALSE)
      next
    }
    pool <- if (any(x$pass)) x[x$pass, ] else if (any(x$c1_status == "pass")) x[x$c1_status == "pass", ] else x
    best <- pool[which.max(ifelse(is.na(pool$gain), -Inf, pool$gain)), ]
    places[[length(places) + 1L]] <- data.frame(
      place = p, timing = tm, n_candidates = nrow(x), n_c1 = sum(x$c1_status == "pass"), n_pass = sum(x$pass),
      pass = any(x$pass), best_label = best$label, best_comparator = best$comparator, best_measure = best$measure,
      best_test = best$test, best_gain = best$gain, best_ci_low = best$ci_low, best_ci_high = best$ci_high,
      best_c2 = best$c2_contexts,
      note = if (any(x$pass)) "best passing candidate" else if (any(x$c1_status == "pass")) "criterion 1 met, criterion 2 not" else
        "criterion 1 not met (best gain shown)", stringsAsFactors = FALSE)
  }
  places <- do.call(rbind, places)
  verdict <- do.call(rbind, lapply(paste0("P", 0:5), function(p) {
    x <- places[places$place == p, , drop = FALSE]
    data.frame(place = p, pass = any(x$pass), timings = paste(x$timing[x$pass], collapse = ","),
               outcome = if (any(x$pass)) "goes to step 3" else "closed (table as record)",
               tests = paste(tests, collapse = ","), stringsAsFactors = FALSE)
  }))
  list(candidates = cand, contexts = ctx, places = places, verdict = verdict)
}

# ---- H1-H4 ----------------------------------------------------------------------------------

# H families: the default (A0) and the levels tried. For each family, group
# (TB-O core scenario; TB-D driver data in a P-A/P-B cell; TB-D controls) and
# distance: per data set ratio rmse(A0) / rmse(value); per landscape the mean;
# the median over landscapes. The default is "within" when for every value
# tried that median is at most 1.02. Descriptive.
bp_h_table <- function(info_all, idx, labels, rules = bp_rules) {
  fam <- unique(bp_label_variant(labels[grepl("^H[0-9]", labels)]))
  rows <- list()
  groups <- list()
  tbo <- info_all[info_all$set == "TB-O" & info_all$scenario_class %in% "core", , drop = FALSE]
  for (sc in sort(unique(tbo$scenario))) groups[[paste("TB-O", sc)]] <- tbo[tbo$scenario == sc, , drop = FALSE]
  groups[["TB-D driver (P-A, P-B cells)"]] <- info_all[info_all$set == "TB-D" & !is.na(info_all$test), , drop = FALSE]
  groups[["TB-D controls"]] <- info_all[info_all$set == "TB-D" & info_all$role %in% "control", , drop = FALSE]
  for (h in fam) {
    levels <- labels[bp_label_variant(labels) == h]
    for (g in names(groups)) {
      r <- groups[[g]]
      if (!nrow(r)) next
      for (d in rules$distances) {
        m <- paste0("rmse_d", d)
        a0 <- bp_get(idx, r$dataset_id, "A0", m)
        ratios <- vapply(levels, function(l) {
          b <- bp_get(idx, r$dataset_id, l, m)
          x <- stats::setNames(ifelse(is.finite(a0) & is.finite(b) & b > 0, a0 / b, NA_real_), r$dataset_id)
          suppressWarnings(stats::median(bp_landscape_values(r, x, FALSE), na.rm = TRUE))
        }, numeric(1))
        rmse_med <- vapply(c("A0", levels), function(l) {
          suppressWarnings(stats::median(bp_landscape_values(r, stats::setNames(bp_get(idx, r$dataset_id, l, m), r$dataset_id), FALSE),
                                         na.rm = TRUE))
        }, numeric(1))
        ok <- is.finite(ratios)
        worst <- if (!any(ok)) NA_character_ else names(ratios)[ok][which.max(ratios[ok])]
        rows[[length(rows) + 1L]] <- data.frame(
          family = h, group = g, distance = d, n_landscapes = length(unique(r$landscape_id)),
          values = paste(c("A0", levels), collapse = ","),
          median_rmse = paste(sprintf("%.5g", rmse_med), collapse = ","),
          ratio_default_over_value = paste(sprintf("%.4f", ratios), collapse = ","),
          max_ratio = if (!any(ok)) NA_real_ else max(ratios[ok]), max_ratio_value = worst,
          default_within_0.02 = if (!any(ok)) NA else max(ratios[ok]) <= rules$h_ratio,
          stringsAsFactors = FALSE)
      }
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# H4: share of fits with a free scale at a bound, per set and label (plain
# fits), and per scale.
bp_h4_table <- function(scales, info_all) {
  if (is.null(scales) || !nrow(scales)) return(NULL)
  s <- merge(scales, info_all[c("dataset_id", "set")], by = "dataset_id")
  s$at_bound <- s$at_lower | s$at_upper
  per_fit <- stats::aggregate(at_bound ~ dataset_id + label + set, s, any)
  a <- stats::aggregate(at_bound ~ set + label, per_fit, function(z) c(n = length(z), share = mean(z)))
  a <- data.frame(set = a$set, label = a$label, scale = "any", n_fits = a$at_bound[, "n"], share_at_bound = a$at_bound[, "share"],
                  share_at_lower = NA_real_, share_at_upper = NA_real_, stringsAsFactors = FALSE)
  b <- stats::aggregate(cbind(at_lower, at_upper) ~ set + label + scale, s, mean)
  n <- stats::aggregate(at_lower ~ set + label + scale, s, length)
  b <- data.frame(set = b$set, label = b$label, scale = b$scale, n_fits = n$at_lower, share_at_bound = b$at_lower + b$at_upper,
                  share_at_lower = b$at_lower, share_at_upper = b$at_upper, stringsAsFactors = FALSE)
  out <- rbind(a, b)
  out[order(out$set, out$label, out$scale), ]
}

# ---- Fit health (C4) --------------------------------------------------------------------------

# Per set x label x cell: rows, available, failed (by reason), B8 fits with a
# non-finite average and a finite prediction_choose (ruling A6, not failed),
# code-1 share among the scored fits, median seconds, history pairs with the
# base label (in candidate identity, ruling A5), switches, ties left out
# (ruling A3), platform.
bp_health_table <- function(fits, info_all) {
  f <- merge(fits, info_all[c("dataset_id", "set", "timing", "effect", "test", "role", "scenario")], by = "dataset_id")
  f$cell <- ifelse(!is.na(f$test), paste(f$timing, f$effect, f$test), ifelse(f$set == "TB-O", f$scenario, paste(f$role, f$timing)))
  grp <- split(f, list(f$set, f$label, f$cell), drop = TRUE)
  out <- do.call(rbind, lapply(grp, function(x) {
    sc <- x[x$available & !x$failed & !x$b8_nan_average, , drop = FALSE]
    data.frame(set = x$set[[1L]], label = x$label[[1L]], cell = x$cell[[1L]], n_rows = nrow(x),
               n_available = sum(x$available), n_failed = sum(x$failed %in% TRUE),
               fail_reasons = paste(unique(x$fail_reason[x$failed %in% TRUE]), collapse = "; "),
               n_b8_nan_average = sum(x$b8_nan_average %in% TRUE),
               code1_share = if (nrow(sc)) mean(sc$code1) else NA_real_,
               median_seconds = if (nrow(sc)) stats::median(sc$seconds, na.rm = TRUE) else NA_real_,
               history_pairs = sum(!is.na(x$history_switch)), history_switch_share = if (any(!is.na(x$history_switch)))
                 mean(x$history_switch, na.rm = TRUE) else NA_real_,
               history_tied_left_out = sum(x$history_tied %in% TRUE & x$available),
               cpu_models = paste(sort(unique(stats::na.omit(x$cpu_model))), collapse = " | "), stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out[order(out$set, out$label, out$cell), ]
}

# Fit health of B7b and X1-X3 (and A0, A1, B7 beside them) by the class of
# t1 cells on states absent at t0 (rule (1) of 15:44), per set, label, timing
# and class: fits, failed, code-1 share among the scored fits, median seconds,
# history ties (rule (4): the history is inert under B7b).
bp_health_by_absent_class <- function(fits, info_all) {
  labs <- c("A0", "A1", "B7@A0", "B7@A1", "B7b@A0", "B7b@A1", "X1", "X2", "X3_noE1", "X3")
  f <- fits[fits$label %in% labs & fits$available %in% TRUE, , drop = FALSE]
  if (!nrow(f)) return(NULL)
  f <- merge(f, info_all[c("dataset_id", "set", "timing", "role", "absent_t1_class")], by = "dataset_id")
  f <- f[!is.na(f$absent_t1_class), , drop = FALSE]
  if (!nrow(f)) return(NULL)
  rows <- list()
  for (tm in c(sort(unique(f$timing)), "all")) {
    g <- if (tm == "all") f else f[f$timing %in% tm, , drop = FALSE]
    if (!nrow(g)) next
    for (key in unique(paste(g$set, g$label, g$absent_t1_class, sep = "\r"))) {
      x <- g[paste(g$set, g$label, g$absent_t1_class, sep = "\r") == key, , drop = FALSE]
      sc <- x[!x$failed & !x$b8_nan_average, , drop = FALSE]
      rows[[length(rows) + 1L]] <- data.frame(set = x$set[[1L]], label = x$label[[1L]], label_meaning = bp_label_meaning(x$label[[1L]]),
                                              timing = tm, absent_t1_class = x$absent_t1_class[[1L]], n_fits = nrow(x),
                                              n_failed = sum(x$failed), code1_share = if (nrow(sc)) mean(sc$code1) else NA_real_,
                                              median_seconds = if (nrow(sc)) stats::median(sc$seconds, na.rm = TRUE) else NA_real_,
                                              history_tied_share = mean(x$history_tied %in% TRUE), stringsAsFactors = FALSE)
    }
  }
  out <- do.call(rbind, rows)
  out$absent_t1_class <- factor(out$absent_t1_class, levels = bp_absent_classes)
  out <- out[order(out$set, out$label, out$timing, out$absent_t1_class), ]
  out$absent_t1_class <- as.character(out$absent_t1_class)
  rownames(out) <- NULL
  out
}

# ---- Platform (C1, AU-5) ----------------------------------------------------------------------

# One CPU model, one karst.so hash and one build record over every scored fit
# (plain and e1 records of a fit share them). Returns list(ok, table, problems).
bp_platform_check <- function(fits) {
  sc <- fits[fits$available %in% TRUE & !(fits$failed %in% TRUE) & fits$kind != "e1", , drop = FALSE]
  fld <- c("cpu_model", "so_hash", "build_hash")
  tab <- do.call(rbind, lapply(fld, function(k) {
    v <- sc[[k]]
    data.frame(field = k, n_fits = length(v), n_missing = sum(is.na(v)), n_distinct = length(unique(stats::na.omit(v))),
               values = paste(sort(unique(stats::na.omit(v))), collapse = " | "), stringsAsFactors = FALSE)
  }))
  problems <- tab$field[tab$n_missing > 0 | tab$n_distinct != 1L]
  list(ok = !length(problems) && nrow(sc) > 0, table = tab, problems = problems)
}

# ---- G1 against its source (AU-3) ---------------------------------------------------------------

# Values and fit rows of G1 relabelled onto their TB-D source: dataset_id :=
# source_id, label := "G1:<label>", so that "G1:A0" against "A0" is a paired
# difference per source data set (the effect of 100 times the depth).
bp_g1_onto_source <- function(values, fits, info) {
  g1 <- info[info$set == "G1", c("dataset_id", "source_id")]
  if (!nrow(g1) || is.null(values)) return(list(values = NULL, fits = NULL))
  v <- values[values$dataset_id %in% g1$dataset_id, , drop = FALSE]
  v$dataset_id <- g1$source_id[match(v$dataset_id, g1$dataset_id)]
  v$label <- paste0("G1:", v$label)
  f <- fits[fits$dataset_id %in% g1$dataset_id, , drop = FALSE]
  f$dataset_id <- g1$source_id[match(f$dataset_id, g1$dataset_id)]
  f$label <- paste0("G1:", f$label)
  list(values = v, fits = f)
}

# ---- Collect --------------------------------------------------------------------------------

bp_write <- function(x, out_dir, name) {
  if (is.null(x)) x <- data.frame(note = "no rows")
  utils::write.table(x, file.path(out_dir, paste0(name, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  invisible(nrow(x))
}

# The analysis. `results`: list of bp_dataset_task() outputs; `expected`:
# task-table rows (dataset_id, label) that must exist; `out_dir`: where the
# TSV tables go. `allow_incomplete` (smoke tests only): write the tables even
# when fits are missing; `allow_platform_mix` (smoke tests only): write them
# even when the platform check fails. Each writes a banner file.
bp_analyse <- function(results, expected, out_dir, allow_incomplete = FALSE, allow_platform_mix = FALSE, label_note = "",
                       rules = bp_rules) {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  unlink(file.path(out_dir, c("INCOMPLETE.md", "incomplete.tsv", "PLATFORM.md")))
  if (!length(results)) {
    writeLines(c(sprintf("# INCOMPLETE (%s)", format(Sys.time(), "%Y-%m-%d %H:%M %Z")), "", "No task output at all. No tables written."),
               file.path(out_dir, "INCOMPLETE.md"))
    return(invisible(list(complete = FALSE, missing = expected)))
  }
  info <- do.call(rbind, lapply(results, `[[`, "info"))
  fits <- do.call(rbind, lapply(results, `[[`, "fits"))
  values <- do.call(rbind, lapply(results, `[[`, "values"))
  scales <- do.call(rbind, lapply(results, `[[`, "scales"))
  # Completeness (the driver study's ruling S1).
  key_e <- paste(expected$dataset_id, expected$label)
  key_a <- paste(fits$dataset_id, fits$fit_label)[fits$available & fits$kind != "e1"]
  missing <- expected[!key_e %in% key_a, , drop = FALSE]
  extra <- setdiff(info$dataset_id, expected$dataset_id)
  complete <- !nrow(missing) && !length(extra)
  if (!complete) {
    utils::write.table(missing, file.path(out_dir, "incomplete.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    writeLines(c(sprintf("# INCOMPLETE (%s)", format(Sys.time(), "%Y-%m-%d %H:%M %Z")), "",
                 sprintf("%d expected fits missing; %d task outputs not in the task table.", nrow(missing), length(extra)),
                 if (allow_incomplete) "Tables written anyway (allow_incomplete): NOT A RESULT." else "No tables written."),
               file.path(out_dir, "INCOMPLETE.md"))
    if (!allow_incomplete) return(invisible(list(complete = FALSE, missing = missing)))
  }
  # One platform and one build (C1, AU-5).
  plat <- bp_platform_check(fits)
  bp_write(plat$table, out_dir, "platform")
  if (!plat$ok) {
    writeLines(c(sprintf("# PLATFORM CHECK FAILED (%s)", format(Sys.time(), "%Y-%m-%d %H:%M %Z")), "",
                 paste("Fields with a missing value or not exactly one value over the scored fits:", paste(plat$problems, collapse = ", ")),
                 if (allow_platform_mix) "Tables written anyway (allow_platform_mix): NOT A RESULT." else "No tables written."),
               file.path(out_dir, "PLATFORM.md"))
    if (!allow_platform_mix) return(invisible(list(complete = complete, platform_ok = FALSE, platform = plat$table)))
  }
  if (nzchar(label_note)) writeLines(label_note, file.path(out_dir, "LABEL.md"))
  checks <- data.frame(check = c("complete", "platform_ok", "n_cpu_models", "n_so_hashes", "n_build_hashes", "kinds_from_A0_domain"),
                       value = c(as.character(complete), as.character(plat$ok), plat$table$n_distinct[plat$table$field == "cpu_model"],
                                 plat$table$n_distinct[plat$table$field == "so_hash"],
                                 plat$table$n_distinct[plat$table$field == "build_hash"],
                                 sum(vapply(results, function(r) identical(r$kind_domain, "A0"), logical(1)))),
                       stringsAsFactors = FALSE)
  bp_write(checks, out_dir, "checks")
  bp_write(info, out_dir, "datasets")
  bp_write(fits, out_dir, "fits")
  bp_write(values, out_dir, "values")
  onto <- bp_g1_onto_source(values, fits, info)
  idx <- bp_value_index(rbind(values, onto$values))
  cidx <- bp_conv_index(rbind(fits, onto$fits))
  labels <- sort(unique(fits$label[fits$available]))
  comps <- bp_comparisons(labels)
  g1_comps <- data.frame(with = paste0("G1:", intersect(c("A0", "A1"), labels)), without = intersect(c("A0", "A1"), labels),
                         stringsAsFactors = FALSE)
  score_meas <- c(bp_score_measures(rules), paste0("rmse_d", rules$distances))
  att <- list()
  inter <- list()
  for (analysis in c("main", "code0")) {
    for (set_name in c("TB-D", "G1")) {
      d <- info[info$set == set_name & !is.na(info$test), , drop = FALSE]
      if (nrow(d)) {
        meas <- if (set_name == "G1") c(bp_driver_measures, score_meas) else bp_driver_measures
        att[[length(att) + 1L]] <- bp_table_rows(d, "driver", comps, meas, idx, cidx, analysis, set_name, rules)
        if (set_name == "TB-D") inter[[length(inter) + 1L]] <- bp_interaction_rows(d, labels, bp_driver_measures, idx, cidx, analysis,
                                                                                   set_name, rules)
      }
      ctl <- info[info$set == set_name & info$role %in% "control", , drop = FALSE]
      if (nrow(ctl)) att[[length(att) + 1L]] <- bp_table_rows(ctl, "control", comps, score_meas, idx, cidx, analysis,
                                                              paste(set_name, "controls"), rules)
    }
    # G1 against its TB-D source, on the source's cells (AU-3).
    src <- info[info$set == "TB-D" & info$dataset_id %in% info$source_id[info$set == "G1"], , drop = FALSE]
    if (nrow(src) && nrow(g1_comps)) {
      sd <- src[!is.na(src$test), , drop = FALSE]
      if (nrow(sd)) att[[length(att) + 1L]] <- bp_table_rows(sd, "driver", g1_comps, c(bp_driver_measures, score_meas), idx, cidx,
                                                             analysis, "G1 - TB-D source", rules)
      sc <- src[src$role %in% "control", , drop = FALSE]
      if (nrow(sc)) att[[length(att) + 1L]] <- bp_table_rows(sc, "control", g1_comps, score_meas, idx, cidx, analysis,
                                                             "G1 - TB-D source, controls", rules)
    }
    tbo <- info[info$set == "TB-O", , drop = FALSE]
    if (nrow(tbo)) att[[length(att) + 1L]] <- bp_table_rows(tbo, "tbo", comps, score_meas, idx, cidx, analysis, "TB-O", rules)
  }
  att <- do.call(rbind, att)
  inter <- do.call(rbind, inter)
  bp_write(att, out_dir, "attribution")
  bp_write(inter, out_dir, "interaction")
  tbd <- info[info$set == "TB-D" & !is.na(info$test), , drop = FALSE]
  rule <- if (nrow(tbd)) bp_step3(tbd, idx, cidx, labels, fits, rules, tests = "P-A") else NULL
  if (!is.null(rule)) {
    bp_write(rule$candidates, out_dir, "step3_candidates")
    bp_write(rule$contexts, out_dir, "step3_criterion2")
    bp_write(rule$places, out_dir, "step3_places")
    bp_write(rule$verdict, out_dir, "step3_verdict")
    # P-B beside it: the same rule on P-B, which does not decide (ruling 12:19 item 2).
    pb <- bp_step3(tbd, idx, cidx, labels, fits, rules, tests = "P-B")
    if (!is.null(pb$places)) {
      pb$places$decides <- FALSE
      pb$places$note <- paste(pb$places$note, "(P-B: reported beside the rule, does not decide)")
      bp_write(pb$places, out_dir, "step3_places_PB_does_not_decide")
      bp_write(pb$candidates, out_dir, "step3_candidates_PB_does_not_decide")
    }
  }
  bp_write(bp_h_table(info, idx, labels, rules), out_dir, "h1_h3")
  bp_write(bp_h4_table(scales, info), out_dir, "h4_scales")
  bp_write(bp_health_table(fits, info), out_dir, "fit_health")
  bp_write(bp_health_by_absent_class(fits, info), out_dir, "fit_health_b7b_by_absent_class")
  ident <- do.call(rbind, lapply(results, `[[`, "identity"))
  if (!is.null(ident)) {
    ident <- merge(ident, info[c("dataset_id", "set")], by = "dataset_id")
    summ <- do.call(rbind, lapply(split(ident, paste(ident$set, ident$label_a, ident$label_b)), function(x) {
      data.frame(set = x$set[[1L]], label_a = x$label_a[[1L]], label_b = x$label_b[[1L]], n_pairs = nrow(x),
                 n_identical_prediction = sum(x$identical_prediction), n_identical_states = sum(x$identical_states),
                 max_abs_prediction_diff = suppressWarnings(max(x$max_abs_prediction_diff, na.rm = TRUE)), stringsAsFactors = FALSE)
    }))
    bp_write(ident, out_dir, "fit_health_identity_pairs")
    bp_write(summ, out_dir, "fit_health_identity")
  } else bp_write(NULL, out_dir, "fit_health_identity")
  invisible(list(complete = complete, platform_ok = plat$ok, info = info, fits = fits, attribution = att, interaction = inter,
                 rule = rule))
}
