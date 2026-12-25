# Ver3 (fix round L2D_3.3_fix3; the Ver2 file R/kn_l2d_form_checks_Ver2.R is unchanged): item 2 of the source check, as design/D2d_PLUGIN_r3.md 4.1 says. Every field of the DESCRIPTION at db9893c1 is compared with the field of
# the same name of the installed file after white space is normalised (runs of spaces and newlines become one space, the ends are trimmed): R rewrites the line wrapping of Title, Depends, Imports, LinkingTo and Suggests at
# installation. A field of the db9893c1 file that is missing or differs in content fails the item; fields only in the installed file are listed as `added` (table l2d_s3_chk_source_description.tsv) and do not fail it.
# Nothing else differs from Ver2. The plug-in R/kn_l2d_form_plugins_Ver2.R still sources the Ver2 file (its code hash is part of the fit arrays' method hash and is not changed).
# Ver2 (fix round L2D_3.3_fix after audit log/L2D_3.4b.md; the audited file R/kn_l2d_form_checks.R is unchanged): finding 1 (mode fits and every new fit: structure_ok not TRUE is a stop, also in the gate),
# finding 3 (paths of the output tables relative to the study folder), finding 4 (outer gradient for every new fit), finding 6 (identity: node kind and cores per task), finding 7 (the gate needs
# every planned check result), remark 16 (estimates: the rebuild array; the pilot estimate leaves out the 60 first-array fits).
# kn_l2d_form_checks_Ver3.R -- the checks before the pilot of stage 3 of line L2d (PLAN_L2d_AMENDMENT_1_r2 section 3.3;
# design/D2d_PLUGIN_r2.md, sha256 6f988ffe8bfd6174328e1e2b18452fab30978295c692141301b667d69a6966b5, sections 3.5 and 4).
#
# Part 1 (functions; no file is read): the structure check, the gradient check, the Laplace check, the rebuild check on a fit in
#   memory, the start of a mode variant, the hash of a build. The plug-in R/kn_l2d_form_plugins_Ver2.R sources this file and calls them
#   inside the fit's own session. Needs the study library lib_l2d_form (karst with KnL2dBuild form1) and, for the runner's
#   conditions, R/kn_run2_lib.R sourced before.
# Part 2 (the check jobs, run as a script): reads stored default records and new L2d records through the split guard and writes the
#   check tables of note section 9.4. Every check job starts the guard last in its set-up (kn_split_guard_start()).
#
#   Rscript R/kn_l2d_form_checks_Ver3.R MODE --l2d-root DIR --run2-root DIR --select-dir DIR [--out DIR] [mode options]
#     MODE  source | identity | compare | rebuild | rebuild_collect | modes | times | timing | gate
#   (details at each mode, section 7 of this file). Nothing here fits a model or reads a data set, a population or a truth object.
#
# What the checks are for (note 4): a failure is a stop for the main session, not a finding about the forms. A check judges a fit
# only when the fit's own `convergence` is 0 (Tao's ruling (a), 2026-12-18); the structure check does not depend on it.

KL2DC <- list(
  version = "L2d form checks Ver1 (design/D2d_PLUGIN_r2.md 6f988ffe)",
  note_sha256 = "6f988ffe8bfd6174328e1e2b18452fab30978295c692141301b667d69a6966b5",
  fd_h = c(1e-3, 1e-4),            # step sizes of the finite difference (amendment 3.3)
  grad_tol = 1e-4,                 # |g - g_fd| <= grad_tol * max(1, |g|) (amendment 3.3)
  inner_tol = 1e-6,                # largest absolute inner gradient (note C3, 4.4 and 4.5)
  rebuild_tol = 1e-8,              # absolute, coefficients and joint objective (amendment 3.3; T4)
  map_tol = 1e-12,                 # relative, the re-exported map (C11)
  design_tol = 1e-12,              # relative, floating design columns (C11)
  lower_gap = 0.01,                # an extra start is lower when J(standard) - J(extra) > this (fixed)
  log4 = log(4),
  chromosome_min_z = 1e-6, chromosome_min_zdiff = 1e-9,
  min_judged = 20L,                # fewer judged fits of 30 per form: told to Tao (C12)
  forms = c("U0", "U1", "U2"),
  free_scale = list(U0 = c(TRUE, TRUE, FALSE, TRUE), U1 = c(TRUE, FALSE, FALSE, TRUE), U2 = c(TRUE, FALSE, FALSE, TRUE)),
  prior_mean = list(U0 = rep(log(0.01), 4L), U1 = rep(log(0.01), 4L), U2 = c(log(0.01 * sqrt(2)), rep(log(0.01), 3L)))
)

kn_l2d_ns <- function() asNamespace("karst")
# A path relative to the study folder (no absolute path in any output table).
kn_l2d_rel <- function(path, study = Sys.getenv("KN_STUDY")) { pre <- paste0(sub("/+$", "", study), "/"); ifelse(startsWith(path, pre), substring(path, nchar(pre) + 1L), path) }

# An error caught for the record. The errors the runner treats as fatal (a guard refusal, a lack of memory) are passed on.
kn_l2d_try <- function(expr) {
  tryCatch(expr, error = function(e) {
    if (exists("kn_run2_fatal_error", mode = "function") && kn_run2_fatal_error(e)) stop(e)
    structure(list(message = conditionMessage(e)), class = "kn_l2d_caught")
  })
}
kn_l2d_caught <- function(x) inherits(x, "kn_l2d_caught")
kn_l2d_elapsed <- function() proc.time()[["elapsed"]]

# ---- 1. Hashes of files that are code or library (not data) ------------------------------------------------------------------------
# The hash of a file only after the split guard has checked its path, when the guard is on.
kn_l2d_sha256 <- function(path) {
  if (exists("kn_split_guard_active", mode = "function") && isTRUE(kn_split_guard_active())) kn_assert_dev_path(path)
  digest::digest(file = path, algo = "sha256")
}
# sha256 of the lines "<sha256>  <path>" (two spaces; paths relative to the package folder) of DESCRIPTION, R/karst.rdb, R/karst.rdx
# and libs/karst.so, sorted by path in the C locale, each line ended by a newline: what `sha256sum ... | sort -k2 | sha256sum` gives.
kn_l2d_build_sha256 <- function(pkg_dir = dirname(system.file("DESCRIPTION", package = "karst"))) {
  rel <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so")
  rel <- rel[order(rel, method = "radix")]
  f <- file.path(pkg_dir, rel)
  if (!all(file.exists(f))) stop("the installed karst lacks: ", paste(rel[!file.exists(f)], collapse = ", "), call. = FALSE)
  lines <- paste0(vapply(f, kn_l2d_sha256, ""), "  ", rel, "\n")
  digest::digest(enc2utf8(paste(lines, collapse = "")), algo = "sha256", serialize = FALSE)
}
# The library hash of the runner (R/kn_run2_lib.R kn_run2_code_hashes, default branch) for one package folder.
kn_l2d_library_hash <- function(pkg_dir, pkg = "karst") {
  f <- c(file.path(pkg_dir, "DESCRIPTION"), file.path(pkg_dir, "R", paste0(pkg, ".rdb")))
  kn_run2_sha_text(paste0(pkg, ":", vapply(f, kn_l2d_sha256, "")))
}

# ---- 2. The study library and the gate ------------------------------------------------------------------------------------------------
# The loaded karst must be the study build (KnL2dBuild form1) from the study's lib_l2d_form folder. Tests set KN_L2D_TEST = 1 to
# waive the folder rule only.
kn_l2d_assert_library <- function(study = Sys.getenv("KN_STUDY")) {
  d <- tryCatch(utils::packageDescription("karst"), error = function(e) NULL)
  if (is.null(d) || !identical(d$KnL2dBuild, "form1")) {
    stop(structure(class = c("kn_run2_fail", "error", "condition"),
                   list(message = "the loaded karst is not the study build (KnL2dBuild form1): put lib_l2d_form first in R_LIBS", call = NULL, exit = 1L)))
  }
  lib <- dirname(system.file(package = "karst"))
  if (!identical(Sys.getenv("KN_L2D_TEST"), "1")) {
    ok <- identical(basename(lib), "lib_l2d_form") && nzchar(study) &&
      startsWith(normalizePath(lib, mustWork = FALSE), paste0(normalizePath(study, mustWork = FALSE), "/"))
    if (!ok) stop(structure(class = c("kn_run2_fail", "error", "condition"),
                            list(message = sprintf("karst was loaded from %s, not from lib_l2d_form under the study folder", lib), call = NULL, exit = 1L)))
  }
  invisible(TRUE)
}
# The gate file of step 3.9: line 1 "PASS", line 2 "build_sha256=<the build the checks passed for>". TRUE only for the loaded build.
kn_l2d_gate_ok <- function(gate_file, build_sha256) {
  if (!file.exists(gate_file)) return(FALSE)
  x <- readLines(gate_file, warn = FALSE)
  length(x) >= 2L && identical(trimws(x[[1L]]), "PASS") && identical(trimws(x[[2L]]), paste0("build_sha256=", build_sha256))
}

