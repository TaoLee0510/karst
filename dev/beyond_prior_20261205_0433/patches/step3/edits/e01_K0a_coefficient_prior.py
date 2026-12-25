# Step 3, form K0a (NOTE_P0.md section 3): Student-t prior on the dosage and
# curvature coefficients, `coefficient_prior = c("normal", "student")` and
# `coefficient_df = 5`. Marks: `bp3-K0a:`.
SJ = "R/sparse-joint.R"
RD = "man/fit_sparse_joint.Rd"
CPP = "src/sparse_joint_model.h"
EDITS = [
# ---- template -----------------------------------------------------------------------
(CPP, '''  DATA_IVECTOR(residual_group);       // bp-F1: 0: the residual has the shared scale, log_scale(3); 1: the majors' own, log_scale(4)
''', '''  DATA_IVECTOR(residual_group);       // bp-F1: 0: the residual has the shared scale, log_scale(3); 1: the majors' own, log_scale(4)
  DATA_IVECTOR(coef_student);         // bp3-K0a: 1: the coefficient has a Student-t prior with its group's scale; 0: as before
  DATA_SCALAR(coef_df);               // bp3-K0a: degrees of freedom of that prior
  DATA_INTEGER(coef_information);     // bp3-K0a: 1 only in the data of the expected information (sparse_joint_posterior())
  DATA_VECTOR(coef_weight);           // bp3-K0a: there, the t term of coefficient k is N(0, scale^2 / coef_weight(k))
'''),
(CPP, '''    else nll -= dnorm(coef(k), Type(0), scale(coef_group(k) - 1), true);
''', '''    else if (coef_student(k) == 1) {
      // bp3-K0a: -log p(c) = -lgamma((nu+1)/2) + lgamma(nu/2) + log(nu pi)/2 + log s
      // + (nu+1)/2 log(1 + c^2 / (nu s^2)), s the group's scale (the scale of
      // the t, not its sd). Written out: `dt` is the interval in this template.
      // In the expected information the term is the normal with the curvature
      // of the t as a scale mixture at the mode, N(0, s^2 / w), w > 0.
      Type s = scale(coef_group(k) - 1);
      if (coef_information == 1) nll -= dnorm(coef(k), Type(0), s / sqrt(coef_weight(k)), true);
      else {
        Type x = coef(k) / s;
        nll -= lgamma((coef_df + Type(1)) / Type(2)) - lgamma(coef_df / Type(2)) -
          Type(0.5) * log(coef_df * Type(M_PI)) - log(s) -
          (coef_df + Type(1)) / Type(2) * log(Type(1) + x * x / coef_df);
      }
    } else nll -= dnorm(coef(k), Type(0), scale(coef_group(k) - 1), true);
'''),
# ---- the study's options ------------------------------------------------------------
(SJ, '''sparse_joint_bp_arguments <- c("initial_centring", "initial_prior_override", "history_combine", "driver_step",
                               "chromosome_effect", "domain", "domain_observed", "major_residual_scale")
''', '''sparse_joint_bp_arguments <- c("initial_centring", "initial_prior_override", "history_combine", "driver_step",
                               "chromosome_effect", "domain", "domain_observed", "major_residual_scale",
                               # bp3: the step-3 candidate forms (patches/step3/ of the study)
                               "coefficient_prior", "coefficient_df")
'''),
# ---- sparse_joint_posterior(): the expected information ---------------------------
(SJ, '''  if (!series_method) expected$balance_offset <- as.numeric(report$balance_residual)
  information <- TMB::MakeADFun(''', '''  if (!series_method) expected$balance_offset <- as.numeric(report$balance_residual)
  # bp3-K0a: the Student-t term of a coefficient is not log-concave (its
  # curvature is negative for |c| > s sqrt(nu)). It is replaced by the normal
  # N(0, s^2 / w) with w = (nu + 1) / (nu + c^2 / s^2) at the mode: the
  # curvature of the t as a scale mixture, positive. `coef_student` is NULL
  # for the other templates and all 0 without the option: nothing runs.
  if (any(tmb_data$coef_student == 1L)) {
    on <- tmb_data$coef_student == 1L
    at <- objective$env$parList(par = mode)
    s <- exp(as.numeric(at$log_scale))[tmb_data$coef_group[on]]
    c_hat <- as.numeric(at$coef)[on]
    nu <- tmb_data$coef_df
    weight <- rep(1, length(on))
    weight[on] <- (nu + 1) / (nu + (c_hat / s)^2)
    expected$coef_information <- 1L
    expected$coef_weight <- weight
  }
  information <- TMB::MakeADFun('''),
# ---- sparse_joint_problem(): the template's data ----------------------------------
(SJ, '''    # bp-F1: likewise.
    tmb_data$residual_group <- residual_group
''', '''    # bp-F1: likewise.
    tmb_data$residual_group <- residual_group
    # bp3-K0a: `settings$coefficient_prior` is stored only as "student". The
    # coefficients of groups 1 (dosage) and 2 (curvature) then have a Student-t
    # prior with `settings$coefficient_df` degrees of freedom and their group's
    # scale; the intercept, the shell coefficient and group 3 (the driver
    # chromosomes of `driver_chromosomes`) keep their normal priors. Without the
    # option the flags are all 0 and nothing changes (`coef_df` is not read).
    student <- identical(settings$coefficient_prior, "student")
    tmb_data$coef_student <- as.integer(student & design$group %in% c(1L, 2L))
    tmb_data$coef_df <- if (student) as.numeric(settings$coefficient_df) else 0
    tmb_data$coef_information <- 0L
    tmb_data$coef_weight <- rep(1, length(design$group))
'''),
# ---- fit_sparse_joint(): roxygen ----------------------------------------------------
(SJ, '''#'   the other states, which [predict()] also uses away from the domain. Two
#'   time points only.
#'
#' @return''', '''#'   the other states, which [predict()] also uses away from the domain. Two
#'   time points only.
#' @param coefficient_prior Study build only (beyond_prior step 3, form K0a).
#'   `"normal"`, the default: the dosage and curvature coefficients have the
#'   normal priors N(0, scale^2) of their groups. `"student"`: a Student-t
#'   prior with `coefficient_df` degrees of freedom and the same shared scale
#'   (the scale of the t); the intercept, the shell coefficient and the
#'   coefficients of `driver_chromosomes` keep their normal priors. Not with
#'   `coefficient_scales = "chromosome"`, `driver_step` or `chromosome_effect
#'   = "gain_loss"`. Two time points only.
#' @param coefficient_df Study build only (form K0a). Degrees of freedom of the
#'   Student-t prior; read only with `coefficient_prior = "student"`.
#'
#' @return'''),
# ---- fit_sparse_joint(): formals ----------------------------------------------------
(SJ, '''                             major_residual_scale = c("shared", "separate")) {
''', '''                             major_residual_scale = c("shared", "separate"),
                             coefficient_prior = c("normal", "student"),  # bp3: the step-3 forms, last
                             coefficient_df = 5) {
'''),
# ---- fit_sparse_joint(): checks -----------------------------------------------------
(SJ, '''  major_residual_scale <- match.arg(major_residual_scale)
  if (major_residual_scale != "shared") bp_set <- c(bp_set, "major_residual_scale")
''', '''  major_residual_scale <- match.arg(major_residual_scale)
  if (major_residual_scale != "shared") bp_set <- c(bp_set, "major_residual_scale")
  # bp3-K0a. Like every P0 form, not with `driver_step` or `chromosome_effect
  # = "gain_loss"` (NOTE_P0.md 2.3: not designed).
  coefficient_prior <- match.arg(coefficient_prior)
  if (coefficient_prior != "normal") {
    validate_scalar(coefficient_df, "coefficient_df", lower = .Machine$double.eps)
    bp_set <- c(bp_set, "coefficient_prior")
    if (!is.null(driver_step) || chromosome_effect != "dosage_curvature") {
      stop("`coefficient_prior = \\"student\\"` cannot be combined with `driver_step` or ",
           "`chromosome_effect = \\"gain_loss\\"` (study build: not designed).", call. = FALSE)
    }
  }
'''),
# ---- fit_sparse_joint(): settings ---------------------------------------------------
(SJ, '''  if (major_residual_scale != "shared") settings$major_residual_scale <- major_residual_scale
''', '''  if (major_residual_scale != "shared") settings$major_residual_scale <- major_residual_scale
  # bp3-K0a
  if (coefficient_prior != "normal") {
    settings$coefficient_prior <- coefficient_prior
    settings$coefficient_df <- coefficient_df
  }
'''),
# ---- Rd ---------------------------------------------------------------------------------
(RD, '''  major_residual_scale = c("shared", "separate")
)''', '''  major_residual_scale = c("shared", "separate"),
  coefficient_prior = c("normal", "student"),
  coefficient_df = 5
)'''),
(RD, '''the other states, which \\code{\\link[=predict]{predict()}} also uses away from the domain. Two
time points only.}
}''', '''the other states, which \\code{\\link[=predict]{predict()}} also uses away from the domain. Two
time points only.}

\\item{coefficient_prior}{Study build only (beyond_prior step 3, form K0a).
\\code{"normal"}, the default: the dosage and curvature coefficients have the
normal priors of their groups. \\code{"student"}: a Student-t prior with
\\code{coefficient_df} degrees of freedom and the same shared scale; the
intercept, the shell coefficient and the coefficients of
\\code{driver_chromosomes} keep their normal priors. Not with
\\code{coefficient_scales = "chromosome"}, \\code{driver_step} or
\\code{chromosome_effect = "gain_loss"}. Two time points only.}

\\item{coefficient_df}{Study build only (form K0a). Degrees of freedom of the
Student-t prior; read only with \\code{coefficient_prior = "student"}.}
}'''),
# ---- DESCRIPTION ---------------------------------------------------------------------
("DESCRIPTION", '''    history_combine of predict()); each default reproduces the fit without it.
''', '''    history_combine of predict()); each default reproduces the fit without it.
    Also the step-3 candidate patches of the same study (arguments
    coefficient_prior, coefficient_df, coefficient_scales, driver_screen,
    scale_search, initial_pool and unseen_range of fit_sparse_joint());
    each default reproduces the fit without it.
'''),
]
