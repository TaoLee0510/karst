#!/usr/bin/env Rscript
# Phase B of dev/realdata/PLAN.md: tables and the flags L1-L9.
#   Rscript dev/realdata/B/eval.R   (reads DEV_RESULTS/realdata; writes B/evaluation.rds)
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
options(width = 220)
B <- file.path(rd_results, "B")
A <- file.path(rd_results, "A")
numbat_a <- readRDS(file.path(A, "numbat.rds"))$datasets
salehi_a <- readRDS(file.path(A, "salehi.rds"))
salehi_a$group <- ifelse(salehi_a$line %in% c("SA609", "SA039"), "Salehi dev", "Salehi confirm")
post <- if (file.exists(file.path(A, "numbat_post.rds"))) readRDS(file.path(A, "numbat_post.rds")) else NULL
read_rec <- function(kind, cancer, sample, variant) {
  f <- file.path(B, kind, cancer, sprintf("%s__%s.rds", sample, variant))
  if (file.exists(f)) readRDS(f) else NULL
}
med <- function(x) stats::median(x, na.rm = TRUE)
q3 <- function(x) paste(signif(stats::quantile(x, c(0.25, 0.5, 0.75), na.rm = TRUE), 3), collapse = " / ")
boot_mean <- function(x, reps = 2000) {
  x <- x[is.finite(x)]
  if (length(x) < 2) return(c(mean = if (length(x)) mean(x) else NA, lo = NA, hi = NA))
  set.seed(1)
  b <- replicate(reps, mean(sample(x, replace = TRUE)))
  c(mean = mean(x), lo = stats::quantile(b, 0.025, names = FALSE), hi = stats::quantile(b, 0.975, names = FALSE))
}
with_major <- function(rec) {
  o <- rec$observed
  o$major <- o$karyotype %in% rec$summary$karyotype[rec$summary$major]
  o
}

## datasets: NUMBAT (base = rate2) and Salehi (base = default)
datasets <- rbind(
  data.frame(kind = "numbat", group = numbat_a$cancer, cancer = numbat_a$cancer, sample = numbat_a$sample,
             base = "rate2", stringsAsFactors = FALSE),
  data.frame(kind = "salehi", group = salehi_a$group, cancer = "salehi", sample = salehi_a$id, base = "default",
             stringsAsFactors = FALSE))

## B1 status
status <- do.call(rbind, lapply(seq_len(nrow(datasets)), function(i) {
  d <- datasets[i, ]
  rec <- read_rec(d$kind, d$cancer, d$sample, d$base)
  row <- data.frame(d, done = !is.null(rec), status = if (is.null(rec)) NA else rec$status,
                    condition = if (!is.null(rec$condition_class)) rec$condition_class else NA,
                    seconds = if (is.null(rec$seconds)) NA else rec$seconds, coverage_min = NA, coverage_t1 = NA,
                    dispersion = NA, zero_ratio = NA, states = NA, majors = NA, history = NA, stringsAsFactors = FALSE)
  if (identical(rec$status, "ok")) {
    cov <- rec$diagnostics$domain_coverage
    row$coverage_min <- min(cov$fraction); row$coverage_t1 <- cov$fraction[nrow(cov)]
    row$dispersion <- rd_dispersion(rec$summary); row$zero_ratio <- rd_zero_ratio(rec$summary)
    row$states <- nrow(rec$summary); row$majors <- sum(rec$summary$major)
    row$history <- if (is.null(rec$diagnostics$history)) NA else rec$diagnostics$history[[1]]
  }
  row
}))
# share of karyotypes with >= 10 cells whose 95% interval excludes 0, with the
# reported sd and with the model's own sd (summary rows, domain karyotypes)
informative <- do.call(rbind, lapply(seq_len(nrow(datasets)), function(i) {
  d <- datasets[i, ]
  rec <- read_rec(d$kind, d$cancer, d$sample, d$base)
  if (!identical(rec$status, "ok")) return(NULL)
  s <- rec$summary
  use <- (s$count_t0 + s$count_t1) >= 10
  if (sum(use) < 3) return(NULL)
  data.frame(group = d$group, sample = d$sample, n = sum(use),
             excl0_reported = mean(abs(s$relative_fitness[use]) > 1.96 * s$relative_sd[use]),
             excl0_model = mean(abs(s$relative_fitness[use]) > 1.96 * s$relative_sd_model[use]),
             sd_ratio = stats::median(s$relative_sd[use] / s$relative_sd_model[use]))
}))
cat("== B1 status (base fits) ==\n")
st <- status[status$done, ]
print(do.call(rbind, lapply(split(st, st$group), function(x) data.frame(
  group = x$group[1], done = nrow(x), failed = sum(x$status != "ok"), fail_rate = mean(x$status != "ok"),
  errors = paste(names(table(x$condition)), table(x$condition), collapse = "; "),
  seconds_median = med(x$seconds), coverage_min = q3(x$coverage_min), coverage_t1 = q3(x$coverage_t1),
  dispersion = q3(x$dispersion), zero_ratio = q3(x$zero_ratio)))), row.names = FALSE)

