# test_ua_2a2_e2e_Ver2.R -- from R/tests/test_ua_2a2_e2e.R (sha256 86a768ed37a424c32d41fd57ee037f0b8ba85051746d18fb673b6018f1d74940), by step 2A.9f
# (briefs/UA_2A.9f_fix.md). Changed: the files in force (b_lib, tables, units, zsheet, score and the scripts of hpc/ of _Ver2); cases added for M3, M4, R1, R3, S1 (the message in the unit record),
# S2, S3, S4, S7 and R4; the trigger words of a study with 2 bases follow M1 and M2 (V3 is not read). The original's header follows.
# test_ua_2a2_e2e.R -- line UA, step 2A.9 part B: the whole chain of stage 2A-2 on a made-up study under tempdir(). First stage 2A-1 is run on it by its own functions (tables, bundles, DET library,
# forecasts, units, scoring), then stage 2A-2: tables, part A's bundles and forecasts, units, the sheet of branch 1, the scoring, the default rate, the second scoring's and the 20-run tables, and the
# scripts in hpc/. Made-up data only (two data sets per pilot set, so every word is `not read`); no real record is read. A new file. The made-up study of 2A-1 is that of
# R/tests/test_ua_s2a_e2e_Ver2.R (sha256 checked below) with the record ids of the rules of step s0 and, added, the stored records at the default rate and the truth objects.
#
#   Rscript R/tests/test_ua_2a2_e2e_Ver2.R     R_LIBS: a karst library and an alfakR with predict_evo. One core. Some minutes.
#   KT_CODE  folder whose part B files are tested (default: the study)
# Exit 0 = every test passes.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_2a2_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY, KN_E2_TEST_ENGINE_POP = "2000")
source(file.path(KT_STUDY, "R", "kn_guard.R"))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
# stage 2A-1 (its files, checked against its own code list)
source(kt_code_path("R/kn_ua_s2a_b_lib_Ver2.R"))
kub_load(KT_STUDY)
for (f in c("R/kn_ua_s2a_units_Ver2.R", "R/kn_ua_s2a_tables_Ver2.R", "R/kn_ua_s2a_score_Ver2.R", "R/kn_ua_zsheet_Ver2.R")) sys.source(kt_code_path(f), globalenv())
# stage 2A-2
source(kt_code_path("R/kn_ua_2a2_b_lib_Ver2.R"))
kub22_source(KT_STUDY)
for (f in c("R/kn_ua_2a2_tables_Ver2.R", "R/kn_ua_2a2_units_Ver2.R", "R/kn_ua_2a2_zsheet_Ver2.R", "R/kn_ua_2a2_score_Ver2.R")) sys.source(kt_code_path(f), globalenv())
for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
quiet <- function(x) invisible(utils::capture.output(x))
NB <- 200L

# ---- the made-up study ---------------------------------------------------------------------------------------------------------------------------

code <- unique(c(kub_code_files("tables"), kub_code_files("units"), kub_code_files("score"), kub_code_files("zsheet"), kub_code_files("det2"), KUA2_FIT_CODE, KUA2_FC_CODE,
                 KUA2$s1_list, KUA2$spec_file, "results_local/ua/code/code_set_ua_s2a_D.txt",
                 kub22_code_files(KT_STUDY, "tables"), kub22_code_files(KT_STUDY, "units"), kub22_code_files(KT_STUDY, "score"), kub22_code_files(KT_STUDY, "zsheet"),
                 KUA22_FIT_CODE, KUA22_FC_CODE, kua22_deps("fit"), kua22_deps("fc"), KUA22$pinned_list, KUA22$spec_file, "R/kn_ua_zsheet_Ver2.R", "R/kn_split_guard_check.R",
                 "scripts/kn_static_check.sh", "hpc/env.sh", "hpc/study_path.sh", "hpc/ua_2a2_settings_Ver2.sh", "hpc/ua_2a2_submit_Ver2.sh", "hpc/ua_2a2_array_task_Ver2.sh", "hpc/ua_2a2_job_Ver2.sh"))
code <- code[file.exists(vapply(code, kt_code_path, ""))]
fs <- kt_fake_study(code, fs = file.path(normalizePath(tempdir()), "kt22_e2e"))
S <- KL2G$src
root <- file.path(fs, "results_hpc", "ua", "ua_s2a_20261225")
root22 <- file.path(fs, "results_hpc", "ua", "ua_s2a2_20261226")
s1_root <- file.path(fs, "results_hpc", "ua", "ua_s1_20261225")
gap_root <- file.path(fs, KUS$gap_root)
dir.create(root22, recursive = TRUE, showWarnings = FALSE)

ids <- data.frame(id = sprintf("e2_%02d", 1:8), ua_group = rep(c("pool3", "stageC_old", "bg-G", "bg-MG"), each = 2L), stringsAsFactors = FALSE)
w <- function(x, f) { dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, file.path(fs, f), sep = "\t", quote = FALSE, row.names = FALSE) }
w(data.frame(population_id = c(paste0("pop_", 1:8), "pop_s"), split = c(rep("development", 8), "sealed")), "design/tables/populations.tsv")
w(data.frame(dataset_id = c(ids$id, "kt_sealed"), population_id = c(paste0("pop_", 1:8), "pop_s"), split = c(rep("development", 8), "sealed")), "design/tables/datasets.tsv")
kt_guard(fs)
kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))

