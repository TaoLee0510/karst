# kn_ua_s1_test_lib_Ver2.R -- (second version, findings S1 to S6 of log/UA_1.3s_audit_A.md) helpers of R/tests/test_ua_s1_Ver2.R: a stand-in engine, made-up records and a small made-up copy of the study, in which the four scripts of line UA step 1.2s part A run end to end.
# A new file. Everything it writes lies below the folder the caller names. It reads no data of the study except package E's cells file (truth-validity flags; copied, as the gap experiment's test does)
# and the register of sealed roots. A script that sources this file calls kn_split_guard_start() itself (the last setup step).

# The stand-in engine, written as text so that the made-up study can hold it in place of R/kn_e2_forecast.R: the outcomes of kn_e2_engine for an empty map or start, a fixed function of map and start
# otherwise, the record fields that the checks read (settings, replicates, seeds, build).
KUT_ENGINE <- '
kn_e2_engine <- function(map, parent, beta, horizons, seeds, seed_keys, extra = list()) {
  hz <- as.character(horizons)
  out <- function(x0, ss, engine, reps, q, st) list(map = map, x0 = x0, start_share = ss, engine = engine, replicates = reps, q = q, status = stats::setNames(st, hz), extra = extra)
  if (is.null(map) || !nrow(map) || any(!is.finite(map$mean))) return(out(NULL, NA_real_, NULL, NULL, NULL, rep("map empty or not finite", length(hz))))
  x0 <- kn_e2_on(parent, as.character(map$k)); ss <- sum(x0) / sum(parent)
  if (sum(x0) <= 0) return(out(NULL, ss, NULL, NULL, NULL, rep("no start cell on the map", length(hz))))
  x0 <- x0 / sum(x0)
  reps <- lapply(1:5, function(i) stats::setNames(lapply(horizons, function(d) { v <- x0 * exp(d * (map$mean + i / 1000 * seq_along(map$mean) / 100) / 20); names(v) <- map$k; v <- v / sum(v); v[v > 0] }), hz))
  q <- stats::setNames(lapply(hz, function(h) kn_e2_replicate_mean(lapply(reps, function(r) r[[h]]))), hz)
  eng <- list(name = "stand-in", beta = beta, settings = KE2$abm, replicates = 5L, abm_seeds = as.integer(seeds %% 2147483646L + 1L), replicate_seeds = seeds, replicate_seed_keys = seed_keys,
              test_override = FALSE, build = kn_e2_build_info("alfakR"))
  out(x0, ss, eng, reps, q, rep("ok", length(hz)))
}
'
kut_stub <- function() { e <- new.env(parent = globalenv()); eval(parse(text = KUT_ENGINE), e); e$kn_e2_engine }

# A made-up forecast record in the form of the stored ones.
kut_record <- function(method, arm, variant, map, parent, beta, ds, engine) {
  keys <- kn_run2_fc_seed_keys(ds); seeds <- kn_run2_seed(keys)
  r <- engine(map, parent, beta, KR2$horizons, seeds, keys)
  status <- if (all(r$status == "ok")) "ok" else if (any(r$status == "ok")) "partial" else "error"
  list(dataset_id = ds, method = method, arm = arm, variant = variant, beta_fit = 1e-5, beta_forecast = beta, fit_ids = data.frame(fit_id = "f", sha256 = "s", stringsAsFactors = FALSE),
       map = r$map, x0 = r$x0, start_share = r$start_share, engine = r$engine, replicates = r$replicates, q = r$q, status = r$status, run_status = status,
       message = paste(unique(r$status[r$status != "ok"]), collapse = "; "), extra = r$extra, seeds = seeds, seed_keys = keys)
}
# Writes an object and its completed run record. Returns the sha256.
kut_write <- function(x, f, extra_items = list()) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  saveRDS(x, f)
  sha <- kn_run2_sha256(f)
  it <- c(list(status = "ok", result_sha256 = sha), extra_items)
  kn_run2_write_tsv(data.frame(item = names(it), value = vapply(it, function(z) as.character(z), ""), stringsAsFactors = FALSE), paste0(f, ".run.tsv"))
  sha
}
kut_target <- function(ds, parent, U, ref_set, f0, truth_on_U) {
  hz <- stats::setNames(lapply(c("11", "26", "70"), function(h) {
    on <- truth_on_U
    on[[1L]] <- on[[1L]] + as.integer(h) %/% 10L
    draw <- c(stats::setNames(600, names(on)[1L]), stats::setNames(40, names(on)[2L]))
    list(target_day = as.integer(h) + 1L, scored_forecast = TRUE, draw = draw, truth_on_U = on, truth_out_cells = 0, truth_out_karyotypes = 0L, S_size = length(U), truth_cells = sum(on))
  }), c("11", "26", "70"))
  list(dataset_id = ds, parent = parent, U = U, ref_set = ref_set, f0 = f0, horizons = hz, unscored_horizons = character(0))
}

