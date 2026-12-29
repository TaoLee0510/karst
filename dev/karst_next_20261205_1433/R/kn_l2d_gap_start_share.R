# kn_l2d_gap_start_share.R -- plan L2d-GAP, step 0.1 (brief L2D_GAP_0.1): share of the starting cells that default KARST's map holds.
# Reads the stored unit records of Amendment 4 (field start_share of members K0, N, T) and writes counts and summaries. No forecast, no score, no fit.
#
#   Rscript R/kn_l2d_gap_start_share.R --out DIR
#
# Main sets (PLAN_L2d_AMENDMENT_4_r4.md 2.5), population's own rate only (arm oracle or both):
#   own: landscape_set own, group iso/chr/ctx, rate lit1 to lit3;  coupled: landscape_set cpl, twin "no", one set per level.
# Tables (no data set id): gap_start_share.tsv, gap_checks.tsv, gap_no_k0.tsv, gap_source.tsv, gap_inputs.tsv. Nothing is overwritten.
# Setup order: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

GS <- list(
  labels = c("l2d_a4own_20261223", "l2d_a4cpl_20261223", "l2d_a4new_20261224"),
  rates = c("lit1", "lit2", "lit3"),
  groups = c("iso", "chr", "ctx"),
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"),
  arms = c("oracle", "both"),
  days = c("11", "26", "70"),
  n_boot = 10000L,
  tol = 1e-12,
  files = c("gap_start_share.tsv", "gap_checks.tsv", "gap_no_k0.tsv", "gap_source.tsv", "gap_inputs.tsv")
)

gs_say <- function(...) cat(sprintf(...), "\n", sep = "")
gs_stop <- function(...) stop(sprintf(...), call. = FALSE)

# ---- the reader (shared by both computations) ---------------------------------------------------------------------------------

gs_one_member <- function(members, m) {
  s <- members[members$member == m, , drop = FALSE]
  s <- s[match(GS$days, as.character(s$horizon)), , drop = FALSE]
  if (sum(members$member == m) != 3L || anyNA(s$member)) gs_stop("member %s does not have one row per day", m)
  s
}

gs_read <- function(l2d_root) {
  rows <- list(); n <- 0L; inputs <- list()
  for (label in GS$labels) for (rate in GS$rates) {
    dir <- file.path(l2d_root, label, "a4_units_u1", rate)
    if (!dir.exists(dir)) next
    kn_run2_assert_guard()
    files <- sort(list.files(dir, pattern = "\\.rds$", full.names = TRUE), method = "radix")
    nsha <- 0L
    for (f in files) {
      run <- kn_run2_read_record(paste0(f, ".run.tsv"))
      if (!identical(kn_run2_sha256(f), kn_run2_record_value(run, "result_sha256"))) gs_stop("a record differs from its run record's result_sha256 (%s, %s)", label, rate)
      nsha <- nsha + 1L
      kn_run2_assert_guard()
      x <- readRDS(f)
      for (r in x$records) {
        if (!(r$arm %in% GS$arms)) next
        id <- r$id
        own <- id$landscape_set == "own" && id$group %in% GS$groups && id$rate_id %in% GS$rates
        cpl <- id$landscape_set == "cpl" && id$twin == "no" && id$level %in% GS$levels
        if (!own && !cpl) next
        k <- gs_one_member(r$members, "K0"); nn <- gs_one_member(r$members, "N"); tt <- gs_one_member(r$members, "T")
        v <- as.numeric(k$start_share)
        fin <- is.finite(v)
        n <- n + 1L
        rows[[n]] <- data.frame(
          dataset_id = id$dataset_id, base_id = as.character(id$base_id), set = if (own) "own" else id$level, rate_id = id$rate_id, group = id$group,
          event = as.character(id$event), seeds = as.character(id$seeds), generator = as.character(id$generator), label = label,
          k_share = if (all(fin)) v[1L] else NA_real_,
          k_partial = any(fin) && !all(fin),
          k_days_differ = all(fin) && any(v != v[1L]),
          k_status = paste(unique(kn_run2_clean(k$status)), collapse = " | "),
          k_source = paste(unique(as.character(k$source_member)), collapse = " | "),
          n_min = if (all(is.finite(nn$start_share))) min(nn$start_share) else NA_real_,
          n_dev = if (all(is.finite(nn$start_share))) max(abs(nn$start_share - 1)) else NA_real_,
          t_min = if (all(is.finite(tt$start_share))) min(tt$start_share) else NA_real_,
          t_dev = if (all(is.finite(tt$start_share))) max(abs(tt$start_share - 1)) else NA_real_,
          stringsAsFactors = FALSE)
      }
    }
    inputs[[length(inputs) + 1L]] <- data.frame(label = label, rate_id = rate, record_files = length(files), result_sha256_equal = nsha, stringsAsFactors = FALSE)
  }
  d <- do.call(rbind, rows)
  if (anyDuplicated(d$dataset_id)) gs_stop("a data set appears twice in the main sets")
  list(d = d, inputs = do.call(rbind, inputs))
}

