# kn_l2d_s6_gradprobe.R -- the targeted gradient probe for stop S-6b (line L2d, stage 6; brief L2D_6.9a).
# New file. Nothing else is changed. It reads three stored fit records (through the split guard) and rebuilds each fit's TMB objective EXACTLY as the gradient check of
# R/kn_l2d_s6_checks_Ver2.R does (kn_l2d_objectives(): the same sparse_joint_problem(fit$data, fit$settings), the same MakeADFun call with the fit's inner.control, the same point:
# the stored mode and scales, or the problem's starting values with the inner mode found by sparse_joint_inner_mode()), with the inner start fixed at the same u before every single
# evaluation of f and of g (sparse_joint_fix_inner_start), and TMB's state restored afterwards. For each parameter the check judged it reports the analytic g, forward and central
# differences at h = 1e-2 .. 1e-6, a Richardson estimate from the central differences at h and h/2, the objective's own noise (the spread of f over repeated evaluations at the
# point) and |g - fd| / max(1, |g|). Numbers only: no verdict word, no pass column.
#
#   Rscript R/kn_l2d_s6_gradprobe.R --l2d-root DIR [--out DIR] [--reps N] [--fit ID --point mode|start --params 1,2 ...]
# Without --fit the three fits of stop S-6b are probed:
#   1 abm_karst__MD-G0p8-ctx-x1p3__S165214__lit1__T2-i2-d2__fit__karst__oracle__L2d-U3   at the mode,  parameters 1-2
#   2 abm_karst__MD-G0p8-iso-x1p3__S165206__lit3__T2-i2-d2__fit__karst__default__L2d-U4b at the start, parameters 2-3
#   3 abm_karst__MD-G0p8-chr-x1p3__S165215__lit3__T2-i1-d3__fit__karst__default__L2d-U0   at the mode,  parameters 1-3   (the control Tao accepted at stage 3)
# --out defaults to <l2d-root>/tables. Writes l2d_s6_gradprobe.tsv (no `split` column) and l2d_s6_gradprobe_summary.txt there; an existing file is never overwritten.
# Needs the study library lib_l2d_form3 (karst with KnL2dBuild form3) first in R_LIBS, as the checks do. The functions below need no package: only kn_gp_main() does.

KGP <- list(
  version = "L2d s6 gradient probe Ver1 (brief L2D_6.9a)",
  h = c(1e-2, 1e-3, 1e-4, 1e-5, 1e-6),      # step sizes of the forward and central differences; the Richardson estimate at h uses the central differences at h and h/2
  reps = 7L,                                 # repeated evaluations of f and of g at the point (the objective's own noise)
  grad_tol = 1e-4,                           # the bound of the check, |g - fd| <= grad_tol * max(1, |g|) (amendment 3.3): printed as `bound`, never turned into a verdict
  methods = c("forward", "central", "richardson"),
  targets = data.frame(
    fit_id = c("abm_karst__MD-G0p8-ctx-x1p3__S165214__lit1__T2-i2-d2__fit__karst__oracle__L2d-U3",
               "abm_karst__MD-G0p8-iso-x1p3__S165206__lit3__T2-i2-d2__fit__karst__default__L2d-U4b",
               "abm_karst__MD-G0p8-chr-x1p3__S165215__lit3__T2-i1-d3__fit__karst__default__L2d-U0"),
    point = c("mode", "start", "mode"), params = c("1,2", "2,3", "1,2,3"), stringsAsFactors = FALSE),
  table_file = "l2d_s6_gradprobe.tsv", summary_file = "l2d_s6_gradprobe_summary.txt"
)

