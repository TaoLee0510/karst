# kn_ua_s1_units.R -- the unit step of line UA, step 1.2s part A: one record per data set, one task per about 100 data sets (design/D_UA_STAGE1_r4.md 1.2, 2, 3, 5.2, 8.1). A new file.
# The forecasts are measured by ka4u_units_of() of the audited R/kn_l2d_a4_units_lib_Ver2.R; K, N and T are measured again from their stored records and must equal the stored unit record (1e-12).
# K_h and C_M are computed for the data sets of the gap experiment on the old bases. The step prints row ids and checks only: never a value of K_h or a score.
#   Rscript R/kn_ua_s1_units.R TABLE TASK
#   Rscript R/kn_ua_s1_units.R --code-hash
# Environment: KN_UA_S1_OUT (the label folder, the only write root), KN_UA_S1_TAG (u followed by digits), KN_SUPERSEDE refused. Exit codes as R/kn_ua_s1_task.R.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_ua_s1_lib.R", "kn_ua_s1_io.R")) source(file.path(KN_STUDY, "R", f))
kus_check_gap(KN_STUDY, kus_deps("units"), KUS$gap_list, KUS$gap_list_sha256)
for (f in setdiff(kus_deps("units"), c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_l1e_fc_lib.R"))) source(file.path(KN_STUDY, f))

args <- commandArgs(trailingOnly = TRUE)
code_hash <- kus_hash_files(KN_STUDY, kus_code_files("units"))
if (identical(args, "--code-hash")) { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
if (length(args) != 2L) stop("usage: kn_ua_s1_units.R TABLE TASK | --code-hash", call. = FALSE)
task_no <- suppressWarnings(as.integer(args[[2L]]))
if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
root <- sub("/+$", "", Sys.getenv("KN_UA_S1_OUT", ""))
if (!nzchar(root) || !startsWith(root, file.path(KN_STUDY, "results_hpc", "ua", "")) || !kus_label_ok(basename(root)))
  stop("KN_UA_S1_OUT must lie below <study>/results_hpc/ua/ and end in a label ua_s1_<date>", call. = FALSE)
tag <- Sys.getenv("KN_UA_S1_TAG", "")
if (!grepl("^u[0-9]+$", tag)) stop("KN_UA_S1_TAG must be u followed by digits", call. = FALSE)
table_file <- kl2g_abs(args[[1L]], KN_STUDY)

# The K_h rows of one data set: maps K, fill (K's map with the gap experiment's fill) and N on every scored horizon of the target record.
kh_rows <- function(target, th, K, N, parent) {
  if (is.null(K$map)) return(NULL)
  f <- stats::setNames(as.numeric(target$ref_set$fitness), as.character(target$ref_set$karyotype))
  maps <- list(K = K$map, fill = if (length(parent)) kl2g_kfill_map(K$map, parent) else NULL, N = N$map)
  hz <- names(th$scored)[th$scored]
  do.call(rbind, lapply(hz, function(h) {
    x <- th$target$horizons[[h]]
    do.call(rbind, lapply(names(maps), function(n) {
      if (is.null(maps[[n]])) return(NULL)
      z <- kus_kh_map(maps[[n]], x$truth_on_U, x$truth_cells, f, as.numeric(h))
      data.frame(horizon = as.numeric(h), map = n, n_S = z$n_S, C = z$C, Kh = z$Kh, Kh_eq = z$Kh_eq, n_nofinite = z$n_nofinite, stringsAsFactors = FALSE)
    }))
  }))
}

one <- function(row, fc_hash) {
  d <- row$dataset_id
  if (row$kind != "units" || row$purpose != KUS$purpose_units || row$row_id != kus_units_row_id(d)) kus_defect(paste("not a units row of UA stage 1:", row$row_id))
  out <- kus_units_file(root, tag, row$rate_id, d)

  su <- kus_stored_unit(KN_STUDY, row$unit_root, row$rate_id, row$unit_row_id, row$unit_sha)
  stm <- su$arm$members
  tg <- kus_read_target(KN_STUDY, row$target_root, row$rate_id, d)
  th <- if (is.null(tg$target)) NULL else ke4_target_horizons(tg$target)
  scored <- if (is.null(th)) stats::setNames(rep(NA, 3L), as.character(KE4$horizons)) else th$scored
  pilot <- row$pilot_set != "none"; edge <- row$edge != "none"
  roles <- c("K", if (row$n_done == "yes") "N", if (edge && row$t_done == "yes") "T")
  src <- kl2g_read_sources(row, roles, KN_STUDY)
  ds <- kl2g_read_counts(row$data_root, KN_STUDY, row$generator, d)
  for (r in names(src)) if (!identical(src[[r]]$data_sha, ds$sha)) kus_defect(sprintf("%s: the data set is not the one that record %s was made from", row$row_id, r))
  inputs <- c(stored_units = row$unit_sha, target = tg$sha, vapply(src, function(z) z$sha, ""))
  units_of <- function(rec) ka4u_units_of(rec, tg$target, scored, tg$no_target)

  members <- list(); state <- list(); worst <- numeric(0)
  add <- function(m, u, share, completed, status, message) {
    u$member <- m; u$start_share <- share
    members[[m]] <<- u
    state[[m]] <<- data.frame(member = m, completed = completed, run_status = status, message = message, stringsAsFactors = FALSE)
  }
  blank <- function(m) { u <- ka4u_units_blank(unname(scored), "missing"); add(m, u, NA_real_, FALSE, NA_character_, "") }
  for (r in c("K", "N", if (edge) "T")) {
    if (!(r %in% names(src))) { blank(r); next }
    u <- units_of(src[[r]]$rec)
    stored <- stm[stm$member == c(K = "K0", T = "T", N = "N")[[r]], , drop = FALSE]
    worst[[r]] <- kus_compare_stored(u, stored, paste(d, r))
    add(r, u, as.numeric(src[[r]]$rec$start_share %||% NA_real_), TRUE, src[[r]]$rec$run_status %||% NA_character_, src[[r]]$rec$message %||% "")
  }
  builds <- Filter(Negate(is.null), lapply(src, function(z) z$rec$engine$build$build_id))
  if (length(unique(unlist(builds))) > 1L) kus_defect(paste(d, ": the stored records are of two engine builds"))
  kbuild <- if (length(builds)) builds[[1L]] else NULL
  for (m in c(if (pilot) c("Ng0", "Nmapg0"), if (edge) "Kedge")) {
    x <- kus_read_completed(kus_fc_file(root, m, row$rate_id, d))
    if (is.null(x)) { blank(m); next }
    kus_verify_new(x$rec, row, m, kbuild, fc_hash, basename(kus_fc_file(root, m, row$rate_id, d)))
    inputs[[m]] <- x$sha
    r2 <- x$rec; r2$variant <- "none"
    add(m, units_of(r2), as.numeric(x$rec$start_share), TRUE, x$rec$run_status, x$rec$message)
  }
  members <- do.call(rbind, members); rownames(members) <- NULL
  state <- do.call(rbind, state); rownames(state) <- NULL
  tv <- if ("truth_valid" %in% names(stm)) { k0 <- stm[stm$member == "K0", ]; stats::setNames(as.logical(k0$truth_valid), as.character(k0$horizon)) } else NULL

  K <- src$K$rec; N <- if ("N" %in% names(src)) src$N$rec else NULL
  parent <- kl2g_parent(ds$counts)
  g0 <- if (!is.null(K$map) && length(parent)) kl2g_fill(K$map, parent) else NA_real_
  f0 <- if (!is.null(N) && !is.null(N$map)) kus_f0(N$map) else NA_real_
  n_k_map <- if (is.null(K$map)) NA_integer_ else nrow(K$map)
  nonv <- NA_integer_
  if (!is.null(K$map) && !is.null(tg$target)) {
    m <- match(as.character(K$map$k), as.character(tg$target$ref_set$karyotype))
    if (anyNA(m)) kus_defect(paste(d, ": a karyotype of K's map is not in the reference set of the target record"))
    nonv <- sum(tg$target$ref_set$viable[m] %in% FALSE)
  }
  kh <- if (row$kh == "yes" && !is.null(tg$target) && !is.null(N)) kh_rows(tg$target, th, K, N, parent) else NULL

  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = code_hash, row_md5 = row_md5, stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = row$kind, purpose = row$purpose, memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]],
                             R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  rec <- list(format = KUS$format_units, dataset_id = d, rate_id = row$rate_id, main_set = if (is.na(row$main_set)) row$group else row$main_set, pilot_set = row$pilot_set, edge = row$edge, kh_set = row$kh,
              group = row$group, level = row$level, event = row$event, seeds = row$seeds, generator = row$generator, base_seed = row$base_seed, condition_id = row$condition_id, design_id = row$design_id,
              members = members, state = state, truth_valid = tv, g0 = g0, f0 = f0, n_k_map = n_k_map, n_k_nonviable = nonv, kh = kh, max_diff_stored = worst, inputs = inputs, code_hash = code_hash)
  kn_run2_atomic_rds(rec, out)
  secs <- proc.time()[["elapsed"]] - t0
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()), result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: ok\n", row$row_id))
  invisible(0L)
}

main <- function() {
  tab <- kl2g_read_table(table_file)
  rows <- tab[tab$task == task_no, , drop = FALSE]
  if (!nrow(rows)) kus_defect(sprintf("task %d has no development row in %s", task_no, basename(table_file)))
  fc_hash <- kus_hash_files(KN_STUDY, kus_code_files("fc"))
  for (i in seq_len(nrow(rows))) one(as.list(rows[i, ]), fc_hash)
  cat(sprintf("task %d: %d data set(s) done; code hash %s\n", task_no, nrow(rows), code_hash))
  invisible(0L)
}

r <- tryCatch({ kl2g_guard(KN_STUDY); kn_split_guard_start(); kus_guard_on(); main() }, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_ua_s1_units: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
