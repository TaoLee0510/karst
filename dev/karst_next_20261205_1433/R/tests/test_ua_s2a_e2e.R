# test_ua_s2a_e2e.R -- line UA, step 2A.2 part B, end to end on a made-up study under tempdir(): the tables, part A's bundles and forecasts, the units, V2, the z sheet and the scorer, each by its
# own function on the files the step before wrote. A new file. Made-up data only (two data sets per pilot set, so every word is `not read`); no real record is read. The stored records have the
# form of the earlier studies'; the ABM population is shrunk (KN_E2_TEST_ENGINE_POP).
#
#   Rscript R/tests/test_ua_s2a_e2e.R          R_LIBS: a karst library and an alfakR with predict_evo. One core. About some minutes.
#   KT_CODE  folder whose part B files are tested (default: the study)
# Exit 0 = every test passes.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY, KN_E2_TEST_ENGINE_POP = "2000")
source(file.path(KT_STUDY, "R", "kn_guard.R"))
source(kt_code_path("R/kn_ua_s2a_b_lib.R"))
kub_load(KT_STUDY)
for (f in c("R/kn_ua_s2a_units.R", "R/kn_ua_s2a_tables.R", "R/kn_ua_s2a_score.R", "R/kn_ua_zsheet.R")) sys.source(kt_code_path(f), globalenv())
for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
quiet <- function(x) invisible(utils::capture.output(x))

code <- unique(c(kub_code_files("tables"), kub_code_files("units"), kub_code_files("score"), kub_code_files("zsheet"), KUA2_FIT_CODE, KUA2_FC_CODE,
                 KUA2$s1_list, KUA2$spec_file, KUB$a_list))
fs <- kt_fake_study(code, fs = file.path(normalizePath(tempdir()), "kt_e2e"))
root <- file.path(fs, "results_hpc", "ua", "ua_s2a_20261225")
s1_root <- file.path(fs, "results_hpc", "ua", "ua_s1_20261225")
gap_root <- file.path(fs, KUS$gap_root)
dir.create(s1_root, recursive = TRUE)
S <- KL2G$src

ids <- data.frame(id = sprintf("e2_%02d", 1:8), ua_group = rep(c("pool3", "stageC_old", "bg-G", "bg-MG"), each = 2L), stringsAsFactors = FALSE)
w <- function(x, f) { dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, file.path(fs, f), sep = "\t", quote = FALSE, row.names = FALSE) }
w(data.frame(population_id = c(paste0("pop_", 1:8), "pop_s"), split = c(rep("development", 8), "sealed")), "design/tables/populations.tsv")
w(data.frame(dataset_id = c(ids$id, "kt_sealed"), population_id = c(paste0("pop_", 1:8), "pop_s"), split = c(rep("development", 8), "sealed")), "design/tables/datasets.tsv")
kt_guard(fs)
kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))

# ---- the stored records of the earlier studies ------------------------------------------------------------------------------------------------

