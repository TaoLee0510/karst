# kn_l2d_cpl_fc_mirror.R -- the made-up mirror of the real shape for the tests and the chain run of step C.F3 (line L2d, stage C's forecast side). Sourced by R/tests/test_kn_l2d_cpl_fc.R and R/tests/test_kn_l2d_cpl_fc_chain.R.
# What it builds (SYNTHETIC only; nothing of the study's results is read): a mirror study folder (a copy of R/, hpc/, scripts/, the sealed register and made-up design tables), the PATCHED simulators and local engine linked in, populations of REAL
# family-C landscapes (the five levels, with and without the event, and the hinge twin, by the study's own constructor) with made-up snapshots, data sets, truth objects, fit records of the five forms and the tables of note 4 in the
# mirror's size. Special cases, by position: a data set whose fits have no map, one whose map holds no start cell, one whose fits all failed, one whose truth is not valid at the longest horizon.
if (!exists("%||%", mode = "function")) `%||%` <- function(a, b) if (is.null(a)) b else a
if (!exists("seed_of", mode = "function")) seed_of <- function(...) strtoi(substr(digest::digest(paste(..., collapse = "|"), algo = "md5"), 1L, 6L), 16L)
mirror_paths <- function(study) list(code = file.path(study, "results_local", "l2d_cpl_fc_dev", "lib_l2d_cpl_code"), lib = file.path(study, "results_local", "l2d_cpl_fc_dev", "lib_l2d_cpl_rvsim"))
MIRROR_LABEL <- "l2d_cpl_20261221"
mirror_condition_ids <- function() c(paste0("CPL-J3P4g-", c("str", "m0p50", "m0p25", "p0p00", "p0p25")), paste0("CPL-J3P4g-", c("str", "m0p50", "m0p25", "p0p00", "p0p25"), "-chr-x2"), "CPL-J3P4g-hng")
# the study copy; the constants of the mirror's copy of the libraries: the counts of option B (66 data sets, 11 of the timing stage), one data set per base and level in a trend (3 in the real), 300 bootstrap draws
mirror_study <- function(ms, study, n_ds, n_timing) {
  for (d in c("R", "hpc", "scripts", "isolation", "design/tables", "log")) dir.create(file.path(ms, d), recursive = TRUE, showWarnings = FALSE)
  invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch|cpp)$", full.names = TRUE), file.path(ms, "R"), overwrite = TRUE))
  invisible(file.copy(list.files(file.path(study, "hpc"), pattern = "\\.sh$", full.names = TRUE), file.path(ms, "hpc"), overwrite = TRUE))
  invisible(file.copy(list.files(file.path(study, "scripts"), full.names = TRUE), file.path(ms, "scripts"), overwrite = TRUE))
  invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation"), overwrite = TRUE))
  mk_design <- function(f, idcol, dev, sealed) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(sealed, "\tsealed")), file.path(ms, "design", "tables", f))
  mk_design("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); mk_design("datasets.tsv", "dataset_id", "syn_ds_dev", "syn_ds_sealed")
  mk_design("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); mk_design("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
  lib <- file.path(ms, "R", "kn_l2d_cpl_fc_lib.R"); x <- readLines(lib)
  k <- grep('^    B = list\\(name = "B"', x); stopifnot(length(k) == 1L)
  x[k] <- sub("n_datasets = 1980L, n_timing = 198L", sprintf("n_datasets = %dL, n_timing = %dL", n_ds, n_timing), x[k], fixed = TRUE)
  k <- grep("min_ds_per_base = 3L", x); stopifnot(length(k) == 1L); x[k] <- sub("min_ds_per_base = 3L", "min_ds_per_base = 1L", x[k], fixed = TRUE)
  writeLines(x, lib)
  fe <- file.path(ms, "R", "kn_e2_lib.R"); z <- readLines(fe); k <- grep("^  abm = list\\(abm_pop_size = 2e5, abm_max_pop = 2e7,", z); stopifnot(length(k) == 1L)   # the engine's size in the mirror: 200 cells, at most 2,000 (the real: 2e5 and 2e7); no test override is used, so that check (b) can pass
  z[k] <- sub("abm_pop_size = 2e5, abm_max_pop = 2e7,", "abm_pop_size = 200, abm_max_pop = 2000,", z[k], fixed = TRUE); writeLines(z, fe)
  fl <- file.path(ms, "R", "kn_l1e_fc_lib.R"); y <- readLines(fl); k <- grep("n_boot = 10000L", y); stopifnot(length(k) == 1L); y[k] <- sub("n_boot = 10000L", "n_boot = 300L", y[k], fixed = TRUE); writeLines(y, fl)
  p <- mirror_paths(study)
  for (nm in c("lib_l2d_cpl_code", "lib_l2d_cpl_rvsim")) if (!file.exists(file.path(ms, nm))) system2("cp", c("-R", shQuote(if (nm == "lib_l2d_cpl_code") p$code else p$lib), shQuote(file.path(ms, nm))))
  ev <- file.path(ms, "lib_alfak_dev_f93b2d2"); dir.create(ev, showWarnings = FALSE); if (!file.exists(file.path(ev, "alfakR"))) file.symlink(system.file(package = "alfakR"), file.path(ev, "alfakR"))
  invisible(ms)
}
mw_tsv <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
mw_runrec <- function(f, status, node = "mirrorA", message = "") kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "node", "message", "cmp:input_sha256:dataset"), value = c(status, digest::digest(file = f, algo = "sha256"), node, message, "DS_PARENT"), stringsAsFactors = FALSE), paste0(f, ".run.tsv"))
# the landscapes (the study's own constructors on the PATCHED simulators), the populations, data sets, truth objects, fits and tables. `special` maps a data set number to a special case. Returns the table frame.
mirror_world <- function(study, ms, bases = 160001:160006, special = list(), designs = 1L, label = MIRROR_LABEL, forms = c("U0", "U2", "U3", "U4a", "U4b")) {
  p <- mirror_paths(study)
  source(file.path(study, "landscape", "code", "kn_launch.R")); source(file.path(study, "R", "kn_l2d_cpl_landscape.R")); kn_cpl_setup(p$code, p$lib)
  root <- file.path(ms, "results_hpc", "l2d", label)
  levels_of <- list(str = "str", m0p50 = -0.5, m0p25 = -0.25, p0p00 = 0, p0p25 = 0.25, hng = "hng")
  K0 <- matrix(2L, 1, 22); founder <- paste(rep(2, 22), collapse = ".")
  nb1 <- kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(K0, 1, 8))
  rows <- list(); i_ds <- 0L
  cond_ids <- mirror_condition_ids()
  for (bi in seq_along(bases)) {
    S <- bases[bi]; gen <- if (bi %% 2L == 1L) "abm_karst" else "abm_alfak"; style <- rv_grf_style(gen)
    for (cid in cond_ids) {
      lv <- sub("^CPL-J3P4g-", "", sub("-chr-x2$", "", cid)); ev <- grepl("-chr-x2$", cid)
      x <- kn_cpl_landscape(S, levels_of[[lv]], 0.6)
      ls <- if (ev) kn_driver(background = x, S = S, kinds = "chromosome", effect = 2) else x
      set.seed(seed_of("pop", S, cid))
      k1 <- sample(nb1, 14); k2 <- sample(setdiff(kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(kn_run2_stt_parse_karyotypes(k1), 1, 8)), c(founder, nb1)), 12)
      ks <- c(founder, k1, k2)
      f <- rv_fitness(ls, ks, style); s <- (f - f[1L]); s <- s / stats::sd(s) * 0.03
      p0 <- c(0.3, stats::rlnorm(length(ks) - 1L, 0, 0.8)); p0[-1L] <- p0[-1L] / sum(p0[-1L]) * 0.7
      pop_days <- c(30, 41, 52, 67, 111)
      snaps <- stats::setNames(lapply(pop_days, function(d) { pp <- p0 * exp(s * d); pp <- pp / sum(pp); xx <- stats::setNames(round(1e5 * pp), ks); xx[xx > 0] }), as.character(pop_days))
      pid <- sprintf("%s__%s__S%d__lit2", gen, cid, S)
      pop <- list(row = data.frame(population_id = pid, generator = gen, beta = 0.00049, stringsAsFactors = FALSE), landscape = ls, snapshots = snaps, digests = "synthetic")
      pf <- file.path(root, "populations", gen, paste0(pid, ".rds")); kn_run2_atomic_rds(pop, pf); mw_runrec(pf, "ok")
      for (di in seq_len(designs)) {
        i_ds <- i_ds + 1L; sp <- special[[as.character(i_ds)]] %||% character(0)
        did <- sprintf("%s__T2-i1-d%d", pid, di)
        draw <- function(sn, n) { xx <- stats::rmultinom(1, n, sn / sum(sn))[, 1]; xx[xx > 0] }
        cols <- lapply(c(30, 41), function(d) draw(snaps[[as.character(d)]], 220L)); labs <- unique(unlist(lapply(cols, names)))
        m <- vapply(cols, function(xx) { o <- stats::setNames(numeric(length(labs)), labs); o[names(xx)] <- xx; o }, numeric(length(labs))); m <- matrix(m, nrow = length(labs), dimnames = list(labs, c("0", "11"))); m <- m[order(-rowSums(m), rownames(m)), , drop = FALSE]
        tdays <- 41 + c(11, 26, 70)
        targets <- stats::setNames(lapply(tdays, function(d) list(d1 = NULL, d2 = NULL, d3 = { xx <- draw(snaps[[as.character(d)]], 640L); xx[order(names(xx))] })), as.character(tdays))
        sf <- stats::setNames(rep(TRUE, 3L), as.character(tdays)); if ("invalid" %in% sp) sf[["111"]] <- FALSE
        ds <- list(dataset_id = did, counts = m, days = c(30, 41), days_rel = c(0, 11), depth = 220L, depths = c(65L, 220L, 640L), targets = targets, scored_fit = TRUE, scored_forecast = sf, first_invalid_day = NA_real_, cutoff_day = 41, t0 = 30, status = data.frame(day = c(30, 41), status = "ok"))
        df <- file.path(root, "datasets", gen, paste0(did, ".rds")); kn_run2_atomic_rds(ds, df); mw_runrec(df, "ok")
        nodes <- data.frame(karyotype = ks, count_t0 = ifelse(ks %in% rownames(m), m[match(ks, rownames(m)), "0"], 0), count_t1 = 0, fitness = f, stringsAsFactors = FALSE)
        tf <- file.path(root, "truths", "truth", "lit2", paste0(did, "__truth.rds")); kn_run2_atomic_rds(list(dataset_id = did, nodes = nodes), tf); mw_runrec(tf, "ok")
        # the fits of the five forms; the oracle arm; maps by the true fitness plus a form-dependent error
        for (fm in forms) {
          fid <- kl2f_fit_id(did, "oracle", "lit2", paste0("L2d-", fm)); ff <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = fid))
          set.seed(seed_of("fit", did, fm)); allk <- unique(c(ks, nb1[1:10]))
          mp <- data.frame(k = allk, mean = rv_fitness(ls, allk, style) + stats::rnorm(length(allk), 0, if (fm == "U0") 0.02 else 0.012), in_domain = allk %in% c(founder, k1), stringsAsFactors = FALSE)
          rec <- list(status = "ok", message = "", map = mp, minobs = 10L, method = "karst", variant = paste0("L2d-", fm), no_map_reason = NA_character_, extra = list(l2d = list(levels = NULL, reference = founder, form = sub("[ab]$", "", fm), outside_rule = "continue")), state = structure(list(note = "stored state"), class = "kn_mirror_state"))
          if ("nomap" %in% sp) { rec$map <- NULL; rec$no_map_reason <- "no frequent karyotype" }
          if ("nostart" %in% sp) rec$map <- data.frame(k = c("5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5", "6.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5"), mean = c(0.2, 0.3), in_domain = TRUE, stringsAsFactors = FALSE)
          if ("failed" %in% sp) { rec$status <- "error"; rec$message <- "A timepoint has no cell inside the model domain"; rec$map <- NULL }
          kn_run2_atomic_rds(rec, ff); mw_runrec(ff, rec$status, message = rec$message)
        }
        rows[[length(rows) + 1L]] <- data.frame(dataset_id = did, population_id = pid, base_seed = S, condition_id = cid, set = "main", rate_id = "lit2", generator = gen, design_id = sprintf("T2-i1-d%d", di), split = "development", cutoff_day = 41,
                                               n_tp = 2L, stage = if (bi == 1L) "timing" else "main", group = kl2f_cond(cid)$group, stringsAsFactors = FALSE)
      }
    }
  }
  ds_tab <- do.call(rbind, rows); pops <- unique(data.frame(population_id = ds_tab$population_id, beta = 0.00049, split = "development", stringsAsFactors = FALSE))
  mw_tsv(ds_tab, file.path(ms, "design", "tables", "l2d_cpl_datasets.tsv")); mw_tsv(pops, file.path(ms, "design", "tables", "l2d_cpl_populations.tsv"))
  list(ds = ds_tab, pops = pops, root = root)
}
