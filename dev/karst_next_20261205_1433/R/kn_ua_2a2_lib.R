# kn_ua_2a2_lib.R -- shared setup of line UA, stage 2A-2 part A (design/D_UA_STAGE2A2_r4.md, sha256 edfcea71; where silent design/D_UA_STAGE2A_r3.md, sha256 df586068): constants, the arms and
# their engines, the read root (2A-1, read only) and the write root, file names, hash checks of the sourced files, the gate of the 20-run part, and the distances with a seeded Wasserstein call
# (10.3). A new file. It defines functions and constants only; a script sources it after R/kn_boot_guard.R, digest, R/kn_ua_s1_io.R and R/kn_ua_s2a_lib.R.

KUA22 <- list(
  version = "UA stage 2A-2 part A Ver1 (design/D_UA_STAGE2A2_r4.md edfcea71)",
  spec_file = "design/D_UA_STAGE2A2_r4.md",
  spec_sha256 = "edfcea7171908a16e24ef3010d746346c8791f04159bf7920734b281d51ec196",
  # the frozen code list of stage 2A-1 (52 files): every sourced file of an earlier stage must have the sha256 it names
  pinned_list = "results_local/ua/code/code_set_ua_s2a_AB_Ver2.txt",
  pinned_list_sha256 = "33717793d6b85366e7f956872f4ce1e1bea2d2110ecb6907f384fafbdc3ec273",
  label_re = "^ua_s2a2_[0-9]{8}$",
  read_label = "ua_s2a_20261225",
  format_fc = "ua_s2a2_fc_v1", format_bundle = "ua_s2a2_bundle_v1",
  w1_key = "UA|w1|",
  rng_kind = c("Mersenne-Twister", "Inversion", "Rejection"),
  quantities = c("true", "all", "own", "still", "true_own", "score"),
  # the two branches and their base (spec 1): branch 1 = the map is the nodes of R_d, branch 2 = all nodes of the bundle
  bases = c("K0m", "F1b-m"),
  branch_of = c(K0m = 1L, `F1b-m` = 2L),
  # ua_fit of a row: "true" = the stored true-rate bundle of 2A-1; the others are the three fits at the default rate (spec 9)
  fits = c("true", "default", "balance_free", "initial_free"),
  fit_args = list(default = list(), balance_free = list(balance_level = "free"), initial_free = list(initial_state = "free")),
  n_seeds = c(abm5 = 5L, det = 5L, abm20 = 20L, abm50 = 50L),
  engines_runs20 = c("abm20", "abm50"),
  gate_runs20 = "log/gate_ua_s2a2_runs20.txt",
  references = c("K0", "N", "T")
)

# ---- arms ----------------------------------------------------------------------------------------------------------------------------------

# Every arm of spec 1, with what it does to the base: shrink setting (NA: none), draw set (NA: none) and number of draws. `true_engines`: the engines a new record is made on with the stored
# true-rate bundle. The references K0, N, T are new records on 20 and 50 runs only (their 5-run and propagator records are stored).
kua22_arms <- local({
  one <- function(arm, base, shrink, draws, n_draw, engines) data.frame(arm = arm, base = base, shrink = shrink, draws = draws, n_draw = n_draw, true_engines = paste(engines, collapse = ","),
                                                                        stringsAsFactors = FALSE)
  rows <- list()
  for (b in c("K0m", "F1b-m")) {
    add <- function(suffix, shrink, draws, n_draw, engines) rows[[length(rows) + 1L]] <<- one(paste0(b, suffix), b, shrink, draws, n_draw, engines)
    add("", NA_character_, NA_character_, 0L, c("abm5", "det", "abm20", "abm50"))          # abm5 and det: the remake of spec 10.6 (b)
    add("-z", "z", NA_character_, 0L, c("abm5", "det", "abm20", "abm50"))
    for (s in c("c1", "c4", "sm", "tier")) add(paste0("-z.", s), s, NA_character_, 0L, "det")
    add("-p", NA_character_, "model", 20L, c("det", "abm20"))
    add("-zp", "z", "model", 20L, c("det", "abm20"))
    add("-p.cal", NA_character_, "cal", 20L, "det")
    add("-p50", NA_character_, "model", 50L, c("det", "abm50"))
    add("-zp50", "z", "model", 50L, c("det", "abm50"))
  }
  for (a in c("K0", "N", "T")) rows[[length(rows) + 1L]] <- one(a, a, NA_character_, NA_character_, 0L, c("abm20", "abm50"))
  do.call(rbind, rows)
})

kua22_arm <- function(arm) {
  i <- if (length(arm) == 1L) match(arm, kua22_arms$arm) else NA_integer_
  if (is.na(i)) kua2_defect(paste("unknown arm:", paste(arm, collapse = ",")))
  x <- as.list(kua22_arms[i, ])
  x$branch <- unname(KUA22$branch_of[x$base])                 # NA for a reference
  x$reference <- x$arm %in% KUA22$references
  x
}