stored_record <- function(f, rec, data_sha) kt_store(f, rec, list(`cmp:input_sha256:dataset` = data_sha, node = "made_up_node"))
make_one <- function(i) {
  id <- ids$id[i]; g <- ids$ua_group[i]; coupled <- g == "stageC_old"; own <- !coupled
  counts <- if (i %% 2L == 1L) kt_counts_off() else kt_counts_in()
  counts[, 2L] <- counts[, 2L] + (seq_len(nrow(counts)) * i) %% 7
  beta <- 5e-5; design <- sprintf("T2-i%d-d%d", (i - 1L) %% 3L + 1L, (i - 1L) %% 2L + 1L)
  k_root <- if (own) S$run2 else S$stagec; n_root <- if (own) S$run2 else S$a4cpl; data_root <- if (own) S$own_data else S$stagec
  abs <- function(p) file.path(fs, p)
  seed_key <- paste0("fit|", id, "|karst|default"); seed <- kn_run2_seed(seed_key)
  res <- kn_e2_run_karst(list(train = list(counts = counts), seed = seed, seed_key = seed_key, beta = beta), list())
  data_sha <- kt_store(file.path(abs(data_root), "datasets", "made_up", paste0(id, ".rds")), list(dataset_id = id, counts = counts))
  fit_id <- paste0(id, "__fit__karst__default__none")
  fit_sha <- kt_store(file.path(abs(k_root), "fits", "karst", "lit1", paste0(fit_id, ".rds")),
                      list(dataset_id = id, seed = seed, seed_key = seed_key, beta_given = beta, minobs = res$minobs, map = res$map, extra = res$extra, state = if (coupled) res$state else NULL))
  parent <- kl2g_parent(counts); keys <- kn_run2_fc_seed_keys(id); seeds <- kn_run2_seed(keys)
  u <- unique(c(as.character(res$map$k), names(parent)))
  fit_true <- stats::setNames(0.31 + 0.9 * ((seq_along(u) * 0.6180339 + i / 17) %% 1), u)
  f0 <- sum(kn_e2_on(parent, u) * fit_true) / sum(kn_e2_on(parent, u))
  maps <- list(karst = res$map[, c("k", "mean")], ref_true_landscape = data.frame(k = u, mean = unname(fit_true), stringsAsFactors = FALSE), ref_neutral = data.frame(k = u, mean = f0, stringsAsFactors = FALSE))
  short <- c(karst = "K0", ref_true_landscape = "T", ref_neutral = "N")
  recs <- list(); shas <- c(); fc_id <- c()
  for (m in names(maps)) {
    e <- kn_e2_engine(maps[[m]], parent, beta, KR2$horizons, seeds, keys, extra = if (m == "karst") list() else list(f0 = f0))
    r <- c(list(dataset_id = id, method = m, arm = "oracle", variant = "none", beta_fit = beta, beta_forecast = beta, fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE),
                seeds = seeds, seed_keys = keys, run_status = "ok"), e)
    recs[[short[[m]]]] <- r; fc_id[[short[[m]]]] <- paste0(id, "__fc__", m, "__made__none")
    shas[[short[[m]]]] <- stored_record(file.path(abs(if (m == "ref_neutral") n_root else k_root), "forecasts", m, "lit1", paste0(fc_id[[short[[m]]]], ".rds")), r, data_sha)
  }
  # the target record: irregular true counts, one karyotype of the start missing from them
  cells_of <- function(h) { x <- stats::setNames(floor(40 + 900 * ((seq_along(u) * 0.4142135 + h / 37 + i / 11) %% 1)), u); x[length(u)] <- 0; x }
  tg <- list(dataset_id = id, parent = parent, U = u, ref_set = data.frame(karyotype = u, fitness = unname(fit_true), viable = TRUE, stringsAsFactors = FALSE), f0 = f0,
             horizons = stats::setNames(lapply(c(11, 26, 70), function(h) { x <- cells_of(h); draw <- stats::setNames(c(600, 40), u[1:2])
               list(target_day = h + 1L, scored_forecast = TRUE, draw = draw, truth_on_U = x, truth_out_cells = 3, truth_out_karyotypes = 1L, S_size = length(u) + 1L, truth_cells = sum(x) + 3) }), c("11", "26", "70")),
             unscored_horizons = character(0))
  tf <- ke4_target_file(abs(k_root), list(rate_id = "lit1", dataset_id = id)); dir.create(dirname(tf), recursive = TRUE, showWarnings = FALSE); saveRDS(tg, tf)
  th <- ke4_target_horizons(tg)
  mem <- do.call(rbind, lapply(c("K0", "T", "N"), function(m) { x <- ka4u_units_of(recs[[m]], th$target, th$scored, NULL); x$member <- m; x$source_member <- m; x$forecast_id <- fc_id[[m]]; x$truth_valid <- TRUE; x }))
  urow <- paste0(id, "__units")
  unit_sha <- kt_store(file.path(abs(S[[if (own) "a4own" else "a4cpl"]]), "a4_units_u1", "lit1", paste0(urow, ".rds")),
                       list(dataset_id = id, records = list(list(arm = "oracle", members = mem, checks = data.frame(member = c("K0", "T", "N"), done = TRUE, stringsAsFactors = FALSE))),
                            inputs = stats::setNames(c(shas[["K0"]], shas[["T"]], shas[["N"]]), c("record:K0:oracle", "record:T:oracle", "record:N:oracle"))))
  # the records of stage 1 (N-g0 on the ABM) and, on the main sets, of the gap experiment (F1a-g0 on the ABM): made with settings as of a real run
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
rows <- NULL
kt_block("made-up stored records", {
  rows <<- do.call(rbind, lapply(seq_len(nrow(ids)), make_one))
  for (which in c("own", "cpl")) {
    z <- rows[rows$own == (which == "own"), setdiff(names(rows), "own")]
    tabs <- file.path(fs, S[[c(own = "a4own", cpl = "a4cpl")[[which]]]], "tables"); tf <- file.path(tabs, S$units_table[[which]])
    dir.create(tabs, recursive = TRUE, showWarnings = FALSE); kn_run2_write_tsv(z, tf)
    kn_run2_write_tsv(data.frame(role = "output", file = basename(tf), sha256 = kn_run2_sha256(tf)), file.path(tabs, S$units_manifest[[which]]))
  }
  kt_ok("made-up stored records written", nrow(rows) == 8L)
})