# ---- 2b. DESCRIPTION against the file at db9893c1 (note 4.1 item 2) ----------------------------------------------------------------------------------------
kn_l2d_norm_ws <- function(x) trimws(gsub("[[:space:]]+", " ", as.character(x)))
# `base`, `now`: the matrices of read.dcf() (one record each). Returns data.frame(field, status, base, installed): status equal, differs, missing (a field of the db9893c1 file that the installed file lacks) or added.
kn_l2d_description_compare <- function(base, now) {
  fb <- colnames(base); fn <- colnames(now)
  val <- function(m, k) if (k %in% colnames(m)) kn_l2d_norm_ws(m[1L, k]) else NA_character_
  rows <- lapply(fb, function(k) {
    b <- val(base, k); n <- val(now, k)
    data.frame(field = k, status = if (is.na(n)) "missing" else if (identical(b, n) || (!is.na(b) && !is.na(n) && b == n)) "equal" else "differs", base = b, installed = n, stringsAsFactors = FALSE)
  })
  add <- setdiff(fn, fb)
  if (length(add)) rows <- c(rows, lapply(add, function(k) data.frame(field = k, status = "added", base = NA_character_, installed = val(now, k), stringsAsFactors = FALSE)))
  do.call(rbind, rows)
}

# ---- 3. The structure check (note 4.3; T3) ---------------------------------------------------------------------------------------------
# A matrix built here, not by the patched function: the intercept, then dx and dx^2 (U0, U1) or the copies above and below the
# reference (U2), then the shell (distance to the nearest major, to the power shell_power).
kn_l2d_ref_design <- function(K, centre, major, shell_power, form, r = NULL) {
  K <- as.matrix(K); major <- as.matrix(major); storage.mode(K) <- "double"
  n <- nrow(K); p <- ncol(K)
  shell <- vapply(seq_len(n), function(i) min(colSums(abs(t(major) - K[i, ]))), 0)^shell_power
  if (form == "U2") {
    d <- K - matrix(as.numeric(r), n, p, byrow = TRUE)
    return(unname(cbind(1, ifelse(d > 0, d, 0), ifelse(d < 0, -d, 0), shell)))
  }
  dx <- K - matrix(as.numeric(centre), n, p, byrow = TRUE)
  unname(cbind(1, dx, dx * dx, shell))
}

# The four items of 4.3. `problem` = sparse_joint_problem(fit$data, fit$settings); `form` the fit's form.
# Returns data.frame(item, check, pass, detail).
kn_l2d_structure_check <- function(problem, settings, form) {
  p <- ncol(problem$domain$karyotypes)
  free_want <- KL2DC$free_scale[[form]]
  group_want <- if (form == "U0") c(0L, rep(1L, p), rep(2L, p), 4L) else c(0L, rep(1L, 2L * p), 4L)
  prior_want <- KL2DC$prior_mean[[form]]
  n_outer <- sum(problem$free_scale)
  r1 <- n_outer == (if (form == "U0") 3L else 2L)
  group <- problem$design$group
  prior <- problem$tmb_data$log_scale_prior_mean
  r2 <- identical(as.logical(problem$free_scale), free_want) && identical(as.integer(group), group_want) &&
    isTRUE(all(prior == prior_want)) && length(prior) == 4L
  free_slots <- setdiff(which(problem$free_scale), 4L)
  r3 <- all(free_slots %in% group)
  K <- problem$domain$karyotypes
  r <- if (form == "U2") K[which.max(problem$total), ] else NULL
  ref <- kn_l2d_ref_design(K, problem$centre, problem$domain$major, settings$shell_power, form, r)
  got <- problem$design$design
  r4 <- identical(dim(ref), dim(got))
  detail4 <- ""
  if (r4) {
    whole <- if (form == "U2") seq_len(2L * p + 1L) else 1L          # intercept (and U2's copy columns): whole numbers, identical()
    float <- setdiff(seq_len(ncol(ref)), whole)
    same_whole <- identical(unname(ref[, whole, drop = FALSE]), unname(got[, whole, drop = FALSE]))
    err <- if (length(float)) max(abs(ref[, float, drop = FALSE] - got[, float, drop = FALSE]) / pmax(1, abs(ref[, float, drop = FALSE]))) else 0
    r4 <- same_whole && is.finite(err) && err <= KL2DC$design_tol
    detail4 <- sprintf("whole columns identical %s; largest relative difference of floating columns %.3g", same_whole, err)
  } else detail4 <- sprintf("dimensions differ: %s against %s", paste(dim(ref), collapse = "x"), paste(dim(got), collapse = "x"))
  data.frame(item = 1:4,
             check = c("number of outer parameters", "free scales, groups and prior means equal the form's row", "every free trend slot is the group of a column",
                       "design equals a separately built matrix"),
             pass = c(r1, r2, r3, r4),
             detail = c(sprintf("%d outer parameters", n_outer), sprintf("free %s; groups %s; prior means %s", paste(as.integer(problem$free_scale), collapse = ""),
                                                                          paste(unique(group), collapse = ","), paste(signif(prior, 6), collapse = ",")),
                        sprintf("free slots %s", paste(free_slots, collapse = ",")), detail4), stringsAsFactors = FALSE)
}

# ---- 4. The objectives of a fit, the gradient check and the Laplace check (notes 4.3, 4.4) -------------------------------------------------
# Two TMB objectives built as the fit builds its own (R/sparse-joint.R fit_sparse_joint): at the problem's starting values, and at
# the fit's stored mode and scales. Outer parameters = the free log scales.
kn_l2d_objectives <- function(fit) {
  ns <- kn_l2d_ns()
  problem <- ns$sparse_joint_problem(fit$data, fit$settings)
  inner <- fit$settings$inner_control
  build <- function(par) TMB::MakeADFun(problem$tmb_data, par, map = problem$map, random = problem$random, DLL = "karst", silent = TRUE, inner.control = inner)
  pm <- problem$parameters
  stored <- intersect(names(pm), names(fit$posterior))
  pm[stored] <- fit$posterior[stored]
  free <- problem$free_scale
  list(problem = problem, at_start = build(problem$parameters), at_mode = build(pm),
       theta0 = as.numeric(problem$tmb_data$log_scale_prior_mean[free]), theta_hat = as.numeric(pm$log_scale[free]))
}

# One finite-difference gradient comparison at a point. The inner start is fixed at `u` with the package's own
# sparse_joint_fix_inner_start() before every single evaluation of f and of g (finding 3 of the review of the note); TMB's state is
# restored afterwards. Returns list(rows, pass (one logical per parameter), g).
kn_l2d_fd_point <- function(objective, theta, u, point) {
  ns <- kn_l2d_ns(); env <- objective$env
  state <- ns$sparse_joint_tmb_state(env)
  on.exit(ns$sparse_joint_restore_tmb_state(env, state), add = TRUE)
  f_at <- function(th) { ns$sparse_joint_fix_inner_start(env, u); tryCatch(as.numeric(objective$fn(th)), error = function(e) NA_real_) }
  g_at <- function(th) { ns$sparse_joint_fix_inner_start(env, u); tryCatch(as.numeric(objective$gr(th)), error = function(e) rep(NA_real_, length(th))) }
  g <- g_at(theta)
  hs <- KL2DC$fd_h
  rows <- list(); pass <- logical(length(theta))
  for (i in seq_along(theta)) {
    fd <- vapply(hs, function(h) { e <- numeric(length(theta)); e[i] <- h; (f_at(theta + e) - f_at(theta - e)) / (2 * h) }, 0)
    bound <- KL2DC$grad_tol * max(1, abs(g[i]))
    row_pass <- is.finite(g[i]) & is.finite(fd) & abs(g[i] - fd) <= bound
    any_pass <- any(row_pass)
    reason <- if (any_pass) "ok" else if (!is.finite(g[i]) || any(!is.finite(fd))) "not_finite" else
      if (abs(fd[1L] - fd[2L]) > bound) "finite difference not stable" else "gradient differs from the finite difference"
    pass[i] <- any_pass
    rows[[i]] <- data.frame(point = point, param = i, h = hs, g = g[i], g_fd = fd, bound = bound, pass = row_pass, reason = reason, stringsAsFactors = FALSE)
  }
  list(rows = do.call(rbind, rows), pass = pass, g = g)
}

# The gradient of the objective at one point with the inner start fixed at `u` (the outer gradient of 3.5); NA values where TMB fails.
kn_l2d_outer_gradient <- function(objective, theta, u) {
  ns <- kn_l2d_ns(); env <- objective$env
  state <- ns$sparse_joint_tmb_state(env)
  on.exit(ns$sparse_joint_restore_tmb_state(env, state), add = TRUE)
  ns$sparse_joint_fix_inner_start(env, u)
  tryCatch(as.numeric(objective$gr(theta)), error = function(e) rep(NA_real_, length(theta)))
}

