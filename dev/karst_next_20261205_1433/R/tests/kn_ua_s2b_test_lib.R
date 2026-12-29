# kn_ua_s2b_test_lib.R -- the made-up study of the chain tests of line UA, stage 2B (test_ua_s2b_chain_Ver2.R, test_ua_s2b_alone_Ver2.R). A new file of UA_2B.1f; the builder was in
# R/tests/test_ua_s2b_chain.R. T_PILOT (data sets of the pinned pilot list of test mode) may be set before. Needs KT_STUDY, KT_CODE, the library of stage 2B loaded. No real record is read.

if (!exists("T_PILOT")) T_PILOT <- c("e08", "e10")
quiet <- function(x) invisible(utils::capture.output(x))
listed <- readLines(file.path(KT_STUDY, KUB2B$list))
code <- sub("^[0-9a-f]{64} +", "", listed)
fs <- kt_fake_study(code, fs = file.path(normalizePath(tempdir()), "kt2b"))
# a step started alone reads the sha256 files beside the code lists
for (l in grep("code_set.*\\.txt$", code, value = TRUE)) { f <- sub("\\.txt$", ".sha256", l); if (file.exists(file.path(KT_STUDY, f))) file.copy(file.path(KT_STUDY, f), file.path(fs, f), overwrite = TRUE) }
S <- KL2G$src
w <- function(x, f) { dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, file.path(fs, f), sep = "\t", quote = FALSE, row.names = FALSE) }
# e01 has one starting karyotype; e12 has a count matrix of ONE row; e11 has no score unit with status ok (oracle_K0_unit_day) although oracle_K0_day says TRUE, and is left out
ids <- data.frame(id = sprintf("e%02d", 1:12), ua_group = c(rep("pool3", 4L), "stageC_old", "stageC_old", "bg-G", "bg-G", "bg-MG", "bg-MG", "pool3", "pool3"),
                  ua_half = c("heldout", "heldout", "heldout", "heldout", "heldout", "heldout", "heldout", "pilot", "heldout", "pilot", "heldout", "heldout"), eligible = c(rep(TRUE, 10L), FALSE, TRUE), stringsAsFactors = FALSE)
ids$base_seed <- as.character(100L + seq_len(nrow(ids)))
w(data.frame(population_id = c(paste0("pop_", 1:12), "pop_s"), split = c(rep("development", 12), "sealed")), "design/tables/populations.tsv")
w(data.frame(dataset_id = c(ids$id, "kt_sealed"), population_id = c(paste0("pop_", 1:12), "pop_s"), split = c(rep("development", 12), "sealed")), "design/tables/datasets.tsv")
w(data.frame(dataset_id = ids$id, ua_group = ids$ua_group, base_seed = ids$base_seed, oracle_K0_day = "TRUE", oracle_K0_unit_day = ifelse(ids$eligible, "TRUE", "FALSE"), split = "development"), KUB2B$inventory)
w(data.frame(group = ids$ua_group, base_seed = ids$base_seed, ua_half = ids$ua_half), KUB2B$split_bases)
kt_guard(fs)
kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))
abs_ <- function(p) file.path(fs, p)
stored_record <- function(f, rec, data_sha) kt_store(f, rec, list(`cmp:input_sha256:dataset` = data_sha, node = "made_up_node"))

# the start by hand, so that a change of the code under test does not change the made-up records
named_start <- function(counts) { m <- counts[, ncol(counts), drop = FALSE]; x <- stats::setNames(m[, 1L], rownames(m)); x[x > 0] }
counts_one_row <- function() kt_counts(list(`2.2.2.2` = c(500, 900)))
counts_single <- function() kt_counts(list(`2.2.2.2` = c(500, 900), `3.2.2.2` = c(200, 0), `2.1.2.2` = c(120, 0), `2.2.3.2` = c(60, 0), `2.2.2.3` = c(20, 0)))