abs_ <- function(p) file.path(fs, p)
stored_record <- function(f, rec, data_sha) kt_store(f, rec, list(`cmp:input_sha256:dataset` = data_sha, node = "made_up_node"))
# One data set: the data, at the true arm the fit, K0, N, T and the target and the stored unit record (as the 2A-1 test), at the default rate the fit, K0 and N, and the truth object.
make_one <- function(i) {
  id <- ids$id[i]; g <- ids$ua_group[i]; coupled <- g == "stageC_old"; own <- !coupled
  counts <- if (i %% 2L == 1L) kt_counts_off() else kt_counts_in()
  counts[, 2L] <- counts[, 2L] + (seq_len(nrow(counts)) * i) %% 7
  beta <- 5e-5; design <- sprintf("T2-i%d-d%d", (i - 1L) %% 3L + 1L, (i - 1L) %% 2L + 1L)
  k_root <- if (own) S$run2 else S$stagec; n_root <- if (own) S$run2 else S$a4cpl; data_root <- if (own) S$own_data else S$stagec
  seed_key <- paste0("fit|", id, "|karst|default"); seed <- kn_run2_seed(seed_key)
  res <- kn_e2_run_karst(list(train = list(counts = counts), seed = seed, seed_key = seed_key, beta = beta), list())
  data_sha <- kt_store(file.path(abs_(data_root), "datasets", "made_up", paste0(id, ".rds")), list(dataset_id = id, counts = counts))
  fit_rec <- list(dataset_id = id, seed = seed, seed_key = seed_key, beta_given = beta, minobs = res$minobs, map = res$map, extra = res$extra, state = if (coupled) res$state else NULL)
  fit_id <- paste0(id, "__fit__karst__default__none")
  fit_sha <- kt_store(file.path(abs_(k_root), "fits", "karst", "lit1", paste0(fit_id, ".rds")), fit_rec)
  parent <- kl2g_parent(counts); keys <- kn_run2_fc_seed_keys(id); seeds <- kn_run2_seed(keys)
  u <- unique(c(as.character(res$map$k), names(parent)))
  fit_true <- stats::setNames(0.31 + 0.9 * ((seq_along(u) * 0.6180339 + i / 17) %% 1), u)
  f0 <- sum(kn_e2_on(parent, u) * fit_true) / sum(kn_e2_on(parent, u))
  maps <- list(karst = res$map[, c("k", "mean")], ref_true_landscape = data.frame(k = u, mean = unname(fit_true), stringsAsFactors = FALSE), ref_neutral = data.frame(k = u, mean = f0, stringsAsFactors = FALSE))
  short <- c(karst = "K0", ref_true_landscape = "T", ref_neutral = "N")
  arm_of <- c(karst = "oracle", ref_true_landscape = "both", ref_neutral = "oracle")
  root_of <- function(m) if (m == "ref_neutral") n_root else k_root
  run <- function(m, map, arm, fit_id, fit_sha) {
    e <- kn_e2_engine(map, parent, beta, KR2$horizons, seeds, keys, extra = if (m == "karst") list() else list(f0 = f0))
    c(list(dataset_id = id, method = m, arm = arm, variant = "none", beta_fit = beta, beta_forecast = beta, fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE),
           seeds = seeds, seed_keys = keys, run_status = "ok"), e)
  }
  recs <- list(); shas <- c(); fc_id <- c()
  for (m in names(maps)) {
    r <- run(m, maps[[m]], "oracle", fit_id, fit_sha)
    recs[[short[[m]]]] <- r; fc_id[[short[[m]]]] <- paste0(id, "__fc__", m, "__", arm_of[[m]], "__none")
    shas[[short[[m]]]] <- stored_record(file.path(abs_(root_of(m)), "forecasts", m, "lit1", paste0(fc_id[[short[[m]]]], ".rds")), r, data_sha)
  }
  # the default rate: another fit, K0 and N. Own: all in package E's folder. Coupled: K0 and N in the folder of the earlier study's units, the fit record in the folder of the coupled fits (as on the HPC)
  d_root <- if (own) S$run2 else S$a4cpl; fit_home <- if (own) S$run2 else S$stagec
  res_d <- res                                                                 # the same fit again, as its own record under the default arm
  dfit_id <- paste0(id, "__fit__karst__default__default")
  dfit_sha <- kt_store(file.path(abs_(fit_home), "fits", "karst", "lit1", paste0(dfit_id, ".rds")),
                       list(dataset_id = id, seed = seed, seed_key = seed_key, beta_given = beta, minobs = res_d$minobs, map = res_d$map, extra = res_d$extra, state = if (coupled) res_d$state else NULL))
  for (m in c("karst", "ref_neutral")) {
    map <- if (m == "karst") res_d$map[, c("k", "mean")] else data.frame(k = unique(c(as.character(res_d$map$k), names(parent))), mean = f0, stringsAsFactors = FALSE)
    stored_record(file.path(abs_(d_root), "forecasts", m, "lit1", paste0(id, "__fc__", m, "__default__none.rds")), run(m, map, "default", dfit_id, dfit_sha), data_sha)
  }
  # the target record: irregular true counts, one karyotype of the start missing from them
  cells_of <- function(h) { x <- stats::setNames(floor(40 + 900 * ((seq_along(u) * 0.4142135 + h / 37 + i / 11) %% 1)), u); x[length(u)] <- 0; x }
  tg <- list(dataset_id = id, parent = parent, U = u, ref_set = data.frame(karyotype = u, fitness = unname(fit_true), viable = TRUE, stringsAsFactors = FALSE), f0 = f0,
             horizons = stats::setNames(lapply(c(11, 26, 70), function(h) { x <- cells_of(h); draw <- stats::setNames(c(600, 40), u[1:2])
               list(target_day = h + 1L, scored_forecast = TRUE, draw = draw, truth_on_U = x, truth_out_cells = 3, truth_out_karyotypes = 1L, S_size = length(u) + 1L, truth_cells = sum(x) + 3) }), c("11", "26", "70")),
             unscored_horizons = character(0))
  tf <- ke4_target_file(abs_(k_root), list(rate_id = "lit1", dataset_id = id)); dir.create(dirname(tf), recursive = TRUE, showWarnings = FALSE); saveRDS(tg, tf)
  # the truth object: every karyotype of the counts and of both fits
  nodes_k <- unique(c(rownames(counts), as.character(res$map$k), as.character(res_d$map$k)))
  have <- nodes_k %in% rownames(counts)
  c0 <- ifelse(have, counts[match(nodes_k, rownames(counts)), 1L], 0); c1 <- ifelse(have, counts[match(nodes_k, rownames(counts)), 2L], 0)
  fitness <- 0.31 + 0.9 * ((seq_along(nodes_k) * 0.7320508 + i / 13) %% 1)
  truth <- list(dataset_id = id, base_id = as.character(100L + i), condition_id = "c1", rate_level = "lit1", generator = "made_up", design_id = design, truth_valid = TRUE, component_class = NULL,
                patches_crossed = NA_real_, nodes = data.frame(karyotype = nodes_k, distance = ifelse(c0 + c1 > 0, 0L, 1L), count_t0 = c0, count_t1 = c1, in_benchmark = TRUE, partner = FALSE,
                                                               fitness = fitness, rate = fitness - 0.2, multiplier = 1, dominant = NA_integer_, stringsAsFactors = FALSE))
  kt_store(file.path(abs_(k_root), "truths", "truth", "lit1", paste0(id, "__truth.rds")), list(dataset_id = id, status = "ok", truth = truth))
  # the stored unit record of the earlier studies and the records of stage 1 and of the gap experiment
  th <- ke4_target_horizons(tg)
  mem <- do.call(rbind, lapply(c("K0", "T", "N"), function(m) { x <- ka4u_units_of(recs[[m]], th$target, th$scored, NULL); x$member <- m; x$source_member <- m; x$forecast_id <- fc_id[[m]]; x$truth_valid <- TRUE; x }))
  urow <- paste0(id, "__units")
  unit_sha <- kt_store(file.path(abs_(S[[if (own) "a4own" else "a4cpl"]]), "a4_units_u1", "lit1", paste0(urow, ".rds")),
                       list(dataset_id = id, records = list(list(arm = "oracle", members = mem, checks = data.frame(member = c("K0", "T", "N"), done = TRUE, stringsAsFactors = FALSE))),
                            inputs = stats::setNames(c(shas[["K0"]], shas[["T"]], shas[["N"]]), c("record:K0:oracle", "record:T:oracle", "record:N:oracle"))))
  old <- function(member, variant, method, sources, map) {
    e <- kn_e2_engine(map, parent, beta, KR2$horizons, seeds, keys)
    e$engine$settings <- KE2$abm; e$engine$test_override <- FALSE
    c(list(dataset_id = id, method = method, member = member, arm = "oracle", variant = variant, beta_fit = beta, beta_forecast = beta, fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha),
           seeds = seeds, seed_keys = keys, run_status = "ok", sources = sources), e)
  }
  kt_store(kus_fc_file(s1_root, "Ng0", "lit1", id), old("Ng0", "F-UA-s1-Ng0", "ref_neutral", data.frame(role = c("K", "N"), sha256 = c(shas[["K0"]], shas[["N"]])),
                                                       data.frame(k = u, mean = kl2g_fill(res$map[, c("k", "mean")], parent), stringsAsFactors = FALSE)))
  if (g %in% c("pool3", "stageC_old")) kt_store(kn_run2_out_file(gap_root, list(kind = "forecast", method = "Kfill", rate_id = "lit1", row_id = kl2g_row_id(id, "Kfill"))),
                                                old("Kfill", "F-L2d-gap-Kfill", "karst", data.frame(role = "K", sha256 = shas[["K0"]]), kl2g_kfill_map(res$map[, c("k", "mean")], parent)))
  data.frame(dataset_id = id, population_id = paste0("pop_", i), base_seed = as.character(100L + i), condition_id = "c1", set = "made_up", rate_id = "lit1", generator = "made_up", design_id = design,
             split = "development", cutoff_day = "11", n_tp = "2", beta_own = format(beta, digits = 17), group = if (g == "pool3") "iso" else if (coupled) "cpl" else g,
             level = if (coupled) "str" else NA_character_, event = "no", seeds = "old", twin = "no", row_id = urow, own = own, stringsAsFactors = FALSE)
}

# ---- stage 2A-1 on it ------------------------------------------------------------------------------------------------------------------------------