# The gradient check of a fit (4.3). Returns list(table, pass, outer_gradient (at the mode), seconds, error).
kn_l2d_gradient_check <- function(fit, obj = kn_l2d_objectives(fit)) {
  t0 <- kn_l2d_elapsed(); ns <- kn_l2d_ns()
  at_start <- kn_l2d_try({
    ns$sparse_joint_inner_mode(obj$at_start, obj$theta0)
    obj$at_start$env$last.par[obj$at_start$env$random]
  })
  p_start <- if (kn_l2d_caught(at_start)) NULL else kn_l2d_fd_point(obj$at_start, obj$theta0, at_start, "start")
  u_mode <- obj$at_mode$env$par[obj$at_mode$env$random]
  p_mode <- kn_l2d_fd_point(obj$at_mode, obj$theta_hat, u_mode, "mode")
  rows <- rbind(if (!is.null(p_start)) p_start$rows else NULL, p_mode$rows)
  if (is.null(p_start)) rows <- rbind(data.frame(point = "start", param = NA_integer_, h = NA_real_, g = NA_real_, g_fd = NA_real_, bound = NA_real_,
                                                 pass = FALSE, reason = paste("no inner mode at the start:", at_start$message), stringsAsFactors = FALSE), rows)
  pass <- !is.null(p_start) && all(p_start$pass) && all(p_mode$pass)
  list(table = rows, pass = pass, outer_gradient = p_mode$g, seconds = kn_l2d_elapsed() - t0)
}

# Smallest pivot (D of an LDL factorisation) of a sparse symmetric matrix; NA when it cannot be factorised.
kn_l2d_min_pivot <- function(H) {
  f <- tryCatch(Matrix::Cholesky(H, LDL = TRUE, super = FALSE), warning = function(w) NULL, error = function(e) NULL)
  if (is.null(f)) return(NA_real_)
  d <- tryCatch(Matrix::diag(Matrix::expand2(f, LDL = TRUE)$D), error = function(e) NULL)
  if (is.null(d)) NA_real_ else min(d)
}

# The Laplace check (4.4): health, not accuracy. `inner_gradient_max`: the package's own gradient of the rebuild at the stored mode.
kn_l2d_laplace_check <- function(fit, inner_gradient_max, obj = kn_l2d_objectives(fit)) {
  t0 <- kn_l2d_elapsed(); ns <- kn_l2d_ns()
  o <- obj$at_mode; env <- o$env
  state <- ns$sparse_joint_tmb_state(env)
  on.exit(ns$sparse_joint_restore_tmb_state(env, state), add = TRUE)
  ns$sparse_joint_fix_inner_start(env, env$par[env$random])
  value <- tryCatch(as.numeric(o$fn(obj$theta_hat)), error = function(e) NA_real_)
  mode <- env$last.par
  pivot <- if (is.finite(value)) {
    H <- tryCatch(env$spHess(mode, random = TRUE), error = function(e) NULL)
    if (is.null(H)) NA_real_ else kn_l2d_min_pivot(H)
  } else NA_real_
  item1 <- is.finite(value) && is.finite(inner_gradient_max) && inner_gradient_max <= KL2DC$inner_tol
  item2 <- is.finite(pivot) && pivot > 0
  fin <- isTRUE(fit$diagnostics$finite_uncertainty) && all(is.finite(fit$trend$covariance))
  data.frame(item = 1:3, check = c("inner optimisation converges", "inner Hessian positive definite", "reported standard deviations finite"),
             pass = c(item1, item2, fin),
             value = c(value, pivot, NA_real_),
             detail = c(sprintf("objective %.10g; inner gradient %.3g (limit %.0e)", value, inner_gradient_max, KL2DC$inner_tol),
                        sprintf("smallest pivot %.4g", pivot),
                        sprintf("finite_uncertainty %s; trend covariance finite %s; prediction$sd is read from the record by the compare job",
                                isTRUE(fit$diagnostics$finite_uncertainty), all(is.finite(fit$trend$covariance)))),
             seconds = kn_l2d_elapsed() - t0, stringsAsFactors = FALSE)
}

# ---- 5. The post-fit values every new fit carries (note 3.5) ---------------------------------------------------------------------------------
# From the fit alone: the structure check, the joint objective and the inner gradient of the package's own rebuild at the stored mode,
# the design hash, the groups and prior means, the outer gradient at the mode. Returns a named list (fields of extra$l2d) or a
# kn_l2d_caught error; the caller records the message in `post_error`.
kn_l2d_postfit <- function(fit, form, with_outer_gradient = TRUE) {
  ns <- kn_l2d_ns()
  obj <- kn_l2d_objectives(fit)
  problem <- obj$problem
  st <- kn_l2d_structure_check(problem, fit$settings, form)
  rb <- ns$sparse_joint_rebuild(fit)
  o <- rb$objective
  joint <- as.numeric(o$env$f(o$env$par, order = 0L))
  out <- list(joint_objective = joint, inner_gradient_max = as.numeric(rb$solver$gradient),
              design_sha256 = digest::digest(problem$design$design, algo = "sha256"),
              group = as.integer(problem$design$group), prior_mean = as.numeric(problem$tmb_data$log_scale_prior_mean),
              free_scale = as.logical(problem$free_scale), structure_ok = all(st$pass), structure = st)
  if (with_outer_gradient) {
    g <- kn_l2d_outer_gradient(obj$at_mode, obj$theta_hat, obj$at_mode$env$par[obj$at_mode$env$random])
    out$outer_gradient <- g; out$outer_gradient_max <- if (all(is.finite(g))) max(abs(g)) else NA_real_
  }
  out$obj <- obj
  out
}

# ---- 6. The rebuild check (note 4.5) on a fit in memory, for a fresh R session ------------------------------------------------------------------
# `l2d`: the record's extra$l2d (design_sha256, group, prior_mean, free_scale, joint_objective, call). `rec_map`: the record's map
# (k, mean) or NULL. Four items. Returns data.frame(item, check, value, recorded, abs_diff, pass, seconds).
kn_l2d_rebuild_check <- function(fit, l2d, rec_map, form) {
  ns <- kn_l2d_ns()
  one <- function(item, check, f) {
    t0 <- kn_l2d_elapsed(); r <- kn_l2d_try(f())
    if (kn_l2d_caught(r)) return(data.frame(item = item, check = check, value = NA_real_, recorded = NA_real_, abs_diff = NA_real_, pass = FALSE,
                                            seconds = kn_l2d_elapsed() - t0, note = paste("error:", r$message), stringsAsFactors = FALSE))
    data.frame(item = item, check = check, value = r$value, recorded = r$recorded, abs_diff = r$diff, pass = isTRUE(r$pass),
               seconds = kn_l2d_elapsed() - t0, note = if (is.null(r$note)) "" else r$note, stringsAsFactors = FALSE)
  }
  problem <- NULL; rb <- NULL
  r1 <- one(1L, "structure of the rebuilt problem", function() {
    problem <<- ns$sparse_joint_problem(fit$data, fit$settings)
    same <- identical(digest::digest(problem$design$design, algo = "sha256"), l2d$design_sha256) &&
      identical(as.integer(problem$design$group), as.integer(l2d$group)) && identical(as.logical(problem$free_scale), as.logical(l2d$free_scale)) &&
      isTRUE(all(problem$tmb_data$log_scale_prior_mean == l2d$prior_mean)) &&
      (form != "U2" || identical(as.integer(problem$form_reference), as.integer(fit$trend$form_reference)))
    list(value = NA_real_, recorded = NA_real_, diff = NA_real_, pass = same,
         note = sprintf("design hash, groups, free scales, prior means%s", if (form == "U2") ", reference" else ""))
  })
  r2 <- one(2L, "the package's own gradient of the rebuild", function() {
    rb <<- ns$sparse_joint_rebuild(fit)
    g <- as.numeric(rb$solver$gradient)
    list(value = g, recorded = KL2DC$inner_tol, diff = NA_real_, pass = isTRUE(rb$solver$stored) && is.finite(g) && g <= KL2DC$inner_tol,
         note = sprintf("stored mode used %s", isTRUE(rb$solver$stored)))
  })
  r3 <- one(3L, "joint objective and trend coefficients at the stored mode", function() {
    if (is.null(rb)) stop("no rebuild")
    o <- rb$objective
    jo <- as.numeric(o$env$f(o$env$par, order = 0L))
    cf <- as.numeric(rb$solver$mode[rb$solver$names == "coef"])
    d_j <- abs(jo - l2d$joint_objective); d_c <- max(abs(cf - as.numeric(fit$trend$coefficients)))
    list(value = jo, recorded = l2d$joint_objective, diff = max(d_j, d_c),
         pass = is.finite(d_j) && is.finite(d_c) && d_j <= KL2DC$rebuild_tol && d_c <= KL2DC$rebuild_tol,
         note = sprintf("objective difference %.3g, largest coefficient difference %.3g (limit %.0e)", d_j, d_c, KL2DC$rebuild_tol))
  })
  r4 <- one(4L, "as_alfak() again: k identical, mean within 1e-12 relative", function() {
    if (is.null(rec_map)) return(list(value = NA_real_, recorded = NA_real_, diff = NA_real_, pass = TRUE, note = "not applicable: the record holds no map"))
    cl <- l2d$call
    out <- karst::as_alfak(fit, minobs = cl$minobs, nboot = cl$nboot, n0 = cl$n0, nb = cl$nb, correct_efflux = TRUE, first_time = cl$first_time,
                           xval = FALSE, seed = cl$seed)
    ls <- out$landscape
    same_k <- identical(as.character(ls$k), as.character(rec_map$k))
    m <- as.numeric(ls$mean); mr <- as.numeric(rec_map$mean)
    d <- if (same_k) max(abs(m - mr) / pmax(1, abs(mr))) else NA_real_
    list(value = d, recorded = 0, diff = d, pass = same_k && is.finite(d) && d <= KL2DC$map_tol,
         note = sprintf("k identical %s; mean identical %s", same_k, same_k && identical(m, mr)))
  })
  do.call(rbind, list(r1, r2, r3, r4))
}

