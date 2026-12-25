# Step 3, form K0b (NOTE_P0.md section 4): one scale per chromosome for the
# dosage and for the curvature coefficients, `coefficient_scales =
# c("shared", "chromosome")`. Marks: `bp3-K0b:`.
SJ = "R/sparse-joint.R"
RD = "man/fit_sparse_joint.Rd"
CPP = "src/sparse_joint_model.h"
EDITS = [
# ---- template -----------------------------------------------------------------------
(CPP, '''  DATA_VECTOR(coef_weight);           // bp3-K0a: there, the t term of coefficient k is N(0, scale^2 / coef_weight(k))
''', '''  DATA_VECTOR(coef_weight);           // bp3-K0a: there, the t term of coefficient k is N(0, scale^2 / coef_weight(k))
  DATA_IVECTOR(coef_scale);           // bp3-K0b: the entry of log_scale that scales coefficient k (group - 1 without the option; not read for groups 0 and 4)
'''),
(CPP, '''  vector<Type> scale = exp(log_scale);
''', '''  vector<Type> scale = exp(log_scale);
  // bp3-K0b: coefficient k of group 1, 2 or 3 has the scale scale(coef_scale(k)).
  // Without the option coef_scale(k) = group - 1, the same entry as before (an
  // integer index: the recorded operations are the same).
  for (int k = 0; k < coef.size(); ++k) {
    if (coef_group(k) >= 1 && coef_group(k) <= 3 && (coef_scale(k) < 0 || coef_scale(k) >= log_scale.size()))
      Rf_error("sparse_joint: coef_scale names a scale that log_scale does not hold.");
  }
'''),
(CPP, '''      Type s = scale(coef_group(k) - 1);
''', '''      Type s = scale(coef_scale(k));
'''),
(CPP, '''    } else nll -= dnorm(coef(k), Type(0), scale(coef_group(k) - 1), true);
''', '''    } else nll -= dnorm(coef(k), Type(0), scale(coef_scale(k)), true);
'''),
# ---- the study's options ------------------------------------------------------------
(SJ, '''                               "coefficient_prior", "coefficient_df")
''', '''                               "coefficient_prior", "coefficient_df", "coefficient_scales")
'''),
# ---- sparse_joint_posterior(): K0a reads the scale through coef_scale ------------------
(SJ, '''    s <- exp(as.numeric(at$log_scale))[tmb_data$coef_group[on]]
''', '''    s <- exp(as.numeric(at$log_scale))[tmb_data$coef_scale[on] + 1L]
'''),
# ---- sparse_joint_problem(): the scales -------------------------------------------
(SJ, '''    scale_names <- c("dosage", "curvature", "interaction", "residual", "residual_major")
  }
  map <- list(log_scale = factor(ifelse(free_scale, cumsum(free_scale), NA)))
''', '''    scale_names <- c("dosage", "curvature", "interaction", "residual", "residual_major")
  }
  # bp3-K0b: `coef_scale`, the entry of `log_scale` (from 0) whose scale is the
  # prior sd of each coefficient: group - 1 for groups 1 to 3, as before (0, a
  # placeholder the template does not read, for the intercept and the shell).
  # `settings$coefficient_scales` is stored only as "chromosome". Then
  # `log_scale` has 4 + 2 n_chr entries: the four as before, then one per
  # chromosome for its dosage coefficient ("dosage_chr<c>") and one per
  # chromosome for its curvature coefficient ("curvature_chr<c>"), each with
  # the prior N(log 0.01, 1.5^2), started at log 0.01 and free in the box of
  # the other scales. The two shared entries (dosage, curvature) then scale no
  # coefficient: they are fixed at log 0.01 and add a constant. The residual
  # scale is as before. The own scales of a chromosome in
  # `driver_chromosomes` (group 3, scale 1) are fixed at log 0.01 and unused.
  coef_scale <- ifelse(design$group %in% c(1L, 2L, 3L), design$group - 1L, 0L)
  if (identical(settings$coefficient_scales, "chromosome")) {
    n_chr <- ncol(domain$karyotypes)
    if (ncol(design$design) != 2L * n_chr + 2L) {
      stop("Internal error: `coefficient_scales = \\"chromosome\\"` needs the default design.", call. = FALSE)
    }
    dosage <- 1L + seq_len(n_chr)
    curvature <- 1L + n_chr + seq_len(n_chr)
    own_dosage <- design$group[dosage] == 1L
    own_curvature <- design$group[curvature] == 2L
    coef_scale[dosage[own_dosage]] <- 4L + which(own_dosage) - 1L
    coef_scale[curvature[own_curvature]] <- 4L + n_chr + which(own_curvature) - 1L
    tmb_data$log_scale_prior_mean <- c(tmb_data$log_scale_prior_mean, rep(log(0.01), 2L * n_chr))
    tmb_data$log_scale_prior_sd <- c(tmb_data$log_scale_prior_sd, rep(1.5, 2L * n_chr))
    parameters$log_scale <- c(parameters$log_scale, rep(log(0.01), 2L * n_chr))
    free_scale <- c(FALSE, FALSE, free_scale[[3L]], free_scale[[4L]], own_dosage, own_curvature)
    scale_names <- c("dosage", "curvature", "interaction", "residual",
                     paste0("dosage_chr", seq_len(n_chr)), paste0("curvature_chr", seq_len(n_chr)))
  }
  map <- list(log_scale = factor(ifelse(free_scale, cumsum(free_scale), NA)))
'''),
(SJ, '''    tmb_data$coef_weight <- rep(1, length(design$group))
''', '''    tmb_data$coef_weight <- rep(1, length(design$group))
    # bp3-K0b
    tmb_data$coef_scale <- as.integer(coef_scale)
'''),
# ---- fit_sparse_joint(): roxygen ----------------------------------------------------
(SJ, '''#' @param coefficient_df Study build only (form K0a). Degrees of freedom of the
#'   Student-t prior; read only with `coefficient_prior = "student"`.
''', '''#' @param coefficient_df Study build only (form K0a). Degrees of freedom of the
#'   Student-t prior; read only with `coefficient_prior = "student"`.
#' @param coefficient_scales Study build only (beyond_prior step 3, form K0b).
#'   `"shared"`, the default: one scale for all dosage coefficients and one
#'   for all curvature coefficients. `"chromosome"`: one scale per chromosome
#'   for its dosage coefficient and one for its curvature coefficient, each
#'   with the prior of the shared ones (`trend$scales` then has 4 + 2 n_chr
#'   entries, `dosage_chr<c>` and `curvature_chr<c>` after the four). The
#'   scale search has 2 n_chr + 1 free scales; pass `control` with larger
#'   limits. Not with `coefficient_prior = "student"`, `major_residual_scale =
#'   "separate"`, `driver_step` or `chromosome_effect = "gain_loss"`. Two time
#'   points only.
'''),
# ---- fit_sparse_joint(): formals ----------------------------------------------------
(SJ, '''                             coefficient_df = 5) {
''', '''                             coefficient_df = 5,
                             coefficient_scales = c("shared", "chromosome")) {
'''),
# ---- fit_sparse_joint(): checks -----------------------------------------------------
(SJ, '''      stop("`coefficient_prior = \\"student\\"` cannot be combined with `driver_step` or ",
           "`chromosome_effect = \\"gain_loss\\"` (study build: not designed).", call. = FALSE)
    }
  }
''', '''      stop("`coefficient_prior = \\"student\\"` cannot be combined with `driver_step` or ",
           "`chromosome_effect = \\"gain_loss\\"` (study build: not designed).", call. = FALSE)
    }
  }
  # bp3-K0b. Not with K0a (NOTE_P0.md 2.3), not with F1 (both add entries to
  # `log_scale` after the fourth; fix F7 of G3a), not with C1 or C2.
  coefficient_scales <- match.arg(coefficient_scales)
  if (coefficient_scales != "shared") {
    bp_set <- c(bp_set, "coefficient_scales")
    if (coefficient_prior != "normal") {
      stop("`coefficient_scales = \\"chromosome\\"` cannot be combined with `coefficient_prior = \\"student\\"` ",
           "(study build).", call. = FALSE)
    }
    if (major_residual_scale != "shared") {
      stop("`coefficient_scales = \\"chromosome\\"` cannot be combined with `major_residual_scale = \\"separate\\"`: ",
           "both add entries to the scales after the fourth (study build).", call. = FALSE)
    }
    if (!is.null(driver_step) || chromosome_effect != "dosage_curvature") {
      stop("`coefficient_scales = \\"chromosome\\"` cannot be combined with `driver_step` or ",
           "`chromosome_effect = \\"gain_loss\\"` (study build: not designed).", call. = FALSE)
    }
  }
'''),
# ---- fit_sparse_joint(): settings ---------------------------------------------------
(SJ, '''    settings$coefficient_df <- coefficient_df
  }
''', '''    settings$coefficient_df <- coefficient_df
  }
  # bp3-K0b
  if (coefficient_scales != "shared") settings$coefficient_scales <- coefficient_scales
'''),
# ---- Rd ---------------------------------------------------------------------------------
(RD, '''  coefficient_df = 5
)''', '''  coefficient_df = 5,
  coefficient_scales = c("shared", "chromosome")
)'''),
(RD, '''\\item{coefficient_df}{Study build only (form K0a). Degrees of freedom of the
Student-t prior; read only with \\code{coefficient_prior = "student"}.}
''', '''\\item{coefficient_df}{Study build only (form K0a). Degrees of freedom of the
Student-t prior; read only with \\code{coefficient_prior = "student"}.}

\\item{coefficient_scales}{Study build only (beyond_prior step 3, form K0b).
\\code{"shared"}, the default: one scale for all dosage coefficients and one
for all curvature coefficients. \\code{"chromosome"}: one scale per chromosome
for its dosage coefficient and one for its curvature coefficient, each with
the prior of the shared ones (\\code{trend$scales} then has 4 + 2 n_chr
entries). The scale search has 2 n_chr + 1 free scales; pass \\code{control}
with larger limits. Not with \\code{coefficient_prior = "student"},
\\code{major_residual_scale = "separate"}, \\code{driver_step} or
\\code{chromosome_effect = "gain_loss"}. Two time points only.}
'''),
]
