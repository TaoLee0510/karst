# kn_l2d_cpl_fc_mirror_Ver3.R -- the made-up mirror of the real shape for the tests and the chain run of step L2D_C.F4_fix (line L2d, stage C's forecast side). Sourced by the Ver2 tests.
# What differs from R/tests/kn_l2d_cpl_fc_mirror.R (C.F3, which stays): the data sets, the truth records and the fit records come from STAGE C'S OWN BUILDERS and writers, not from hand-made lists (audit 7, "what the author's mirror lacked"):
#   * the data sets by kn_l2d_cpl_dataset_build() (R/kn_l2d_cpl_dataset_task_Ver2.R) on populations that hold what the population task writes (snapshots on the record days, timeline, missing days, first invalid day), on the rows of
#     kn_l2d_cpl_make_datasets() (the nine designs of stage C and their shared target days);
#   * the truth records by kn_l2d_cpl_truth_build() (R/kn_l2d_cpl_truth_task_Ver2.R), wrapped as the task wraps them: list(dataset_id, row_id, status, message, truth = <object>, ...) at <label>/truths/<generator>/<id>__truth.rds;
#   * the fit records with the fields that R/kn_l2d_s6_plugins_Ver2.R writes (extra$l2d: levels, reference, form, outside_rule -- NA for U0 and U2, "continue" for U3 and U4);
#   * the tables in <label>/tables/ with the manifest l2d_cpl_manifest.tsv (table, rows, sha256) as stage C's writer makes it, the real U4 and fits gate files in stage C's own form.
# Special cases (by data set number): no map in any fit, no start cell on the map, every fit failed, a truth not valid at the longest horizon, a population that dies out (no cells from a day on).
# SYNTHETIC only (made-up snapshots on REAL family-C landscapes by the study's own constructors); nothing of the study's results is read.
if (!exists("%||%", mode = "function")) `%||%` <- function(a, b) if (is.null(a)) b else a
if (!exists("seed_of", mode = "function")) seed_of <- function(...) strtoi(substr(digest::digest(paste(..., collapse = "|"), algo = "md5"), 1L, 6L), 16L)
mirror_paths <- function(study) list(code = file.path(study, "results_local", "l2d_cpl_fc_dev", "lib_l2d_cpl_code"), lib = file.path(study, "results_local", "l2d_cpl_fc_dev", "lib_l2d_cpl_rvsim"))
MIRROR_LABEL <- "l2d_cpl_20261221"
mirror_condition_ids <- function() c(paste0("CPL-J3P4g-", c("str", "m0p50", "m0p25", "p0p00", "p0p25")), paste0("CPL-J3P4g-", c("str", "m0p50", "m0p25", "p0p00", "p0p25"), "-chr-x2"), "CPL-J3P4g-hng")
mirror_files <- c("lib" = "kn_l2d_cpl_fc_lib_Ver3.R", "lib_ver2" = "kn_l2d_cpl_fc_lib_Ver2.R")   # L2D_C.F4_fix2: the Ver2 library is patched too, for the tests that run Ver2 beside Ver3
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)   # the test parent builds the mirror outside the guard; the scripts it starts run under the real guard
if (!exists("kn_peak_memory_mb", mode = "function")) kn_peak_memory_mb <- function() 0   # a stub: the data-set builder of stage C reports it
# the study copy; the constants of the mirror's copy of the libraries: the counts of option B in the mirror's size, one data set per base and level in a trend (3 in the real), 300 bootstrap draws, a 200-cell engine
mirror_study <- function(ms, study, n_ds, n_timing) {
  for (d in c("R", "hpc", "hpc/qos_xlarge_v2", "scripts", "isolation", "design/tables", "log", "landscape/code")) dir.create(file.path(ms, d), recursive = TRUE, showWarnings = FALSE)
  invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch|cpp)$", full.names = TRUE), file.path(ms, "R"), overwrite = TRUE))
  invisible(file.copy(list.files(file.path(study, "hpc"), pattern = "\\.(sh|txt)$", full.names = TRUE), file.path(ms, "hpc"), overwrite = TRUE))
  invisible(file.copy(file.path(study, "hpc", "qos_xlarge_v2", "sbatch"), file.path(ms, "hpc", "qos_xlarge_v2"), overwrite = TRUE))
  invisible(file.copy(list.files(file.path(study, "scripts"), full.names = TRUE), file.path(ms, "scripts"), overwrite = TRUE))
  invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation"), overwrite = TRUE))
  mk_design <- function(f, idcol, dev, sealed) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(sealed, "\tsealed")), file.path(ms, "design", "tables", f))
  mk_design("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); mk_design("datasets.tsv", "dataset_id", "syn_ds_dev", "syn_ds_sealed")
  mk_design("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); mk_design("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
  invisible(file.copy(file.path(study, "design", "tables", "observation_designs.tsv"), file.path(ms, "design", "tables"), overwrite = TRUE))
  invisible(file.copy(file.path(study, "design", "D2d_COUPLING_FC_r4.md"), file.path(ms, "design"), overwrite = TRUE))
  for (lib_nm in mirror_files) {   # L2D_C.F4_fix2: both libraries
  lib <- file.path(ms, "R", lib_nm); x <- readLines(lib)
  k <- grep('^    B = list\\(name = "B"', x); stopifnot(length(k) == 1L)
  x[k] <- sub("n_datasets = 1980L, n_timing = 198L", sprintf("n_datasets = %dL, n_timing = %dL", n_ds, n_timing), x[k], fixed = TRUE)
  k <- grep("min_ds_per_base = 3L", x); stopifnot(length(k) == 1L); x[k] <- sub("min_ds_per_base = 3L", "min_ds_per_base = 1L", x[k], fixed = TRUE)
  writeLines(x, lib) }
  fe <- file.path(ms, "R", "kn_e2_lib.R"); z <- readLines(fe); k <- grep("^  abm = list\\(abm_pop_size = 2e5, abm_max_pop = 2e7,", z); stopifnot(length(k) == 1L)
  z[k] <- sub("abm_pop_size = 2e5, abm_max_pop = 2e7,", "abm_pop_size = 200, abm_max_pop = 2000,", z[k], fixed = TRUE); writeLines(z, fe)
  fl <- file.path(ms, "R", "kn_l1e_fc_lib.R"); y <- readLines(fl); k <- grep("n_boot = 10000L", y); stopifnot(length(k) == 1L); y[k] <- sub("n_boot = 10000L", "n_boot = 300L", y[k], fixed = TRUE); writeLines(y, fl)
  p <- mirror_paths(study)
  for (nm in c("lib_l2d_cpl_code", "lib_l2d_cpl_rvsim")) if (!file.exists(file.path(ms, nm))) system2("cp", c("-R", shQuote(if (nm == "lib_l2d_cpl_code") p$code else p$lib), shQuote(file.path(ms, nm))))
  ev <- file.path(ms, "lib_alfak_dev_f93b2d2"); dir.create(ev, showWarnings = FALSE); if (!file.exists(file.path(ev, "alfakR"))) file.symlink(system.file(package = "alfakR"), file.path(ev, "alfakR"))
  invisible(ms)
}
mw_tsv <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
mw_runrec <- function(f, status, node = "mirrorA", message = "") kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "node", "message", "cmp:input_sha256:dataset"), value = c(status, digest::digest(file = f, algo = "sha256"), node, message, "DS_PARENT"), stringsAsFactors = FALSE), paste0(f, ".run.tsv"))
# The world. `bases`: base seeds (the first is the timing stage; odd positions ABM-Karst, even ABM-alfak); `designs`: a function (base position, condition id) -> the design numbers 1 to 9 to build (default: the first design only);
# `special`: data set number -> character (nomap, nostart, failed, invalid, extinct). Returns the tables and the data-set rows.
mirror_world <- function(study, ms, bases = 160001:160006, special = list(), designs = function(bi, cid) 1L, label = MIRROR_LABEL, forms = c("U0", "U2", "U3", "U4a", "U4b")) {
  p <- mirror_paths(study)
  source(file.path(study, "landscape", "code", "kn_launch.R")); source(file.path(study, "R", "kn_l2d_cpl_landscape.R")); kn_cpl_setup(p$code, p$lib)
  source(file.path(study, "R", "kn_l2d_cpl_tables_Ver2.R")); source(file.path(study, "R", "kn_l2d_cpl_dataset_task_Ver2.R")); source(file.path(study, "R", "kn_l2d_cpl_truth_task_Ver2.R"))
  root <- file.path(ms, "results_hpc", "l2d", label); troot <- file.path(root, "tables"); dir.create(troot, recursive = TRUE, showWarnings = FALSE)
  des <- kn_l2d_cpl_read_design(file.path(study, "design", "tables"))
  levels_of <- list(str = "str", m0p50 = -0.5, m0p25 = -0.25, p0p00 = 0, p0p25 = 0.25, hng = "hng")
  K0 <- matrix(2L, 1, 22); founder <- paste(rep(2, 22), collapse = ".")
  nb1 <- kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(K0, 1, 8))
  cond_ids <- mirror_condition_ids(); cinfo <- kn_l2d_cpl_conditions(twin = TRUE)
  # the landscape rows, then the populations and the data sets by stage C's own table functions
  lrows <- list(); L <- list()
  for (bi in seq_along(bases)) { S <- bases[bi]; gen <- if (bi %% 2L == 1L) "abm_karst" else "abm_alfak"
    for (cid in cond_ids) {
      lv <- sub("^CPL-J3P4g-", "", sub("-chr-x2$", "", cid)); ev <- grepl("-chr-x2$", cid)
      x <- kn_cpl_landscape(S, levels_of[[lv]], 0.6); ls <- if (ev) kn_cpl_driver(x, S) else x   # the event layer of stage C (kn_cpl_driver: chromosome events, the text c<chr>:<dir>)
      lid <- sprintf("%s__S%d", cid, S); L[[lid]] <- ls
      lrows[[length(lrows) + 1L]] <- data.frame(landscape_id = lid, condition_id = cid, set = "main", block_id = "B1", slot = bi, replicate = 1L, base_seed = S, alfak = identical(gen, "abm_alfak"),
                                                t0 = if (bi %% 2L == 1L) 30 else 60, stage = if (bi == 1L) "timing" else "main", group = kn_l2d_cpl_group(cid), cpl_family = "C", cpl_level_id = lv, cpl_level = if (is.numeric(levels_of[[lv]])) levels_of[[lv]] else NA_real_,
                                                cpl_event = if (ev) ls$cpl_event else "none", gen = gen, stringsAsFactors = FALSE) } }
  lt <- do.call(rbind, lrows)
  pops <- do.call(rbind, lapply(seq_len(nrow(lt)), function(i) { l <- lt[i, ]; q <- kn_l2d_cpl_make_populations(l[, setdiff(names(l), "gen")]); q[q$generator == l$gen, , drop = FALSE] })); pops$task <- seq_len(nrow(pops))
  rdays <- do.call(rbind, lapply(seq_along(bases), function(bi) kn_l2d_cpl_make_record_days(bases[bi], lt$t0[match(bases[bi], lt$base_seed)], des, "x")))
  dsr <- kn_l2d_cpl_make_datasets(pops, rdays, des)
  rows <- list(); i_ds <- 0L
  for (ip in seq_len(nrow(pops))) {
    pr <- pops[ip, , drop = FALSE]; bi <- match(pr$base_seed, bases); cid <- pr$condition_id; gen <- pr$generator; style <- rv_grf_style(gen); ls <- L[[pr$landscape_id]]
    want_d <- designs(bi, cid); d_of_p <- dsr[dsr$population_id == pr$population_id, , drop = FALSE]; d_of_p <- d_of_p[seq_len(nrow(d_of_p)) %in% want_d, , drop = FALSE]
    set.seed(seed_of("pop", pr$base_seed, cid))
    k1 <- sample(nb1, 14); k2 <- sample(setdiff(kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(kn_run2_stt_parse_karyotypes(k1), 1, 8)), c(founder, nb1)), 12)
    ks <- c(founder, k1, k2)
    f <- rv_fitness(ls, ks, style); s <- (f - f[1L]); s <- s / stats::sd(s) * 0.03
    p0 <- c(0.3, stats::rlnorm(length(ks) - 1L, 0, 0.8)); p0[-1L] <- p0[-1L] / sum(p0[-1L]) * 0.7
    rd <- as.numeric(strsplit(rdays$record_days[rdays$days_id == pr$days_id], ";", fixed = TRUE)[[1L]])
    ext_day <- NA_real_
    sp_of <- function(w) any(vapply(seq_len(nrow(d_of_p)), function(j) w %in% (special[[as.character(i_ds + j)]] %||% character(0)), NA))
    if (sp_of("extinct")) ext_day <- pr$t0 + 40     # a population that dies out later: no cells on the targets of the longest horizon
    if (sp_of("dead")) ext_day <- pr$t0 + 5         # a population that dies out before the second training day: its data sets have no cells and no T
    dk <- function(d) format(d, scientific = FALSE, trim = TRUE)
    snaps <- list(); for (d in rd) { if (!is.na(ext_day) && d >= ext_day) next; pp <- p0 * exp(s * (d - pr$t0)); pp <- pp / sum(pp); xx <- stats::setNames(round(1e5 * pp), ks); snaps[[dk(d)]] <- xx[xx > 0] }
    fi_day <- NA_real_
    if (sp_of("invalid")) fi_day <- pr$t0 + 80
    pop <- list(row = pr, landscape = ls, snapshots = snaps, timeline = data.frame(day = rd, mean_rate = 0.5), missing_days = if (is.na(ext_day)) numeric(0) else rd[rd >= ext_day], first_invalid_day = fi_day,
                digests = "synthetic", code_hash = "synthetic")
    pf <- file.path(root, "populations", gen, paste0(pr$population_id, ".rds")); kn_run2_atomic_rds(pop, pf); mw_runrec(pf, "ok")
    for (j in seq_len(nrow(d_of_p))) {
      i_ds <- i_ds + 1L; sp <- special[[as.character(i_ds)]] %||% character(0); t <- d_of_p[j, , drop = FALSE]; did <- t$dataset_id
      ds <- kn_l2d_cpl_dataset_build(t, pop, des$des)
      df <- file.path(root, "datasets", gen, paste0(did, ".rds")); kn_run2_atomic_rds(ds, df); mw_runrec(df, "ok")
      tr <- list(dataset_id = did, row_id = paste0(did, "__truth"), status = "ok", message = "", truth = NULL, seconds = 0, peak_memory = 0, memory_tier = "8G", code_hash = "mirror")
      if (is.null(ds$counts)) { tr$status <- "error"; tr$message <- "data set unusable: a training day has no cells" } else tr$truth <- kn_l2d_cpl_truth_build(ds, pop, t)
      tf <- file.path(root, "truths", gen, paste0(did, "__truth.rds")); kn_run2_atomic_rds(tr, tf); mw_runrec(tf, tr$status, message = tr$message)
      # the fits of the forms (the oracle arm): maps by the true fitness plus a form-dependent error; the fields of R/kn_l2d_s6_plugins_Ver2.R (extra$l2d: levels, reference, form, outside_rule)
      for (fm in forms) {
        fid <- kl2f_fit_id(did, "oracle", "lit2", paste0("L2d-", fm)); ff <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = fid))
        set.seed(seed_of("fit", did, fm)); allk <- unique(c(ks, nb1[1:10]))
        mp <- data.frame(k = allk, mean = rv_fitness(ls, allk, style) + stats::rnorm(length(allk), 0, if (fm == "U0") 0.02 else 0.012), in_domain = allk %in% c(founder, k1), stringsAsFactors = FALSE)
        form <- sub("[ab]$", "", fm)
        rec <- list(status = "ok", message = "", map = mp, minobs = 10L, method = "karst", variant = paste0("L2d-", fm), no_map_reason = NA_character_,
                    extra = list(l2d = list(levels = NULL, reference = founder, form = form, outside_rule = if (form %in% c("U3", "U4")) "continue" else NA_character_)), state = structure(list(note = "stored state"), class = "kn_mirror_state"))
        if ("nomap" %in% sp) { rec$map <- NULL; rec$no_map_reason <- "no frequent karyotype" }
        if ("nostart" %in% sp) rec$map <- data.frame(k = c("5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5", "6.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5"), mean = c(0.2, 0.3), in_domain = TRUE, stringsAsFactors = FALSE)
        if ("failed" %in% sp) { rec$status <- "error"; rec$message <- "A timepoint has no cell inside the model domain"; rec$map <- NULL }
        kn_run2_atomic_rds(rec, ff); mw_runrec(ff, rec$status, message = rec$message)
      }
      rows[[length(rows) + 1L]] <- t
    }
  }
  ds_tab <- do.call(rbind, rows); ds_tab <- ds_tab[order(ds_tab$dataset_id, method = "radix"), , drop = FALSE]
  pops2 <- pops[, c("population_id", "beta", "split", setdiff(names(pops), c("population_id", "beta", "split")))]
  # stage C's own tables folder: <label>/tables/ (the data-set, population and landscape tables and the manifest as kn_l2d_cpl_write() makes it: table, rows, sha256, ...)
  mw_tsv(ds_tab, file.path(troot, "l2d_cpl_datasets.tsv")); mw_tsv(pops2, file.path(troot, "l2d_cpl_populations.tsv")); mw_tsv(lt[, setdiff(names(lt), "gen")], file.path(troot, "l2d_cpl_landscapes.tsv"))
  man <- data.frame(table = c("l2d_cpl_landscapes.tsv", "l2d_cpl_populations.tsv", "l2d_cpl_datasets.tsv"), rows = c(nrow(lt), nrow(pops2), nrow(ds_tab)),
                    sha256 = vapply(file.path(troot, c("l2d_cpl_landscapes.tsv", "l2d_cpl_populations.tsv", "l2d_cpl_datasets.tsv")), kn_run2_sha256, ""), stage_upto = "main", stringsAsFactors = FALSE)
  mw_tsv(man, file.path(troot, "l2d_cpl_manifest.tsv"))
  list(ds = ds_tab, pops = pops2, root = root, landscapes = lt)
}

