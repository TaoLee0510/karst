# kn_ua_det_compare.R -- the comparison of the second implementation of DET (R/kn_ua_det_check2.R, step 2A.2D) with the stored DET records of line UA (design/D_UA_STAGE2A_r3.md 5.2). For the
# first data set of each of the four timing groups in the order of "UA|timing40|<dataset_id>", maps K0 and K0m, on the same nodes, values, start and rate: per data set, map and day the largest
# difference of a share and of the lost mass, and whether 1e-10 holds. needs_truth = FALSE: it reads the bundles, the DET records and two tables of the label, no population and no target.
# It does not write the gate file (log/gate_ua_s2a_det2.txt is the main session's). A new file.
#
#   Rscript R/kn_ua_det_compare.R --root ROOT      ROOT = <study>/results_hpc/ua/ua_s2a_<date>; writes ROOT/det_checks/second/ua_det2.tsv, once
# Exit codes: 0 done (whatever the table says), 1 a defect or a refusal, 3 an input is missing, 5 a guard refused a read.

KUB_DET2 <- list(needs_truth = FALSE, tol = 1e-10, steps = c(110, 260, 700), maps = c(K0 = "mean_g0", K0m = "mean_model"),
                 # the list of step 2A.2D, under which the second implementation was written
                 list = "results_local/ua/code/code_set_ua_s2a_D.txt", list_sha256 = "4b624b2c116e61b6898539fa4c62bb2750c2d4ab3e0b8cfabd28c730e170b8fa")

