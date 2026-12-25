# kn_trj_plugins.R -- the plug-ins of line TRJ (PLAN_TRJ + PLAN_TRJ_AMENDMENT_1, step 2.2; design/DT_TRJ.md revision 1, sha256 058ab639...).
# This is the file KN_RUN2_PLUGINS names for every TRJ array (run by R/kn_trj_task.R). Package E's files are sourced, never edited.
#   fit:       karst      TRJ-C, TRJ-B-pairwise, TRJ-B-state_space, TRJ-B-default, TRJ-A-default
#              alfak-dev, alfak-main   TRJ-C, TRJ-B-default                                                  (N 4.2)
#   forecast:  karst, alfak-dev, alfak-main   package E's forecast plug-in with the TRJ variants                (N 4.4)
#              ref_neutral                    package E's reference plug-in with the TRJ variants
#              NOT here: ref_true_landscape (N 4.4). It needs the target-record function ktrj_target_record, which neither step 2.1 nor the
#              brief of step 2.2 holds; it is the next step's work (see log/TRJ_2_2.md).
#
# What a TRJ fit is (N 3.1, 4.2, 4.3). The fit plug-in cuts the data set's training view for its variant (ktrj_view of R/kn_trj_lib.R: case C
# sees columns 1 and 4 of dsB; every other variant sees the data set itself, the same object) and then calls package E's own function:
#   karst:        kn_e2_run_karst, extended the way kn_d2_extend_e2 (R/kn_d2_fit.R) extends it: ONE statement changes,
#                     if (ncol(counts) > 2L) args$series <- "anchored"   becomes   if (ncol(counts) > 2L) args$series <- trj_series
#                 and one formal is added (trj_series = "anchored"). Nothing else of package E's function changes: seeds, as_alfak and its
#                 arguments, the map on R_d, a fit without a map, a map outside R_d as a defect. The statement must be found exactly once by
#                 identical(); else sourcing this file stops as a defect (the call of package E has changed shape and this file must be looked at).
#                 Package E's function writes the literal "anchored" into extra$series (two places). The plug-in keeps it as
#                 extra$series_e2_literal and sets extra$series to the series used (NA with two columns).
#   alfak-dev, alfak-main:   kn_e2_run_alfak(method, input, ctx), unchanged.
# predict() is package E's (kn_e2_predict_karst, kn_e2_predict_alfak). The runner calls it with the node labels of the row's node file, so every TRJ
# fit has prediction_on = "nodes".
# Seeds: the runner seeds a row from its `seed_key` column (R/kn_trj_task.R, as R/kn_run2_task.R). TRJ-B-default and TRJ-A-default rows carry package
# E's key `fit|<data set>|<method>|default`, so the refit is the stored fit (N 4.3, 10); the three new variants carry their own key.
# Libraries: as package E's arrays (the karst 1.1.4 rc library; alfak-dev the image's alfakR f93b2d2; alfak-main the 4ad82b0 library first; the forecast
# engine is the image's alfakR for every method). The plug-in reads no data set, population or fit itself; the runner passes them.

.ktrj_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.ktrj_r, "kn_run2_truth_lib.R"))     # copied one-step neighbour and scoring-node helpers (definitions only)
source(file.path(.ktrj_r, "kn_e2_lib.R"))
source(file.path(.ktrj_r, "kn_e2_fit.R"))
source(file.path(.ktrj_r, "kn_e2_forecast.R"))
if (!exists("KTRJ", inherits = FALSE)) source(file.path(.ktrj_r, "kn_trj_lib.R"))
# The simulator code and library: needed by the reference plug-in only (as R/kn_e2_plugins.R loads them), while this file is sourced, before the
# runner's second guard installation (rule 1).
if (Sys.getenv("KN_RUN2_KIND") == "forecast" && Sys.getenv("KN_RUN2_METHOD") == "ref_neutral" || Sys.getenv("KN_E2_LOAD_SIM") == "1") kn_e2_load_sim()

# ---- the one-statement extension of package E's KARST fit function (N 4.2; F14) ---------------------------------------------------

KTRJP <- list(
  from = quote(if (ncol(counts) > 2L) args$series <- "anchored"),
  to = quote(if (ncol(counts) > 2L) args$series <- trj_series),
  # the series each karst variant uses (N 2.2). TRJ-C has two columns: the series is not used, "anchored" is the formal's default.
  series = c(`TRJ-C` = "anchored", `TRJ-B-pairwise` = "pairwise", `TRJ-B-state_space` = "state_space", `TRJ-B-default` = "anchored", `TRJ-A-default` = "anchored"),
  variants_alfak = c("TRJ-C", "TRJ-B-default"),
  code_files = c("R/kn_trj_lib.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R", "R/kn_run2_truth_lib.R"),
  fc_code_files = c("R/kn_trj_lib.R", "R/kn_e2_lib.R", "R/kn_e2_forecast.R", "R/kn_run2_truth_lib.R",
                    "landscape/code/sim/sim_api.R", "landscape/code/sim/landscape/kn_landscape.R", "landscape/code/sim/landscape/landscape.R")
)