cat("\n== karyotypes with >= 10 cells whose 95% interval excludes 0 (median over datasets) ==\n")
print(stats::aggregate(cbind(n, excl0_reported, excl0_model, sd_ratio) ~ group, informative, med), digits = 3, row.names = FALSE)

## rank agreement across birth rates (NUMBAT)
rank_rates <- do.call(rbind, lapply(which(datasets$kind == "numbat"), function(i) {
  d <- datasets[i, ]
  recs <- lapply(c("rate1", "rate2", "rate3"), function(v) read_rec("numbat", d$cancer, d$sample, v))
  if (any(vapply(recs, function(r) !identical(r$status, "ok"), logical(1)))) return(NULL)
  pairs <- utils::combn(3, 2)
  rho <- apply(pairs, 2, function(p) rd_compare(with_major(recs[[p[1]]]), with_major(recs[[p[2]]]))$spearman)
  data.frame(group = d$group, sample = d$sample, rank_agreement = if (all(is.na(rho))) NA else min(rho, na.rm = TRUE))
}))
if (!is.null(rank_rates)) {
  cat("\n== rank agreement across birth rates (min Spearman over pairs) ==\n")
  print(stats::aggregate(rank_agreement ~ group, rank_rates, q3))
}

## B1 sensitivity
pairs <- list(beta_q_vs_4 = c("beta_q", "beta_4"), beta_q_vs_1 = c("beta_q", "base"), beta_4_vs_1 = c("beta_4", "base"),
              free_vs_balance = c("free", "base"), delivered_vs_restored = c("delivered", "base"))
sens <- do.call(rbind, lapply(seq_len(nrow(datasets)), function(i) {
  d <- datasets[i, ]
  get <- function(v) read_rec(d$kind, d$cancer, d$sample, if (v == "base") d$base else v)
  do.call(rbind, lapply(names(pairs), function(p) {
    if (p == "delivered_vs_restored" && d$kind != "numbat") return(NULL)
    a <- get(pairs[[p]][1]); b <- get(pairs[[p]][2])
    if (!identical(a$status, "ok") || !identical(b$status, "ok")) return(NULL)
    all <- rd_compare(with_major(a), with_major(b))
    maj <- rd_compare(with_major(a), with_major(b), majors_only = TRUE)
    data.frame(group = d$group, sample = d$sample, pair = p, n = all$n, spearman = all$spearman,
               over_1sd = all$share_over_1sd, n_major = maj$n, spearman_major = maj$spearman,
               over_1sd_major = maj$share_over_1sd)
  }))
}))
if (!is.null(sens)) {
  cat("\n== B1 sensitivity: median over datasets ==\n")
  print(stats::aggregate(cbind(spearman, over_1sd, spearman_major, over_1sd_major) ~ group + pair, sens, med,
                         na.action = stats::na.pass), digits = 3, row.names = FALSE)
}
# the diploid karyotype's own estimate (restored fits)
diploid <- do.call(rbind, lapply(which(datasets$kind == "numbat"), function(i) {
  d <- datasets[i, ]
  rec <- read_rec("numbat", d$cancer, d$sample, "rate2")
  if (!identical(rec$status, "ok")) return(NULL)
  o <- with_major(rec)
  j <- match(rd_diploid, o$karyotype)
  if (is.na(j)) return(NULL)
  data.frame(group = d$group, sample = d$sample, cells = o$count_t0[j] + o$count_t1[j], major = o$major[j],
             relative_fitness = o$relative_fitness[j], relative_sd = o$relative_sd[j])
}))