# ---- the tables ---------------------------------------------------------------------------------------------------------------------------------

pilot <- file.path(fs, "design", "tables", "ua_pilot_360.tsv")
w(rbind(data.frame(slot = 1:8, ua_group = ids$ua_group, dataset_id = ids$id, rate_id = "lit1", design_id = rows$design_id, beta_own = rows$beta_own, split = "development", stringsAsFactors = FALSE),
        data.frame(slot = 9, ua_group = "pool3", dataset_id = NA, rate_id = "lit1", design_id = "T2-i1-d1", beta_own = rows$beta_own[1], split = "development")), "design/tables/ua_pilot_360.tsv")
pilot_sha <- kn_run2_sha256(pilot)
quota <- c(pool3 = 1L, stageC_old = 1L, `bg-G` = 1L, `bg-MG` = 1L)
man <- NULL; tab <- function(n) kub_man_table(root, n)
kt_block("tables", {
  kt_stops("tables: a pilot table of another sha256 is refused", kub_make_tables(fs, root, pilot, paste(rep("0", 64), collapse = ""), s1_root, gap_root, quota), "differs from the sha256")
  kt_stops("tables: a stage 1 root of another form is refused", kub_make_tables(fs, root, pilot, pilot_sha, root, gap_root, quota), "s1-root")
  quiet(kub_make_tables(fs, root, pilot, pilot_sha, s1_root, gap_root, quota))
  man <<- kub_manifest(root)
  rowsm <- man[man$role == "rows", ]
  nr <- function(name) as.integer(rowsm$sha256[rowsm$file == name])
  kt_ok("tables: one bundle table per karst library, 8 rows; timing 4 rows", nr("tasks_ua_s2a_bundle_lib1.tsv") == 8L && nr("tasks_ua_s2a_bundle_timing_lib1.tsv") == 4L && sum(man$role == "lib") == 2L)
  fc <- man$file[man$role == "output" & grepl("_fc_", man$file)]
  kt_ok("tables: a forecast table per arm and engine; main 8 rows, timing 4", length(fc) == 34L && nr("tasks_ua_s2a_fc_F1c-m_abm5.tsv") == 8L && nr("tasks_ua_s2a_fc_timing_K0_abm20.tsv") == 4L &&
          !any(grepl("fc_timing_F1c|fc_K0_abm5", fc)))
  a <- tab("tasks_ua_s2a_fc_F1a-m_abm5.tsv"); b <- tab("tasks_ua_s2a_fc_timing_F1a-m_abm5.tsv")
  kt_ok("tables: a timing row is the main row of its data set", all(vapply(seq_len(nrow(b)), function(i) identical(unlist(b[i, -1]), unlist(a[a$dataset_id == b$dataset_id[i], -1])), NA)))
  kt_ok("tables: N arms carry N's record, T arms T's", all(c("n_id", "n_sha") %in% names(tab("tasks_ua_s2a_fc_N-gm_det.tsv"))) && "t_sha" %in% names(tab("tasks_ua_s2a_fc_T_det.tsv")) && !"n_sha" %in% names(a))
  u <- tab("tasks_ua_s2a_units.tsv")
  kt_ok("tables: the units table: pilot sets, timing marks, one task", nrow(u) == 8L && identical(sort(unique(u$pilot_set)), sort(unname(KUS$pilot_sets))) && sum(u$timing == "yes") == 4L && all(u$task == 1L) && nr("tasks_ua_s2a_units.tsv") == 1L)
  v <- tab("tasks_ua_s2a_v2.tsv")
  kt_ok("tables: the V2 table has the 4 timing data sets", nrow(v) == 4L && setequal(v$dataset_id, u$dataset_id[u$timing == "yes"]) && all(c("split", "rate_id", "k_root", "k_id", "k_sha") %in% names(v)))
  kt_stops("tables: a written label is never overwritten", kub_make_tables(fs, root, pilot, pilot_sha, s1_root, gap_root, quota), "exist already")
})