# ---- the made-up study -------------------------------------------------------------------------------------------------------------------------------------
# `real`: the study folder; `fake`: the folder to make. Returns a list with the paths, ids and the pinned sha256 of the made-up code list.
kut_make_study <- function(real, fake, engine) {
  invisible(kn_split_guard_start())              # idempotent; the guard before any table is written or read
  dir.create(file.path(fake, "R", "tests"), recursive = TRUE)
  l <- readLines(file.path(real, "results_local/l2d_gap/code_set_gap_v3.txt"))
  paths <- sub("^[0-9a-f]{64} +", "", l)
  for (p in paths) if (file.exists(file.path(real, p))) { dir.create(dirname(file.path(fake, p)), recursive = TRUE, showWarnings = FALSE); file.copy(file.path(real, p), file.path(fake, p)) }
  for (p in c("R/kn_ua_s1_lib.R", "R/kn_ua_kh.R", "R/kn_ua_s1_io.R", "R/kn_ua_s1_tables_Ver2.R", "R/kn_ua_s1_task.R", "R/kn_ua_s1_units.R", "R/kn_ua_s1_score_Ver2.R", "R/kn_ua_s1_add_lib.R", "design/D_UA_STAGE1_r4.md")) {
    dir.create(dirname(file.path(fake, p)), recursive = TRUE, showWarnings = FALSE); file.copy(file.path(real, p), file.path(fake, p))
  }
  writeLines(KUT_ENGINE, file.path(fake, "R", "kn_e2_forecast.R"))
  # its own frozen list, pinned in its own copy of the library (the production files are not touched)
  nl <- vapply(paths[file.exists(file.path(fake, paths))], function(p) paste0(digest::digest(file = file.path(fake, p), algo = "sha256"), "  ", p), "")
  lf <- file.path(fake, "results_local/l2d_gap/code_set_gap_v3.txt"); dir.create(dirname(lf), recursive = TRUE); writeLines(nl, lf)
  lib <- readLines(file.path(fake, "R", "kn_ua_s1_lib.R"))
  lib <- sub(KUS$gap_list_sha256, digest::digest(file = lf, algo = "sha256"), lib, fixed = TRUE)
  writeLines(lib, file.path(fake, "R", "kn_ua_s1_lib.R"))
  dir.create(file.path(fake, "isolation")); file.copy(file.path(real, "isolation", "SEALED.tsv"), file.path(fake, "isolation", "SEALED.tsv"))
  dir.create(file.path(fake, "lib_alfak_dev_f93b2d2")); stopifnot(file.copy(find.package("alfakR"), file.path(fake, "lib_alfak_dev_f93b2d2"), recursive = TRUE))
  dir.create(file.path(fake, "log")); writeLines(c("PASS", paste0(KUS$spec_sha256, "  ", KUS$spec_file)), file.path(fake, KUS$spec_gate))
  dir.create(file.path(fake, "results", "qualification"), recursive = TRUE); file.copy(file.path(real, KL2G$truth_cells), file.path(fake, KL2G$truth_cells))
  dt <- file.path(fake, "design", "tables"); dir.create(dt, recursive = TRUE, showWarnings = FALSE)

  cells <- kl2g_read_plain(file.path(fake, KL2G$truth_cells))
  cells <- cells[cells$measure %in% KE4$cell_measure & cells$rate_set == "main", ]
  key <- paste(cells$condition_id, cells$generator)
  designs <- paste0("T2-i", 1:3, "-d1")
  ok_key <- Filter(function(k) { s <- cells[key == k & cells$design_id %in% designs, ]; nrow(s) == 9L && all(s$label != "truth-invalid at this design") }, unique(key))
  if (!length(ok_key)) stop("no truth-valid condition in the cells file", call. = FALSE)
  cond <- cells$condition_id[key == ok_key[1L]][1L]; gen <- cells$generator[key == ok_key[1L]][1L]

  spec <- rbind(
    data.frame(kind = "own", group = "iso", level = NA_character_, pilot = "pool3", edge = FALSE, base = 1:8),
    data.frame(kind = "own", group = "bg-G", level = NA_character_, pilot = "bg-G", edge = FALSE, base = 11:15),
    data.frame(kind = "own", group = "bg-MG", level = NA_character_, pilot = "bg-MG", edge = FALSE, base = 21:26),
    data.frame(kind = "cpl", group = "cpl", level = "str", pilot = "stageC_old", edge = FALSE, base = 31:38),
    data.frame(kind = "cpl", group = "cpl", level = "m0p25", pilot = "none", edge = FALSE, base = 31:38),
    data.frame(kind = "own", group = "iso", level = NA_character_, pilot = "none", edge = TRUE, base = 1:2),
    data.frame(kind = "cpl", group = "cpl", level = "str", pilot = "none", edge = TRUE, base = 31:33))
  spec$id <- sprintf("uatest_%02d__%s", seq_len(nrow(spec)), designs[(seq_len(nrow(spec)) - 1L) %% 3L + 1L])
  spec$design <- designs[(seq_len(nrow(spec)) - 1L) %% 3L + 1L]
  spec$beta <- 1.1e-4
  n <- nrow(spec)

  # design tables of the split guard: every made-up id development, one sealed population so that the guard is active
  wt <- function(x, name) utils::write.table(x, file.path(dt, name), sep = "\t", quote = FALSE, row.names = FALSE)
  wt(data.frame(population_id = c(paste0("uapop_", seq_len(n)), "uapop_sealed"), split = c(rep("development", n), "sealed"), beta = 1.1e-4), "populations.tsv")
  wt(data.frame(dataset_id = spec$id, population_id = paste0("uapop_", seq_len(n)), split = "development"), "datasets.tsv")
  wt(data.frame(bias_dataset_id = "uabias_1", split = "development"), "datasets_bias.tsv")
  wt(data.frame(landscape_id = "ualand_1", split = "development"), "landscapes.tsv")

  abs <- function(p) file.path(fake, p)
  S <- KL2G$src
  rows <- vector("list", n); gap_rows <- list()
  gap_hash_files <- kl2gc_code_files("units")
  gap_units_hash <- kl2gc_hash_files(fake, gap_hash_files)
  for (i in seq_len(n)) {
    s <- spec[i, ]; ds <- s$id; rate <- "lit1"; beta <- s$beta
    counts <- if (s$edge) matrix(c(0, 0, 0, 25, 10, 30, 60, 0), 4L, dimnames = list(c("a", "b", "d", "z"), c("t0", "t1"))) else
      matrix(c(5, 8, 2, 25, 10, 30, 60, 0), 4L, dimnames = list(c("a", "b", "d", "z"), c("t0", "t1")))
    parent <- kl2g_parent(counts)
    kmap <- if (s$edge) data.frame(k = c("c", "z"), mean = c(0.3 + i / 500, 0.5), in_domain = TRUE, stringsAsFactors = FALSE) else
      data.frame(k = c("a", "b", "c", "z"), mean = c(0.2, 0.3 + i / 500, 0.6, 0.4), in_domain = TRUE, stringsAsFactors = FALSE)
    U <- c("a", "b", "c", "d", "e", "z")
    fit <- c(a = 0.25, b = 0.45, c = 0.1, d = 0.55 + (i %% 7) / 100, e = 0.35, z = 0.2)
    viable <- c(TRUE, TRUE, FALSE, TRUE, TRUE, TRUE)
    ref <- data.frame(karyotype = U, fitness = unname(fit), viable = viable, stringsAsFactors = FALSE)
    ok <- ref$viable
    f0 <- sum(kn_e2_on(parent, U[ok]) * fit[U[ok]]) / sum(kn_e2_on(parent, U[ok]))
    tmap <- data.frame(k = U[ok], mean = unname(fit[U[ok]]), stringsAsFactors = FALSE)
    nmap <- data.frame(k = U[ok], mean = f0, stringsAsFactors = FALSE)
    truth <- c(a = 100, b = 250, c = 10, d = 500 + 3 * i, e = 40, z = 50)
    own <- s$kind == "own"
    data_root <- if (own) S$own_data else S$stagec
    troot <- if (own) S$run2 else S$stagec
    nroot <- if (own) S$run2 else S$a4cpl
    kroot <- troot
    dsf <- file.path(abs(data_root), "datasets", gen, paste0(ds, ".rds"))
    ds_sha <- kut_write(list(dataset_id = ds, counts = counts), dsf)
    info <- list(node = "node1", `cmp:input_sha256:dataset` = ds_sha)
    K <- kut_record("karst", "oracle", "none", kmap, parent, beta, ds, engine)
    T <- kut_record("ref_true_landscape", "both", "none", tmap, parent, beta, ds, engine)
    N <- kut_record("ref_neutral", "oracle", "none", nmap, parent, beta, ds, engine)
    ids <- c(K = paste0(ds, "__fc__karst__oracle__none"), T = paste0(ds, "__fc__ref_true_landscape__both__none"), N = paste0(ds, "__fc__ref_neutral__oracle__none"))
    path <- function(root, method, id) kn_run2_out_file(abs(root), list(kind = "forecast", method = method, rate_id = rate, row_id = id))
    ksha <- kut_write(K, path(kroot, "karst", ids[["K"]]), info)
    tsha <- kut_write(T, path(troot, "ref_true_landscape", ids[["T"]]), info)
    nsha <- kut_write(N, path(nroot, "ref_neutral", ids[["N"]]), info)
    target <- kut_target(ds, parent, U, ref, f0, truth)
    tg_file <- ke4_target_file(abs(troot), list(rate_id = rate, dataset_id = ds))
    dir.create(dirname(tg_file), recursive = TRUE, showWarnings = FALSE); saveRDS(target, tg_file)
    scored <- ke4_target_horizons(target)$scored
    tv <- !own
    units_of <- function(rec) { r2 <- rec; r2$variant <- "none"; ka4u_units_of(r2, target, scored, NULL) }
    mem <- do.call(rbind, lapply(c("K0", "T", "N"), function(m) {
      u <- units_of(list(K0 = K, T = T, N = N)[[m]])
      u$member <- m; u$source_member <- m; u$forecast_id <- ids[[c(K0 = "K", T = "T", N = "N")[[m]]]]
      if (tv) u$truth_valid <- TRUE
      u
    }))
    ck <- data.frame(member = c("K0", "T", "N"), done = TRUE, stringsAsFactors = FALSE)
    ulab <- if (own) S$a4own else S$a4cpl
    urow_id <- paste0(ds, if (own) "__l2d_a4o_units" else "__l2d_a4c_units")
    inputs <- stats::setNames(c(ksha, tsha, nsha), c("record:K0:oracle", "record:T:oracle", "record:N:oracle"))
    usha <- kut_write(list(dataset_id = ds, records = list(list(arm = "oracle", members = mem, checks = ck)), inputs = inputs), file.path(abs(ulab), "a4_units_u1", rate, paste0(urow_id, ".rds")))
    rows[[i]] <- data.frame(dataset_id = ds, population_id = paste0("uapop_", i), base_seed = as.character(s$base), condition_id = cond, set = "setx", rate_id = rate, generator = gen, design_id = s$design,
                            split = "development", cutoff_day = "30", n_tp = "2", beta_own = format(beta, digits = 17), group = s$group, level = s$level, event = if (own) "yes" else "no",
                            seeds = "old", twin = "no", row_id = urow_id, which = s$kind, stringsAsFactors = FALSE)
    # the gap experiment's records of its planned data sets (main sets on the old bases, default forecast present)
    if (!s$edge && s$group %in% c("iso", "cpl")) {
      members <- list(K = K, T = T, N = N)
      for (m in KL2G$members) {
        res <- kl2g_run_member(m, parent, K, if (m == "Kfill") NULL else T, if (m == "Kfill") NULL else N, beta, KR2$horizons, K$seeds, K$seed_keys, engine = engine, label = ds)
        members[[m]] <- c(list(dataset_id = ds, method = "karst", arm = "oracle", variant = "none", beta_fit = 1e-5, beta_forecast = beta, fit_ids = K$fit_ids, seeds = K$seeds), res)
      }
      gm <- do.call(rbind, lapply(names(members), function(m) { u <- units_of(members[[m]]); u$member <- m; u }))
      if (!own) {
        set_to <- c(T = -2, Tstart = -2.2, Tmap = -2.5, K = -3, Kfill = -2.7, N = -2.5, Nmap = -3.2)
        for (m in names(set_to)) { k <- gm$member == m & gm$status == "ok"; gm$log_score[k] <- set_to[[m]] - as.numeric(s$base) * (match(m, names(set_to)) %% 3L) / 2000 }
      }
      grow <- paste0(ds, "__l2d_gap_units")
      gin <- c(stored_units = usha, K = ksha, T = tsha, N = nsha)
      kut_write(list(format = KL2G$format_units, dataset_id = ds, rate_id = rate, main_set = if (own) "own_pool3" else paste0("cpl_", s$level), group = s$group, level = s$level, event = if (own) "yes" else "no",
                     seeds = "old", generator = gen, base_seed = as.character(s$base), condition_id = cond, design_id = s$design, members = gm,
                     truth_valid = if (tv) stats::setNames(rep(TRUE, 3L), c("11", "26", "70")) else NULL, code_hash = gap_units_hash, inputs = gin),
                file.path(abs(KUS$gap_root), "units_u1", rate, paste0(grow, ".rds")))
      gap_rows[[length(gap_rows) + 1L]] <- data.frame(dataset_id = ds, rate_id = rate, row_id = grow, seeds = "old", split = "development", k_root = kroot, k_id = ids[["K"]], k_sha = ksha, t_root = troot, t_id = ids[["T"]], t_sha = tsha,
                                                      n_root = nroot, n_id = ids[["N"]], n_sha = nsha, data_root = data_root, target_root = troot, unit_root = ulab, unit_row_id = urow_id, unit_sha = usha, stringsAsFactors = FALSE)
    }
  }
  # stored unit tables with their manifests
  rows <- do.call(rbind, rows)
  for (w in c("own", "cpl")) {
    lab <- S[[c(own = "a4own", cpl = "a4cpl")[[w]]]]
    z <- rows[rows$which == w, setdiff(names(rows), "which")]
    tabs <- file.path(abs(lab), "tables")
    tf <- file.path(tabs, S$units_table[[w]])
    kn_run2_write_tsv(z, tf)
    kn_run2_write_tsv(data.frame(role = "output", file = basename(tf), sha256 = kn_run2_sha256(tf), stringsAsFactors = FALSE), file.path(tabs, S$units_manifest[[w]]))
  }
  newrow <- gap_rows[[1L]]; newrow$dataset_id <- "uatest_new__T2-i1-d1"; newrow$row_id <- "uatest_new__l2d_gap_units"; newrow$seeds <- "new"
  gap_rows[[length(gap_rows) + 1L]] <- newrow
  gt <- file.path(abs(KUS$gap_root), "tables")
  gf <- file.path(gt, "tasks_l2d_gap_units.tsv")
  kn_run2_write_tsv(do.call(rbind, gap_rows), gf)
  kn_run2_write_tsv(data.frame(role = "output", file = basename(gf), sha256 = kn_run2_sha256(gf), stringsAsFactors = FALSE), file.path(gt, "l2d_gap_manifest.tsv"))
  gs <- file.path(abs(KUS$gap_root), "score_u1")
  kn_run2_write_tsv(data.frame(set = "own_pool3", reading = "main", word = "mainly reach", stringsAsFactors = FALSE), file.path(gs, "gap_split.tsv"))
  kn_run2_write_tsv(data.frame(set = "own_pool3", reading = "main", comparison = "Kfill-K", word = "better", stringsAsFactors = FALSE), file.path(gs, "gap_compare.tsv"))
  kn_run2_write_tsv(data.frame(file = c("gap_split.tsv", "gap_compare.tsv"), sha256 = vapply(file.path(gs, c("gap_split.tsv", "gap_compare.tsv")), kn_run2_sha256, ""), stringsAsFactors = FALSE),
                    file.path(gs, "gap_manifest.tsv"))
  # the pilot table: the filled slots and two empty ones
  pil <- spec[spec$pilot != "none", ]
  pt <- data.frame(slot = seq_len(nrow(pil) + 2L), ua_group = c(pil$pilot, "pool3", "bg-G"), dataset_id = c(pil$id, NA, NA), rate_id = c(rep("lit1", nrow(pil)), NA, NA),
                   design_id = c(pil$design, NA, NA), beta_own = c(format(pil$beta, digits = 17), NA, NA), split = "development", stringsAsFactors = FALSE)
  pf <- file.path(dt, "ua_pilot_360.tsv")
  kn_run2_write_tsv(pt, pf)
  item2 <- file.path(fake, "item2.tsv"); kn_run2_write_tsv(data.frame(set = c("own_pool3", "cpl_old15"), median = c(0.2, 0.05)), item2)
  writeLines(c("PASS", paste0(kn_run2_sha256(file.path(gs, "gap_manifest.tsv")), "  score_u1/gap_manifest.tsv"), "made-up recomputation log"), file.path(fake, "gap_gate.txt"))
  list(fake = fake, spec = spec, pilot = pf, pilot_sha = kn_run2_sha256(pf), item2 = item2, gap_gate = file.path(fake, "gap_gate.txt"), rows = rows)
}

# Runs one script of the made-up study in its own R process (one at a time: the caller waits).
kut_run <- function(fake, script, a, env = character(0)) {
  o <- suppressWarnings(system2("env", c("-u", "KN_OUT", "-u", "KN_STUDY", "-u", "RVSIM_LIB", "-u", "KN_SUPERSEDE", env, shQuote(file.path(R.home("bin"), "Rscript")), "--vanilla",
                                         shQuote(file.path(fake, "R", script)), shQuote(a)), stdout = TRUE, stderr = TRUE))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), text = paste(o, collapse = "\n"))
}
