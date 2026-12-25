# W0.1: independent recomputation of the survey's tables T1-T3 (sections 4.1-4.3, 4.5)
# from the driver study's stored step-1 fits and formal analysis tables.
# Written by W0.1 (claude-opus-5-5) from SURVEY.md and DRV/PLAN_Ver2.md definitions,
# before reading pilot/code/.
# Usage: Rscript tables.R      (light; one process)

STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433"
DRV <- "/Users/4482173/Documents/GitHub/karst/dev/driver_landscape_20261204_1610"
A <- file.path(DRV, "results/step1/analysis/main")
OUT <- file.path(STUDY, "w01/tables")
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
wt <- function(x, name) write.table(x, file.path(OUT, name), sep = "\t", quote = FALSE, row.names = FALSE)

ds <- read.delim(file.path(A, "datasets.tsv"), stringsAsFactors = FALSE)
fits <- read.delim(file.path(A, "fits.tsv"), stringsAsFactors = FALSE)
edges <- read.delim(file.path(A, "favoured_edges.tsv"), stringsAsFactors = FALSE)

# Selection: single-driver step arms A1-A3, main depth, T15/T50/T85, c1 visible.
sel <- subset(ds, role == "driver" & depth_label == "main" & arm %in% c("A1", "A2", "A3") &
                timepoint_label %in% c("T15", "T50", "T85") & visibility_c1 == "visible")
cat("selected data sets:", nrow(sel), "\n")
ok_fit <- function(id, method) {
  r <- fits[fits$dataset_id == id & fits$method == method, ]
  nrow(r) == 1 && isTRUE(r$available) && !isTRUE(r$failed)
}

parse_k <- function(x) do.call(rbind, lapply(strsplit(x, ".", fixed = TRUE), as.integer))
med_landscape <- function(df, value, by) {
  # per landscape mean over its data sets, then median over landscapes
  df <- df[is.finite(df[[value]]), ]
  if (!nrow(df)) return(NULL)
  pl <- aggregate(df[[value]], df[c(by, "landscape_id")], mean)
  names(pl)[ncol(pl)] <- "v"
  out <- aggregate(pl$v, pl[by], function(z) c(median = median(z), n = length(z)))
  out <- cbind(out[by], as.data.frame(out$x))
  names(out)[names(out) == "median"] <- paste0(value, "_median")
  names(out)[names(out) == "n"] <- paste0(value, "_nland")
  out
}

# ---- load per-data-set state tables from the stored fits ----
fit_states <- function(id, method) {
  f <- readRDS(file.path(DRV, "results/step1/fits", method, paste0(id, ".rds")))
  e <- f$extract
  list(states = e$states, history = e$history, interval = NA, fitted_birth_rate = e$fitted_birth_rate,
       scales = e$scales, coefficients = e$coefficients, centre = e$centre)
}