# ---- part A's bundles and forecasts from these tables ------------------------------------------------------------------------------------------

det_dir <- file.path(fs, "build", "ua_det")
kt_block("bundles, DET library, forecasts", {
  quiet(kua2_det_build(file.path(fs, "src", "kn_ua_det.cpp"), det_dir, det_dir))
  run_table <- function(name, fun) { f <- file.path(root, "tables", name); for (i in seq_len(nrow(tab(name)))) quiet(fun(f, i)) }
  fit <- function(f, i) kua2_fit_task(fs, root, f, i)
  fc <- function(f, i) kua2_fc_task(fs, root, f, i, det_dir)
  outs <- man$file[man$role == "output"]
  for (n in grep("bundle_timing", outs, value = TRUE)) run_table(n, fit)
  for (n in grep("_fc_timing_", outs, value = TRUE)) run_table(n, fc)
  for (n in grep("bundle_lib", outs, value = TRUE)) run_table(n, fit)
  for (n in grep("_fc_(?!timing)", outs, value = TRUE, perl = TRUE)) run_table(n, fc)
  st <- NULL; quiet(st <- kub_state(fs, root))
  kt_ok("state: every planned record of both batches is completed", all(st$status == "ok") && sum(st$n[st$batch == "main" & st$arm == "bundle"]) == 8L)
})

# ---- the units ----------------------------------------------------------------------------------------------------------------------------------