# The stored pre-fit tables the axis check reads (audit 11): the five axis values and the event condition's own medians as the note gives them, and the two spans (the columns `difference` and `required` of prefit_gate_spans.tsv). SYNTHETIC copies of the note's values.
mirror_prefit <- function(root, shift = 0, span_got = 0.6467, span_asked = 0.7432) {
  ax <- c(str = -0.593, m0p50 = -0.537, m0p25 = -0.314, p0p00 = -0.152, p0p25 = 0.054); ev <- c(m0p50 = -0.650, m0p25 = -0.079, p0p00 = -0.098, p0p25 = -0.018)
  cell <- rbind(data.frame(measure = "m3_split", group = "cpl", level_id = names(ax), median = ax + c(shift, 0, 0, 0, 0), stringsAsFactors = FALSE), data.frame(measure = "m3_split", group = "cpl-chr", level_id = names(ev), median = ev, stringsAsFactors = FALSE),
                data.frame(measure = "m3_other", group = "cpl", level_id = "str", median = 9, stringsAsFactors = FALSE))
  mw_tsv(cell, file.path(root, "prefit", "prefit_cell.tsv")); mw_tsv(data.frame(condition = "spans", difference = span_got, required = span_asked, pass = FALSE), file.path(root, "prefit", "prefit_gate_spans.tsv"))
  invisible(root)
}
