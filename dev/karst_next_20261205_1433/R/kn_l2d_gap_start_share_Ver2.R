# kn_l2d_gap_start_share_Ver2.R -- plan L2d-GAP, step 0.1, addition: separate the data sets whose start share is 0.
# The first version (R/kn_l2d_gap_start_share.R) stays; it is sourced for its constants, its member reader and its second computation.
# Reads the unit records of Amendment 4 and, for every main data set, the stored K0 forecast record and default fit record (checked against the sha256 in the unit record's inputs).
# No forecast, no score, no fit. No table holds a data set id. Nothing is overwritten.
#
#   Rscript R/kn_l2d_gap_start_share_Ver2.R --out DIR
#
# Classes of a data set of a main set: i = no map (fit failed or without a map); ii = map, start share exactly 0; iii = start share above 0.
# Setup order: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

G2 <- list(
  files = c("gap_counts.tsv", "gap_status_ii.tsv", "gap_masked.tsv", "gap_no_k0.tsv", "gap_start_share.tsv", "gap_checks.tsv", "gap_inputs.tsv"),
  masked = "not scored (horizon not kept by the target record)",
  cpl_old = "l2d_cpl_20261220", cpl_new = "l2d_a4new_20261224", cpl_fit_variant = "L2d-U0",
  v1 = "results_hpc/l2d/l2d_gap_20261224/start_share/gap_start_share.tsv",
  cols = c("datasets", "bases", "mean", "ci_low", "ci_high", "median", "base_min", "base_max", "ds_q05", "ds_q25", "share_ds_below_0p5")
)

g2_class_text <- function(s) {
  one <- function(p) {
    if (grepl("no cell inside the model domain", p, fixed = TRUE)) return("fit failed: a time point has no cell inside the model domain")
    if (grepl("^fit has no map", p)) return(if (grepl("minobs", p, fixed = TRUE)) "fit has no map: no karyotype with 10 or more cells (minobs = 10)" else "fit has no map: other")
    if (grepl("^fit failed", p)) return("fit failed: other")
    substr(p, 1L, 160L)
  }
  vapply(s, function(z) paste(unique(vapply(strsplit(z, " | ", fixed = TRUE)[[1L]], one, "")), collapse = " | "), "", USE.NAMES = FALSE)
}

# A stored record (forecast or fit): completed = file and run record with a status. The file must equal its run record's sha256, and the sha256 the unit record holds.
g2_record <- function(root, kind, rate, row_id, unit_sha) {
  kn_run2_assert_guard()
  f <- kn_run2_out_file(root, list(kind = kind, method = "karst", rate_id = rate, row_id = row_id))
  if (!file.exists(f)) {
    if (!is.null(unit_sha)) gs_stop("a %s record that the unit record read is missing", kind)
    return(list(done = FALSE, rec = NULL, verified = FALSE))
  }
  sha <- kn_run2_sha256(f)
  if (!is.null(unit_sha) && !identical(sha, unit_sha)) gs_stop("a %s record differs from the sha256 in the unit record", kind)
  rf <- paste0(f, ".run.tsv")
  run <- if (file.exists(rf)) kn_run2_read_record(rf) else NULL
  status <- if (is.null(run)) NA_character_ else kn_run2_record_value(run, "status")
  if (is.na(status)) return(list(done = FALSE, rec = NULL, verified = !is.null(unit_sha)))
  if (!identical(sha, kn_run2_record_value(run, "result_sha256"))) gs_stop("a %s record differs from its run record's sha256", kind)
  kn_run2_assert_guard()
  list(done = TRUE, rec = readRDS(f), verified = !is.null(unit_sha))
}

g2_input <- function(inputs, key) if (key %in% names(inputs)) unname(inputs[[key]]) else NULL

