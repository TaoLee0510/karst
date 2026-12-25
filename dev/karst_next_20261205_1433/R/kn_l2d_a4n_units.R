# kn_l2d_a4n_units.R -- the unit step of the ten new base seeds (line L2d, Amendment 4, step 3.1, part b): the units table and one task per data set, both arms.
# A new file. The audited R/kn_l2d_a4c_units_Ver2.R (sha256 cfc02c5a5855a4319b9e6efbf1367b1cacaa26ec07d331674c0c82aab5215860) is sourced UNCHANGED (its readers, its units table and the row runner; the unit record is the same) with
# R/kn_l2d_a4n_units_settings.R in the place of its settings. Changed here: the code files of the code hash; the two folders (one label, no stage C folder); ka4u_make_tasks (repeatable after a run that died) and ka4u_units_main, copied from that file (changed lines `L2D-A4n change`).
#   Rscript R/kn_l2d_a4n_units.R make-tasks --l2d-root DIR | TABLE TASK | --code-hash
# Environment of a task: KN_L2D_A4_OUT = <study>/results_hpc/l2d/l2d_a4new_<date>, KN_L2D_A4_UNITS_TAG, KN_L2D_A4_PROTOCOL (relative to the label folder), KN_CODE_HASH, KN_SUPERSEDE (refused).
.kn_a4n_units_run <- local({ this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L]); !is.na(this) && identical(basename(this), "kn_l2d_a4n_units.R") })
if (.kn_a4n_units_run) {   # set up before the definitions below, so that they stand after the sourced file's
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
  suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R"))
    source(file.path(Sys.getenv("KN_STUDY"), "R", f))
}
if (!exists("kl2c_units_table", mode = "function")) {
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4_units_lib_Ver2.R"))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_units_Ver2.R"))
}
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_units_settings.R"))

