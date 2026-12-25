# kn_l2d_a4o_test_mirror.R -- shared fixture of the tests R/tests/test_kn_l2d_a4o_*.R (line L2d, amendment 4, step 1.2 part a). Not a test by itself.
# A SYNTHETIC mirror of the study in a scratch folder: a copy of R/ and hpc/, made-up design tables, made-up two-time-point data sets, stage-1, stage-3 and baseline tables of made-up ids.
# Nothing of the study's data, populations, fits or forecasts is read. The library of the build (db9893c1 + R/kn_l2d_form3.patch) is given by KN_L2D_A4O_TEST_LIB
# (default <study>/results_local/l2d_a4o_dev/lib_l2d_form3). One R process at a time.
suppressPackageStartupMessages(library(digest))
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") }; flush(stdout()) }
done_tests <- function() { cat(sprintf("\n%d passed, %d failed\n", n_ok, fails)); quit(status = if (fails > 0L) 1L else 0L) }
`%||%` <- function(a, b) if (is.null(a)) b else a
sha <- function(f) digest::digest(file = f, algo = "sha256")

test_lib <- Sys.getenv("KN_L2D_A4O_TEST_LIB", file.path(study, "results_local", "l2d_a4o_dev", "lib_l2d_form3"))
if (!dir.exists(file.path(test_lib, "karst"))) { cat("FAIL no library of the build at", test_lib, "\n"); quit(status = 1L) }

# the helpers of the runner (ids, rows, tables) for the fixtures
source(file.path(study, "R", "kn_run2_lib.R"))

LAB <- "l2d_a4own_20261223"
make_mirror <- function(name) {
  ms <- file.path(Sys.getenv("KN_L2D_A4O_TEST_SCRATCH", file.path(study, "results_local", "l2d_a4o_dev")), name)
  unlink(ms, recursive = TRUE); dir.create(file.path(ms, "R"), recursive = TRUE); ms <- normalizePath(ms)
  invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch)$", full.names = TRUE), file.path(ms, "R")))
  dir.create(file.path(ms, "isolation")); invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation")))
  dir.create(file.path(ms, "lib_alfak_dev_f93b2d2"))                                  # the name the forecast task asks for; alfakR itself is the installed one
  dir.create(file.path(ms, "lib_l2d_form3"))
  invisible(file.copy(file.path(test_lib, "karst"), file.path(ms, "lib_l2d_form3"), recursive = TRUE))
  dir.create(file.path(ms, "log"))
  ms
}

# ---- the made-up frame ------------------------------------------------------------------------------------------------------------
# id, group, rate_id, base_seed (one is 100000: it must be read as text)
FR <- data.frame(dataset_id = c("syn_ds_a", "syn_ds_b", "syn_ds_c", "syn_ds_d", "syn_ds_e"), group = c("iso", "chr", "iso", "chr", "iso"),
                 rate_id = c("lit1", "lit2", "r1", "lit3", "lit1"), base_seed = c("100000", "11", "12", "13", "14"), stringsAsFactors = FALSE)
PILOT <- c("syn_ds_a oracle", "syn_ds_a default", "syn_ds_c both")
BETA <- c(r1 = 5e-5, lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022)

# Made-up counts on the karyotypes around 2.2.2.2.2; `low` makes every total below minobs (no map).
toy_counts <- function(seed, low = FALSE) {
  set.seed(seed)
  base <- rep(2L, 5L); K <- list(base)
  for (ch in 1:5) for (s in c(1L, -1L)) { k <- base; k[ch] <- k[ch] + s; K[[length(K) + 1L]] <- k }
  k <- base; k[1] <- 3L; k[2] <- 3L; K[[length(K) + 1L]] <- k
  k <- base; k[1] <- 3L; k[3] <- 1L; K[[length(K) + 1L]] <- k
  lab <- vapply(K, paste, "", collapse = ".")
  m0 <- c(400, stats::rpois(length(lab) - 1L, 40))
  fit <- c(0, stats::rnorm(length(lab) - 1L, 0.02, 0.03))
  m1 <- round(m0 * exp(fit * 20) * stats::runif(length(lab), 0.9, 1.1))
  if (low) { lab <- lab[1:6]; m0 <- c(4, 3, 2, 1, 1, 1); m1 <- c(5, 2, 2, 1, 0, 1) }
  matrix(c(m0, m1), ncol = 2L, dimnames = list(lab, c("0", "20")))
}

