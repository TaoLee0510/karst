# kn_l2d_m1_tables_Ver2.R (fix round L2D_M1.7_fix of kn_l2d_m1_tables.R, unchanged: the manifest has no `split` column any more) -- the design tables of stage M1 of line L2d, a missegregation rate per chromosome (step M1.6; design/D2d_RATE_M1_r2.md,
# sha256 efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 1, 2, 3.5 D1, 4, 5, 9).
#
#   Rscript R/kn_l2d_m1_tables_Ver2.R OUT_DIR [timing|pilot|core]      (default stage: pilot)
#   source("R/kn_l2d_m1_tables_Ver2.R")                                 (functions only; KN_STUDY must be set)
#
# Writes into OUT_DIR (the caller names it; the script never writes design/tables on its own):
#   l2d_m1_populations.tsv  l2d_m1_record_days.tsv  l2d_m1_datasets.tsv  l2d_m1_fits.tsv  l2d_m1_forecasts.tsv  l2d_m1_manifest.tsv
# Rows: the development rows of the design tables only. The design tables are read ONLY through kn_split_guard_start() (rule 3 of the split guard,
# note S3); the guard itself is not edited. Every table that holds a base seed, a population or a data set has the columns `split`
# (development on every row) and `landscape_id` (note S1). The weights come only from the frozen table by rule id (kn_l2d_rate_weights, whose tables
# are hashed when R/kn_l2d_rate_plugins_Ver2.R is sourced; both hashes go into every population row and into the manifest); the 22 rates only from
# kn_l2d_beta_chr(beta, w) of that file (never written again here).
#
# Stages (note section 9): `timing` = base seed 165201 of the pilot condition (3 populations); `pilot` = timing + the other 14 base seeds (45);
# `core` = pilot + the core's other rows (240). A stage value is attached to every row; a table of an earlier stage is a prefix of a later one
# (task numbers are given in the order timing, pilot, core, so a core table keeps the numbers of the pilot rows).
#
# Interpretations (also in log/L2D_M1.6.md):
#  * Days of the data sets and their depths are copied from the development data-set rows of a stored development population of the same landscape
#    and generator (the data-set days depend on T0 only); exactly the nine two-time-point designs are taken; the new population's id goes into the
#    data-set id (kt_dataset_id) so the draws are new (note D6, 4.1).
#  * `l2d_m1_record_days.tsv` has one row per base seed; its landscape_id is the one of the pilot condition (a base seed is shared by the conditions of a block).
#  * Population seeds follow the note (key pop|<base seed>|<generator>|<rate id>|<rule id>, no condition in it); two conditions of one block share a
#    seed by design (as in populations.tsv), so the uniqueness check is on the key, not on the row.

.kn_l2d_m1_need <- function(file, probe) if (!exists(probe, mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", file))
if (!nzchar(Sys.getenv("KN_STUDY"))) {     # run as a script: the study folder is the parent of this file's folder (as the other task scripts)
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(f) && file.exists(file.path(dirname(f), "kn_tables_lib.R"))) Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(f), "..")))
  else stop("kn_l2d_m1_tables_Ver2.R: KN_STUDY is not set", call. = FALSE)
}
.kn_l2d_m1_need("kn_tables_lib.R", "kt_beta")
.kn_l2d_m1_need("kn_split_guard.R", "kn_split_guard_start")
.kn_l2d_m1_need("kn_run2_lib.R", "kn_run2_finish")
.kn_l2d_m1_need("kn_l2d_rate_plugins_Ver2.R", "kn_l2d_beta_chr")     # W3: the one place of the 22 rates; reads and hashes the two frozen tables