## split halves
split_rows <- do.call(rbind, lapply(seq_len(nrow(datasets)), function(i) {
  d <- datasets[i, ]
  h <- lapply(c("half1", "half2"), function(v) read_rec(d$kind, d$cancer, d$sample, v))
  if (any(vapply(h, function(r) !identical(r$status, "ok"), logical(1)))) return(NULL)
  a <- h[[1]]$observed; b <- h[[2]]$observed
  stopifnot(identical(a$karyotype, b$karyotype))
  total <- a$count_t0 + a$count_t1
  diff <- a$relative_fitness - b$relative_fitness
  diff <- diff - mean(diff[total >= 10])
  sd <- sqrt(a$relative_sd^2 + b$relative_sd^2)
  groups <- list(`10+ cells` = total >= 10, `2-9 cells` = total >= 2 & total < 10, `1 cell` = total == 1)
  do.call(rbind, lapply(names(groups), function(g) {
    use <- groups[[g]] & is.finite(diff) & is.finite(sd)
    if (sum(use) < 3) return(NULL)
    data.frame(group = d$group, sample = d$sample, karyotypes = g, n = sum(use),
               spearman = stats::cor(a$relative_fitness[use], b$relative_fitness[use], method = "spearman"),
               within_reported = mean(abs(diff[use]) <= stats::qnorm(0.975) * sd[use]))
  }))
}))
# the same with the model's own sd, on the domain karyotypes of both halves
split_model <- do.call(rbind, lapply(seq_len(nrow(datasets)), function(i) {
  d <- datasets[i, ]
  h <- lapply(c("half1", "half2"), function(v) read_rec(d$kind, d$cancer, d$sample, v))
  if (any(vapply(h, function(r) !identical(r$status, "ok"), logical(1)))) return(NULL)
  a <- h[[1]]$summary; b <- h[[2]]$summary
  full <- h[[1]]$observed
  at <- match(a$karyotype, b$karyotype)
  total <- (full$count_t0 + full$count_t1)[match(a$karyotype, full$karyotype)]
  total[is.na(total)] <- 0
  use0 <- !is.na(at)
  diff <- a$relative_fitness - b$relative_fitness[at]
  diff <- diff - mean(diff[use0 & total >= 10])
  sd <- sqrt(a$relative_sd_model^2 + b$relative_sd_model[at]^2)
  groups <- list(`10+ cells` = total >= 10, `2-9 cells` = total >= 2 & total < 10, `0-1 cells` = total <= 1)
  do.call(rbind, lapply(names(groups), function(g) {
    use <- use0 & groups[[g]] & is.finite(diff) & is.finite(sd)
    if (sum(use) < 3) return(NULL)
    data.frame(group = d$group, sample = d$sample, karyotypes = g, n = sum(use),
               within_model = mean(abs(diff[use]) <= stats::qnorm(0.975) * sd[use]))
  }))
}))
if (!is.null(split_model)) {
  cat("\n== split halves with the model's own sd (domain karyotypes of both halves): median over datasets ==\n")
  print(stats::aggregate(cbind(n, within_model) ~ group + karyotypes, split_model, med), digits = 3, row.names = FALSE)
}
if (!is.null(split_rows)) {
  cat("\n== split halves: median over datasets ==\n")
  print(stats::aggregate(cbind(n, spearman, within_reported) ~ group + karyotypes, split_rows, med), digits = 3,
        row.names = FALSE)
}

