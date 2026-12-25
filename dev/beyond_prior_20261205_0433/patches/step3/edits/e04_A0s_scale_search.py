# Step 3, search control A0s (NOTE_P0.md section 7.2, choice P0-1; Tao
# 2026-12-06 04:03 (a)): the default model fitted from two starts of the
# scale search, `scale_search = c("single", "two_starts", "second_start")`.
# R only. Marks: `bp3-A0s:`.
SJ = "R/sparse-joint.R"
RD = "man/fit_sparse_joint.Rd"
FUNCTIONS = r'''# bp3-A0s: the second start of the scale search (dosage, curvature,
# residual); the first is the present one, the prior means (0.01 each).
sparse_joint_second_scale_start <- c(dosage = 0.1, curvature = 0.1, residual = 0.01)

# bp3-A0s: the search control. `arguments` are those of the call to
# fit_sparse_joint() (checked values; `counts` the prepared data). The model
# is fitted twice, each time with all candidate histories and rule B: from the
# present start of the scale search ("first") and from
# sparse_joint_second_scale_start ("second"). Kept: of the starts whose fit
# exists and has a finite posterior_objective V, the accepted ones
# (convergence 0) with the lower V; if neither is accepted, those with a
# healthy inner Hessian (diagnostics$optimisation$min_eigen at least the
# package's tolerance, 2e-3) with the lower V; else the lower V. Ties go to the
# first start. Both fits are kept, without their data, in `scale_search_fits`.
sparse_joint_two_starts <- function(arguments) {
  started <- proc.time()[["elapsed"]]
  eigen_tolerance <- sparse_joint_convergence_tolerance[["eigen"]]
  values <- c(first = "single", second = "second_start")
  runs <- lapply(values, function(value) {
    call <- arguments
    call$scale_search <- value
    begun <- proc.time()[["elapsed"]]
    fit <- tryCatch(withCallingHandlers(do.call(fit_sparse_joint, call),
                                        karst_convergence_warning = function(w) invokeRestart("muffleWarning")),
                    error = function(e) e)
    failed <- inherits(fit, "error")
    list(fit = if (failed) NULL else fit, error = if (failed) fit, seconds = proc.time()[["elapsed"]] - begun)
  })
  number <- function(run, read) {
    value <- if (is.null(run$fit)) NULL else read(run$fit)
    if (is.null(value) || !length(value)) NA_real_ else as.numeric(value)[[1L]]
  }
  value <- vapply(runs, number, numeric(1), read = function(f) f$diagnostics$posterior_objective)
  convergence <- vapply(runs, number, numeric(1), read = function(f) f$diagnostics$convergence)
  min_eigen <- vapply(runs, number, numeric(1), read = function(f) f$diagnostics$optimisation$min_eigen)
  history <- vapply(runs, number, numeric(1), read = function(f) f$diagnostics$history)
  usable <- vapply(runs, function(run) !is.null(run$fit), logical(1)) & is.finite(value)
  accepted <- usable & !is.na(convergence) & convergence == 0
  healthy <- usable & !is.na(min_eigen) & min_eigen >= eigen_tolerance
  if (!any(usable)) {
    failed <- Filter(Negate(is.null), lapply(runs, `[[`, "error"))
    if (length(failed)) stop(failed[[1L]])
    stop("Neither start of the scale search gave a fit with a finite posterior objective (scale_search).",
         call. = FALSE)
  }
  pool <- if (any(accepted)) accepted else if (any(healthy)) healthy else usable
  kept <- which(pool)[[which.min(value[pool])]]
  reason <- if (any(accepted)) {
    if (sum(accepted) == 2L) "both starts accepted (convergence 0): the lower posterior_objective" else
      sprintf("only the %s start accepted (convergence 0)", names(runs)[accepted])
  } else if (any(healthy)) {
    if (sum(healthy) == 2L) "neither start accepted; both with a healthy inner Hessian: the lower posterior_objective" else
      sprintf("neither start accepted; only the %s start with a healthy inner Hessian", names(runs)[healthy])
  } else "neither start accepted nor with a healthy inner Hessian: the lower posterior_objective"
  if (!all(usable)) reason <- paste0("the ", names(runs)[!usable], " start has no usable fit; ", reason)
  table <- data.frame(
    start = names(runs),
    dosage = c(0.01, sparse_joint_second_scale_start[["dosage"]]),
    curvature = c(0.01, sparse_joint_second_scale_start[["curvature"]]),
    residual = c(0.01, sparse_joint_second_scale_start[["residual"]]),
    status = ifelse(vapply(runs, function(run) is.null(run$fit), logical(1)), "failed", "ok"),
    message = vapply(runs, function(run) if (is.null(run$error)) NA_character_ else conditionMessage(run$error),
                     character(1)),
    convergence = as.integer(convergence), min_eigen = min_eigen, posterior_objective = value, history = history,
    accepted = accepted, healthy = healthy, seconds = vapply(runs, `[[`, numeric(1), "seconds"),
    kept = seq_along(runs) == kept, stringsAsFactors = FALSE)
  rownames(table) <- NULL
  fit <- runs[[kept]]$fit
  fit$settings$scale_search <- "two_starts"
  fit$diagnostics$scale_search <- table
  fit$diagnostics$scale_search_rule <- reason
  fit$scale_search_fits <- lapply(runs, function(run) {
    if (is.null(run$fit)) return(NULL)
    f <- run$fit
    f$data <- NULL
    f
  })
  fit$diagnostics$seconds <- proc.time()[["elapsed"]] - started
  sparse_joint_convergence_warning(fit$diagnostics$optimisation)
  fit
}

#' Fit the sparse joint count model
#'
#' Fits fitness'''
EDITS = [
(SJ, '''                               "coefficient_prior", "coefficient_df", "coefficient_scales", "driver_screen")
''', '''                               "coefficient_prior", "coefficient_df", "coefficient_scales", "driver_screen",
                               "scale_search")
'''),
(SJ, '''#' Fit the sparse joint count model
#'
#' Fits fitness''', FUNCTIONS),
# ---- sparse_joint_problem(): the start of the scale search ------------------------
(SJ, '''    scale_names <- c("dosage", "curvature", "interaction", "residual",
                     paste0("dosage_chr", seq_len(n_chr)), paste0("curvature_chr", seq_len(n_chr)))
  }
  map <- list(log_scale = factor(ifelse(free_scale, cumsum(free_scale), NA)))
''', '''    scale_names <- c("dosage", "curvature", "interaction", "residual",
                     paste0("dosage_chr", seq_len(n_chr)), paste0("curvature_chr", seq_len(n_chr)))
  }
  # bp3-A0s: `settings$scale_search` "second_start" (a fit of the search
  # control) starts the scale search at sparse_joint_second_scale_start in
  # place of the prior means. The model is unchanged; a rebuild uses the
  # stored scales, so the start does not enter it.
  if (identical(settings$scale_search, "second_start")) {
    parameters$log_scale[c(1L, 2L, 4L)] <- log(sparse_joint_second_scale_start)
  }
  map <- list(log_scale = factor(ifelse(free_scale, cumsum(free_scale), NA)))
'''),
# ---- fit_sparse_joint(): roxygen ----------------------------------------------------
(SJ, '''#'   fits along the path are kept in `driver_screen_path`. Not with
#'   `driver_chromosomes`, `driver_step` or `chromosome_effect = "gain_loss"`.
#'   Two time points only.
''', '''#'   fits along the path are kept in `driver_screen_path`. Not with
#'   `driver_chromosomes`, `driver_step` or `chromosome_effect = "gain_loss"`.
#'   Two time points only.
#' @param scale_search Study build only (beyond_prior step 3, the search
#'   control A0s). `"single"`, the default: one scale search from the prior
#'   means. `"two_starts"`: the fit from that start and the fit from
#'   (dosage 0.1, curvature 0.1, residual 0.01), each with all candidate
#'   histories; the accepted one with the lower objective is kept, else one
#'   with a healthy inner Hessian, else the lower objective
#'   (`diagnostics$scale_search`, `scale_search_fits`). `"second_start"`: the
#'   second fit alone. Only alone: not with `driver_chromosomes` or another
#'   study option. Two time points only.
'''),
# ---- fit_sparse_joint(): formals ----------------------------------------------------
(SJ, '''                             driver_screen = NULL) {
''', '''                             driver_screen = NULL,
                             scale_search = c("single", "two_starts", "second_start")) {
'''),
# ---- fit_sparse_joint(): checks (after every other option) -----------------------
(SJ, '''  if (length(bp_set)) {
    if (ncol(data$counts) != 2L || identical(getOption("karst.sparse_joint_template"), "series")) {
''', '''  # bp3-A0s: only alone (main session 2026-12-06, ruling Q1 (a)): not with
  # `driver_chromosomes` or another study option. Checked after every option.
  scale_search <- match.arg(scale_search)
  if (scale_search != "single") {
    if (length(bp_set) || !is.null(driver_chromosomes)) {
      stop(sprintf("`scale_search` (the search control) runs only alone: not with %s (study build).",
                   sparse_joint_bp_quote(c(if (!is.null(driver_chromosomes)) "driver_chromosomes", bp_set))),
           call. = FALSE)
    }
    bp_set <- c(bp_set, "scale_search")
  }
  if (length(bp_set)) {
    if (ncol(data$counts) != 2L || identical(getOption("karst.sparse_joint_template"), "series")) {
'''),
# ---- fit_sparse_joint(): the two starts, after the common guards ------------------
(SJ, '''  # The choice has been checked on two time points only (and the level is
''', '''  # bp3-A0s: each start is a full fit of this function (sparse_joint_two_starts()).
  if (scale_search == "two_starts") {
    arguments <- mget(names(formals(sys.function())), envir = environment())
    arguments$counts <- data
    return(sparse_joint_two_starts(arguments))
  }
  # The choice has been checked on two time points only (and the level is
'''),
# ---- fit_sparse_joint(): settings ---------------------------------------------------
(SJ, '''  if (coefficient_scales != "shared") settings$coefficient_scales <- coefficient_scales
''', '''  if (coefficient_scales != "shared") settings$coefficient_scales <- coefficient_scales
  # bp3-A0s ("second_start" here; sparse_joint_two_starts() writes "two_starts")
  if (scale_search != "single") settings$scale_search <- scale_search
'''),
# ---- Rd ---------------------------------------------------------------------------------
(RD, '''  driver_screen = NULL
)''', '''  driver_screen = NULL,
  scale_search = c("single", "two_starts", "second_start")
)'''),
(RD, '''\\code{driver_chromosomes}, \\code{driver_step} or
\\code{chromosome_effect = "gain_loss"}. Two time points only.}
}''', '''\\code{driver_chromosomes}, \\code{driver_step} or
\\code{chromosome_effect = "gain_loss"}. Two time points only.}

\\item{scale_search}{Study build only (beyond_prior step 3, the search control
A0s). \\code{"single"}, the default: one scale search from the prior means.
\\code{"two_starts"}: the fit from that start and the fit from (dosage 0.1,
curvature 0.1, residual 0.01), each with all candidate histories; the
accepted one with the lower objective is kept, else one with a healthy inner
Hessian, else the lower objective (\\code{diagnostics$scale_search},
\\code{scale_search_fits}). \\code{"second_start"}: the second fit alone. Only
alone. Two time points only.}
}'''),
]