make_design_and_data <- function(ms, frame = FR, low = character(0), sealed = c("syn_ds_sealed")) {
  d <- file.path(ms, "design", "tables"); dir.create(d, recursive = TRUE)
  wr <- function(f, idcol, dev, s) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(s, "\tsealed")), file.path(d, f))
  wr("populations.tsv", "population_id", paste0("syn_pop_", frame$dataset_id), "syn_pop_sealed")
  wr("datasets.tsv", "dataset_id", frame$dataset_id, sealed)
  wr("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed")
  wr("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
  dsdir <- file.path(ms, "results", "datasets", "syn_gen"); dir.create(dsdir, recursive = TRUE)
  nodes <- file.path(ms, "results", "run2", "truths", "truth")
  for (i in seq_len(nrow(frame))) {
    id <- frame$dataset_id[i]
    cnt <- toy_counts(100L + i, id %in% low)
    ds <- list(dataset_id = id, counts = cnt, days = c(0, 20), days_rel = c(0, 20), depth = colSums(cnt), cutoff_day = 20, t0 = 0, scored_fit = NA)
    f <- file.path(dsdir, paste0(id, ".rds")); saveRDS(ds, f)
    writeLines(c("item\tvalue", "status\tok"), paste0(f, ".run.tsv"))
    nd <- file.path(nodes, frame$rate_id[i]); dir.create(nd, recursive = TRUE, showWarnings = FALSE)
    writeLines(c("karyotype", utils::head(rownames(cnt), 6L), "3.3.2.2.2"), file.path(nd, paste0(id, "__nodes.tsv")))
  }
}

# The data-set rows with the id fields (the form kn_run2_rows takes).
id_rows <- function(frame = FR) {
  data.frame(dataset_id = frame$dataset_id, population_id = paste0("syn_pop_", frame$dataset_id), base_seed = frame$base_seed, condition_id = "N-syn", set = "main",
             rate_id = frame$rate_id, generator = "syn_gen", design_id = "syn_design", split = "development", cutoff_day = 20, n_tp = 2L,
             beta_own = unname(BETA[frame$rate_id]), stringsAsFactors = FALSE)
}
# The baseline fit table: karst, variant default; the default arm on every data set (both at r1), the oracle arm at lit1 to lit3.
baseline_rows <- function(frame = FR) {
  d <- id_rows(frame)
  kn_run2_finish(list(kn_run2_rows(d, "fit", "E2-baseline", "karst", "default", "default"),
                      kn_run2_rows(d[d$rate_id != "r1", ], "fit", "E2-baseline", "karst", "oracle", "default")))
}