g2_read <- function(study) {
  l2d <- file.path(study, "results_hpc", "l2d"); run2 <- file.path(study, "results", "run2")
  rows <- list(); n <- 0L; inputs <- list()
  for (label in GS$labels) for (rate in GS$rates) {
    dir <- file.path(l2d, label, "a4_units_u1", rate)
    if (!dir.exists(dir)) next
    kn_run2_assert_guard()
    files <- sort(list.files(dir, pattern = "\\.rds$", full.names = TRUE), method = "radix")
    nu <- 0L; nfc <- 0L; nfit <- 0L
    for (f in files) {
      run <- kn_run2_read_record(paste0(f, ".run.tsv"))
      if (!identical(kn_run2_sha256(f), kn_run2_record_value(run, "result_sha256"))) gs_stop("a unit record differs from its run record's result_sha256 (%s, %s)", label, rate)
      nu <- nu + 1L
      kn_run2_assert_guard()
      x <- readRDS(f)
      for (r in x$records) {
        if (!(r$arm %in% GS$arms)) next
        id <- r$id
        own <- id$landscape_set == "own" && id$group %in% GS$groups && id$rate_id %in% GS$rates
        cpl <- id$landscape_set == "cpl" && id$twin == "no" && id$level %in% GS$levels
        if (!own && !cpl) next
        k <- gs_one_member(r$members, "K0"); nn <- gs_one_member(r$members, "N"); tt <- gs_one_member(r$members, "T")
        v <- as.numeric(k$start_share); fin <- is.finite(v)
        if (any(fin) && (!all(fin) || any(v != v[1L]))) gs_stop("the K0 start share is not the same on the three days")
        unit_share <- if (all(fin)) v[1L] else NA_real_
        d <- id$dataset_id
        source <- paste(unique(as.character(k$source_member)), collapse = " | ")
        if (own) {
          if (source != "K0") gs_stop("an own data set whose K0 source is not K0")
          slot <- "K0"; root <- run2; fit <- ka4u_fit_of(d, r$arm, id$rate_id, "default")$id
        } else {
          if (source != KA4U$replacement) gs_stop("a coupled data set whose K0 source is not %s", KA4U$replacement)
          slot <- "U0r"; root <- file.path(l2d, if (id$seeds == "old") G2$cpl_old else G2$cpl_new)
          if (!id$seeds %in% c("old", "new")) gs_stop("unknown seeds")
          fit <- kn_run2_fit_id(d, "karst", ka4u_arm_key(r$arm, id$rate_id, "karst"), G2$cpl_fit_variant)
        }
        fc <- g2_record(root, "forecast", id$rate_id, ka4u_fc_id(d, r$arm, id$rate_id, slot), g2_input(x$inputs, paste0("record:", slot, ":", r$arm)))
        ft <- g2_record(root, "fit", id$rate_id, fit, g2_input(x$inputs, paste0("fit:default:", r$arm)))
        nfc <- nfc + fc$verified; nfit <- nfit + ft$verified
        fc_share <- if (fc$done && length(fc$rec$start_share) == 1L && is.finite(fc$rec$start_share)) as.numeric(fc$rec$start_share) else NA_real_
        has_map <- ft$done && !is.null(ft$rec$map)
        class <- if (is.finite(fc_share)) { if (fc_share > 0) "iii" else "ii" } else if (!has_map) "i" else "unresolved"
        status <- paste(unique(kn_run2_clean(k$status)), collapse = " | ")
        n <- n + 1L
        rows[[n]] <- data.frame(
          base_id = as.character(id$base_id), set = if (own) "own" else id$level, rate_id = id$rate_id, group = id$group, event = as.character(id$event), seeds = as.character(id$seeds),
          generator = as.character(id$generator), k_share = unit_share, class = class, has_map = has_map, fit_done = ft$done, fc_done = fc$done,
          fc_ok = fc$done && any(fc$rec$status == "ok"), fc_status = if (fc$done) paste(unique(kn_run2_clean(fc$rec$status)), collapse = " | ") else "no completed forecast record",
          unit_status = status, masked = identical(status, G2$masked),
          share_mismatch = !identical(is.finite(unit_share), is.finite(fc_share)) || (is.finite(fc_share) && unit_share != fc_share),
          n_dev = if (all(is.finite(nn$start_share))) max(abs(nn$start_share - 1)) else NA_real_,
          t_dev = if (all(is.finite(tt$start_share))) max(abs(tt$start_share - 1)) else NA_real_,
          stringsAsFactors = FALSE)
      }
    }
    inputs[[length(inputs) + 1L]] <- data.frame(label = label, rate_id = rate, unit_record_files = nu, forecast_records_equal_unit_sha = nfc, fit_records_equal_unit_sha = nfit, stringsAsFactors = FALSE)
  }
  list(d = do.call(rbind, rows), inputs = do.call(rbind, inputs))
}

# ---- tables ------------------------------------------------------------------------------------------------------------------

g2_sets <- function() c("own", GS$levels)
g2_group_rows <- function(d, group) if (group == "map") !is.na(d$k_share) else !is.na(d$k_share) & d$k_share > 0

g2_counts <- function(d) {
  do.call(rbind, lapply(g2_sets(), function(set) {
    s <- d[d$set == set, , drop = FALSE]
    w <- function(cl) s$class == cl
    data.frame(set = set, frame = nrow(s), i_no_map = sum(w("i")), ii_map_share_0 = sum(w("ii")), iii_share_above_0 = sum(w("iii")), unresolved_map_no_share = sum(w("unresolved")),
      ii_forecast_completed = sum(w("ii") & s$fc_done), ii_forecast_ok = sum(w("ii") & s$fc_ok), iii_forecast_completed = sum(w("iii") & s$fc_done), iii_forecast_ok = sum(w("iii") & s$fc_ok),
      i_forecast_ok = sum(w("i") & s$fc_ok), status_masked = sum(s$masked), masked_i = sum(s$masked & w("i")), masked_ii = sum(s$masked & w("ii")), masked_iii = sum(s$masked & w("iii")), stringsAsFactors = FALSE)
  }))
}