ka4u_code_files <- function(mode = "units") {   # L2D-A4n change
  if (mode != "units") stop("unknown mode ", mode)
  c("R/kn_l2d_a4n_units.R", "R/kn_l2d_a4n_units_settings.R", "R/kn_l2d_a4n_settings.R", "R/kn_l2d_a4c_units_Ver2.R", "R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l1e_fc_lib.R", "R/kn_run2_lib.R",
    "R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_e2_lib.R", "R/kn_split_guard.R", "R/kn_guard.R", "R/kn_boot_guard.R")
}
# The one folder of a run. `stagec` is a path that does not exist: seeds "new" reads nothing from it (the units table's column seeds says "new", checked row by row).
kl2c_roots <- function(study, root) {   # L2D-A4n change
  base <- file.path(kl1f_norm(study), "results_hpc", "l2d")
  if (!nzchar(root) || !startsWith(kl1f_norm(root), paste0(base, "/")) || !ka4u_label_ok(basename(sub("/+$", "", root)), KL2A4CU$label_re) || any(strsplit(root, "/", fixed = TRUE)[[1L]] == ".."))
    ka4u_fail(paste("the label folder must lie below <study>/results_hpc/l2d/ and end in a label", KL2A4CU$label_word))
  list(root = root, stagec = file.path(base, KL2A4CU$data_label))
}
# the units table and its manifest (copied from R/kn_l2d_a4c_units_Ver2.R; changed lines `L2D-A4n change`)
ka4u_make_tasks <- function(root, stagec) {
  if (!(KL2A4CU$seeds %in% KL2A4CU$seeds_allowed)) ka4u_fail(sprintf("refused: seeds %s is not allowed by the settings of this stage", KL2A4CU$seeds))
  tabs <- file.path(root, "tables")
  out <- file.path(tabs, KL2A4CU$units_table); mf <- file.path(tabs, KL2A4CU$units_manifest)
  if (file.exists(mf)) ka4u_fail("refused: the units table and its manifest exist already (never overwritten)")   # L2D-A4n change: the manifest is written last; a run that died is run again
  sroot <- if (KL2A4CU$seeds == "old") stagec else root
  src <- file.path(sroot, "tables", KL2A4CU$source_table); sm <- file.path(sroot, "tables", KL2A4CU$source_manifest)
  if (!file.exists(src) || !file.exists(sm)) ka4u_fail(paste("the source table or its manifest is missing:", src))
  m <- ka4u_read_plain(sm)
  k <- which(m$role == "output" & basename(m$file) == KL2A4CU$source_table)
  if (length(k) != 1L) ka4u_fail(sprintf("%s is not one output of %s", KL2A4CU$source_table, KL2A4CU$source_manifest))
  src_sha <- kn_run2_sha256(src)
  if (!identical(src_sha, m$sha256[k])) ka4u_fail(sprintf("%s differs from its manifest", KL2A4CU$source_table))
  u <- kl2c_units_table(ka4u_read_task_table(src))
  # L2D-A4n change (begin): a table left by a run that died is kept only if it is byte for byte the same
  if (!file.exists(out)) kn_run2_write_tsv(u, out) else {
    again <- paste0(out, ".again"); on.exit(unlink(again))
    kn_run2_write_tsv(u, again)
    if (!identical(kn_run2_sha256(again), kn_run2_sha256(out))) ka4u_fail("refused: the units table exists and differs from what this run would write")
  }
  # L2D-A4n change (end)
  rel <- function(f) file.path("results_hpc", "l2d", basename(sroot), "tables", basename(f))
  man <- data.frame(role = c("output", "input", "input", "provisional", "tasks"), file = c(file.path("tables", basename(out)), rel(src), rel(sm), "no", as.character(nrow(u))),
                    sha256 = c(kn_run2_sha256(out), src_sha, kn_run2_sha256(sm), "NA", "NA"), stringsAsFactors = FALSE)   # `tasks`: the number of task rows, so that no script parses the table
  kn_run2_write_tsv(man, mf)
  cat(sprintf("units table %s: %d data sets, %d of the hinge twin, %d base seeds, %d (data set, arm) rows; source %s sha256 %s\n",
              basename(out), nrow(u), sum(u$twin == "yes"), length(unique(u$base_seed)), sum(lengths(strsplit(u$arms, ";", fixed = TRUE))), KL2A4CU$source_table, src_sha))
  invisible(u)
}
# the main function (copied from R/kn_l2d_a4c_units_Ver2.R; only the script name in the usage line is changed)
ka4u_units_main <- function(argv = commandArgs(trailingOnly = TRUE)) {
  study <- Sys.getenv("KN_STUDY")
  if (identical(argv, "--code-hash")) { cat(ka4u_code_hash(study, "units"), "\n", sep = ""); return(invisible(0L)) }
  if (nzchar(Sys.getenv("KN_SUPERSEDE")) || any(argv %in% c("--supersede", "--force"))) ka4u_fail("refused: KN_SUPERSEDE / --supersede is not an option here: a label is never overwritten")
  make <- length(argv) == 3L && identical(argv[1:2], c("make-tasks", "--l2d-root"))
  if (!make && length(argv) != 2L) ka4u_fail("usage: kn_l2d_a4n_units.R make-tasks --l2d-root DIR | TABLE TASK | --code-hash")   # L2D-A4c fix1   # L2D-A4n change
  abs_of <- function(p) if (grepl("^/", p)) p else file.path(study, p)
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  kn_split_guard_start()                                                     # the LAST setup step
  if (!isTRUE(kn_split_guard_active())) ka4u_fail("the split guard is not active after the setup")
  if (make) {
    at <- kl2c_roots(study, abs_of(argv[3L]))   # L2D-A4c change (begin)
    ka4u_make_tasks(at$root, at$stagec)   # L2D-A4c change (end)
    return(invisible(0L))
  }
  table_file <- abs_of(argv[1L])
  task_no <- suppressWarnings(as.integer(argv[2L]))
  if (is.na(task_no)) ka4u_fail("TASK must be an integer")
  at <- kl2c_roots(study, Sys.getenv("KN_L2D_A4_OUT", ""))   # L2D-A4c change
  root <- at$root   # L2D-A4c change
  tag <- Sys.getenv("KN_L2D_A4_UNITS_TAG", "")
  if (!ka4u_tag_ok(tag)) ka4u_fail("KN_L2D_A4_UNITS_TAG must be set to u followed by digits")
  prot <- Sys.getenv("KN_L2D_A4_PROTOCOL", "")
  if (!grepl("^protocol_sha256_a4u_u[0-9]+\\.txt$", prot)) ka4u_fail("KN_L2D_A4_PROTOCOL must name protocol_sha256_a4u_<tag>.txt")
  n_prot <- ka4u_protocol_check(file.path(root, prot), study, "units")
  code_hash <- ka4u_code_hash(study, "units")
  want <- Sys.getenv("KN_CODE_HASH", "")
  if (nzchar(want) && !identical(want, code_hash)) ka4u_fail(sprintf("the task's code hash %s differs from the array's %s", code_hash, want))
  tab <- ka4u_read_task_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) ka4u_fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  kl2c_run_row(row, root, at$stagec, tag, code_hash, n_prot, basename(table_file), task_no)   # L2D-A4c change
}

if (.kn_a4n_units_run) {
  local({
    st <- tryCatch(ka4u_units_main(), error = function(e) e)                           # (3) the split guard starts inside, as the last setup step
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_a4n_units: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  })
}