# the readings of one set: the whole set and its breakdowns
gs_readings <- function(set) if (set == "own") c("all", "rate_id", "group", "generator") else c("all", "event", "seeds", "generator")

# ---- first computation: tapply, fm_boot_indices, fm_interval ------------------------------------------------------------------

gs_first <- function(d) {
  out <- list()
  for (set in c("own", GS$levels)) {
    s <- d[d$set == set & !is.na(d$k_share), , drop = FALSE]
    for (by in gs_readings(set)) {
      values <- if (by == "all") "all" else sort(unique(s[[by]]), method = "radix")
      for (val in values) {
        u <- if (by == "all") s else s[s[[by]] == val, , drop = FALSE]
        reading <- if (by == "all") "all" else paste0(by, "=", val)
        bm <- tapply(u$k_share, u$base_id, mean)
        bi <- fm_boot_indices(u$base_id, paste("L2G|share", set, reading, sep = "|"), GS$n_boot)
        v <- as.numeric(bm[bi$base])
        boot <- rowMeans(matrix(v[bi$idx], nrow = nrow(bi$idx)))
        ci <- fm_interval(boot, 0.95)
        out[[length(out) + 1L]] <- data.frame(set = set, reading = reading, datasets = nrow(u), bases = length(v), mean = mean(v), ci_low = ci[1L], ci_high = ci[2L],
          median = stats::median(v), base_min = min(v), base_max = max(v), ds_q05 = stats::quantile(u$k_share, 0.05, names = FALSE),
          ds_q25 = stats::quantile(u$k_share, 0.25, names = FALSE), share_ds_below_0p5 = mean(u$k_share < 0.5), stringsAsFactors = FALSE)
      }
    }
  }
  do.call(rbind, out)
}

# ---- second computation: loops only; own seed, own quantile; uses nothing of the first but the reader's rows -------------------

gs2_quantile <- function(x, p) {
  y <- sort(x); h <- (length(y) - 1) * p + 1; lo <- floor(h); hi <- ceiling(h)
  y[lo] + (h - lo) * (y[hi] - y[lo])
}

gs2_one <- function(share, base, key) {
  bases <- sort(unique(base), method = "radix")
  v <- numeric(length(bases))
  for (j in seq_along(bases)) {
    total <- 0; count <- 0
    for (i in seq_along(share)) if (base[i] == bases[j]) { total <- total + share[i]; count <- count + 1 }
    v[j] <- total / count
  }
  h <- digest::digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE)
  seed <- (strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(as.integer(seed))
  n <- length(v); B <- GS$n_boot
  draw <- sample.int(n, n * B, replace = TRUE)
  acc <- numeric(B)
  for (j in seq_len(n)) acc <- acc + v[draw[seq_len(B) + (j - 1L) * B]]
  boot <- acc / n
  below <- 0; for (x in share) if (x < 0.5) below <- below + 1
  s <- 0; for (x in v) s <- s + x
  c(datasets = length(share), bases = n, mean = s / n, ci_low = gs2_quantile(boot, (1 - 0.95) / 2), ci_high = gs2_quantile(boot, 1 - (1 - 0.95) / 2),
    median = gs2_quantile(v, 0.5), base_min = sort(v)[1L], base_max = sort(v)[n], ds_q05 = gs2_quantile(share, 0.05), ds_q25 = gs2_quantile(share, 0.25),
    share_ds_below_0p5 = below / length(share))
}

gs_second <- function(d, first) {
  cols <- c("datasets", "bases", "mean", "ci_low", "ci_high", "median", "base_min", "base_max", "ds_q05", "ds_q25", "share_ds_below_0p5")
  worst <- stats::setNames(numeric(length(cols)), cols)
  for (r in seq_len(nrow(first))) {
    set <- first$set[r]; reading <- first$reading[r]
    keep <- d$set == set & !is.na(d$k_share)
    if (reading != "all") { p <- regmatches(reading, regexec("^([^=]+)=(.*)$", reading))[[1L]]; keep <- keep & d[[p[2L]]] == p[3L] }
    z <- gs2_one(d$k_share[keep], d$base_id[keep], paste0("L2G|share|", set, "|", reading))
    for (cn in cols) worst[cn] <- max(worst[cn], abs(z[[cn]] - first[[cn]][r]))
  }
  worst
}

