# kn_l2d_a4c_test_mirror.R -- shared fixture of the tests R/tests/test_kn_l2d_a4c_*.R (line L2d, amendment 4, stage 2, step L2D_A4_2.1a). Not a test by itself.
# L2D-A4c fix1 (begin)
# Second version (fix round L2D_A4_2.1a_fix): the code list v2.
# L2D-A4c fix1 (end)
# A SYNTHETIC mirror of the study in a scratch folder. Only files that are NAMED (the code list of this step, and a few named builder files of stage C) are copied; no folder is listed.
# The made-up world (data sets, populations with landscapes, truth records, stored form fits) comes from stage C's own test builder R/tests/kn_l2d_cpl_fc_mirror_Ver3.R (mirror_world), used unchanged.
# The design tables are written here (synthetic). Nothing of the study's data, populations, fits or forecasts is read.
# The libraries are Mac test copies built into the scratch folder: lib_l2d_form3 (db9893c1 + R/kn_l2d_form3.patch), lib_l2d_cpl_code, lib_l2d_cpl_rvsim. They are not the libraries of the HPC.
suppressPackageStartupMessages(library(digest))
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
rscript <- file.path(R.home("bin"), "Rscript")
scratch <- Sys.getenv("KN_A4C_TEST_SCRATCH", file.path(study, "results_local", "l2d_a4c_dev"))
# L2D-A4c fix1 (begin)
CODE_LIST <- file.path("results_local", "l2d_a4_dev", "code_set_a4c_run_v2.txt")
# L2D-A4c fix1 (end)
BUILDER_FILES <- c("R/kn_l2d_cpl_tables_Ver2.R", "R/kn_l2d_cpl_dataset_task_Ver2.R", "R/kn_l2d_cpl_truth_task_Ver2.R", "R/kn_l2d_cpl_landscape.R", "R/kn_l2d_cpl_measure.cpp", "R/kn_l2d_cpl_patch_lib.R", "R/kn_l2d_cpl_landscape.patch", "landscape/code/kn_launch.R",
                   "R/tests/kn_l2d_cpl_fc_mirror_Ver3.R")
LAB <- "l2d_a4cpl_20261223"; DATA_LAB <- "l2d_cpl_20261220"; S3_LAB <- "l2d_s3_20261218"
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") }; flush(stdout()) }
done_tests <- function() { cat(sprintf("\n%d passed, %d failed\n", n_ok, fails)); quit(status = if (fails > 0L) 1L else 0L) }
`%||%` <- function(a, b) if (is.null(a)) b else a
sha <- function(f) digest::digest(file = f, algo = "sha256")
note <- function(...) { cat(sprintf(...), "\n", sep = ""); flush(stdout()) }

listed_files <- function() {
  x <- readLines(file.path(study, CODE_LIST))
  stopifnot(length(x) > 0L, all(grepl("^[0-9a-f]{64}  [^ ]+$", x)))
  p <- sub("^[0-9a-f]{64}  ", "", x)
  stopifnot(all(file.exists(file.path(study, p))), identical(unname(vapply(file.path(study, p), sha, "")), substr(x, 1L, 64L)))
  p
}
DESIGN_I <- c(11, 26, 70); DESIGN_D <- c(65, 220, 640)