det_dir <- file.path(fs, "build", "ua_det")
pilot <- file.path(fs, "design", "tables", "ua_pilot_360.tsv")
gate <- function(name, lines) { dir.create(file.path(fs, "log"), showWarnings = FALSE); writeLines(lines, file.path(fs, "log", name)) }
ok_2a1 <- FALSE
kt_block("stage 2A-1 on the made-up study", {
  rows <- do.call(rbind, lapply(seq_len(nrow(ids)), make_one))
  for (which in c("own", "cpl")) {
    z <- rows[rows$own == (which == "own"), setdiff(names(rows), "own")]
    tabs <- file.path(fs, S[[c(own = "a4own", cpl = "a4cpl")[[which]]]], "tables"); tf <- file.path(tabs, S$units_table[[which]])
    dir.create(tabs, recursive = TRUE, showWarnings = FALSE); kn_run2_write_tsv(z, tf)
    kn_run2_write_tsv(data.frame(role = "output", file = basename(tf), sha256 = kn_run2_sha256(tf)), file.path(tabs, S$units_manifest[[which]]))
  }
  w(rbind(data.frame(slot = 1:8, ua_group = ids$ua_group, dataset_id = ids$id, rate_id = "lit1", design_id = rows$design_id, beta_own = rows$beta_own, split = "development", stringsAsFactors = FALSE),
          data.frame(slot = 9, ua_group = "pool3", dataset_id = NA, rate_id = "lit1", design_id = "T2-i1-d1", beta_own = rows$beta_own[1], split = "development")), "design/tables/ua_pilot_360.tsv")
  pilot_sha <- kn_run2_sha256(pilot)
  quiet(kub_make_tables(fs, root, pilot, pilot_sha, s1_root, gap_root, c(pool3 = 1L, stageC_old = 1L, `bg-G` = 1L, `bg-MG` = 1L)))
  man <- kub_manifest(root)
  quiet(kua2_det_build(file.path(fs, "src", "kn_ua_det.cpp"), det_dir, det_dir))
  tab <- function(n) kub_man_table(root, n)
  run_table <- function(name, fun) { f <- file.path(root, "tables", name); for (i in seq_len(nrow(tab(name)))) quiet(fun(f, i)) }
  outs <- man$file[man$role == "output"]
  for (n in grep("bundle_lib", outs, value = TRUE)) run_table(n, function(f, i) kua2_fit_task(fs, root, f, i))
  for (n in grep("_fc_", outs, value = TRUE)) run_table(n, function(f, i) kua2_fc_task(fs, root, f, i, det_dir))
  for (i in sort(unique(kub_man_table(root, "tasks_ua_s2a_units.tsv")$task))) quiet(kub_units_task(fs, root, "u1", file.path(root, "tables", "tasks_ua_s2a_units.tsv"), i))
  det_lib <- kua2_det_manifest(det_dir)[["lib"]]
  w(data.frame(toy = c("t1", "t2"), pass = c(TRUE, TRUE), det_lib_sha256 = det_lib), "results_hpc/ua/ua_s2a_20261225/det_checks/V1/v1_summary.tsv")
  quiet(kua2_v2_task(fs, root, file.path(root, "tables", "tasks_ua_s2a_v2.tsv"), n_need = 4L, line = 3L))
  v2f <- file.path(root, "det_checks", "V2", "v2_summary.tsv"); v2 <- kl2g_read_plain(v2f)
  v2$outcome <- "passed once the cause is explained in writing"; kn_run2_write_tsv(v2, v2f)
  cause <- file.path(fs, "cause.txt"); writeLines(c("made up", "K0: a made-up cause"), cause)
  writeLines("# made-up draw", file.path(fs, "R", "kn_fake_draw.R"))
  gate("gate_ua_s2a_spec.txt", c("PASS", paste0(KUA2$spec_sha256, "  design/D_UA_STAGE2A_r3.md")))
  gate("gate_ua_s2a_code.txt", c("PASS", paste0(kn_run2_sha256(file.path(fs, KUB$list)), "  ", KUB$list)))
  gate("gate_ua_s2a_det2.txt", c("PASS", det_lib)); gate("gate_ua_s2a_g1.txt", c("PASS", "f1c=yes"))
  gate("gate_ua_s1_pilot.txt", c("PASS", pilot_sha, paste0(kn_run2_sha256(file.path(fs, "R", "kn_fake_draw.R")), "  R/kn_fake_draw.R")))
  quiet(kub_score(fs, root, "u1", "next", "yes", n_boot = NB, v2_cause = cause))
  kt_ok("2A-1: scored 8 data sets", file.exists(file.path(root, "score", "ua_manifest.tsv")))
  ok_2a1 <<- TRUE
})
if (!ok_2a1) quit(status = if (kt_done() == 0L) 0L else 1L)

# ---- stage 2A-2: the code list, the tables -----------------------------------------------------------------------------------------------------------

sha_line <- function(f) paste0(kn_run2_sha256(file.path(fs, f)), "  ", f)
list_files <- code[!grepl("^results_local/ua/code/code_set_ua_2a2", code)]
writeLines(vapply(sort(list_files, method = "radix"), sha_line, ""), file.path(fs, KUB22$list))
writeLines(sha_line(KUB22$list), file.path(fs, sub("\\.txt$", ".sha256", KUB22$list)))

libs <- kub22_libs(fs)
tab22 <- function(n) kub22_table(root22, n)
man <- NULL
kt_block("tables of the main mode", {
  away <- paste0(root, "/score/ua_manifest.tsv")
  file.rename(away, paste0(away, ".aside"))
  kt_stops("tables: without the scoring of 2A-1 they are refused", quiet(kub22_make_main(fs, root22, libs, n_datasets = 8L)), "scoring of 2A-1")
  file.rename(paste0(away, ".aside"), away)
  kt_stops("tables: another number of data sets than the pilot's is refused", quiet(kub22_make_main(fs, root22, libs)), "338 pilot data sets")
  bf <- kua2_bundle_file(root, "lit1", "e2_01")
  kt_altered(bf, function(r) { r$F <- r$F + 1; r }, function(sha) kt_stops("10.6 a: a bundle other than the unit record of 2A-1 read", quiet(kub22_make_main(fs, root22, libs, n_datasets = 8L)), "differs from what the unit record"))
  rf <- kua2_fc_file(root, "K0m", "det", "lit1", "e2_02")
  raw <- readBin(rf, "raw", file.size(rf)); saveRDS(within(readRDS(rf), run_status <- "x"), rf)
  kt_stops("10.6 a: a record that differs from its run record", quiet(kub22_make_main(fs, root22, libs, n_datasets = 8L)), "differs from its run record")
  writeBin(raw, rf)
  kt_ok("nothing was written by the refused runs", !file.exists(file.path(root22, "tables")))
  out <- utils::capture.output(kub22_make_main(fs, root22, libs, n_datasets = 8L))
  man <<- kub22_manifest(root22, "main")
  outs <- man$file[man$role == "output"]
  u <- tab22("tasks_ua_s2a2_units.tsv")
  kt_ok("tables: the units table: 8 data sets; made again (10.6 b) 5 own and 2 coupled; 50 draws for the main sets", nrow(u) == 8L && sum(u$again == "yes") == 7L && sum(u$draws50 == "yes") == 4L)
  nr <- function(name) as.integer(man$sha256[man$role == "rows" & man$file == name])
  kt_ok("tables: the plan of the new forecasts", nr("tasks_ua_s2a2_fc_K0m-z_abm5.tsv") == 8L && nr("tasks_ua_s2a2_fc_F1b-m-z.tier_det.tsv") == 8L && nr("tasks_ua_s2a2_fc_K0m-p50_det.tsv") == 4L &&
          nr("tasks_ua_s2a2_timing_fc_F1b-m_det.tsv") == 7L && nr("tasks_ua_s2a2_fc_F1b-m_det.tsv") == 7L && !any(grepl("abm20|abm50|_r20_", outs)))
  a <- tab22("tasks_ua_s2a2_fc_K0m_det.tsv"); z <- tab22("tasks_ua_s2a2_fc_K0m-z_det.tsv"); p <- tab22("tasks_ua_s2a2_fc_K0m-p_det.tsv")
  kt_ok("tables: a remake carries the old record's sha256, draw arms the draws'", all(!is.na(a$o_sha)) && all(is.na(z$o_sha)) && all(!is.na(p$draws_sha)) && all(is.na(z$draws_sha)) && all(!is.na(z$bundle_sha)))
  kt_ok("tables: bundle tables for the three fits", all(vapply(names(KUA22$fit_args), function(f) sum(grepl(paste0("^tasks_ua_s2a2_bundle_", f, "_lib"), outs)) >= 1L, NA)))
  def <- kl2g_read_plain(file.path(root22, "tables", "ua_s2a2_default_stored.tsv"))
  kt_ok("tables: the stored default-rate records are listed, all stored (T is the record of both arms)", nrow(def) == 24L && all(def$state == "stored"))
  cp <- def$role == "fit_K0" & def$dataset_id %in% u$dataset_id[u$coupled == "yes"]; ow <- def$role == "fit_K0" & def$dataset_id %in% u$dataset_id[u$coupled == "no"]
  b <- kub22_bind(lapply(grep("^tasks_ua_s2a2_bundle_default_lib", outs, value = TRUE), function(n) tab22(n)))
  kt_ok("fit folder: own in the K0 record's folder, coupled in the folder of the coupled fits", all(def$fit_root[ow] == S$run2) && all(def$fit_root[cp] == S$stagec) && all(def$root[cp] == S$a4cpl) &&
          all(b$fit_root[b$dataset_id %in% u$dataset_id[u$coupled == "yes"]] == S$stagec) && all(b$k_root[b$dataset_id %in% u$dataset_id[u$coupled == "yes"]] == S$a4cpl))
  row <- as.list(u[u$coupled == "yes", ][1L, ])
  ff <- kua2_record_file(fs, S$stagec, "fit", "karst", "lit1", paste0(row$dataset_id, "__fit__karst__default__default"))
  file.rename(paste0(ff, ".run.tsv"), paste0(ff, ".run.aside"))
  x <- kub22_default_of(fs, row, libs)
  kt_ok("fit folder: a fit in neither folder is in the list of what is missing", x$state[x$role == "fit_K0"] == "fit missing" && is.na(x$fit_root[x$role == "fit_K0"]) && x$state[x$role == "N"] == "stored")
  file.rename(paste0(ff, ".run.aside"), paste0(ff, ".run.tsv"))
  other <- kua2_record_file(fs, S$a4cpl, "fit", "karst", "lit1", paste0(row$dataset_id, "__fit__karst__default__default"))
  kt_store(other, list(dataset_id = row$dataset_id, made_up = "another fit of the same id"))
  x <- kub22_default_of(fs, row, libs)
  kt_ok("fit folder: a file of another sha256 in the K0 record's folder is passed over", x$fit_root[x$role == "fit_K0"] == S$stagec && x$state[x$role == "fit_K0"] == "stored")
  unlink(c(other, paste0(other, ".run.tsv")))
  kt_ok("tables: the screen holds counts", !any(grepl("\\d\\.\\d{4}", out)))
  kt_stops("tables: a written label is never overwritten", quiet(kub22_make_main(fs, root22, libs, n_datasets = 8L)), "exist already")
})

