# test_kn_l2d_s6_gradprobe.R -- tests of R/kn_l2d_s6_gradprobe.R (brief L2D_6.9a). Run: Rscript R/tests/test_kn_l2d_s6_gradprobe.R
# Needs no karst library: the probe core is tested on synthetic functions, the objective wiring on a fake objective and a fake namespace, the record path on fake records made
# here. The tests read no data set, population or fit of the study. Scratch under results_local/l2d_s6_gradprobe_test_tmp, removed at the end.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
Sys.setenv(KN_STUDY = STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(STUDY, "R", "kn_split_guard.R"))
source(file.path(STUDY, "R", "kn_run2_lib.R"))
source(file.path(STUDY, "R", "kn_l2d_s6_gradprobe.R"))
.res <- data.frame(test = character(0), pass = logical(0), stringsAsFactors = FALSE)
check <- function(name, cond, detail = "") {
  ok <- isTRUE(cond); .res[nrow(.res) + 1L, ] <<- list(name, ok)
  cat(sprintf("%s %-76s %s\n", if (ok) "ok  " else "FAIL", name, if (ok) detail else paste("<--", detail)))
  invisible(ok)
}
tmp <- file.path(STUDY, "results_local", "l2d_s6_gradprobe_test_tmp"); unlink(tmp, recursive = TRUE); dir.create(tmp, recursive = TRUE)

# ---- the guard ------------------------------------------------------------------------------------------------------------------------------
f_rds <- file.path(tmp, "plain.rds"); saveRDS(list(a = 1), f_rds)
before <- tryCatch({ kn_gp_read_rds(f_rds); "read" }, error = function(e) conditionMessage(e))
check("a record is not read before the split guard is started", grepl("split guard is not active", before, fixed = TRUE), before)
kn_split_guard_start()
check("the split guard is started", isTRUE(kn_split_guard_active()))
check("a record is read once the guard is started", identical(kn_gp_read_rds(f_rds)$a, 1))

# ---- the probe core on a smooth function ---------------------------------------------------------------------------------------------------
A <- matrix(c(2, 0.5, -0.3, 0.5, 1.5, 0.2, -0.3, 0.2, 3), 3L)
fs <- function(th) 0.5 * sum(th * (A %*% th)) + sin(th[1L]) * exp(th[2L] / 3) + th[3L]^3 / 5 + 40
gs <- function(th) as.numeric(A %*% th) + c(cos(th[1L]) * exp(th[2L] / 3), sin(th[1L]) * exp(th[2L] / 3) / 3, 0) + c(0, 0, 3 * th[3L]^2 / 5)
th0 <- c(0.3, -0.4, 0.7)
tab <- kn_gp_probe_point(fs, gs, th0, 1:3)
check("probe: one row per parameter, step and method", nrow(tab) == 3L * length(KGP$h) * 3L, sprintf("%d rows", nrow(tab)))
at <- function(m, h, p) tab[tab$method == m & tab$h == h & tab$param == p, "rel_diff"]
check("probe: central difference at 1e-4 agrees with the analytic gradient", all(sapply(1:3, function(p) at("central", 1e-4, p)) < 1e-7), format(max(sapply(1:3, function(p) at("central", 1e-4, p))), digits = 3))
check("probe: forward difference error is of the order of h", all(sapply(1:3, function(p) at("forward", 1e-6, p)) < 1e-5) && all(sapply(1:3, function(p) at("forward", 1e-2, p)) > 1e-4))
check("probe: Richardson beats the central difference at h = 1e-2 and 1e-3", all(sapply(1:3, function(p) at("richardson", 1e-2, p) < at("central", 1e-2, p) && at("richardson", 1e-3, p) < at("central", 1e-3, p))))
check("probe: Richardson recovers the gradient to 1e-9 at h = 1e-3", all(sapply(1:3, function(p) at("richardson", 1e-3, p)) < 1e-9), format(max(sapply(1:3, function(p) at("richardson", 1e-3, p))), digits = 3))
check("probe: no noise in a deterministic function", all(tab$f_bit_identical) && all(tab$g_bit_identical) && all(tab$f_range == 0) && all(tab$f_n == KGP$reps + 1L))
check("probe: rel_diff is |g - fd| / max(1, |g|) and the bound is 1e-4 * max(1, |g|)",
      isTRUE(all.equal(tab$rel_diff, abs(tab$g - tab$fd) / pmax(1, abs(tab$g)))) && isTRUE(all.equal(tab$bound, 1e-4 * pmax(1, abs(tab$g)))))