# ---- 1. The probe at one point (no package needed) -------------------------------------------------------------------------------------------
# `f_at(theta)` and `g_at(theta)` evaluate the objective and its analytic gradient with the inner start fixed (NA where they fail). Returns a data frame with one row per
# parameter in `params`, method and h: g, fd, abs_diff, rel_diff = |g - fd| / max(1, |g|), bound, and the noise of f (n, range, sd, bit-identical) and of g at the point.
kn_gp_probe_point <- function(f_at, g_at, theta, params = seq_along(theta), hs = KGP$h, reps = KGP$reps, grad_tol = KGP$grad_tol) {
  k <- length(theta)
  f0 <- f_at(theta); g <- g_at(theta)
  f_rep <- c(f0, vapply(seq_len(reps), function(i) f_at(theta), 0))
  g_rep <- cbind(g, vapply(seq_len(reps), function(i) g_at(theta), numeric(k)))        # k x (reps + 1)
  rng <- function(x) if (all(is.finite(x))) max(x) - min(x) else NA_real_
  f_range <- rng(f_rep); f_sd <- if (all(is.finite(f_rep))) stats::sd(f_rep) else NA_real_
  f_ident <- all(is.finite(f_rep)) && length(unique(f_rep)) == 1L
  rows <- list()
  for (i in params) {
    g_range <- rng(g_rep[i, ]); g_ident <- all(is.finite(g_rep[i, ])) && length(unique(g_rep[i, ])) == 1L
    for (h in hs) {
      e <- numeric(k); e[i] <- 1
      fp <- f_at(theta + h * e); fm <- f_at(theta - h * e); fp2 <- f_at(theta + h / 2 * e); fm2 <- f_at(theta - h / 2 * e)
      fwd <- (fp - f0) / h
      cen <- (fp - fm) / (2 * h)
      cen_half <- (fp2 - fm2) / h                                   # the central difference at h/2
      fd <- c(forward = fwd, central = cen, richardson = (4 * cen_half - cen) / 3)
      for (m in KGP$methods) {
        gi <- g[i]; d <- abs(gi - fd[[m]])
        rows[[length(rows) + 1L]] <- data.frame(param = i, method = m, h = h, g = gi, fd = fd[[m]], abs_diff = d, rel_diff = d / max(1, abs(gi)),
                                                bound = grad_tol * max(1, abs(gi)),
                                                f_at_point = f0, f_n = length(f_rep), f_range = f_range, f_sd = f_sd, f_bit_identical = f_ident,
                                                f_range_over_h = f_range / h, g_n = ncol(g_rep), g_range = g_range, g_bit_identical = g_ident, stringsAsFactors = FALSE)
      }
    }
  }
  do.call(rbind, rows)
}

# ---- 2. The objective of a fit at one point, as the check builds it -------------------------------------------------------------------------
# `ns`: the karst namespace (or, in the tests, a list with the same five functions). `obj`: kn_l2d_objectives(fit). Returns list(f_at, g_at, theta, restore): the closures fix the
# inner start at u before every evaluation, exactly as kn_l2d_fd_point() does; call restore() when done (TMB's state is put back).
kn_gp_point_closures <- function(obj, point, ns) {
  if (!(point %in% c("mode", "start"))) stop("the point must be mode or start: ", point, call. = FALSE)
  if (point == "mode") {
    o <- obj$at_mode; theta <- obj$theta_hat; u <- o$env$par[o$env$random]
  } else {
    o <- obj$at_start; theta <- obj$theta0
    ns$sparse_joint_inner_mode(o, theta)                                  # as the check: the inner mode at the problem's starting values
    u <- o$env$last.par[o$env$random]
  }
  env <- o$env
  state <- ns$sparse_joint_tmb_state(env)
  f_at <- function(th) { ns$sparse_joint_fix_inner_start(env, u); tryCatch(as.numeric(o$fn(th)), error = function(e) NA_real_) }
  g_at <- function(th) { ns$sparse_joint_fix_inner_start(env, u); tryCatch(as.numeric(o$gr(th)), error = function(e) rep(NA_real_, length(th))) }
  list(f_at = f_at, g_at = g_at, theta = theta, restore = function() ns$sparse_joint_restore_tmb_state(env, state))
}

