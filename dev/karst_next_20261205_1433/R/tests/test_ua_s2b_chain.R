# test_ua_s2b_chain.R -- line UA, stage 2B: the whole chain on a made-up study under tempdir(), in main mode behind an opening gate of its own: tables, bundles and forecasts of both rates,
# unit records, checks B1 to B4, one scoring; check A6 (a data set with one karyotype); refusals (A4); the comparing programs on a copy of the run. A new file. No real record is read.
#
#   Rscript R/tests/test_ua_s2b_chain.R       R_LIBS: a karst library and alfakR with predict_evo. One core. About a minute. KT_CODE: folder whose stage 2B files are tested (default: the study).

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY, KN_E2_TEST_ENGINE_POP = "2000")
source(file.path(KT_STUDY, "R", "kn_guard.R"))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(kt_code_path("R/kn_ua_s2b_lib.R"))
kua2b_load(KT_STUDY)
for (f in c("R/kn_ua_s2b_tables.R", "R/kn_ua_s2b_run.R", "R/kn_ua_s2b_score.R", "R/kn_ua_s2b_check_run.R", "R/kn_ua_s2b_check_chain.R", "R/kn_ua_s2b_check_old.R")) sys.source(kt_code_path(f), globalenv())
for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
quiet <- function(x) invisible(utils::capture.output(x))

# ---- the made-up study ----------------------------------------------------------------------------------------------------------------------------

listed <- readLines(file.path(KT_STUDY, KUB2B$list))
code <- sub("^[0-9a-f]{64} +", "", listed)
fs <- kt_fake_study(code, fs = file.path(normalizePath(tempdir()), "kt2b"))
S <- KL2G$src
w <- function(x, f) { dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, file.path(fs, f), sep = "\t", quote = FALSE, row.names = FALSE) }
# e01 has one starting karyotype; e11 has no default forecast status ok and is left out
ids <- data.frame(id = sprintf("e%02d", 1:11), ua_group = c(rep("pool3", 4L), "stageC_old", "stageC_old", "bg-G", "bg-G", "bg-MG", "bg-MG", "pool3"),
                  ua_half = c("heldout", "heldout", "heldout", "heldout", "heldout", "heldout", "heldout", "pilot", "heldout", "pilot", "heldout"), eligible = c(rep(TRUE, 10L), FALSE), stringsAsFactors = FALSE)
ids$base_seed <- as.character(100L + seq_len(nrow(ids)))
w(data.frame(population_id = c(paste0("pop_", 1:11), "pop_s"), split = c(rep("development", 11), "sealed")), "design/tables/populations.tsv")
w(data.frame(dataset_id = c(ids$id, "kt_sealed"), population_id = c(paste0("pop_", 1:11), "pop_s"), split = c(rep("development", 11), "sealed")), "design/tables/datasets.tsv")
w(data.frame(dataset_id = ids$id, ua_group = ids$ua_group, base_seed = ids$base_seed, oracle_K0_day = ifelse(ids$eligible, "TRUE", "FALSE"), split = "development"), KUB2B$inventory)
w(data.frame(group = ids$ua_group, base_seed = ids$base_seed, ua_half = ids$ua_half), KUB2B$split_bases)
kt_guard(fs)
kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))
abs_ <- function(p) file.path(fs, p)
stored_record <- function(f, rec, data_sha) kt_store(f, rec, list(`cmp:input_sha256:dataset` = data_sha, node = "made_up_node"))

counts_single <- function() kt_counts(list(`2.2.2.2` = c(500, 900), `3.2.2.2` = c(200, 0), `2.1.2.2` = c(120, 0), `2.2.3.2` = c(60, 0), `2.2.2.3` = c(20, 0)))

