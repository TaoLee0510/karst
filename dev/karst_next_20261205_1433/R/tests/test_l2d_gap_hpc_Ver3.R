# test_l2d_gap_hpc_Ver3.R -- Ver3 of R/tests/test_l2d_gap_hpc.R (the first two versions stay). Differs: it tests the Ver2 production steps of the fix round on one real data set at full engine size, through the
# production wrappers (run by hpc/l2d_gap_test_job_Ver2.sh), in test labels of its own. It runs no score and prints none: results of real data sets are checked for identity and record form only.
#   Rscript R/tests/test_l2d_gap_hpc_Ver3.R prepare --tables DIR --id ID --label L           writes results_hpc/l2d/L/tables: the rows of one data set out of the built tables (DIR), a pilot list of it, the manifest
#   Rscript R/tests/test_l2d_gap_hpc_Ver3.R verify  --label L --id ID                        the records, the unit record and the pilot check of that label
#   Rscript R/tests/test_l2d_gap_hpc_Ver3.R small   --label L --id ID --small-label L2       a small-engine Tstart record beside the full-size ones: the unit step and the pilot check must refuse it
#   Rscript R/tests/test_l2d_gap_hpc_Ver3.R samemade --tables DIR --made DIR2                 the tables the Ver2 builder made are byte for byte those of DIR
# Exit 0 = every test passed.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R",
            "kn_l2d_gap_check_lib.R")) source(file.path(KN_STUDY, "R", f))
args <- commandArgs(trailingOnly = TRUE)
mode <- if (length(args)) args[[1L]] else ""
if (!(mode %in% c("prepare", "verify", "small", "samemade"))) stop("usage: test_l2d_gap_hpc_Ver3.R prepare|verify|small|samemade ...", call. = FALSE)
opt <- function(k) { i <- match(k, args); if (is.na(i) || i == length(args)) stop("missing option ", k, call. = FALSE); args[[i + 1L]] }
kl2g_guard(KN_STUDY)
invisible(kn_split_guard_start())
N_FAIL <- 0L; N_PASS <- 0L
check <- function(name, expr) {
  r <- tryCatch(isTRUE(expr), error = function(e) conditionMessage(e))
  if (isTRUE(r)) { N_PASS <<- N_PASS + 1L; cat("PASS ", name, "\n", sep = "") } else { N_FAIL <<- N_FAIL + 1L; cat("FAIL ", name, if (is.character(r)) paste0(": ", r), "\n", sep = "") }
}
finish <- function() { cat(sprintf("test_l2d_gap_hpc_Ver3 %s: %d passed, %d failed\n", mode, N_PASS, N_FAIL)); quit(status = if (N_FAIL) 1L else 0L) }
sha <- function(f) kn_run2_sha256(f)

# A test label: results_hpc/l2d/l2d_gap_199901DD, never the production label.
label_dir <- function(l) {
  if (!grepl("^l2d_gap_199901[0-9]{2}$", l)) stop("a test label is l2d_gap_199901DD", call. = FALSE)
  file.path(KN_STUDY, "results_hpc", "l2d", l)
}
tabs_of <- function(l) file.path(label_dir(l), "tables")
tab_names <- c(sprintf("tasks_l2d_gap_fc_%s.tsv", c(KL2G$members, names(KL2G$remake))), "tasks_l2d_gap_units.tsv")
# the manifest in the form of the builder: the output files with their sha256 and the row count of every task table
write_manifest <- function(dir) {
  fl <- c(tab_names, "l2d_gap_pilot.tsv")
  m <- rbind(data.frame(role = "output", file = fl, sha256 = vapply(file.path(dir, fl), sha, ""), stringsAsFactors = FALSE),
             data.frame(role = "rows", file = tab_names, sha256 = "1", stringsAsFactors = FALSE))
  kn_run2_write_tsv(m, file.path(dir, "l2d_gap_manifest.tsv"))
}
# a table file of a built folder, checked against its manifest
built <- function(dir, name) {
  m <- kl2g_read_plain(file.path(dir, "l2d_gap_manifest.tsv"))
  k <- which(m$role == "output" & m$file == name)
  if (length(k) != 1L || !identical(sha(file.path(dir, name)), m$sha256[k])) stop(name, " differs from the manifest of ", dir, call. = FALSE)
  kl2g_read_table(file.path(dir, name))
}
one_row <- function(t, id) { r <- t[t$dataset_id == id, , drop = FALSE]; if (nrow(r) != 1L) stop(sprintf("%d rows for %s", nrow(r), id), call. = FALSE); r }
fc_file <- function(l, member, rate_id, id) kn_run2_out_file(label_dir(l), list(kind = "forecast", method = member, rate_id = rate_id, row_id = kl2g_row_id(id, member)))
rscript <- function(script, a, env = character(0)) {
  o <- suppressWarnings(system2("env", c(env, shQuote(file.path(R.home("bin"), "Rscript")), "--vanilla", shQuote(file.path(KN_STUDY, "R", script)), shQuote(a)), stdout = TRUE, stderr = TRUE))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), text = paste(o, collapse = "\n"))
}
write_tables <- function(l, src_of, id) {
  d <- tabs_of(l)
  if (dir.exists(label_dir(l))) stop("the test label exists already: ", l, call. = FALSE)
  dir.create(d, recursive = TRUE)
  for (n in tab_names) kn_run2_write_tsv(src_of(n), file.path(d, n))
  u <- src_of("tasks_l2d_gap_units.tsv")
  kn_run2_write_tsv(data.frame(dataset_id = id, main_set = u$main_set, hash = kl2g_hash(id), remake = "yes", split = "development", stringsAsFactors = FALSE), file.path(d, "l2d_gap_pilot.tsv"))
  write_manifest(d)
}