# ---- 3. Arguments, ids, records ----------------------------------------------------------------------------------------------------------------
kn_gp_parse_ints <- function(s) {                        # "1,2" or "1-3" or "1,3-4"
  parts <- strsplit(s, ",", fixed = TRUE)[[1L]]
  out <- unlist(lapply(parts, function(p) {
    if (!grepl("^[0-9]+(-[0-9]+)?$", p)) stop("not an integer list: ", s, call. = FALSE)
    if (grepl("-", p, fixed = TRUE)) { ab <- as.integer(strsplit(p, "-", fixed = TRUE)[[1L]]); seq(ab[1L], ab[2L]) } else as.integer(p)
  }))
  sort(unique(out))
}
kn_gp_id_ok <- function(id) grepl("^[A-Za-z0-9][A-Za-z0-9_.+-]*$", id) && !grepl("/", id, fixed = TRUE)
# Repeated --fit ID [--point P] [--params LIST] groups; --l2d-root, --out, --reps once.
kn_gp_args <- function(a) {
  A <- list(l2d_root = NULL, out = NULL, reps = KGP$reps, targets = NULL); i <- 1L
  need <- function() { if (i == length(a)) stop("missing value after ", a[i], call. = FALSE); a[i + 1L] }
  while (i <= length(a)) {
    switch(a[i],
           "--l2d-root" = { A$l2d_root <- need(); i <- i + 2L },
           "--out" = { A$out <- need(); i <- i + 2L },
           "--reps" = { A$reps <- as.integer(need()); i <- i + 2L },
           "--fit" = { A$targets <- rbind(A$targets, data.frame(fit_id = need(), point = "mode", params = "", stringsAsFactors = FALSE)); i <- i + 2L },
           "--point" = { if (is.null(A$targets)) stop("--point before --fit", call. = FALSE); A$targets$point[nrow(A$targets)] <- need(); i <- i + 2L },
           "--params" = { if (is.null(A$targets)) stop("--params before --fit", call. = FALSE); A$targets$params[nrow(A$targets)] <- need(); i <- i + 2L },
           stop("unknown argument ", a[i], call. = FALSE))
  }
  if (is.null(A$targets)) A$targets <- KGP$targets
  if (is.na(A$reps) || A$reps < 2L) stop("--reps must be an integer of at least 2", call. = FALSE)
  if (!all(vapply(A$targets$fit_id, kn_gp_id_ok, NA))) stop("a fit id has a character outside [A-Za-z0-9_.+-]", call. = FALSE)
  if (!all(A$targets$point %in% c("mode", "start"))) stop("--point is mode or start", call. = FALSE)
  A
}
# A record is read only after the split guard is checked (as kn_l2d_read_rds() of the checks does).
kn_gp_read_rds <- function(f) {
  if (!exists("kn_split_guard_active", mode = "function") || !isTRUE(kn_split_guard_active()))
    stop("kn_gp: the split guard is not active (source R/kn_split_guard.R and call kn_split_guard_start() last in the setup)", call. = FALSE)
  readRDS(f)
}
# The record of a fit: <root>/fits/karst/<rate id>/<fit id>.rds (kn_run2_out_file's layout); the rate folder is found by looking for the file.
kn_gp_record_file <- function(l2d_root, fit_id) {
  base <- file.path(l2d_root, "fits", "karst")
  rates <- list.dirs(base, recursive = FALSE, full.names = FALSE)
  hit <- file.path(base, rates, paste0(fit_id, ".rds"))
  hit <- hit[file.exists(hit)]
  if (length(hit) != 1L) stop(sprintf("expected one record of %s under %s, found %d", fit_id, base, length(hit)), call. = FALSE)
  hit
}
kn_gp_arm_of <- function(fit_id) { p <- strsplit(fit_id, "__", fixed = TRUE)[[1L]]; if (length(p) >= 2L) p[length(p) - 1L] else NA_character_ }

