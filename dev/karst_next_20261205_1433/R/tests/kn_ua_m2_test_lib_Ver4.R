# Ver4 of R/tests/kn_ua_m2_test_lib_Ver3.R (sha256 c20a6622707b9faee2852566e1c660857f51174edf558c2f195a46d6ce3e493f): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# kn_ua_m2_test_lib_Ver4.R -- made from R/tests/test_ua_m2_chain.R (sha256 ebe55a1f88ce9c8487c2e658974850c158185da73e4bea3560afffc8738183fe): fix round UA_M2.5, by UA_M2.3D.
# The setup of the two tests on the made-up study (test_ua_m2_chain_Ver4.R, test_ua_m2_guard_Ver4.R): the stage 2B run that stands in for the stored F1b-m, the made-up U3 fit records,
# the made-up map truth and tables. It needs KT_STUDY. No real record is read.
#   The made-up map truth and predictions have faults that differ by form and rate, so that a swap of the two forms or of the two rates can be seen.
#   One U3 fit (e09, default rate) is made a failed one. Only five of the made-up study's data sets are run (two of own_pool3, one coupled, one of each control), to keep the time short.
#   The map step reads a made-up truth of its own (large steps on chromosome 3, where the made-up data sets have a one-sided unit; events there and on chromosome 2).
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY, KN_E2_TEST_ENGINE_POP = "500")
source(file.path(KT_STUDY, "R", "kn_guard.R"))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(kt_code_path("R/kn_ua_s2b_lib_Ver2.R"))
kua2b_load(KT_STUDY)
for (f in c("R/kn_ua_s2b_tables_Ver2.R", "R/kn_ua_s2b_run_Ver2.R", "R/kn_ua_s2b_score_Ver2.R")) sys.source(kt_code_path(f), globalenv())
for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2b_test_lib.R"))
kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))     # the made-up study's tables; this file reads data set ids
t0 <- proc.time()[["elapsed"]]

# ---- the stored F1b-m of the made-up study: a stage 2B run -----------------------------------------------------------------------------------------------
quiet({ gate(good_gate); kua2b_make_tables(fs, root, "main", libs, expected = counts_want) })
run2b <- root
use <- c("e01", "e03", "e05", "e07", "e09")                        # the data sets of this test
pilot <- c("e01", "e07")                                           # stands in for the data sets of 2A; e01 is in no 2B table, e07 is in both
cpl_ids <- "e05"
for (n in c(grep("_bundle_", tables_2b <- kub22_manifest(run2b, "main")$file, value = TRUE), grep("_fc_", tables_2b, value = TRUE), "tasks_ua_s2a2_units.tsv", "tasks_ua_s2a2_units_default.tsv")) {
  f <- file.path(run2b, "tables", n)
  for (k in which(tab(n, run2b)$dataset_id %in% use)) quiet(kua2b_run_row(fs, f, k, "u1", det_dir = det_dir, land_cells = cells))
}

# ---- module M2: its files, constants of the made-up study, the frozen files loaded again from the study's copy ---------------------------------------------------------
m2_new <- c("R/kn_ua_m2_lib_Ver4.R", "R/kn_ua_m2_tables_Ver4.R", "R/kn_ua_m2_run_Ver4.R", "R/kn_ua_m2_score_Ver4.R", "R/kn_ua_m2_check_Ver4.R")
m2_frozen <- c("design/D_UA_M2_RUN_r4.md", "R/kn_l2d_lib_Ver3.R", "R/kn_ua_axis1_lib.R", "R/kn_ua_axis1_pkg.R", "R/kn_l2d_s6_score_Ver2.R", "R/kn_ua_s1_io.R", "R/kn_l2d_gap_lib.R",
               "R/kn_measures.R", "R/kn_ua_s1_lib.R", "R/kn_d4_table_lib.R")
for (f in c(m2_new, m2_frozen)) { dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); stopifnot(file.copy(kt_code_path(f), file.path(fs, f), overwrite = TRUE)) }
sys.source(file.path(fs, "R", "kn_ua_m2_lib_Ver4.R"), globalenv())
writeLines(vapply(sort(c(m2_new, m2_frozen), method = "radix"), sha_line, ""), file.path(fs, KUM$list))
writeLines(sha_line(KUM$list), file.path(fs, sub("\\.txt$", ".sha256", KUM$list)))
m2_sha <- kn_run2_sha256(file.path(fs, KUM$list))
one_each <- c(own_pool3 = 2L, cpl_old15 = 1L, `bg-G` = 1L, `bg-MG` = 1L)
want <- list(n_2a = 2L, n_2b = 4L, n_both = 1L, counts = one_each, bases = one_each, own_rate_bases = 2L, map_bases = one_each, c1_counts = c(own_rate = 2L, cpl_old15 = 1L, `bg-G` = 1L, `bg-MG` = 1L))
KUM$list_2b_sha256 <- list_sha
KUM$c1_total <- 5L
kum_load(fs)
for (f in c("R/kn_ua_m2_tables_Ver4.R", "R/kn_ua_m2_run_Ver4.R", "R/kn_ua_m2_score_Ver4.R", "R/kn_ua_m2_check_Ver4.R")) sys.source(file.path(fs, f), globalenv())
kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))     # the files loaded again hold the guard anew
dir.create(file.path(fs, "lib_l2d_form3"))
stopifnot(file.symlink(find.package("karst"), file.path(fs, "lib_l2d_form3", "karst")))
KUM$map_chunk <- 2L

