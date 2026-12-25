# Tests of R/kn_l2d_cpl_second.R (step C.8, agent L2D_C.8s): the second computation of the coupling, from design/D2d_COUPLING_r2.md 2.2 and 4.4.
#
#   Rscript R/tests/test_kn_l2d_cpl_second.R [--build DIR]          run from the study folder
#   DIR (default results_local/l2d_cpl_second/b2): holds lib_l2d_cpl_code, lib_l2d_cpl_rvsim, lib_l2d_cpl_measure (built by R/kn_l2d_cpl_build_Ver2.R)
#
# Synthetic landscape only (calibration seed 160001). No population, data set or fit is read. The job-form runs use a fresh `Rscript --vanilla`
# process and relative paths from the study folder. Run it under the line's Mac R lock. Exit 0 only if every check passes.
args <- commandArgs(trailingOnly = TRUE)
self <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(self), "..", ".."))
setwd(study)
Sys.setenv(KN_STUDY = study)
bi <- match("--build", args); bdir <- if (!is.na(bi)) args[bi + 1L] else file.path("results_local", "l2d_cpl_second", "b2")
scratch <- file.path("results_local", "l2d_cpl_second", "test")

# ---- fixture mode (fresh process): the calibration landscape and its table ------------------------------------------------------------
if ("--fixture" %in% args) {
  Sys.setenv(KN_CPL_CODE = file.path(bdir, "lib_l2d_cpl_code"), RVSIM_LIB = file.path(bdir, "lib_l2d_cpl_rvsim"), KN_CPL_MEASURE_LIB = file.path(bdir, "lib_l2d_cpl_measure"))
  source(file.path(study, "R", "kn_l2d_cpl_task_common_Ver2.R"))
  source(file.path(study, "R", "kn_l2d_cpl_landscape.R"))
  source(file.path(study, "R", "kn_run2_lib.R"))
  source(file.path(study, "R", "kn_l2d_cpl_tables_Ver2.R"))
  kn_l2d_cpl_load_kernel()
  n <- as.integer(args[match("--n-solve", args) + 1L]); out <- args[match("--fixture", args) + 1L]
  S <- 160001L
  xs <- list(kn_cpl_landscape(S, -0.25, n_solve = n), kn_cpl_landscape(S, "str", n_solve = n))
  ids <- c(kn_cpl_landscape_id(kn_cpl_condition_id("m0p25", FALSE), S), kn_cpl_landscape_id(kn_cpl_condition_id("str", FALSE), S))
  rows <- do.call(rbind, lapply(seq_along(xs), function(i) cbind(kn_cpl_record_row(xs[[i]], ids[i]), base_seed = S, split = "development", stringsAsFactors = FALSE)))
  rows$cpl_level <- sprintf("%.17g", rows$cpl_level); rows$cpl_measured <- sprintf("%.17g", rows$cpl_measured)
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(rows, out, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  # the constructor's sampler and the second code's sampler draw the same karyotypes
  source(file.path(study, "R", "kn_l2d_cpl_second.R"))
  lo <- rep(1L, 22L); hi <- rep(8L, 22L)
  same <- identical(kn_cpl_region(300L, 4L, "cpl|160001|solve", lo, hi), kn2_region(300L, 4L, "cpl|160001|solve", lo, hi))
  writeLines(if (same) "SAMPLER_SAME" else "SAMPLER_DIFFERENT", file.path(dirname(out), "sampler.txt"))
  cat("fixture written\n")
  quit(status = 0L)
}

fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
near <- function(a, b, tol = 1e-12) isTRUE(abs(a - b) <= tol)

# ---- 1. hand-computed cases of 2.2 -----------------------------------------------------------------------------------------------------
rv_fitness <- function(ls, X, style) 0.1 * (X[, 1L] + 2 * X[, 2L]) - 0.5      # mock evaluator: f(2, 2) = 0.1, f(1, 2) = 0, f(2, 1) = -0.1
source(file.path(study, "R", "kn_l2d_cpl_second.R"))

# (a) six unit chromosomes, odd number (5) of other chromosomes: g = 1..6, l = 0. Written out in the log; the sums are -25 and 66.
g6 <- matrix(1:6, 1L); l6 <- matrix(0, 1L, 6L)
m <- kn2_coupling(g6, l6)
ok(near(m[["cpl"]], -25 / 66) && m[["n_units"]] == 6, sprintf("six units, odd number of others: cpl = -25/66 (%.6f), 6 units", m[["cpl"]]))
# (b) five unit chromosomes, even number (4) of others: g = 1..5, l = 5..1: every unit has both levels equal 3; cpl = slope = cor = -1, variance ratio 1
g5 <- matrix(1:5, 1L); l5 <- matrix(5:1, 1L)
m <- kn2_coupling(g5, l5)
ok(near(m[["cpl"]], -1) && near(m[["cpl_slope"]], -1) && near(m[["cpl_cor"]], -1) && near(m[["var_ratio"]], 1) && m[["n_units"]] == 5,
   "five units, even number of others: cpl = slope = cor = -1, variance ratio 1")
# (c) a sixth chromosome that is not a unit (NA) changes nothing; it is in neither half
g5n <- cbind(g5, NA_real_); l5n <- cbind(l5, NA_real_)
m2 <- kn2_coupling(g5n, l5n)
ok(identical(unname(m2), unname(m)), "a chromosome that is not a unit is in neither half and counts for nothing")
ok(kn2_coupling(rbind(g5, g5n[, 1:5]), rbind(l5, l5n[, 1:5]))[["n_units"]] == 10, "two karyotypes: the units add up (10)")
# (d) a half with fewer than 3 sides: four unit chromosomes leave three others, the second half has one chromosome (2 sides): no unit counts
m <- kn2_coupling(g5[, 1:4, drop = FALSE], l5[, 1:4, drop = FALSE])
ok(m[["n_units"]] == 0L && is.nan(m[["cpl"]]), "four unit chromosomes: a half has 2 sides, no unit counts (n_units 0, cpl NaN)")
# (e) f at or below 0, and bounds: the mock evaluator on two chromosomes
Xt <- rbind(c(2L, 2L), c(3L, 3L), c(8L, 3L))
s <- kn2_steps(NULL, Xt, rep(1L, 2L), rep(8L, 2L))
r <- function(f) log1p(0.1 * f) / 0.1
ok(all(is.na(s$g[1L, ])) && all(is.na(s$l[1L, ])), "f(x) > 0 but a neighbour at f <= 0 (0 and -0.1): chromosome is not a unit")
ok(near(s$g[2L, 1L], r(0.5) - r(0.4)) && near(s$l[2L, 1L], r(0.3) - r(0.4)) && near(s$g[2L, 2L], r(0.6) - r(0.4)) && near(s$l[2L, 2L], r(0.2) - r(0.4)), "unit steps are the differences of the true rates log(1 + 0.1 f) / 0.1")
ok(is.na(s$g[3L, 1L]) && is.na(s$l[3L, 1L]) && !is.na(s$g[3L, 2L]), "a neighbour outside the bounds (copy number 9) makes the chromosome no unit; the other chromosome stays one")
Xz <- rbind(c(1L, 1L)); sz <- kn2_steps(NULL, Xz, rep(1L, 2L), rep(8L, 2L))
ok(all(is.na(sz$g)) && all(is.na(sz$l)), "at the lower bound the loss neighbour is outside: no unit")
rv_fitness <- function(ls, X, style) rep(-0.05, nrow(X))
sn <- kn2_steps(NULL, rbind(c(3L, 3L)), rep(1L, 2L), rep(8L, 2L))
ok(all(is.na(sn$g)) && all(is.na(sn$l)), "f at x at or below 0: no unit")
ok(near(kn2_rate(0), 0) && near(kn2_rate(1), log(1.1) / 0.1), "rate formula")

# ---- 2. codetools: the functions of the file use no global that the file or the study does not define --------------------------------------
env <- new.env(); sys.source(file.path(study, "R", "kn_l2d_cpl_second.R"), envir = env)
allowed_extra <- c("kn_rng_save", "kn_rng_restore", "kn_set_seed", "rv_fitness", "kn_l2d_cpl_landscape_from_row", "kn_split_guard_start", "KN_STUDY")
fns <- ls(env, pattern = "^kn2_")
gl <- unique(unlist(lapply(fns, function(f) codetools::findGlobals(get(f, envir = env), merge = FALSE)$functions)))
gv <- unique(unlist(lapply(fns, function(f) codetools::findGlobals(get(f, envir = env), merge = FALSE)$variables)))
undefined <- setdiff(c(gl, gv), c(ls(env), allowed_extra, ls(baseenv()), ls(asNamespace("stats")), ls(asNamespace("utils")), "T", "F"))
ok(!length(undefined), paste0("codetools::findGlobals: every global of the file's functions is defined (", if (length(undefined)) paste(undefined, collapse = ", ") else "none missing", ")"))

# ---- 3. job form: a fresh Rscript --vanilla process, relative paths ---------------------------------------------------------------------------
rscript <- file.path(R.home("bin"), "Rscript")
unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
envv <- c(paste0("KN_STUDY=", study), paste0("KN_CPL_CODE=", file.path(bdir, "lib_l2d_cpl_code")), paste0("RVSIM_LIB=", file.path(bdir, "lib_l2d_cpl_rvsim")),
          paste0("KN_OUT=", file.path("results_local", "l2d_cpl_second", "out")), paste0("KN_CPL_MEASURE_LIB=", file.path(bdir, "lib_l2d_cpl_measure")))
sh <- function(a) { o <- suppressWarnings(system2(rscript, c("--vanilla", a), env = envv, stdout = TRUE, stderr = TRUE)); st <- attr(o, "status"); list(status = if (is.null(st)) 0L else st, out = o) }
tab <- file.path(scratch, "landscapes.tsv")
t0 <- Sys.time()
fx <- sh(c(shQuote(file.path("R", "tests", "test_kn_l2d_cpl_second.R")), "--build", bdir, "--fixture", tab, "--n-solve", "2000"))
ok(fx$status == 0L && file.exists(tab), sprintf("the calibration table (seed 160001, 2 landscapes, 2000 karyotypes) is made (%.0f s)", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
if (file.exists(tab)) {
  ok(identical(readLines(file.path(scratch, "sampler.txt")), "SAMPLER_SAME"), "the second code's region sampler draws the constructor's karyotypes from the same key")
  run <- function(table, outdir, extra = character(0)) sh(c(file.path("R", "kn_l2d_cpl_second.R"), "run", table, "--out", outdir, extra))
  t0 <- Sys.time(); r1 <- run(tab, file.path(scratch, "good"))
  ok(r1$status == 0L && file.exists(file.path(scratch, "good", "second_part_1_of_1.tsv")), sprintf("job form run: exit 0 and the part file (%.0f s)", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  cat(paste0("   ", r1$out[grepl("kn_l2d_cpl_second", r1$out)]), sep = "\n")
  if (file.exists(file.path(scratch, "good", "second_part_1_of_1.tsv"))) {
    d <- utils::read.delim(file.path(scratch, "good", "second_part_1_of_1.tsv"), stringsAsFactors = FALSE)
    ok(nrow(d) == 2L && all(abs(d$d_stored) < 1e-9) && all(d$status == "ok"), sprintf("both landscapes agree with the stored value to 1e-9 (largest %.2g)", max(abs(d$d_stored))))
    ok(abs(d$d_set[d$cpl_level_id == "m0p25"]) <= 0.001 && is.na(d$d_set[d$cpl_level_id == "str"]), sprintf("the solved level is within 0.001 of the set level (%.5f); str has no set level", d$d_set[d$cpl_level_id == "m0p25"]))
    ok(all(d$n_units > 1000) && all(abs(d$slope_own - d$slope_stored) < 1e-9 & abs(d$cor_own - d$cor_stored) < 1e-9 & abs(d$vr_own - d$vr_stored) < 1e-9), sprintf("units: %s; slope, correlation and variance ratio equal the stored ones to 1e-9", paste(d$n_units, collapse = " ")))
    # made to fail: a stored value changed by 1e-8, a set level off by 0.002
    tt <- utils::read.delim(tab, stringsAsFactors = FALSE, colClasses = "character")
    t1 <- tt; t1$cpl_measured[1L] <- sprintf("%.17g", as.numeric(t1$cpl_measured[1L]) + 1e-8); utils::write.table(t1, file.path(scratch, "t_stored.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    sgn <- sign(d$d_set[d$cpl_level_id == "m0p25"]); if (sgn == 0) sgn <- 1
    t2 <- tt; t2$cpl_level[1L] <- sprintf("%.17g", as.numeric(t2$cpl_level[1L]) - sgn * 0.002); utils::write.table(t2, file.path(scratch, "t_set.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    t3 <- tt; t3$cpl_measured[2L] <- sprintf("%.17g", as.numeric(t3$cpl_measured[2L]) + 1e-8); utils::write.table(t3, file.path(scratch, "t_str.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    for (k in c("stored", "set", "str")) run(file.path(scratch, paste0("t_", k, ".tsv")), file.path(scratch, paste0("bad_", k)))
    f1 <- utils::read.delim(file.path(scratch, "bad_stored", "second_part_1_of_1.tsv"), stringsAsFactors = FALSE)
    f2 <- utils::read.delim(file.path(scratch, "bad_set", "second_part_1_of_1.tsv"), stringsAsFactors = FALSE)
    f3 <- utils::read.delim(file.path(scratch, "bad_str", "second_part_1_of_1.tsv"), stringsAsFactors = FALSE)
    ok(f1$status[1L] == "FAIL" && f1$status[2L] == "ok", "made to fail: a stored value changed by 1e-8 fails that landscape only")
    ok(f2$status[1L] == "FAIL" && abs(f2$d_set[1L]) > 0.001, sprintf("made to fail: a set level off by 0.002 fails (difference %.5f)", f2$d_set[1L]))
    ok(f3$status[2L] == "FAIL", "made to fail: a str landscape is compared with the stored value too (1e-8 off fails)")
    # parts and summary
    p1 <- run(tab, file.path(scratch, "parts"), c("--part", "1", "--of", "2")); p2 <- run(tab, file.path(scratch, "parts"), c("--part", "2", "--of", "2"))
    ok(p1$status == 0L && p2$status == 0L && all(file.exists(file.path(scratch, "parts", c("second_part_1_of_2.tsv", "second_part_2_of_2.tsv")))), "parts 1 of 2 and 2 of 2 each write their own file")
    ok(nrow(utils::read.delim(file.path(scratch, "parts", "second_part_1_of_2.tsv"))) == 1L, "each part holds one of the two landscapes")
    ok(run(tab, file.path(scratch, "parts"), c("--part", "1", "--of", "2"))$status != 0L, "a part file is never overwritten")
    sm <- function(root, out, verdict) sh(c(file.path("R", "kn_l2d_cpl_second.R"), "summary", tab, "--root", root, "--out", out, "--verdict", verdict))
    s1 <- sm(file.path(scratch, "parts"), file.path(scratch, "sum_good"), file.path(scratch, "verdict_good.txt"))
    ok(s1$status == 0L && identical(readLines(file.path(scratch, "verdict_good.txt"))[1L], "PASS"), "summary of the two good parts: verdict line 1 is PASS")
    cat(paste0("   ", s1$out[grepl("kn_l2d_cpl_second", s1$out)]), sep = "\n")
    s2 <- sm(file.path(scratch, "bad_set"), file.path(scratch, "sum_bad"), file.path(scratch, "verdict_bad.txt"))
    ok(identical(readLines(file.path(scratch, "verdict_bad.txt"))[1L], "FAIL"), "summary of the failing run: verdict line 1 is FAIL")
    s3 <- sm(file.path(scratch, "parts"), file.path(scratch, "sum_good"), file.path(scratch, "verdict_good.txt"))
    ok(s3$status != 0L, "the summary and the verdict file are never overwritten")
    unlink(file.path(scratch, "parts", "second_part_2_of_2.tsv"))
    s4 <- sm(file.path(scratch, "parts"), file.path(scratch, "sum_part"), file.path(scratch, "verdict_part.txt"))
    ok(s4$status != 0L && !file.exists(file.path(scratch, "verdict_part.txt")), "a missing part stops the summary (no verdict written)")
    sb <- file.path(scratch, "part_only"); dir.create(sb); file.copy(file.path(scratch, "parts", "second_part_1_of_2.tsv"), file.path(sb, "second_part_1_of_1.tsv"))
    s5 <- sm(sb, file.path(scratch, "sum_miss"), file.path(scratch, "verdict_miss.txt"))
    ok(identical(readLines(file.path(scratch, "verdict_miss.txt"))[1L], "FAIL"), "a landscape of the table missing from the parts: FAIL")
  }
}
cat(sprintf("\n%s: %d check(s) failed\n", if (fails == 0L) "ALL PASS" else "FAILED", fails))
quit(status = if (fails == 0L) 0L else 1L)