# ---- checks and side tables ----------------------------------------------------------------------------------------------------

gs_checks <- function(d) {
  out <- do.call(rbind, lapply(c("own", GS$levels), function(set) {
    s <- d[d$set == set, , drop = FALSE]
    has <- !is.na(s$k_share)
    data.frame(set = set, frame_datasets = nrow(s), frame_bases = length(unique(s$base_id)), with_k0 = sum(has), without_k0 = sum(!has),
      k0_finite_on_some_days_only = sum(s$k_partial), k0_differs_between_days = sum(s$k_days_differ),
      n_missing = sum(is.na(s$n_dev)), n_not_1 = sum(s$n_dev > GS$tol, na.rm = TRUE), n_smallest = min(s$n_min, na.rm = TRUE),
      t_missing = sum(is.na(s$t_dev)), t_not_1 = sum(s$t_dev > GS$tol, na.rm = TRUE), t_smallest = min(s$t_min, na.rm = TRUE),
      bases_in_more_than_one_group = sum(tapply(s$group, s$base_id, function(g) length(unique(g))) > 1L), stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}

gs_count <- function(x, by) {
  if (!nrow(x)) return(data.frame(set = character(0), value = character(0), datasets = integer(0)))
  t <- stats::aggregate(list(datasets = rep(1L, nrow(x))), list(set = x$set, value = x[[by]]), sum)
  t[order(t$set, t$value, method = "radix"), ]
}

gs_main <- function(argv) {
  if (length(argv) != 2L || argv[1L] != "--out") gs_stop("usage: kn_l2d_gap_start_share.R --out DIR")
  study <- Sys.getenv("KN_STUDY")
  out <- if (grepl("^/", argv[2L])) argv[2L] else file.path(study, argv[2L])
  have <- GS$files[file.exists(file.path(out, GS$files))]
  if (length(have)) gs_stop("refused: %s already holds %s (nothing is overwritten)", out, paste(have, collapse = ", "))
  rd <- gs_read(file.path(study, "results_hpc", "l2d"))
  d <- rd$d
  for (i in seq_len(nrow(rd$inputs))) gs_say("records %s %s: %d files, %d equal to result_sha256", rd$inputs$label[i], rd$inputs$rate_id[i], rd$inputs$record_files[i], rd$inputs$result_sha256_equal[i])
  checks <- gs_checks(d)
  first <- gs_first(d)
  worst <- gs_second(d, first)
  agree <- all(is.finite(worst)) && all(worst <= GS$tol)
  checks$second_computation_max_abs_diff <- max(worst)
  checks$second_computation_agrees <- agree
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  tabs <- list(first, checks, gs_count(d[is.na(d$k_share), , drop = FALSE], "k_status"), gs_count(d, "k_source"), rd$inputs)
  op <- options(digits = 15)
  for (i in seq_along(tabs)) kn_run2_write_tsv(tabs[[i]], file.path(out, GS$files[i]))
  options(op)
  for (i in seq_len(nrow(checks))) with(checks[i, ], gs_say("%s: %d data sets on %d bases; K0 result %d, without %d; days partial %d, differ %d; N not 1: %d (missing %d, smallest %.15g); T not 1: %d (missing %d, smallest %.15g)",
    set, frame_datasets, frame_bases, with_k0, without_k0, k0_finite_on_some_days_only, k0_differs_between_days, n_not_1, n_missing, n_smallest, t_not_1, t_missing, t_smallest))
  gs_say("second computation: %d rows; largest absolute difference %.3g (tolerance %.0e): %s", nrow(first), max(worst), GS$tol, if (agree) "AGREE" else "DISAGREE")
  gs_say("tables written under %s", out)
  invisible(if (agree) 0L else 1L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_gap_start_share.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(gs_main(argv), error = function(e) e)
    if (inherits(st, "error")) {
      guard <- inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))
      message("kn_l2d_gap_start_share: ", if (guard) "GUARD REFUSAL: " else "", conditionMessage(st))
      quit(status = if (guard) 97L else 1L)
    }
    quit(status = st)
  }
})