make_tables <- function(ms, frame = FR, pilot = PILOT) {
  s1 <- file.path(ms, "results_hpc", "l2d", "l2d_20261217b")
  for (g in unique(frame$group)) {
    dir.create(file.path(s1, g), recursive = TRUE, showWarnings = FALSE)
    x <- frame[frame$group == g, ]
    t <- data.frame(dataset_id = x$dataset_id, split = "development", base_id = x$base_seed, group = x$group, rate_id = x$rate_id, kept = "TRUE")
    t <- rbind(t, data.frame(dataset_id = paste0(x$dataset_id[1L], "_dropped"), split = "development", base_id = "99", group = g, rate_id = "lit1", kept = "FALSE"),
               data.frame(dataset_id = "syn_ds_sealed", split = "sealed", base_id = "98", group = g, rate_id = "lit1", kept = "TRUE"))
    kn_run2_write_tsv_plain(t, file.path(s1, g, "l2d_datasets.tsv"))
  }
  s3 <- file.path(ms, "results_hpc", "l2d", "l2d_s3_20261218", "tables"); dir.create(s3, recursive = TRUE)
  p <- do.call(rbind, strsplit(pilot, " "))
  sel <- unique(data.frame(stratum = "check", dataset_id = p[, 1], rate_id = frame$rate_id[match(p[, 1], frame$dataset_id)], arms = vapply(p[, 1], function(i) paste(p[p[, 1] == i, 2], collapse = ","), ""), stringsAsFactors = FALSE))
  kn_run2_write_tsv_plain(sel, file.path(s3, "l2d_s3_select.tsv"))
  fits <- do.call(rbind, lapply(c("L2d-U1", "L2d-U2"), function(v) data.frame(fit_id = kn_run2_fit_id(p[, 1], "karst", p[, 2], v), dataset_id = p[, 1], arm = p[, 2], variant = v, stringsAsFactors = FALSE)))
  kn_run2_write_tsv_plain(fits, file.path(s3, "l2d_s3_fits.tsv"))
  kn_run2_write_tsv_plain(baseline_rows(frame), file.path(ms, "results_hpc", "baseline_fit.tsv"))
  missing <- file.path(ms, "results_hpc", "a4_cov_missing.tsv")
  writeLines("dataset_id\tgroup\trate_id\tarm\tmethod\tneed_fit\tneed_forecast", missing)
  list(s1 = s1, s3 = s3, baseline = file.path(ms, "results_hpc", "baseline_fit.tsv"), missing = missing, root = file.path(ms, "results_hpc", "l2d", LAB))
}
kn_run2_write_tsv_plain <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA") }
read_tsv <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")

# One script of the mirror in a fresh process, from the mirror folder (as the jobs do: cd KN_DIR, relative paths).
run_r <- function(ms, script, args = character(), env = character(), libs = character()) {
  old <- setwd(ms); on.exit(setwd(old))
  env <- c("KN_STUDY=", paste0("KN_OUT=", file.path(ms, "results")), "KN_SUPERSEDE=", paste0("R_LIBS=", paste(libs, collapse = ":")), env)
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = env))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
show_tail <- function(r, n = 600L) substr(gsub("\n", " | ", r$out), max(1L, nchar(r$out) - n), nchar(r$out))

# Every row of a task table through a runner script, one fresh process each; returns the statuses and outputs.
run_table <- function(ms, script, table, env, libs, tasks = NULL) {
  tab <- read_tsv(file.path(ms, table))
  if (is.null(tasks)) tasks <- as.integer(tab$task)
  lapply(tasks, function(t) run_r(ms, script, c(table, as.character(t)), env, libs))
}
fit_env <- function(ms, root, plugins, method = "karst") c("KN_RUN2_KIND=fit", paste0("KN_RUN2_METHOD=", method), paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_OUT=", root),
  paste0("KN_RUN2_DATASETS=", file.path(ms, "results", "datasets")), paste0("KN_RUN2_NODES=", file.path(ms, "results", "run2", "truths", "truth")), "KN_RUN2_REQUIRE_NODES=1")
form_lib <- function(ms) file.path(ms, "lib_l2d_form3")
write_fit_gate <- function(ms, build) writeLines(c("PASS", paste0("build_sha256=", build), paste0("label=", LAB)), file.path(ms, "log", "gate_l2d_a4_own_fits.txt"))
build_of <- function(dir) { rel <- sort(c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"), method = "radix")
  digest::digest(paste(paste0(vapply(file.path(dir, "karst", rel), sha, ""), "  ", rel, "\n"), collapse = ""), algo = "sha256", serialize = FALSE) }