# One data set: data, fit, K0, N, T at the true rate, fit, K0, N at the default rate, target, truth object, the stored unit record of line L2d (both arms, with alfak's two builds).
make_one <- function(i) {
  id <- ids$id[i]; g <- ids$ua_group[i]; coupled <- g == "stageC_old"; own <- !coupled
  counts <- if (i == 1L) counts_single() else if (i == 12L) counts_one_row() else if (i %% 2L == 1L) kt_counts_off() else kt_counts_in()
  if (i > 1L && i != 12L) counts[, 2L] <- counts[, 2L] + (seq_len(nrow(counts)) * i) %% 7
  beta <- 5e-5; design <- if (i == 2L) "T2-i1-d3" else sprintf("T2-i%d-d%d", (i - 1L) %% 3L + 1L, (i - 1L) %% 2L + 1L)
  k_root <- if (own) S$run2 else S$stagec; n_root <- if (own) S$run2 else S$a4cpl; data_root <- if (own) S$own_data else S$stagec
  seed_key <- paste0("fit|", id, "|karst|default"); seed <- kn_run2_seed(seed_key)
  res <- kn_e2_run_karst(list(train = list(counts = counts), seed = seed, seed_key = seed_key, beta = beta), list())
  data_sha <- kt_store(file.path(abs_(data_root), "datasets", "made_up", paste0(id, ".rds")), list(dataset_id = id, counts = counts))
  fit_rec <- list(dataset_id = id, seed = seed, seed_key = seed_key, beta_given = beta, minobs = res$minobs, map = res$map, extra = res$extra, state = if (coupled) res$state else NULL)
  fit_id <- paste0(id, "__fit__karst__default__none")
  fit_sha <- kt_store(file.path(abs_(k_root), "fits", "karst", "lit1", paste0(fit_id, ".rds")), fit_rec)
  parent <- named_start(counts); keys <- kn_run2_fc_seed_keys(id); seeds <- kn_run2_seed(keys)
  u <- unique(c(as.character(res$map$k), names(parent)))
  fit_true <- stats::setNames(0.31 + 0.9 * ((seq_along(u) * 0.6180339 + i / 17) %% 1), u)
  f0 <- sum(kn_e2_on(parent, u) * fit_true) / sum(kn_e2_on(parent, u))
  maps <- list(karst = res$map[, c("k", "mean")], ref_true_landscape = data.frame(k = u, mean = unname(fit_true), stringsAsFactors = FALSE), ref_neutral = data.frame(k = u, mean = f0, stringsAsFactors = FALSE))
  short <- c(karst = "K0", ref_true_landscape = "T", ref_neutral = "N")
  arm_of <- c(karst = "oracle", ref_true_landscape = "both", ref_neutral = "oracle")
  run <- function(m, map, arm, fit_id, fit_sha) {
    e <- kn_e2_engine(map, parent, beta, KR2$horizons, seeds, keys, extra = if (m == "karst") list() else list(f0 = f0))
    c(list(dataset_id = id, method = m, arm = arm, variant = "none", beta_fit = beta, beta_forecast = beta, fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE),
           seeds = seeds, seed_keys = keys, run_status = "ok"), e)
  }
  recs <- list(); shas <- c(); fc_id <- c()
  for (m in names(maps)) {
    r <- run(m, maps[[m]], "oracle", fit_id, fit_sha)
    recs[[short[[m]]]] <- r; fc_id[[short[[m]]]] <- paste0(id, "__fc__", m, "__", arm_of[[m]], "__none")
    shas[[short[[m]]]] <- stored_record(file.path(abs_(if (m == "ref_neutral") n_root else k_root), "forecasts", m, "lit1", paste0(fc_id[[short[[m]]]], ".rds")), r, data_sha)
  }
  d_root <- if (own) S$run2 else S$a4cpl; fit_home <- if (own) S$run2 else S$stagec
  dfit_id <- paste0(id, "__fit__karst__default__default")
  dfit_sha <- kt_store(file.path(abs_(fit_home), "fits", "karst", "lit1", paste0(dfit_id, ".rds")), fit_rec)
  drecs <- list(); dfc <- c(); dsha <- c()
  for (m in c("karst", "ref_neutral")) {
    map <- if (m == "karst") res$map[, c("k", "mean")] else data.frame(k = u, mean = f0, stringsAsFactors = FALSE)
    s <- short[[m]]; drecs[[s]] <- run(m, map, "default", dfit_id, dfit_sha); dfc[[s]] <- paste0(id, "__fc__", m, "__default__none")
    dsha[[s]] <- stored_record(file.path(abs_(d_root), "forecasts", m, "lit1", paste0(dfc[[s]], ".rds")), drecs[[s]], data_sha)
  }
  cells_of <- function(h) { x <- stats::setNames(floor(40 + 900 * ((seq_along(u) * 0.4142135 + h / 37 + i / 11) %% 1)), u); x[length(u)] <- 0; x }
  tg <- list(dataset_id = id, parent = parent, U = u, ref_set = data.frame(karyotype = u, fitness = unname(fit_true), viable = TRUE, stringsAsFactors = FALSE), f0 = f0,
             horizons = stats::setNames(lapply(c(11, 26, 70), function(h) { x <- cells_of(h); draw <- stats::setNames(c(600, 40)[seq_len(min(2L, length(u)))], u[seq_len(min(2L, length(u)))])
               list(target_day = h + 1L, scored_forecast = TRUE, draw = draw, truth_on_U = x, truth_out_cells = 3, truth_out_karyotypes = 1L, S_size = length(u) + 1L, truth_cells = sum(x) + 3) }), c("11", "26", "70")),
             unscored_horizons = character(0))
  tf <- ke4_target_file(abs_(k_root), list(rate_id = "lit1", dataset_id = id)); dir.create(dirname(tf), recursive = TRUE, showWarnings = FALSE); saveRDS(tg, tf)
  nodes_k <- unique(c(rownames(counts), as.character(res$map$k)))
  have <- nodes_k %in% rownames(counts)
  c0 <- ifelse(have, counts[match(nodes_k, rownames(counts)), 1L], 0); c1 <- ifelse(have, counts[match(nodes_k, rownames(counts)), 2L], 0)
  fitness <- 0.31 + 0.9 * ((seq_along(nodes_k) * 0.7320508 + i / 13) %% 1)
  truth <- list(dataset_id = id, base_id = ids$base_seed[i], condition_id = "c1", rate_level = "lit1", generator = "made_up", design_id = design, truth_valid = TRUE, component_class = NULL,
                patches_crossed = NA_real_, nodes = data.frame(karyotype = nodes_k, distance = ifelse(c0 + c1 > 0, 0L, 1L), count_t0 = c0, count_t1 = c1, in_benchmark = TRUE, partner = FALSE,
                                                               fitness = fitness, rate = fitness - 0.2, multiplier = 1, dominant = NA_integer_, stringsAsFactors = FALSE))
  kt_store(file.path(abs_(k_root), "truths", "truth", "lit1", paste0(id, "__truth.rds")), list(dataset_id = id, status = "ok", truth = truth))
  th <- ke4_target_horizons(tg)
  members <- function(rr, fid) do.call(rbind, lapply(names(rr), function(m) { x <- ka4u_units_of(rr[[m]], th$target, th$scored, NULL); x$member <- m; x$source_member <- m; x$forecast_id <- fid[[m]]; if (coupled) x$truth_valid <- TRUE; x }))      # own and control records hold no truth_valid: the common case
  mem <- members(recs, fc_id); dmem <- members(drecs, dfc)
  # alfak's two builds: made-up scores; e05 has no forecast of the main build
  alfak <- function(m) do.call(rbind, lapply(KUB2B$alfak, function(a) { x <- m[m$member == "K0", ]; x$member <- a; x$log_score <- x$log_score - 0.4; if (id == "e05" && a == "Am") { x$status <- "no forecast"; x$log_score <- NA_real_ }; x }))
  mem <- rbind(mem, alfak(mem)); dmem <- rbind(dmem, alfak(dmem))
  urow <- paste0(id, "__units")
  check <- data.frame(member = c("K0", "T", "N"), done = TRUE, stringsAsFactors = FALSE)
  kt_store(file.path(abs_(S[[if (own) "a4own" else "a4cpl"]]), "a4_units_u1", "lit1", paste0(urow, ".rds")),
           list(dataset_id = id, records = list(list(arm = "oracle", members = mem, checks = check), list(arm = "default", members = dmem, checks = check)),
                inputs = stats::setNames(c(shas[["K0"]], shas[["T"]], shas[["N"]]), c("record:K0:oracle", "record:T:oracle", "record:N:oracle"))))
  data.frame(dataset_id = id, population_id = paste0("pop_", i), base_seed = ids$base_seed[i], condition_id = "c1", set = "made_up", rate_id = "lit1", generator = "made_up", design_id = design,
             split = "development", cutoff_day = "11", n_tp = "2", beta_own = format(beta, digits = 17), group = if (g == "pool3") "iso" else if (coupled) "cpl" else g,
             level = if (coupled) "str" else NA_character_, event = "no", seeds = "old", twin = "no", row_id = urow, own = own, stringsAsFactors = FALSE)
}