make_mirror <- function(name) {
  ms <- file.path(scratch, name); unlink(ms, recursive = TRUE); dir.create(ms, recursive = TRUE); ms <- normalizePath(ms)
  for (f in unique(c(listed_files(), BUILDER_FILES))) { dir.create(dirname(file.path(ms, f)), recursive = TRUE, showWarnings = FALSE); stopifnot(file.copy(file.path(study, f), file.path(ms, f), copy.mode = TRUE)) }
  # the mirror's COPY of package E's settings takes few bootstrap draws and a small forecast population (the study's file is not changed): a fit or a forecast of the made-up data then takes seconds.
  # The population is changed in the settings and not through KN_E2_TEST_ENGINE_POP: a record made with that variable says test_override, and check (b) refuses it.
  fe <- file.path(ms, "R", "kn_e2_lib.R"); z <- readLines(fe)
  for (pair in list(c("nboot_karst = 500L", "nboot_karst = 20L"), c("nboot_alfak = 45L", "nboot_alfak = 8L"), c("abm_pop_size = 2e5, abm_max_pop = 2e7", "abm_pop_size = 2000, abm_max_pop = 20000"))) { k <- grep(pair[1L], z, fixed = TRUE); stopifnot(length(k) == 1L); z[k] <- sub(pair[1L], pair[2L], z[k], fixed = TRUE) }
  writeLines(z, fe)
  dir.create(file.path(ms, "isolation")); stopifnot(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation", "SEALED.tsv")))
  d <- file.path(ms, "design", "tables"); dir.create(d, recursive = TRUE)
  wr <- function(f, idcol, dev, s) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(s, "\tsealed")), file.path(d, f))
  wr("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); wr("datasets.tsv", "dataset_id", "syn_ds_dev", "syn_ds_sealed")
  wr("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); wr("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
  g <- expand.grid(D = DESIGN_D, I = DESIGN_I)
  des <- data.frame(design_id = sprintf("d%d_%d", g$I, g$D), n_tp = 2L, interval_days = g$I, depth = g$D, offsets = sprintf("0;%d", g$I), cutoff_offset = g$I,
                    targets_offsets = sprintf("%d;%d;%d", g$I + 11, g$I + 26, g$I + 70), stringsAsFactors = FALSE)
  utils::write.table(des, file.path(d, "observation_designs.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  writeLines(c("day\tstep", "30\trate pilot A_lit; Tao 2026-12-06", "60\trate pilot A_lit; Tao 2026-12-06"), file.path(d, "t0_active_set_v4.tsv"))
  for (lib in c("lib_l2d_form3", "lib_l2d_cpl_code", "lib_l2d_cpl_rvsim")) {
    stopifnot(dir.exists(file.path(scratch, lib)))
    stopifnot(system2("cp", c("-R", shQuote(file.path(scratch, lib)), shQuote(file.path(ms, lib)))) == 0L)
  }
  dir.create(file.path(ms, "lib_alfak_dev_f93b2d2"))       # the name the forecast task asks for; alfakR itself is the installed one
  dir.create(file.path(ms, "log"))
  ms
}

# The made-up world of stage C's builder, in THIS process (the builder installs the guard of the mirror). Data sets by number:
#   1-3: base 160001 (slot 1, stage `timing`): str, str-chr-x2, hng at interval 11 d     4-6: base 160002 (ABM-alfak): the same
#   7-12: base 160003 (ABM-Karst): str (11 d, 70 d), str-chr-x2 (11 d, 70 d), hng (11 d, 70 d). Depth 220 everywhere. 7-10 are the timing batch of stage 2.
CONDS <- c("CPL-J3P4g-str", "CPL-J3P4g-str-chr-x2", "CPL-J3P4g-hng")
BASES <- 160001:160003
FORMS_STORED <- c("U0", "U2", "U3", "U4a", "U4b")
load_world_code <- function(ms) {
  Sys.setenv(KN_STUDY = ms)
  e <- globalenv()
  for (f in c("kn_run2_lib.R", "kn_run2_truth_lib.R", "kn_measures.R", "kn_l2d_a4c_fc_lib.R")) source(file.path(ms, "R", f), local = e)
  source(file.path(ms, "R", "tests", "kn_l2d_cpl_fc_mirror_Ver3.R"), local = e)    # AFTER kn_run2_lib: it replaces the guard assertion for the builder process
  assign("mirror_paths", function(study) list(code = file.path(ms, "lib_l2d_cpl_code"), lib = file.path(ms, "lib_l2d_cpl_rvsim")), envir = e)
  assign("mirror_condition_ids", function() CONDS, envir = e)
}
make_world <- function(ms) {
  load_world_code(ms)
  w <- mirror_world(ms, ms, bases = BASES, special = list("1" = "nomap", "4" = "nostart"),
                    designs = function(bi, cid) if (bi == 3L) c(2L, 8L) else 2L, label = DATA_LAB, forms = FORMS_STORED)
  w$ds_order <- w$ds$dataset_id[order(match(w$ds$base_seed, BASES), match(w$ds$condition_id, CONDS), w$ds$interval_days)]
  w
}

read_tsv <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
write_tsv <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA") }
set_run <- function(f, item, value) { rf <- paste0(f, ".run.tsv"); x <- read_tsv(rf); if (item %in% x$item) x$value[x$item == item] <- value else x <- rbind(x, data.frame(item = item, value = value)); write_tsv(x, rf) }
edit_rec <- function(f, fn) { x <- fn(readRDS(f)); saveRDS(x, f); set_run(f, "result_sha256", sha(f)); invisible(x) }
copy_rec <- function(from, to, fn = identity) {
  dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE)
  stopifnot(file.copy(from, to, overwrite = TRUE), file.copy(paste0(from, ".run.tsv"), paste0(to, ".run.tsv"), overwrite = TRUE))
  edit_rec(to, fn); invisible(to)
}
# Runs `code` with a record changed by `fn` (and, if given, another node name); the record and its run record are put back.
with_rec <- function(f, fn = identity, node = NULL, code) {
  keep <- paste0(c(f, paste0(f, ".run.tsv")), ".keep"); stopifnot(all(file.copy(c(f, paste0(f, ".run.tsv")), keep, overwrite = TRUE)))
  on.exit({ file.copy(keep, c(f, paste0(f, ".run.tsv")), overwrite = TRUE); unlink(keep) })
  edit_rec(f, fn); if (!is.null(node)) set_run(f, "node", node)
  code
}
# Runs `code` with the named files moved away.
without <- function(files, code) {
  files <- files[file.exists(files)]; stopifnot(length(files) > 0L)
  away <- paste0(files, ".away"); stopifnot(all(file.rename(files, away)))
  on.exit(file.rename(away, files))
  code
}

# One script of the mirror in a fresh process, from the mirror folder (as the jobs do: cd KN_DIR, relative paths).
run_r <- function(ms, script, args = character(), env = character(), libs = character()) {
  old <- setwd(ms); on.exit(setwd(old))
  env <- c("KN_STUDY=", paste0("KN_OUT=", file.path(ms, "results")), "KN_SUPERSEDE=", paste0("R_LIBS=", paste(libs, collapse = ":")), env)
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = env))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
show_tail <- function(r, n = 900L) substr(gsub("\n", " | ", r$out), max(1L, nchar(r$out) - n), nchar(r$out))
SMALL <- c("KN_L2D_TEST=1", "KN_L2D_TEST_SMALL=1")