# ---- 7. The start of a mode variant (note 4.6) --------------------------------------------------------------------------------------------------
# Variants -m1 .. -m4. The key holds no form, so the three forms get the same numbers. The session's generator kinds and state
# are saved, the start drawn under Mersenne-Twister with inversion and rejection sampling, and the session's generator restored
# before the caller sets the fit's own seed.
kn_l2d_mode_seed_key <- function(dataset_id, k) sprintf("l2d|s3|modes|%s|m%d", dataset_id, as.integer(k))
kn_l2d_mode_draws <- function(dataset_id, k, p) {
  seed <- kn_run2_seed(kn_l2d_mode_seed_key(dataset_id, k))
  env <- globalenv()
  had <- exists(".Random.seed", envir = env, inherits = FALSE)
  old_state <- if (had) get(".Random.seed", envir = env, inherits = FALSE)
  old_kind <- RNGkind()
  on.exit({
    suppressWarnings(RNGkind(old_kind[[1L]], old_kind[[2L]], old_kind[[3L]]))
    if (had) assign(".Random.seed", old_state, envir = env) else if (exists(".Random.seed", envir = env, inherits = FALSE)) rm(".Random.seed", envir = env)
  }, add = TRUE)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(seed)
  u <- stats::runif(4L, -1, 1)
  z <- stats::rnorm(2L * p)
  list(seed = seed, key = kn_l2d_mode_seed_key(dataset_id, k), u = u, z = z)
}
# The start of variant k for a form with `p` chromosomes: list(trend_start = list(coef, log_scale_shift), record = list(...)).
kn_l2d_mode_start <- function(dataset_id, k, form, p) {
  stopifnot(k %in% 1:4, form %in% KL2DC$forms)
  dr <- kn_l2d_mode_draws(dataset_id, k, p)
  free <- KL2DC$free_scale[[form]]
  s_f <- exp(KL2DC$prior_mean[[form]][1L])
  zero_c <- rep(0, 2L * p); zero_s <- rep(0, 4L)
  if (k >= 3L) {
    a <- abs(dr$z)
    if (any(a < KL2DC$chromosome_min_z) || any(abs(outer(a, a, "-"))[upper.tri(diag(length(a)))] < KL2DC$chromosome_min_zdiff)) {
      stop(structure(class = c("kn_run2_fail", "error", "condition"),
                     list(message = sprintf("the start of %s m%d lies on a line of symmetry (|z| below 1e-6 or two |z| within 1e-9)", dataset_id, k), call = NULL, exit = 1L)))
    }
  }
  shift <- switch(k, `1` = ifelse(free, KL2DC$log4, 0), `2` = ifelse(free, -KL2DC$log4, 0), `3` = zero_s, `4` = ifelse(free, dr$u * KL2DC$log4, 0))
  coef <- if (k >= 3L) s_f * dr$z else zero_c
  list(trend_start = list(coef = as.numeric(coef), log_scale_shift = as.numeric(shift)),
       record = list(k = k, key = dr$key, seed = dr$seed, type = c("scales up", "scales down", "coefficients", "scales and coefficients")[k],
                     coef = as.numeric(coef), log_scale_shift = as.numeric(shift), s_F = s_f))
}

# ---- 8. Reading the checks of the records (the compare, identity and modes jobs); functions ------------------------------------------------------
# A field of a record's extra$l2d, NULL when absent.
kn_l2d_get <- function(x, ...) { for (k in c(...)) { if (!is.list(x) || is.null(x[[k, exact = TRUE]])) return(NULL); x <- x[[k, exact = TRUE]] }; x }
kn_l2d_form_of <- function(rec) { f <- kn_l2d_get(rec, "extra", "l2d", "form"); if (is.null(f)) "U0" else f }

# The identity of 4.2 for one pair of records: the new L2d-U0 record against the stored default record.
# Fields: status, convergence, map, domain, prediction (the fixed ones) and, tightened (T1), minobs, seed, seed_key,
# extra$as_alfak_seed, extra$rng. Returns data.frame(field, identical, n_diff, max_abs_diff).
kn_l2d_identity_rows <- function(new, old) {
  fields <- list(status = function(r) r$status, convergence = function(r) r$convergence, map = function(r) r$map, domain = function(r) r$domain,
                 prediction = function(r) r$prediction, minobs = function(r) r$minobs, seed = function(r) r$seed, seed_key = function(r) r$seed_key,
                 as_alfak_seed = function(r) r$extra$as_alfak_seed, rng = function(r) r$extra$rng)
  do.call(rbind, lapply(names(fields), function(nm) {
    a <- fields[[nm]](new); b <- fields[[nm]](old)
    same <- identical(a, b)
    nd <- NA_integer_; mx <- NA_real_
    if (!same) {
      if (is.data.frame(a) && is.data.frame(b) && identical(dim(a), dim(b)) && identical(names(a), names(b))) {
        diff_col <- vapply(names(a), function(cn) {
          x <- a[[cn]]; y <- b[[cn]]
          if (is.numeric(x) && is.numeric(y)) sum(!(x == y | (is.na(x) & is.na(y)))) else sum(!(as.character(x) == as.character(y) | (is.na(x) & is.na(y))))
        }, 0L)
        nd <- sum(diff_col)
        mx <- suppressWarnings(max(c(0, unlist(lapply(names(a)[vapply(a, is.numeric, NA)], function(cn) abs(a[[cn]] - b[[cn]])))), na.rm = TRUE))
      } else if (is.numeric(a) && is.numeric(b) && length(a) == length(b)) {
        nd <- sum(!(a == b | (is.na(a) & is.na(b)))); mx <- suppressWarnings(max(c(0, abs(a - b)), na.rm = TRUE))
      } else nd <- NA_integer_
    } else { nd <- 0L; mx <- 0 }
    data.frame(field = nm, identical = same, n_diff = nd, max_abs_diff = mx, stringsAsFactors = FALSE)
  }))
}

# The reading of the mode check (4.6) from a table with one row per data set, form and start:
#   data set, form, k (0 = standard start), J (NA when the fit ended in error or has no finite J).
# Returns list(per = one row per data set and form, counts = one row per form, stop).
kn_l2d_modes_reading <- function(tab) {
  per <- do.call(rbind, lapply(split(tab, list(tab$dataset_id, tab$form), drop = TRUE), function(d) {
    J0 <- d$J[d$k == 0L]; J0 <- if (length(J0)) J0[[1L]] else NA_real_
    ex <- d[d$k > 0L, , drop = FALSE]
    reading <- is.finite(J0)
    lower <- reading & is.finite(ex$J) & (J0 - ex$J > KL2DC$lower_gap)
    data.frame(dataset_id = d$dataset_id[[1L]], form = d$form[[1L]], J_standard = J0, reading = reading, n_starts = nrow(ex), n_lower = sum(lower),
               any_lower = reading && any(lower), n_failed = sum(!is.finite(ex$J)), stringsAsFactors = FALSE)
  }))
  rownames(per) <- NULL
  counts <- do.call(rbind, lapply(KL2DC$forms, function(f) {
    p <- per[per$form == f, , drop = FALSE]
    data.frame(form = f, n_datasets = nrow(p), n_reading = sum(p$reading), c_F = sum(p$any_lower), stringsAsFactors = FALSE)
  }))
  cF <- stats::setNames(counts$c_F, counts$form)
  few <- any(counts$n_reading < 12L)
  stop_rule <- (cF[["U1"]] - cF[["U0"]] >= 3L) || (cF[["U2"]] - cF[["U0"]] >= 3L) || (cF[["U0"]] >= 3L)
  list(per = per, counts = counts, stop = stop_rule, cannot_be_read = few,
       message = if (few) "fewer than 12 of the 15 data sets have a reading for a form: the check cannot be read (stop for Tao)" else
         if (stop_rule) "stop for Tao: c_U1 - c_U0 >= 3, c_U2 - c_U0 >= 3, or c_U0 >= 3" else "no stop")
}

# ---- 9. The check jobs (run as a script) ------------------------------------------------------------------------------------------------------------
# Modes:
#   source           4.1: the 30 stored default records of the check set against the code and the library. Needs --stage2-lib (the library the
#                    stored fits loaded), --study-lib (lib_l2d_form), --base-export (an export of db9893c1 with DESCRIPTION), optional --node-kinds FILE.
#   identity         4.2: the 30 L2d-U0 records against the stored default records.
#   compare          4.3, 4.4: the gradient, Laplace and structure results written in the 90 records (60 new fits, 30 controls) -> tables, judged counts.
#   rebuild          4.5: ONE record (--fit-id), a fresh session; writes <out>/rebuild/<fit_id>.tsv
#   rebuild_collect  merges the rebuild files into l2d_s3_chk_rebuild.tsv, with judged counts
#   modes            4.6: the 180 mode fits + the standard fits -> l2d_s3_chk_modes*.tsv
#   times            10.1: the stored seconds, peak memory, tier of every pilot row -> l2d_s3_stored_times.tsv, estimate lines
#   timing           10.4: T_fit of the first array against the stored seconds, record sizes -> l2d_s3_timing.tsv
#   gate             writes log/gate_l2d_s3_checks.txt (PASS and the build) from the tables; used by the main session at step 3.9 only
# Options: --l2d-root DIR (results_hpc/l2d/<label>), --run2-root DIR (stage 2's results with the stored fits), --select-dir DIR (folder of
# the lists of R/kn_l2d_pilot_select.R, default <l2d-root>/tables), --out DIR (default <l2d-root>/tables), --label.
if (!exists("kn_l2d_checks_main_defined")) kn_l2d_checks_main_defined <- TRUE