## cross-patient prediction (leave one out)
loo <- do.call(rbind, lapply(which(datasets$kind == "numbat" & datasets$group %in% c("GBM", "Ovarian", "HNSC")), function(i) {
  d <- datasets[i, ]
  rec <- read_rec("loo", d$cancer, d$sample, "cohort")
  own <- read_rec("numbat", d$cancer, d$sample, "rate2")
  if (!identical(rec$status, "ok")) return(data.frame(group = d$group, sample = d$sample,
                                                       status = if (is.null(rec)) "missing" else rec$status,
                                                       n = NA, rho_cohort = NA, rho_own = NA))
  s <- rec$scores
  s$own <- if (identical(own$status, "ok")) own$observed$relative_fitness[match(s$karyotype, own$observed$karyotype)] else NA
  ok <- is.finite(s$cohort_fitness)
  data.frame(group = d$group, sample = d$sample, status = "ok", n = sum(ok),
             rho_cohort = if (sum(ok) >= 3) stats::cor(s$cohort_fitness[ok], s$log_ratio[ok], method = "spearman") else NA,
             rho_own = if (sum(ok & is.finite(s$own)) >= 3) stats::cor(s$own[ok], s$log_ratio[ok], method = "spearman",
                                                                        use = "complete.obs") else NA)
}))
if (!is.null(loo)) {
  cat("\n== leave-one-patient-out: Spearman with the observed log ratio ==\n")
  print(do.call(rbind, lapply(split(loo, loo$group), function(x) {
    b <- boot_mean(x$rho_cohort)
    data.frame(group = x$group[1], fitted = sum(x$status == "ok"), scored = sum(is.finite(x$rho_cohort)),
               mean_rho_cohort = b[["mean"]], lo = b[["lo"]], hi = b[["hi"]], mean_rho_own = mean(x$rho_own, na.rm = TRUE))
  })), digits = 3, row.names = FALSE)
  b_all <- boot_mean(loo$rho_cohort)
  cat(sprintf("all cancers: mean %.3f [%.3f, %.3f]\n", b_all[["mean"]], b_all[["lo"]], b_all[["hi"]]))
}

## Salehi horizon (forecast_score.R rows)
hz_files <- list.files(file.path(B, "horizon"), pattern = "[.]Rds$", full.names = TRUE)
horizon <- do.call(rbind, lapply(hz_files, function(f) { x <- readRDS(f); if (identical(x$status, "ok")) x$rows }))
if (!is.null(horizon)) {
  horizon$line <- salehi_a$line[match(horizon$id, salehi_a$id)]
  horizon$group <- salehi_a$group[match(horizon$id, salehi_a$id)]
  horizon$bin <- cut(horizon$days, c(-Inf, 15, 30, 60, Inf), labels = c("<=15", "16-30", "31-60", ">60"))
  horizon$gain <- horizon$ll_fc_e2 - horizon$ll_p0_e2
  horizon$gain3 <- horizon$ll_fc_e3 - horizon$ll_p0_e3
  cat("\n== Salehi horizon: gain per cell over persistence (eps 0.01), trajectory bootstrap ==\n")
  hz <- do.call(rbind, lapply(split(horizon, list(horizon$group, horizon$bin), drop = TRUE), function(x) {
    per <- stats::aggregate(gain ~ id, x, mean)
    b <- boot_mean(per$gain)
    data.frame(group = x$group[1], bin = x$bin[1], rows = nrow(x), trajectories = nrow(per), gain = b[["mean"]],
               lo = b[["lo"]], hi = b[["hi"]], gain_e3 = mean(x$gain3), coverage = med(x$coverage),
               better_w = mean(x$w_fc < x$w_p0, na.rm = TRUE))
  }))
  print(hz, digits = 3, row.names = FALSE)
  hz_all <- do.call(rbind, lapply(split(horizon, horizon$bin, drop = TRUE), function(x) {
    per <- stats::aggregate(gain ~ id, x, mean); b <- boot_mean(per$gain)
    data.frame(bin = x$bin[1], trajectories = nrow(per), gain = b[["mean"]], lo = b[["lo"]], hi = b[["hi"]],
               coverage = med(x$coverage))
  }))
  print(hz_all, digits = 3, row.names = FALSE)
}