# ---- part A's bundles and forecasts from these tables, the units ------------------------------------------------------------------------------------------

run_table <- function(name, fun) { f <- file.path(root22, "tables", name); for (i in seq_len(nrow(tab22(name)))) quiet(fun(f, i)) }
fit <- function(f, i) kua22_fit_task(fs, root22, f, i)
fc <- function(f, i) kua22_fc_task(fs, root, root22, f, i, det_dir)
kt_block("bundles and forecasts of 2A-2", {
  outs <- man$file[man$role == "output"]
  for (n in grep("_bundle_", outs, value = TRUE)) run_table(n, fit)
  for (n in grep("^tasks_ua_s2a2_timing_fc_", outs, value = TRUE)) run_table(n, fc)
  for (n in grep("^tasks_ua_s2a2_fc_", outs, value = TRUE)) run_table(n, fc)
  kt_ok("every remake of K0m and F1b-m is completed", file.exists(kua22_fc_file(root22, "K0m", "det", "lit1", "e2_01", "true")) && file.exists(paste0(kua22_fc_file(root22, "F1b-m", "abm5", "lit1", "e2_08", "true"), ".run.tsv")))
})

cells <- expand.grid(condition_id = "c1", design_id = sprintf("T2-i%d-d%d", rep(1:3, 2), rep(1:2, each = 3)), generator = "made_up", measure = "fit", rate_set = "main", label = "made_up", stringsAsFactors = FALSE)
cells <- unique(cells)
units_tab <- file.path(root22, "tables", "tasks_ua_s2a2_units.tsv")
rec <- NULL; U <- NULL; absent <- NULL
kt_block("units of 2A-2", {
  kt_stops("units: a tag of another form is refused", kub22_units_task(fs, root22, "v1", units_tab, 1L, cells), "u followed by digits")
  out <- character(0)
  for (i in 1:8) out <- c(out, utils::capture.output(kub22_units_task(fs, root22, "u1", units_tab, i, cells)))
  U <<- tab22("tasks_ua_s2a2_units.tsv")
  rec <<- lapply(seq_len(nrow(U)), function(i) readRDS(kub22_units_file(root22, "u1", U$rate_id[i], U$dataset_id[i])))
  kt_ok("units: 8 records; the screen holds counts and no value", length(rec) == 8L && !any(grepl("\\d\\.\\d{3}", out[!grepl("code hash", out)])))
  r <- rec[[which(U$dataset_id == "e2_01")]]
  want <- kub22_members(U$members[U$dataset_id == "e2_01"])
  kt_ok("units: every member of the data set, three days each", setequal(unique(r$members$member), paste(want$arm, want$engine, sep = "@")) && all(table(r$members$member) == 3L))
  kt_ok("units: all runs completed and every score finite", all(r$state$completed) && all(r$members$status == "ok") && all(is.finite(r$members$log_score)) && all(r$members$fm_ok))
  m <- function(a, e, col) r$members[[col]][r$members$arm == a & r$members$engine == e]
  kt_ok("units: the remake of K0m scores as the record of 2A-1", kt_close(m("K0m", "det", "log_score"), { x <- readRDS(kub_units_file(root, "u1", "lit1", "e2_01")); x$members$log_score[x$members$arm == "K0m" & x$members$engine == "det"] }, 0))
  kt_ok("units: distances seeded, the same start gives the same own and all distance", kt_close(m("N", "abm5", "d_own"), m("N", "abm5", "d_all"), 0) && all(m("N", "abm5", "d_still") == 0))
  kt_ok("units: K_h of every arm with a map, F-a of both branches, no map accuracy in this mode", all(c("K0", "K0m", "K0m-z", "F1b-m-z", "K0m-p", "N", "T") %in% r$kh$arm) && setequal(r$fa$branch, 1:2) && is.null(r$map_acc) && r$land_valid)
  kt_ok("units: the lost mass of DET and n_draw of the draw arms", all(is.finite(m("K0m-p", "det", "lost"))) && all(m("K0m-p", "det", "n_draw") == 20L) && all(m("K0m-p", "det", "n_live") <= 20L) && all(is.na(m("K0m", "abm5", "lost"))))
  kt_ok("units: a second run keeps the record", any(grepl("EXISTS", utils::capture.output(kub22_units_task(fs, root22, "u1", units_tab, 1L, cells)))))
})

kt_block("units: checks that stop", {
  ctx <- kub22_units_ctx(fs, root22, "u1", "main", cells)
  row <- as.list(U[U$dataset_id == "e2_01", ]); unit <- function(r = row) kub22_unit_record(r, ctx)
  nf <- kua22_fc_file(root22, "K0m-z", "det", "lit1", "e2_01", "true")
  kt_altered(nf, function(r) { r$code_hash <- "other"; r }, function(sha) kt_stops("units: a forecast of another code version", unit(), "another code version"))
  kt_altered(nf, function(r) { r$sources$sha256[r$sources$role == "bundle"] <- "other"; r }, function(sha) kt_stops("units: a forecast from another bundle", unit(), "another bundle"))
  kt_altered(kua2_fc_file(root, "K0m", "abm5", "lit1", "e2_01"), function(r) { r$run_status <- "x"; r }, function(sha) kt_stops("units: a record of 2A-1 other than the table step's", unit(), "differs from the one of the table step"))
  kt_altered(nf, function(r) { r$map$mean[1L] <- r$map$mean[1L] + 1e-6; r }, function(sha) kt_stops("units: one map on the two engines", unit(), "another map on the two engines"))
  orig <- kua22_distances
  assign("kua22_distances", function(dataset_id, h, key_arm, engine, ...) { if (engine == "det" && key_arm == "K0m-z") stop("made-up: no mass"); orig(dataset_id, h, key_arm, engine, ...) }, globalenv())
  u <- tryCatch(unit(), finally = assign("kua22_distances", orig, globalenv()))
  m <- u$members[u$members$arm == "K0m-z" & u$members$engine == "det", ]; o <- u$members[u$members$arm == "K0m" & u$members$engine == "det", ]
  kt_ok("S1: a failed distance keeps its message in the record; the score stays", nrow(m) == 3L && all(m$d_error == "made-up: no mass") && all(is.na(m$d_own)) && all(is.finite(m$log_score)) && all(is.na(o$d_error)) && all(is.finite(o$d_own)))
})

