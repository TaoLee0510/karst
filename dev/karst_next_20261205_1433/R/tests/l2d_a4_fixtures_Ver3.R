# L2D-A4s fix2: Ver3 of R/tests/l2d_a4_fixtures_Ver2.R (unchanged on disk): the coupling study's stored scores by arm (finding A). Changed lines are marked `L2D-A4s fix2`.
# L2D-A4s fix1: Ver2 of R/tests/l2d_a4_fixtures.R (unchanged on disk): stored units for every member whose score is due (findings 1, 2), an engine error at day 26. Changed lines are marked `L2D-A4s fix1`.
# l2d_a4_fixtures_Ver3.R -- made-up data of the real shape for the tests of step 1.2 part b of line L2d, amendment 4 (L2D_A4_1.2b): targets, forecast records, fit facts, unit records, the files on disk.
# Sourced by test_kn_l2d_a4_units_Ver3.R and test_kn_l2d_a4_score_Ver3.R AFTER the study files. SYNTHETIC only: nothing of the study is read.

UK <- c("2.2.2.2", "3.2.2.2", "2.3.2.2", "1.2.2.2", "2.1.2.2", "2.2.3.2", "2.2.1.2", "3.3.2.2")
PARENT <- c(`2.2.2.2` = 900, `3.2.2.2` = 60, `2.3.2.2` = 40)
seed_of <- function(...) strtoi(substr(digest::digest(paste(..., collapse = "|"), algo = "md5"), 1L, 6L), 16L)

mk_target <- function(d) {
  set.seed(seed_of("target", d))
  th <- function(day) {
    p <- stats::rgamma(length(UK), 0.7); p <- p / sum(p)
    dr <- as.numeric(stats::rmultinom(1L, 640L, p)); names(dr) <- UK
    tr <- as.numeric(stats::rmultinom(1L, 5000L, p)); names(tr) <- UK
    list(target_day = 20 + day, scored_forecast = TRUE, draw = dr[dr > 0], truth_on_U = tr, truth_out_cells = 0, truth_out_karyotypes = 0, S_size = 30, truth_cells = sum(tr))
  }
  list(dataset_id = d, parent = PARENT, U = UK, ref_set = data.frame(karyotype = UK, fitness = 0.3, viable = TRUE, stringsAsFactors = FALSE), f0 = 0.3,
       horizons = list(`11` = th(11), `26` = th(26), `70` = th(70)), unscored_horizons = character(0))
}

# A forecast of quality `w` (0: uniform; 1: the truth), with a small noise seeded by data set and member.
mk_run <- function(d, target, method, variant, arm_key, beta, fit_id = "", fit_sha = "", w = 0.5, tag = method, extra = list()) {
  hz <- c("11", "26", "70")
  set.seed(seed_of("map", d, tag))
  map <- data.frame(k = UK, mean = 0.3 + 0.01 * w + stats::rnorm(length(UK), 0, 1e-3), in_domain = TRUE, stringsAsFactors = FALSE)      # one map per member: item D compares equal maps only
  set.seed(seed_of("reps", d, tag))
  reps <- lapply(1:5, function(i) stats::setNames(lapply(hz, function(h) {
    tr <- target$horizons[[h]]$truth_on_U[UK]; v <- (w * tr / sum(tr) + (1 - w) / length(UK)) * exp(stats::rnorm(length(UK), 0, 0.01)); stats::setNames(v / sum(v), UK)
  }), hz))
  q <- stats::setNames(lapply(hz, function(h) fm_replicate_mean(lapply(reps, function(r) r[[h]]))), hz)
  x0 <- kn_e2_on(PARENT, UK); x0 <- x0 / sum(x0)
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  list(dataset_id = d, method = method, arm = arm_key, variant = variant, beta_fit = if (nzchar(fit_id)) beta else NA_real_, beta_forecast = beta,
       fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE)[nzchar(fit_id), , drop = FALSE], map = map, x0 = x0, start_share = 1,
       engine = list(name = "alfakR::predict_evo ABM", beta = beta, settings = KE2$abm, replicates = 5L, abm_seeds = want, replicate_seeds = NULL, replicate_seed_keys = NULL, test_override = FALSE,
                     build = list(package = "alfakR", version = "x", remote_sha = "y", build_id = "BUILD1")),
       replicates = reps, q = q, status = stats::setNames(rep("ok", 3L), hz), run_status = "ok", message = "", extra = extra)
}
# A record the engine did not run: the fit has no map, or no start cell is on the map.
mk_run_empty <- function(d, method, variant, arm_key, beta, fit_id, fit_sha, text, map = NULL, start_share = NA_real_) {
  hz <- c("11", "26", "70")
  list(dataset_id = d, method = method, arm = arm_key, variant = variant, beta_fit = beta, beta_forecast = beta, fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE),
       map = map, x0 = NULL, start_share = start_share, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(text, 3L), hz), run_status = "error", message = text, extra = list())
}
mk_info <- function(rec, id) list(rec = rec, status = rec$run_status, result_sha = "R", sha_now = "R", parent_sha = paste0("PAR_", rec$dataset_id), node = "nodeA", forecast_id = id, run = NULL, file = "f")

