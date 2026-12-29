# test_ua_m2_chain.R -- line UA, module M2: the whole chain on a made-up study under tempdir(), with the real functions: a stage 2B run stands in for the stored F1b-m; made-up U3 fit
# records and stage 1 tables; test mode and check C1; main mode behind gates of its own: tables, bundles, forecasts, unit records, map records, checks C2 to C6, the one scoring; refusals.
# A new file of UA_M2.3D. No real record is read.
#
#   Rscript R/tests/test_ua_m2_chain.R       R_LIBS: a karst library and alfakR with predict_evo. One core. About a minute.
#   One U3 fit (e09, default rate) is made a failed one: the recorded outcome and the stops and counts that follow from it.
#   Only five of the made-up study's data sets are run (two of own_pool3, one coupled, one of each control), to keep the time short.

options(warn = 1)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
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
m2_new <- c("R/kn_ua_m2_lib.R", "R/kn_ua_m2_tables.R", "R/kn_ua_m2_run.R", "R/kn_ua_m2_score.R", "R/kn_ua_m2_check.R")
m2_frozen <- c("design/D_UA_M2_RUN_r1.md", "R/kn_l2d_lib_Ver3.R", "R/kn_ua_axis1_lib.R", "R/kn_ua_axis1_pkg.R", "R/kn_l2d_s6_score_Ver2.R", "R/kn_ua_s1_io.R", "R/kn_l2d_gap_lib.R",
               "R/kn_measures.R", "R/kn_ua_s1_lib.R", "R/kn_d4_table_lib.R")
for (f in c(m2_new, m2_frozen)) { dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); stopifnot(file.copy(kt_code_path(f), file.path(fs, f), overwrite = TRUE)) }
sys.source(file.path(fs, "R", "kn_ua_m2_lib.R"), globalenv())
writeLines(vapply(sort(c(m2_new, m2_frozen), method = "radix"), sha_line, ""), file.path(fs, KUM$list))
writeLines(sha_line(KUM$list), file.path(fs, sub("\\.txt$", ".sha256", KUM$list)))
m2_sha <- kn_run2_sha256(file.path(fs, KUM$list))
one_each <- c(own_pool3 = 2L, cpl_old15 = 1L, `bg-G` = 1L, `bg-MG` = 1L)
want <- list(n_2a = 2L, n_2b = 4L, n_both = 1L, counts = one_each, bases = one_each, own_rate_bases = 2L, map_bases = one_each, c1_counts = c(own_rate = 2L, cpl_old15 = 1L, `bg-G` = 1L, `bg-MG` = 1L))
KUM$list_2b_sha256 <- list_sha
KUM$c1_total <- 5L
kum_load(fs)
for (f in c("R/kn_ua_m2_tables.R", "R/kn_ua_m2_run.R", "R/kn_ua_m2_score.R", "R/kn_ua_m2_check.R")) sys.source(file.path(fs, f), globalenv())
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
  nodes <- readRDS(file.path(abs_(k_root), "truths", "truth", "lit1", paste0(d, "__truth.rds")))$truth$nodes
  pred <- function(v) data.frame(karyotype = nodes$karyotype, fitness = v, sd = NA_real_, stringsAsFactors = FALSE)
  rec <- c(old[setdiff(names(old), "state")], list(method = "karst", status = "ok", domain = dom, prediction_on = "nodes", convergence = 0L, seconds = 2, state = res$state))
  data_sha <- kn_run2_sha256(data_f)
  for (a in c("oracle", "default")) {
    u0 <- c(rec, list(arm = a, variant = if (coupled) KAX$cpl_variant else "default", fit_id = paste0(d, "__u0__", a), prediction = pred(rep(0, nrow(nodes)))))
    stored_record(kn_run2_out_file(hpc("l2d", "made_u0"), list(kind = "fit", method = "karst", rate_id = "lit1", row_id = paste0(d, "__fit__karst__", a, "__map"))), u0, data_sha)
    u3 <- c(rec, list(arm = a, variant = KUM$form, fit_id = paste0(d, "__u3__", a), prediction = pred(nodes$rate - mean(nodes$rate))))
    if (d == "e09" && a == "default") u3$status <- "error"                  # one failed U3 fit
    stored_record(kum_g3_file(fs, coupled, "lit1", d, if (a == "oracle") "true" else "default"), u3, data_sha)
  }
  map_rows[[d]] <- data.frame(task = 1L, row_id = paste0(d, "__axis1"), kind = "axis1", purpose = "made_up", dataset_id = d, rate_id = "lit1", base_seed = ids$base_seed[i], condition_id = "c1",
                              design_id = "T2-i1-d1", generator = "made_up", split = "development", pop = if (coupled) "cpl" else "own",
                              set = if (coupled) "cpl_old15" else unname(KUM$set_of[ids$ua_group[i]]), fit_oracle = paste0(d, "__fit__karst__oracle__map"),
                              fit_default = paste0(d, "__fit__karst__default__map"), fit_both = NA_character_, fit_root = "results_hpc/l2d/made_u0", truth_root = k_root, data_root = data_root, stringsAsFactors = FALSE)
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