g2_count_by <- function(x, cols) {
  if (!nrow(x)) return(stats::setNames(data.frame(matrix(character(0), 0L, length(cols) + 1L)), c(cols, "datasets")))
  t <- stats::aggregate(list(datasets = rep(1L, nrow(x))), x[cols], sum)
  t[do.call(order, c(unname(t[cols]), list(method = "radix"))), ]
}

g2_readings <- function(set) {
  if (set == "own") return(list(character(0), "rate_id", "group", "generator"))
  list(character(0), "event", "seeds", "generator", c("seeds=old", "event=no"))
}

g2_first <- function(d) {
  out <- list()
  for (group in c("map", "iii")) for (set in g2_sets()) {
    s <- d[d$set == set & g2_group_rows(d, group), , drop = FALSE]
    for (by in g2_readings(set)) {
      if (!length(by)) picks <- list(all = rep(TRUE, nrow(s)))
      else if (length(by) == 2L) picks <- list(`seeds=old+event=no` = s$seeds == "old" & s$event == "no")
      else { values <- sort(unique(s[[by]]), method = "radix"); picks <- stats::setNames(lapply(values, function(v) s[[by]] == v), paste0(by, "=", values)) }
      for (reading in names(picks)) {
        u <- s[picks[[reading]], , drop = FALSE]
        bm <- tapply(u$k_share, u$base_id, mean)
        bi <- fm_boot_indices(u$base_id, paste("L2G|share", set, reading, sep = "|"), GS$n_boot)
        v <- as.numeric(bm[bi$base])
        ci <- fm_interval(rowMeans(matrix(v[bi$idx], nrow = nrow(bi$idx))), 0.95)
        out[[length(out) + 1L]] <- data.frame(group = group, set = set, reading = reading, datasets = nrow(u), bases = length(v), mean = mean(v), ci_low = ci[1L], ci_high = ci[2L],
          median = stats::median(v), base_min = min(v), base_max = max(v), ds_q05 = stats::quantile(u$k_share, 0.05, names = FALSE),
          ds_q25 = stats::quantile(u$k_share, 0.25, names = FALSE), share_ds_below_0p5 = mean(u$k_share < 0.5), stringsAsFactors = FALSE)
      }
    }
  }
  do.call(rbind, out)
}

# second computation: the rows by loops, the numbers by gs2_one of the first version (own seed, own quantiles)
g2_second <- function(d, first) {
  worst <- 0
  for (r in seq_len(nrow(first))) {
    set <- first$set[r]; reading <- first$reading[r]
    keep <- logical(nrow(d))
    terms <- if (reading == "all") character(0) else strsplit(reading, "+", fixed = TRUE)[[1L]]
    for (i in seq_len(nrow(d))) {
      ok <- d$set[i] == set && !is.na(d$k_share[i]) && (first$group[r] == "map" || d$k_share[i] > 0)
      for (t in terms) { p <- strsplit(t, "=", fixed = TRUE)[[1L]]; ok <- ok && d[[p[1L]]][i] == p[2L] }
      keep[i] <- ok
    }
    z <- gs2_one(d$k_share[keep], d$base_id[keep], paste0("L2G|share|", set, "|", reading))
    for (cn in G2$cols) worst <- max(worst, abs(z[[cn]] - first[[cn]][r]))
  }
  worst
}

g2_second_counts <- function(d, counts) {
  bad <- 0L
  for (r in seq_len(nrow(counts))) {
    n <- c(frame = 0L, i_no_map = 0L, ii_map_share_0 = 0L, iii_share_above_0 = 0L, ii_forecast_ok = 0L, iii_forecast_ok = 0L)
    for (i in seq_len(nrow(d))) if (d$set[i] == counts$set[r]) {
      v <- d$k_share[i]
      n["frame"] <- n["frame"] + 1L
      if (is.na(v)) n["i_no_map"] <- n["i_no_map"] + 1L
      else if (v == 0) { n["ii_map_share_0"] <- n["ii_map_share_0"] + 1L; if (d$fc_ok[i]) n["ii_forecast_ok"] <- n["ii_forecast_ok"] + 1L }
      else { n["iii_share_above_0"] <- n["iii_share_above_0"] + 1L; if (d$fc_ok[i]) n["iii_forecast_ok"] <- n["iii_forecast_ok"] + 1L }
    }
    for (cn in names(n)) if (n[[cn]] != counts[[cn]][r]) bad <- bad + 1L
  }
  bad
}