# ---- the sheet of branch 1 and the scoring ------------------------------------------------------------------------------------------------------------

kt_block("the check sheet of branch 1", {
  z <- NULL; quiet(z <- kub22_zsheet(fs, root22))
  kt_ok("sheet: written with a verdict on s_floor", file.exists(file.path(root22, "zsheet_b1", "ua_z_verdict.tsv")) && z$verdict$rung_Z_b1[z$verdict$denominator == "s_floor"] == "read")
  per <- kl2g_read_plain(file.path(root22, "zsheet_b1", "ua_z_data_sets.tsv"))
  b <- readRDS(kua2_bundle_file(root, "lit1", "e2_01"))
  cells_on <- as.numeric(per$n_cells[per$dataset_id == "e2_01" & per$denominator == "s_floor" & per$stratum == "all"])
  nodes <- as.numeric(per$n_node[per$dataset_id == "e2_01" & per$denominator == "s_floor" & per$stratum == "all"])
  kt_ok("sheet: the nodes and starting cells of the map only", nodes == sum(b$nodes$on_rd) && cells_on == sum(b$nodes$cells_p0[b$nodes$on_rd]) && cells_on < sum(b$parent))
  kt_stops("sheet: written once", quiet(kub22_zsheet(fs, root22)), "written once")
})

score <- function(..., set = "main", g = "own") { r <- NULL; out <- utils::capture.output(r <- kub22_score(fs, root22, "u1", set, g, n_boot = NB, ...)); list(r = r, out = out) }
res <- NULL
kt_block("the scoring of the main set", {
  code_gate <- c("PASS", paste0(kn_run2_sha256(file.path(fs, KUB22$list)), "  ", KUB22$list))
  gate("gate_ua_s2a2_spec.txt", c("PASS", "another spec"))
  kt_stops("scorer: a spec gate that does not hold the spec's sha256", score(), "does not hold")
  gate("gate_ua_s2a2_spec.txt", c("PASS", paste0(KUA22$spec_sha256, "  design/D_UA_STAGE2A2_r4.md")))
  kt_stops("scorer: without the code gate", score(), "the code gate is missing")
  gate("gate_ua_s2a2_code.txt", c("FAIL", code_gate[-1L]))
  kt_stops("scorer: a code gate that does not start with PASS", score(), "does not start with PASS")
  gate("gate_ua_s2a2_code.txt", code_gate)
  gate("gate_ua_s2a_det2.txt", c("PASS", "another library"))
  kt_stops("scorer: the DET gate of another library", score(), "does not hold")
  gate("gate_ua_s2a_det2.txt", c("PASS", kua2_det_manifest(det_dir)[["lib"]]))
  zf <- file.path(root22, "zsheet_b1"); file.rename(zf, paste0(zf, ".aside"))
  kt_stops("scorer: without the sheet of branch 1", score(), "check sheet of branch 1")
  file.rename(paste0(zf, ".aside"), zf)
  uf <- kub22_units_file(root22, "u1", "lit1", "e2_03"); file.rename(uf, paste0(uf, ".aside"))
  kt_stops("scorer: a unit record short stops before any is read", score(), "1 of 8 unit records are absent")
  file.rename(paste0(uf, ".aside"), uf)
  ff <- kua22_fc_file(root22, "F1b-m-z", "abm5", "lit1", "e2_02", "true"); file.rename(ff, paste0(ff, ".aside"))
  kt_stops("scorer: an absent planned record stops", score(), "1 planned records are absent")
  file.rename(paste0(ff, ".aside"), ff)
  kt_altered(ff, function(r) { r$q[["11"]] <- r$q[["11"]] * 0.5; r }, function(sha) kt_stops("scorer: a record changed after its unit record", score(), "changed after its unit record"))
  one <- kub22_units_file(root22, "u1", U$rate_id[1L], U$dataset_id[1L])
  kt_altered(one, function(r) { r$manifest_sha <- "other"; r }, function(sha) kt_stops("scorer: a unit record of another manifest", score(), "another manifest"))
  kt_altered(one, function(r) { r$code_hash <- "other"; r }, function(sha) kt_stops("scorer: a unit record of another code version", score(), "another code version"))
  two <- kub22_units_file(root22, "u1", U$rate_id[2L], U$dataset_id[2L])
  fail_it <- function(r) { r$state$run_status[r$state$arm == "K0m-z" & r$state$engine == "det"] <- "error"; r }
  kt_altered(one, fail_it, function(sha) kt_altered(two, fail_it, function(sha2) kt_stops("scorer: above 5% failures a decision file is needed", score(), "more than 5% failures")))
  kt_altered(one, function(r) { j <- r$members$arm == "K0m" & r$members$engine == "abm5"; r$members$log_score[j] <- r$members$log_score[j] + 1e-9; r }, function(sha)
    kt_stops("10.6 c: a log score row other than 2A-1's stops the work", score(), "check 10.6 \\(c\\) fails"))
  mf <- kua22_fc_file(root22, "K0m", "abm5", "lit1", "e2_01", "true"); file.rename(mf, paste0(mf, ".aside"))
  kt_stops("S3: scorer: a remake of 10.6 b that is absent stops", score(), "10.6 \\(b\\): 1 of 28 remakes have no completed run record")
  file.rename(paste0(mf, ".aside"), mf)
  kt_altered(mf, function(r) { r$code_hash <- "other"; r }, function(sha) kt_stops("S3: scorer: a remake of another code version stops", score(), "a remake is not of this code"))
  kt_ok("scorer: nothing was written by the refused runs", !file.exists(file.path(root22, "score_main")) && !file.exists(file.path(root22, "score_main.partial")))
  res <<- score()
  out <- file.path(root22, "score_main")
  kt_ok("10.6 c: the rows of 2A-1 are given again within 1e-12", file.exists(file.path(out, "ua_repro.tsv")) && nrow(kl2g_read_plain(file.path(out, "ua_repro.tsv"))) == 16L)
  want <- c("ua_ls", "ua_diff", "ua_diff_by_day", "ua_fig2d", "ua_w1", "ua_w1_diff", "ua_per_major", "ua_start_share", "ua_lost", "ua_sel", "ua_sel_by_day", "ua_by_rate", "ua_forms", "ua_fa", "ua_draws",
            "ua_steps", "ua_guardrails", "ua_v3", "ua_trigger", "ua_config", "ua_d_i", "ua_guard52", "ua_beside_design", "ua_beside_bins", "ua_counts", "ua_failures", "ua_close_pairs", "ua_draws_without_population", "kh/ua_kh")
  kt_ok("scorer: its tables, the sheet and no partial folder", all(file.exists(file.path(out, c(paste0(want, ".tsv"), "ua_sheet.txt", "ua_manifest.tsv")))) && !file.exists(file.path(root22, "score_main.partial")))
  kt_ok("scorer: the screen holds words and counts, no value", !any(grepl("\\d\\.\\d{4}", res$out[!grepl("hash|sha256", res$out)])))
  read <- function(n) kl2g_read_plain(file.path(out, paste0(n, ".tsv")))
  ls <- read("ua_ls"); d <- read("ua_diff"); st <- read("ua_steps"); g <- read("ua_guardrails"); cf <- read("ua_config"); tr <- read("ua_trigger")
  x <- rec[U$pilot_set == "pilot_cpl_old15"]
  hand <- median(vapply(x, function(r) mean(r$members$log_score[r$members$arm == "F1b-m-z" & r$members$engine == "det"]), 0))
  kt_ok("scorer: the log score of a set is the median over bases of the mean unit score", kt_close(as.numeric(ls$value[ls$set == "pilot_cpl_old15" & ls$engine == "det" & ls$arm == "F1b-m-z"]), hand, 1e-9))
  hand <- median(vapply(x, function(r) { q <- function(a) r$members$log_score[r$members$arm == a & r$members$engine == "abm5"]; mean(q("K0m-z") - q("K0m")) }, 0))
  kt_ok("scorer: a difference of the ladder", kt_close(as.numeric(d$D[d$set == "pilot_cpl_old15" & d$engine == "abm5" & d$arm == "K0m-z" & d$ref == "K0m"]), hand, 1e-9))
  kt_ok("scorer: with 2 bases nothing is read and nothing moves", all(d$word == "not read") && identical(cf$C, c("K0m", "F1b-m")) && all(st$current_after %in% c("K0m", "F1b-m")) && all(tr$trigger == "not read: V3 (Tao decides)") && all(tr$line50 == "not read") && all(read("ua_v3")$verdict == "not read"))
  mm <- read("ua_counts"); man_s <- kl2g_read_plain(file.path(out, "ua_manifest.tsv"))
  kt_ok("S3: the manifest of the scoring holds the sha256 of the 28 remakes", sum(man_s$role == "remake") == 28L && all(nchar(man_s$sha256[man_s$role == "remake"]) == 64L))
  kt_ok("scorer: F-b cannot be read, both readings are written", all(g$state[g$id == "F-b log score"] == "unreadable") && setequal(g$reading, c("own", "r3")) && all(st$decides[st$rung == "Z"] == "own"))
  sh <- readLines(file.path(out, "ua_sheet.txt"))
  kt_ok("scorer: the sheet names the steps, configurations and hashes", any(grepl("branch 1 rung Z", sh)) && any(grepl("## configurations", sh)) && any(sh == "rung Z of branch 1 is read (the sheet gives no answer)") && any(grepl("proposal for G2A2", sh)) && any(grepl("without a distance", sh)) && file.exists(file.path(out, "ua_no_distance.tsv")))
  kt_stops("scorer: a set of arms is scored once", score(), "scored once")
})