# ---- test mode and check C1 ---------------------------------------------------------------------------------------------------------------------------------------------------
kt_block("test mode and check C1", {
  kt_stops("test mode under another label", make_m2(root, "test"), "gate|does not go with")
  kt_stops("main mode under the test label", make_m2(root_t, "main"), "test mode only")
  make_m2(root_t, "test")
  run_m2(root_t, "_bundle_"); run_m2(root_t, "_fc_")
  u <- kub22_table(root_t, "tasks_ua_s2a2_units.tsv")
  kt_ok("five data sets, the test label's tables name the form of the default fit and no U3 record", nrow(u) == 5L && !length(tables_of(root_t, "_map_|_G3_lib")) && length(tables_of(root_t, "_U0_lib")) >= 2L)
  x <- NULL; quiet(x <- kum_check(fs, root_t, "C1"))
  kt_ok("C1: the new driver with the default fit gives the stored bundle and forecast bit for bit, both rates", all(x$state == "PASS") && sum(x$item == "bundle bit for bit") == 10L && sum(x$item == "forecast digest") == 10L)
  f <- kum_bundle_of(root_t, "true", "lit1", u$dataset_id[1L])
  kt_altered(f, function(b) { b$F[1L] <- b$F[1L] + 1e-9; b }, function(sha) { quiet(x <- kum_check(fs, root_t, "C1")); kt_ok("C1: a value of a bundle that differs by 1e-9 fails", sum(x$state == "FAIL") == 1L) })
  quiet(x <- kum_check(fs, root_t, "C1"))
  kt_stops("C2 is not made on the test label", kum_check(fs, root_t, "C2"), "main label")
})

# ---- main mode ---------------------------------------------------------------------------------------------------------------------------------------------------------------
good_m2 <- c("PASS", paste(KUM$spec_sha256, KUM$spec_file), paste(m2_sha, KUM$list), "label ua_s3m2_20261228")
kt_block("gates", {
  kt_stops("no spec gate", make_m2(root, "main"), "spec gate .*missing")
  gate_m2(KUM$spec_gate, c("PASS", KUM$spec_sha256))
  kt_stops("no opening gate", make_m2(root, "main"), "opening gate .*missing")
  gate_m2(KUM$gate, c("PASS", paste(KUM$spec_sha256, KUM$spec_file), "0000", good_m2[4L])); kt_stops("an opening gate without the code list's sha256", make_m2(root, "main"), "sha256 of the code list")
  gate_m2(KUM$gate, c(good_m2, "label ua_s3m2_20261229")); kt_stops("an opening gate with two labels", make_m2(root, "main"), "no other")
  gate_m2(KUM$gate, good_m2)
  w <- want; w$counts[["own_pool3"]] <- 6L
  kt_stops("numbers of data sets other than expected stop", quiet(kum_make_tables(fs, root, "main", libs, expected = w)), "STOP \\(spec part 2\\)")
  kt_ok("nothing was written by the refused runs", !file.exists(file.path(root, "tables")))
})

kt_block("main mode: tables", {
  make_m2(root, "main")
  a <- kl2g_read_plain(file.path(root, "tables", "ua_m2_allowed.tsv"))
  s <- kl2g_read_plain(file.path(root, "tables", "ua_m2_stored.tsv"))
  kt_ok("five data sets; a data set of both stages is read from 2B, the pilot one of 2A only from 2A", nrow(a) == 5L && a$stored_label[a$dataset_id == "e01"] == KUM$s2a2 && all(a$stored_label[a$dataset_id != "e01"] == KUM$s2b))
  kt_ok("stored forecast and bundle of both rates are named; the true forecast of 2A is under the label of 2A-1", nrow(s) == 20L && grepl(KUM$s2a, s$file[s$dataset_id == "e01" & s$ua_fit == "true" & s$kind == "fc"]))
  kt_ok("map tables: own and coupled", length(tables_of(root, "_map_")) == 2L && nrow(kub22_table(root, "tasks_ua_m2_map_own.tsv")) == 4L && max(kub22_table(root, "tasks_ua_m2_map_own.tsv")$task) == 2L)
  kt_stops("tables are never overwritten", make_m2(root, "main"), "never overwritten")
})