KL2DM1 <- list(
  version = "L2d M1 tables Ver2 (design/D2d_RATE_M1_r2.md efaa61a2)",
  note_sha256 = "efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c",
  pilot_condition = "G-w0p8",
  core_condition = "MD-G0p8-chr-x1p3",                      # proposed (note 1.2); decided at stop S-M1
  base_seeds = 165201:165215, timing_seed = 165201L, alfak_seeds = 165201:165205,
  pilot_rate = "lit2", core_rates = c("r1", "lit2"),
  true_rules = c("wuni", "wlin3", "wlen"),
  # fit rules per true rule (note 2, 9): the true one, W-uni, and the wrong one (wlin3rev only on wlin3, wlenrev only on wlen)
  fit_rules = list(wuni = c("wuni", "wlin3", "wlen"), wlin3 = c("wlin3", "wuni", "wlin3rev"), wlen = c("wlen", "wuni", "wlenrev")),
  days_after_t0 = 140, grid = 30, n_designs = 9L,
  stages = c("timing", "pilot", "core"),
  files = c(populations = "l2d_m1_populations.tsv", record_days = "l2d_m1_record_days.tsv", datasets = "l2d_m1_datasets.tsv",
            fits = "l2d_m1_fits.tsv", forecasts = "l2d_m1_forecasts.tsv", manifest = "l2d_m1_manifest.tsv"),
  # note section 9: populations, data sets, fits, forecast runs by stage (timing unit, pilot, core)
  counts = list(timing = c(populations = 3L, datasets = 27L, fits = 81L, forecasts = 171L),
                pilot = c(populations = 45L, datasets = 405L, fits = 1215L, forecasts = 2565L),
                core = c(populations = 240L, datasets = 2160L, fits = 6480L, forecasts = 13680L))
)

# ---- identifiers and keys (note 4.1) -----------------------------------------------------------------------------------------------------
kn_l2d_m1_population_id <- function(generator, landscape_id, rate_id, rule_id) sprintf("%s__%s", kt_population_id(generator, landscape_id, rate_id), rule_id)
kn_l2d_m1_pop_seed <- function(S, generator, rate_id, rule_id) kn_seed(sprintf("pop|%d|%s|%s|%s", as.integer(S), generator, rate_id, rule_id))
kn_l2d_m1_days_id <- function(S) paste0("M1S", as.integer(S))
# E = the first multiple of 30 at or after T0 + 140 (note D5)
kn_l2d_m1_end_day <- function(t0) ceiling((t0 + KL2DM1$days_after_t0) / KL2DM1$grid) * KL2DM1$grid
# 22 values in one field: ";" and 17 significant digits (note 4.3); read back exactly
kn_l2d_m1_join <- function(x) paste(sprintf("%.17g", as.numeric(x)), collapse = ";")
kn_l2d_m1_unjoin <- function(s) as.numeric(strsplit(as.character(s), ";", fixed = TRUE)[[1L]])
# R's own number parser (R_strtod) can differ by one unit in the last place from the correctly rounded value of a 17-digit string, and by platform, so a
# field read back is compared with the recomputed vector at a relative 1e-15 (never identical()); what a task gives to the simulator is always recomputed
# in the process from the frozen table (W2, W3), not parsed from a field.
kn_l2d_m1_same <- function(a, b) length(a) == length(b) && all(is.finite(a)) && all(abs(a - b) <= 1e-15 * abs(b))
kn_l2d_m1_stage_rank <- function(stage) match(stage, KL2DM1$stages)

# ---- 1. the development rows of the design tables, through the guard (names and counts are all this file keeps) -----------------------------
# The three tables have a `split` column: they come only through kn_split_guard_start(<path>). record_days.tsv has none.
kn_l2d_m1_read_design <- function() {
  tabs <- file.path(Sys.getenv("KN_STUDY"), "design", "tables")
  landscapes <- kn_split_guard_start(file.path(tabs, "landscapes.tsv"))
  populations <- kn_split_guard_start(file.path(tabs, "populations.tsv"))
  datasets <- kn_split_guard_start(file.path(tabs, "datasets.tsv"))
  stored_days <- utils::read.delim(file.path(tabs, "record_days.tsv"), stringsAsFactors = FALSE)
  if (!all(c("landscape_id", "base_seed", "t0", "slot", "alfak", "condition_id") %in% names(landscapes))) stop("landscapes.tsv lacks an expected column", call. = FALSE)
  list(landscapes = landscapes, populations = populations, datasets = datasets, record_days = stored_days)
}