units_tab <- file.path(root, "tables", "tasks_ua_s2a_units.tsv")
rec <- NULL; U <- NULL
kt_block("units", {
  kt_stops("units: a tag of another form is refused", kub_units_task(fs, root, "v1", units_tab, 1L), "u followed by digits")
  out <- utils::capture.output(kub_units_task(fs, root, "u1", units_tab, 1L))
  U <<- kub_man_table(root, "tasks_ua_s2a_units.tsv")
  rec <<- lapply(seq_len(nrow(U)), function(i) readRDS(kub_units_file(root, "u1", U$rate_id[i], U$dataset_id[i])))
  kt_ok("units: 8 records, the screen holds counts and no value", length(rec) == 8L && !any(grepl("\\d\\.\\d{3}", out[!grepl("code hash", out)])))
  r <- rec[[which(U$pilot_set == "pilot_own_pool3" & U$timing == "yes")[1L]]]
  d <- r$dataset_id
  m <- function(a, e, col) r$members[[col]][r$members$arm == a & r$members$engine == e]
  kt_ok("units: every member of the data set, three days each", setequal(unique(r$members$member), with(kub_members("pilot_own_pool3", TRUE, TRUE), paste(c(arm, "K0", "K0m"), c(engine, "abm20first5", "abm20first5"), sep = "@"))) && all(table(r$members$member) == 3L))
  kt_ok("units: all runs ok and every score finite", all(r$state$completed) && all(r$members$status == "ok") && all(is.finite(r$members$log_score)) && all(r$members$fm_ok))
  k0 <- readRDS(file.path(fs, U$k_root[U$dataset_id == d], "forecasts", "karst", "lit1", paste0(U$k_id[U$dataset_id == d], ".rds")))
  tg <- readRDS(ke4_target_file(file.path(fs, U$target_root[U$dataset_id == d]), list(rate_id = "lit1", dataset_id = d)))
  b <- readRDS(kua2_bundle_file(root, "lit1", d)); majors <- b$nodes$k[b$nodes$major & b$nodes$cells_p0 > 0]
  q <- k0$q[["26"]]; share <- unname(q[majors]); share[is.na(share)] <- 0
  hand <- mean(abs(share - unname(tg$horizons[["26"]]$truth_on_U[majors]) / tg$horizons[["26"]]$truth_cells))
  kt_ok("units: per-major error of the stored K0 by hand", length(majors) > 0 && kt_close(m("K0", "abm5", "per_major")[2L], hand, 1e-12) && r$n_major == length(majors))
  ss <- vapply(seq_along(rec), function(j) readRDS(file.path(fs, U$k_root[j], "forecasts", "karst", "lit1", paste0(U$k_id[j], ".rds")))$start_share, 0)
  got <- lapply(rec, function(r) r$members$start_share[r$members$arm == "K0" & r$members$engine == "abm5"])
  kt_ok("units: the start share is the record's, also where it is below 1", min(ss) < 0.999 && all(vapply(seq_along(rec), function(j) kt_close(got[[j]], rep(ss[j], 3), 0), NA)))
  xd <- readRDS(kua2_fc_file(root, "F1a-m", "det", "lit1", d))
  kt_ok("units: the lost mass of DET, none on the ABM", kt_close(m("F1a-m", "det", "lost"), unname(xd$extra$lost[c("11", "26", "70")]), 0) && all(is.na(m("F1a-m", "abm5", "lost"))))
  x20 <- readRDS(kua2_fc_file(root, "K0", "abm20", "lit1", d))
  kt_ok("units: the first five of the 20 runs of K0 give the stored K0's score", kt_close(m("K0", "abm20first5", "log_score"), m("K0", "abm5", "log_score"), 1e-12) && length(x20$replicates) == 20L)
  kt_ok("units: F1a-g0 on the ABM is the gap experiment's, N-g0 stage 1's", !any(is.na(m("F1a-g0", "abm5", "log_score"))) && !any(is.na(m("N-g0", "abm5", "log_score"))) &&
          paste("F1a-g0", "abm5", sep = "@") %in% names(r$inputs))
  kt_ok("units: K_h of every arm with a map, both versions", all(c("K0", "K0m", "F1b-m", "N", "T") %in% r$kh$arm) && setequal(r$kh$version, c("map", "clamp")) && all(c("common", "added") %in% r$kh$nodes[r$kh$arm == "F1b-m"]))
  kt_ok("units: a second run keeps the record", any(grepl("EXISTS", utils::capture.output(kub_units_task(fs, root, "u1", units_tab, 1L)))))
})

# ---- the scripts as they are run on a node ----------------------------------------------------------------------------------------------------