kt_block("main mode: bundles, forecasts, unit and map records", {
  run_m2(root, "_bundle_"); run_m2(root, "_fc_")
  run_m2(root, "^tasks_ua_s2a2_units", "u1")
  run_m2(root, "_map_", "u1")
  b <- readRDS(kum_bundle_of(root, "default", "lit1", "e05"))
  kt_ok("a G3 bundle: form G3, every check passed, the names check in the place of the map check", b$form == "G3" && "a_map_names" %in% b$checks$check && !any(b$checks$pass %in% FALSE))
  r <- readRDS(kub22_units_file(root, "u1", "lit1", "e05", "default"))
  kt_ok("the unit record holds G3 and the stored F1b-m at its rate", all(c("G3@abm5", "F1b-m@abm5") %in% paste0(sub("\\+default$", "", r$members$arm), "@", r$members$engine)))
  g <- r$members[r$members$arm == "G3+default", ]; f <- r$members[r$members$arm == "F1b-m+default", ]
  kt_ok("the made-up U3 fit is the default fit: G3 scores as F1b-m", nrow(g) > 0L && isTRUE(all.equal(g$log_score, f$log_score)))
})

kt_block("checks C2 to C6", {
  x <- NULL
  quiet(x <- kum_check(fs, root, "C2")); kt_ok("C2 passes; the failed U3 fit is counted as a recorded outcome", all(x$state == "PASS") && sum(x$n[x$item == "bundles with every check passed"]) == 10L &&
                                              sum(x$n_bad[grepl("recorded outcomes", x$item)]) == 1L)
  M <- kum_map_gather(fs, root, "u1")
  kt_ok("map records: all data sets valid; all but the one with the failed fit have all four fits", nrow(M$meta) == 5L && all(M$meta$status == "ok") && identical(M$meta$dataset_id[!M$meta$four], "e09") &&
        M$meta$st_u3_default[M$meta$dataset_id == "e09"] == "fit_error")
  kt_ok("the columns of the guardrails are in the scores", all(c("spearman_d0", paste0("coverage95_d", 0:2), "edge_sign_accuracy_d1", "edge_rmse_rel_zero_d1", "det_share_called_base", paste0("rmse_d", 0:2), paste0("n_nodes_d", 0:2)) %in% names(M$dscores)))
  # stand-ins of the stored tables of stage 1 and line L2d, made from this run
  old <- kum_stage1_rows(M$counts); old$item <- 3L; old$role <- "-"
  d <- file.path(s1, "score", "axis1"); f <- file.path(d, "ua_item3.tsv"); dir.create(d, recursive = TRUE, showWarnings = FALSE)
  put_old <- function(o) { kn_run2_write_tsv(o, f); kn_run2_write_tsv(data.frame(role = "output", file = basename(f), sha256 = kn_run2_sha256(f)), file.path(d, "ua_manifest.tsv")) }
  put_gz <- function(y, p) { dir.create(dirname(file.path(fs, p)), recursive = TRUE, showWarnings = FALSE); z <- gzfile(file.path(fs, p), "w"); utils::write.table(y, z, sep = "\t", quote = FALSE, row.names = FALSE); close(z) }
  put_gz(M$dscores[M$dscores$set != "cpl_old15", ], KUM_L2D_DSCORES[["s6"]]); put_gz(M$dscores[M$dscores$set == "cpl_old15", ], KUM_L2D_DSCORES[["cpl"]])
  put_old(old)
  quiet(x <- kum_check(fs, root, "C3", "u1")); kt_ok("C3 passes on the equal table", all(x$state == "PASS"))
  quiet(x <- kum_check_c4(fs, root, "u1", n_stage6 = 4L)); kt_ok("C4 passes on the equal tables", all(x$state == "PASS"))
  quiet(x <- kum_check_c4(fs, root, "u1", n_stage6 = 5L)); kt_ok("C4: another number of data sets of stage 6 fails", any(x$state == "FAIL"))
  quiet(kum_check_c4(fs, root, "u1", n_stage6 = 4L))
  quiet(x <- kum_check(fs, root, "C5", "u1")); kt_ok("C5 passes: the unit scores equal the stored ones of 2A and 2B", all(x$state == "PASS") && sum(x$n[x$item == "data sets whose unit scores equal the stored ones"]) == 10L &&
                                              sum(x$n_bad[grepl("not compared", x$item)]) == 1L)
  quiet(x <- kum_check(fs, root, "C6", "u1"))
  bad <- x[x$state == "FAIL", ]
  kt_ok("C6 fails on the arrays and the arm with the failed fit, at the default rate and on its control only", nrow(bad) > 0L && all(grepl("default", paste(bad$item, bad$rate))) && all(bad$n_bad == 1L))
  kt_stops("scoring is refused while C6 does not pass", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "C6 did not pass")
  KUM$max_fail_percent <- 100; assign("KUM", KUM, globalenv())      # only to write a passing C6 of the made-up study, then back
  quiet(x <- kum_check(fs, root, "C6", "u1")); kt_ok("C6 passes under a limit of 100%", all(x$state == "PASS"))
  KUM$max_fail_percent <- 5; assign("KUM", KUM, globalenv())
  out <- utils::capture.output(kum_check(fs, root, "C3", "u1"))
  kt_ok("the screen of a check holds states and counts, no decimal value", !any(grepl("[0-9]\\.[0-9]", out)))
  g <- file.path(root_t, "checks", "C1.tsv"); stopifnot(file.rename(g, paste0(g, ".aside")))
  kt_stops("scoring is refused without check C1 of this code list", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "C1 has not been made")
  stopifnot(file.rename(paste0(g, ".aside"), g))
  # C3 failed: refused until explained
  o2 <- old; o2$mean[1L] <- if (is.na(o2$mean[1L])) 0.5 else o2$mean[1L] + 1; put_old(o2)
  quiet(x <- kum_check(fs, root, "C3", "u1")); kt_ok("C3: a stored number that differs fails", any(x$state == "FAIL"))
  kt_stops("scoring is refused after a failed check", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "C3 did not pass")
  gate_m2("log/ua_m2_C3_explained.txt", c("made-up explanation", kn_run2_sha256(file.path(root, "checks", "C3.tsv"))))
  kt_ok("an explained C3 is accepted and recorded so", kum_checks_read(fs, root, m2_sha)$state[3L] == "explained")
  put_old(old); quiet(kum_check(fs, root, "C3", "u1")); unlink(file.path(fs, "log", "ua_m2_C3_explained.txt"))
})