# ---- 2. populations (note 4.1, 4.3, 9) ----------------------------------------------------------------------------------------------------
# One row per (landscape, generator, rate id, true rule). Stage: timing / pilot / core as in the module header.
kn_l2d_m1_make_populations <- function(design, upto = "pilot", core_condition = KL2DM1$core_condition) {
  stopifnot(upto %in% KL2DM1$stages)
  conds <- if (upto == "core") c(KL2DM1$pilot_condition, core_condition) else KL2DM1$pilot_condition
  ls <- design$landscapes
  for (cn in conds) {
    got <- sort(as.integer(ls$base_seed[ls$condition_id == cn & ls$base_seed %in% KL2DM1$base_seeds]))
    if (!identical(got, as.integer(KL2DM1$base_seeds))) stop(sprintf("condition %s: the development landscapes are not the 15 base seeds of the note", cn), call. = FALSE)
  }
  ls <- ls[ls$condition_id %in% conds & ls$base_seed %in% KL2DM1$base_seeds, , drop = FALSE]
  ls <- ls[order(match(ls$condition_id, conds), ls$base_seed), , drop = FALSE]
  rates <- if (upto == "core") KL2DM1$core_rates else KL2DM1$pilot_rate
  tabw <- KL2DR$tables
  rows <- list()
  for (i in seq_len(nrow(ls))) {
    l <- ls[i, , drop = FALSE]
    gens <- "abm_karst"
    if (upto == "core" && isTRUE(as.logical(l$alfak))) gens <- c(gens, "abm_alfak")
    for (g in gens) for (r in rates) for (u in KL2DM1$true_rules) {
      w <- kn_l2d_rate_weights(u); beta <- kt_beta(r)
      stage <- if (l$condition_id == KL2DM1$pilot_condition && g == "abm_karst" && r == KL2DM1$pilot_rate)
                 (if (l$base_seed == KL2DM1$timing_seed) "timing" else "pilot") else "core"
      ru <- tabw$rules[tabw$rules$rule_id == u, ]
      rows[[length(rows) + 1L]] <- data.frame(
        population_id = kn_l2d_m1_population_id(g, l$landscape_id, r, u), generator = g, landscape_id = l$landscape_id, condition_id = l$condition_id,
        set = l$set, block_id = l$block_id, slot = l$slot, replicate = l$replicate, split = "development", base_seed = l$base_seed,
        rate_id = r, beta = beta, pop_seed = kn_l2d_m1_pop_seed(l$base_seed, g, r, u), t0 = l$t0, end_day = kn_l2d_m1_end_day(l$t0),
        days_id = kn_l2d_m1_days_id(l$base_seed), stage = stage, rule_id = u, rate_rule = ru$rule, rate_rule_r = as.numeric(ru$r),
        rate_w = kn_l2d_m1_join(w), beta_chr = kn_l2d_m1_join(kn_l2d_beta_chr(beta, w)),
        weights_sha256 = tabw$weights_sha256, lengths_sha256 = tabw$lengths_sha256, ord = length(rows) + 1L, stringsAsFactors = FALSE)
    }
  }
  p <- do.call(rbind, rows)
  p <- p[order(kn_l2d_m1_stage_rank(p$stage), p$ord), , drop = FALSE]
  p <- p[kn_l2d_m1_stage_rank(p$stage) <= match(upto, KL2DM1$stages), , drop = FALSE]
  p$ord <- NULL; p$task <- seq_len(nrow(p)); rownames(p) <- NULL
  p <- p[, c("task", setdiff(names(p), "task"))]
  # seeds (note 4.1): one seed per key; no new seed equals a development seed of populations.tsv of the same generator
  key <- paste(p$base_seed, p$generator, p$rate_id, p$rule_id)
  if (length(unique(p$pop_seed)) != length(unique(key)) || any(tapply(p$pop_seed, key, function(v) length(unique(v))) != 1L))
    stop("a new population seed is not one-to-one with its key (pop|base seed|generator|rate id|rule id)", call. = FALSE)
  dev <- design$populations
  for (g in unique(p$generator)) if (any(p$pop_seed[p$generator == g] %in% dev$pop_seed[dev$generator == g])) stop("a new population seed equals a development seed of populations.tsv", call. = FALSE)
  if (anyDuplicated(p$population_id)) stop("duplicate population ids", call. = FALSE)
  p
}