# The first data set of each timing group by the hash of the timing draw. `timing`: the table ua_s2a_timing40.
kub_det2_pick <- function(timing) {
  h <- kub_det2_hash(timing$dataset_id)
  if (!identical(h, as.character(timing$hash))) kua2_defect("the hashes of the timing table are not the ones of its data sets")
  if (!setequal(timing$ua_group, KUB$groups)) kua2_defect("the timing table does not hold the four groups")
  x <- timing[order(h, method = "radix"), , drop = FALSE]
  x <- x[!duplicated(x$ua_group), , drop = FALSE]
  x[match(KUB$groups, x$ua_group), c("dataset_id", "ua_group"), drop = FALSE]
}
kub_det2_hash <- function(id) vapply(id, function(d) digest::digest(enc2utf8(paste0(KUB$timing_key, d)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)

# One stored DET record against the second implementation: one row per day.
kub_det2_one <- function(bundle, rec, level, label) {
  days <- KUB_DET2$steps / 10
  out <- data.frame(day = days, n_nodes = NA_integer_, max_share_diff = NA_real_, lost_diff = NA_real_, holds = NA_character_, note = "", stringsAsFactors = FALSE)
  if (is.null(rec$map)) { out$note <- paste("the record holds no map:", rec$message); return(out) }
  map <- kua2_rd_map(bundle, level)
  if (!identical(as.character(rec$map$k), as.character(map$k)) || !identical(as.numeric(rec$map$mean), as.numeric(map$mean))) kua2_defect(paste(label, ": the map of the DET record is not the one of the bundle"))
  nodes <- as.character(map$k)
  start <- unname(kn_e2_on(bundle$parent, nodes))
  if (!(sum(start) > 0)) { out$note <- "no start cell on the map"; return(out) }
  z <- kua_det2(nodes, as.numeric(map$mean), start, rec$beta_forecast, steps = KUB_DET2$steps)
  out$n_nodes <- length(nodes)
  for (i in seq_along(days)) {
    h <- as.character(days[i])
    q <- rec$q[[h]]; own <- z$shares[, i]
    if (is.null(q) || !all(is.finite(own))) {
      agree <- is.null(q) && !any(is.finite(own))
      out$holds[i] <- if (agree) "yes" else "no"
      out$note[i] <- if (agree) "no cell is left in both" else "cells are left in one implementation only"
      next
    }
    if (length(setdiff(names(q), nodes))) kua2_defect(paste(label, ": the DET record holds a karyotype that is not a node"))
    out$max_share_diff[i] <- max(abs(unname(kn_e2_on(q, nodes)) - unname(own)))
    out$lost_diff[i] <- abs(unname(rec$extra$lost[h]) - unname(z$lost_mass[i]))
    out$holds[i] <- if (isTRUE(out$max_share_diff[i] <= KUB_DET2$tol && out$lost_diff[i] <= KUB_DET2$tol)) "yes" else "no"
  }
  out
}

kub_det2_compare <- function(study, root) {
  root <- kub_root(study, root)
  out <- file.path(root, "det_checks", "second", "ua_det2.tsv")
  kua2_assert_out(out, root)
  if (file.exists(out)) kua2_defect("refused: the comparison is written once; det_checks/second/ua_det2.tsv exists in this label")
  kub_manifest(root)
  pick <- kub_det2_pick(kub_man_table(root, "ua_s2a_timing40.tsv"))
  v2 <- kub_man_table(root, "tasks_ua_s2a_v2.tsv")
  files <- do.call(rbind, lapply(seq_len(nrow(pick)), function(i) {
    t <- v2[v2$dataset_id == pick$dataset_id[i], , drop = FALSE]
    if (nrow(t) != 1L) kua2_defect("a timing data set is not in the V2 table")
    data.frame(dataset_id = pick$dataset_id[i], ua_group = pick$ua_group[i], arm = names(KUB_DET2$maps), level = unname(KUB_DET2$maps), k_sha = t$k_sha,
               bundle = kua2_bundle_file(root, t$rate_id, t$dataset_id), det = vapply(names(KUB_DET2$maps), function(a) kua2_fc_file(root, a, "det", t$rate_id, t$dataset_id), ""),
               stringsAsFactors = FALSE)
  }))
  need <- c(files$bundle, files$det)
  gone <- need[!(file.exists(need) & file.exists(paste0(need, ".run.tsv")))]
  if (length(gone)) kua2_missing(sprintf("refused before any record is read: %d records are absent (first: %s)", length(gone), gone[1L]))
  fit_hash <- kub_fit_hash(study); fc_hash <- kub_fc_hash(study)
  libs <- character(0)
  rows <- lapply(seq_len(nrow(files)), function(i) {
    f <- files[i, ]; label <- paste(f$dataset_id, f$arm)
    B <- kua2_read_done(f$bundle)$rec
    if (!identical(B$format, KUA2$format_bundle) || !identical(as.character(B$dataset_id), as.character(f$dataset_id))) kua2_defect("a bundle is not the one of its place")
    if (!identical(B$code_hash, fit_hash)) kua2_defect(paste("a bundle was made with another code version:", f$dataset_id))
    if (!identical(as.character(B$sources$sha256[B$sources$role == "K0"]), as.character(f$k_sha))) kua2_defect(paste("a bundle was made from another K0 record than the table names:", f$dataset_id))
    x <- kua2_read_done(f$det)$rec
    if (!identical(x$format, KUA2$format_fc) || !identical(as.character(x$dataset_id), as.character(f$dataset_id)) || !identical(x$ua_arm, f$arm) || !identical(x$ua_engine, "det"))
      kua2_defect(paste("a DET record is not the one of its place:", label))
    if (!identical(x$code_hash, fc_hash)) kua2_defect(paste("a DET record was made with another code version:", label))
    if (!identical(as.character(x$sources$sha256[x$sources$role == "bundle"]), kn_run2_sha256(f$bundle))) kua2_defect(paste("a DET record was made from another bundle:", label))
    lib <- if (is.null(x$engine)) NA_character_ else x$engine$build$det_lib_sha256
    libs <<- unique(c(libs, lib[!is.na(lib)]))
    cbind(f[c("dataset_id", "ua_group", "arm", "level")], kub_det2_one(B, x, f$level, label), det_lib_sha256 = lib, stringsAsFactors = FALSE)
  })
  if (length(libs) > 1L) kua2_defect("the DET records were made with more than one DET library")
  tab <- do.call(rbind, rows); rownames(tab) <- NULL
  tab$tol <- KUB_DET2$tol
  tab$code_hash <- kub_code_hash(study, "det2")
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  kn_run2_write_tsv(tab, out)
  cat(sprintf("comparison of %d records: %d rows hold, %d do not, %d without a value; DET library %s; %s\n", nrow(files), sum(tab$holds %in% "yes"), sum(tab$holds %in% "no"),
              sum(is.na(tab$holds)), if (length(libs)) libs else "none", out))
  invisible(tab)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_det_compare.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_s2a_b_lib_Ver2.R"))
  kub_load(KN_STUDY)
  kub_check_list(KN_STUDY, "R/kn_ua_det_check2.R", KUB_DET2$list, KUB_DET2$list_sha256)
  sys.source(file.path(KN_STUDY, "R", "kn_ua_det_check2.R"), globalenv())
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L || args[[1L]] != "--root") stop("usage: kn_ua_det_compare.R --root ROOT", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  r <- tryCatch({
    root <- kub_root(KN_STUDY, args[[2L]])
    kub_guard_on(KN_STUDY)
    kub_det2_compare(KN_STUDY, root)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_det_compare: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