rows_major <- list(); rows_t2 <- list(); rows_t1 <- list(); rows_trend <- list()
for (i in seq_len(nrow(sel))) {
  s <- sel[i, ]; id <- s$dataset_id
  d <- readRDS(file.path(DRV, "results/step1/datasets", paste0(id, ".rds")))
  chr <- d$driver$chr; dir <- d$driver$dir; ref <- d$driver$ref; m <- d$driver$m
  stopifnot(length(chr) == 1)
  nodes <- d$nodes
  truth <- setNames(nodes$truth_rate, nodes$karyotype)
  # observed karyotypes (counts at either time point) and favoured cells counted at t0 (all karyotypes)
  cnt <- d$counts
  kc <- parse_k(rownames(cnt))
  u_obs <- dir * (kc[, chr] - ref)
  counted_all_t0 <- sum(cnt[u_obs >= 1, 1])
  counted_all_t1 <- sum(cnt[u_obs >= 1, 2])
  # T1: ceiling over favoured edges of this data set (all edges have >= 1 observed end)
  fe <- edges[edges$dataset_id == id & edges$favoured & edges$driver_index == 1, ]
  stopifnot(all(fe$n_observed >= 1))
  rows_t1[[length(rows_t1) + 1]] <- data.frame(
    dataset_id = id, landscape_id = s$landscape_id, timing = s$timing, arm = s$arm, tp = s$timepoint_label,
    n_edges = nrow(fe),
    ceiling = sum(fe$dr_driver * fe$dr) / sum(fe$dr^2),
    ceiling_sdh = sum(fe$s_dh * fe$dr) / sum(fe$dr^2),
    background_only = sum(fe$dr_background * fe$dr) / sum(fe$dr^2))
  for (method in c("karst_default", "karst_known")) {
    if (!ok_fit(id, method)) next
    fs <- fit_states(id, method)
    st <- fs$states
    kk <- parse_k(st$karyotype)
    st$u <- dir * (kk[, chr] - ref)
    st$truth <- truth[st$karyotype]
    stopifnot(all(is.finite(st$truth[st$major])))
    maj <- st[st$major, ]
    fav <- maj[maj$u >= 1, ]; ref0 <- maj[maj$u == 0, ]; refle <- maj[maj$u <= 0, ]
    wdiff <- function(a, b, col, w) {
      if (!nrow(a) || !nrow(b)) return(NA_real_)
      wa <- w(a); wb <- w(b)
      if (sum(wa) <= 0 || sum(wb) <= 0) return(NA_real_)
      sum(wa * a[[col]]) / sum(wa) - sum(wb * b[[col]]) / sum(wb)
    }
    w_tot <- function(x) x$count_t0 + x$count_t1
    w_t1 <- function(x) x$count_t1
    w_eq <- function(x) rep(1, nrow(x))
    w_exp <- function(x) x$expected_t0 + x$expected_t1
    rec <- function(a, b, w) wdiff(a, b, "relative_fitness", w) / wdiff(a, b, "truth", w)
    fav_dom <- st[st$u >= 1, ]
    rows_major[[length(rows_major) + 1]] <- data.frame(
      dataset_id = id, landscape_id = s$landscape_id, timing = s$timing, arm = s$arm, tp = s$timepoint_label,
      interval = s$interval, method = method, history = fs$history,
      hist_class = ifelse(abs(fs$history - s$interval) < 1e-9, "interval", "longer"),
      n_fav_major = nrow(fav), n_ref_major = nrow(ref0),
      true_diff_tot = wdiff(fav, ref0, "truth", w_tot),
      rec_tot = rec(fav, ref0, w_tot), rec_t1 = rec(fav, ref0, w_t1), rec_eq = rec(fav, ref0, w_eq),
      rec_exp = rec(fav, ref0, w_exp), rec_tot_refle0 = rec(fav, refle, w_tot),
      counted_fav_major_t0 = sum(fav$count_t0), expected_fav_major_t0 = sum(fav$expected_t0),
      counted_fav_dom_t0 = sum(fav_dom$count_t0), expected_fav_dom_t0 = sum(fav_dom$expected_t0),
      counted_fav_all_t0 = counted_all_t0, counted_fav_all_t1 = counted_all_t1,
      level_ref = sum(w_tot(ref0) * ref0$fitness_mean) / sum(w_tot(ref0)) /
        (sum(w_tot(ref0) * ref0$truth) / sum(w_tot(ref0))),
      fitted_birth_rate = fs$fitted_birth_rate,
      residual_scale = unname(fs$scales["residual"]),
      dosage_scale = unname(fs$scales["dosage"]))
    # trend step on favoured edges with both ends in the domain, as a share of log m
    in_dom <- fe$lo %in% st$karyotype & fe$hi %in% st$karyotype
    if (any(in_dom)) {
      tr <- setNames(st$trend, st$karyotype)
      dtr <- tr[fe$hi[in_dom]] - tr[fe$lo[in_dom]]
      co <- fs$coefficients
      rows_trend[[length(rows_trend) + 1]] <- data.frame(
        dataset_id = id, landscape_id = s$landscape_id, timing = s$timing, arm = s$arm, method = method,
        rec_g_edges = median(dtr) / log(m),
        dosage_dir = dir * co$estimate[co$name == paste0("dosage_chr", chr)])
    }
    # T2: edge classes by this fit's domain
    dp <- fe[[paste0("dp_", method)]]
    dom <- st$karyotype; majk <- st$karyotype[st$major]
    lo_in <- fe$lo %in% dom; hi_in <- fe$hi %in% dom
    obs_out <- (fe$lo_observed & !lo_in) | (fe$hi_observed & !hi_in)
    unseen_out <- (!fe$lo_observed & !lo_in) | (!fe$hi_observed & !hi_in)
    both_major <- fe$lo %in% majk & fe$hi %in% majk
    cls <- ifelse(obs_out, "observed_outside", ifelse(unseen_out, "unseen_outside",
                  ifelse(both_major, "major_major", "domain_nonmajor")))
    keep <- is.finite(dp)
    rows_t2[[length(rows_t2) + 1]] <- data.frame(
      dataset_id = id, landscape_id = s$landscape_id, timing = s$timing, arm = s$arm, method = method,
      cls = cls[keep], dp = dp[keep], drd = fe$dr_driver[keep], dr = fe$dr[keep])
  }
}
t1 <- do.call(rbind, rows_t1); mj <- do.call(rbind, rows_major); t2e <- do.call(rbind, rows_t2)
tr <- do.call(rbind, rows_trend)
wt(t1, "t1_per_dataset.tsv"); wt(mj, "t3_per_dataset.tsv"); wt(tr, "trend_per_dataset.tsv")

