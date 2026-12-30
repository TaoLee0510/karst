# WP2, step 30: the evidence matrix and its companion tables.
#
#   Rscript wp2_realdata/30_evidence.R
#
# Reads WP2_OUT/scores/wp2/{inputs,descendants,between,passages,fits}.tsv and
# {t2,fc,t3}.rds (steps 10, 13, 20), and the frozen Fig. 2c references of
# round 6ae2a24 (results_rc/part1_paper/round_6ae2a24/tables/
# salehi_reference.Rds: forked sister passages, unrelated lineages; they do
# not depend on any fit). Writes WP2_OUT/tables/wp2/:
#   evidence_matrix.tsv  one row per target x metric x variant x comparison x
#                        design x horizon x subset x version: estimate, 95%
#                        interval, the two values, rows, trajectories,
#                        sub-lines, lineage types, scored passages, rows
#                        attempted and missing per side, the evaluation set
#   units.tsv            per target, design and subset: rows attempted,
#                        trajectories, sub-lines, lineage types, PDX models,
#                        distinct scored passages (one passage is scored by
#                        every overlapping trajectory and minobs that reaches
#                        it); and the rows per lineage type
#   missing.tsv          per target, design and arm: fits attempted, ran,
#                        failed, never run; rows attempted, scored, unscored
#   missing_pairs.tsv    per compared pair of arms: rows both score, rows only
#                        one scores, and that one's gain over "no change" there
#   cv_diagnostics.tsv   each arm's cross-validation score (median, share > 0):
#                        method-specific diagnostics, not comparable between
#                        methods and not in the matrix (review point 2.6)
#
# Definitions (tables/wp2/DESIGN.md has them in full):
#   arms       method x design ("ends" = first and last passage, "all" = every
#              passage; trajectories of 3 or more passages)
#   targets    T2 retrospective fit (training time points: first, in between,
#              last), T3 left-out passages in between, T4 next passage, T5
#              later passages by days ahead, T6 forks (each daughter of a
#              parent with two or more), with the baselines of T7
#   metrics    log score per cell (eps 0.01; variant e3 = eps 0.001),
#              "closer than no change" (Wasserstein; T4 at the paper's day),
#              angle (Fig. 2c, median of lineage medians), rank correlation
#              (Fig. 2d, Spearman of W(parent, daughter) and W(parent,
#              forecast)), and for T2 the mean absolute error of the frequencies
#   comparisons  KARST - alfak-dev, KARST - alfak-main, alfak-dev - alfak-main,
#              KARST pairwise / state space - KARST and - alfak-dev (all), all
#              - ends per method (forecasts, on the common support), each arm
#              - no change, - neutral spread (its own), T6 - the sister passage
#   versions   "common": the rows both sides score; "missing as no change": every
#              attempted row, a missing forecast scored as "no change" (log
#              score and closer only)
#   subsets    "all minobs" (5, 10, 20 pooled, as the paper benchmark),
#              "minobs 10", "non-overlapping" (minobs 10, one trajectory per
#              sub-line, inputs.tsv sub_T*)
#   intervals  cluster bootstrap over lineage types (whole types resampled;
#              4000 draws, seed 1), 95% percentile; "angle vs random": the
#              paper's sphere test (median of cluster medians against random
#              directions in 22 dimensions)
suppressPackageStartupMessages(library(data.table))
source(file.path(Sys.getenv("ROUND_HOME"), "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
wp2_source_paper(paths)
sc <- paths$scores
tb <- paths$tables
dir.create(tb, recursive = TRUE, showWarnings = FALSE)
draws <- 4000L

tr <- fread(file.path(sc, "inputs.tsv"))
fits <- fread(file.path(sc, "fits.tsv"))
desc <- fread(file.path(sc, "descendants.tsv"))
between <- fread(file.path(sc, "between.tsv"))
passages <- fread(file.path(sc, "passages.tsv"))
no_change <- fread(file.path(sc, "no_change.tsv"))
no_change[, key := paste(traj, minobs, unit, sep = "|")]
# the passage (metadata uid) a scored unit is: "u<uid>" a descendant, "c<column>"
# a column of the trajectory's input
pmap <- stats::setNames(passages$uid, paste(passages$traj, paste0("c", passages$column)))
puid_of <- function(traj, unit) ifelse(startsWith(unit, "u"), substring(unit, 2L), as.character(pmap[paste(traj, unit)]))
t2 <- as.data.table(readRDS(file.path(sc, "t2.rds")))
fc <- as.data.table(readRDS(file.path(sc, "fc.rds")))
t3 <- as.data.table(readRDS(file.path(sc, "t3.rds")))
info <- tr[, .(traj, sample, pdx, type, passages, sub_T2, sub_T3, sub_T4, sub_T5, sub_T6)]
hbin <- function(days) as.character(cut(days, c(0, 15, 30, 60, Inf), labels = c("<=15 days", "16-30 days", "31-60 days",
                                                                                   ">60 days")))
arms <- rbindlist(lapply(seq_len(nrow(wp2_methods)), function(i) {
  data.table(method = wp2_methods$method[i], design = strsplit(wp2_methods$designs[i], ";")[[1L]])
}))
arm_label <- function(m, d) wp2_arm_label(m, d)

## Long table: one row per arm x scored unit, per target/metric/variant ------------
cols <- c("target", "metric", "variant", "better", "stat", "design", "method", "traj", "minobs", "unit", "horizon",
          "days", "v", "nc", "ns", "sis", "base", "p0", "p0_ns")
frame <- function(y, target, metric, variant, better, stat, unit, horizon, days, v, nc = NA_real_, ns = NA_real_,
                  sis = NA_real_, base = NA_real_, p0 = NA_real_, p0_ns = NA_real_) {
  if (!nrow(y)) return(NULL)
  data.table(target = target, metric = metric, variant = variant, better = better, stat = stat, design = y$design,
             method = y$method, traj = y$traj, minobs = y$minobs, unit = unit, horizon = horizon, days = days,
             v = as.numeric(v), nc = as.numeric(nc), ns = as.numeric(ns), sis = as.numeric(sis), base = as.numeric(base),
             p0 = as.numeric(p0), p0_ns = as.numeric(p0_ns))
}
L <- list()
add <- function(x) if (!is.null(x)) L[[length(L) + 1L]] <<- x
# T2: the common frequent karyotypes of the design
for (src in c("model", "projection")) {
  y <- t2[set == "common" & source == src & !dropped]
  u <- paste0("c", y$column)
  nc_ok <- y$role != "first"
  add(frame(y, "T2", "log score per cell", src, "higher", "mean", u, y$role, y$days_from_first, y$ll_e2,
            nc = ifelse(nc_ok, y$ll_nc_e2, NA)))
  add(frame(y, "T2", "mean absolute error", src, "lower", "mean", u, y$role, y$days_from_first, y$mae,
            nc = ifelse(nc_ok, y$mae_nc, NA)))
}
# T3: passages in between, forecast from the first passage
if (nrow(t3)) {
  u <- paste0("c", t3$column)
  for (eps in c("e2", "e3")) {
    add(frame(t3, "T3", "log score per cell", eps, "higher", "mean", u, hbin(t3$days), t3$days,
              t3[[paste0("ll_fc_", eps)]], nc = t3[[paste0("ll_nc_", eps)]], ns = t3[[paste0("ll_ns_", eps)]]))
  }
  add(frame(t3, "T3", "closer than no change", "W", "higher", "share", u, hbin(t3$days), t3$days,
            t3$w_fc < t3$w_nc, nc = 0.5, ns = t3$w_ns < t3$w_nc))
}
# T4-T6: descendants of the last passage
if (nrow(fc)) {
  d1 <- fc[depth == 1L]
  later <- fc[depth > 1L]
  u1 <- paste0("u", d1$uid)
  for (eps in c("e2", "e3")) {
    v <- function(x, a) x[[paste0("ll_", a, "_", eps)]]
    add(frame(d1, "T4", "log score per cell", eps, "higher", "mean", u1, "next passage", d1$days, v(d1, "fc"),
              nc = v(d1, "nc"), ns = v(d1, "ns")))
    add(frame(later, "T5", "log score per cell", eps, "higher", "mean", paste0("u", later$uid), hbin(later$days),
              later$days, v(later, "fc"), nc = v(later, "nc"), ns = v(later, "ns")))
    f6 <- d1[!is.na(n_sisters) & n_sisters >= 1]
    add(frame(f6, "T6", "log score per cell", eps, "higher", "mean", paste0("u", f6$uid), "fork daughters", f6$days,
              v(f6, "fc"), nc = v(f6, "nc"), ns = v(f6, "ns"), sis = f6[[paste0("ll_sis_", eps)]]))
  }
  add(frame(d1, "T4", "closer than no change", "W, paper day", "higher", "share", u1, "next passage", d1$days,
            d1$pred_fc < d1$base, nc = 0.5, ns = d1$pred_ns < d1$base))
  add(frame(d1, "T4", "angle", "paper day", "lower", "medmed", u1, "next passage", d1$days, d1$angle_fc, nc = 90,
            ns = d1$angle_ns))
  add(frame(d1, "T4", "rank correlation", "paper day", "higher", "spearman", u1, "next passage", d1$days, NA_real_,
            base = d1$base, p0 = d1$pred0_fc, p0_ns = d1$pred0_ns))
  add(frame(later, "T5", "closer than no change", "W", "higher", "share", paste0("u", later$uid), hbin(later$days),
            later$days, later$w_fc < later$w_nc, nc = 0.5, ns = later$w_ns < later$w_nc))
  f6 <- d1[!is.na(n_sisters) & n_sisters >= 1]
  add(frame(f6, "T6", "closer than no change", "W", "higher", "share", paste0("u", f6$uid), "fork daughters", f6$days,
            f6$w_fc < f6$w_nc, nc = 0.5, ns = f6$w_ns < f6$w_nc, sis = f6$closer_sis))
  add(frame(f6, "T6", "angle", "paper day", "lower", "medmed", paste0("u", f6$uid), "fork daughters", f6$days,
            f6$angle_fc, nc = 90, ns = f6$angle_ns, sis = f6$angle_sis))
}
L <- rbindlist(L)
L <- merge(L, info, by = "traj", all.x = TRUE, sort = FALSE)
L[, key := paste(traj, minobs, unit, sep = "|")]
# pooled horizons ("all")
pool <- L[target %in% c("T2", "T3", "T5")]
pool[, horizon := "all"]
L <- rbind(L, pool)
L[, sub := fifelse(target == "T2", sub_T2, fifelse(target == "T3", sub_T3, fifelse(target == "T4", sub_T4,
                                                                                  fifelse(target == "T5", sub_T5, sub_T6))))]

## Attempted rows (the grid), per target and design --------------------------------
an_ends <- tr[analysable_ends %in% TRUE, traj]
an_all <- tr[analysable_all %in% TRUE & passages >= 3L, traj]
an <- function(design) if (design == "ends") an_ends else an_all
grid_rows <- function(target, design) {
  g <- if (target == "T2") {
    rbindlist(lapply(an(design), function(t) {
      p <- tr[traj == t, passages]
      cl <- if (design == "ends") c(1L, p) else seq_len(p)
      data.table(traj = t, unit = paste0("c", cl), horizon = ifelse(cl == 1L, "first", ifelse(cl == p, "last", "in between")),
                 days = NA_real_)
    }))
  } else if (target == "T3") {
    if (design != "ends") return(NULL)
    between[traj %in% an_ends & cells > 0, .(traj, unit = paste0("c", column), horizon = hbin(days), days)]
  } else {
    dd <- desc[traj %in% an(design) & cells > 0]
    if (target %in% c("T4", "T6")) dd <- dd[depth == 1L]
    if (target == "T5") dd <- dd[depth > 1L]
    if (target == "T6") dd <- dd[traj %in% tr[fork == TRUE, traj]]
    hz <- if (target == "T4") rep("next passage", nrow(dd)) else if (target == "T6") rep("fork daughters", nrow(dd)) else
      hbin(dd$days)
    dd[, .(traj, unit = paste0("u", uid), horizon = hz, days)]
  }
  if (is.null(g) || !nrow(g)) return(NULL)
  g <- rbindlist(lapply(wp2_minobs, function(m) cbind(g, minobs = m)))
  if (target %in% c("T2", "T3", "T5")) g <- rbind(g, copy(g)[, horizon := "all"])
  g <- merge(g, info, by = "traj", all.x = TRUE, sort = FALSE)
  g[, key := paste(traj, minobs, unit, sep = "|")]
  g[, sub := switch(target, T2 = sub_T2, T3 = sub_T3, T4 = sub_T4, T5 = sub_T5, T6 = sub_T6)]
  g[, target := target]
  g[, design := design]
  g
}
grids <- rbindlist(lapply(c("T2", "T3", "T4", "T5", "T6"), function(t) {
  rbindlist(lapply(c("ends", "all"), function(d) grid_rows(t, d)))
}), fill = TRUE)

subsets <- list("all minobs" = function(x) rep(TRUE, nrow(x)), "minobs 10" = function(x) x$minobs == 10,
                "non-overlapping" = function(x) x$minobs == 10 & x$sub %in% TRUE)

## Bootstrap over lineage types -------------------------------------------------------
draw_cache <- new.env()
boot_draws <- function(G) {
  key <- as.character(G)
  if (!exists(key, envir = draw_cache)) {
    set.seed(1L)
    assign(key, matrix(sample.int(G, G * draws, replace = TRUE), nrow = G), envir = draw_cache)
  }
  get(key, envir = draw_cache)
}
ci_mean <- function(diff, cl) {
  g <- factor(cl)
  G <- nlevels(g)
  if (G < 2L) return(c(NA_real_, NA_real_))
  s <- as.numeric(tapply(diff, g, sum))
  n <- as.numeric(tapply(diff, g, length))
  D <- boot_draws(G)
  stats::quantile(colSums(matrix(s[D], nrow = G)) / colSums(matrix(n[D], nrow = G)), c(0.025, 0.975), names = FALSE)
}
medmed <- function(v, cl) stats::median(tapply(v, cl, stats::median))
ci_medmed <- function(a, b, cl) {
  g <- factor(cl)
  G <- nlevels(g)
  if (G < 2L) return(c(NA_real_, NA_real_))
  ma <- as.numeric(tapply(a, g, stats::median))
  mb <- if (length(b) == 1L) rep(b, G) else as.numeric(tapply(b, g, stats::median))
  D <- boot_draws(G)
  v <- apply(D, 2L, function(j) stats::median(ma[j]) - stats::median(mb[j]))
  stats::quantile(v, c(0.025, 0.975), names = FALSE)
}
rho <- function(x, y) suppressWarnings(stats::cor(x, y, method = "spearman"))
ci_spearman <- function(base, pa, pb, cl) {
  g <- factor(cl)
  G <- nlevels(g)
  if (G < 2L) return(c(NA_real_, NA_real_))
  idx <- split(seq_along(base), g)
  D <- boot_draws(G)
  v <- apply(D, 2L, function(j) {
    r <- unlist(idx[j], use.names = FALSE)
    rho(base[r], pa[r]) - (if (is.null(pb)) 0 else rho(base[r], pb[r]))
  })
  stats::quantile(v, c(0.025, 0.975), na.rm = TRUE, names = FALSE)
}

## Comparisons ----------------------------------------------------------------------------
cmp <- list()
addc <- function(kind, fm, fd, sm = NA, sd = NA, baseline = NA, targets = c("T2", "T3", "T4", "T5", "T6")) {
  cmp[[length(cmp) + 1L]] <<- data.table(kind = kind, fm = fm, fd = fd, sm = sm, sd = sd, baseline = baseline,
                                         targets = paste(targets, collapse = ","))
}
for (dsg in c("ends", "all")) {
  addc("method", "karst", dsg, "alfak_dev", dsg)
  addc("method", "karst", dsg, "alfak_main", dsg)
  addc("method", "alfak_dev", dsg, "alfak_main", dsg)
}
for (m in c("karst_pairwise", "karst_state_space")) {
  addc("method", m, "all", "karst", "all")
  addc("method", m, "all", "alfak_dev", "all")
}
for (m in c("karst", "alfak_dev", "alfak_main")) addc("design", m, "all", m, "ends", targets = c("T4", "T5", "T6"))
for (i in seq_len(nrow(arms))) {
  addc("baseline", arms$method[i], arms$design[i], baseline = "no change")
  addc("baseline", arms$method[i], arms$design[i], baseline = "neutral spread", targets = c("T3", "T4", "T5", "T6"))
  addc("baseline", arms$method[i], arms$design[i], baseline = "sister passage", targets = "T6")
}
cmp <- rbindlist(cmp)
base_col <- c("no change" = "nc", "neutral spread" = "ns", "sister passage" = "sis")

# One comparison on one block (target, metric, variant, horizon).
run_one <- function(B, G, c, subset_name, version) {
  sel <- subsets[[subset_name]]
  A <- B[method == c$fm & design == c$fd]
  A <- A[sel(A)]
  Gd <- G[design == c$fd]
  Gd <- Gd[sel(Gd)]
  if (c$kind == "design") Gd <- Gd[key %in% G[design == c$sd, key]]
  skind <- B$stat[1L]
  if (!is.na(c$baseline)) {
    bc <- base_col[[c$baseline]]
    if (skind == "spearman") {
      if (bc != "ns") return(NULL)
      d <- A[is.finite(base) & is.finite(p0) & is.finite(p0_ns)]
      d[, `:=`(a = p0, b = p0_ns)]
    } else {
      d <- A[, .(key, traj, sample, type, unit, minobs, a = v, b = get(bc))]
    }
    second <- c$baseline
  } else {
    S <- B[method == c$sm & design == c$sd]
    S <- S[sel(S)]
    if (skind == "spearman") {
      d <- merge(A[, .(key, traj, sample, type, unit, minobs, base, a = p0)], S[, .(key, b = p0)], by = "key")
    } else {
      d <- merge(A[, .(key, traj, sample, type, unit, minobs, a = v, nc_a = nc)], S[, .(key, b = v, nc_b = nc)],
                 by = "key", all = version != "common")
    }
    second <- arm_label(c$sm, c$sd)
  }
  if (version == "missing as no change") {
    if (!B$metric[1L] %in% c("log score per cell", "closer than no change") ||
        (!is.na(c$baseline) && c$baseline != "no change")) return(NULL)
    # every attempted row; a missing forecast is "no change"
    share <- B$metric[1L] == "closer than no change"
    g <- Gd[, .(key, traj, sample, pdx, type, unit, minobs)]
    g[, ncv := if (share) 0 else no_change$ll_e2[match(key, no_change$key)]]
    if (any(!is.finite(g$ncv))) stop("missing no-change scores for ", B$target[1L])
    fill <- function(x, ncv) ifelse(is.finite(x), x, ncv)
    if (!is.na(c$baseline)) {
      g <- merge(g, A[, .(key, a = v)], by = "key", all.x = TRUE)
      g[, a := fill(a, ncv)]
      g[, b := if (share) 0.5 else ncv]
    } else {
      g <- merge(g, d[, .(key, a, b)], by = "key", all.x = TRUE)
      g[, `:=`(a = fill(a, ncv), b = fill(b, ncv))]
    }
    d <- g
  } else if (skind == "spearman") {
    d <- d[is.finite(a) & is.finite(b) & is.finite(base)]
  } else {
    d <- d[is.finite(a) & is.finite(b)]
  }
  d <- d[key %in% Gd$key]
  if (!nrow(d)) return(NULL)
  p <- NA_real_
  if (skind %in% c("mean", "share")) {
    est <- mean(d$a - d$b); ci <- ci_mean(d$a - d$b, d$type); va <- mean(d$a); vb <- mean(d$b)
  } else if (skind == "medmed") {
    bb <- if (!is.na(c$baseline) && c$baseline == "no change") 90 else d$b
    va <- medmed(d$a, d$type); vb <- if (length(bb) == 1L) bb else medmed(bb, d$type)
    est <- va - vb; ci <- ci_medmed(d$a, bb, d$type)
    if (!is.na(c$baseline) && c$baseline == "no change") {
      set.seed(1L)
      p <- sphere_null_test(d$a, d$type)$p
    }
  } else {
    va <- rho(d$base, d$a); vb <- rho(d$base, d$b); est <- va - vb
    ci <- ci_spearman(d$base, d$a, d$b, d$type)
  }
  # attempted rows (the first side's design grid) without a value, per side
  vcol <- if (skind == "spearman") "p0" else "v"
  a_keys <- A[is.finite(get(vcol)), key]
  b_keys <- if (!is.na(c$baseline)) A[is.finite(get(if (skind == "spearman") "p0_ns" else base_col[[c$baseline]])), key] else
    S[is.finite(get(vcol)), key]
  if (!is.na(c$baseline) && c$baseline == "no change" && B$target[1L] != "T2") b_keys <- Gd$key
  data.table(first = arm_label(c$fm, c$fd), second = second, comparison = c$kind, estimate = est, low = ci[1L],
             high = ci[2L], value_first = va, value_second = vb, p_random = p, rows = nrow(d),
             trajectories = uniqueN(d$traj), sublines = uniqueN(d$sample), lineage_types = uniqueN(d$type),
             pdx_models = uniqueN(Gd[match(d$key, key), pdx]),
             passages_scored = uniqueN(puid_of(d$traj, d$unit)), attempted = nrow(Gd),
             missing_first = sum(!Gd$key %in% a_keys), missing_second = sum(!Gd$key %in% b_keys))
}

blocks <- unique(L[, .(target, metric, variant, better, stat, horizon)])
res <- list()
for (i in seq_len(nrow(blocks))) {
  b <- blocks[i]
  B <- L[target == b$target & metric == b$metric & variant == b$variant & horizon == b$horizon]
  G <- grids[target == b$target & horizon == b$horizon]
  for (j in seq_len(nrow(cmp))) {
    c <- cmp[j]
    if (!b$target %in% strsplit(c$targets, ",")[[1L]]) next
    if (b$target == "T2" && c$kind == "baseline" && b$horizon == "first") next
    if (b$target == "T3" && (c$fd != "ends" || (!is.na(c$sd) && c$sd != "ends"))) next
    if (c$kind == "design" && b$target %in% c("T2", "T3")) next
    for (s in names(subsets)) {
      # sensitivity variants (eps 0.001, T2 projection) on the main view only
      if ((b$variant == "e3" || b$variant == "projection") && s != "all minobs") next
      for (version in c("common", "missing as no change")) {
        if (version != "common" && (b$variant == "e3" || b$target == "T2")) next
        r <- run_one(B, G, c, s, version)
        if (is.null(r)) next
        res[[length(res) + 1L]] <- cbind(b, design = c$fd, design_second = if (c$kind == "design") c$sd else c$fd,
                                         subset = s, version = version, r)
      }
    }
  }
}
em <- rbindlist(res, fill = TRUE)
# estimate oriented so that a positive value favours the first side
em[, estimate_oriented := fifelse(better == "lower", -estimate, estimate)]
em[, low_oriented := fifelse(better == "lower", -high, low)]
em[, high_oriented := fifelse(better == "lower", -low, high)]
em[comparison == "baseline" & second == "no change" & metric == "angle", second := "random direction (90 degrees)"]
em[comparison == "baseline" & second == "no change" & metric == "closer than no change", second := "equal-win reference"]
em[, evaluation_set := sprintf("%s; %s; %s rows%s", subset, version,
                               fifelse(comparison == "baseline", "the first side's", "both sides'"),
                               fifelse(version == "common", " (paired)", " (attempted; missing = no change)"))]

## T6 references of Fig. 2c (method-independent, frozen) -----------------------------
ref <- readRDS(file.path(paths$round_tables, "salehi_reference.Rds"))
sis <- ref$sisters[ref$sisters$metric == "angle", ]
unr <- ref$unrelated
unr$cluster <- paste(pmin(unr$PDX1, unr$PDX2), pmax(unr$PDX1, unr$PDX2), sep = "--")
ref_row <- function(name, angles, cluster) {
  set.seed(1L)
  p <- sphere_null_test(angles, cluster)$p
  ci <- ci_medmed(angles, 90, cluster)
  va <- medmed(angles, cluster)
  data.table(target = "T6", metric = "angle", variant = "reference (frozen)", better = "lower", stat = "medmed",
             horizon = "fork daughters", design = NA_character_, design_second = NA_character_, subset = "all pairs",
             version = "common", first = name, second = "random direction (90 degrees)", comparison = "reference",
             estimate = va - 90, low = ci[1L], high = ci[2L], value_first = va, value_second = 90, p_random = p,
             rows = length(angles), trajectories = NA_integer_, sublines = NA_integer_, lineage_types = uniqueN(cluster),
             passages_scored = NA_integer_, pdx_models = NA_integer_, attempted = length(angles), missing_first = 0L, missing_second = 0L,
             estimate_oriented = 90 - va, low_oriented = -ci[2L], high_oriented = -ci[1L],
             evaluation_set = "every pair of the frozen reference (salehi_reference.Rds)")
}
em <- rbind(em, ref_row("forked sister passages", sis$value, sis$lineage),
            ref_row("unrelated lineages", unr$angle, unr$cluster), fill = TRUE)
setcolorder(em, c("target", "metric", "variant", "better", "comparison", "first", "second", "design", "design_second",
                  "horizon", "subset", "version", "estimate", "low", "high", "estimate_oriented", "low_oriented",
                  "high_oriented", "value_first", "value_second", "p_random", "rows", "trajectories", "sublines",
                  "lineage_types", "pdx_models", "passages_scored", "attempted", "missing_first", "missing_second", "evaluation_set"))
em[, stat := NULL]
fwrite(em, file.path(tb, "evidence_matrix.tsv"), sep = "\t", na = "NA")

## Units ------------------------------------------------------------------------------------
units <- rbindlist(lapply(names(subsets), function(s) {
  g <- grids[subsets[[s]](grids)]
  g[horizon != "all" | !target %in% c("T2", "T3", "T5"), .(rows = .N, trajectories = uniqueN(traj), sublines = uniqueN(sample),
                                                              lineage_types = uniqueN(type), pdx_models = uniqueN(pdx),
                                                              passages_scored = uniqueN(puid_of(traj, unit)),
                                                              minobs = paste(sort(unique(minobs)), collapse = ",")),
    by = .(target, design)][, subset := s]
}))
by_type <- rbindlist(lapply(names(subsets), function(s) {
  g <- grids[subsets[[s]](grids)]
  g[horizon != "all" | !target %in% c("T2", "T3", "T5"), .(rows = .N, trajectories = uniqueN(traj)),
    by = .(target, design, type)][, subset := s]
}))
by_type <- dcast(by_type, target + design + subset ~ type, value.var = "rows", fill = 0L)
fwrite(merge(units, by_type, by = c("target", "design", "subset")), file.path(tb, "units.tsv"), sep = "\t")

## Missing: fits and rows per arm -----------------------------------------------------------
target_rows <- L[horizon != "all" | !target %in% c("T2", "T3", "T5")]
target_rows <- target_rows[metric %in% c("log score per cell", "rank correlation") & variant %in% c("e2", "model",
                                                                                                    "paper day")]
missing <- rbindlist(lapply(seq_len(nrow(arms)), function(i) {
  m <- arms$method[i]; dsg <- arms$design[i]
  f <- fits[method == m & design == dsg]
  rbindlist(lapply(c("T2", "T3", "T4", "T5", "T6"), function(t) {
    g <- grids[target == t & design == dsg & (horizon != "all" | !t %in% c("T2", "T3", "T5"))]
    if (!nrow(g)) return(NULL)
    r <- target_rows[target == t & method == m & design == dsg]
    g[, fit_key := paste(traj, minobs, sep = "|")]
    scored <- r[is.finite(v), unique(key)]
    st <- f[, .(fit_key = paste(traj, minobs, sep = "|"), status)][fit_key %in% g$fit_key]
    g <- merge(g, st, by = "fit_key", all.x = TRUE)
    data.table(target = t, design = dsg, method = m, arm = arm_label(m, dsg), fits_attempted = nrow(st),
               fits_ok = sum(st$status == "ok"), fits_failed = sum(st$status == "failed"),
               fits_never_run = sum(st$status == "missing"), rows_attempted = nrow(g),
               rows_scored = sum(g$key %in% scored), rows_fit_failed = sum(g$status %in% "failed"),
               rows_fit_never_run = sum(g$status %in% "missing" | is.na(g$status)),
               rows_fit_ok_unscored = sum(g$status %in% "ok" & !g$key %in% scored))
  }))
}))
fwrite(missing, file.path(tb, "missing.tsv"), sep = "\t")

# What one side scores where the other has nothing (log score, eps 0.01,
# all minobs): the gain over "no change" of the side that has a forecast.
pairs <- cmp[kind %in% c("method", "design")]
missing_pairs <- rbindlist(lapply(c("T3", "T4", "T5", "T6"), function(t) {
  B <- L[target == t & metric == "log score per cell" & variant == "e2" & (horizon != "all" | t %in% c("T4", "T6"))]
  if (t %in% c("T3", "T5")) B <- L[target == t & metric == "log score per cell" & variant == "e2" & horizon == "all"]
  rbindlist(lapply(seq_len(nrow(pairs)), function(j) {
    c <- pairs[j]
    if (!t %in% strsplit(c$targets, ",")[[1L]] || (t == "T3" && (c$fd != "ends" || c$sd != "ends"))) return(NULL)
    A <- B[method == c$fm & design == c$fd & is.finite(v), .(key, ga = v - nc)]
    S <- B[method == c$sm & design == c$sd & is.finite(v), .(key, gb = v - nc)]
    if (!nrow(A) && !nrow(S)) return(NULL)
    data.table(target = t, first = arm_label(c$fm, c$fd), second = arm_label(c$sm, c$sd), rows_both = sum(A$key %in% S$key),
               rows_only_first = sum(!A$key %in% S$key), gain_first_only_first = mean(A[!key %in% S$key, ga]),
               rows_only_second = sum(!S$key %in% A$key), gain_second_only_second = mean(S[!key %in% A$key, gb]))
  }))
}))
fwrite(missing_pairs, file.path(tb, "missing_pairs.tsv"), sep = "\t", na = "NA")

## CV scores: diagnostics only --------------------------------------------------------------
cv <- fits[status == "ok", .(fits = .N, with_cv = sum(is.finite(xv)), cv_median = stats::median(xv, na.rm = TRUE),
                             cv_share_positive = mean(xv[is.finite(xv)] > 0)), by = .(method, design, minobs)]
cv[, arm := arm_label(method, design)]
cv[, note := "method-specific: each method's own targets; not comparable between methods"]
fwrite(cv[order(method, design, minobs)], file.path(tb, "cv_diagnostics.tsv"), sep = "\t", na = "NA")

cat(sprintf("evidence matrix: %d rows (%d blocks); units %d rows; missing %d rows\n", nrow(em), nrow(blocks),
            nrow(units), nrow(missing)))
print(em[subset == "all minobs" & version == "common" & comparison != "reference" &
           variant %in% c("e2", "model", "W", "W, paper day", "paper day") &
           (first %like% "^KARST, " | comparison == "baseline") & horizon %in% c("all", "next passage", "fork daughters"),
         .(target, metric, first, second, horizon, est = signif(estimate, 3), low = signif(low, 3), high = signif(high, 3),
           rows, lineage_types)][1:min(.N, 60)])