# ---- 4. One target: record -> objective -> probe -----------------------------------------------------------------------------------------------
# The check's own stored table (extra$l2d$checks$gradient$table) gives g_stored: the g the check printed for the same point and parameter (a consistency number only).
kn_gp_run_target <- function(l2d_root, fit_id, point, params, reps, ns = NULL, objectives = NULL) {
  if (is.null(ns)) ns <- kn_l2d_ns()
  if (is.null(objectives)) objectives <- kn_l2d_objectives
  rec <- kn_gp_read_rds(kn_gp_record_file(l2d_root, fit_id))
  fit <- rec$state$fit
  if (is.null(fit)) stop("the record holds no stored fit (state$fit)", call. = FALSE)
  obj <- objectives(fit)
  cl <- kn_gp_point_closures(obj, point, ns)
  on.exit(cl$restore(), add = TRUE)
  par <- if (length(params)) params else seq_along(cl$theta)
  if (!all(par %in% seq_along(cl$theta))) stop(sprintf("parameters %s are not all of 1..%d", paste(par, collapse = ","), length(cl$theta)), call. = FALSE)
  t0 <- proc.time()[["elapsed"]]
  tab <- kn_gp_probe_point(cl$f_at, cl$g_at, cl$theta, par, KGP$h, reps)
  st <- tryCatch(rec$extra$l2d$checks$gradient$table, error = function(e) NULL)
  gs <- vapply(seq_len(nrow(tab)), function(j) {
    if (is.null(st)) return(NA_real_)
    m <- which(st$point == point & st$param == tab$param[j]); if (length(m)) as.numeric(st$g[m[1L]]) else NA_real_
  }, 0)
  form <- tryCatch({ f <- rec$extra$l2d$form; if (is.null(f)) "U0" else if (identical(f, "U4")) rec$extra$l2d$setting else f }, error = function(e) NA_character_)
  conv <- tryCatch(as.integer(rec$convergence), error = function(e) NA_integer_)
  cbind(data.frame(fit_id = fit_id, form = form, arm = kn_gp_arm_of(fit_id), convergence = conv, point = point, stringsAsFactors = FALSE), tab,
        data.frame(g_stored = gs, seconds = proc.time()[["elapsed"]] - t0, stringsAsFactors = FALSE))
}

# ---- 5. The text summary (numbers only) ---------------------------------------------------------------------------------------------------------
kn_gp_summary_lines <- function(tab, header = character(0), errors = character(0)) {
  fmt <- function(x) ifelse(is.na(x), "NA", formatC(x, format = "e", digits = 3))
  out <- c(KGP$version, header, "", "rel = |g - fd| / max(1, |g|); noise = spread of f (max - min) over the repeated evaluations at the point; the bound of the check is 1e-4 * max(1, |g|).", "")
  if (!is.null(tab) && nrow(tab)) for (fid in unique(tab$fit_id)) {
    t1 <- tab[tab$fit_id == fid, , drop = FALSE]
    out <- c(out, paste0("fit ", fid), sprintf("  form %s, arm %s, convergence %s, point %s", t1$form[1L], t1$arm[1L], t1$convergence[1L], t1$point[1L]))
    for (p in unique(t1$param)) {
      t2 <- t1[t1$param == p, , drop = FALSE]
      out <- c(out, sprintf("  parameter %d: g %s (stored by the check %s); f at the point %s; f noise: %d evaluations, range %s, sd %s, bit-identical %s; g noise: range %s, bit-identical %s",
                            p, fmt(t2$g[1L]), fmt(t2$g_stored[1L]), formatC(t2$f_at_point[1L], digits = 12, format = "g"), t2$f_n[1L], fmt(t2$f_range[1L]), fmt(t2$f_sd[1L]),
                            t2$f_bit_identical[1L], fmt(t2$g_range[1L]), t2$g_bit_identical[1L]))
      out <- c(out, "      h       forward fd     rel       central fd     rel       richardson fd  rel       noise/h")
      for (h in unique(t2$h)) {
        r <- function(m) t2[t2$h == h & t2$method == m, , drop = FALSE]
        out <- c(out, sprintf("      %-7s %-14s %-9s %-14s %-9s %-14s %-9s %s", format(h, scientific = TRUE), fmt(r("forward")$fd), fmt(r("forward")$rel_diff), fmt(r("central")$fd),
                              fmt(r("central")$rel_diff), fmt(r("richardson")$fd), fmt(r("richardson")$rel_diff), fmt(r("forward")$f_range_over_h)))
      }
      for (m in KGP$methods) {
        r <- t2[t2$method == m & is.finite(t2$rel_diff), , drop = FALSE]
        out <- c(out, if (nrow(r)) { b <- r[which.min(r$rel_diff), ]; sprintf("      smallest rel, %s: %s at h %s", m, fmt(b$rel_diff), format(b$h, scientific = TRUE)) } else sprintf("      smallest rel, %s: none finite", m))
      }
      out <- c(out, "")
    }
  }
  if (length(errors)) out <- c(out, "targets that could not be probed:", errors)
  out
}