# `f`: package E's KARST fit function. Returns a function (input, ctx, trj_series = "anchored") in the environment of `f`.
ktrj_extend_e2 <- function(f = kn_e2_run_karst) {
  b <- body(f)
  hit <- if (is.call(b) && identical(b[[1L]], as.name("{"))) which(vapply(as.list(b), function(s) identical(s, KTRJP$from), NA)) else integer(0)
  if (length(hit) != 1L || !identical(names(formals(f)), c("input", "ctx"))) {
    kn_e2_defect("package E's KARST fit function (kn_e2_run_karst, R/kn_e2_fit.R) does not hold the statement `if (ncol(counts) > 2L) args$series <- \"anchored\"` exactly once: the TRJ plug-in cannot extend it (look at R/kn_trj_plugins.R)")
  }
  b[[hit]] <- KTRJP$to
  attributes(b) <- NULL                               # source references of package E's file do not describe the changed body
  g <- f
  formals(g) <- c(formals(f), alist(trj_series = "anchored"))
  body(g) <- b
  g
}
ktrj_e2_karst <- ktrj_extend_e2()

# ---- the fit plug-ins -------------------------------------------------------------------------------------------------------------

# The training view of a fit row (N 3.1). Case C (variant TRJ-C): columns 1 and 4 of the base data set (dsB), by ktrj_view. Every other variant: the
# data set itself, the same object, untouched; the row's `cols` must then name every column of the data set (a defect otherwise).
ktrj_fit_train <- function(train, variant, cols_text) {
  cols <- as.integer(strsplit(as.character(cols_text), ",", fixed = TRUE)[[1L]])
  n <- ncol(as.matrix(train$counts))
  if (variant == "TRJ-C") {
    if (!identical(cols, KTRJ$cases$C$cols)) kn_e2_defect(sprintf("TRJ-C must see columns %s; the row says %s", paste(KTRJ$cases$C$cols, collapse = ","), cols_text))
    return(ktrj_view(train, cols))
  }
  if (!identical(cols, seq_len(n))) kn_e2_defect(sprintf("variant %s sees the data set as it is (%d columns); the row says columns %s", variant, n, cols_text))
  train
}

# karst: the view, then package E's function with the variant's series; the series is recorded as used.
ktrj_run_karst <- function(input, ctx) {
  row <- input$row; variant <- row$variant
  if (!(variant %in% names(KTRJP$series))) kn_e2_defect(paste("karst has no TRJ fit variant", variant))
  series <- unname(KTRJP$series[[variant]])
  if (!is.na(row$series) && nzchar(row$series) && !identical(as.character(row$series), series))
    kn_e2_defect(sprintf("the row's series (%s) is not the variant's (%s)", row$series, series))
  input$train <- ktrj_fit_train(input$train, variant, row$cols)
  n_col <- ncol(as.matrix(input$train$counts))
  res <- ktrj_e2_karst(input, ctx, trj_series = series)
  res$extra$series_e2_literal <- res$extra$series
  res$extra$series <- if (n_col > 2L) series else NA_character_
  res$extra$trj <- list(variant = variant, trj_case = row$trj_case, cols = as.character(row$cols), n_columns = n_col,
                        days = input$train$days, note_sha256 = KTRJ$note_sha256)
  res
}

# alfak-dev, alfak-main: the view, then package E's function unchanged.
ktrj_run_alfak <- function(method, input, ctx) {
  row <- input$row; variant <- row$variant
  if (!(variant %in% KTRJP$variants_alfak)) kn_e2_defect(paste(method, "has no TRJ fit variant", variant))
  input$train <- ktrj_fit_train(input$train, variant, row$cols)
  res <- kn_e2_run_alfak(method, input, ctx)
  res$extra$trj <- list(variant = variant, trj_case = row$trj_case, cols = as.character(row$cols), n_columns = ncol(as.matrix(input$train$counts)),
                        days = input$train$days, note_sha256 = KTRJ$note_sha256)
  res
}

ktrj_fit_plugin <- function(method) {
  stopifnot(method %in% KR2$fit_methods)
  list(
    name = method, kind = "fit", needs_truth = FALSE,
    variants = if (method == "karst") KTRJ$fit_variants else KTRJP$variants_alfak,
    packages = switch(method, karst = "karst", `alfak-dev` = "alfakR", `alfak-main` = c("alfakR", "fields")),
    code_files = KTRJP$code_files,
    run = function(input, ctx) if (method == "karst") ktrj_run_karst(input, ctx) else ktrj_run_alfak(method, input, ctx),
    predict = function(state, karyotypes) if (state$method == "karst") kn_e2_predict_karst(state, karyotypes) else kn_e2_predict_alfak(state, karyotypes)
  )
}

# ---- the forecast plug-ins (N 4.4): package E's own, with the TRJ variants. The engine call, the replicate seeds and the reference code are package E's.
# The runner (R/kn_trj_task.R) gives `input$horizons` from the row's `horizons` column; kn_e2_engine takes any list of horizons.

ktrj_forecast_plugin <- function(method) {
  p <- if (method %in% KR2$fit_methods) kn_e2_forecast_fit_plugin(method) else kn_e2_forecast_ref_plugin(method)
  # N 2.2: TRJ-BC is the references' own. N 4.4: TRJ-B-pairwise and TRJ-B-state_space are karst's only (no alfak fit of that name exists; fix round, audit 2.6 finding 18)
  p$variants <- if (method %in% KR2$references) c("TRJ-A", "TRJ-BC", "TRJ-A-repro") else if (method == "karst") setdiff(KTRJ$fc_variants, "TRJ-BC")
                else setdiff(KTRJ$fc_variants, c("TRJ-BC", "TRJ-B-pairwise", "TRJ-B-state_space"))
  p$code_files <- unique(c(p$code_files, KTRJP$fc_code_files))
  p
}

for (m in KR2$fit_methods) kn_run2_register(ktrj_fit_plugin(m))
for (m in KR2$fit_methods) kn_run2_register(ktrj_forecast_plugin(m))
kn_run2_register(ktrj_forecast_plugin("ref_neutral"))