kt_block("the one scoring", {
  res <- NULL
  out <- utils::capture.output(res <- kum_score(fs, root, "u1", n_boot = 200L))
  d <- file.path(root, "score_m2")
  files <- paste0(c("m2_map", "m2_map_by", "m2_changes", "m2_guardrails", "m2_fc", "m2_fc_by", "m2_verdict", "m2_checks", "m2_manifest"), ".tsv")
  kt_ok("every table of spec part 7 and the manifest are written", all(file.exists(file.path(d, files))))
  kt_ok("the screen holds no value with a decimal point but the paths", !any(grepl("[0-9]\\.[0-9]", out[!grepl("/", out)])))
  v <- res$files$m2_verdict
  kt_ok("one or two bases: nothing can pass on the made-up study", v$value[v$item == "verdict"] == "does not pass" && any(v$item == "fewer than 6 bases, cannot pass"))
  fc <- res$files$m2_fc
  lost <- fc$set == "bg-MG" & fc$rate == "default"
  kt_ok("the forecast: G3 - F1b-m is 0 wherever G3 has a score", sum(fc$kind == "log_score") == 8L && all(abs(fc$D[fc$kind == "log_score" & !lost]) < 1e-12) && fc$n_units[fc$kind == "log_score" & lost] == 0L)
  kt_ok("the records line counts the failed fit's units and is broken there only", all(fc$n_missing[fc$kind == "records" & !lost] == 0L) && fc$share[fc$kind == "records" & lost] == 1 &&
        identical(fc$state[fc$kind == "records"] == "broken", lost[fc$kind == "records"]) && any(v$item == "broken" & v$value == "forecast records bg-MG default rate"))
  m <- res$files$m2_map
  g <- res$files$m2_changes
  kt_ok("the map: 13 readings; the changes add up over eligible pairs", sum(g$n_pairs) > 0L && nrow(m) == 13L && all(g$n_fault_g3 == g$n_fault_default - g$n_repaired + g$n_new))
  kt_stops("a second scoring is refused", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "scored once")
  unlink(d, recursive = TRUE)
  kt_stops("a second scoring after the folder is removed is refused", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "started before")
})

cat(sprintf("time %.0f s\n", proc.time()[["elapsed"]] - t0))
quit(status = as.integer(kt_done() > 0L))