# ---- 3. record days (note D5, section 5) ---------------------------------------------------------------------------------------------------
kn_l2d_m1_make_record_days <- function(pops, design) {
  bs <- unique(pops$base_seed)
  out <- lapply(bs, function(S) {
    x <- pops[pops$base_seed == S, ]
    if (length(unique(x$t0)) != 1L || length(unique(x$end_day)) != 1L) stop("one base seed with two T0 or two end days", call. = FALSE)
    st <- design$record_days[design$record_days$days_id == paste0("S", S), ]
    if (nrow(st) != 1L) stop("no stored record days for a base seed", call. = FALSE)
    if (!identical(as.integer(st$t0), as.integer(x$t0[1L]))) stop("the stored T0 of a base seed differs from the landscape's", call. = FALSE)
    tok <- strsplit(st$record_days, ";", fixed = TRUE)[[1L]]
    keep <- tok[as.numeric(tok) <= x$end_day[1L] + 1e-9]
    if (!(x$end_day[1L] %in% as.numeric(keep))) stop("the end day is not a stored record day", call. = FALSE)
    data.frame(days_id = x$days_id[1L], base_seed = S, t0 = x$t0[1L], end_day = x$end_day[1L], n_days = length(keep), record_days = paste(keep, collapse = ";"),
               split = "development", landscape_id = kt_landscape_id(KL2DM1$pilot_condition, S), stringsAsFactors = FALSE)
  })
  r <- do.call(rbind, out); r[order(r$base_seed), , drop = FALSE]
}

# ---- 4. data sets (note 4.1, D6, section 9) ------------------------------------------------------------------------------------------------
# The nine two-time-point designs, with days and depths of a stored development population of the same landscape and generator; new ids.
kn_l2d_m1_make_datasets <- function(pops, rdays, design) {
  dp <- design$populations; dd <- design$datasets
  tmpl <- list()
  rows <- lapply(seq_len(nrow(pops)), function(i) {
    p <- pops[i, , drop = FALSE]
    k <- paste(p$landscape_id, p$generator)
    if (is.null(tmpl[[k]])) {
      cand <- dp[dp$landscape_id == p$landscape_id & dp$generator == p$generator, , drop = FALSE]
      if (!nrow(cand)) stop("no stored development population of this landscape and generator to take the data-set days from", call. = FALSE)
      cand <- cand[order(cand$task), , drop = FALSE]
      d <- dd[dd$population_id == cand$population_id[1L] & dd$n_tp == 2L, , drop = FALSE]
      if (nrow(d) != KL2DM1$n_designs || anyDuplicated(d$design_id)) stop("the stored population does not hold the nine two-time-point designs", call. = FALSE)
      tmpl[[k]] <<- d[order(d$dataset_task), , drop = FALSE]
    }
    d <- tmpl[[k]]
    if (!all(d$t0 == p$t0)) stop("a stored data set has another T0 than the landscape", call. = FALSE)
    days <- c(unlist(lapply(d$train_days, kt_num)), unlist(lapply(d$target_days, kt_num)))
    if (max(days) > p$end_day + 1e-9) stop("a data-set day lies after the end day of the population", call. = FALSE)
    rd <- rdays[rdays$days_id == p$days_id, ]
    if (!all(days %in% as.numeric(strsplit(rd$record_days, ";", fixed = TRUE)[[1L]]))) stop("a data-set day is not a record day", call. = FALSE)
    data.frame(dataset_id = kt_dataset_id(p$population_id, d$design_id), population_id = p$population_id, population_task = p$task, design_id = d$design_id,
               generator = p$generator, condition_id = p$condition_id, set = p$set, split = "development", base_seed = p$base_seed, rate_id = p$rate_id,
               t0 = p$t0, n_tp = d$n_tp, interval_days = d$interval_days, depth = d$depth, depth_max = d$depth_max, cutoff_day = d$cutoff_day,
               train_days = d$train_days, target_days = d$target_days, landscape_id = p$landscape_id, stage = p$stage, rule_id = p$rule_id,
               days_id = p$days_id, beta = p$beta, stringsAsFactors = FALSE)
  })
  x <- do.call(rbind, rows)
  x$dataset_task <- seq_len(nrow(x)); rownames(x) <- NULL
  x <- x[, c("dataset_task", setdiff(names(x), "dataset_task"))]
  if (anyDuplicated(x$dataset_id)) stop("duplicate data-set ids", call. = FALSE)
  x
}