if (mode == "prepare") {
  src <- sub("/+$", "", kl2g_abs(opt("--tables"), KN_STUDY)); id <- opt("--id"); l <- opt("--label")
  member_row <- function(member, from) {
    r <- one_row(built(src, from), id); r$task <- 1L; r$member <- member; r$row_id <- kl2g_row_id(id, member); r
  }
  src_of <- function(n) {
    if (n == "tasks_l2d_gap_units.tsv") { r <- one_row(built(src, n), id); r$task <- 1L; return(r) }
    member <- sub("^tasks_l2d_gap_fc_(.*)\\.tsv$", "\\1", n)
    # the four members are rows of the built tables; a remake row has the columns of the same data set under its own member name (as the builder's task_table)
    member_row(member, if (member %in% KL2G$members) n else "tasks_l2d_gap_fc_Tstart.tsv")
  }
  write_tables(l, src_of, id)
  r <- one_row(built(tabs_of(l), "tasks_l2d_gap_units.tsv"), id)
  cat(sprintf("%s: tables of %s written under %s\n", id, r$main_set, l))
  quit(status = 0L)
}
if (mode == "samemade") {
  a <- sub("/+$", "", kl2g_abs(opt("--tables"), KN_STUDY)); b <- sub("/+$", "", kl2g_abs(opt("--made"), KN_STUDY))
  fl <- list.files(a)
  fl <- fl[fl != "l2d_gap_manifest.tsv"]
  check("the two folders hold the same files", setequal(fl, setdiff(list.files(b), "l2d_gap_manifest.tsv")) && length(fl) >= 10L)
  for (n in fl) check(paste("the Ver2 builder writes", n, "byte for byte as before"), identical(sha(file.path(a, n)), sha(file.path(b, n))))
  finish()
}

id <- opt("--id"); l <- opt("--label")
tabs <- tabs_of(l)
urow <- as.list(one_row(built(tabs, "tasks_l2d_gap_units.tsv"), id))
src <- kl2g_read_sources(urow, c("K", "T", "N"), KN_STUDY)
kbuild <- src$K$rec$engine$build$build_id
fc_hash <- kl2gc_fc_hash(KN_STUDY)
units_hash <- kl2gc_hash_files(KN_STUDY, kl2gc_code_files("units"))
unit_file <- function(label) file.path(label_dir(label), "units_u1", urow$rate_id, paste0(urow$row_id, ".rds"))