# ---- the default rate -----------------------------------------------------------------------------------------------------------------------------------

sdir <- file.path(root22, "score_main")
# A table of the main scoring changed, with the manifest to match; put back afterwards.
with_score_table <- function(name, change, use) {
  f <- file.path(sdir, paste0(name, ".tsv")); mf <- file.path(sdir, "ua_manifest.tsv")
  keep <- list(readLines(f), readLines(mf))
  on.exit({ writeLines(keep[[1L]], f); writeLines(keep[[2L]], mf) })
  kn_run2_write_tsv(change(kl2g_read_plain(f)), f)
  m <- kl2g_read_plain(mf); m$sha256[m$role == "output" & m$file == basename(f)] <- kn_run2_sha256(f); kn_run2_write_tsv(m, mf)
  use()
}
kt_block("the default rate", {
  kt_stops("default tables: --score must be a score folder of the root", quiet(kub22_make_default(fs, root22, file.path(root, "score"))), "score folder of --root")
  cf <- file.path(sdir, "ua_config.tsv"); keep <- readLines(cf); writeLines(sub("K0m", "K0m-z", keep), cf)
  kt_stops("default tables: a table of the scoring other than its manifest", quiet(kub22_make_default(fs, root22, sdir)), "differs from its manifest")
  writeLines(keep, cf)
  dt <- function(g = NULL) quiet(kub22_make_default(fs, root22, sdir, config_gate = g))
  none <- function() !any(grepl("_dfc_|units_default|manifest_default", list.files(file.path(root22, "tables"))))
  kt_stops("M4: default tables are refused while C1 and C2 are not fixed", dt(), "C1 and C2 are not fixed")
  gate("cfg_gate.txt", c("FAIL", "branch 1 K0m", "branch 2 F1b-m"))
  kt_stops("M4: a configuration gate that does not start with PASS", dt("log/cfg_gate.txt"), "does not start with PASS")
  gate("cfg_gate.txt", c("PASS", "branch 1 K0m-z", "branch 2 F1b-m"))
  kt_stops("M4: a configuration gate that names another arm", dt("log/cfg_gate.txt"), "does not name branch 1 K0m")
  gate("cfg_gate.txt", c("PASS", "branch 1 K0m"))
  kt_stops("M4: a configuration gate without a branch", dt("log/cfg_gate.txt"), "does not name branch 2 F1b-m")
  kt_stops("M4: a configuration gate that is absent", dt("log/no_such_gate.txt"), "configuration gate is missing")
  with_score_table("ua_config", function(x) { x$C[1L] <- "K0m-p50"; x$state <- "final"; x }, function()
    kt_stops("S4: a configuration with 50 draws is refused at the default rate before any table", dt(), "refused before any table is written"))
  kt_ok("M4, S4: nothing was written by the refused runs", none())
  cfg_ok <- data.frame(branch = 1:2, C = c("K0m", "F1b-m"), state = c("final", "final: draws stay out"))
  kt_ok("M4: with every state final no gate is needed", is.null(kub22_config_check(fs, cfg_ok, NULL)) && is.null(kub22_config_check(fs, transform(cfg_ok, state = c("final", "no 20-run part: no")), NULL)))
  gate("cfg_gate.txt", c("PASS", "branch 1 K0m and branch 2 F1b-m, as decided."))
  dt("log/cfg_gate.txt")
  ml <- kub22_manifest(root22, "default")
  kt_ok("M4: the manifest of the default tables holds the gate and its sha256", any(ml$role == "config_gate" & ml$sha256 == kn_run2_sha256(file.path(fs, "log", "cfg_gate.txt"))))
  m <- kub22_manifest(root22, "default")
  outs <- m$file[m$role == "output"]
  kt_ok("default tables: C1 and C2 on the default and the free-balance fit; no draws, so no K0 and N on DET", sum(grepl("^tasks_ua_s2a2_dfc_default_", outs)) == 2L && sum(grepl("^tasks_ua_s2a2_dfc_balance_free_", outs)) == 2L)
  for (n in grep("_dfc_", outs, value = TRUE)) run_table(n, fc)
  ut <- file.path(root22, "tables", "tasks_ua_s2a2_units_default.tsv")
  absent <<- kua22_bundle_file(root, root22, "initial_free", "lit1", "e2_02"); file.rename(absent, paste0(absent, ".aside"))
  for (i in 1:8) quiet(kub22_units_task(fs, root22, "u1", ut, i, cells))
  d <- readRDS(kub22_units_file(root22, "u1", "lit1", "e2_01", "default")); m <- readRDS(kub22_units_file(root22, "u1", "lit1", "e2_01"))
  kt_ok("default units stand in a folder of their own, with the map accuracy of the three fits", d$unit_mode == "default" && m$unit_mode == "main" && setequal(d$map_acc$fit, names(KUA22$fit_args)) && is.null(d$fa))
})
kt_block("the default rate: scoring", {
  kt_stops("S7: another reading of the guardrails than the main scoring's is refused", score(set = "default", g = "r3"), "differs from the reading that decided the main scoring \\(own\\)")
  st <- file.path(sdir, "ua_steps.tsv"); keep <- readLines(st); writeLines(c(keep, keep[length(keep)]), st)
  kt_stops("S7: a changed ua_steps of the main scoring is refused", score(set = "default"), "differs from its manifest")
  writeLines(keep, st)
  kt_stops("S2: an absent bundle of the default rate that is not declared stops", score(set = "default"), "1 planned bundles of the default rate are absent")
  oc <- file.path(fs, "outcomes.tsv")
  utils::write.table(data.frame(dataset_id = "e2_02", arm = "bundle+initial_free", engine = "-", outcome = "made up"), oc, sep = "\t", row.names = FALSE, quote = FALSE)
  r <- score(set = "default", outcomes = oc)
  out <- file.path(root22, "score_default")
  fd <- kl2g_read_plain(file.path(out, "ua_fd.tsv")); a <- kl2g_read_plain(file.path(out, "ua_map_accuracy.tsv"))
  kt_ok("default scoring: F-d per branch and the map accuracy of the free settings", nrow(fd) == 2L && all(c("default", "balance_free", "initial_free") %in% a$fit) && any(a$kind == "minus default"))
})

# ---- the second scoring and the 20-run part: tables -----------------------------------------------------------------------------------------------------