# ---- 6. The job ---------------------------------------------------------------------------------------------------------------------------------------
kn_gp_main <- function(argv) {
  A <- kn_gp_args(argv)
  if (is.null(A$l2d_root)) stop("--l2d-root is required", call. = FALSE)
  out <- if (is.null(A$out)) file.path(A$l2d_root, "tables") else A$out
  f_tab <- file.path(out, KGP$table_file); f_txt <- file.path(out, KGP$summary_file)
  if (file.exists(f_tab) || file.exists(f_txt)) stop("refused: ", f_tab, " or ", f_txt, " exists (never overwritten)", call. = FALSE)
  kn_run2_assert_guard()
  rows <- list(); errors <- character(0)
  for (j in seq_len(nrow(A$targets))) {
    tg <- A$targets[j, ]
    params <- if (nzchar(tg$params)) kn_gp_parse_ints(tg$params) else integer(0)
    cat(sprintf("probe %s, point %s, parameters %s\n", tg$fit_id, tg$point, if (length(params)) paste(params, collapse = ",") else "all"))
    r <- tryCatch(kn_gp_run_target(A$l2d_root, tg$fit_id, tg$point, params, A$reps), error = function(e) e)
    if (inherits(r, "error")) { errors <- c(errors, sprintf("  %s (%s): %s", tg$fit_id, tg$point, conditionMessage(r))); cat("  error: ", conditionMessage(r), "\n", sep = ""); next }
    rows[[length(rows) + 1L]] <- r
  }
  tab <- if (length(rows)) do.call(rbind, rows) else NULL
  build <- tryCatch(kn_l2d_build_sha256(), error = function(e) NA_character_)
  header <- c(sprintf("l2d root %s", kn_l2d_rel(A$l2d_root)), sprintf("build_sha256 %s; node %s; R %s; repeated evaluations %d", build, Sys.info()[["nodename"]], getRversion(), A$reps))
  if (!is.null(tab)) kn_l2d_write_tsv(tab, f_tab)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  writeLines(kn_gp_summary_lines(tab, header, errors), f_txt)
  cat(sprintf("wrote %s (%d rows) and %s\n", kn_l2d_rel(f_tab), if (is.null(tab)) 0L else nrow(tab), kn_l2d_rel(f_txt)))
  invisible(length(errors) == 0L)
}

# Run only when this file is the script of the Rscript call (the tests source it for its functions).
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s6_gradprobe.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) the strict guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_split_guard.R"))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_run2_lib.R"))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_s6_checks_Ver2.R"))          # KL2DC, kn_l2d_objectives (the check's own rebuild), kn_l2d_write_tsv
    suppressPackageStartupMessages(loadNamespace("karst"))
    kn_l2d_assert_library()                                                           # the study build of stage 6 (KnL2dBuild form3) from lib_l2d_form3
    kn_split_guard_start()                                                            # (3) LAST setup step
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    ok <- kn_gp_main(commandArgs(trailingOnly = TRUE))
    quit(status = if (isTRUE(ok)) 0L else 1L)
  }
})