check("probe: the table has no split column and no verdict column", !any(grepl("split|pass|verdict", names(tab), ignore.case = TRUE)), paste(names(tab), collapse = ","))
tab2 <- kn_gp_probe_point(fs, gs, th0, 2L, hs = c(1e-3), reps = 3L)
check("probe: params and steps select the rows", nrow(tab2) == 3L && all(tab2$param == 2L) && all(tab2$f_n == 4L))

# ---- the probe core on a noisy function and on failures ------------------------------------------------------------------------------------
cnt <- 0L
fn <- function(th) { cnt <<- cnt + 1L; fs(th) + 1e-7 * sin(1e3 * cnt) }
tn <- kn_gp_probe_point(fn, gs, th0, 1L)
check("noise: the spread of f is reported and bit-identity is FALSE", !tn$f_bit_identical[1L] && tn$f_range[1L] > 1e-8 && tn$f_range[1L] < 3e-7, sprintf("range %.3g", tn$f_range[1L]))
cen <- function(h) tn[tn$method == "central" & tn$h == h, "rel_diff"]
check("noise: the central difference gets worse as h falls below the noise", cen(1e-6) > 100 * cen(1e-3), sprintf("%.2g at 1e-6, %.2g at 1e-3", cen(1e-6), cen(1e-3)))
check("noise: f_range_over_h is the spread divided by the step", isTRUE(all.equal(tn$f_range_over_h, tn$f_range / tn$h)))
fna <- function(th) if (th[1L] > 0.305) NA_real_ else fs(th)
tf <- kn_gp_probe_point(fna, gs, th0, 1L, hs = c(1e-2, 1e-3))
check("failures: a failed evaluation gives NA rows, not an error", any(is.na(tf$fd)) && any(is.finite(tf$fd)) && all(is.na(tf$rel_diff[is.na(tf$fd)])))

# ---- the wiring: closures fix the inner start before every evaluation and restore the state ------------------------------------------------------
env <- new.env(); env$par <- c(0.1, 0.2, 0.3); env$random <- 2:3; env$last.par <- c(9, 8, 7); env$fixed_calls <- 0L; env$fixed_u <- NULL; env$restored <- 0L
fake_obj <- function(label) list(env = env, fn = function(th) { if (is.null(env$fixed_u)) stop("inner start not fixed"); fs(th) }, gr = function(th) gs(th), label = label)
ns_fake <- list(
  sparse_joint_tmb_state = function(e) list(saved = TRUE),
  sparse_joint_restore_tmb_state = function(e, s) { e$restored <- e$restored + 1L; e$fixed_u <- NULL },
  sparse_joint_fix_inner_start = function(e, u) { e$fixed_calls <- e$fixed_calls + 1L; e$fixed_u <- u },
  sparse_joint_inner_mode = function(o, th) { o$env$last.par <- c(5, 6, 7); invisible(NULL) })
objs <- list(at_start = fake_obj("start"), at_mode = fake_obj("mode"), theta0 = th0, theta_hat = th0 + 0.1)
cl <- kn_gp_point_closures(objs, "mode", ns_fake)
check("wiring: the mode point uses theta_hat and the stored random effects as the inner start", identical(cl$theta, th0 + 0.1))
v <- cl$f_at(cl$theta); check("wiring: the inner start is fixed at u = par[random] before an evaluation", identical(env$fixed_u, c(0.2, 0.3)) && env$fixed_calls == 1L)
invisible(cl$g_at(cl$theta)); check("wiring: the same before a gradient", env$fixed_calls == 2L)
cl$restore(); check("wiring: TMB's state is restored", env$restored == 1L)
env$fixed_calls <- 0L
cs <- kn_gp_point_closures(objs, "start", ns_fake)
check("wiring: the start point uses theta0 and the inner mode found there (last.par[random])", identical(cs$theta, th0) && identical(env$last.par[env$random], c(6, 7)))
tp <- kn_gp_probe_point(cs$f_at, cs$g_at, cs$theta, 1L, hs = 1e-3, reps = 2L); cs$restore()
check("wiring: every evaluation of f and of g fixed the inner start", env$fixed_calls == 10L, sprintf("%d calls (f, g, 2 repeats of each, 4 for the one step)", env$fixed_calls))
check("wiring: a point other than mode or start is refused", inherits(tryCatch(kn_gp_point_closures(objs, "middle", ns_fake), error = function(e) e), "error"))