# The engines of an arm for one fit. At the default rate (spec 9): the two bases and their shrunk form on 5 runs and the propagator, the draws on the propagator, K0 and N on the propagator
# ("if C holds draws, F-d is read on the propagator, all sides alike"; their 5-run records are stored). initial_state = "free" has no forecast.
kua22_engines_of <- function(arm, fit) {
  a <- kua22_arm(arm)
  if (!(length(fit) == 1L && fit %in% KUA22$fits)) kua2_defect(paste("unknown ua_fit:", fit))
  if (fit == "true") return(strsplit(a$true_engines, ",", fixed = TRUE)[[1L]])
  if (fit == "initial_free") return(character(0))
  if (a$reference) return(if (fit == "default" && a$arm %in% c("K0", "N")) "det" else character(0))
  if (identical(a$shrink, "z") && is.na(a$draws)) return(c("abm5", "det"))
  if (is.na(a$shrink) && is.na(a$draws)) return(c("abm5", "det"))
  if (identical(a$draws, "model") && a$n_draw == 20L) return("det")
  character(0)
}
kua22_check_arm <- function(arm, engine, fit = "true") {
  if (!(length(engine) == 1L && engine %in% kua22_engines_of(arm, fit))) kua2_defect(sprintf("arm %s is not run on engine %s with ua_fit %s", arm, engine, fit))
  invisible(TRUE)
}
# The stored record of 2A-1 that a row of a base arm on abm5 or det remakes (spec 10.6 b).
kua22_is_remake <- function(arm, engine, fit) fit == "true" && arm %in% KUA22$bases && engine %in% c("abm5", "det")

# The gate of the 20-run part and of 50 runs: not released unless the file's first line starts with PASS.
kua22_runs20_ok <- function(study) {
  f <- file.path(study, KUA22$gate_runs20)
  if (!file.exists(f)) return(FALSE)
  l <- readLines(f, n = 1L, warn = FALSE)
  length(l) == 1L && startsWith(l, "PASS")
}
kua22_runs20_gate <- function(study, engine) {
  if (engine %in% KUA22$engines_runs20 && !kua22_runs20_ok(study)) kua2_defect(sprintf("refused: %s is not released (%s is absent or does not start with PASS)", engine, KUA22$gate_runs20))
  invisible(TRUE)
}

# ---- the hashes of the sourced files --------------------------------------------------------------------------------------------------------

# Every file of an earlier stage that a mode sources (and the DET source, for the forecasts).
kua22_deps <- function(mode) {
  extra <- switch(mode,
                  fc = c("R/kn_ua_f1c.R", "R/kn_ua_det.R", "R/kn_ua_propagate_Ver2.R", "src/kn_ua_det.cpp"),
                  fit = c("R/kn_ua_fit.R"),
                  kua2_defect(paste("unknown mode:", mode)))
  unique(c(kua2_deps(mode), extra))
}
# Each listed in the pinned code list of 2A-1 with the same sha256, and both specs as frozen. Returns the files.
kua22_check_sources <- function(study, files) {
  kus_check_gap(study, unique(c(KUA2_FIRST, "R/kn_ua_s2a_lib.R", files)), KUA22$pinned_list, KUA22$pinned_list_sha256)
  for (s in list(c(KUA22$spec_file, KUA22$spec_sha256), c(KUA2$spec_file, KUA2$spec_sha256)))
    if (!identical(digest::digest(file = file.path(study, s[1L]), algo = "sha256"), s[2L])) kua2_defect(paste("a spec differs from its frozen sha256:", s[1L]))
  invisible(files)
}
kua22_source <- function(study, mode) {
  files <- kua22_deps(mode)
  kua22_check_sources(study, files)
  for (f in files[endsWith(files, ".R")]) source(file.path(study, f))
  invisible(files)
}

# ---- the guard ------------------------------------------------------------------------------------------------------------------------------

# As kua2_guard_on() of 2A-1; the split guard is started before any table or stored record is read.
kua22_guard_on <- function(study) {
  kl2g_guard(study)
  kn_split_guard_start()
  kus_guard_on()
}

# ---- the two roots ---------------------------------------------------------------------------------------------------------------------------

# The only write root: <study>/results_hpc/ua/ua_s2a2_<date>.
kua22_out_root <- function(study, root) {
  root <- sub("/+$", "", root)
  if (!nzchar(root) || !identical(dirname(root), file.path(study, "results_hpc", "ua")) || !grepl(KUA22$label_re, basename(root)))
    kua2_defect(sprintf("refused: the write root must be <study>/results_hpc/ua/ua_s2a2_<date>, not '%s'", root))
  link <- Sys.readlink(root)
  if (!is.na(link) && nzchar(link)) kua2_defect(sprintf("refused: the write root is a symbolic link: %s", root))
  root
}
# The only read root of 2A-1: <study>/results_hpc/ua/ua_s2a_20261225. Nothing is written below it (kua2_assert_out() refuses every path outside the write root).
kua22_in_root <- function(study, root) {
  root <- sub("/+$", "", root)
  if (!identical(root, file.path(study, "results_hpc", "ua", KUA22$read_label)))
    kua2_defect(sprintf("refused: the read root must be <study>/results_hpc/ua/%s, not '%s'", KUA22$read_label, root))
  root
}