rows <- do.call(rbind, lapply(which(ids$eligible), make_one))
for (which_ in c("own", "cpl")) {
  z <- rows[rows$own == (which_ == "own"), setdiff(names(rows), "own")]
  tabs <- file.path(fs, S[[c(own = "a4own", cpl = "a4cpl")[[which_]]]], "tables"); tf <- file.path(tabs, S$units_table[[which_]])
  dir.create(tabs, recursive = TRUE, showWarnings = FALSE); kn_run2_write_tsv(z, tf)
  kn_run2_write_tsv(data.frame(role = "output", file = basename(tf), sha256 = kn_run2_sha256(tf)), file.path(tabs, S$units_manifest[[which_]]))
}

# ---- the labelled cells, made up: one cell is invalid (day 70 of the design of e02) ----------------------------------------------------------------
designs <- c(sprintf("T2-i%d-d%d", rep(1:3, 2), rep(1:2, each = 3)), "T2-i1-d3")
inv <- expand.grid(condition_id = "c1", design_id = designs, generator = "made_up", measure = c("forecast_h1", "forecast_h2", "forecast_h3"), rate_set = "main", label = "made_up", stringsAsFactors = FALSE)
inv$label[inv$design_id == "T2-i1-d3" & inv$measure == "forecast_h3"] <- "truth-invalid at this design"
w(inv, KL2G$truth_cells)
cells <- unique(expand.grid(condition_id = "c1", design_id = designs, generator = "made_up", measure = "fit", rate_set = "main", label = "made_up", stringsAsFactors = FALSE))
w(cells, KUB22$land_cells)

