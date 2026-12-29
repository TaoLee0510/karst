# kn_l2d_gap_units_Ver2.R -- Ver2 of R/kn_l2d_gap_units.R (which stays). Differs: every new forecast record is verified when it is read (audit M1: kl2gc_verify_new of R/kn_l2d_gap_check_lib.R: rate,
# engine settings, replicates, test_override, seeds, engine build of the stored K record, code_hash of the forecast step, row, member, data set, sources); the code hash is that of kl2gc_code_files("units").
#
# The unit step of plan L2d-GAP: one record per data set. The four new forecasts are measured by ka4u_units_of() of the audited R/kn_l2d_a4_units_lib_Ver2.R (sourced unchanged);
# K, T and N are measured again from their stored records and must equal the stored unit record (1e-12; a difference is a defect). The target record is the one of the stored units.
#   Rscript R/kn_l2d_gap_units_Ver2.R TABLE TASK
#   Rscript R/kn_l2d_gap_units_Ver2.R --code-hash
# Environment: KN_L2D_GAP_OUT (the label folder, the only write root), KN_L2D_GAP_TAG (u followed by digits), KN_SUPERSEDE refused. Exit codes as R/kn_l2d_gap_task.R.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R", "kn_l2d_gap_check_lib.R"))
  source(file.path(KN_STUDY, "R", f))
