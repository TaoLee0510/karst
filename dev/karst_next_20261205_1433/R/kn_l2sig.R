# kn_l2sig.R -- L2-SIG (brief briefs/L2_SIG.md): the per-sample signal of the true driver chromosome in the existing L2
# records of the development half, and the number of independent samples n a pooled test would need (no fit; arithmetic on
# single-sample statistics; the pure parts and the reasons are in R/kn_l2sig_lib.R and log/L2_SIG.md).
#
#   Rscript R/kn_l2sig.R --label L --cal CAL_TABLE --d8 D8_TABLE [--b-null N] [--b-chr N]
#     CAL_TABLE  tasks_d5_cal.tsv of R/kn_d5_make_tables_Ver2.R (CAL-S rows: L2-S-cal on the null set, both arms; CAL-T rows)
#     D8_TABLE   tasks_d5_d8.tsv (D8-gain rows of L2-S and of the frozen L2-T on the chr data sets; D8-null rows of L2-S)
#                (absolute, or relative to KN_STUDY; hpc/l2sig_job_submit.sh checks both against their manifests)
#     N          resampled n-sets per null cell and n (default 10000) and per driver cell and n (default 2000)
#
# Reads, through the split guard (PLAN_Ver6 5, rules 1-7): the two task tables (development rows only: the first with
# kn_split_guard_start as the LAST setup step, the second with kn_dev_rows); for each selected row its fit record
# <run2>/fits/karst/<rate_id>/<fit id>.rds (named by its id; only when its run record is complete); for each chr data set its
# truth record <run2>/truths/truth/<rate_id>/<dataset_id>__truth.rds (the true driver chromosome; km_edge_truth). Nothing else.
# No worker process, no system call, no link, no setwd.
# Writes (new folder, never overwritten): <run2>/l2sig/<label>/
#   rows_S.tsv, rows_T.tsv     one row per selected fit row (chromosome identities kept for the audit)
#   null_thresholds.tsv        per null cell (main C1 / C1r; per rate beside), statistic, version and n: threshold, its label
#                              ("0.02" or nominal), distinct null bases, held-out false rate (2 folds by base), Monte-Carlo rate
#   null_rate_by_rate.tsv      the C2 view: each rate level's null rows at its C1 threshold (in-pool rate)
#   power.tsv, smallest_n.tsv  per driver cell, statistic, version, null scope (and n); column `main` marks the main reading
#                              (S / top3 / C1); n_50 / n_80 inside the independent range, *_extrapolation beyond it,
#                              leave-one-base-out range of the main cells
#   signal.tsv                 per driver cell: the per-sample signal of the true driver against the null chromosomes
#   correlation.tsv            the driver's statistic between data sets of one landscape and of different ones (goal 4)
#   checks.txt, inputs.tsv     rows planned, read, missing; agreement of CAL-S and D8-null; sha256 of the inputs and code
# Summaries carry ranks, statistics and counts only, never a chromosome identity. <run2> = KN_RUN2_OUT (default <KN_OUT>/run2).
# Fix round 1 (audit log/L2_SIG_A.md F1-F9; rulings of S8): top3 main reading, C1 null cells, independent range, held-out rate,
# leave-one-base-out range, base key = base seed, split column in the row tables, stage-1 reproducibility rule, fixed B
# (hpc/l2sig_job_submit.sh refuses --b-null / --b-chr; checks.txt says whether a run used the fixed values).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard_install(strict = TRUE)
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_l2sig_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k, default = NULL) if (k %in% a) a[match(k, a) + 1L] else default
usage <- "usage: kn_l2sig.R --label L --cal CAL_TABLE --d8 D8_TABLE [--b-null N] [--b-chr N]"
label <- opt("--label"); cal_arg <- opt("--cal"); d8_arg <- opt("--d8")
if (is.null(label) || is.null(cal_arg) || is.null(d8_arg)) stop(usage, call. = FALSE)
if (!grepl("^[A-Za-z0-9_.-]+$", label)) stop("--label: letters, digits, _ . - only", call. = FALSE)
B_null <- as.integer(opt("--b-null", KL2$B_null)); B_chr <- as.integer(opt("--b-chr", KL2$B_chr))
if (is.na(B_null) || is.na(B_chr) || B_null < 100L || B_chr < 100L) stop("--b-null and --b-chr: whole numbers of at least 100", call. = FALSE)
absf <- function(x) if (grepl("^/", x)) x else file.path(KN_STUDY, x)
cal_file <- absf(cal_arg); d8_file <- absf(d8_arg)
cal <- kn_split_guard_start(cal_file); kn_run2_assert_guard()                                               # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
out_dir <- file.path(run2_root, "l2sig", label)
code_files <- file.path(KN_STUDY, "R", c("kn_l2sig.R", "kn_l2sig_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))

id_cols <- c("row_id", "dataset_id", "split", "base_seed", "condition_id", "group", "rate_id", "arm", "interval_days", "depth", "generator",
             "design_id", "variant", "purpose")                                                   # split carried into the row tables (F8)
sel <- function(tab, variant, purpose) tab[tab$kind == "fit" & tab$method == "karst" & tab$n_tp == 2L & tab$variant == variant & tab$purpose == purpose, , drop = FALSE]

# The fit records of `rows`, through `fields` (kl2_s_fields or kl2_t_fields). Returns list(state = file state per row, f = list).
read_fits <- function(rows, fields, what) {
  kn_run2_assert_guard()
  st <- character(nrow(rows)); f <- vector("list", nrow(rows))
  for (i in seq_len(nrow(rows))) {
    if (i %% 200L == 1L) kn_run2_assert_guard()                                  # rule 2, inside the read loop
    r <- rows[i, , drop = FALSE]
    out <- kn_run2_out_file(run2_root, r)
    st[i] <- kn_run2_row_state(out)
    if (!(st[i] %in% c("ok", "error"))) next
    rec <- readRDS(out)
    rv <- rec[["variant", exact = TRUE]]; rd <- rec[["dataset_id", exact = TRUE]]
    if ((!is.null(rv) && !identical(as.character(rv), r$variant)) || (!is.null(rd) && !identical(as.character(rd), r$dataset_id)))
      stop(sprintf("the fit record of %s names another variant or data set", r$row_id), call. = FALSE)
    f[[i]] <- fields(rec)
    rm(rec)
  }
  cat(sprintf("%s: %d row(s), %d with a completed record\n", what, nrow(rows), sum(st %in% c("ok", "error"))))
  list(state = st, f = f)
}

main <- function() {
  if (file.exists(out_dir)) stop("the output folder exists (never overwritten): ", out_dir, call. = FALSE)
  kn_run2_assert_guard()
  d8 <- kn_dev_rows(utils::read.delim(d8_file, stringsAsFactors = FALSE, quote = "", comment.char = ""))    # rule 3
  need <- c(id_cols, "kind", "method", "n_tp", "split")
  for (nm in c("cal", "d8")) {
    tb <- if (nm == "cal") cal else d8
    miss <- setdiff(need, names(tb))
    if (length(miss)) stop(sprintf("the %s table lacks: %s", nm, paste(miss, collapse = ", ")), call. = FALSE)
  }
  null_S <- sel(cal, "L2-S-cal", "CAL-S"); chr_S <- sel(d8, "L2-S", "D8-gain"); d8n_S <- sel(d8, "L2-S", "D8-null")
  tv <- unique(d8$variant[grepl("^L2-T-nu[0-9.]+$", d8$variant) & d8$purpose == "D8-gain"])
  if (length(tv) > 1L) stop("the D8 table holds more than one L2-T variant: ", paste(tv, collapse = ", "), call. = FALSE)
  chr_T <- if (length(tv)) sel(d8, tv, "D8-gain") else d8[0L, , drop = FALSE]
  null_T <- if (length(tv)) sel(cal, tv, "CAL-T") else cal[0L, , drop = FALSE]
  if (!nrow(null_S) || !nrow(chr_S)) stop("no CAL-S rows in the first table or no L2-S D8-gain rows in the second", call. = FALSE)
  if (!all(c(null_S$group, d8n_S$group, null_T$group) %in% KL2$null_groups)) stop("a null row outside the groups ctrl and flat", call. = FALSE)
  if (!all(c(chr_S$group, chr_T$group) == "chr")) stop("a D8-gain row outside the group chr", call. = FALSE)

  # ---- records ---------------------------------------------------------------------------------------------------------
  rS <- list(null = read_fits(null_S, kl2_s_fields, "CAL-S (null, L2-S-cal)"), chr = read_fits(chr_S, kl2_s_fields, "D8-gain (chr, L2-S)"),
             d8n = read_fits(d8n_S, kl2_s_fields, "D8-null (null, L2-S)"))
  rT <- if (length(tv)) list(null = read_fits(null_T, kl2_t_fields, paste0("CAL-T (null, ", tv, ")")),
                             chr = read_fits(chr_T, kl2_t_fields, paste0("D8-gain (chr, ", tv, ")"))) else NULL
  # truth: the true driver chromosomes of each chr data set
  cds <- unique(rbind(chr_S[, c("dataset_id", "rate_id")], chr_T[, c("dataset_id", "rate_id")]))
  drivers <- vector("list", nrow(cds)); tstate <- character(nrow(cds))
  kn_run2_assert_guard()
  for (i in seq_len(nrow(cds))) {
    if (i %% 200L == 1L) kn_run2_assert_guard()
    tf <- kn_run2_out_file(run2_root, list(kind = "truth", method = "truth", rate_id = cds$rate_id[i], row_id = paste0(cds$dataset_id[i], "__truth")))
    tstate[i] <- kn_run2_row_state(tf)
    if (tstate[i] != "ok") next
    trec <- readRDS(tf)
    if (!identical(as.character(trec[["dataset_id", exact = TRUE]]), cds$dataset_id[i])) stop("the truth record holds another data set: ", tf, call. = FALSE)
    drivers[[i]] <- kl2_truth_drivers(trec)
    rm(trec)
  }
  names(drivers) <- cds$dataset_id
  cat(sprintf("truth: %d chr data set(s), %d completed\n", nrow(cds), sum(tstate == "ok")))
  drv_of <- function(ids) {
    d <- drivers[ids]
    list(n = vapply(d, function(x) if (is.null(x)) NA_integer_ else length(x), 0L),
         one = vapply(d, function(x) if (length(x) == 1L) as.integer(x) else NA_integer_, 0L))
  }

  # ---- rows -------------------------------------------------------------------------------------------------------------
  s_rows <- function(rows, rr, role) {
    f <- lapply(seq_len(nrow(rows)), function(i) if (is.null(rr$f[[i]])) kl2_s_fields(list(status = NA)) else rr$f[[i]])
    ff <- if (length(f)) do.call(rbind, f) else kl2_s_fields(list(status = NA))[0L, , drop = FALSE]
    x <- cbind(rows[, id_cols, drop = FALSE], role = rep(role, nrow(rows)), file_state = rr$state, ff, stringsAsFactors = FALSE)
    x$reason[!(x$file_state %in% c("ok", "error"))] <- "no completed record"
    x$effect <- kl2_effect(x$condition_id); x$background <- kl2_background(x$condition_id)
    x$n_events <- NA_integer_; x$driver <- NA_integer_; x$driver_rank <- NA_integer_
    if (role == "chr") {
      d <- drv_of(x$dataset_id)
      x$n_events <- d$n; x$driver <- d$one
      x$driver_rank <- vapply(seq_len(nrow(x)), function(i) kl2_s_driver_rank(x[i, , drop = FALSE], x$driver[i]), 0L)
      # the driver's R: its value when among R1-R3; else censored in [0, R3] (lower 0, upper R3)
      has <- !is.na(x$driver_rank)
      x$driver_R_lower <- 0
      x$driver_R_lower[has] <- cbind(x$R1, x$R2, x$R3)[cbind(which(has), x$driver_rank[has])]
      x$driver_R_upper <- ifelse(has, x$driver_R_lower, x$R3)
      x$driver_R_lower[!x$usable] <- NA; x$driver_R_upper[!x$usable] <- NA
      x$candidate_is_driver <- !is.na(x$candidate) & !is.na(x$driver) & x$candidate == x$driver
      x$driver_censored <- x$usable & !is.na(x$driver) & !x$all_zero & is.na(x$driver_rank)   # rank 4 to 22, value in [0, R3]
    }
    x
  }
  S <- rbind(cbind(s_rows(null_S, rS$null, "null"), driver_R_lower = NA_real_, driver_R_upper = NA_real_, candidate_is_driver = NA, driver_censored = NA),
             s_rows(chr_S, rS$chr, "chr"))
  S$use <- S$usable & (S$role == "null" | (!is.na(S$driver)))
  t_rows <- function(rows, rr, role) {
    if (!nrow(rows)) return(NULL)
    r2 <- t(vapply(seq_len(nrow(rows)), function(i) if (is.null(rr$f[[i]])) rep(NA_real_, KL2$n_chr) else rr$f[[i]]$r2, numeric(KL2$n_chr)))
    colnames(r2) <- sprintf("r2_c%02d", seq_len(KL2$n_chr))
    x <- cbind(rows[, id_cols, drop = FALSE], role = rep(role, nrow(rows)), file_state = rr$state,
               status = vapply(rr$f, function(z) if (is.null(z)) NA_character_ else z$status, ""),
               usable = vapply(rr$f, function(z) isTRUE(z$usable), NA),
               reason = vapply(rr$f, function(z) if (is.null(z)) "no completed record" else z$reason, ""), r2, stringsAsFactors = FALSE)
    x$effect <- kl2_effect(x$condition_id); x$background <- kl2_background(x$condition_id)
    x$n_events <- NA_integer_; x$driver <- NA_integer_; x$driver_r2 <- NA_real_; x$driver_rank <- NA_integer_
    if (role == "chr") {
      d <- drv_of(x$dataset_id); x$n_events <- d$n; x$driver <- d$one
      ok <- x$usable & !is.na(x$driver)
      x$driver_r2[ok] <- r2[cbind(which(ok), x$driver[ok])]
      x$driver_rank[ok] <- vapply(which(ok), function(i) as.integer(rank(-r2[i, ], ties.method = "min")[x$driver[i]]), 0L)
    }
    x$use <- x$usable & (x$role == "null" | !is.na(x$driver))
    x
  }
  Tt <- if (!is.null(rT)) rbind(t_rows(null_T, rT$null, "null"), t_rows(chr_T, rT$chr, "chr")) else NULL

  # ---- the pooled test --------------------------------------------------------------------------------------------------
  # Null cells (F3): main = C1, the arm x interval cell over lit1-lit4 (arm "both": C1r, r1 by interval; design/D5_L2.md 7.2);
  # beside = the (arm, rate, interval) cell of the chr rate. Intervals 11, 26, 70; "all" (pooled intervals) beside. Chr cells:
  # (arm, rate, effect, interval); beside also lit1-lit3 pooled per (arm, effect, interval) against the C1 threshold. Base key
  # = base seed (F4). The main reading (KL2$main): S, top3, C1, one interval, one chr rate level.
  iv_sets <- c(lapply(KL2$intervals, function(v) v), list(KL2$intervals)); names(iv_sets) <- c(as.character(KL2$intervals), "all")
  chr_cells <- unique(S[S$role == "chr", c("arm", "rate_id", "effect")]); chr_cells <- chr_cells[order(chr_cells$arm, chr_cells$rate_id, chr_cells$effect), , drop = FALSE]
  stat_sets <- list(S = list(x = S, versions = KL2$versions_S, M = function(x) kl2_s_matrix(x)))
  if (!is.null(Tt)) stat_sets$T <- list(x = Tt, versions = "exact", M = function(x) list(K = as.matrix(x[, sprintf("r2_c%02d", seq_len(KL2$n_chr))]), b = rep(0, nrow(x))))
  chr_rates <- function(rt) if (rt == "lit1-3") c("lit1", "lit2", "lit3") else rt
  null_rows_of <- function(x, arm, scope, rate, iv) {
    r <- x[x$role == "null" & x$use & x$arm == arm & x$interval_days %in% iv, , drop = FALSE]
    if (scope == "C1") r[r$rate_id %in% (if (arm == "both") "r1" else KL2$main_rates), , drop = FALSE] else r[r$rate_id == rate, , drop = FALSE]
  }
  nt_all <- list(); pw_all <- list(); sn_all <- list(); rr_all <- list()
  for (stn in names(stat_sets)) {
    ss <- stat_sets[[stn]]; x <- ss$x
    for (arm in sort(unique(chr_cells$arm))) {
      rates_arm <- sort(unique(chr_cells$rate_id[chr_cells$arm == arm]))
      pooled <- if (arm != "both" && all(c("lit1", "lit2", "lit3") %in% rates_arm)) "lit1-3" else NULL
      effects <- sort(unique(chr_cells$effect[chr_cells$arm == arm]))
      for (ivn in names(iv_sets)) {
        scopes <- list(list(scope = "C1", rate = if (arm == "both") "r1" else "lit1-4"))
        if (arm != "both") for (rt in rates_arm) scopes[[length(scopes) + 1L]] <- list(scope = "rate", rate = rt)
        for (sc in scopes) {
          nr <- null_rows_of(x, arm, sc$scope, sc$rate, iv_sets[[ivn]])
          if (!nrow(nr)) { cat(sprintf("no null row for %s %s %s %s %s\n", stn, arm, sc$scope, sc$rate, ivn)); next }
          nul <- list(M = ss$M(nr), base = as.character(nr$base_seed))
          for (ver in ss$versions) {
            nkey <- paste(stn, "null", arm, sc$scope, sc$rate, ivn, sep = "|")
            nt <- kl2_null_cell(nul, nkey, ver, B_null = B_null)
            nt_all[[length(nt_all) + 1L]] <- cbind(data.frame(stat = stn, arm = arm, null_scope = sc$scope, null_rate = sc$rate, interval = ivn,
                                                              stringsAsFactors = FALSE), nt)
            # the C2 view (F3 a): each rate level's own null rows at the C1 threshold (in-pool rate; D8 limit 0.05 per rate x arm)
            if (sc$scope == "C1" && ver %in% c(KL2$main$version, "exact") && ivn != "all") for (rt in sort(unique(nr$rate_id))) {
              i <- which(nr$rate_id == rt)
              rr_all[[length(rr_all) + 1L]] <- cbind(data.frame(stat = stn, arm = arm, rate_id = rt, interval = ivn, stringsAsFactors = FALSE),
                                                     kl2_rate_at(list(M = .kl2_rows(nul$M, i), base = nul$base[i]), nt, paste(nkey, rt, sep = "|"), ver, B_null))
            }
            for (rt in if (sc$scope == "C1") c(rates_arm, pooled) else sc$rate) for (ef in effects) {
              cr <- x[x$role == "chr" & x$use & x$arm == arm & x$rate_id %in% chr_rates(rt) & x$effect %in% ef & x$interval_days %in% iv_sets[[ivn]], , drop = FALSE]
              if (!nrow(cr)) next
              chr <- list(M = ss$M(cr), base = as.character(cr$base_seed), driver = cr$driver)
              ckey <- paste(stn, "chr", arm, rt, ef, ivn, sep = "|")              # the same n-sets for every version and null scope
              is_main <- stn == KL2$main$stat && ver == KL2$main$version && sc$scope == KL2$main$null_scope && ivn != "all" && rt != "lit1-3"
              pw <- kl2_power_cell(chr, nt, ckey, ver, B_chr = B_chr)
              nind <- pw$n_independent[1L]
              shared <- length(intersect(unique(as.character(cr$base_seed)), unique(nul$base)))
              loo <- if (is_main) kl2_loo(chr, nt, ckey, ver, B_chr = B_chr) else NULL
              pw <- cbind(data.frame(stat = stn, arm = arm, rate_id = rt, effect = ef, interval = ivn, null_scope = sc$scope, null_rate = sc$rate,
                                     main = is_main, null_bases_shared_with_chr = shared, stringsAsFactors = FALSE), pw)
              pw$power_loo_min <- if (is.null(loo)) NA_real_ else loo$power$loo_min[match(pw$n, loo$power$n)]
              pw$power_loo_max <- if (is.null(loo)) NA_real_ else loo$power$loo_max[match(pw$n, loo$power$n)]
              pw_all[[length(pw_all) + 1L]] <- pw
              s_in <- kl2_smallest_n(pw, n_max = nind); s_all <- kl2_smallest_n(pw)
              at_ind <- pw$power[pw$n == max(pw$n[pw$n <= nind])]
              sn_all[[length(sn_all) + 1L]] <- data.frame(
                stat = stn, version = ver, arm = arm, rate_id = rt, effect = ef, interval = ivn, null_scope = sc$scope, null_rate = sc$rate, main = is_main,
                chr_rows = nrow(cr), chr_bases = length(unique(cr$base_seed)), null_rows = nrow(nr), null_bases = nt$null_bases[1L],
                threshold_label = nt$threshold_label[1L], null_bases_shared_with_chr = shared, n_independent = nind,
                n_50 = s_in[1L], n_80 = s_in[2L], power_n1 = pw$power[pw$n == 1L][1L],
                power_at_n_independent = if (length(at_ind)) at_ind[1L] else NA_real_,
                n_50_loo_min = if (is.null(loo)) NA_real_ else loo$n_level$loo_min[1L], n_50_loo_max = if (is.null(loo)) NA_real_ else loo$n_level$loo_max[1L],
                n_80_loo_min = if (is.null(loo)) NA_real_ else loo$n_level$loo_min[2L], n_80_loo_max = if (is.null(loo)) NA_real_ else loo$n_level$loo_max[2L],
                n_50_extrapolation = s_all[1L], n_80_extrapolation = s_all[2L], power_nmax_extrapolation = pw$power[pw$n == max(pw$n)][1L],
                stringsAsFactors = FALSE)
            }
          }
        }
        cat(sprintf("pooled test %s %s interval %s: done\n", stn, arm, ivn))
      }
    }
  }
  power <- do.call(rbind, pw_all); nulls <- do.call(rbind, nt_all); smallest <- do.call(rbind, sn_all)
  by_rate <- if (length(rr_all)) do.call(rbind, rr_all) else NULL
  # ---- signal per driver cell (no chromosome identity) --------------------------------------------------------------------
  med <- function(v) if (any(!is.na(v))) stats::median(v, na.rm = TRUE) else NA_real_
  mn <- function(v) if (any(!is.na(v))) mean(v, na.rm = TRUE) else NA_real_
  sig <- list()
  for (k in seq_len(nrow(chr_cells))) for (ivn in names(iv_sets)) {
    arm <- chr_cells$arm[k]; rate <- chr_cells$rate_id[k]; ef <- chr_cells$effect[k]
    all_c <- S[S$role == "chr" & S$arm == arm & S$rate_id == rate & S$effect %in% ef & S$interval_days %in% iv_sets[[ivn]], , drop = FALSE]
    c1 <- all_c[all_c$use, , drop = FALSE]
    n1 <- S[S$role == "null" & S$use & S$arm == arm & S$rate_id == rate & S$interval_days %in% iv_sets[[ivn]], , drop = FALSE]
    row <- data.frame(arm = arm, rate_id = rate, effect = ef, interval = ivn, S_rows = nrow(all_c), S_used = nrow(c1),
                      S_not_one_driver = sum(all_c$usable & is.na(all_c$driver)), S_share_rank1 = mn(c1$driver_rank %in% 1L),
                      S_share_top3 = mn(!is.na(c1$driver_rank)), S_null_ref_rank1 = 1 / KL2$n_chr, S_null_ref_top3 = 3 / KL2$n_chr,
                      S_top3_driver_median = med(c1$driver_R_lower), S_driver_median_lower = med(c1$driver_R_lower), S_driver_median_upper = med(c1$driver_R_upper),
                      S_driver_mean_lower = mn(c1$driver_R_lower), S_driver_mean_upper = mn(c1$driver_R_upper),
                      S_null_rows = nrow(n1), S_null_chrom_mean_lower = mn((n1$R1 + n1$R2 + n1$R3) / KL2$n_chr),
                      S_null_chrom_mean_upper = mn((n1$R1 + n1$R2 + n1$R3 + (KL2$n_chr - 3) * n1$R3) / KL2$n_chr),
                      S_null_R1_median = med(n1$R1), S_chr_R1_median = med(c1$R1),
                      S_share_candidate_driver = mn(c1$candidate_is_driver), S_T1_median_candidate_driver = med(c1$T1[c1$candidate_is_driver %in% TRUE]),
                      S_T1_median_candidate_other = med(c1$T1[c1$candidate_is_driver %in% FALSE]), stringsAsFactors = FALSE)
    if (!is.null(Tt)) {
      tc <- Tt[Tt$role == "chr" & Tt$use & Tt$arm == arm & Tt$rate_id == rate & Tt$effect %in% ef & Tt$interval_days %in% iv_sets[[ivn]], , drop = FALSE]
      tn <- Tt[Tt$role == "null" & Tt$use & Tt$arm == arm & Tt$rate_id == rate & Tt$interval_days %in% iv_sets[[ivn]], , drop = FALSE]
      rn <- as.matrix(tn[, sprintf("r2_c%02d", seq_len(KL2$n_chr)), drop = FALSE])
      row <- cbind(row, data.frame(T_used = nrow(tc), T_driver_r2_median = med(tc$driver_r2), T_driver_r2_mean = mn(tc$driver_r2),
                                   T_driver_rank_median = med(tc$driver_rank), T_share_rank1 = mn(tc$driver_rank %in% 1L),
                                   T_share_top3 = mn(tc$driver_rank <= 3L), T_null_rows = nrow(tn), T_null_chrom_r2_mean = if (nrow(tn)) mean(rn) else NA_real_,
                                   T_null_max_r2_median = if (nrow(tn)) stats::median(apply(rn, 1L, max)) else NA_real_))
    }
    sig[[length(sig) + 1L]] <- row
  }
  signal <- do.call(rbind, sig)

  # ---- repeated samples of one system ------------------------------------------------------------------------------------
  cor_rows <- list()
  cor_of <- function(sn, x, value) {
    x <- x[x$role == "chr" & x$use, , drop = FALSE]
    d <- data.frame(value = value(x), cell = paste(x$arm, x$rate_id, x$effect, x$interval_days, sep = "|"), group = paste(x$arm, x$rate_id, x$effect, sep = "|"),
                    base = as.character(x$base_seed), landscape = paste(x$condition_id, x$base_seed, sep = "|"), dataset = x$dataset_id, stringsAsFactors = FALSE)
    for (g in c(sort(unique(d$group)), "all")) {
      dd <- if (g == "all") d else d[d$group == g, , drop = FALSE]
      p <- strsplit(g, "|", fixed = TRUE)[[1L]]
      cor_rows[[length(cor_rows) + 1L]] <<- cbind(data.frame(stat = sn, arm = if (g == "all") "all" else p[1L], rate_id = if (g == "all") "all" else p[2L],
                                                             effect = if (g == "all") "all" else p[3L], stringsAsFactors = FALSE), kl2_repeat_cor(dd))
    }
  }
  cor_of("S_lower", S, function(x) x$driver_R_lower)
  if (!is.null(Tt)) cor_of("T", Tt, function(x) x$driver_r2)
  correlation <- do.call(rbind, cor_rows)

  # ---- checks ------------------------------------------------------------------------------------------------------------
  cnt <- function(name, planned, rows, rr, x = NULL) {
    rd <- sum(rr$state %in% c("ok", "error")); ok <- sum(rr$state == "ok")
    us <- if (is.null(x)) NA else sum(x$usable)
    sprintf("%-28s planned %5d (expected %s), completed records %5d (ok %5d, error %5d), missing %5d, usable %s", name, nrow(rows),
            if (is.na(planned)) "-" else planned, rd, ok, sum(rr$state == "error"), nrow(rows) - rd, us)
  }
  # the stage-1 reproducibility rule (F6, fixed before any result): on the (data set, arm) keys with both a usable CAL-S record
  # and a usable D8-null record, at least KL2$repro_share must agree on the top-ranked chromosome and on R1 (relative difference
  # at most KL2$repro_rel). Else "stage 1 not reproducible" and every summary row carries stage1_reproducible = FALSE.
  d8nx <- s_rows(d8n_S, rS$d8n, "null")
  kc <- paste(null_S$dataset_id, null_S$arm); kd <- paste(d8nx$dataset_id, d8nx$arm)
  sn0 <- S[S$role == "null", , drop = FALSE]
  m <- match(kd, kc); both <- !is.na(m) & d8nx$usable & (sn0$usable[m] %in% TRUE)
  c_a <- d8nx$chromosome1; c_b <- sn0$chromosome1[m]
  same_chr <- both & ((is.na(c_a) & is.na(c_b)) | (!is.na(c_a) & !is.na(c_b) & c_a == c_b)) %in% TRUE
  same_R <- same_chr & (abs(d8nx$R1 - sn0$R1[m]) <= KL2$repro_rel * pmax(1, abs(sn0$R1[m]))) %in% TRUE
  repro <- if (sum(both) == 0L) NA else (sum(same_R) / sum(both)) >= KL2$repro_share
  power$stage1_reproducible <- repro; smallest$stage1_reproducible <- repro; signal$stage1_reproducible <- repro
  fixed_B <- B_null == KL2$B_null && B_chr == KL2$B_chr
  mainn <- nulls[nulls$null_scope == "C1" & nulls$interval != "all" & ((nulls$stat == KL2$main$stat & nulls$version == KL2$main$version) | nulls$stat == "T"), , drop = FALSE]
  c2 <- if (is.null(by_rate)) NULL else stats::aggregate(rate_in_pool ~ stat + version + arm + rate_id + n, data = by_rate, FUN = mean)
  c2max <- if (is.null(c2)) NULL else stats::aggregate(rate_in_pool ~ stat + version + arm + rate_id, data = c2, FUN = max)
  smain <- smallest[smallest$main, , drop = FALSE]
  chk <- c(sprintf("L2-SIG checks (%s), label %s, %s", KL2$version, label, format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")),
           "## fixed before any result (fix round 1, rulings of S8 on log/L2_SIG_A.md)",
           sprintf("B_null %d, B_chr %d: %s", B_null, B_chr, if (fixed_B) "the fixed defaults" else "NOT the fixed defaults (10000 / 2000): this run is not the reading"),
           sprintf("main reading: statistic %s, version %s, null cells %s (C1 = arm x interval over lit1-lit4; C1r = r1 by interval), intervals 11 / 26 / 70, one chr rate level; n_50 / n_80 read only inside the independent range n <= min(chr bases, null bases); everything else (T1, L2-T r^2, imp, cons, opt, per-rate null cells, interval 'all', chr lit1-3 pooled, *_extrapolation) is beside",
                   KL2$main$stat, KL2$main$version, KL2$main$null_scope),
           sprintf("label: %s. The reading is the first complete run with label %s; %s", label, KL2$reading_label,
                   if (identical(label, KL2$reading_label)) "this run carries that label" else "this run is beside (another label; its reason belongs in the log)"),
           sprintf("stage-1 reproducibility rule: at least %.2f of the (data set, arm) keys usable in both CAL-S and D8-null agree on the top-ranked chromosome and on R1 (relative difference <= %g)",
                   KL2$repro_share, KL2$repro_rel),
           sprintf("stage-1 reproducibility: %d keys usable in both; same top-ranked chromosome %d; same chromosome and R1 %d -> %s", sum(both), sum(same_chr), sum(same_R),
                   if (is.na(repro)) "not checked (no key in both)" else if (repro) "reproducible" else "stage 1 not reproducible (every summary row flagged stage1_reproducible = FALSE)"),
           "## rows",
           sprintf("tables: %s (%d development rows), %s (%d development rows)", basename(cal_file), nrow(cal), basename(d8_file), nrow(d8)),
           cnt("CAL-S null (L2-S-cal)", KL2$planned[["null_S"]], null_S, rS$null, S[S$role == "null", ]),
           cnt("D8-gain chr (L2-S)", KL2$planned[["chr_S"]], chr_S, rS$chr, S[S$role == "chr", ]),
           cnt("D8-null (L2-S)", KL2$planned[["d8null_S"]], d8n_S, rS$d8n, d8nx),
           if (!is.null(rT)) cnt(paste0("CAL-T null (", tv, ")"), KL2$planned[["null_T"]], null_T, rT$null, Tt[Tt$role == "null", ]) else "L2-T: no D8-gain L2-T rows; statistic T not computed",
           if (!is.null(rT)) cnt(paste0("D8-gain chr (", tv, ")"), KL2$planned[["chr_T"]], chr_T, rT$chr, Tt[Tt$role == "chr", ]) else NULL,
           sprintf("truth records: %d chr data sets, %d completed, %d missing", nrow(cds), sum(tstate == "ok"), sum(tstate != "ok")),
           sprintf("true driver chromosomes per chr data set (completed truth): %s",
                   paste(names(table(lengths(drivers[tstate == "ok"]))), table(lengths(drivers[tstate == "ok"])), sep = ": ", collapse = ", ")),
           sprintf("S rows not usable, by reason: %s", paste(names(table(S$reason[!S$usable])), table(S$reason[!S$usable]), sep = ": ", collapse = "; ")),
           sprintf("S rows usable with every R_j 0 (stop '%s'): null %d, chr %d", KL2$stop_zero, sum(S$all_zero & S$role == "null"), sum(S$all_zero & S$role == "chr")),
           sprintf("S chr rows used (usable, one true driver): %d of %d; driver among R1-R3: %d; censored: %d", sum(S$use & S$role == "chr"), sum(S$role == "chr"),
                   sum(S$use & S$role == "chr" & !is.na(S$driver_rank)), sum(S$use & S$role == "chr" & is.na(S$driver_rank))),
           "## null cells and false rates",
           sprintf("resampling: B_null %d, B_chr %d, n grid %s, target %.3f, versions S %s; base key = base seed", B_null, B_chr, paste(KL2$n_grid, collapse = ","), KL2$target,
                   paste(KL2$versions_S, collapse = ",")),
           vapply(split(mainn, paste(mainn$stat, mainn$arm, mainn$interval)), function(z)
             sprintf("main null cell %s %s %s (%s): rows %d, distinct base landscapes %d, threshold label '%s'; held-out false rate (2 folds by base; n <= the smaller fold's bases) min %.4f max %.4f over n; Monte-Carlo same-pool rate max %.4f",
                     z$stat[1], z$arm[1], z$interval[1], z$null_rate[1], z$null_rows[1], z$null_bases[1], z$threshold_label[1],
                     suppressWarnings(min(c(z$heldout_rate_ab, z$heldout_rate_ba), na.rm = TRUE)), suppressWarnings(max(c(z$heldout_rate_ab, z$heldout_rate_ba), na.rm = TRUE)),
                     max(z$false_rate_mc_same_pool)), ""),
           sprintf("false_rate_mc_same_pool (Monte-Carlo error only, same pool) over all null cells and n: min %.4f, median %.4f, max %.4f (target %.3f)",
                   min(nulls$false_rate_mc_same_pool), stats::median(nulls$false_rate_mc_same_pool), max(nulls$false_rate_mc_same_pool), KL2$target),
           if (is.null(c2max)) "C2 view: none" else
             sprintf("C2 view (rate level x arm, in-pool rate at the C1 threshold, mean over the 3 intervals, largest over n; D8 limit 0.05): %s",
                     paste(sprintf("%s/%s %s %s %.4f", c2max$stat, c2max$version, c2max$arm, c2max$rate_id, c2max$rate_in_pool), collapse = "; ")),
           sprintf("main chr cells: %d; null base landscapes shared with the cell's chr bases (a control shares its background with its driver set; no n-set mixes null and chr rows): min %d, max %d",
                   nrow(smain), if (nrow(smain)) min(smain$null_bases_shared_with_chr) else 0L, if (nrow(smain)) max(smain$null_bases_shared_with_chr) else 0L),
           sprintf("independent range of the main chr cells (n <= min(chr bases, null bases)): %s",
                   paste(names(table(smain$n_independent)), table(smain$n_independent), sep = ": ", collapse = ", ")))
  # ---- write -----------------------------------------------------------------------------------------------------------
  dir.create(out_dir, recursive = TRUE)
  kn_run2_write_tsv(S, file.path(out_dir, "rows_S.tsv"))
  if (!is.null(Tt)) kn_run2_write_tsv(Tt, file.path(out_dir, "rows_T.tsv"))
  kn_run2_write_tsv(nulls, file.path(out_dir, "null_thresholds.tsv"))
  if (!is.null(by_rate)) kn_run2_write_tsv(by_rate, file.path(out_dir, "null_rate_by_rate.tsv"))
  kn_run2_write_tsv(power, file.path(out_dir, "power.tsv"))
  kn_run2_write_tsv(smallest, file.path(out_dir, "smallest_n.tsv"))
  kn_run2_write_tsv(signal, file.path(out_dir, "signal.tsv"))
  kn_run2_write_tsv(correlation, file.path(out_dir, "correlation.tsv"))
  writeLines(chk, file.path(out_dir, "checks.txt"))
  inp <- data.frame(item = c("label", "version", "cal_table", "d8_table", paste0("code:", basename(code_files)), "B_null", "B_chr", "fixed_B", "l2t_variant",
                             "main_reading", "stage1_reproducible"),
                    value = c(label, KL2$version, kn_run2_sha256(cal_file), kn_run2_sha256(d8_file),
                              vapply(code_files, function(f) digest::digest(file = f, algo = "sha256"), ""), B_null, B_chr, fixed_B, if (length(tv)) tv else "none",
                              paste(unlist(KL2$main), collapse = "/"), as.character(repro)),
                    stringsAsFactors = FALSE)
  kn_run2_write_tsv(inp, file.path(out_dir, "inputs.tsv"))
  cat(paste(chk, collapse = "\n"), "\n")
  cat("written: ", out_dir, "\n", sep = "")
  invisible(0L)
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  guard <- inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))
  message("kn_l2sig: ", if (guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = if (guard) KR2$exit_guard else 1L)
}