## prediction intervals
ppi_files <- list.files(file.path(B, "ppi"), pattern = "[.]rds$", full.names = TRUE)
ppi <- do.call(rbind, lapply(ppi_files, function(f) { x <- readRDS(f); if (identical(x$status, "ok")) x$rows }))
if (!is.null(ppi)) {
  ppi$group <- salehi_a$group[match(ppi$id, salehi_a$id)]
  cat("\n== Salehi 95% prediction intervals (<= 60 days, minobs 5) ==\n")
  print(stats::aggregate(cbind(covered, covered_observed, karyotypes) ~ group, ppi, mean), digits = 3, row.names = FALSE)
}

## parallel lineages
lineage <- NULL
sal_ok <- salehi_a[salehi_a$id %in% status$sample[status$kind == "salehi" & status$status %in% "ok"], ]
if (nrow(sal_ok)) {
  recs <- lapply(stats::setNames(sal_ok$id, sal_ok$id), function(id) read_rec("salehi", "salehi", id, "default")$observed)
  sums <- lapply(stats::setNames(sal_ok$id, sal_ok$id), function(id) read_rec("salehi", "salehi", id, "default")$summary)
  keys <- split(sal_ok, list(sal_ok$line, sal_ok$treat_first, sal_ok$treat_last), drop = TRUE)
  lineage <- do.call(rbind, lapply(keys, function(g) {
    if (nrow(g) < 2) return(NULL)
    cmb <- utils::combn(nrow(g), 2)
    do.call(rbind, lapply(seq_len(ncol(cmb)), function(j) {
      a <- g[cmb[1, j], ]; b <- g[cmb[2, j], ]
      if (length(intersect(c(a$first_uid, a$last_uid), c(b$first_uid, b$last_uid)))) return(NULL)
      x <- recs[[a$id]]; y <- recs[[b$id]]
      at <- match(x$karyotype, y$karyotype)
      use <- !is.na(at)
      if (sum(use) < 3) return(NULL)
      tx <- x$count_t0 + x$count_t1; ty <- y$count_t0[at] + y$count_t1[at]
      d <- x$relative_fitness[use] - y$relative_fitness[at[use]]
      anchor <- (tx >= 10 & ty >= 10)[use]
      d <- d - if (any(anchor)) mean(d[anchor]) else mean(d)
      z <- d / sqrt(x$relative_sd[use]^2 + y$relative_sd[at[use]]^2)
      # with the model's own sd, on karyotypes in both domains
      sx <- sums[[a$id]]; sy <- sums[[b$id]]
      m <- match(x$karyotype[use], sx$karyotype); mm <- match(y$karyotype[at[use]], sy$karyotype)
      ok <- !is.na(m) & !is.na(mm)
      zm <- if (sum(ok) >= 3) d[ok] / sqrt(sx$relative_sd_model[m[ok]]^2 + sy$relative_sd_model[mm[ok]]^2) else NA
      data.frame(line = a$line, treat = paste(a$treat_first, a$treat_last), a = a$id, b = b$id, n = sum(use),
                 share_z = mean(abs(z) > stats::qnorm(0.975)),
                 share_z_model = mean(abs(zm) > stats::qnorm(0.975)), spearman = stats::cor(x$relative_fitness[use],
                                                                                     y$relative_fitness[at[use]],
                                                                                     method = "spearman"))
    }))
  }))
  if (!is.null(lineage)) {
    cat("\n== parallel lineages (same line and treatment, no shared input passage) ==\n")
    print(stats::aggregate(cbind(pairs = 1, n, share_z, share_z_model, spearman) ~ line, transform(lineage, pairs = 1),
                           function(v) if (all(v == 1)) sum(v) else stats::median(v)), digits = 3, row.names = FALSE)
    cat("all pairs: mean share |z| > 1.96 =", signif(mean(lineage$share_z), 3), "; with the model sd:",
        signif(mean(lineage$share_z_model, na.rm = TRUE), 3), "\n")
  }
}