# ---- records, arguments, output ---------------------------------------------------------------------------------------------------------------
id1 <- "abm_karst__MD-G0p8-ctx-x1p3__S165214__lit1__T2-i2-d2__fit__karst__oracle__L2d-U3"
root <- file.path(tmp, "l2d_s6_fake"); dir.create(file.path(root, "fits", "karst", "rate_a"), recursive = TRUE); dir.create(file.path(root, "fits", "karst", "rate_b"))
rec <- list(state = list(fit = list(tag = "fit")), convergence = 0L,
            extra = list(l2d = list(form = "U3", checks = list(gradient = list(table = data.frame(point = c("mode", "mode"), param = 1:2, g = c(0.5, -0.25)))))))
saveRDS(rec, file.path(root, "fits", "karst", "rate_b", paste0(id1, ".rds")))
check("record: the rate folder is found by the file", grepl("rate_b", kn_gp_record_file(root, id1), fixed = TRUE))
check("record: a missing record is an error", inherits(tryCatch(kn_gp_record_file(root, paste0(id1, "x")), error = function(e) e), "error"))
fake_objectives <- function(fit) { stopifnot(identical(fit$tag, "fit")); objs }
res <- kn_gp_run_target(root, id1, "mode", 1:2, reps = 3L, ns = ns_fake, objectives = fake_objectives)
check("target: a record gives rows for the named parameters with form, arm and the check's stored g", nrow(res) == 2L * length(KGP$h) * 3L && all(res$form == "U3") && all(res$arm == "oracle") &&
        all(res$g_stored[res$param == 1L] == 0.5) && all(res$g_stored[res$param == 2L] == -0.25), sprintf("%d rows", nrow(res)))
check("target: the output has no split column", !("split" %in% names(res)))
f_out <- file.path(tmp, "out", KGP$table_file)
dir.create(dirname(f_out)); utils::write.table(res, f_out, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
hdr <- strsplit(readLines(f_out, n = 1L), "\t", fixed = TRUE)[[1L]]
check("target: the written table has no split column in its header", !("split" %in% hdr) && "rel_diff" %in% hdr && length(hdr) == ncol(res), paste(length(hdr), "columns"))
txt <- kn_gp_summary_lines(res, c("header line"), character(0))
check("summary: numbers only, one block per parameter, no verdict word", any(grepl("parameter 1:", txt, fixed = TRUE)) && any(grepl("parameter 2:", txt, fixed = TRUE)) &&
        !any(grepl("pass|fail|verdict", txt, ignore.case = TRUE)))
a <- kn_gp_args(c("--l2d-root", "x", "--fit", id1, "--point", "start", "--params", "2-3", "--fit", id1, "--reps", "5"))
check("args: repeated --fit groups with their point and parameters", nrow(a$targets) == 2L && a$targets$point[1L] == "start" && a$targets$params[1L] == "2-3" && a$targets$point[2L] == "mode" && a$reps == 5L)
check("args: no --fit gives the three fits of stop S-6b", nrow(kn_gp_args(c("--l2d-root", "x"))$targets) == 3L)
check("args: a bad id, point or option is refused", inherits(tryCatch(kn_gp_args(c("--fit", "../x")), error = function(e) e), "error") && inherits(tryCatch(kn_gp_args(c("--fit", id1, "--point", "end")), error = function(e) e), "error") &&
        inherits(tryCatch(kn_gp_args(c("--bogus")), error = function(e) e), "error"))
check("args: integer lists", identical(kn_gp_parse_ints("1,3-4"), c(1L, 3L, 4L)) && identical(kn_gp_parse_ints("2"), 2L))
check("the default targets are the three fits of the brief", identical(KGP$targets$point, c("mode", "start", "mode")) && all(grepl("__fit__karst__", KGP$targets$fit_id, fixed = TRUE)))

unlink(tmp, recursive = TRUE)
cat(sprintf("\n%d of %d tests passed\n", sum(.res$pass), nrow(.res)))
quit(status = if (all(.res$pass)) 0L else 1L)