# Rscript on the made-up study's own copy of a script, with its setup (boot guard, hash checks, both guards). Returns list(status, out).
script <- function(name, args = character(0), env = character(0)) {
  e <- c(`KN_STUDY` = fs, env)
  old <- Sys.getenv(names(e), unset = NA)
  do.call(Sys.setenv, as.list(e)); on.exit({ for (n in names(old)) if (is.na(old[[n]])) Sys.unsetenv(n) else do.call(Sys.setenv, as.list(old[n])) })
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", file.path(fs, "R", name), args), stdout = TRUE, stderr = TRUE))
  list(status = attr(out, "status") %||% 0L, out = paste(out, collapse = "\n"))
}
kt_block("tables and units run as scripts", {
  r <- script("kn_ua_s2a_tables.R", c("state", "--root", root))
  kt_ok("script tables state: counts by batch, set, arm, engine and status", r$status == 0L && grepl("planned records by batch", r$out))
  r <- script("kn_ua_s2a_tables.R", c("make", "--root", file.path(fs, "results_hpc", "ua", "ua_s2a_20261226"), "--pilot", pilot, "--pilot-sha256", pilot_sha, "--s1-root", s1_root, "--gap-root", gap_root))
  kt_ok("script tables make: writes a label from the pilot table (the timing quotas of the spec stop on 2 slots a group)", r$status == 1L && grepl("the timing batch takes 14", r$out))
  r <- script("kn_ua_s2a_units.R", c(units_tab, "1"), c(KN_UA_S2A_OUT = root, KN_UA_S2A_TAG = "u2"))
  a <- readRDS(kub_units_file(root, "u2", "lit1", "e2_01")); b <- readRDS(kub_units_file(root, "u1", "lit1", "e2_01"))
  kt_ok("script units: the same record as the function's", r$status == 0L && identical(a$members, b$members) && identical(a$code_hash, b$code_hash))
  r <- script("kn_ua_s2a_units.R", c(units_tab, "1"), c(KN_UA_S2A_OUT = file.path(fs, "results"), KN_UA_S2A_TAG = "u2"))
  kt_ok("script units: another output root is refused", r$status == 1L && grepl("refused: the output root", r$out))
})

# ---- V1 (stand-in), V2 of part A on the timing data sets, the z sheet ---------------------------------------------------------------------------

kt_block("V2 and the z sheet", {
  w(data.frame(toy = c("t1", "t2"), pass = c(TRUE, TRUE)), "results_hpc/ua/ua_s2a_20261225/det_checks/V1/v1_summary.tsv")
  quiet(kua2_v2_task(fs, root, file.path(root, "tables", "tasks_ua_s2a_v2.tsv"), n_need = 4L, line = 3L))
  kt_ok("V2 of part A runs on the V2 table of part B", file.exists(file.path(root, "det_checks", "V2", "v2_summary.tsv")))
  rz <- script("kn_ua_zsheet.R", c("--root", root))
  kt_ok("script zsheet: runs on the label", rz$status == 0L && grepl("sheet of 8 data sets", rz$out))
  z <- list(shares = kl2g_read_plain(file.path(root, "zsheet", "ua_z_shares.tsv")), rules = kl2g_read_plain(file.path(root, "zsheet", "ua_z_rules.tsv")))
  per <- kl2g_read_plain(file.path(root, "zsheet", "ua_z_data_sets.tsv"))
  kt_ok("z sheet: every data set, three denominators, five strata and all", nrow(per) == 8L * 3L * 6L && file.exists(file.path(root, "zsheet", "ua_z_sheet.txt")))
  b <- readRDS(kua2_bundle_file(root, "lit1", "e2_01"))
  cells <- per$n_cells[per$dataset_id == "e2_01" & per$denominator == "s_floor" & per$stratum == "all"]
  kt_ok("z sheet: all starting cells are on the nodes", cells == sum(b$parent))
  kt_ok("z sheet: every stratum not read with 2 bases per set", all(z$shares$read == "not read") && !any(z$rules$both[z$rules$rule == "stratum at neutral"] %in% TRUE) && all(is.na(z$rules$both[z$rules$rule == "no effect"])))
  kt_stops("z sheet: written once", kub_zsheet(fs, root), "written once")
})

# ---- the scorer -----------------------------------------------------------------------------------------------------------------------------------