## flags (PLAN.md, "B 的读法")
fail <- tapply(status$status[status$done] != "ok", status$group[status$done], mean)
sens_med <- function(p, column, groups) {
  if (is.null(sens)) return(NA)
  x <- sens[sens$pair == p & sens$group %in% groups, column]
  med(x)
}
numbat_groups <- c("GBM", "HNSC", "Ovarian", "Melanoma")
flags <- list(
  L1 = list(flag = any(fail > 0.05, na.rm = TRUE), evidence = fail),
  L2 = list(flag = any(c(sens_med("delivered_vs_restored", "spearman", numbat_groups) < 0.9,
                         sens_med("delivered_vs_restored", "over_1sd", numbat_groups) > 0.2,
                         {z <- med(status$zero_ratio[status$kind == "numbat"]); z < 0.5 || z > 2},
                         if (!is.null(post)) med(post$miss_rate) > 0.1 else NA), na.rm = TRUE),
            evidence = c(diploid_spearman = sens_med("delivered_vs_restored", "spearman", numbat_groups),
                         diploid_over_1sd = sens_med("delivered_vs_restored", "over_1sd", numbat_groups),
                         zero_ratio_numbat = med(status$zero_ratio[status$kind == "numbat"]),
                         miss_rate = if (!is.null(post)) med(post$miss_rate) else NA)),
  L3 = list(flag = any(c(if (!is.null(split_rows)) med(split_rows$within_reported[split_rows$karyotypes == "10+ cells"]) < 0.9,
                         if (!is.null(lineage)) mean(lineage$share_z) > 0.1,
                         if (!is.null(ppi)) mean(ppi$covered) < 0.85), na.rm = TRUE),
            evidence = c(split_within_10 = if (!is.null(split_rows)) med(split_rows$within_reported[split_rows$karyotypes == "10+ cells"]) else NA,
                         lineage_share_z = if (!is.null(lineage)) mean(lineage$share_z) else NA,
                         ppi_covered = if (!is.null(ppi)) mean(ppi$covered) else NA)),
  L4 = list(flag = any(c(sens_med("beta_q_vs_4", "spearman", unique(datasets$group)) < 0.9,
                         sens_med("free_vs_balance", "spearman", unique(datasets$group)) < 0.9), na.rm = TRUE),
            evidence = c(beta = sens_med("beta_q_vs_4", "spearman", unique(datasets$group)),
                         history = sens_med("free_vs_balance", "spearman", unique(datasets$group)))),
  L5 = list(flag = if (is.null(horizon)) NA else any(hz_all$bin != "<=15" & hz_all$lo <= 0) || med(horizon$coverage) < 0.7,
            evidence = if (is.null(horizon)) NA else c(coverage = med(horizon$coverage))),
  L6 = list(flag = any(tapply(status$dispersion, status$kind, med) > 2, na.rm = TRUE),
            evidence = tapply(status$dispersion, status$group, med)),
  L7 = list(flag = if (is.null(loo)) NA else b_all[["mean"]] > 0 && b_all[["lo"]] > 0,
            evidence = if (is.null(loo)) NA else b_all),
  L8 = list(flag = any(tapply(salehi_a$wgd_share_last, salehi_a$line, mean) > 0.1),
            evidence = tapply(salehi_a$wgd_share_last, salehi_a$line, mean)),
  L9 = list(flag = NA, evidence = c(numbat_lt30 = sum(pmin(numbat_a$cells_first, numbat_a$cells_last) < 30),
                                     salehi_lt30 = sum(pmin(salehi_a$cells_first, salehi_a$cells_last) < 30))))
cat("\n== flags ==\n")
for (n in names(flags)) cat(n, ":", flags[[n]]$flag, "|", paste(names(flags[[n]]$evidence), signif(unlist(flags[[n]]$evidence), 3),
                                                              collapse = ", "), "\n")
dev_save_rds(list(status = status, informative = informative, rank_rates = rank_rates, sens = sens, diploid = diploid,
                  split = split_rows, split_model = split_model,
                  loo = loo, horizon = horizon, ppi = ppi, lineage = lineage, flags = flags),
             file.path(B, "evaluation.rds"))