# ---- constants of the test, in the study's copy of the library and in this session ------------------------------------------------------------------
counts_want <- list(eligible = c(held_own_pool3 = 5L, held_cpl_old15 = 2L, `all_bg-G` = 2L, `all_bg-MG` = 2L), left = c(held_own_pool3 = 1L, held_cpl_old15 = 0L, `all_bg-G` = 0L, `all_bg-MG` = 0L),
                    bases = c(held_own_pool3 = 5L, held_cpl_old15 = 2L, `all_bg-G` = 2L, `all_bg-MG` = 2L), halves = c(`all_bg-G:heldout` = 1L, `all_bg-G:pilot` = 1L, `all_bg-MG:heldout` = 1L, `all_bg-MG:pilot` = 1L))
made_sha <- c(land = kn_run2_sha256(file.path(fs, KUB22$land_cells)), truth = kn_run2_sha256(file.path(fs, KL2G$truth_cells)))
cat("\n# constants of the made-up study (added by the test)\n", "KUB2B$counts <- ", paste(deparse(counts_want), collapse = " "), "\nKUB2B$n_pilot <- ", length(T_PILOT), "L\nKUB2B$n_controls <- 2L\n",
    "kua2b_replace_frozen <- kua2b_replace\nkua2b_replace <- function() {\n  kua2b_replace_frozen()\n",
    "  k <- get(\"KUB22\", globalenv()); k$land_cells_sha256 <- \"", made_sha[["land"]], "\"; assign(\"KUB22\", k, globalenv())\n",
    "  k <- get(\"KL2G\", globalenv()); k$truth_cells_sha256 <- \"", made_sha[["truth"]], "\"; assign(\"KL2G\", k, globalenv())\n}\n",
    sep = "", file = file.path(fs, "R", "kn_ua_s2b_lib_Ver2.R"), append = TRUE)