# ---- 5. fits and forecast runs (note 4.2, F1 to F3, section 9) ----------------------------------------------------------------------------
# The rows carry the runner's columns (.kn_run2_cols) and, beside them, landscape_id, stage, true_rule_id, fit_rule_id, engine_rule_id, forecast_kind.
# Ids: fit <data set>__fit__karst__<fit rule>__default; forecast of a fit <data set>__fc__karst__f-<fit rule>_e-<engine rule>__none; reference
# <data set>__fc__<ref>__e-<true rule>__none. The rule stands where the arm stands in the id (note 4.2); `arm` holds the same label.
.kn_l2d_m1_row_base <- function(ds, kind, method, arm, variant, row_id, beta_fit, beta_forecast, fit_ids, seed_key, fit_rule, engine_rule, fkind) {
  data.frame(task = NA_integer_, row_id = row_id, kind = kind, purpose = paste0("l2d_m1_", ds$stage), ds[, KR2$id_fields], n_tp = ds$n_tp,
             method = method, arm = arm, variant = variant, beta_own = ds$beta, beta_fit = beta_fit, beta_forecast = beta_forecast, fit_ids = fit_ids,
             seed_key = seed_key, landscape_id = ds$landscape_id, stage = ds$stage, true_rule_id = ds$rule_id, fit_rule_id = fit_rule,
             engine_rule_id = engine_rule, forecast_kind = fkind, stringsAsFactors = FALSE)
}
kn_l2d_m1_make_fits <- function(ds) {
  rows <- lapply(seq_len(nrow(ds)), function(i) {
    d <- ds[i, , drop = FALSE]
    do.call(rbind, lapply(KL2DM1$fit_rules[[d$rule_id]], function(f)
      .kn_l2d_m1_row_base(d, "fit", "karst", f, "default", kn_run2_fit_id(d$dataset_id, "karst", f, "default"), d$beta, NA_real_, "",
                          kn_run2_fit_seed_key(d$dataset_id, "karst", "default"), f, NA_character_, "fit")))
  })
  .kn_l2d_m1_finish(do.call(rbind, rows))
}
kn_l2d_m1_make_forecasts <- function(ds) {
  rows <- lapply(seq_len(nrow(ds)), function(i) {
    d <- ds[i, , drop = FALSE]; tr <- d$rule_id
    pairs <- data.frame(f = KL2DM1$fit_rules[[tr]], e = KL2DM1$fit_rules[[tr]], kind = "own", stringsAsFactors = FALSE)
    if (tr != "wuni") pairs <- rbind(pairs, data.frame(f = c("wuni", tr), e = c(tr, "wuni"), kind = "crossing", stringsAsFactors = FALSE))
    fc <- do.call(rbind, lapply(seq_len(nrow(pairs)), function(j) {
      arm <- sprintf("f-%s_e-%s", pairs$f[j], pairs$e[j])
      .kn_l2d_m1_row_base(d, "forecast", "karst", arm, "none", kn_run2_fc_id(d$dataset_id, "karst", arm, "none"), d$beta, d$beta,
                          kn_run2_fit_id(d$dataset_id, "karst", pairs$f[j], "default"), sprintf("E1|forecast_abm|%s", d$dataset_id), pairs$f[j], pairs$e[j], pairs$kind[j])
    }))
    refs <- do.call(rbind, lapply(c("ref_true_landscape", "ref_neutral"), function(m)
      .kn_l2d_m1_row_base(d, "forecast", m, sprintf("e-%s", tr), "none", kn_run2_fc_id(d$dataset_id, m, sprintf("e-%s", tr), "none"), NA_real_, d$beta, "",
                          sprintf("E1|forecast_abm|%s", d$dataset_id), NA_character_, tr, m)))
    rbind(fc, refs)
  })
  .kn_l2d_m1_finish(do.call(rbind, rows))
}
# The runner's own numbering and checks (kn_run2_finish: unique ids, ids without a path, id begins with the data-set id, development rows only),
# then the order of the builder (stage, data set, row), so that a later stage extends an earlier table without renumbering it.
.kn_l2d_m1_finish <- function(x) {
  x$ord <- seq_len(nrow(x))
  x$.stage_rank <- kn_l2d_m1_stage_rank(x$stage)
  y <- kn_run2_finish(list(x), order_by = character(0))
  y <- y[order(y$.stage_rank, y$ord), , drop = FALSE]
  y$ord <- NULL; y$.stage_rank <- NULL; y$task <- seq_len(nrow(y)); rownames(y) <- NULL
  y
}