# ---- T1 ----
T1 <- merge(med_landscape(t1, "ceiling", c("timing", "arm")), med_landscape(t1, "ceiling_sdh", c("timing", "arm")))
T1 <- merge(T1, med_landscape(t1, "background_only", c("timing", "arm")))
T1all <- merge(med_landscape(t1, "ceiling", "timing"), med_landscape(t1, "ceiling_sdh", "timing"))
wt(T1, "T1_ceiling.tsv"); wt(T1all, "T1_ceiling_by_timing.tsv")
print(T1); print(T1all)

# ---- T2: pooled per landscape (sums over its data sets), then median over landscapes ----
pool <- aggregate(cbind(num = t2e$dp * t2e$drd, den = t2e$drd^2), t2e[c("timing", "arm", "method", "cls", "landscape_id")], sum)
tot <- aggregate(cbind(den_all = t2e$drd^2), t2e[c("timing", "arm", "method", "landscape_id")], sum)
pool <- merge(pool, tot)
pool$rec <- ifelse(pool$den > 0, pool$num / pool$den, NA)
pool$weight <- pool$den / pool$den_all
T2 <- aggregate(cbind(rec, weight) ~ timing + arm + method + cls, pool,
                function(z) median(z), na.action = na.pass)
T2n <- aggregate(rec ~ timing + arm + method + cls, pool, function(z) sum(is.finite(z)), na.action = na.pass)
names(T2n)[5] <- "n_land"
T2 <- merge(T2, T2n)
# variant: per data set recovery, then per landscape mean, then median
pd <- aggregate(cbind(num = t2e$dp * t2e$drd, den = t2e$drd^2), t2e[c("timing", "arm", "method", "cls", "landscape_id", "dataset_id")], sum)
pd$rec_ds <- ifelse(pd$den > 1e-12, pd$num / pd$den, NA)
pd2 <- aggregate(rec_ds ~ timing + arm + method + cls + landscape_id, pd, mean)
T2b <- aggregate(rec_ds ~ timing + arm + method + cls, pd2, median)
T2 <- merge(T2, T2b, all = TRUE)
T2 <- T2[order(T2$timing, T2$arm, T2$cls, T2$method), ]
wt(T2, "T2_recovery_by_class.tsv"); print(T2)

# ---- T3 ----
keys <- c("timing", "arm", "method")
mj$infl_major <- log((mj$expected_fav_major_t0 + 0.5) / (mj$counted_fav_major_t0 + 0.5))
mj$infl_dom <- log((mj$expected_fav_dom_t0 + 0.5) / (mj$counted_fav_dom_t0 + 0.5))
vals <- c("rec_tot", "rec_t1", "rec_eq", "rec_exp", "rec_tot_refle0", "infl_major", "infl_dom",
          "counted_fav_major_t0", "expected_fav_major_t0", "counted_fav_dom_t0", "expected_fav_dom_t0",
          "counted_fav_all_t0", "level_ref", "residual_scale")
T3 <- Reduce(function(a, b) merge(a, b, all = TRUE), lapply(vals, function(v) med_landscape(mj, v, keys)))
T3 <- T3[order(T3$timing, T3$arm, T3$method), ]
wt(T3, "T3_class_level.tsv"); print(T3[, c(keys, grep("_median$", names(T3), value = TRUE))])
# plain medians over data sets (no landscape step), for comparison
T3p <- aggregate(mj[c("rec_tot", "infl_major", "infl_dom", "counted_fav_major_t0", "expected_fav_major_t0",
                      "counted_fav_all_t0", "expected_fav_dom_t0")], mj[keys], median, na.rm = TRUE)
wt(T3p, "T3_class_level_pooled_median.tsv"); print(T3p)
# T3b by time point; T3c by history
T3b <- merge(med_landscape(mj, "rec_tot", c("timing", "method", "tp")), med_landscape(mj, "infl_major", c("timing", "method", "tp")))
wt(T3b, "T3b_by_timepoint.tsv"); print(T3b)
T3c <- merge(med_landscape(mj, "rec_tot", c("timing", "method", "hist_class")),
             med_landscape(mj, "infl_major", c("timing", "method", "hist_class")))
hs <- aggregate(hist_class ~ timing + method, mj, function(z) mean(z == "longer"))
names(hs)[3] <- "share_longer"
wt(T3c, "T3c_by_history.tsv"); wt(hs, "T3c_share_longer.tsv"); print(T3c); print(hs)
# T3d: share of data sets with no favoured cell counted at t0
z <- unique(mj[c("dataset_id", "landscape_id", "timing", "arm", "counted_fav_all_t0", "counted_fav_major_t0")])
T3d <- aggregate(cbind(zero_all = z$counted_fav_all_t0 == 0, zero_major = z$counted_fav_major_t0 == 0), z[c("timing", "arm")], mean)
wt(T3d, "T3d_zero_share.tsv"); print(T3d)
# 4.5 trend step
TR <- merge(med_landscape(tr, "rec_g_edges", keys), med_landscape(tr, "dosage_dir", keys))
wt(TR, "T45_trend_step.tsv"); print(TR)