# The pieces of one (data set, arm). `w`: named quality by member (K0, U1..U4b, Am, Ad, N, T). `special`: nomap (members whose fit has no map), nostart (members with no start cell), absent (slots without a record),
# badfit (fit slots whose sha differs).
mk_pieces <- function(d, arm, rate, beta_own, target, w, special = list()) {
  places <- ka4u_places(arm, rate); beta <- ka4u_beta_row(arm, beta_own)
  fit_slots <- c("default", KA4U$forms, names(KA4U$alfak))
  fits <- lapply(stats::setNames(fit_slots, fit_slots), function(s) { f <- ka4u_fit_of(d, arm, rate, s); list(id = f$id, sha_now = paste0("S_", s), result_sha = paste0("S_", s), method = f$method) })
  facts <- lapply(stats::setNames(fit_slots, fit_slots), function(s) list(has_map = TRUE, map_outside_Rd = 0L))
  recs <- list()
  for (m in c("K0", KA4U$forms, names(KA4U$alfak), "N", "T")) {
    if (m %in% special$absent) next
    p <- places[[m]]; fs <- ka4u_fit_slot(m); ref <- m %in% c("N", "T")
    fid <- if (ref) "" else fits[[fs]]$id; fsha <- if (ref) "" else fits[[fs]]$sha_now
    b <- if (m == "T") beta_own else beta
    rec <- if (m %in% special$nomap) mk_run_empty(d, p[["method"]], p[["variant"]], p[["arm"]], b, fid, fsha, "fit has no map: the fit holds no map")
           else if (m %in% special$nostart) mk_run_empty(d, p[["method"]], p[["variant"]], p[["arm"]], b, fid, fsha, "no start cell on the map", map = data.frame(k = UK, mean = 0.3, in_domain = TRUE, stringsAsFactors = FALSE), start_share = 0)
           else mk_run(d, target, p[["method"]], p[["variant"]], p[["arm"]], b, fid, fsha, w = w[[m]], tag = m)
    if (m %in% special$nomap) facts[[fs]] <- list(has_map = FALSE, map_outside_Rd = NA_integer_)
    if (m %in% special$engine26) { rec$status[["26"]] <- KA4U$engine_error_text; rec$replicates <- lapply(rec$replicates, function(z) { z[["26"]] <- NULL; z }); rec$q[["26"]] <- NULL }   # L2D-A4s fix1
    recs[[m]] <- mk_info(rec, ka4u_fc_id(d, arm, rate, m))
  }
  for (s in special$badfit) fits[[s]]$sha_now <- "S_changed"
  list(recs = recs, fits = fits, facts = facts)
}
# The members whose stored score is due: the own landscapes' stored members; in the coupling study, old seeds, oracle arm K0, U2, U3, U4a, U4b, T and default arm T alone (stage C forecast the oracle arm only); none for new seeds.   # L2D-A4s fix2
mk_due <- function(id, arm) if (id$landscape_set == "own") KA4U$stored_members else if (id$seeds != "old") character(0) else if (arm == "default") "T" else c("K0", "U2", "U3", "U4a", "U4b", "T")
# The unit record of one (data set, arm) as ka4u_record makes it, with stored score units for every due member computed by the same function.
mk_record <- function(id, arm, target, w, special = list(), tamper_stored = FALSE, due = mk_due(id, arm)) {   # L2D-A4s fix1; L2D-A4s fix2
  p <- mk_pieces(id$dataset_id, arm, id$rate_id, id$beta_own, target, w, special)
  scored <- ke4_target_horizons(target)$scored
  stored <- list()
  for (s in due) if (!is.null(p$recs[[s]])) stored[[s]] <- ka4u_units_of(p$recs[[s]]$rec, target, scored)   # L2D-A4s fix1
  if (tamper_stored && !is.null(stored$K0)) stored$K0$log_score[1L] <- stored$K0$log_score[1L] + 1e-3
  ka4u_record(id, arm, p$recs, p$fits, p$facts, target, NULL, stored, due)   # L2D-A4s fix1
}
mk_id <- function(d, base, landscape_set, group, rate, generator, event, level = NA_character_, seeds = "old", twin = "no", beta_own = 5e-5) {
  data.frame(dataset_id = d, base_id = as.character(base), landscape_set = landscape_set, group = group, level = level, rate_id = rate, seeds = seeds, generator = generator,
             design_id = "D1", condition_id = "C1", event = event, twin = twin, beta_own = beta_own, stringsAsFactors = FALSE)
}
mk_cells <- function() {
  x <- expand.grid(condition_id = "C1", design_id = "D1", generator = c("abm_karst", "abm_alfak"), measure = c("forecast_h1", "forecast_h2", "forecast_h3"), rate_set = c("main", "r1 control"), stringsAsFactors = FALSE)
  x$label <- ""; x
}
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA") }
# A file with its completed run record, as the runner writes it.
wrec <- function(f, obj, items = list()) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(obj, f)
  items <- c(list(status = "ok"), items, list(result_sha256 = digest::digest(file = f, algo = "sha256")))
  utils::write.table(data.frame(item = names(items), value = unlist(items, use.names = FALSE)), paste0(f, ".run.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
}

# A mirror study: copies of the study's code, SEALED.tsv and made-up design tables (every id of the mirror is development; one made-up id of each table is sealed).
mk_mirror <- function(ms, study) {
  dir.create(file.path(ms, "R"), recursive = TRUE, showWarnings = FALSE)
  files <- unique(c(ka4u_code_files("score"), ka4u_code_files("units")))
  stopifnot(all(file.copy(file.path(study, files), file.path(ms, files), overwrite = TRUE)))
  dir.create(file.path(ms, "isolation"), showWarnings = FALSE); invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation"), overwrite = TRUE))
  dir.create(file.path(ms, "design", "tables"), recursive = TRUE, showWarnings = FALSE)
  design <- function(f, idcol) writeLines(c(paste0(idcol, "\tsplit"), "syn_dev\tdevelopment", sprintf("syn_sealed_%s\tsealed", idcol)), file.path(ms, "design", "tables", f))
  design("populations.tsv", "population_id"); design("datasets.tsv", "dataset_id"); design("datasets_bias.tsv", "bias_dataset_id"); design("landscapes.tsv", "landscape_id")
  ms
}
# A fresh `Rscript --vanilla` process as the job runs it (no KN_STUDY: the script finds its study from its own path).
fresh <- function(ms, script, args = character(), env = character()) {
  o <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c("KN_STUDY=", "KN_OUT=", env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