kn_l2d_checks_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d_root = opt("--l2d-root"), run2_root = opt("--run2-root"), select_dir = opt("--select-dir"), out = opt("--out"),
       fit_id = opt("--fit-id"), stage2_lib = opt("--stage2-lib"), study_lib = opt("--study-lib"), base_export = opt("--base-export"),
       node_kinds = opt("--node-kinds"), first_array = opt("--first-array"), stored_times = opt("--stored-times"), gate_file = opt("--gate-file"),
       index = opt("--index"))
}

kn_l2d_read_tsv <- function(f) {                        # tables of this study without a split column (note 9): lists, check tables, kinds
  kn_run2_assert_guard()
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
}
kn_l2d_write_tsv <- function(x, f) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(f, ".tmp", Sys.getpid())
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!file.rename(tmp, f)) stop("could not write ", f, call. = FALSE)
  invisible(f)
}
kn_l2d_read_rds <- function(f) { kn_run2_assert_guard(); readRDS(f) }
kn_l2d_record_file <- function(root, rate_id, fit_id) kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rate_id, row_id = fit_id))
kn_l2d_key0 <- function(dataset_id) sprintf("fit|%s|karst|default", dataset_id)
kn_l2d_fit_id <- function(dataset_id, arm, variant) kn_run2_fit_id(dataset_id, "karst", arm, variant)
kn_l2d_stored_id <- function(dataset_id, arm) kn_l2d_fit_id(dataset_id, arm, "default")

kn_l2d_checks_main <- function(argv) {
  A <- kn_l2d_checks_args(argv)
  modes_ok <- c("source", "identity", "compare", "rebuild", "rebuild_collect", "modes", "times", "timing", "gate")
  if (is.na(A$mode) || !(A$mode %in% modes_ok)) stop("usage: kn_l2d_form_checks_Ver3.R MODE ...; MODE is one of ", paste(modes_ok, collapse = ", "), call. = FALSE)
  if (is.null(A$l2d_root)) stop("--l2d-root is required", call. = FALSE)
  A$select_dir <- if (is.null(A$select_dir)) file.path(A$l2d_root, "tables") else A$select_dir
  A$out <- if (is.null(A$out)) file.path(A$l2d_root, "tables") else A$out
  kn_run2_assert_guard()
  sel <- kn_l2d_read_tsv(file.path(A$select_dir, "l2d_s3_select.tsv"))
  chk <- sel[sel$stratum == "check", , drop = FALSE]
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  say("L2d checks %s (%s), %d check data sets in the list", A$mode, KL2DC$version, length(unique(chk$dataset_id)))
  stored_rec <- function(d, arm, rate) kn_l2d_read_rds(kn_l2d_record_file(A$run2_root, rate, kn_l2d_stored_id(d, arm)))
  new_rec <- function(d, arm, rate, variant) kn_l2d_read_rds(kn_l2d_record_file(A$l2d_root, rate, kn_l2d_fit_id(d, arm, variant)))
  grid <- expand.grid(i = seq_len(nrow(chk)), arm = c("oracle", "default"), stringsAsFactors = FALSE)
  grid$dataset_id <- chk$dataset_id[grid$i]; grid$rate_id <- chk$rate_id[grid$i]

  if (A$mode == "identity") {
    # note 4.1 item 7: each identity record ran on a node of the kind of its stored fit, with the stored array's cores per task (1); a different kind or another core count is a stop
    kinds <- if (!is.null(A$node_kinds)) kn_l2d_read_tsv(A$node_kinds) else NULL
    st_times <- file.path(A$out, "l2d_s3_stored_times.tsv")
    cores <- if (file.exists(st_times)) suppressWarnings(as.integer(kn_l2d_read_tsv(st_times)$stored_cores_per_task)) else NA_integer_
    cores <- if (length(cores) && any(is.finite(cores))) unique(cores[is.finite(cores)]) else NA_integer_
    rows <- list(); nrows <- list()
    for (j in seq_len(nrow(grid))) {
      g <- grid[j, ]; nw <- new_rec(g$dataset_id, g$arm, g$rate_id, "L2d-U0"); sd <- stored_rec(g$dataset_id, g$arm, g$rate_id)
      fid <- kn_l2d_fit_id(g$dataset_id, g$arm, "L2d-U0")
      rows[[j]] <- cbind(data.frame(fit_id = fid, dataset_id = g$dataset_id, arm = g$arm, stringsAsFactors = FALSE), kn_l2d_identity_rows(nw, sd))
      k_old <- if (is.null(kinds)) NA_character_ else kinds$kind[match(as.character(sd$node), kinds$node)]
      k_new <- if (is.null(kinds)) NA_character_ else kinds$kind[match(as.character(nw$node), kinds$node)]
      nrows[[j]] <- data.frame(fit_id = fid, stored_node = as.character(sd$node), new_node = as.character(nw$node), stored_kind = k_old, new_kind = k_new,
                               kind_equal = !is.na(k_old) && !is.na(k_new) && identical(k_old, k_new), stringsAsFactors = FALSE)
    }
    tab <- do.call(rbind, rows); nt <- do.call(rbind, nrows)
    nt$stored_cores_per_task <- if (length(cores) == 1L) cores else NA_integer_
    nt$cores_ok <- length(cores) == 1L && !is.na(cores) && cores == 1L
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s3_chk_identity.tsv")); kn_l2d_write_tsv(nt, file.path(A$out, "l2d_s3_chk_identity_nodes.tsv"))
    n_ok <- sum(tapply(tab$identical, tab$fit_id, all))
    say("identity: %d of %d fits equal in every field", n_ok, length(unique(tab$fit_id)))
    if (is.null(kinds)) say("STOP: no --node-kinds file: the node kind of the stored and of the new fits cannot be compared (note 4.1 item 7)")
    if (!all(nt$kind_equal)) say("STOP: %d identity fit(s) ran on a node of another kind than the stored fit (or a kind is unknown): see l2d_s3_chk_identity_nodes.tsv", sum(!nt$kind_equal))
    if (!all(nt$cores_ok)) say("STOP: the stored array's cores per task is %s, not 1 (run `times` with --first-array first): the L2d arrays use 1 core per task",
                               if (length(cores) == 1L && !is.na(cores)) cores else "unknown")
    quit(status = if (n_ok == length(unique(tab$fit_id)) && all(nt$kind_equal) && all(nt$cores_ok)) 0L else 1L)
  }
  if (A$mode == "compare") {
    ids <- list()
    for (j in seq_len(nrow(grid))) for (v in c("L2d-U0", "L2d-U1", "L2d-U2")) {
      g <- grid[j, ]
      ids[[length(ids) + 1L]] <- data.frame(dataset_id = g$dataset_id, arm = g$arm, rate_id = g$rate_id, variant = v, stringsAsFactors = FALSE)
    }
    ids <- do.call(rbind, ids)
    G <- list(); L <- list(); S <- list(); H <- list()
    for (k in seq_len(nrow(ids))) {
      g <- ids[k, ]; fid <- kn_l2d_fit_id(g$dataset_id, g$arm, g$variant)
      f <- kn_l2d_record_file(A$l2d_root, g$rate_id, fid)
      if (!file.exists(f)) next
      r <- kn_l2d_read_rds(f); l2d <- r$extra$l2d
      conv <- r$convergence; judged <- is.finite(conv) && conv == 0L
      id <- data.frame(fit_id = fid, dataset_id = g$dataset_id, arm = g$arm, form = kn_l2d_form_of(r), convergence = conv, judged = judged, stringsAsFactors = FALSE)
      ck <- l2d$checks
      if (!is.null(ck$gradient$table)) G[[length(G) + 1L]] <- cbind(id, ck$gradient$table, seconds = ck$gradient$seconds, stringsAsFactors = FALSE)
      lp <- ck$laplace
      if (!is.null(lp)) {
        # item 3 also needs prediction$sd finite at every node with a finite fitness (the runner predicts after run())
        lp$pass[3L] <- isTRUE(lp$pass[3L]) && !is.null(r$prediction) && all(is.finite(r$prediction$sd[is.finite(r$prediction$fitness)]))
        L[[length(L) + 1L]] <- cbind(id, lp, stringsAsFactors = FALSE)
      }
      if (!is.null(l2d$structure)) S[[length(S) + 1L]] <- cbind(id, l2d$structure, stringsAsFactors = FALSE)
      H[[length(H) + 1L]] <- cbind(id, data.frame(gradient_pass = isTRUE(ck$gradient$pass), laplace_pass = !is.null(lp) && all(lp$pass),
                                                    structure_ok = isTRUE(l2d$structure_ok), post_error = if (is.null(l2d$post_error)) NA_character_ else l2d$post_error, stringsAsFactors = FALSE))
    }
    bind <- function(l) if (length(l)) do.call(rbind, l) else NULL
    Gt <- bind(G); Lt <- bind(L); St <- bind(S); Ht <- bind(H)
    if (!is.null(Gt)) kn_l2d_write_tsv(Gt, file.path(A$out, "l2d_s3_chk_gradient.tsv"))
    if (!is.null(Lt)) kn_l2d_write_tsv(Lt, file.path(A$out, "l2d_s3_chk_laplace.tsv"))
    if (!is.null(St)) kn_l2d_write_tsv(St, file.path(A$out, "l2d_s3_chk_structure.tsv"))
    judged <- do.call(rbind, lapply(c("gradient", "laplace", "structure"), function(ch) {
      do.call(rbind, lapply(KL2DC$forms, function(fm) {
        h <- Ht[Ht$form == fm, , drop = FALSE]
        pass <- switch(ch, gradient = h$gradient_pass, laplace = h$laplace_pass, structure = h$structure_ok)
        jd <- if (ch == "structure") rep(TRUE, nrow(h)) else h$judged
        data.frame(check = ch, form = fm, fits = nrow(h), judged = sum(jd), passed = sum(jd & pass), failed = sum(jd & !pass), not_judged = sum(!jd),
                   fewer_than_20 = ch != "structure" && sum(jd) < KL2DC$min_judged, stringsAsFactors = FALSE)
      }))
    }))
    kn_l2d_write_tsv(judged, file.path(A$out, "l2d_s3_chk_judged.tsv"))
    print(judged)
    stop_now <- any(judged$failed > 0L)
    ctrl <- any(judged$failed[judged$form == "U0" & judged$check != "structure"] > 0L)
    say("compare: %s", if (ctrl) "A JUDGED U0 CONTROL FAILED A CHECK: the check is at fault (a stop of its own; the main session gets the control's numbers)" else if (stop_now) "A JUDGED FIT FAILED A CHECK: a stop" else "no judged fit failed")
    quit(status = if (stop_now) 1L else 0L)
  }
  if (A$mode == "rebuild") {
    # the 90 fits of the rebuild array, in the order of the first array's pairs: for each (data set, arm) of the check set the variants L2d-U0, -U1, -U2
    all_ids <- as.vector(t(outer(seq_len(nrow(grid)), c("L2d-U0", "L2d-U1", "L2d-U2"), function(j, v) kn_l2d_fit_id(grid$dataset_id[j], grid$arm[j], v))))
    if (is.null(A$fit_id) && !is.null(A$index)) A$fit_id <- all_ids[as.integer(A$index)]
    if (is.null(A$fit_id) || is.na(A$fit_id)) stop("--fit-id or --index (1 to 90) is required", call. = FALSE)
    kn_l2d_assert_library()
    j <- which(vapply(seq_len(nrow(grid)), function(j) any(A$fit_id == kn_l2d_fit_id(grid$dataset_id[j], grid$arm[j], c("L2d-U0", "L2d-U1", "L2d-U2"))), NA))
    if (length(j) != 1L) stop("the fit id is not one of the check set's fits: ", A$fit_id, call. = FALSE)
    g <- grid[j, ]
    r <- kn_l2d_read_rds(kn_l2d_record_file(A$l2d_root, g$rate_id, A$fit_id))
    fit <- r$state$fit
    form <- kn_l2d_form_of(r)
    res <- kn_l2d_rebuild_check(fit, r$extra$l2d, r$map, form)
    res <- cbind(data.frame(fit_id = A$fit_id, dataset_id = g$dataset_id, arm = g$arm, form = form, convergence = r$convergence,
                            judged = is.finite(r$convergence) && r$convergence == 0L, node = Sys.info()[["nodename"]], stringsAsFactors = FALSE), res)
    kn_l2d_write_tsv(res, file.path(A$out, "rebuild", paste0(A$fit_id, ".tsv")))
    judged_fail <- res$judged[1L] && !all(res$pass)
    say("rebuild %s: %s", A$fit_id, if (judged_fail) "A JUDGED FIT FAILED" else "done")
    quit(status = 0L)                      # a failure is read by the collect job, not by the exit code
  }
  if (A$mode == "rebuild_collect") {
    fs <- list.files(file.path(A$out, "rebuild"), pattern = "\\.tsv$", full.names = TRUE)
    tab <- do.call(rbind, lapply(fs, function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "")))
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s3_chk_rebuild.tsv"))
    per <- stats::aggregate(pass ~ fit_id + form + judged, tab, all)
    say("rebuild: %d fits; judged %d; failed among judged %d", nrow(per), sum(per$judged), sum(per$judged & !per$pass))
    quit(status = if (any(per$judged & !per$pass)) 1L else 0L)
  }
  stop("mode ", A$mode, " is run by kn_l2d_checks_more() (source, modes, times, timing, gate): see the second part of this file", call. = FALSE)
}