# ---- the stand-ins of the labels of 2A-1, 2A-2 and 2B, under the names that the module reads -------------------------------------------------------------------------------
hpc <- function(...) file.path(fs, "results_hpc", ...)
s2a <- hpc("ua", KUM$s2a); s2a2 <- hpc("ua", KUM$s2a2); s2b <- hpc("ua", KUM$s2b)
units_table <- function(dir, ids) {
  u <- kub22_table(run2b, "tasks_ua_s2a2_units.tsv"); u <- u[u$dataset_id %in% ids, ]; u$task <- seq_len(nrow(u))
  f <- file.path(dir, "tables", "tasks_ua_s2a2_units.tsv"); kn_run2_write_tsv(u, f)
  kn_run2_write_tsv(data.frame(role = "output", file = basename(f), sha256 = kn_run2_sha256(f)), file.path(dir, "tables", "ua_s2a2_manifest_main.tsv"))
}
unit_man <- function(dir, score, modes) {
  f <- unlist(lapply(modes, function(m) list.files(file.path(dir, paste0("units_u1", if (m == "default") "_default" else "")), pattern = "\\.rds$", recursive = TRUE, full.names = TRUE)))
  dir.create(file.path(dir, score), showWarnings = FALSE)
  kn_run2_write_tsv(data.frame(role = "unit_record", file = substring(f, nchar(dir) + 2L), sha256 = vapply(f, kn_run2_sha256, "", USE.NAMES = FALSE)), file.path(dir, score, "ua_manifest.tsv"))
}
for (s in c(s2a2, s2b)) { dir.create(s, recursive = TRUE, showWarnings = FALSE); stopifnot(all(file.copy(list.files(run2b, full.names = TRUE), s, recursive = TRUE))) }
units_table(s2a2, pilot); units_table(s2b, setdiff(use, "e01"))
copy_done <- function(a, b) { dir.create(dirname(b), recursive = TRUE, showWarnings = FALSE); stopifnot(file.copy(a, b, overwrite = TRUE), file.copy(paste0(a, ".run.tsv"), paste0(b, ".run.tsv"), overwrite = TRUE)) }
for (d in pilot) {
  copy_done(kua22_fc_file(run2b, "F1b-m", "abm5", "lit1", d, "true"), kua2_fc_file(s2a, "F1b-m", "abm5", "lit1", d))
  copy_done(kua2_bundle_file(run2b, "lit1", d), kua2_bundle_file(s2a, "lit1", d))
}
unit_man(s2a2, "score_main", "main"); unit_man(s2a2, "score_default", "default"); unit_man(s2b, "score_s2b", c("main", "default"))