kt_block("draws50 and runs20 tables", {
  with_score_table("ua_trigger", function(x) { x$line50 <- "holds"; x }, function() kt_stops("draws50: refused where the line failed in no branch", quiet(kub22_make_draws50(fs, root22, sdir)), "failed in no branch"))
  with_score_table("ua_trigger", function(x) { x$line50 <- c("fails", "holds"); x }, function() {
    quiet(kub22_make_draws50(fs, root22, sdir))
    u <- tab22("tasks_ua_s2a2_units_draws50.tsv"); p <- tab22("tasks_ua_s2a2_fc50_K0m-p50_det.tsv")
    kt_ok("draws50: the draws arm of the failed branch with 50 draws on all data sets", nrow(p) == 8L && all(grepl("K0m-p50@det@true@new", u$members)) && !any(grepl("F1b-m-p50", u$members)))
  })
  kt_stops("runs20: refused without the release", quiet(kub22_make_runs20(fs, root22, sdir)), "not released")
  gate("gate_ua_s2a2_runs20.txt", "PASS made up")
  kt_stops("runs20: refused without a trigger", quiet(kub22_make_runs20(fs, root22, sdir)), "no branch has a trigger")
  with_score_table("ua_trigger", function(x) { x$trigger <- c("yes", "no"); x$line50 <- c("fails", "holds"); x }, function()
    kt_stops("R1: the 20-run tables are refused while a failed line has not been read on 50 draws", quiet(kub22_make_runs20(fs, root22, sdir)), "has not been read on 50 draws"))
  kt_ok("R1: nothing was written", !file.exists(file.path(root22, "tables", "ua_s2a2_manifest_runs20.tsv")))
  with_score_table("ua_trigger", function(x) { x$trigger <- c("yes", "no"); x$line50 <- "holds"; x }, function() {
    quiet(kub22_make_runs20(fs, root22, sdir))
    m <- kub22_manifest(root22, "runs20"); outs <- m$file[m$role == "output"]
    kt_ok("runs20: K0, N, T, X* and the draws arm on 20 runs", setequal(grep("_r20_", outs, value = TRUE), paste0("tasks_ua_s2a2_r20_", c("K0", "N", "T", "K0m", "K0m-p"), "_abm20.tsv")))
    u <- tab22("tasks_ua_s2a2_units_runs20.tsv"); k <- tab22("tasks_ua_s2a2_r20_K0_abm20.tsv")
    kt_ok("runs20: the stored 20-run records of K0 and K0m of the timing data sets are used again", nrow(k) == sum(u$timing != "yes") && all(grepl("K0@abm20@true@s2a", u$members[u$timing == "yes"])) && all(grepl("K0@abm20@true@new", u$members[u$timing != "yes"])))
    f <- file.path(root22, "tables", "tasks_ua_s2a2_r20_K0m-p_abm20.tsv"); quiet(fc(f, 1L))
    x <- readRDS(kua22_fc_file(root22, "K0m-p", "abm20", "lit1", k$dataset_id[1L], "true"))
    kt_ok("runs20: the runner of the draws arm: 20 runs, one per draw", length(x$replicates) == 20L && x$extra$draws$n == 20L)
  })
  unlink(file.path(fs, "log", "gate_ua_s2a2_runs20.txt"))
})

# ---- the scripts as they are run on a node ----------------------------------------------------------------------------------------------------------------

script <- function(name, args = character(0), env = character(0)) {
  e <- c(`KN_STUDY` = fs, env)
  old <- Sys.getenv(names(e), unset = NA)
  do.call(Sys.setenv, as.list(e)); on.exit({ for (n in names(old)) if (is.na(old[[n]])) Sys.unsetenv(n) else do.call(Sys.setenv, as.list(old[n])) })
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", file.path(fs, "R", name), args), stdout = TRUE, stderr = TRUE))
  list(status = attr(out, "status") %||% 0L, out = paste(out, collapse = "\n"))
}
kt_block("the scripts", {
  r <- script("kn_ua_2a2_score_Ver2.R", c("--root", root22, "--tag", "u1", "--set", "main"))
  kt_ok("script score: no reading of the guardrails, refused", r$status == 1L && grepl("step-guardrails own\\|r3 is required", r$out))
  r <- script("kn_ua_2a2_score_Ver2.R", c("--root", root22, "--tag", "u1", "--set", "main", "--step-guardrails", "own"))
  kt_ok("script score: loads, checks the list and refuses a second scoring", r$status == 1L && grepl("scored once", r$out))
  r <- script("kn_ua_2a2_zsheet_Ver2.R", c("--root", root22))
  kt_ok("script zsheet: loads and refuses a second sheet", r$status == 1L && grepl("written once", r$out))
  r <- script("kn_ua_2a2_tables_Ver2.R", c("main", "--root", file.path(fs, "results_hpc", "ua", "ua_s2a2_20261227")))
  kt_ok("script tables: refuses another number of data sets than the 338", r$status == 1L && grepl("338 pilot data sets", r$out))
  r <- script("kn_ua_2a2_units_Ver2.R", c(units_tab, "1"), c(KN_UA_S2A2_OUT = root22, KN_UA_S2A2_TAG = "u2"))
  kt_ok("script units: stops without the labelled cells", r$status == 3L && grepl("labelled cells are missing", r$out))
  r <- script("kn_ua_2a2_units_Ver2.R", c(units_tab, "1"), c(KN_UA_S2A2_OUT = root, KN_UA_S2A2_TAG = "u2"))
  kt_ok("script units: another write root is refused", r$status == 1L && grepl("the write root must be", r$out))
  writeLines(c(readLines(file.path(fs, "R", "kn_ua_2a2_units_Ver2.R")), "# changed"), file.path(fs, "R", "kn_ua_2a2_units_Ver2.R"))
  r <- script("kn_ua_2a2_score_Ver2.R", c("--root", root22, "--tag", "u1", "--set", "main", "--step-guardrails", "own"))
  kt_ok("script: a code file that differs from the list is refused", r$status != 0L && grepl("differs from the code list", r$out))
  stopifnot(file.copy(kt_code_path("R/kn_ua_2a2_units_Ver2.R"), file.path(fs, "R", "kn_ua_2a2_units_Ver2.R"), overwrite = TRUE))
})

# ---- the scripts of hpc/ (dry runs and stand-ins for the queue; nothing is submitted) -------------------------------------------------------------------------