# ---- 6. the whole build, the checks, the writing ---------------------------------------------------------------------------------------------
kn_l2d_m1_build <- function(upto = "pilot", design = kn_l2d_m1_read_design(), core_condition = KL2DM1$core_condition, check_counts = TRUE, path_check = TRUE) {
  pops <- kn_l2d_m1_make_populations(design, upto, core_condition)
  rdays <- kn_l2d_m1_make_record_days(pops, design)
  ds <- kn_l2d_m1_make_datasets(pops, rdays, design)
  fits <- kn_l2d_m1_make_fits(ds)
  fcs <- kn_l2d_m1_make_forecasts(ds)
  tabs <- list(populations = pops, record_days = rdays, datasets = ds, fits = fits, forecasts = fcs)
  if (check_counts) {
    got <- c(populations = nrow(pops), datasets = nrow(ds), fits = nrow(fits), forecasts = nrow(fcs))
    want <- KL2DM1$counts[[upto]]
    if (!identical(as.integer(got), as.integer(want))) stop(sprintf("the row counts (%s) differ from note section 9 (%s)", paste(got, collapse = "/"), paste(want, collapse = "/")), call. = FALSE)
  }
  kn_l2d_m1_check(tabs, path_check = path_check)
  tabs
}

# Checks that hold for every stage: split and landscape_id columns, ids and file-name forms through the guard, the rates are beta * w of the rule, the
# hashes are the frozen tables', every row of fits and forecasts has its data set. Stops on a failure.
kn_l2d_m1_check <- function(tabs, path_check = TRUE) {
  tw <- KL2DR$tables
  for (nm in c("populations", "record_days", "datasets", "fits", "forecasts")) {
    x <- tabs[[nm]]
    if (!all(c("split", "landscape_id") %in% names(x))) stop(nm, ": no split or landscape_id column (note S1)", call. = FALSE)
    if (!all(x$split == "development")) stop(nm, ": a row is not development", call. = FALSE)
  }
  p <- tabs$populations
  for (i in seq_len(nrow(p))) {
    w <- kn_l2d_rate_weights(p$rule_id[i])
    if (!kn_l2d_m1_same(kn_l2d_m1_unjoin(p$rate_w[i]), w)) stop("a population row's weights are not the frozen table's", call. = FALSE)
    if (!kn_l2d_m1_same(kn_l2d_m1_unjoin(p$beta_chr[i]), kn_l2d_beta_chr(p$beta[i], w))) stop("a population row's rates are not beta * w", call. = FALSE)
    if (abs(mean(kn_l2d_m1_unjoin(p$beta_chr[i])) - p$beta[i]) > 1e-14 * p$beta[i]) stop("a population row's mean rate is not beta (D4)", call. = FALSE)
    if (abs(p$beta[i] - kt_beta(p$rate_id[i])) > 1e-12 * p$beta[i]) stop("a population row's beta is not the value of its rate id", call. = FALSE)
    if (!identical(p$population_id[i], kn_l2d_m1_population_id(p$generator[i], p$landscape_id[i], p$rate_id[i], p$rule_id[i]))) stop("a population id is not of the form of note 4.1", call. = FALSE)
    if (!identical(as.integer(p$pop_seed[i]), kn_l2d_m1_pop_seed(p$base_seed[i], p$generator[i], p$rate_id[i], p$rule_id[i]))) stop("a population seed is not the seed of its key", call. = FALSE)
  }
  if (!all(p$weights_sha256 == tw$weights_sha256) || !all(p$lengths_sha256 == tw$lengths_sha256)) stop("a population row holds other table hashes than the frozen tables'", call. = FALSE)
  ds <- tabs$datasets
  if (!all(ds$population_id %in% p$population_id)) stop("a data set has no population row", call. = FALSE)
  if (!all(ds$dataset_id == kt_dataset_id(ds$population_id, ds$design_id))) stop("a data-set id is not kt_dataset_id(population id, design id)", call. = FALSE)
  for (nm in c("fits", "forecasts")) if (!all(tabs[[nm]]$dataset_id %in% ds$dataset_id)) stop(nm, ": a row has no data set", call. = FALSE)
  if (!all(tabs$fits$fit_rule_id == tabs$fits$arm)) stop("a fit row's arm is not its fit rule", call. = FALSE)
  # every id passes the guard in the file-name forms in use (rule S4); a sealed landscape id built into one of the forms is tested in the tests, not here
  # (path_check = FALSE skips this slow loop: 5 forms of about 20,000 ids take minutes at the core's size; the tests check a sample then)
  if (path_check) for (id in c(p$population_id, ds$dataset_id, tabs$fits$row_id, tabs$forecasts$row_id)) {
    kn_assert_dev_path(paste0(id, c(".rds", ".rds.run.tsv", ".rds.run.tsv.started", "__truth.rds", "__nodes.tsv")))
  }
  invisible(TRUE)
}