args <- commandArgs(trailingOnly = TRUE)
code_hash <- kl2gc_hash_files(KN_STUDY, kl2gc_code_files("units"))
if (identical(args, "--code-hash")) { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
if (length(args) != 2L) stop("usage: kn_l2d_gap_units_Ver2.R TABLE TASK | --code-hash", call. = FALSE)
task_no <- suppressWarnings(as.integer(args[[2L]]))
if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
root <- sub("/+$", "", Sys.getenv("KN_L2D_GAP_OUT", ""))
if (!nzchar(root) || !startsWith(root, file.path(KN_STUDY, "results_hpc", "l2d", "")) || !kl2g_label_ok(basename(root)))
  stop("KN_L2D_GAP_OUT must lie below <study>/results_hpc/l2d/ and end in a label l2d_gap_<date>", call. = FALSE)
tag <- Sys.getenv("KN_L2D_GAP_TAG", "")
if (!grepl("^u[0-9]+$", tag)) stop("KN_L2D_GAP_TAG must be u followed by digits", call. = FALSE)
table_file <- kl2g_abs(args[[1L]], KN_STUDY)

# copied from ka4u_read_target of R/kn_l2d_a4_units_own_Ver2.R: the target record of a data set, or the recorded reason why it has none
read_target <- function(target_root, rate_id, dataset_id) {
  kn_run2_assert_guard()
  r <- kl2g_abs(target_root, KN_STUDY); row <- list(rate_id = rate_id, dataset_id = dataset_id)
  f <- ke4_target_file(r, row); ref_file <- ke4_true_ref_file(r, row)
  if (file.exists(f)) return(list(target = readRDS(f), no_target = NULL, sha = kn_run2_sha256(f)))
  if (!(file.exists(ref_file) && file.exists(paste0(ref_file, ".run.tsv")))) kl2g_missing(paste0("the target record is missing and the true-landscape run has not completed: ", f))
  rr <- kn_run2_read_record(paste0(ref_file, ".run.tsv"))
  if (identical(kn_run2_record_value(rr, "status"), "ok")) kl2g_defect(paste0("the true-landscape run completed ok but its target record is missing: ", f))
  list(target = NULL, no_target = paste("no target record:", kn_run2_record_value(rr, "message")), sha = paste0("none; reference ", kn_run2_sha256(ref_file)))
}

# K, T, N scored again against the stored unit record: every unit value, the status and the scored flag (1e-12). Returns the largest absolute difference.
compare_stored <- function(ours, stored, label) {
  if (!identical(as.numeric(ours$horizon), as.numeric(stored$horizon))) kl2g_defect(paste(label, "the horizons differ from the stored unit record"))
  if (!identical(as.character(ours$status), as.character(stored$status)) || !identical(as.logical(ours$scored), as.logical(stored$scored))) kl2g_defect(paste(label, "status or scored differ from the stored unit record"))
  worst <- 0
  for (cn in c(KE4$unit_values, "truth_out_share")) {
    a <- as.numeric(ours[[cn]]); b <- as.numeric(stored[[cn]])
    if (!identical(is.na(a), is.na(b))) kl2g_defect(paste(label, cn, "is NA on one side only"))
    k <- !is.na(a) & a != b
    if (any(k)) worst <- max(worst, abs(a[k] - b[k]))
    if (any(abs(a[k] - b[k]) > 1e-12)) kl2g_defect(sprintf("%s %s differs from the stored unit record by %s", label, cn, format(max(abs(a[k] - b[k])), digits = 6)))
  }
  worst
}

main <- function() {
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) kl2g_defect(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  if (row$kind != "units" || row$purpose != KL2G$purpose_units || row$row_id != kl2g_units_row_id(row$dataset_id)) kl2g_defect(paste("not a units row of L2d-gap:", row$row_id))
  d <- row$dataset_id
  out <- file.path(root, paste0("units_", tag), row$rate_id, paste0(row$row_id, ".rds"))

  # the stored unit record (unchanged since the table was built)
  sf <- file.path(KN_STUDY, row$unit_root, paste0("a4_units_", KL2G$src$units_tag), row$rate_id, paste0(row$unit_row_id, ".rds"))
  if (!file.exists(sf)) kl2g_missing(paste("the stored unit record is missing:", sf))
  if (!identical(kn_run2_sha256(sf), row$unit_sha)) kl2g_defect(paste("the stored unit record differs from the one the table was built from:", basename(sf)))
  st <- Filter(function(z) identical(as.character(z$arm), KL2G$arm), readRDS(sf)$records)[[1L]]
  stm <- st$members

  tg <- read_target(row$target_root, row$rate_id, d)
  th <- if (is.null(tg$target)) NULL else ke4_target_horizons(tg$target)
  scored <- if (is.null(th)) stats::setNames(rep(NA, 3L), as.character(KE4$horizons)) else th$scored
  src <- kl2g_read_sources(row, c("K", "T", "N"), KN_STUDY)
  inputs <- c(stored_units = row$unit_sha, target = tg$sha, vapply(src, function(z) z$sha, ""))
  units_of <- function(rec) ka4u_units_of(rec, tg$target, scored, tg$no_target)
  kbuild <- src$K$rec$engine$build$build_id
  fc_hash <- kl2gc_fc_hash(KN_STUDY)

  rows <- list(); state <- list(); worst <- c(K = 0, T = 0, N = 0)
  for (r in c("K", "T", "N")) {
    u <- units_of(src[[r]]$rec)
    stored <- stm[stm$member == c(K = "K0", T = "T", N = "N")[[r]], , drop = FALSE]
    worst[[r]] <- compare_stored(u, stored, paste(d, r))
    u$member <- r; u$start_share <- as.numeric(src[[r]]$rec$start_share %||% NA_real_)
    rows[[r]] <- u
    state[[r]] <- data.frame(member = r, completed = TRUE, run_status = src[[r]]$rec$run_status %||% NA_character_, message = src[[r]]$rec$message %||% "", stringsAsFactors = FALSE)
  }
  for (m in KL2G$members) {
    f <- kn_run2_out_file(root, list(kind = "forecast", method = m, rate_id = row$rate_id, row_id = kl2g_row_id(d, m)))
    done <- file.exists(f) && file.exists(paste0(f, ".run.tsv"))
    if (done) {
      run <- kn_run2_read_record(paste0(f, ".run.tsv")); sha <- kn_run2_sha256(f)
      if (!identical(sha, kn_run2_record_value(run, "result_sha256"))) kl2g_defect(paste("the record differs from its run record:", basename(f)))
      rec <- readRDS(f)
      kl2gc_verify_new(rec, row, m, kbuild, fc_hash, basename(f))
      inputs[[m]] <- sha
      r2 <- rec; r2$variant <- "none"
      u <- units_of(r2)
      u$start_share <- as.numeric(rec$start_share)
      state[[m]] <- data.frame(member = m, completed = TRUE, run_status = rec$run_status, message = rec$message, stringsAsFactors = FALSE)
    } else {
      u <- ka4u_units_blank(unname(scored), "missing"); u$start_share <- NA_real_
      state[[m]] <- data.frame(member = m, completed = FALSE, run_status = NA_character_, message = "", stringsAsFactors = FALSE)
    }
    u$member <- m
    rows[[m]] <- u
  }
  members <- do.call(rbind, rows); rownames(members) <- NULL
  state <- do.call(rbind, state); rownames(state) <- NULL
  # truth validity: the coupled studies' units hold it (stored); on the own landscapes the scorer reads it from package E's cells file
  tv <- if ("truth_valid" %in% names(stm)) { k0 <- stm[stm$member == "K0", ]; stats::setNames(as.logical(k0$truth_valid), as.character(k0$horizon)) } else NULL

  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = code_hash, row_md5 = row_md5, stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = row$kind, purpose = row$purpose, memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]],
                             R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  rec <- list(format = KL2G$format_units, dataset_id = d, rate_id = row$rate_id, main_set = row$main_set, group = row$group, level = row$level, event = row$event, seeds = row$seeds, generator = row$generator,
              base_seed = row$base_seed, condition_id = row$condition_id, design_id = row$design_id, members = members, state = state, truth_valid = tv, max_diff_stored = worst, inputs = inputs, code_hash = code_hash)
  kn_run2_atomic_rds(rec, out)
  secs <- proc.time()[["elapsed"]] - t0
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()), result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: ok in %.1f s\n", row$row_id, secs))
  invisible(0L)
}

r <- tryCatch({ kl2g_guard(KN_STUDY); kn_split_guard_start(); main() }, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
  message("kn_l2d_gap_units_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