gate <- function(name, lines) { dir.create(file.path(fs, "log"), showWarnings = FALSE); writeLines(lines, file.path(fs, "log", name)) }
score <- function(...) { r <- NULL; quiet(r <- kub_score(fs, root, "u1", "next", "yes", n_boot = 200L, ...)); r }
kt_block("scorer", {
  gate("gate_ua_s2a_spec.txt", c("PASS", paste0(KUA2$spec_sha256, "  design/D_UA_STAGE2A_r3.md")))
  files <- kub_code_files("score")
  bl <- file.path(fs, KUB$b_list); dir.create(dirname(bl), recursive = TRUE, showWarnings = FALSE)
  writeLines(paste0(vapply(files, function(f) kn_run2_sha256(file.path(fs, f)), ""), "  ", files), bl)
  writeLines("# made-up draw", file.path(fs, "R", "kn_fake_draw.R"))
  code_gate <- c("PASS", paste0(kn_run2_sha256(bl), "  ", KUB$b_list))
  pilot_gate <- c("PASS", pilot_sha, paste0(kn_run2_sha256(file.path(fs, "R", "kn_fake_draw.R")), "  R/kn_fake_draw.R"))
  kt_stops("scorer: without the code gate it refuses", score(), "the code gate is missing")
  gate("gate_ua_s2a_code.txt", c("PASS", "another list"))
  kt_stops("scorer: a code gate that does not hold the list's sha256", score(), "does not hold")
  gate("gate_ua_s2a_code.txt", code_gate)
  kt_stops("scorer: without the second implementation's gate", score(), "second implementation is missing")
  gate("gate_ua_s2a_det2.txt", c("FAIL"))
  kt_stops("scorer: a gate that does not start with PASS", score(), "does not start with PASS")
  gate("gate_ua_s2a_det2.txt", "PASS")
  gate("gate_ua_s1_pilot.txt", c("RECORDED, DRAW NOT RUN", pilot_gate[-1L]))
  kt_stops("scorer: a pilot gate that does not say PASS", score(), "pilot gate")
  gate("gate_ua_s1_pilot.txt", pilot_gate)
  v1 <- file.path(root, "det_checks", "V1", "v1_summary.tsv"); keep <- readLines(v1)
  writeLines(sub("TRUE$", "FALSE", keep), v1)
  kt_stops("scorer: V1 not passed stops", score(), "V1 did not pass")
  writeLines(paste(keep, c("det_lib_sha256", rep("another_library", length(keep) - 1L)), sep = "\t"), v1)
  kt_stops("scorer: V1 of another DET library than the records' stops", score(), "that V1 judged")
  writeLines(paste(keep, c("det_lib_sha256", rep(rec[[1L]]$det_lib, length(keep) - 1L)), sep = "\t"), v1)
  kt_ok("units: the DET library of the records is named, one for all", length(rec[[1L]]$det_lib) == 1L && all(vapply(rec, function(r) identical(r$det_lib, rec[[1L]]$det_lib), NA)))
  writeLines(keep, v1)
  away <- function(f, expr) { b <- paste0(f, ".aside"); file.rename(f, b); on.exit(file.rename(b, f)); expr }
  uf <- kub_units_file(root, "u1", "lit1", "e2_03")
  away(uf, kt_stops("scorer: a unit record short stops before any is read", score(), "1 of 8 unit records are absent", "kn_run2_input_missing"))
  ff <- kua2_fc_file(root, "F1b-m", "abm5", "lit1", "e2_02")
  away(ff, {
    out <- utils::capture.output(e <- tryCatch(kub_score(fs, root, "u1", "next", "yes", n_boot = 200L), error = function(e) e))
    kt_ok("scorer: an absent planned record stops with counts by set, arm, engine", inherits(e, "kn_run2_input_missing") && grepl("1 planned records are absent", conditionMessage(e)) && any(grepl("F1b-m", out)))
    of <- file.path(fs, "outcomes.tsv"); writeLines(c("dataset_id\tarm\tengine\toutcome", "e2_02\tF1b-m\tabm5\tfailed"), of)
    kt_stops("scorer: declared, but the unit record was made with it", quiet(kub_score(fs, root, "u1", "next", "yes", outcomes = of, n_boot = 200L)), "do not agree")
  })
  kt_altered(ff, function(r) { r$q[["11"]] <- r$q[["11"]] * 0.5; r }, function(sha) kt_stops("scorer: a record changed after its unit record stops", score(), "changed after its unit record"))
  mt <- file.path(root, "tables", "tasks_ua_s2a_v2.tsv"); keep <- readLines(mt)
  writeLines(c(keep, keep[2L]), mt)
  kt_stops("scorer: a table that differs from the manifest stops", score(), "differs from the manifest")
  writeLines(keep, mt)
  kt_ok("scorer: nothing was written by the refused runs", !file.exists(file.path(root, "score")) && !file.exists(file.path(root, "score.partial")) && !file.exists(file.path(root, "det_checks", "V3")))
  r0 <- script("kn_ua_s2a_score.R", c("--root", root, "--tag", "u1", "--f1c", "yes"))
  kt_ok("script score: no reading of rung S, refused", r0$status == 1L && grepl("rung-s-after-failure end\\|next is required", r0$out))
  rs <- script("kn_ua_s2a_score.R", c("--root", root, "--tag", "u1", "--rung-s-after-failure", "next", "--f1c", "yes"))
  kt_ok("script score: the run", rs$status == 0L && grepl("scored 8 data sets", rs$out))
  out <- file.path(root, "score")
  read <- function(n) kl2g_read_plain(file.path(out, paste0(n, ".tsv")))
  kt_ok("scorer: its tables, the sheet, V3 and no partial folder", all(file.exists(file.path(out, c(paste0(c("ua_ls", "ua_diff", "ua_fig2d", "ua_w1", "ua_per_major", "ua_start_share", "ua_lost", "ua_guardrails", "ua_ladder", "ua_v2_ls_w1", "ua_v3", "ua_counts", "ua_failures", "ua_beside_design", "ua_beside_bins", "kh/ua_kh"), ".tsv"), "ua_sheet.txt", "ua_manifest.tsv")))) &&
          file.exists(file.path(root, "det_checks", "V3", "v3_summary.tsv")) && !file.exists(file.path(root, "score.partial")))
  ls <- read("ua_ls"); d <- read("ua_diff")
  kt_ok("scorer: four sets, both engines", setequal(ls$set, unname(KUS$pilot_sets)) && setequal(ls$engine, c("abm5", "det")))
  x <- rec[U$pilot_set == "pilot_cpl_old15"]
  hand <- median(vapply(x, function(r) mean(r$members$log_score[r$members$arm == "F1b-m" & r$members$engine == "det"]), 0))
  kt_ok("scorer: the log score of a set is the median over bases of the mean unit score", kt_close(as.numeric(ls$value[ls$set == "pilot_cpl_old15" & ls$engine == "det" & ls$arm == "F1b-m"]), hand, 1e-9))
  hand <- median(vapply(x, function(r) { g <- function(a) r$members$log_score[r$members$arm == a & r$members$engine == "abm5"]; mean(g("F1a-m") - g("K0m")) }, 0))
  kt_ok("scorer: differences of the ladder's comparisons", kt_close(as.numeric(d$D[d$set == "pilot_cpl_old15" & d$engine == "abm5" & d$arm == "F1a-m" & d$ref == "K0m"]), hand, 1e-9))
  l <- read("ua_ladder")
  kt_ok("scorer: with 2 bases every word is not read and nothing moves up", all(d$word == "not read") && all(l$current_after == "K0m") && all(grepl("not read", l$decision[-1L])))
  g <- read("ua_guardrails")
  kt_ok("scorer: the guardrails of K0m and of every option against K0", all(c("K0m", KUB$ladder_s) %in% g$arm) && all(g$ref == "K0") && all(g$state[g$id == "F-b log score"] == "unreadable"))
  kt_ok("scorer: the counts of V2 for both maps, the failures table", nrow(read("ua_v2_ls_w1")) == 8L && all(read("ua_failures")$above_5pct == "no"))
  sheet <- readLines(file.path(out, "ua_sheet.txt"))
  kt_ok("scorer: the sheet names the reading, the configuration and the hashes", any(grepl("rung S after a failed option: next", sheet)) && any(grepl("configuration after rung S: K0m", sheet)) && any(grepl("code hash", sheet)))
  kt_stops("scorer: it runs once", score(), "runs once")
})

quit(status = if (kt_done()) 1L else 0L)