# ---- the U3 fit records, the fit records of the map and the two tables of stage 1 ----------------------------------------------------------------------------------------------
pkg <- kax_pkg()
map_rows <- list()
for (d in use) {
  i <- as.integer(substring(d, 2L)); coupled <- d %in% cpl_ids
  k_root <- if (coupled) S$stagec else S$run2; data_root <- if (coupled) S$stagec else S$own_data
  data_f <- file.path(abs_(data_root), "datasets", "made_up", paste0(d, ".rds"))
  counts <- readRDS(data_f)$counts
  old <- readRDS(file.path(abs_(k_root), "fits", "karst", "lit1", paste0(d, "__fit__karst__default__none.rds")))
  res <- kn_e2_run_karst(list(train = list(counts = counts), seed = old$seed, seed_key = old$seed_key, beta = old$beta_given), list())
  dom <- pkg$domain(counts, 11)$labels
  tr <- readRDS(file.path(abs_(k_root), "truths", "truth", "lit1", paste0(d, "__truth.rds")))
  nodes <- tr$truth$nodes
  v <- do.call(rbind, lapply(strsplit(nodes$karyotype, ".", fixed = TRUE), as.integer)) - 2L             # copies above two, by chromosome
  lin <- function(f) f * as.numeric(v %*% c(0.125, 0.125, 1, rep(0.125, ncol(v) - 3L)))                # `f` times the true step: large on chromosome 3 only
  nodes$rate <- 8 + lin(1); nodes$fitness <- nodes$rate + 0.25; nodes$multiplier <- ifelse(v[, 2L] < 0L | v[, 3L] > 0L, 2, 1)
  tr$truth$nodes <- nodes
  pred <- function(v) data.frame(karyotype = nodes$karyotype, fitness = v, sd = NA_real_, stringsAsFactors = FALSE)
  rec <- c(old[setdiff(names(old), "state")], list(method = "karst", status = "ok", domain = dom, prediction_on = "nodes", convergence = 0L, seconds = 2, state = res$state))
  data_sha <- kn_run2_sha256(data_f)
  map_rate <- if (coupled) "lit2" else "lit1"                                  # the map reads coupled landscapes at lit2 (as stage 1); bundles and forecasts stay at lit1
  stored_record(file.path(hpc("l2d", "made_truth"), "truths", "truth", map_rate, paste0(d, "__truth.rds")), tr, data_sha)
  for (a in c("oracle", "default")) {
    u0 <- c(rec, list(arm = a, variant = if (coupled) KAX$cpl_variant else "default", fit_id = paste0(d, "__u0__", a), prediction = pred(lin(if (a == "oracle") -1 else 0))))
    stored_record(kn_run2_out_file(hpc("l2d", "made_u0"), list(kind = "fit", method = "karst", rate_id = map_rate, row_id = paste0(d, "__fit__karst__", a, "__map"))), u0, data_sha)
    u3 <- c(rec, list(arm = a, variant = KUM$form, fit_id = paste0(d, "__u3__", a), prediction = pred(lin(if (a == "oracle") 1 else 2.5))))
    u3$state$fit$trend$form <- "U3"                                          # as the fit of the form writes it
    if (d == "e09" && a == "default") u3$status <- "error"                  # one failed U3 fit
    for (r_ in unique(c("lit1", map_rate))) stored_record(kum_g3_file(fs, coupled, r_, d, if (a == "oracle") "true" else "default"), u3, data_sha)
  }
  map_rows[[d]] <- data.frame(task = 1L, row_id = paste0(d, "__axis1"), kind = "axis1", purpose = "made_up", dataset_id = d, rate_id = map_rate, base_seed = ids$base_seed[i], condition_id = "c1",
                              design_id = "T2-i1-d1", generator = "made_up", split = "development", pop = if (coupled) "cpl" else "own",
                              set = if (coupled) "cpl_old15" else unname(KUM$set_of[ids$ua_group[i]]), fit_oracle = paste0(d, "__fit__karst__oracle__map"),
                              fit_default = paste0(d, "__fit__karst__default__map"), fit_both = NA_character_, fit_root = "results_hpc/l2d/made_u0", truth_root = "results_hpc/l2d/made_truth", data_root = data_root, stringsAsFactors = FALSE)
}
map_rows <- do.call(rbind, map_rows)
s1 <- hpc("ua", KUM$s1)
for (p in c("own", "cpl")) kn_run2_write_tsv(map_rows[map_rows$pop == p, ], file.path(s1, "tables", paste0("tasks_ua_axis1_", p, ".tsv")))
kn_run2_write_tsv(data.frame(role = "output", file = paste0("tasks_ua_axis1_", c("own", "cpl"), ".tsv"),
                             sha256 = vapply(file.path(s1, "tables", paste0("tasks_ua_axis1_", c("own", "cpl"), ".tsv")), kn_run2_sha256, "", USE.NAMES = FALSE)), file.path(s1, "tables", "ua_axis1_manifest.tsv"))
# the labelled cells of the map: the pinned file of the made-up study
dir.create(dirname(file.path(fs, KAX$cells)), recursive = TRUE, showWarnings = FALSE)
utils::write.table(cells, file.path(fs, KAX$cells), sep = "\t", quote = FALSE, row.names = FALSE)
KAX$cells_sha256 <- kn_run2_sha256(file.path(fs, KAX$cells))

libs <- kub22_libs(fs)
kum_run_replace()
root_t <- hpc("ua", KUM$test_label); root <- hpc("ua", "ua_s3m2_20261228")
dir.create(root_t, recursive = TRUE); dir.create(root, recursive = TRUE)
gate_m2 <- function(f, lines) { dir.create(file.path(fs, "log"), showWarnings = FALSE); writeLines(lines, file.path(fs, f)) }
make_m2 <- function(r, mode, ...) quiet(kum_make_tables(fs, r, mode, libs, expected = want, ...))
tables_of <- function(r, pattern) { m <- kub22_manifest(r, "main"); grep(pattern, m$file[m$role == "output"], value = TRUE) }
run_m2 <- function(r, pattern, tag = NULL) for (n in tables_of(r, pattern)) {
  f <- file.path(r, "tables", n)
  for (k in sort(unique(kub22_table(r, n)$task))) quiet(kum_run_row(fs, f, k, tag, det_dir = det_dir, land_cells = cells, pkg = pkg))
}
cat(sprintf("made-up study ready after %.0f s\n", proc.time()[["elapsed"]] - t0))

# the lines of an opening gate that releases the main label of the made-up study
good_m2 <- c("PASS", paste(KUM$spec_sha256, KUM$spec_file), paste(m2_sha, KUM$list), "label ua_s3m2_20261228")