# One data set: data, fit, K0, N, T at the true rate, fit, K0, N at the default rate, target, truth object, the stored unit record of line L2d (both arms, with alfak's two builds).
make_one <- function(i) {
  id <- ids$id[i]; g <- ids$ua_group[i]; coupled <- g == "stageC_old"; own <- !coupled
  counts <- if (i == 1L) counts_single() else if (i %% 2L == 1L) kt_counts_off() else kt_counts_in()
  if (i > 1L) counts[, 2L] <- counts[, 2L] + (seq_len(nrow(counts)) * i) %% 7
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
  members <- function(rr, fid) do.call(rbind, lapply(names(rr), function(m) { x <- ka4u_units_of(rr[[m]], th$target, th$scored, NULL); x$member <- m; x$source_member <- m; x$forecast_id <- fid[[m]]; x$truth_valid <- TRUE; x }))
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
sha_line <- function(f) paste0(kn_run2_sha256(file.path(fs, f)), "  ", f)
writeLines(vapply(sort(code, method = "radix"), sha_line, ""), file.path(fs, KUB2B$list))
writeLines(sha_line(KUB2B$list), file.path(fs, sub("\\.txt$", ".sha256", KUB2B$list)))
list_sha <- kn_run2_sha256(file.path(fs, KUB2B$list))

counts_want <- list(eligible = c(held_own_pool3 = 4L, held_cpl_old15 = 2L, `all_bg-G` = 2L, `all_bg-MG` = 2L), left = c(held_own_pool3 = 1L, held_cpl_old15 = 0L, `all_bg-G` = 0L, `all_bg-MG` = 0L),
                    bases = c(held_own_pool3 = 4L, held_cpl_old15 = 2L, `all_bg-G` = 2L, `all_bg-MG` = 2L), halves = c(`all_bg-G:heldout` = 1L, `all_bg-G:pilot` = 1L, `all_bg-MG:heldout` = 1L, `all_bg-MG:pilot` = 1L))
root <- file.path(fs, "results_hpc", "ua", "ua_s2b_20261228")
dir.create(root, recursive = TRUE, showWarnings = FALSE)
libs <- kub22_libs(fs)
gate <- function(lines) { dir.create(file.path(fs, "log"), showWarnings = FALSE); writeLines(lines, file.path(fs, KUB2B$gate)) }
good_gate <- c("PASS", paste(KUB2B$spec_sha256, KUB2B$spec_file), paste(list_sha, KUB2B$list), "label ua_s2b_20261228")
make <- function(expected = counts_want, mode = "main", r = root, ...) quiet(kua2b_make_tables(fs, r, mode, libs, expected = expected, ...))

kt_block("refusals before the tables (A4)", {
  kt_stops("no gate", make(), "gate .*missing")
  gate(c("FAIL", good_gate[-1L])); kt_stops("a gate that does not start with PASS", make(), "does not start with PASS")
  gate(c("PASS", "0000", good_gate[3:4])); kt_stops("a gate with another sha256", make(), "sha256 of the spec")
  gate(c(good_gate[1:3], "label ua_s2b_20261229")); kt_stops("a gate with another label", make(), "does not name the label")
  gate(c(good_gate, "label ua_s2b_20261229")); kt_stops("a gate with two labels", make(), "no other")
  gate(good_gate)
  f <- file.path(fs, "R", "kn_ua_s2b_score.R"); raw <- readLines(f); cat("# changed\n", file = f, append = TRUE)
  kt_stops("a changed file of the code list", make(), "differs from the code list"); writeLines(raw, f)
  kt_stops("main mode under the test label", make(r = file.path(fs, "results_hpc", "ua", KUB2B$test_label)), "test mode only")
  t_root <- file.path(fs, "results_hpc", "ua", KUB2B$test_label); dir.create(t_root, showWarnings = FALSE)
  kt_stops("test mode: a held-out id is refused before any file is opened", make(mode = "test", r = t_root, ids = c("e07", "e02"), pilot_ids = "e07"), "no file opened")
  kt_stops("numbers of data sets other than the spec's stop", make(expected = KUB2B$counts), "differs from the numbers of the spec")
  f <- file.path(fs, KUB2B$split_bases); raw <- readLines(f); x <- raw; x[3L] <- sub("heldout$", "other", x[3L]); writeLines(x, f)
  kt_stops("a base with an unknown half", make(), "unknown half"); writeLines(raw, f)
  kt_ok("nothing was written by the refused runs", !file.exists(file.path(root, "tables")))
})

kt_block("a missing default-rate record is a stop", {
  f <- kua2_record_file(fs, S$run2, "forecast", "karst", "lit1", "e02__fc__karst__default__none")
  file.rename(f, paste0(f, ".aside"))
  kt_stops("tables: a data set without a default-rate record", make(), "default-rate record")
  file.rename(paste0(f, ".aside"), f)
})

# ---- the chain ------------------------------------------------------------------------------------------------------------------------------------

tab <- function(n) kub22_table(root, n)
det_dir <- file.path(fs, "build", "ua_det")
cells <- unique(expand.grid(condition_id = "c1", design_id = sprintf("T2-i%d-d%d", rep(1:3, 2), rep(1:2, each = 3)), generator = "made_up", measure = "fit", rate_set = "main", label = "made_up", stringsAsFactors = FALSE))
run_table <- function(name, tag = NULL) { f <- file.path(root, "tables", name); for (i in seq_len(nrow(tab(name)))) quiet(kua2b_run_row(fs, f, i, tag, det_dir = det_dir, land_cells = cells)) }
man <- NULL
kt_block("tables", {
  make()
  man <<- kub22_manifest(root, "main")
  outs <- man$file[man$role == "output"]
  u <- tab("tasks_ua_s2a2_units.tsv")
  kt_ok("tables: ten data sets, the one without a forecast left out, halves and sets", nrow(u) == 10L && !("e11" %in% u$dataset_id) && sum(u$pilot_set == "held_own_pool3") == 4L)
  kt_ok("tables: two arms at two rates, no other", setequal(grep("_fc_", outs, value = TRUE), sprintf("tasks_ua_s2b_fc_%s_%s.tsv", rep(c("true", "default"), each = 2), KUB2B$C)))
  d <- tab("tasks_ua_s2a2_units_default.tsv")
  kt_ok("tables: no true-landscape forecast at the default rate", !any(grepl("T@", d$members)) && all(is.na(d$def_t_sha)) && all(grepl("K0m@abm5@default@new", d$members)))
  kt_stops("tables: a written label is never overwritten", make(), "exist already")
  f <- tab("tasks_ua_s2b_fc_true_K0m.tsv")
  kt_stops("run: a task that is not one row", quiet(kua2b_run_row(fs, file.path(root, "tables", "tasks_ua_s2b_fc_true_K0m.tsv"), 99L)), "exactly one")
  other <- file.path(root, "tables", "other.tsv"); file.copy(file.path(root, "tables", "tasks_ua_s2b_fc_true_K0m.tsv"), other)
  kt_stops("run: a table that is not in the manifest", quiet(kua2b_run_row(fs, other, 1L)), "not in the manifest"); unlink(other)
  x <- readLines(file.path(root, "tables", "ua_s2b_allowed.tsv"))
  kt_stops("run: a changed list of data sets", { writeLines(x[-2L], file.path(root, "tables", "ua_s2b_allowed.tsv")); quiet(kua2b_run_row(fs, file.path(root, "tables", "tasks_ua_s2b_fc_true_K0m.tsv"), 1L)) }, "differs from the manifest")
  writeLines(x, file.path(root, "tables", "ua_s2b_allowed.tsv"))
  # a table and the manifest changed together: the data set list and the split column are still asked
  altered <- function(name, change, use) {
    f <- file.path(root, "tables", name); m <- kub22_manifest_file(root, "main"); keep <- list(readLines(f), readLines(m))
    on.exit({ writeLines(keep[[1L]], f); writeLines(keep[[2L]], m) })
    old <- kn_run2_sha256(f); writeLines(change(keep[[1L]]), f); writeLines(sub(old, kn_run2_sha256(f), keep[[2L]], fixed = TRUE), m)
    use(file.path(root, "tables", "tasks_ua_s2b_fc_true_K0m.tsv"))
  }
  altered("ua_s2b_allowed.tsv", function(l) l[!startsWith(l, "e01\t")], function(tf) kt_stops("run: a data set that is not in the list", quiet(kua2b_run_row(fs, tf, 1L)), "not in the list"))
  altered("tasks_ua_s2b_fc_true_K0m.tsv", function(l) { l[2L] <- sub("development", "sealed", l[2L]); l }, function(tf) kt_stops("run: a sealed row is no task", quiet(kua2b_run_row(fs, tf, 1L)), "exactly one|sealed"))
})

kt_block("bundles, forecasts, units", {
  outs <- man$file[man$role == "output"]
  for (n in grep("_bundle_", outs, value = TRUE)) run_table(n)
  for (n in grep("_fc_", outs, value = TRUE)) run_table(n)
  kt_ok("A6: the data set with one karyotype has a bundle and forecasts at both rates", {
    b <- kua2_read_done(kua22_bundle_file(root, root, "true", "lit1", "e01"))$rec
    all(vapply(c("true", "default"), function(r) all(vapply(KUB2B$C, function(a) !is.null(kua2_read_done(kua22_fc_file(root, a, "abm5", "lit1", "e01", r))$rec$q), NA)), NA)) && length(b$parent) == 1L && names(b$parent) == "2.2.2.2" })
  run_table("tasks_ua_s2a2_units.tsv", "u1")
  run_table("tasks_ua_s2a2_units_default.tsv", "u1")
  r <- readRDS(kub22_units_file(root, "u1", "lit1", "e01", "main"))
  kt_ok("A6: its unit record holds every arm with three days of finite score", all(table(r$members$arm) == 3L) && all(c("K0", "N", "T", "K0m", "F1b-m") %in% r$members$arm) && all(is.finite(r$members$log_score)))
  rd <- readRDS(kub22_units_file(root, "u1", "lit1", "e02", "default"))
  kt_ok("units: the default record has the default arms and no T", setequal(rd$members$arm, c("K0+default", "N+default", "K0m+default", "F1b-m+default")) && !is.null(rd$truth_valid))
})

kt_block("B1 to B4", {
  # the stored forecasts of the pilot control data sets stand in as a copy of this run
  s2a <- file.path(fs, "results_hpc", "ua", "stand_s2a"); s2a2 <- file.path(fs, "results_hpc", "ua", "stand_s2a2")
  dir.create(s2a); file.copy(list.files(root, full.names = TRUE), s2a, recursive = TRUE); dir.create(s2a2); file.copy(list.files(root, full.names = TRUE), s2a2, recursive = TRUE)
  u <- tab("tasks_ua_s2a2_units.tsv")
  u$ua_group[u$dataset_id %in% c("e08", "e10")] <- ifelse(u$dataset_id[u$dataset_id %in% c("e08", "e10")] == "e08", "bg-G", "bg-MG")
  u <- u[u$dataset_id %in% c("e08", "e10"), ]
  kn_run2_write_tsv(u, file.path(s2a2, "tables", "tasks_ua_s2a2_units.tsv"))
  out <- utils::capture.output(ok <- kua2b_check_run(fs, root, "u1", s2a, s2a2, expected = counts_want, n_controls = 2L))
  kt_ok("B1 to B4 pass on the made-up run", isTRUE(ok) && sum(grepl("^B[1-4]: PASS", out)) == 4L)
  kt_ok("B1 to B4: no score on the screen", !any(grepl("-[0-9]\\.[0-9]{3}", out)))
  f <- kua22_fc_file(s2a2, "K0m", "abm5", "lit1", "e08", "default")
  kt_altered(f, function(r) { r$q[["11"]] <- r$q[["11"]] * 0.5; r }, function(sha) kt_ok("B2: a control forecast that differs fails", { quiet(x <- kua2b_check_run(fs, root, "u1", s2a, s2a2, expected = counts_want, n_controls = 2L)); !x }))
})

res <- NULL
kt_block("the scoring", {
  score <- function(...) quiet(res <<- kua2b_score(fs, root, "u1", n_boot = 100L, ...))
  uf <- kub22_units_file(root, "u1", "lit1", "e02", "default"); file.rename(uf, paste0(uf, ".aside"))
  kt_stops("scorer: --restart without an earlier start is refused", score(restart = TRUE), "without an earlier start")
  kt_stops("scorer: a unit record short stops before any is read", score(), "1 of 10 unit records are absent")
  kt_ok("scorer: the start file is written first (spec 8)", file.exists(file.path(fs, KUB2B$started)))
  kt_stops("scorer: a second start without --restart is refused", score(), "started before")
  file.rename(paste0(uf, ".aside"), uf)
  score(restart = TRUE)
  kt_ok("scorer: one restart of a scoring without a complete manifest writes the tables", file.exists(file.path(root, "score_s2b", "ua_manifest.tsv")))
  d <- res$files$ua_decision
  kt_ok("scorer: too few bases, so no word is read and nothing is named", all(d$value[d$item == "word C2-C1"] == "not read") && d$value[d$item == "named"] == "nothing")
  kt_ok("scorer: the guardrails that cannot be read say so", all(res$files$ua_guardrails$state %in% c("holds", "cannot be read")))
  a <- res$files$ua_alfak
  x <- a[a$set == "held_cpl_old15" & a$arm == "K0m" & a$ref == "Am", ]
  kt_ok("scorer: the missing alfak forecast is counted, its data set left out of that row", nrow(x) == 1L && x$n_without_alfak == 1L && x$n_data_sets == 1L)
  kt_stops("scorer: a second scoring is refused", score(), "score folder")
  kt_stops("scorer: a restart after a complete scoring is refused", score(restart = TRUE), "score folder|complete manifest|once")
  unlink(file.path(root, "score_s2b"), recursive = TRUE)
  kt_stops("scorer: a second scoring is refused without the score folder too", score(), "started before")
  r2 <- file.path(fs, "results_hpc", "ua", "ua_s2b_20261229"); gate(c(good_gate[1:3], "label ua_s2b_20261229")); dir.create(r2)
  file.copy(list.files(root, full.names = TRUE), r2, recursive = TRUE)
  kt_stops("scorer: a second scoring under another date label is refused", quiet(kua2b_score(fs, r2, "u1", n_boot = 100L)), "started before|another label folder")
  gate(good_gate)
})

kt_block("a failed forecast", {
  unlink(file.path(fs, KUB2B$started))
  uf <- kub22_units_file(root, "u1", "lit1", "e03", "main")
  kt_altered(uf, function(r) { j <- r$state$arm == "F1b-m"; r$state$run_status[j] <- "error"; r$members$status[r$members$arm == "F1b-m"] <- "error"; r }, function(sha) {
    quiet(res <<- kua2b_score(fs, root, "u1", n_boot = 100L))
    f <- res$files$ua_failures
    kt_ok("a failed forecast is counted and above 5% marked", f$n_failed[f$arm == "F1b-m"] == 1L && f$above_5pct[f$arm == "F1b-m"] == "yes")
    g <- res$files$ua_guardrails
    kt_ok("F-d of the set of the failed forecast: more than 5% of the valid units without a score", g$value[g$C == "F1b-m" & startsWith(g$id, "F-d records") & g$set == "held_own_pool3"] > 0.05)
  })
})

kt_block("check A1 compare on copies", {
  s2a <- file.path(fs, "results_hpc", "ua", "stand_s2a"); s2a2 <- file.path(fs, "results_hpc", "ua", "stand_s2a2")
  unlink(file.path(root, "score_s2b"), recursive = TRUE); unlink(file.path(fs, KUB2B$started))
  quiet(kua2b_score(fs, root, "u1", n_boot = 100L))
  kn_run2_write_tsv(tab("tasks_ua_s2a2_units.tsv"), file.path(s2a2, "tables", "tasks_ua_s2a2_units.tsv"))
  n <- NULL; out <- utils::capture.output(n <- kua2b_compare_chain(fs, root, "u1", s2a, s2a2, "u1"))
  kt_ok("A1: a copy of the run compares equal, and the scorer counts the units of the records", n == 0L && any(grepl("A1 holds", out)))
  f <- kua22_fc_file(s2a2, "F1b-m", "abm5", "lit1", "e04", "default")
  kt_altered(f, function(r) { r$map$mean[1L] <- r$map$mean[1L] + 1e-9; r }, function(sha) kt_ok("A1: a changed stored forecast is found", { quiet(n <- kua2b_compare_chain(fs, root, "u1", s2a, s2a2, "u1")); n == 1L }))
})

kt_block("check A2 on stand-ins", {
  s2a <- file.path(fs, "results_hpc", "ua", "stand_s2a"); s2a2 <- file.path(fs, "results_hpc", "ua", "stand_s2a2")
  u <- tab("tasks_ua_s2a2_units.tsv")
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
    r <- readRDS(kub22_units_file(root, "u1", "lit1", d, "main")); r$members$d_base <- r$members$d_true; r$members$pred0 <- r$members$d_all
    f <- file.path(s2a, "stand_units", paste0(d, ".rds")); sha <- kt_store(f, r)
    data.frame(dataset_id = d, role = "unit_2a1", file = substring(f, nchar(fs) + 2L), sha256 = sha)
  }))
  kn_run2_write_tsv(reuse, file.path(s2a2, "tables", "ua_s2a2_reuse.tsv"))
  kn_run2_write_tsv(data.frame(dataset_id = u$dataset_id, unit_root = u$unit_label, unit_row_id = u$unit_row_id, unit_sha = u$unit_sha, split = "development"), file.path(s2a, "tables", "tasks_ua_s2a_units.tsv"))
  t_root <- file.path(fs, "results_hpc", "ua", KUB2B$test_label)
  old <- function(out) { quiet(r <- kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(t_root, out), n_boot = 100L)); r }
  dir.create(file.path(s2a2, "score_main"), showWarnings = FALSE); dir.create(file.path(s2a2, "score_default"), showWarnings = FALSE)
  repro <- data.frame(set = "pilot_own_pool3", arm = "K0m", ref = "K0", engine = "abm5", signal_seeded = NA_real_)
  kn_run2_write_tsv(repro, file.path(s2a2, "score_main", "ua_repro.tsv"))
  kn_run2_write_tsv(data.frame(set = "none", engine = "abm5", arm = "x", ref = "y", D = 1), file.path(s2a2, "score_default", "ua_default.tsv"))
  old("a2_first")
  first <- file.path(t_root, "a2_first")
  for (f in list.files(first, pattern = "^ua_.*\\.tsv$")) if (!(f %in% c("ua_repro_seeded.tsv", "ua_check_old.tsv"))) file.copy(file.path(first, f), file.path(s2a2, "score_main", f), overwrite = TRUE)
  file.copy(file.path(first, "ua_repro_seeded.tsv"), file.path(s2a2, "score_main", "ua_repro.tsv"), overwrite = TRUE)
  file.copy(file.path(first, "ua_diff.tsv"), file.path(s2a2, "score_default", "ua_default.tsv"), overwrite = TRUE)
  out <- utils::capture.output(r <- kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(t_root, "a2_same"), n_boot = 100L))
  kt_ok("A2: equal tables compare equal, rows are compared and the time is printed", any(grepl("A2 holds", out)) && sum(vapply(r, function(x) x$n, 0L)) > 100L && any(grepl("seconds", out)))
  f <- file.path(s2a2, "score_main", "ua_diff.tsv"); x <- kl2g_read_plain(f); x$D[1L] <- as.numeric(x$D[1L]) + 1e-9; kn_run2_write_tsv(x, f)
  out <- utils::capture.output(kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(t_root, "a2_differ"), n_boot = 100L))
  kt_ok("A2: one value off by 1e-9 fails", any(grepl("A2 FAILS", out)))
  quiet(kua2b_check_old(fs, s2a, s2a2, "u1", "new", file.path(t_root, "a5_new"), n_boot = 100L))
  y <- kl2g_read_plain(file.path(t_root, "a5_new", "ua_fig2d.tsv"))
  kt_ok("A5 run (new keys): seeded distances only, no T at the default rate, and the keys are back afterwards", all(y$distances == "seeded") && !any(grepl("^T\\+", kl2g_read_plain(file.path(t_root, "a5_new", "ua_diff.tsv"))$arm)) &&
          startsWith(kub22_key("s", "abm5", "K0", "N"), "UA|2B|"))
  kt_stops("check A2: an output folder outside the test label is refused", kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(root, "a2")), "test label")
})

quit(status = if (kt_done() == 0L) 0L else 1L)