# ---- file names ----------------------------------------------------------------------------------------------------------------------------

kua22_fc_row_id <- function(dataset_id, arm, engine, fit = "true")
  paste(c(dataset_id, "fc", "ua", arm, engine, if (fit != "true") fit), collapse = "__")
# <root>/{forecasts|det}/<arm>/<rate>/ for the true rate; {forecasts|det}_default/<ua_fit>/<arm>/<rate>/ at the default rate.
kua22_fc_file <- function(root, arm, engine, rate_id, dataset_id, fit = "true") {
  dir <- if (engine == "det") "det" else "forecasts"
  sub <- if (fit == "true") file.path(dir, arm) else file.path(paste0(dir, "_default"), fit, arm)
  file.path(root, sub, rate_id, paste0(kua22_fc_row_id(dataset_id, arm, engine, fit), ".rds"))
}
kua22_bundle_row_id <- function(dataset_id, fit) paste(dataset_id, "ua", "bundle", fit, sep = "__")
# The bundle of the true rate is the stored one of 2A-1 (read root); a bundle at the default rate is made by this stage (write root).
kua22_bundle_file <- function(in_root, out_root, fit, rate_id, dataset_id) {
  if (fit == "true") return(kua2_bundle_file(in_root, rate_id, dataset_id))
  file.path(out_root, "maps_default", fit, rate_id, paste0(dataset_id, "__ua__bundle.rds"))
}
kua22_draws_file <- function(in_root, out_root, fit, rate_id, dataset_id) {
  if (fit == "true") return(kua2_draws_file(in_root, rate_id, dataset_id))
  file.path(out_root, "draws_default", fit, rate_id, paste0(dataset_id, "__ua__draws.rds"))
}
kua22_fit_file <- function(out_root, fit, rate_id, dataset_id) file.path(out_root, "fits_default", fit, rate_id, paste0(dataset_id, "__ua__fit.rds"))

# ---- distances with a seeded Wasserstein call (10.3) ----------------------------------------------------------------------------------------

# The key of one call: UA|w1|<dataset_id>|<h>|<arm>|<engine>|<quantity>; for `true` the arm and the engine are "-".
kua22_w1_key <- function(dataset_id, h, arm, engine, quantity) {
  if (!(length(quantity) == 1L && quantity %in% KUA22$quantities)) kua2_defect(paste("unknown distance:", quantity))
  if (quantity == "true") { arm <- "-"; engine <- "-" }
  paste0(KUA22$w1_key, paste(dataset_id, h, arm, engine, quantity, sep = "|"))
}
# fm_w1(cn, observed, forecast) with fixed generator kinds and the seed of `key`; the generator kinds and state are put back afterwards.
kua22_w1_seeded <- function(cn, observed, forecast, key, w1 = fm_w1) {
  kind0 <- RNGkind()
  state0 <- if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) get(".Random.seed", envir = globalenv())
  on.exit({
    suppressWarnings(RNGkind(kind0[[1L]], kind0[[2L]], kind0[[3L]]))
    if (!is.null(state0)) assign(".Random.seed", state0, envir = globalenv())
    else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv())
  }, add = TRUE)
  RNGkind(KUA22$rng_kind[[1L]], KUA22$rng_kind[[2L]], KUA22$rng_kind[[3L]])
  set.seed(kn_run2_seed(key))
  w1(cn, observed, forecast)
}
# The distances of one data set, day, arm and engine: true = W1(p, x_all), all = W1(x_all, q), own = W1(x0, q), still = W1(x_all, x0), true_own = W1(p, x0), score = W1(p, q), with the argument
# order of fm_unit_measures (truth first). x_all: shares of all starting cells; x0: the cells the forecast begins with; q: the forecast; p: the true population (each a named vector, any scale).
# The karyotypes are the union of the four vectors in radix order. If the start holds all starting cells, `own` is copied from `all`, `true_own` from `true`, and `still` is 0.
kua22_distances <- function(dataset_id, h, arm, engine, x_all, x0, q, p, w1 = fm_w1) {
  pos <- function(v) if (is.null(v)) NULL else v[v > 0]
  x_all <- pos(x_all); x0 <- pos(x0); q <- pos(q); p <- pos(p)
  if (!length(x_all)) kua2_defect("no starting cells")
  ks <- sort(unique(c(names(x_all), names(x0), names(q), names(p))), method = "radix")
  cn <- fm_cn(ks)
  d <- function(a, b, quantity) {
    if (is.null(a) || is.null(b) || !length(a) || !length(b)) return(NA_real_)
    kua22_w1_seeded(cn, fm_on(a, ks), fm_on(b, ks), kua22_w1_key(dataset_id, h, arm, engine, quantity), w1)
  }
  full <- !is.null(x0) && length(x0) > 0 && all(names(x_all) %in% names(x0))
  tru <- d(p, x_all, "true"); al <- d(x_all, q, "all")
  c(true = tru, all = al,
    own = if (full) al else d(x0, q, "own"),
    still = if (full) 0 else d(x_all, x0, "still"),
    true_own = if (full) tru else d(p, x0, "true_own"),
    score = d(p, q, "score"))
}