if (mode == "verify") {
  cat(sprintf("## records of %s (%s), label %s\n", id, urow$main_set, l))
  for (m in c(KL2G$members, names(KL2G$remake))) {
    f <- fc_file(l, m, urow$rate_id, id)
    row <- as.list(one_row(built(tabs, sprintf("tasks_l2d_gap_fc_%s.tsv", m)), id))
    check(sprintf("%s: record completed", m), file.exists(f) && file.exists(paste0(f, ".run.tsv")))
    if (!file.exists(f)) next
    x <- readRDS(f)
    p <- kl2gc_new_problems(x, row, m, kbuild, fc_hash)
    check(sprintf("%s: passes the record check of the unit step and pilot check%s", m, if (length(p)) paste(":", paste(p, collapse = ", ")) else ""), !length(p))
    check(sprintf("%s: full engine size, test_override FALSE, engine ran", m), !is.null(x$engine) && identical(x$engine$settings, KE2$abm) && isFALSE(x$engine$test_override))
    cat(sprintf("  %s: status %s; %.0f s\n", m, x$run_status, x$seconds))
    if (m %in% names(KL2G$remake)) check(sprintf("%s: replicates, q, x0, status identical to the stored record", m), length(x$extra$remake) == 4L && all(unlist(x$extra$remake)))
  }
  cat("## the unit record\n")
  uf <- unit_file(l)
  check("the unit record exists", file.exists(uf) && file.exists(paste0(uf, ".run.tsv")))
  u <- readRDS(uf)
  check("its code hash is that of the Ver2 unit code", identical(u$code_hash, units_hash))
  p <- kl2gc_unit_problems(u, urow, units_hash)
  check(paste("it passes the scorer's check of a unit record", paste(p, collapse = ", ")), !length(p))
  check("K, T, N measured again equal the stored unit record (1e-12)", all(u$max_diff_stored <= 1e-12))
  check("all seven forecasts have a completed record", all(u$state$completed) && nrow(u$state) == 7L)
  check("one row per member and day", all(table(u$members$member) == 3L) && length(unique(u$members$member)) == 7L)
  cat("## the pilot check\n")
  pc <- kl2g_read_table(file.path(label_dir(l), "pilot_check.tsv"))
  check("seven rows, every one completed", nrow(pc) == 7L && all(pc$state %in% c("ok", "partial", "error")))
  check("the remake rows are identical to the stored ones", sum(pc$remake_ok == "TRUE", na.rm = TRUE) == 3L)
  finish()
}

# mode small
l2 <- opt("--small-label")
cat(sprintf("## a small-engine record must be refused (label %s)\n", l2))
write_tables(l2, function(n) built(tabs, n), id)
for (m in c("Tmap", "Nmap", "Kfill")) {
  f <- fc_file(l, m, urow$rate_id, id); to <- fc_file(l2, m, urow$rate_id, id)
  dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE)
  stopifnot(file.copy(f, to), file.copy(paste0(f, ".run.tsv"), paste0(to, ".run.tsv")))
}
tf <- file.path("results_hpc", "l2d", l2, "tables", "tasks_l2d_gap_fc_Tstart.tsv")
x <- rscript("kn_l2d_gap_task.R", c(tf, "1"), env = c(paste0("KN_L2D_GAP_OUT=", shQuote(label_dir(l2))), "KN_E2_TEST_ENGINE_POP=2000"))
cat(x$text, "\n")
tst <- fc_file(l2, "Tstart", urow$rate_id, id)
r <- if (file.exists(tst)) readRDS(tst) else NULL
check("the task script made the small-engine record (it does not refuse it itself; the wrappers unset the variable)", x$status == 0L && !is.null(r) && isTRUE(r$engine$test_override))
x <- rscript("kn_l2d_gap_units_Ver2.R", c(file.path("results_hpc", "l2d", l2, "tables", "tasks_l2d_gap_units.tsv"), "1"), env = c(paste0("KN_L2D_GAP_OUT=", shQuote(label_dir(l2))), "KN_L2D_GAP_TAG=u1"))
cat(x$text, "\n")
check("the unit step Ver2 refuses it, naming the fields, and writes no unit record", x$status != 0L && grepl("new forecast record", x$text) && grepl("engine\\$test_override", x$text) && grepl("engine\\$settings", x$text) && !file.exists(unit_file(l2)))
x <- rscript("kn_l2d_gap_tables_Ver2.R", c("pilot-check", "--tables", file.path("results_hpc", "l2d", l2, "tables"), "--root", file.path("results_hpc", "l2d", l2), "--out", file.path("results_hpc", "l2d", l2, "pilot_check.tsv")))
cat(x$text, "\n")
check("the pilot check Ver2 refuses it and writes nothing", x$status != 0L && grepl("engine\\$test_override", x$text) && !file.exists(file.path(label_dir(l2), "pilot_check.tsv")))
finish()