KUB2B$n_pilot <- length(T_PILOT)
KUB22$land_cells_sha256 <- made_sha[["land"]]; KL2G$truth_cells_sha256 <- made_sha[["truth"]]

sha_line <- function(f) paste0(kn_run2_sha256(file.path(fs, f)), "  ", f)
writeLines(vapply(sort(code, method = "radix"), sha_line, ""), file.path(fs, KUB2B$list))
writeLines(sha_line(KUB2B$list), file.path(fs, sub("\\.txt$", ".sha256", KUB2B$list)))
list_sha <- kn_run2_sha256(file.path(fs, KUB2B$list))
# the steps run in this session are those of the made-up study: its code list is the present one (kua2b_load set the study; run from one study both are the same)
assign("KN_STUDY_2B", fs, globalenv())

root <- file.path(fs, "results_hpc", "ua", "ua_s2b_20261228")
dir.create(root, recursive = TRUE, showWarnings = FALSE)
libs <- kub22_libs(fs)
gate <- function(lines) { dir.create(file.path(fs, "log"), showWarnings = FALSE); writeLines(lines, file.path(fs, KUB2B$gate)) }
good_gate <- c("PASS", paste(KUB2B$spec_sha256, KUB2B$spec_file), paste(list_sha, KUB2B$list), "label ua_s2b_20261228")
det_dir <- file.path(fs, "build", "ua_det")
tab <- function(n, r = root) kub22_table(r, n)
run_table <- function(name, tag = NULL, r = root) { f <- file.path(r, "tables", name); for (i in seq_len(nrow(tab(name, r)))) quiet(kua2b_run_row(fs, f, i, tag, det_dir = det_dir, land_cells = cells)) }
# all bundles, forecasts and unit records of a label
run_all <- function(r = root, tag = "u1") {
  m <- kub22_manifest(r, "main"); outs <- m$file[m$role == "output"]
  for (n in grep("_bundle_", outs, value = TRUE)) run_table(n, r = r)
  for (n in grep("_fc_", outs, value = TRUE)) run_table(n, r = r)
  run_table("tasks_ua_s2a2_units.tsv", tag, r); run_table("tasks_ua_s2a2_units_default.tsv", tag, r)
}
# the pinned folder of 2A-2 with a units table of the two pilot data sets and its manifest
pilot_folder <- function() {
  s <- file.path(fs, "results_hpc", "ua", KUB2B$s2a2_label)
  f <- file.path(s, "tables", "tasks_ua_s2a2_units.tsv"); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  kn_run2_write_tsv(data.frame(dataset_id = T_PILOT, split = "development", stringsAsFactors = FALSE), f)
  kn_run2_write_tsv(data.frame(role = "output", file = basename(f), sha256 = kn_run2_sha256(f)), file.path(s, "tables", "ua_s2a2_manifest_main.tsv"))
  s
}
# the records of 2A-1 and 2A-2 stand in as copies of a run; those of 2A-2 carry the pilot set names and the control data sets of B2
stand_ins <- function() {
  s2a <- file.path(fs, "results_hpc", "ua", "stand_s2a"); s2a2 <- file.path(fs, "results_hpc", "ua", "stand_s2a2")
  for (s in c(s2a, s2a2)) { unlink(s, recursive = TRUE); dir.create(s); file.copy(list.files(root, full.names = TRUE), s, recursive = TRUE) }
  u <- tab("tasks_ua_s2a2_units.tsv")
  x <- u[u$dataset_id %in% c("e08", "e10"), ]; x$ua_group <- ifelse(x$dataset_id == "e08", "bg-G", "bg-MG")
  kn_run2_write_tsv(x, file.path(s2a2, "tables", "tasks_ua_s2a2_units.tsv"))
  list(s2a = s2a, s2a2 = s2a2)
}
# check A2 on stand-ins: from the run of r_, the records and tables that 2A-2 and 2A-1 would hold (pilot set names; stored distances)
a2_prepare <- function(s2a, s2a2, r_ = root) {
  u <- tab("tasks_ua_s2a2_units.tsv", r_)
  # the records of 2A-2 carry the pilot set names
  pilot_name <- function(x) sub("^(held|all)_", "pilot_", x)
  for (d in u$dataset_id) for (mode in c("main", "default")) {
    f <- kub22_units_file(s2a2, "u1", "lit1", d, mode); r <- readRDS(f); r$pilot_set <- pilot_name(r$pilot_set); kt_store(f, r)
  }
  u$pilot_set <- pilot_name(u$pilot_set)
  kn_run2_write_tsv(u, file.path(s2a2, "tables", "tasks_ua_s2a2_units.tsv"))
  kn_run2_write_tsv(u, file.path(s2a2, "tables", "tasks_ua_s2a2_units_default.tsv"))
  # the unit records of 2A-1 stand in: this run's records with the stored distances d_base and pred0
  reuse <- do.call(rbind, lapply(u$dataset_id, function(d) {
    r <- readRDS(kub22_units_file(r_, "u1", "lit1", d, "main")); r$members$d_base <- r$members$d_true; r$members$pred0 <- r$members$d_all
    f <- file.path(s2a, "stand_units", paste0(d, ".rds")); sha <- kt_store(f, r)
    data.frame(dataset_id = d, role = "unit_2a1", file = substring(f, nchar(fs) + 2L), sha256 = sha)
  }))
  kn_run2_write_tsv(reuse, file.path(s2a2, "tables", "ua_s2a2_reuse.tsv"))
  kn_run2_write_tsv(data.frame(dataset_id = u$dataset_id, unit_root = u$unit_label, unit_row_id = u$unit_row_id, unit_sha = u$unit_sha, split = "development"), file.path(s2a, "tables", "tasks_ua_s2a_units.tsv"))
  dir.create(file.path(s2a2, "score_main"), showWarnings = FALSE); dir.create(file.path(s2a2, "score_default"), showWarnings = FALSE)
  repro <- data.frame(set = "pilot_own_pool3", arm = "K0m", ref = "K0", engine = "abm5", signal_seeded = NA_real_)
  kn_run2_write_tsv(repro, file.path(s2a2, "score_main", "ua_repro.tsv"))
  kn_run2_write_tsv(data.frame(set = "none", engine = "abm5", arm = "x", ref = "y", D = 1), file.path(s2a2, "score_default", "ua_default.tsv"))
}
# the stored tables of 2A-2 stand in: those of a first run of check A2 (`first`)
a2_fill <- function(first, s2a2) {
  for (f in list.files(first, pattern = "^ua_.*\\.tsv$")) if (!(f %in% c("ua_repro_seeded.tsv", "ua_check_old.tsv"))) file.copy(file.path(first, f), file.path(s2a2, "score_main", f), overwrite = TRUE)
  file.copy(file.path(first, "ua_repro_seeded.tsv"), file.path(s2a2, "score_main", "ua_repro.tsv"), overwrite = TRUE)
  file.copy(file.path(first, "ua_diff.tsv"), file.path(s2a2, "score_default", "ua_default.tsv"), overwrite = TRUE)
  # the default-rate scoring of 2A-2 has the other tables of its list too
  for (n in c("ua_ls", "ua_w1", "ua_start_share", "ua_counts", "ua_failures", "ua_close_pairs", "ua_no_distance", "kh/ua_kh")) if (file.exists(file.path(first, paste0(n, ".tsv")))) {
    dir.create(dirname(file.path(s2a2, "score_default", n)), recursive = TRUE, showWarnings = FALSE); file.copy(file.path(first, paste0(n, ".tsv")), file.path(s2a2, "score_default", paste0(n, ".tsv")), overwrite = TRUE) }
  dir.create(file.path(s2a2, "score_main", "kh"), showWarnings = FALSE); file.copy(file.path(first, "kh", "ua_kh.tsv"), file.path(s2a2, "score_main", "kh", "ua_kh.tsv"), overwrite = TRUE)
  # ua_guard52 of 2A-2 carries the note of 2A-2, taken from its frozen library
  e <- new.env(); sys.source(file.path(KT_STUDY, "R", "kn_ua_2a2_b_lib_Ver2.R"), e)
  g <- file.path(s2a2, "score_main", "ua_guard52.tsv"); x <- kl2g_read_plain(g); x$note <- e$KUB22$note52; kn_run2_write_tsv(x, g)
}