g2_main <- function(argv) {
  if (length(argv) != 2L || argv[1L] != "--out") gs_stop("usage: kn_l2d_gap_start_share_Ver2.R --out DIR")
  study <- Sys.getenv("KN_STUDY")
  out <- if (grepl("^/", argv[2L])) argv[2L] else file.path(study, argv[2L])
  have <- G2$files[file.exists(file.path(out, G2$files))]
  if (length(have)) gs_stop("refused: %s already holds %s (nothing is overwritten)", out, paste(have, collapse = ", "))
  rd <- g2_read(study); d <- rd$d
  for (i in seq_len(nrow(rd$inputs))) gs_say("unit records %s %s: %d files; K0 forecast records equal to the unit sha256: %d; default fit records: %d", rd$inputs$label[i], rd$inputs$rate_id[i],
    rd$inputs$unit_record_files[i], rd$inputs$forecast_records_equal_unit_sha[i], rd$inputs$fit_records_equal_unit_sha[i])
  counts <- g2_counts(d)
  status_ii <- g2_count_by(d[d$class == "ii", , drop = FALSE], c("set", "fc_status"))
  mk <- d[d$masked, , drop = FALSE]
  mk$fit <- ifelse(!mk$fit_done, "no completed fit record", ifelse(mk$has_map, "fit with a map", "fit without a map"))
  masked <- g2_count_by(mk, c("set", "class", "fit", "fc_status"))
  nk <- d[is.na(d$k_share), , drop = FALSE]
  nk$status <- g2_class_text(nk$unit_status)
  no_k0 <- g2_count_by(nk, c("set", "status"))
  first <- g2_first(d)
  worst <- g2_second(d, first)
  bad_counts <- g2_second_counts(d, counts)
  kn_run2_assert_guard()
  v1 <- utils::read.delim(file.path(study, G2$v1), stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = c(set = "character", reading = "character"))
  m <- first[first$group == "map", , drop = FALSE]
  at <- match(paste(v1$set, v1$reading), paste(m$set, m$reading))
  v1_diff <- if (anyNA(at)) Inf else max(vapply(G2$cols, function(cn) max(abs(m[[cn]][at] - v1[[cn]])), 0))
  v1_tol <- 1e-12
  checks <- data.frame(item = c("data sets", "K0 share: unit record against forecast record, mismatches", "data sets with a share but no map in the fit record", "unresolved (map, no share)",
      "counts that do not add to the frame (sets)", "second computation: table rows", "second computation: largest absolute difference", "second computation: counts that differ",
      "first version's rows reproduced by group map: rows", "first version: largest absolute difference", "N share not 1", "N share missing", "T share not 1", "T share missing"),
    value = c(nrow(d), sum(d$share_mismatch), sum(d$class %in% c("ii", "iii") & !d$has_map), sum(d$class == "unresolved"),
      sum(counts$i_no_map + counts$ii_map_share_0 + counts$iii_share_above_0 != counts$frame), nrow(first), signif(worst, 3), bad_counts,
      nrow(v1), signif(v1_diff, 3), sum(d$n_dev > GS$tol, na.rm = TRUE), sum(is.na(d$n_dev)), sum(d$t_dev > GS$tol, na.rm = TRUE), sum(is.na(d$t_dev))), stringsAsFactors = FALSE)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  tabs <- list(counts, status_ii, masked, no_k0, first, checks, rd$inputs)
  for (i in seq_along(tabs)) kn_run2_write_tsv(tabs[[i]], file.path(out, G2$files[i]))
  for (i in seq_len(nrow(counts))) with(counts[i, ], gs_say("%s: frame %d = i %d + ii %d + iii %d (unresolved %d); forecast ok: ii %d, iii %d; masked %d (i %d, ii %d, iii %d)",
    set, frame, i_no_map, ii_map_share_0, iii_share_above_0, unresolved_map_no_share, ii_forecast_ok, iii_forecast_ok, status_masked, masked_i, masked_ii, masked_iii))
  for (i in seq_len(nrow(checks))) gs_say("check: %s: %s", checks$item[i], format(checks$value[i], scientific = TRUE))
  agree <- worst <= GS$tol && bad_counts == 0L && v1_diff <= v1_tol
  gs_say("verdict: %s", if (agree) "AGREE" else "DISAGREE")
  gs_say("tables written under %s", out)
  invisible(if (agree) 0L else 1L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_gap_start_share_Ver2.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_gap_start_share.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(g2_main(argv), error = function(e) e)
    if (inherits(st, "error")) {
      guard <- inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))
      message("kn_l2d_gap_start_share_Ver2: ", if (guard) "GUARD REFUSAL: " else "", conditionMessage(st))
      quit(status = if (guard) 97L else 1L)
    }
    quit(status = st)
  }
})