# Writes the five tables and the manifest into out_dir. Returns the manifest.
kn_l2d_m1_write <- function(tabs, out_dir, upto = "pilot") {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  files <- KL2DM1$files[c("populations", "record_days", "datasets", "fits", "forecasts")]
  for (nm in names(files)) kt_write_tsv(tabs[[nm]], file.path(out_dir, files[[nm]]))
  self <- file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_m1_tables_Ver2.R")
  man <- data.frame(table = unname(files), rows = unname(vapply(names(files), function(nm) nrow(tabs[[nm]]), 1L)),
                    sha256 = unname(vapply(file.path(out_dir, files), kn_run2_sha256, "")), builder_sha256 = digest::digest(file = self, algo = "sha256"),
                    stage_upto = upto, weights_sha256 = KL2DR$tables$weights_sha256, lengths_sha256 = KL2DR$tables$lengths_sha256,
                    note_sha256 = KL2DM1$note_sha256, stringsAsFactors = FALSE, row.names = NULL)     # no `split` column: the manifest holds no id (note S1: a plain table; audit finding 5)
  kt_write_tsv(man, file.path(out_dir, KL2DM1$files[["manifest"]]))
  man
}

# ---- 7. the script ------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) < 1L || length(args) > 2L) stop("usage: kn_l2d_m1_tables_Ver2.R OUT_DIR [timing|pilot|core]", call. = FALSE)
  upto <- if (length(args) == 2L) args[[2L]] else "pilot"
  if (!(upto %in% KL2DM1$stages)) stop("stage must be one of ", paste(KL2DM1$stages, collapse = ", "), call. = FALSE)
  tabs <- kn_l2d_m1_build(upto)
  man <- kn_l2d_m1_write(tabs, args[[1L]], upto)
  cat(sprintf("kn_l2d_m1_tables: stage %s: %s\n", upto, paste(sprintf("%s %d", names(KL2DM1$files)[1:5], man$rows[1:5]), collapse = ", ")))
}