# The remaining modes read more of the stored records; kept in a second function so that the first stays short.
kn_l2d_checks_more <- function(argv) {
  A <- kn_l2d_checks_args(argv)
  A$select_dir <- if (is.null(A$select_dir)) file.path(A$l2d_root, "tables") else A$select_dir
  A$out <- if (is.null(A$out)) file.path(A$l2d_root, "tables") else A$out
  kn_run2_assert_guard()
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  sel <- kn_l2d_read_tsv(file.path(A$select_dir, "l2d_s3_select.tsv"))
  chk <- sel[sel$stratum == "check", , drop = FALSE]
  grid <- expand.grid(i = seq_len(nrow(chk)), arm = c("oracle", "default"), stringsAsFactors = FALSE)
  grid$dataset_id <- chk$dataset_id[grid$i]; grid$rate_id <- chk$rate_id[grid$i]
  stored_rec <- function(d, arm, rate) kn_l2d_read_rds(kn_l2d_record_file(A$run2_root, rate, kn_l2d_stored_id(d, arm)))

  if (A$mode == "source") {
    study <- Sys.getenv("KN_STUDY")
    recs <- lapply(seq_len(nrow(grid)), function(j) stored_rec(grid$dataset_id[j], grid$arm[j], grid$rate_id[j]))
    get1 <- function(f) vapply(recs, function(r) { v <- f(r); if (is.null(v) || !length(v)) NA_character_ else as.character(v[[1L]]) }, "")
    stored <- data.frame(dataset_id = grid$dataset_id, arm = grid$arm, library_hash = get1(function(r) r$library_hash), code_hash = get1(function(r) r$code_hash),
                         runner_hash = get1(function(r) r$runner_hash), method_hash = get1(function(r) r$method_hash), node = get1(function(r) r$node),
                         seed = get1(function(r) r$seed), seed_key = get1(function(r) r$seed_key), convergence = get1(function(r) r$convergence),
                         build_commit = get1(function(r) r$extra$build$remote_sha), as_alfak_seed = get1(function(r) r$extra$as_alfak_seed),
                         rng_kind = get1(function(r) paste(r$extra$rng$kind, collapse = "/")), stringsAsFactors = FALSE)
    items <- list(); add <- function(item, name, pass, detail) items[[length(items) + 1L]] <<- data.frame(item = item, name = name, pass = pass, detail = detail, stringsAsFactors = FALSE)
    # today's hashes, by the runner's own functions
    plug_e2 <- kn_run2_plugin("fit", "karst")
    today_files <- list(runner = kn_run2_runner_files(study), method = c(kn_run2_abs("R/kn_e2_plugins.R", study), kn_run2_abs(plug_e2$code_files, study)))
    hash_rows <- do.call(rbind, lapply(names(today_files), function(k) data.frame(hash = k, file = kn_l2d_rel(today_files[[k]], study),
                                                                                     sha256 = vapply(today_files[[k]], kn_l2d_sha256, ""), stringsAsFactors = FALSE)))
    lib2 <- file.path(A$stage2_lib, "karst")
    lib_today <- kn_l2d_library_hash(lib2)
    runner_today <- kn_run2_sha_text(vapply(today_files$runner, kn_l2d_sha256, ""))
    method_today <- kn_run2_sha_text(vapply(unique(today_files$method), kn_l2d_sha256, ""))
    code_today <- kn_run2_sha_text(c(runner_today, method_today, lib_today))
    add(1L, "one library_hash, equal to today's", length(unique(stored$library_hash)) == 1L && identical(unique(stored$library_hash), lib_today),
        sprintf("stored %s; today %s", paste(unique(stored$library_hash), collapse = ","), lib_today))
    d_now <- read.dcf(file.path(lib2, "DESCRIPTION")); d_base <- read.dcf(file.path(A$base_export, "DESCRIPTION"))
    desc_tab <- kn_l2d_description_compare(d_base, d_now)
    same_desc <- !any(desc_tab$status %in% c("differs", "missing"))
    kn_l2d_write_tsv(desc_tab, file.path(A$out, "l2d_s3_chk_source_description.tsv"))
    commit_ok <- all(is.na(stored$build_commit) | startsWith(stored$build_commit, "db9893c"))
    add(2L, "the stage-2 library is a build of db9893c1", same_desc && commit_ok, sprintf("DESCRIPTION: %d fields of the db9893c1 file equal after white space is normalised, %d differ, %d missing; %d fields added by the installation (l2d_s3_chk_source_description.tsv); build commit named in %d records",
                                                                                                    sum(desc_tab$status == "equal"), sum(desc_tab$status == "differs"), sum(desc_tab$status == "missing"), sum(desc_tab$status == "added"), sum(!is.na(stored$build_commit))))
    add(3L, "method_hash equals today's", all(stored$method_hash == method_today), sprintf("today %s", method_today))
    add(4L, "runner_hash and code_hash equal today's", all(stored$runner_hash == runner_today) && all(stored$code_hash == code_today), sprintf("runner today %s; code today %s", runner_today, code_today))
    key0 <- kn_l2d_key0(grid$dataset_id)
    add(5L, "seed_key is key0 and seed is seed0", all(stored$seed_key == key0) && all(as.integer(stored$seed) == kn_run2_seed(key0)), sprintf("%d of %d", sum(stored$seed_key == key0 & as.integer(stored$seed) == kn_run2_seed(key0)), nrow(stored)))
    add(6L, "convergence is 0 for all", all(stored$convergence == "0"), sprintf("%d of %d", sum(stored$convergence == "0"), nrow(stored)))
    kinds <- if (!is.null(A$node_kinds)) kn_l2d_read_tsv(A$node_kinds) else NULL
    stored$node_kind <- if (is.null(kinds)) NA_character_ else kinds$kind[match(stored$node, kinds$node)]
    add(7L, "node kinds of the stored fits known", !is.null(kinds) && !anyNA(stored$node_kind), if (is.null(kinds)) "no --node-kinds file: the kinds are not mapped yet" else sprintf("%d kinds", length(unique(stored$node_kind))))
    so2 <- kn_l2d_sha256(file.path(lib2, "libs", "karst.so")); so1 <- kn_l2d_sha256(file.path(A$study_lib, "karst", "libs", "karst.so"))
    add(8L, "karst.so of the study library equals stage 2's (reported, not a stop)", identical(so1, so2), sprintf("stage 2 %s; study %s", so2, so1))
    tab <- do.call(rbind, items)
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s3_chk_source.tsv"))
    kn_l2d_write_tsv(hash_rows, file.path(A$out, "l2d_s3_chk_source_files.tsv"))
    kn_l2d_write_tsv(stored, file.path(A$out, "l2d_s3_chk_source_records.tsv"))
    print(tab[, c("item", "name", "pass")])
    quit(status = if (all(tab$pass[tab$item %in% 1:7])) 0L else 1L)
  }
  if (A$mode == "modes") {
    rows <- list(); preds <- list()
    for (j in seq_len(nrow(grid))) {
      g <- grid[j, ]; if (g$arm != "oracle") next
      for (fm in KL2DC$forms) for (k in 0:4) {
        variant <- if (k == 0L) paste0("L2d-", fm) else sprintf("L2d-%s-m%d", fm, k)
        f <- kn_l2d_record_file(A$l2d_root, g$rate_id, kn_l2d_fit_id(g$dataset_id, "oracle", variant))
        r <- if (file.exists(f)) kn_l2d_read_rds(f) else NULL
        preds[[paste(g$dataset_id, fm, k)]] <- if (is.null(r) || is.null(r$prediction)) NULL else stats::setNames(as.numeric(r$prediction$fitness), as.character(r$prediction$karyotype))
        J <- if (is.null(r) || !identical(r$status, "ok")) NA_real_ else as.numeric(kn_l2d_get(r, "extra", "l2d", "objective"))
        if (length(J) != 1L || !is.finite(J)) J <- NA_real_
        rows[[length(rows) + 1L]] <- data.frame(dataset_id = g$dataset_id, form = fm, k = k, variant = variant, J = J, status = if (is.null(r)) "absent" else r$status,
                                                convergence = if (is.null(r)) NA_integer_ else r$convergence,
                                                structure_ok = if (is.null(r) || !identical(r$status, "ok")) NA else isTRUE(kn_l2d_get(r, "extra", "l2d", "structure_ok")), stringsAsFactors = FALSE)
      }
    }
    tab <- do.call(rbind, rows)
    # the structure check stops on every new fit (Tao's ruling): a mode fit (or a standard fit of this table) whose status is ok and whose structure_ok is not TRUE is a stop
    bad_struct <- which(tab$structure_ok %in% FALSE)
    if (length(bad_struct)) say("STOP: %d fit(s) failed the structure check: %s", length(bad_struct), paste(utils::head(paste(tab$dataset_id, tab$variant)[bad_struct], 6L), collapse = "; "))
    rd <- kn_l2d_modes_reading(tab)
    tab$J_standard <- rd$per$J_standard[match(paste(tab$dataset_id, tab$form), paste(rd$per$dataset_id, rd$per$form))]
    tab$lower <- tab$k > 0L & is.finite(tab$J) & is.finite(tab$J_standard) & (tab$J_standard - tab$J > KL2DC$lower_gap)
    # beside, not gating: for each lower start, the largest absolute difference of prediction$fitness over the nodes against the standard start
    tab$max_dfitness <- vapply(seq_len(nrow(tab)), function(i) {
      if (!tab$lower[i]) return(NA_real_)
      a <- preds[[paste(tab$dataset_id[i], tab$form[i], tab$k[i])]]; b <- preds[[paste(tab$dataset_id[i], tab$form[i], 0L)]]
      if (is.null(a) || is.null(b)) return(NA_real_)
      d <- abs(a - b[names(a)]); if (any(is.finite(d))) max(d[is.finite(d)]) else NA_real_
    }, 0)
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s3_chk_modes.tsv"))
    kn_l2d_write_tsv(cbind(rd$counts, stop = rd$stop, cannot_be_read = rd$cannot_be_read, message = rd$message), file.path(A$out, "l2d_s3_chk_modes_counts.tsv"))
    print(rd$counts); say("modes: %s", rd$message)
    quit(status = if (rd$stop || rd$cannot_be_read || length(bad_struct)) 1L else 0L)
  }
  if (A$mode == "times") {                                                     # 10.1 and 10.2: the stored cost of every pilot row; the first array's estimate
    arms_of <- function(a) strsplit(a, ",", fixed = TRUE)[[1L]]
    rows <- do.call(rbind, lapply(seq_len(nrow(sel)), function(i) data.frame(dataset_id = sel$dataset_id[i], rate_id = sel$rate_id[i], stratum = sel$stratum[i],
                                                                              arm = arms_of(sel$arms[i]), stringsAsFactors = FALSE)))
    key <- unique(rows[, c("dataset_id", "rate_id", "arm")])
    one <- lapply(seq_len(nrow(key)), function(i) {
      f <- kn_l2d_record_file(A$run2_root, key$rate_id[i], kn_l2d_stored_id(key$dataset_id[i], key$arm[i]))
      if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(data.frame(stored_seconds = NA_real_, stored_peak_memory = NA_real_, stored_tier = NA_character_, stored_node = NA_character_, stored_convergence = NA_integer_))
      r <- kn_l2d_read_rds(f)
      data.frame(stored_seconds = as.numeric(r$seconds), stored_peak_memory = as.numeric(r$peak_memory), stored_tier = as.character(r$memory_tier),
                 stored_node = as.character(r$node), stored_convergence = as.integer(r$convergence))
    })
    tab <- cbind(key, do.call(rbind, one), stringsAsFactors = FALSE)
    tab$strata <- vapply(seq_len(nrow(tab)), function(i) paste(sort(unique(rows$stratum[rows$dataset_id == tab$dataset_id[i] & rows$arm == tab$arm[i]])), collapse = ";"), "")
    cores <- NA_integer_
    if (!is.null(A$first_array) && file.exists(A$first_array)) {      # --first-array: the stored array's submit script (code), for its cores per task
      ln <- readLines(A$first_array, warn = FALSE); m <- regmatches(ln, regexpr("--cpus-per-task=[0-9]+", ln)); if (length(m)) cores <- as.integer(sub(".*=", "", m[[1L]]))
    }
    tab$stored_cores_per_task <- cores
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s3_stored_times.tsv"))
    ck <- tab[paste(tab$dataset_id, tab$arm) %in% paste(rep(chk$dataset_id, 2L), rep(c("oracle", "default"), each = nrow(chk))), , drop = FALSE]
    est <- data.frame(dataset_id = ck$dataset_id, arm = ck$arm, stored_tier = ck$stored_tier, est_seconds_first_array = 3 * ck$stored_seconds, stringsAsFactors = FALSE)
    kn_l2d_write_tsv(est, file.path(A$out, "l2d_s3_estimate_first_array.tsv"))
    say("stored times: %d rows, %d without a record; cores per task of the stored array: %s", nrow(tab), sum(is.na(tab$stored_seconds)), if (is.na(cores)) "not read" else cores)
    # each (data set, arm) of the check set has three fits in the first array (L2d-U0, -U1, -U2), each estimated at 3 x the stored seconds
    say("rebuild array (%d tasks, factor 1, stored tiers): CPU hours %.1f, longest task %.0f s", 3L * nrow(ck), sum(ck$stored_seconds, na.rm = TRUE) * 3 / 3600, max(c(0, ck$stored_seconds), na.rm = TRUE))
    say("first array (30 identity + 60 pilot-check fits = %d tasks, factor 3, stored tiers): longest task %.0f s, CPU hours %.1f; (data set, arm) pairs by stored tier: %s",
        3L * nrow(ck), max(c(0, 3 * ck$stored_seconds), na.rm = TRUE), 3 * sum(3 * ck$stored_seconds, na.rm = TRUE) / 3600,
        paste(names(table(ck$stored_tier)), as.vector(table(ck$stored_tier)), sep = ":", collapse = ", "))
    quit(status = 0L)
  }
  if (A$mode == "timing") {                                                    # 10.4 and 10.5: T_fit of the first array against the stored seconds
    st <- kn_l2d_read_tsv(file.path(A$out, "l2d_s3_stored_times.tsv"))
    rows <- list()
    for (j in seq_len(nrow(grid))) for (v in c("L2d-U0", "L2d-U1", "L2d-U2")) {
      g <- grid[j, ]; fid <- kn_l2d_fit_id(g$dataset_id, g$arm, v); f <- kn_l2d_record_file(A$l2d_root, g$rate_id, fid)
      if (!file.exists(f)) next
      r <- kn_l2d_read_rds(f); l2d <- r$extra$l2d
      t_post <- as.numeric(l2d$seconds_post); t_chk <- as.numeric(l2d$seconds_checks)
      s0 <- as.numeric(st$stored_seconds[st$dataset_id == g$dataset_id & st$arm == g$arm][1L])
      rows[[length(rows) + 1L]] <- data.frame(fit_id = fid, form = kn_l2d_form_of(r), dataset_id = g$dataset_id, arm = g$arm, seconds = r$seconds,
                                              seconds_post = t_post, seconds_checks = t_chk, t_fit = r$seconds - t_post - t_chk, stored_seconds = s0,
                                              ratio = (r$seconds - t_post - t_chk) / s0, peak_memory = r$peak_memory, memory_tier = r$memory_tier,
                                              node = r$node, record_bytes = file.info(f)$size, stringsAsFactors = FALSE)
    }
    tab <- do.call(rbind, rows)
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s3_timing.tsv"))
    med <- tapply(tab$ratio, tab$form, stats::median)
    say("median T_fit / stored seconds: %s", paste(names(med), signif(med, 4), sep = " ", collapse = "; "))
    # 10.5: the estimates of the mode check and of the pilot: stored seconds x the form's measured ratio + the median seconds_post; x 1.5 for a mode fit (C9)
    post_med <- stats::median(tab$seconds_post, na.rm = TRUE)
    est <- do.call(rbind, lapply(seq_len(nrow(st)), function(i) {
      s0 <- as.numeric(st$stored_seconds[i]); arms <- st$arm[i]
      pil <- if ((st$arm[i] == "oracle" || st$arm[i] == "default") && !grepl("check", st$strata[i])) data.frame(dataset_id = st$dataset_id[i], arm = arms, kind = "pilot", form = c("U1", "U2"), stringsAsFactors = FALSE) else NULL
      mod <- if (st$arm[i] == "oracle" && grepl("check", st$strata[i])) data.frame(dataset_id = st$dataset_id[i], arm = arms, kind = "modes", form = rep(KL2DC$forms, each = 4L), stringsAsFactors = FALSE) else NULL
      x <- rbind(pil, mod); if (is.null(x)) return(NULL)
      r <- med[x$form]; r[is.na(r)] <- stats::median(tab$ratio, na.rm = TRUE)
      x$stored_tier <- st$stored_tier[i]; x$est_seconds <- (s0 * as.numeric(r) + post_med) * ifelse(x$kind == "modes", 1.5, 1)
      x
    }))
    kn_l2d_write_tsv(est, file.path(A$out, "l2d_s3_estimates.tsv"))
    for (kd in c("modes", "pilot")) { e <- est[est$kind == kd, ]; say("estimate %s: %d fits, CPU hours %.1f, longest %.0f s; by stored tier: %s", kd, nrow(e), sum(e$est_seconds, na.rm = TRUE) / 3600, max(c(0, e$est_seconds), na.rm = TRUE),
                                                                    paste(names(table(e$stored_tier)), as.vector(table(e$stored_tier)), sep = ":", collapse = ", ")) }
    say("record size: median %.1f MB, largest %.1f MB", stats::median(tab$record_bytes) / 1e6, max(tab$record_bytes) / 1e6)
    quit(status = 0L)
  }
  if (A$mode == "gate") {                                                      # the gate file of step 3.9 (written only with --write): every planned check result must be there
    need <- c("l2d_s3_chk_source.tsv", "l2d_s3_chk_identity.tsv", "l2d_s3_chk_identity_nodes.tsv", "l2d_s3_chk_judged.tsv", "l2d_s3_chk_gradient.tsv", "l2d_s3_chk_laplace.tsv", "l2d_s3_chk_structure.tsv",
              "l2d_s3_chk_rebuild.tsv", "l2d_s3_chk_modes.tsv", "l2d_s3_chk_modes_counts.tsv")
    miss <- need[!file.exists(file.path(A$out, need))]
    if (length(miss)) { say("gate: not PASS, missing: %s", paste(miss, collapse = ", ")); quit(status = 1L) }
    n_chk <- length(unique(chk$dataset_id)); n_pairs <- 2L * n_chk
    rd <- function(f) kn_l2d_read_tsv(file.path(A$out, f))
    src <- rd("l2d_s3_chk_source.tsv"); idt <- rd("l2d_s3_chk_identity.tsv"); idn <- rd("l2d_s3_chk_identity_nodes.tsv"); jd <- rd("l2d_s3_chk_judged.tsv")
    gr <- rd("l2d_s3_chk_gradient.tsv"); lp <- rd("l2d_s3_chk_laplace.tsv"); st <- rd("l2d_s3_chk_structure.tsv"); rb <- rd("l2d_s3_chk_rebuild.tsv"); md <- rd("l2d_s3_chk_modes.tsv"); mc <- rd("l2d_s3_chk_modes_counts.tsv")
    # counts: every planned check fit has its row
    cnt <- list(source_items = length(unique(src$item[src$item %in% as.character(1:7)])) == 7L, identity_fits = length(unique(idt$fit_id)) == n_pairs && length(unique(idn$fit_id)) == n_pairs,
                compare_fits = all(as.integer(jd$fits) == n_pairs) && nrow(jd) == 9L, gradient_fits = length(unique(gr$fit_id)) == 3L * n_pairs, laplace_fits = length(unique(lp$fit_id)) == 3L * n_pairs,
                structure_fits = length(unique(st$fit_id)) == 3L * n_pairs, rebuild_fits = length(unique(rb$fit_id)) == 3L * n_pairs,
                modes_rows = nrow(md) == n_chk * 3L * 5L && sum(md$status == "absent") == 0L)
    ok_src <- all(src$pass[src$item %in% as.character(1:7)] == "TRUE")
    ok_idt <- all(idt$identical == "TRUE") && all(idn$kind_equal == "TRUE") && all(idn$cores_ok == "TRUE")
    ok_jd <- all(as.integer(jd$failed) == 0L)
    per <- stats::aggregate(pass ~ fit_id + judged, rb, function(x) all(x == "TRUE" | x == TRUE))
    ok_rb <- !any(as.logical(per$judged) & !per$pass)
    ok_md <- !any(mc$stop == "TRUE") && !any(mc$cannot_be_read == "TRUE") && !any(md$structure_ok == "FALSE")
    all_ok <- ok_src && ok_idt && ok_jd && ok_rb && ok_md && all(unlist(cnt))
    say("gate: source %s, identity (fields, node kind, cores) %s, gradient/Laplace/structure %s, rebuild %s, modes (J and structure) %s; planned results present: %s -> %s", ok_src, ok_idt, ok_jd, ok_rb, ok_md,
        paste(names(cnt), unlist(cnt), sep = "=", collapse = " "), if (all_ok) "PASS" else "not PASS")
    if (!all(unlist(cnt))) say("gate: missing results against the plan (%d check data sets: %d identity fits, %d compare fits, %d modes rows): %s", n_chk, n_pairs, 3L * n_pairs, n_chk * 15L, paste(names(cnt)[!unlist(cnt)], collapse = ", "))
    if (all_ok && !is.null(A$gate_file)) {
      bs <- kn_l2d_build_sha256(file.path(A$study_lib, "karst"))
      writeLines(c("PASS", paste0("build_sha256=", bs), format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")), A$gate_file)
      say("gate file written: %s (build_sha256 %s)", kn_l2d_rel(A$gate_file), bs)
    }
    quit(status = if (all_ok) 0L else 1L)
  }
  stop("mode ", A$mode, " is not implemented in this job", call. = FALSE)
}

# Run only when this file is the script of the Rscript call (the tests source it for its functions).
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_form_checks_Ver3.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) the strict guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_split_guard.R"))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_run2_lib.R"))
    argv <- commandArgs(trailingOnly = TRUE)
    mode <- if (length(argv)) argv[[1L]] else ""
    if (mode %in% c("source", "modes", "times", "timing", "gate")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_e2_plugins.R"))
    if (mode %in% c("rebuild", "rebuild_collect", "identity", "compare", "modes", "source", "times", "timing", "gate")) {
      if (mode == "rebuild") suppressPackageStartupMessages(loadNamespace("karst"))
      kn_split_guard_start()                                                           # (3) LAST setup step
      if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
      if (mode %in% c("rebuild", "rebuild_collect", "identity", "compare")) kn_l2d_checks_main(argv) else kn_l2d_checks_more(argv)
    } else stop("unknown mode ", mode, call. = FALSE)
  }
})
