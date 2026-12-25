# Step 3, form K0c (NOTE_P0.md section 5): greedy screening for chromosomes
# to move to the wide-scale group of `driver_chromosomes`, `driver_screen =
# NULL` or `list(threshold, candidates = 3L, max = 3L, keep_path = FALSE)`.
# R only. Marks: `bp3-K0c:`.
SJ = "R/sparse-joint.R"
RD = "man/fit_sparse_joint.Rd"
FUNCTIONS = r'''# bp3-K0c: `driver_screen` checked and in a fixed form: a list with
# `threshold` (one number, Inf allowed; required), `candidates` (chromosomes
# fitted per stage, default 3), `max` (largest number of chromosomes moved,
# default 3) and `keep_path` (default FALSE). A checked list passes unchanged.
sparse_joint_validate_driver_screen <- function(screen, n_chr) {
  parts <- c("threshold", "candidates", "max", "keep_path")
  given <- names(screen)
  if (!is.list(screen) || !length(screen) || is.null(given) || any(!nzchar(given)) || anyDuplicated(given) ||
      !all(given %in% parts) || is.null(screen$threshold)) {
    stop("`driver_screen` must be NULL or a list with `threshold` and optionally `candidates`, `max` and ",
         "`keep_path`.", call. = FALSE)
  }
  threshold <- screen$threshold
  if (!is.numeric(threshold) || length(threshold) != 1L || is.na(threshold)) {
    stop("`driver_screen$threshold` must be one number (Inf allowed).", call. = FALSE)
  }
  whole <- function(x, name) {
    if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x != round(x) || x < 1 || x > n_chr) {
      stop(sprintf("`driver_screen$%s` must be a whole number between 1 and %d.", name, n_chr), call. = FALSE)
    }
    as.integer(x)
  }
  candidates <- whole(if (is.null(screen$candidates)) 3L else screen$candidates, "candidates")
  max_moves <- whole(if (is.null(screen$max)) 3L else screen$max, "max")
  keep_path <- if (is.null(screen$keep_path)) FALSE else screen$keep_path
  if (!is.logical(keep_path) || length(keep_path) != 1L || is.na(keep_path)) {
    stop("`driver_screen$keep_path` must be TRUE or FALSE.", call. = FALSE)
  }
  list(threshold = as.numeric(threshold), candidates = candidates, max = max_moves, keep_path = keep_path)
}

# bp3-K0c: the screen. `arguments` are those of the call to fit_sparse_joint()
# (with the checked values and `counts` the prepared data), `screen` the
# checked `driver_screen`. F(S) is the full fit with `driver_chromosomes` = S
# (S empty: the default fit): all candidate histories, rule B, scales
# refitted. V(S) is its `posterior_objective`. Every objective with S not
# empty carries the constant C = (log 0.01)^2 / (2 * 1.5^2) (the fixed scale
# of group 3 at log 1 under the prior N(log 0.01, 1.5^2)), so the gain of
# adding chromosome k to S is G(S, k) = V(S) - V(S + k) + C [S empty].
# Stage s = 1, ..., `max`, from S = {}:
#   1. candidates: the `candidates` chromosomes outside S with the largest
#      absolute dosage coefficient of F(S) (ties: the lower chromosome);
#   2. F(S + k) for each; a candidate is eligible if its fit did not fail and
#      its fit's inner Hessian is healthy (diagnostics$optimisation$min_eigen
#      at least the package's tolerance, 2e-3) and G is finite;
#   3. k* is the eligible candidate with the largest G (ties: the earlier
#      candidate). If G(S, k*) > threshold, S <- S + k*, next stage;
#      otherwise stop.
# The fit returned is F(S) at the stop. With `keep_path` every stage is run,
# each from the best eligible candidate of the stage before whatever the
# threshold (S_s = S_{s-1} + k*_s); a stage without an eligible candidate ends
# the path; the fit returned is F(S_{s-1}) for the first stage s with
# g_s <= threshold or with no eligible candidate, and F(S_max) if every g_s
# exceeds it; F(S_0), ..., F(S_max) are kept, without their data, in
# `driver_screen_path` (NULL where a stage was not reached).
sparse_joint_driver_screen <- function(arguments, screen) {
  started <- proc.time()[["elapsed"]]
  arguments$driver_screen <- NULL
  eigen_tolerance <- sparse_joint_convergence_tolerance[["eigen"]]
  constant <- log(0.01)^2 / (2 * 1.5^2)
  n_chr <- ncol(parse_karyotypes(rownames(arguments$counts$counts)[1L]))
  label <- function(chromosomes) paste(sort(chromosomes), collapse = ",")
  # One full fit with `driver_chromosomes` = `chromosomes`; its convergence
  # warning is muffled (the fit returned is warned about at the end), an error
  # is kept as the result.
  fit_with <- function(chromosomes) {
    call <- arguments
    call["driver_chromosomes"] <- list(if (length(chromosomes)) sort(as.integer(chromosomes)))
    begun <- proc.time()[["elapsed"]]
    fit <- tryCatch(withCallingHandlers(do.call(fit_sparse_joint, call),
                                        karst_convergence_warning = function(w) invokeRestart("muffleWarning")),
                    error = function(e) e)
    failed <- inherits(fit, "error")
    list(fit = if (failed) NULL else fit, error = if (failed) fit, seconds = proc.time()[["elapsed"]] - begun)
  }
  value_of <- function(fit) {
    if (is.null(fit) || is.null(fit$diagnostics$posterior_objective)) NA_real_ else
      as.numeric(fit$diagnostics$posterior_objective)
  }
  first <- fit_with(integer(0))
  if (is.null(first$fit)) stop(first$error)
  path_fits <- stats::setNames(vector("list", screen$max + 1L), paste0("S", 0:screen$max))
  path_fits[[1L]] <- first$fit
  path <- data.frame(stage = 0:screen$max, chromosomes = NA_character_, added = NA_integer_, gain = NA_real_,
                     reached = c(TRUE, rep(FALSE, screen$max)), seconds = c(first$seconds, rep(NA_real_, screen$max)),
                     stringsAsFactors = FALSE)
  path$chromosomes[[1L]] <- ""
  chosen_set <- integer(0)
  current <- first$fit
  returned <- NA_integer_
  stages <- list()
  for (s in seq_len(screen$max)) {
    outside <- setdiff(seq_len(n_chr), chosen_set)
    if (!length(outside)) break
    dosage <- abs(as.numeric(current$trend$coefficients)[1L + outside])
    candidates <- outside[order(-dosage, outside)][seq_len(min(screen$candidates, length(outside)))]
    value_current <- value_of(current)
    rows <- lapply(candidates, function(k) {
      result <- fit_with(c(chosen_set, k))
      fit <- result$fit
      value <- value_of(fit)
      min_eigen <- if (is.null(fit) || is.null(fit$diagnostics$optimisation$min_eigen)) NA_real_ else
        as.numeric(fit$diagnostics$optimisation$min_eigen)
      gain <- value_current - value + constant * (length(chosen_set) == 0L)
      list(fit = fit, seconds = result$seconds, row = data.frame(
        stage = s, S_before = label(chosen_set), chromosome = k,
        abs_dosage = abs(as.numeric(current$trend$coefficients)[[1L + k]]),
        status = if (is.null(fit)) "failed" else "ok",
        message = if (is.null(fit)) conditionMessage(result$error) else NA_character_,
        convergence = if (is.null(fit)) NA_integer_ else as.integer(fit$diagnostics$convergence),
        min_eigen = min_eigen, V = value, G = gain,
        eligible = !is.null(fit) && isTRUE(min_eigen >= eigen_tolerance) && is.finite(gain),
        chosen = FALSE, seconds = result$seconds, stringsAsFactors = FALSE))
    })
    table <- do.call(rbind, lapply(rows, `[[`, "row"))
    if (!any(table$eligible)) {
      stages[[s]] <- table
      if (is.na(returned)) returned <- s - 1L
      break
    }
    best <- which(table$eligible)[[which.max(table$G[table$eligible])]]
    table$chosen[[best]] <- TRUE
    stages[[s]] <- table
    gain <- table$G[[best]]
    path$chromosomes[[s + 1L]] <- label(c(chosen_set, table$chromosome[[best]]))
    path$added[[s + 1L]] <- table$chromosome[[best]]
    path$gain[[s + 1L]] <- gain
    if (is.na(returned) && !(gain > screen$threshold)) returned <- s - 1L
    # Without `keep_path` the screen stops at the first stage that moves nothing.
    if (!screen$keep_path && !is.na(returned)) break
    path$reached[[s + 1L]] <- TRUE
    path$seconds[[s + 1L]] <- rows[[best]]$seconds
    chosen_set <- c(chosen_set, table$chromosome[[best]])
    current <- rows[[best]]$fit
    path_fits[[s + 1L]] <- current
  }
  if (is.na(returned)) returned <- sum(path$reached) - 1L
  fit <- path_fits[[returned + 1L]]
  stage_table <- if (length(stages)) do.call(rbind, stages) else NULL
  if (!is.null(stage_table)) {
    rownames(stage_table) <- NULL
    # Moved at the threshold: the chosen candidates of the stages up to the one returned.
    stage_table$moved <- stage_table$chosen & stage_table$stage <= returned
  }
  fit$settings$driver_screen <- screen
  fit$diagnostics$driver_screen <- list(
    threshold = screen$threshold, candidates = screen$candidates, max = screen$max, keep_path = screen$keep_path,
    constant = constant, V0 = value_of(first$fit), stages = stage_table, path = path,
    returned_stage = returned, returned_chromosomes = sort(as.integer(fit$settings$driver_chromosomes)))
  if (screen$keep_path) {
    fit$driver_screen_path <- lapply(path_fits, function(f) {
      if (is.null(f)) return(NULL)
      f$data <- NULL
      f
    })
  }
  fit$diagnostics$seconds <- proc.time()[["elapsed"]] - started
  sparse_joint_convergence_warning(fit$diagnostics$optimisation)
  fit
}

#' Fit the sparse joint count model
#'
#' Fits fitness'''
EDITS = [
(SJ, '''                               "coefficient_prior", "coefficient_df", "coefficient_scales")
''', '''                               "coefficient_prior", "coefficient_df", "coefficient_scales", "driver_screen")
'''),
(SJ, '''#' Fit the sparse joint count model
#'
#' Fits fitness''', FUNCTIONS),
# ---- fit_sparse_joint(): roxygen ----------------------------------------------------
(SJ, '''#'   "separate"`, `driver_step` or `chromosome_effect = "gain_loss"`. Two time
#'   points only.
''', '''#'   "separate"`, `driver_step` or `chromosome_effect = "gain_loss"`. Two time
#'   points only.
#' @param driver_screen Study build only (beyond_prior step 3, form K0c).
#'   `NULL`, the default, or a list `threshold` (required; `Inf` allowed),
#'   `candidates` (3), `max` (3), `keep_path` (FALSE). Chromosomes are moved
#'   one at a time to the wide-scale group of `driver_chromosomes` while that
#'   lowers the objective by more than `threshold` (stages of `candidates`
#'   full fits each, the candidates being the chromosomes with the largest
#'   absolute dosage coefficient; a candidate fit with a near-singular inner
#'   Hessian is not eligible). The fit returned is the last one kept, with
#'   `diagnostics$driver_screen`; with `keep_path` every stage is run and the
#'   fits along the path are kept in `driver_screen_path`. Not with
#'   `driver_chromosomes`, `driver_step` or `chromosome_effect = "gain_loss"`.
#'   Two time points only.
'''),
# ---- fit_sparse_joint(): formals ----------------------------------------------------
(SJ, '''                             coefficient_scales = c("shared", "chromosome")) {
''', '''                             coefficient_scales = c("shared", "chromosome"),
                             driver_screen = NULL) {
'''),
# ---- fit_sparse_joint(): checks -----------------------------------------------------
(SJ, '''    if (!is.null(driver_step) || chromosome_effect != "dosage_curvature") {
      stop("`coefficient_scales = \\"chromosome\\"` cannot be combined with `driver_step` or ",
           "`chromosome_effect = \\"gain_loss\\"` (study build: not designed).", call. = FALSE)
    }
  }
''', '''    if (!is.null(driver_step) || chromosome_effect != "dosage_curvature") {
      stop("`coefficient_scales = \\"chromosome\\"` cannot be combined with `driver_step` or ",
           "`chromosome_effect = \\"gain_loss\\"` (study build: not designed).", call. = FALSE)
    }
  }
  # bp3-K0c. Not with `driver_chromosomes` given by the caller (the screen
  # chooses them), nor with C1 or C2.
  if (!is.null(driver_screen)) {
    driver_screen <- sparse_joint_validate_driver_screen(driver_screen,
                                                         ncol(parse_karyotypes(rownames(data$counts)[1L])))
    bp_set <- c(bp_set, "driver_screen")
    if (!is.null(driver_chromosomes)) {
      stop("`driver_screen` cannot be combined with `driver_chromosomes`: the screen chooses them (study build).",
           call. = FALSE)
    }
    if (!is.null(driver_step) || chromosome_effect != "dosage_curvature") {
      stop("`driver_screen` cannot be combined with `driver_step` or `chromosome_effect = \\"gain_loss\\"` ",
           "(study build: not designed).", call. = FALSE)
    }
  }
'''),
# ---- fit_sparse_joint(): the screen, after the common guards ----------------------
(SJ, '''  # The choice has been checked on two time points only (and the level is
''', '''  # bp3-K0c: each set of chromosomes the screen tries is a full fit of this
  # function (sparse_joint_driver_screen()).
  if (!is.null(driver_screen)) {
    arguments <- mget(names(formals(sys.function())), envir = environment())
    arguments$counts <- data
    return(sparse_joint_driver_screen(arguments, driver_screen))
  }
  # The choice has been checked on two time points only (and the level is
'''),
# ---- Rd ---------------------------------------------------------------------------------
(RD, '''  coefficient_scales = c("shared", "chromosome")
)''', '''  coefficient_scales = c("shared", "chromosome"),
  driver_screen = NULL
)'''),
(RD, '''\\code{chromosome_effect = "gain_loss"}. Two time points only.}
}''', '''\\code{chromosome_effect = "gain_loss"}. Two time points only.}

\\item{driver_screen}{Study build only (beyond_prior step 3, form K0c).
\\code{NULL}, the default, or a list \\code{threshold} (required; \\code{Inf}
allowed), \\code{candidates} (3), \\code{max} (3), \\code{keep_path} (FALSE).
Chromosomes are moved one at a time to the wide-scale group of
\\code{driver_chromosomes} while that lowers the objective by more than
\\code{threshold}; the fit returned is the last one kept, with
\\code{diagnostics$driver_screen}; with \\code{keep_path} every stage is run
and the fits along the path are kept in \\code{driver_screen_path}. Not with
\\code{driver_chromosomes}, \\code{driver_step} or
\\code{chromosome_effect = "gain_loss"}. Two time points only.}
}'''),
]