sh <- function(cmd, env = character(0)) {
  f <- tempfile(); writeLines(c("set -uo pipefail", if (length(env)) paste0("export ", names(env), "=", shQuote(env)), paste("cd", shQuote(fs)), cmd), f)
  out <- suppressWarnings(system2("bash", f, stdout = TRUE, stderr = TRUE))
  list(status = attr(out, "status") %||% 0L, out = paste(out, collapse = "\n"))
}
kt_block("hpc: settings", {
  r <- sh(c("source hpc/ua_2a2_settings_Ver2.sh",
            "for t in tasks_ua_s2a2_fc_K0m-z.c1_det.tsv tasks_ua_s2a2_timing_bundle_balance_free_lib1.tsv tasks_ua_s2a2_dfc_balance_free_F1b-m-zp_det.tsv tasks_ua_s2a2_r20_K0_abm20.tsv tasks_ua_s2a2_units.tsv tasks_ua_s2a2_units_runs20.tsv tasks_ua_s2a2_fc50_K0m-p50_det.tsv tasks_ua_s2a2_fc_K0_abm50.tsv; do info=\"$(ua_2a2_table_info $t)\"; read -r k m e <<< \"$info\"; n=no; ua_2a2_needs_release $m $e && n=yes; echo \"$k $m $e $n\"; done",
            "ua_2a2_table_info tasks_ua_s2a_fc_K0_abm20.tsv || echo old-refused", "ua_2a2_runs20_ok && echo released || echo not-released"))
  cat(r$out, "\n")
  kt_ok("hpc: table names give kind, mode, engine and whether the release is needed", identical(strsplit(r$out, "\n")[[1L]],
        c("fc main det no", "bundle main - no", "fc default det no", "fc runs20 abm20 yes", "units main - no", "units runs20 - yes", "fc draws50 det no", "fc main abm50 yes", "old-refused", "not-released")))
})
kt_block("hpc: submit", {
  dir.create(file.path(fs, "lib_alfak_dev_f93b2d2", "alfakR"), recursive = TRUE, showWarnings = FALSE)
  bin <- file.path(fs, "bin"); dir.create(bin, showWarnings = FALSE)
  stub <- function(n, lines) { writeLines(c("#!/usr/bin/env bash", lines), file.path(bin, n)); Sys.chmod(file.path(bin, n), "755") }
  stub("squeue", "case \"$*\" in *'-o %q'*) echo small ;; esac")
  stub("scontrol", "exit 0")
  stub("sbatch", c("echo \"$@\" >> \"${KT_CALLS}\"", "echo \"${KN_UA_S2A2_TABLE_SHA-}\" >> \"${KT_CALLS}.sha\"", "echo 4242"))
  stub("sha256sum", c("if [[ \"$1\" == --status ]]; then shasum -a 256 --status -c \"$3\"; else shasum -a 256 \"$@\"; fi"))
  writeLines("#!/bin/sh", file.path(fs, "submit_hourly_add_hours.sh"))
  env <- c(KN_DIR = fs, HOME = fs, KT_CALLS = file.path(fs, "sbatch.calls"), PATH = paste(bin, Sys.getenv("PATH"), sep = ":"))
  go <- function(args) sh(paste("bash hpc/ua_2a2_submit_Ver2.sh", args), env)
  r <- go("fc tasks_ua_s2a2_fc_K0m-z_det.tsv --label ua_s2a2_20261226 --mem 8G --estimate 'made up' --dry-run")
  if (r$status != 0L) cat(r$out, "\n")
  kt_ok("hpc: a dry run shows the qos, time, memory and one CPU on the command line", r$status == 0L && grepl("--qos=xxlarge --time=12:00:00 --mem=8G --cpus-per-task=1", r$out) && grepl("--array=1-8", r$out))
  r <- go("fc tasks_ua_s2a2_r20_K0m-p_abm20.tsv --label ua_s2a2_20261226 --mem 8G --estimate x --dry-run")
  kt_ok("hpc: a 20-run table is refused without the release", r$status == 1L && grepl("not released", r$out))
  r <- go("job tables-runs20 --label ua_s2a2_20261226 --mem 8G --estimate x --dry-run -- --score x")
  kt_ok("hpc: the 20-run tables job is refused without the release", r$status == 1L && grepl("not released", r$out))
  r <- go("job score --label ua_s2a2_20261226 --mem 8G --estimate x --dry-run -- --tag u1 --set runs20 --step-guardrails own")
  kt_ok("hpc: the 20-run scoring is refused without the release", r$status == 1L && grepl("not released", r$out))
  r <- go("units tasks_ua_s2a2_units.tsv --label ua_s2a2_20261226 --mem 8G --estimate x --dry-run")
  kt_ok("hpc: units need a tag", r$status == 1L && grepl("--tag", r$out))
  r <- go("fc tasks_ua_s2a2_fc_K0m-z_det.tsv --label ua_s2a_20261225 --mem 8G --estimate x --dry-run")
  kt_ok("hpc: the label of 2A-1 is refused", r$status == 1L && grepl("ua_s2a2_<date>", r$out))
  tf <- file.path(root22, "tables", "tasks_ua_s2a2_fc_K0m-z_det.tsv"); keep <- readLines(tf); writeLines(c(keep, keep[2L]), tf)
  r <- go("fc tasks_ua_s2a2_fc_K0m-z_det.tsv --label ua_s2a2_20261226 --mem 8G --estimate x --dry-run")
  kt_ok("hpc: a table that differs from the manifest is refused", r$status == 1L && grepl("not the manifest's", r$out))
  writeLines(keep, tf)
  r <- go("fc tasks_ua_s2a2_fc_K0m-z_det.tsv --label ua_s2a2_20261226 --mem 8G --estimate 'made up'")
  if (r$status != 0L) cat(r$out, "\n")
  calls <- readLines(file.path(fs, "sbatch.calls"))
  kt_ok("hpc: a submission: the array and the add-hours monitor, the qos of the new job read back and said", r$status == 0L && length(calls) == 2L && grepl("--qos=xxlarge --time=12:00:00 --mem=8G --cpus-per-task=1", calls[1L]) &&
          grepl("--qos=small --time=3-00:00:00 --job-name=add_hours", calls[2L]) && grepl("WARNING: job 4242 is in qos 'small'", r$out) && file.exists(file.path(fs, "log", "UA_hpc_estimates.md")))
  stub("squeue", "case \"$*\" in *'-t all'*) echo '1 PENDING' ;; esac")
  r <- go("fc tasks_ua_s2a2_fc_K0m-z_det.tsv --label ua_s2a2_20261226 --mem 8G --estimate x")
  kt_ok("hpc: a job of the same name in the queue: refused", r$status == 1L && grepl("two writers", r$out))
  queue_of <- function(name) stub("squeue", sprintf("case \"$*\" in *'--name=%s -o'*) echo '7 COMPLETED' ;; esac", name))
  dry <- function(t) go(sprintf("fc %s --label ua_s2a2_20261226 --mem 8G --estimate x --dry-run", t))
  refused <- function(r) r$status == 1L && grepl("two writers", r$out)
  queue_of("kn2_ua_2a2_timing_fc_F1b-m_det")
  kt_ok("M3: the full table is refused while its timing table is in the queue", refused(dry("tasks_ua_s2a2_fc_F1b-m_det.tsv")))
  queue_of("kn2_ua_2a2_fc_F1b-m_det")
  kt_ok("M3: the timing table is refused while its full table is in the queue", refused(dry("tasks_ua_s2a2_timing_fc_F1b-m_det.tsv")))
  kt_ok("M3: another table is not held up", dry("tasks_ua_s2a2_fc_K0m-z_det.tsv")$status == 0L)
  queue_of("kn2_ua_2a2_fc50_K0m-p50_det")
  kt_ok("M3: the 50-draw table of the main run is refused while the one of all data sets is in the queue", refused(dry("tasks_ua_s2a2_fc_K0m-p50_det.tsv")))
  queue_of("kn2_ua_2a2_fc_K0m-p50_det")
  kt_ok("M3: and the other way round", refused(dry("tasks_ua_s2a2_fc50_K0m-p50_det.tsv")))
  stub("squeue", "exit 1")
  kt_ok("M3: a failing squeue refuses", { r <- dry("tasks_ua_s2a2_fc_K0m-z_det.tsv"); r$status == 1L && grepl("squeue failed", r$out) })
  stub("squeue", "exit 0")
  # R3: the array task takes only the table that was submitted
  kt_ok("R3: the submission passes the table's sha256 on", identical(readLines(file.path(fs, "sbatch.calls.sha"))[1L], kn_run2_sha256(tf)))
  env_file <- file.path(fs, "hpc", "env.sh"); env_keep <- readLines(env_file)
  writeLines(c("KN_DIR=\"${KN_DIR:?}\"", "KN_EXCLUDE=none", "kn_load_hpc() { :; }", "kn_verify_sif() { :; }", "kn_rscript() { echo \"$*\" >> \"${KT_CALLS}.r\"; }"), env_file)
  relist <- function() { writeLines(vapply(sort(list_files, method = "radix"), sha_line, ""), file.path(fs, KUB22$list)); writeLines(sha_line(KUB22$list), file.path(fs, sub("\\.txt$", ".sha256", KUB22$list))) }
  relist()
  task <- function(sha) sh("bash hpc/ua_2a2_array_task_Ver2.sh", c(env, KN_UA_S2A2_KIND = "fc", KN_UA_S2A2_TABLE = "results_hpc/ua/ua_s2a2_20261226/tables/tasks_ua_s2a2_fc_K0m-z_det.tsv",
                                                                   KN_UA_S2A2_LABEL = "ua_s2a2_20261226", KN_UA_S2A2_TABLE_SHA = sha, SLURM_ARRAY_TASK_ID = "1", SLURM_SUBMIT_DIR = fs))
  r <- task(kn_run2_sha256(tf))
  if (r$status != 0L) cat(r$out, "\n")
  kt_ok("R3: the array task runs the submitted table", r$status == 0L && any(grepl("kn_ua_2a2_propagate.R .*tasks_ua_s2a2_fc_K0m-z_det.tsv 1$", readLines(file.path(fs, "sbatch.calls.r")))))
  writeLines(c(keep, keep[2L]), tf)
  r <- task(strrep("0", 64L))
  kt_ok("R3: the array task refuses a table that changed after the submission", r$status == 1L && grepl("differs from the one that was submitted", r$out) && length(readLines(file.path(fs, "sbatch.calls.r"))) == 1L)
  writeLines(keep, tf)
  writeLines(env_keep, env_file); relist()
  writeLines(c(readLines(file.path(fs, "hpc", "ua_2a2_job_Ver2.sh")), "# changed"), file.path(fs, "hpc", "ua_2a2_job_Ver2.sh"))
  r <- go("fc tasks_ua_s2a2_fc_K0m-z_det.tsv --label ua_s2a2_20261226 --mem 8G --estimate x --dry-run")
  kt_ok("hpc: code that differs from the list is refused", r$status == 1L && grepl("differs from", r$out))
})

quit(status = if (kt_done() == 0L) 0L else 1L)
