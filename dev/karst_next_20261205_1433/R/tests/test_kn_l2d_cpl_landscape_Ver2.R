# Tests of step C.3 (L2d, stage C): the landscape patch, the R constructor, the build, the old-path gate and the law gate.
# Ver2 of R/tests/test_kn_l2d_cpl_landscape.R (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the build script Ver2 (absolute destinations), nothing else.   # L2D_C.6afix
# design/D2d_COUPLING_r2.md 4, 11.0, 11.1, 11.2, 12.1, 15.1 to 15.3, 15.7.
#
#   Rscript R/tests/test_kn_l2d_cpl_landscape_Ver2.R [--reuse DIR]   # L2D_C.6afix
#
# Synthetic numbers and truth only: landscapes of the calibration seeds 160001 to 160030. No population of the design, no
# data set, no fit, no table of the study is read (the one exception: the split guard reads the design tables itself when the
# gate script starts it, as any guarded script does; nothing of them is printed). Tables with a `split` column made here are
# read only through the guard, in the gate scripts.
# --reuse DIR: a folder with code_old, lib_old, code_new, lib_new from an earlier run; else the four are built in a temp folder.
# Run it under the line's Mac R lock (one heavy R process). Exit status 0 only if every check passes.
args <- commandArgs(FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
tmp_root <- normalizePath(tempdir())
Sys.setenv(KN_ALLOW = paste(c(Sys.getenv("KN_ALLOW", ""), tmp_root, tempdir()), collapse = ":"))   # the guard (kn_launch.R) allows the temp folder of this run
targs <- commandArgs(trailingOnly = TRUE)
reuse <- if (length(targs) >= 2L && targs[1L] == "--reuse") normalizePath(targs[2L]) else Sys.getenv("KN_CPL_TEST_DIR", "")
rscript <- file.path(R.home("bin"), "Rscript")
sub_env <- c(paste0("KN_STUDY=", study), paste0("KN_ALLOW=", tmp_root))

fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
err_of <- function(expr) { e <- tryCatch({ expr; NULL }, error = function(e) e); if (is.null(e)) NULL else e }
refuses <- function(expr, pattern) { e <- err_of(expr); !is.null(e) && grepl(pattern, conditionMessage(e), fixed = TRUE) }

source(file.path(study, "R", "kn_l2d_cpl_patch_lib.R"))

# ---- 0. the code copies and libraries -------------------------------------------------------------------------
tdir <- if (nzchar(reuse) && dir.exists(file.path(reuse, "lib_new"))) reuse else file.path(tempdir(), "cpl_test_build")
code_old <- file.path(tdir, "code_old"); lib_old <- file.path(tdir, "lib_old"); code_new <- file.path(tdir, "code_new"); lib_new <- file.path(tdir, "lib_new")
if (!dir.exists(lib_new)) {
  dir.create(tdir, recursive = TRUE, showWarnings = FALSE)
  st <- system2(rscript, c(shQuote(file.path(study, "R", "kn_l2d_cpl_build_Ver2.R")), "--reference", shQuote(code_old), shQuote(lib_old)),   # L2D_C.6afix
                env = sub_env, stdout = FALSE, stderr = FALSE)
  ok(identical(st, 0L), "the build script builds the unpatched reference library (--reference)")
  st <- system2(rscript, c(shQuote(file.path(study, "R", "kn_l2d_cpl_build_Ver2.R")), shQuote(code_new), shQuote(lib_new)),   # L2D_C.6afix
                env = sub_env, stdout = FALSE, stderr = FALSE)
  ok(identical(st, 0L), "the build script builds the patched library")
}
ok(file.exists(file.path(code_new, "BUILD.tsv")) && file.exists(file.path(lib_new, "rvsim", "sources.tsv")), "BUILD.tsv and the library's sources.tsv exist")

# ---- 1. the patch and the copies -------------------------------------------------------------------------------
orig <- utils::read.delim(file.path(code_new, "SOURCES_ORIGINAL.tsv"), stringsAsFactors = FALSE)
patched <- utils::read.delim(file.path(code_new, "SOURCES_PATCHED.tsv"), stringsAsFactors = FALSE)
four <- c("sim/landscape/landscape.h", "sim/landscape/landscape.R", "sim/landscape/landscape_eval.cpp", "sim/sim_api.R")
ok(setequal(patched$path[patched$path != "kn_l2d_cpl_landscape.patch"], four), "the patch changes four files: the header, landscape.R, the evaluator and the loader list")
# the study's own files are what the copy started from, and they are unchanged
same <- vapply(orig$path, function(p) identical(kn_cpl_sha256_file(file.path(study, "landscape", "code", p)), orig$sha256[orig$path == p]), NA)
same <- same[!startsWith(names(same), "env/src/") ]
ok(all(same), "every copied file equals the study's own file before the patch (the study's landscape code is untouched)")
untouched <- setdiff(orig$path, c(four, "env/src/alfakR_4ad82b0.tar.gz"))
now <- vapply(untouched, function(p) kn_cpl_sha256_file(file.path(code_new, p)), "")
ok(all(now == orig$sha256[match(untouched, orig$path)]), "no file of the copy other than the four changed")
ok(!all(patched$sha256_before[1:4] == patched$sha256_after[1:4]), "the four files do change")
ok(refuses(kn_cpl_make_code(code_new), "Refusing to overwrite"), "the code copy refuses to overwrite a folder")
tp <- tempfile(); writeLines(c("--- x.txt", "+++ x.txt", "@@ -2,2 +2,2 @@", " b", "-c", "+C"), tp)
rd <- file.path(tempdir(), "patch_root"); dir.create(rd); writeLines(c("a", "b", "c", "d"), file.path(rd, "x.txt"))
kn_cpl_patch_apply(rd, tp)
ok(identical(readLines(file.path(rd, "x.txt")), c("a", "b", "C", "d")), "the applier applies a hunk")
writeLines(c("a", "b", "x", "d"), file.path(rd, "x.txt"))
ok(refuses(kn_cpl_patch_apply(rd, tp), "does not match"), "the applier stops when a removed line does not match")
writeLines(c("--- ../x.txt", "+++ ../x.txt", "@@ -1,1 +1,1 @@", "-a", "+b"), tp)
ok(refuses(kn_cpl_patch_apply(rd, tp), "outside the root"), "the applier refuses a path outside its root")

# ---- 2. load the patched library and the constructor ---------------------------------------------------------------
source(file.path(study, "landscape", "code", "kn_launch.R"))
source(file.path(study, "R", "kn_l2d_cpl_landscape.R"))
kn_cpl_setup(code_new, lib_new, study)
ok(exists("rv_cpl_parts_cpp", mode = "function"), "the patched library exports rv_cpl_parts_cpp")
k0 <- rep(2L, 22L); K0 <- matrix(k0, 1L)

# ---- 3. the measure kernel against an R reference of section 2.2 --------------------------------------------------------
ref_sums <- function(g, l) {
  num <- den <- p_gl <- p_gg <- p_ll <- 0; n_split <- 0
  for (i in seq_len(nrow(g))) {
    okc <- which(is.finite(g[i, ]) & is.finite(l[i, ]))
    for (c in okc) {
      others <- setdiff(okc, c)
      A <- others[seq(1L, length(others), by = 2L)]; B <- if (length(others) >= 2L) others[seq(2L, length(others), by = 2L)] else integer(0)
      sa <- c(g[i, A], l[i, A]); sb <- c(g[i, B], l[i, B]); sall <- c(g[i, others], l[i, others])
      if (length(sall) >= 5L) { lev <- median(sall); G <- g[i, c] - lev; L <- l[i, c] - lev; p_gl <- p_gl + G * L; p_gg <- p_gg + G^2; p_ll <- p_ll + L^2 }
      if (length(sa) >= 3L && length(sb) >= 3L) {
        la <- median(sa); lb <- median(sb)
        num <- num + (g[i, c] - lb) * (l[i, c] - la) + (l[i, c] - lb) * (g[i, c] - la)
        den <- den + (l[i, c] - la) * (l[i, c] - lb) + (g[i, c] - la) * (g[i, c] - lb)
        n_split <- n_split + 1
      }
    }
  }
  c(cpl = num / den, slope = 2 * p_gl / (p_gg + p_ll), cor = p_gl / sqrt(p_gg * p_ll), vr = p_gg / p_ll, n_split = n_split)
}
set.seed(77L)
g <- matrix(rnorm(60 * 22, sd = 0.05), 60, 22); l <- matrix(rnorm(60 * 22, sd = 0.04), 60, 22)
g[sample(length(g), 400)] <- NA; l[sample(length(l), 300)] <- NA; g[3, ] <- NA; l[5, 1:20] <- NA     # missing steps, a row of no unit, a row with two units
s <- kn_cpl_sums_cpp(g, l); r <- ref_sums(g, l)
ok(abs(s$s_num / s$s_den - r[["cpl"]]) < 1e-12 && s$n_split == r[["n_split"]], sprintf("the kernel's cpl equals the R reference of 2.2 (%.6f; %d units)", r[["cpl"]], as.integer(s$n_split)))
ok(abs(2 * s$p_gl / (s$p_gg + s$p_ll) - r[["slope"]]) < 1e-12 && abs(s$p_gl / sqrt(s$p_gg * s$p_ll) - r[["cor"]]) < 1e-12 && abs(s$p_gg / s$p_ll - r[["vr"]]) < 1e-12,
   "the kernel's slope, correlation and variance ratio equal the reference")
# a unit whose gain and loss are exact opposites at every karyotype: cpl = -1 (a straight line through the karyotype)
gl <- matrix(rnorm(40 * 22, sd = 0.05), 40, 22); s2 <- kn_cpl_sums_cpp(gl, -gl)
ok(abs(s2$s_num / s2$s_den - (-1)) < 0.3, sprintf("g = -l: cpl is near -1 (%.3f; the two half-levels are medians of other chromosomes)", s2$s_num / s2$s_den))

# ---- 4. the region, ids, keys, hexadecimal text ---------------------------------------------------------------------------
X <- kn_cpl_region(2000L, 4L, "cpl|test|region")
ok(all(X >= 1L & X <= 8L) && identical(X, kn_cpl_region(2000L, 4L, "cpl|test|region")), "the region stays in 1..8 and is reproducible from its key")
steps <- rowSums(abs(X - 2L)); ok(max(steps) <= 4L && abs(mean(rowSums(X != 2L) == 0L) - 0.2) < 0.04, sprintf("walks of at most 4 steps; about 1/5 are the founder (%.3f)", mean(rowSums(X != 2L) == 0L)))
# the draw order of 4.4, written out from the note
region_ref <- function(n, W, key) {
  kn_set_seed(key); Xr <- matrix(2L, n, 22L); t <- sample.int(W + 1L, n, replace = TRUE) - 1L
  for (i in seq_len(n)) if (t[i] > 0L) {
    cc <- sample.int(22L, t[i], replace = TRUE); dd <- sample(c(-1L, 1L), t[i], replace = TRUE); x <- Xr[i, ]
    for (s in seq_len(t[i])) { v <- x[cc[s]] + dd[s]; if (v < 1L || v > 8L) v <- x[cc[s]] - dd[s]; x[cc[s]] <- v }
    Xr[i, ] <- x
  }
  Xr
}
ok(identical(X, region_ref(2000L, 4L, "cpl|test|region")), "the region follows the draw order of 4.4 (t first, then chromosomes and directions karyotype by karyotype)")
ok(identical(kn_cpl_level_id(c(-0.5, -0.25, 0, 0.25)[1]), "m0p50") && identical(vapply(c(-0.25, 0, 0.25), kn_cpl_level_id, ""), c("m0p25", "p0p00", "p0p25")), "level ids: m0p50, m0p25, p0p00, p0p25")
ok(all(kn_cpl_level_of_id(c("m0p50", "m0p25", "p0p00", "p0p25")) == c(-0.5, -0.25, 0, 0.25)) && all(is.na(kn_cpl_level_of_id(c("str", "hng")))), "level ids read back; str and hng carry no level")
ids <- c(vapply(c("str", "m0p50", "m0p25", "p0p00", "p0p25", "hng"), kn_cpl_condition_id, ""), vapply(c("str", "m0p50", "m0p25", "p0p00", "p0p25"), kn_cpl_condition_id, "", event = TRUE))
ok(identical(unname(ids[1:6]), c("CPL-J3P4g-str", "CPL-J3P4g-m0p50", "CPL-J3P4g-m0p25", "CPL-J3P4g-p0p00", "CPL-J3P4g-p0p25", "CPL-J3P4g-hng")) && identical(unname(ids[7]), "CPL-J3P4g-str-chr-x2"),
   "condition ids of 15.3 (event-free, with the event, the twin)")
ok(refuses(kn_cpl_condition_id("hng", event = TRUE), "no event condition"), "the hinge twin has no event condition")
lid <- kn_cpl_landscape_id(ids[[3]], 169001L)
ok(identical(lid, "CPL-J3P4g-m0p25__S169001") && !any(grepl("[.+, ]", c(ids, lid))) && all(lengths(regmatches(c(ids, lid), gregexpr("__", c(ids, lid)))) <= 1L),
   "landscape id <condition>__S<seed>; no '.', '+', ',' or space in any id; at most the one '__'")
ok(identical(kn_cpl_key(169001L, "layer"), "cpl|169001|layer") && identical(kn_cpl_key(169001L, "anchor"), "cpl|169001|anchor") && identical(kn_cpl_key(169001L, "solve"), "cpl|169001|solve"), "keys cpl|S|layer, |anchor, |solve")
ok(identical(kn_cpl_qual_key(lid), "qual|CPL-J3P4g-m0p25__S169001|abm_karst|cpl"), "the key of the independent sample (11.2 b)")
ok(identical(kn_cpl_resample_key("prefit", level = "m0p25", measure = "m3_split"), "d1|table|l2d_cpl|prefit|m0p25|m3_split") &&
   identical(kn_cpl_resample_key("gate_m3pre"), "d1|table|l2d_cpl|gate|m3pre|slope") && identical(kn_cpl_resample_key("m3", level = "str", measure = "m3_slope"), "d1|table|l2d_cpl|m3|str|m3_slope") &&
   identical(kn_cpl_resample_key("gate_m3"), "d1|table|l2d_cpl|gate|m3|slope") &&
   identical(kn_cpl_resample_key("slope", form = "U4a", measure = "cu", arm = "oracle", condition = "cpl"), "d1|table|l2d_cpl|slope|U4a|cu|oracle|cpl"), "the resample keys of 15.7")
xx <- c(0.123456789012345, 1e-17, -3.5e5, pi); ok(identical(kn_cpl_unhex(kn_cpl_hex(xx)), xx), "hexadecimal text round-trips doubles exactly")

# ---- 5. the layer: the chain ------------------------------------------------------------------------------------------------
d <- kn_cpl_layer_draw(160001L)
ok(identical(d, kn_cpl_layer_draw(160001L)) && all(d$anchor %in% 1:2) && identical(dim(d$eps), c(22L, 7L)), "the layer's draws are reproducible from the keys; eps is 22 x 7")
for (phi in c(-1, -0.5, 0, 0.5, 1)) {
  u <- kn_cpl_layer_steps(d$eps, d$anchor, phi); h <- kn_cpl_layer_table(u)
  ai <- cbind(1:22, d$anchor)
  ok(identical(u[ai], d$eps[ai]) && all(h[, 2L] == 0) && max(abs((h[, 3:8] - h[, 2:7]) - u[, 2:7])) < 1e-12 && max(abs(-h[, 1L] - u[, 1L])) < 1e-12,
     sprintf("phi %5.2f: the anchor step is eps, the table has h[,2] = 0, h[,1] = -u1, h[,n] = h[,n-1] + u_(n-1)", phi))
}
u1 <- kn_cpl_layer_steps(d$eps, d$anchor, 1); ok(all(apply(u1, 1L, function(v) max(abs(v - v[1L]))) < 1e-12), "phi = 1: every chromosome's steps are equal (a straight line)")
um <- kn_cpl_layer_steps(d$eps, d$anchor, -1); ok(all(abs(abs(um[, 1:6]) - abs(um[, 2:7])) < 1e-12), "phi = -1: successive steps are of equal size")
ok(all(sign(um[, 1:6]) * sign(um[, 2:7]) == -1), "phi = -1: the sign alternates")
tw <- kn_cpl_hinge_steps(kn_cpl_layer_steps(d$eps, d$anchor, 0.3)); ok(all(tw[, 3:7] == tw[, 2L]), "the hinge steps: steps 3 to 7 are step 2")

# ---- 6. the law of the layer (11.1) -------------------------------------------------------------------------------------------
draws <- lapply(1:2000, kn_cpl_law_draw)
law <- kn_cpl_law_verdict(do.call(rbind, lapply(KN_CPL$law_phis, function(p) as.data.frame(t(kn_cpl_law_stats(p, draws))))))
ok(all(law$pass), sprintf("the law gate passes on 2,000 layers at the 9 values of phi (worst |lag1 - phi| %.4f)", max(abs(law$lag1 - law$phi))))
ok(all(abs(law$lag1[abs(law$phi) == 1] - c(-1, 1)) < 1e-12), "phi = +-1: the pooled correlation is exactly +-1 (1e-12)")
wrong <- lapply(c(0.25, 0.5, 0, -0.5), function(p) { w <- kn_cpl_law_stats(p + 0.03, draws); w[["phi"]] <- p; kn_cpl_law_verdict(as.data.frame(t(w))) })
ok(all(!vapply(wrong, function(w) w$pass_lag1, NA)), "a generator off by 0.03 fails the law gate (power: the gate sees an error of 0.02)")
off <- kn_cpl_law_stats(0.5, draws); off[["lag1"]] <- off[["lag1"]] + 0.015
ok(!kn_cpl_law_verdict(as.data.frame(t(off)))$pass_lag1, "a pooled correlation 0.015 from phi fails (tolerance 0.01)")

# ---- 7. an R reference of the whole fitness (sections 4.1, 4.2, 4.7) ------------------------------------------------------------
ref_unit_field <- function(cen, lambda, Xm) {
  acc <- numeric(nrow(Xm))
  for (r in seq_len(nrow(cen))) acc <- acc + sin(sqrt(rowSums((Xm - matrix(cen[r, ], nrow(Xm), ncol(Xm), byrow = TRUE))^2)) / lambda)
  acc * (1 / sqrt(nrow(cen) / 2))
}
ref_grf <- function(comp, Xm) {
  acc <- numeric(nrow(Xm))
  for (r in seq_len(nrow(comp$centroids))) acc <- acc + sin(sqrt(rowSums((Xm - matrix(comp$centroids[r, ], nrow(Xm), ncol(Xm), byrow = TRUE))^2)) / comp$lambda)
  acc / (pi * sqrt(nrow(comp$centroids)))
}
ref_mix <- function(m, Xm) {
  J <- length(m$components); n <- nrow(Xm)
  Fk <- vapply(m$components, ref_grf, numeric(n), Xm = Xm)
  F0 <- vapply(m$components, function(cp) ref_grf(cp, matrix(m$mix_founder, 1L)), numeric(1))
  Z <- vapply(seq_len(J), function(j) ref_unit_field(m$gate_centroids[[j]], m$gate_lambda, Xm), numeric(n))
  E <- exp((Z - apply(Z, 1L, max)) / m$tau); W <- E / rowSums(E)
  v0 <- ref_unit_field(m$height_centroids, m$height_lambda, matrix(m$mix_founder, 1L))
  Hk <- exp(m$eta * ((ref_unit_field(m$height_centroids, m$height_lambda, Xm) - v0) / sqrt(2)))
  Tk <- rowSums(sweep(W * Fk, 2L, m$amp, "*")); T0 <- rowSums(sweep(W, 2L, m$amp * F0, "*"))
  g <- m$c * Hk
  g * Tk + (F0[1L] - g * T0)
}
ref_cpl <- function(x, Xm) {
  n <- nrow(Xm); cl <- pmin(pmax(Xm, 1L), 8L)
  a <- rowSums(matrix(x$cpl_table[cbind(rep(seq_len(22L), each = n), as.vector(cl))], n, 22L))
  ref_mix(x$background, Xm) + a
}

# ---- 8. a landscape of family C: evaluation, C1, C2, the clamp --------------------------------------------------------------------
Xw <- kn_cpl_region(5000L, 16L, "cpl|test|fitness16")
set.seed(5L); Xo <- matrix(sample(0:10, 300L * 22L, replace = TRUE), 300L, 22L)       # also copy numbers outside 1..8: the layer is clamped
Xall <- rbind(K0, Xw, Xo)
built <- list()
for (lv in list(list("str", NULL), list("m0p50", -0.5), list("m0p25", -0.25), list("p0p00", 0), list("p0p25", 0.25), list("hng", NULL))) {
  id <- lv[[1L]]
  x <- kn_cpl_landscape(160001L, if (id == "str") "str" else if (id == "hng") "hng" else lv[[2L]], 0.6)
  built[[id]] <- x
  f <- rv_fitness(x, Xall, 0L)
  rf <- ref_cpl(x, Xall)
  ok(max(abs(f - rf)) < 1e-12, sprintf("level %-5s: the compiled fitness equals the R reference to 1e-12 on 5,300 karyotypes (max %.1e)", id, max(abs(f - rf))))
  ok(identical(rv_fitness(x, K0, 0L), rv_fitness(x$background, K0, 0L)), sprintf("level %-5s: C1, f(k0) is the background's founder fitness bit for bit", id))
  ok(all(x$cpl_table[, 2L] == 0) && x$cpl_kind %in% c("chain", "str", "twin"), sprintf("level %-5s: every tab[c, 2] is an exact 0", id))
}
x <- built[["m0p25"]]
x0 <- x; x0$cpl_table[] <- 0
Xc2 <- rbind(K0, Xw, Xo)
ok(identical(rv_fitness(x0, Xc2, 0L), rv_fitness(x0$background, Xc2, 0L)), "C2: a table of zeros returns the background's value at every karyotype, bit for bit")
ok(identical(rv_fitness(x0, Xc2, 1L), rv_fitness(x0$background, Xc2, 1L)), "C2 in ABM-alfak's GRF style as well")
Xcl <- Xo[rowSums(Xo > 8L | Xo < 1L) > 0L, , drop = FALSE]
pa <- rv_cpl_parts_cpp(rv_landscape_for_cpp(x, 0L), Xcl)
tabx <- x$cpl_table; a_ref <- vapply(seq_len(nrow(Xcl)), function(i) { v <- 0; for (c in 1:22) v <- v + tabx[c, min(max(Xcl[i, c], 1L), 8L)]; v }, 1)
ok(identical(pa$layer, a_ref), sprintf("above 8 and below 1 copies the table is used at 8 and 1 (%d karyotypes), summed in chromosome order", nrow(Xcl)))
# the parts
Xp <- rbind(K0, Xw[1:300, ])
pl <- rv_landscape_parts(x, Xp, 0L); pb <- rv_landscape_parts(x$background, Xp, 0L)
ok(identical(pl$fitness, rv_fitness(x, Xp, 0L)) && identical(pl$background, pl$fitness), "parts of a bare family C: background = fitness, multiplier 1")
ok(identical(pl$weights, pb$weights) && identical(pl$dominant, pb$dominant) && identical(pl$height, pb$height), "parts: weights, dominant and height are the inner mixture's")
cp <- rv_cpl_parts_cpp(rv_landscape_for_cpp(x, 0L), Xp)
ok(identical(cp$mixture, rv_fitness(x$background, Xp, 0L)) && identical(cp$mixture + cp$layer, pl$fitness), "rv_cpl_parts_cpp: layer and mixture add to the fitness exactly; mixture is f_B")
ok(refuses(rv_cpl_parts_cpp(rv_landscape_for_cpp(x$background, 0L), Xp), "needs a family-11"), "rv_cpl_parts_cpp stops on any other family")
# the driver on family C
dv <- kn_cpl_driver(x, 160001L)
pd <- rv_landscape_parts(dv, Xp, 0L)
ok(max(abs(pd$fitness - pd$background * pd$multiplier)) == 0 && identical(pd$background, pl$fitness), "a driver layer on family C: f_D = f x multiplier; background is f of the family-C landscape")
ok(identical(pd$weights, pb$weights) && identical(pd$dominant, pb$dominant), "a driver layer on family C: weights and dominant are the inner mixture's")
cpd <- rv_cpl_parts_cpp(rv_landscape_for_cpp(dv, 0L), Xp)
ok(identical(cpd$layer, cp$layer), "rv_cpl_parts_cpp reads through a driver layer")
ok(is.character(dv$cpl_event) && grepl("^c[0-9]+:[+-]1$", dv$cpl_event) && identical(dv$drv_mult, 2), sprintf("the event: one chromosome, x2 (%s)", dv$cpl_event))
# the same event at every level of a base seed (the key drv|S|order)
dv2 <- kn_cpl_driver(built[["m0p50"]], 160001L); ok(identical(dv2$drv_chr, dv$drv_chr) && identical(dv2$drv_dir, dv$drv_dir), "the event is the same at every level of a base seed")

# both simulators run a family-C landscape, bare and with the driver layer, reproducibly (L6)
ini <- stats::setNames(2000, paste(rep(2L, 22L), collapse = "."))
for (sim in c("abm_karst", "abm_alfak")) for (lsx_name in c("bare", "driver")) {
  lsx_obj <- if (lsx_name == "bare") x else dv
  r1 <- rv_sim_run(sim, lsx_obj, ini, beta = 5e-5, seed = 5L, record_days = c(1, 2), end_day = 2)
  r2 <- rv_sim_run(sim, lsx_obj, ini, beta = 5e-5, seed = 5L, record_days = c(1, 2), end_day = 2)
  ok(length(r1$snapshots) == 2L && sum(r1$snapshots[[2L]]) > 0 && identical(r1$snapshots, r2$snapshots), sprintf("%s runs a family-C landscape (%s) and repeats exactly with its seed (%d cells at day 2)", sim, lsx_name, as.integer(sum(r1$snapshots[[2L]]))))
}

# ---- 9. the refusals of the patch (P4, P5) -----------------------------------------------------------------------------------------
lsx <- rv_landscape_for_cpp(x, 0L)
mod <- function(f) { y <- lsx; f(y) }
ok(refuses(rv_landscape_fitness_cpp(mod(function(y) { y$cpl_background <- rv_landscape_for_cpp(rv_landscape_grf(1L, 0.8), 0L); y }), K0), "must be a mixture (family 9)"), "refuses a background that is not family 9")
ok(refuses(rv_landscape_fitness_cpp(mod(function(y) { y$cpl_table <- y$cpl_table[1:21, ]; y }), K0), "22 x 8"), "refuses a table of 21 rows")
ok(refuses(rv_landscape_fitness_cpp(mod(function(y) { y$cpl_table <- y$cpl_table[, 1:7]; y }), K0), "22 x 8"), "refuses a table of 7 columns")
ok(refuses(rv_landscape_fitness_cpp(mod(function(y) { y$cpl_table[5, 2] <- 1e-300; y }), K0), "exactly 0"), "refuses a column 2 that is not exactly 0 (1e-300)")
ok(refuses(rv_landscape_fitness_cpp(mod(function(y) { y$cpl_table[3, 7] <- NaN; y }), K0), "finite"), "refuses a NaN in the table")
ok(refuses(rv_landscape_fitness_cpp(mod(function(y) { y$cpl_table[3, 7] <- Inf; y }), K0), "finite"), "refuses an infinite value in the table")
ok(refuses(rv_landscape_fitness_cpp(mod(function(y) { y$cpl_founder[4] <- 3L; y }), K0), "founder"), "refuses a founder that is not the background's (diploid)")
ok(refuses(rv_landscape_fitness_cpp(mod(function(y) { y$optimum <- y$optimum[1:21]; y }), K0), "22 chromosomes"), "refuses a landscape of other than 22 chromosomes")
ctx_drv <- kn_driver(x, 160001L, kinds = "context", effect = 2)
ok(refuses(rv_landscape_fitness_cpp(rv_landscape_for_cpp(ctx_drv, 0L), K0), "context event is not defined on a family-11 background"), "refuses a context event on a family-11 background (P5)")
ok(!is.null(err_of(rv_fitness(kn_driver(x, 160001L, kinds = c("chromosome", "context"), effect = 2), K0, 0L))), "also with a chromosome event beside it")
ok(is.null(err_of(rv_fitness(kn_driver(x, 160001L, kinds = "chromosome", effect = 2), K0, 0L))), "a chromosome event on a family-11 background is accepted")
ok(is.null(err_of(rv_fitness(kn_driver(built[["m0p25"]]$background, 160001L, kinds = "context", effect = 1.3), K0, 0L))), "the context event on a plain mixture still works (old path)")

# ---- 10. the solve reaches its target on calibration seeds; the gates of 11.2 -------------------------------------------------------
levels <- c(-0.5, -0.25, 0, 0.25); seeds <- c(160001L, 160002L, 160003L)
rows <- list(); ck_keep <- NULL
for (S in seeds) for (lv in levels) {
  xx <- kn_cpl_landscape(S, lv, 0.6)
  lid <- kn_cpl_landscape_id(kn_cpl_condition_id(kn_cpl_level_id(lv)), S)
  ck <- kn_cpl_check_coupling(xx, lid)
  rows[[length(rows) + 1L]] <- data.frame(S = S, lv = lv, phi = xx$cpl_phi, solved = xx$solve$measured, a_set = ck$diff[ck$part == "a_set"], a_stored = ck$diff[ck$part == "a_stored"],
                                          b = ck$diff[ck$part == "b"], c = ck$diff[ck$part == "c"], pass = attr(ck, "pass"))
  if (S == 160001L && lv == -0.25) ck_keep <- list(x = xx, lid = lid, ck = ck)
}
res <- do.call(rbind, rows)
ok(all(abs(res$a_set) <= 0.001), sprintf("the solve reaches its set level on the solve sample: largest |cpl - level| %.1e over %d landscapes (tolerance 0.001)", max(abs(res$a_set)), nrow(res)))
ok(all(abs(res$a_stored) <= 1e-9), sprintf("(a) the stored value equals cpl recomputed through the compiled evaluator to 1e-9 (largest %.1e)", max(abs(res$a_stored))))
ok(all(abs(res$b) <= 0.03), sprintf("(b) cpl on an independent sample of 4,000 is within 0.03 of the set level (largest %.4f)", max(abs(res$b))))
ok(all(abs(res$c) <= 0.001), sprintf("(c) ABM-alfak's style and rate formula agree with (b) to 0.001 (largest %.1e)", max(abs(res$c))))
ok(all(res$pass), "kn_cpl_check_coupling passes on all of them")
ok(identical(attr(ck_keep$ck, "stop"), ""), "no stop on a landscape that passes")
# the stop on a miss
ck_b <- { y <- ck_keep$x; y$cpl_table <- y$cpl_tau * kn_cpl_layer_table(kn_cpl_layer_steps(y$cpl_eps, y$cpl_anchor, y$cpl_phi - 0.4)); kn_cpl_check_coupling(y, ck_keep$lid) }
ok(!ck_b$pass[ck_b$part == "b"] && identical(attr(ck_b, "stop"), "S-C2") && !is.null(err_of(kn_cpl_stop_if_missed(ck_b))) && inherits(err_of(kn_cpl_stop_if_missed(ck_b)), "kn_cpl_stop_S_C2"),
   "a solved level that misses (b) is stop S-C2")
ck_a <- { y <- ck_keep$x; y$solve$measured <- y$solve$measured + 1e-6; kn_cpl_check_coupling(y, ck_keep$lid) }
ok(!ck_a$pass[ck_a$part == "a_stored"] && identical(attr(ck_a, "stop"), "S-C2") && inherits(err_of(kn_cpl_stop_if_missed(ck_a)), "kn_cpl_stop_S_C2"), "a miss of (a) is stop S-C2 (Tao, S-C0)")
ck_c <- kn_cpl_check_coupling(ck_keep$x, ck_keep$lid, beta = 0.9)
ok(!ck_c$pass[ck_c$part == "c"] && identical(attr(ck_c, "stop"), "S-C2") && inherits(err_of(kn_cpl_stop_if_missed(ck_c)), "kn_cpl_stop_S_C2"), "a miss of (c) is stop S-C2 (Tao, S-C0)")
ok(KN_CPL_SETTINGS$miss_of_a_or_c_is_stop && KN_CPL_SETTINGS$spans_bound == 0.7 && KN_CPL_SETTINGS$rises_min_bases == 5L, "the settings of Tao at S-C0 are carried: the bound of 'spans' is 0.7; a miss of (a) or (c) stays a stop")
ok(refuses(kn_cpl_check_coupling(built[["str"]], "x"), "Only a solved level"), "no gate on coupling for `str` (reported, not held)")
# an out-of-reach level
e <- err_of(kn_cpl_landscape(160001L, -0.99, 0.6))
ok(inherits(e, "kn_cpl_out_of_reach") && is.finite(e$record$solve$reach_lo), "a level out of reach stops with a record of the reach")
mm <- kn_cpl_landscape(160001L, -0.99, 0.6, on_miss = "return")
ok(inherits(mm, "kn_cpl_miss") && !mm$cpl_reached, "or returns the miss when asked")

# ---- 11. share, step size, str and the twin -------------------------------------------------------------------------------------------
share_of <- function(xx, Xm) {
  e <- .cpl_eval_at(xx$background, Xm, 0L, rep(1L, 22L), rep(8L, 22L)); lay <- .cpl_layer_eval(xx$cpl_table, Xm)
  msb <- .cpl_ms(e$FG - e$F0, e$FL - e$F0); msl <- .cpl_ms(lay$dG, lay$dL)
  c(share = msl / (msl + msb), sd = sqrt(.cpl_ms(e$FG - e$F0 + lay$dG, e$FL - e$F0 + lay$dL)))
}
sh <- vapply(seq_len(nrow(res)), function(i) {
  xx <- kn_cpl_landscape(res$S[i], res$lv[i], 0.6); share_of(xx, kn_cpl_region(4000L, 4L, sprintf("qual|test|%d|%g|share", res$S[i], res$lv[i])))[["share"]] }, 1)
ok(all(abs(sh - 0.6) <= 0.03), sprintf("the layer's share on an independent sample is within 0.03 of 0.6 (range %.3f to %.3f)", min(sh), max(sh)))
sol_share <- vapply(c("str", "m0p25"), function(id) { xx <- built[[id]]; xx$solve$Lambda * xx$cpl_tau^2 / (xx$solve$Lambda * xx$cpl_tau^2 + xx$solve$B) }, 1)
ok(all(abs(sol_share - 0.6) < 1e-9), "tau holds the share to 1e-9 on the solve sample (the code; by construction)")
xs <- built[["str"]]
ok(is.na(xs$cpl_level) && abs(xs$cpl_axis - xs$solve$measured) == 0 && xs$cpl_phi == 1 && xs$cpl_family == "fam-S" && xs$cpl_level_id == "str", "`str`: phi = 1, no set level, the axis value is the landscape's measured cpl")
ok(xs$solve$measured < -0.5, sprintf("`str` is strongly coupled on this base seed (cpl %.3f)", xs$solve$measured))
twn <- built[["hng"]]; lvl <- built[["m0p25"]]
ok(twn$cpl_phi == lvl$cpl_phi && twn$cpl_tau == lvl$cpl_tau && twn$cpl_family == "fam-H" && is.na(twn$cpl_level) && is.na(twn$cpl_axis), "the twin keeps the level -0.25's phi and tau (not solved again)")
ok(all(twn$cpl_table[, 1:3] == lvl$cpl_table[, 1:3]) && any(twn$cpl_table[, 4:8] != lvl$cpl_table[, 4:8]), "the twin has the level's steps 1 and 2 and differs from copy number 4 on")
twu <- twn$cpl_u; ok(all(twu[, 3:7] == twu[, 2L]) && all(twu[, 1:2] == lvl$cpl_u[, 1:2]), "the twin's steps 3 to 7 are step 2")
for (id in names(built)) { chk <- kn_cpl_check_table(built[[id]]); ok(chk$pass && chk$column2_zero, sprintf("law gate, last row: the table of level %s equals tau x the generator's output at its stored phi (%.1e)", id, chk$max_abs_diff)) }
ok(!kn_cpl_check_table({ y <- built[["m0p25"]]; y$cpl_table[2, 5] <- y$cpl_table[2, 5] + 1e-9; y })$pass, "a table changed by 1e-9 fails that comparison")
ok(abs(kn_cpl_str_level(list(built[["str"]], built[["str"]])) - built[["str"]]$cpl_axis) == 0, "kn_cpl_str_level is the median of the measured values")
# the record row
rw <- kn_cpl_record_row(lvl, "CPL-J3P4g-m0p25__S160001")
ok(identical(kn_cpl_unhex(rw$cpl_phi), lvl$cpl_phi) && identical(kn_cpl_unhex(rw$cpl_tau), lvl$cpl_tau) && identical(kn_cpl_unhex(rw$cpl_cb), sqrt(0.4)) && identical(kn_cpl_unhex(rw$cpl_share), 0.6) && nchar(rw$table_sha256) == 64L,
   "the record row holds phi, tau, c_B and the share as hexadecimal text that reads back exactly; the table's sha256")
ok(identical(kn_cpl_unhex(lvl$cpl_phi_hex), lvl$cpl_phi) && identical(kn_cpl_unhex(lvl$cpl_tau_hex), lvl$cpl_tau) && identical(kn_cpl_unhex(lvl$cpl_cb_hex), lvl$cpl_cb), "the object also carries phi, tau and c_B as hexadecimal text (4.4)")
ok(all(c("cpl_family", "cpl_level_id", "cpl_level", "cpl_axis", "cpl_share", "cpl_cb", "cpl_phi", "cpl_tau", "cpl_region_W", "cpl_n_solve", "cpl_measured", "cpl_slope", "cpl_cor", "cpl_var_ratio",
           "cpl_reach_lo", "cpl_reach_hi", "cpl_founder_dead_share", "cpl_event", "attempt", "table_sha256") %in% names(rw)), "the record row has every field of 15.3")
ok(lvl$cpl_cb == sqrt(1 - 0.6) && lvl$background$c == lvl$cpl_cb, "c_B = sqrt(1 - share) is computed at run time and is the background's scale")
# the same background at every level (pairing, L3)
ok(identical(built[["m0p50"]]$background, built[["p0p25"]]$background) && identical(built[["m0p50"]]$cpl_eps, built[["p0p25"]]$cpl_eps) && identical(built[["m0p50"]]$cpl_anchor, built[["str"]]$cpl_anchor),
   "the levels of a base seed share the background, eps and the anchors")
ai <- cbind(1:22, built[["m0p25"]]$cpl_anchor)
ok(identical(built[["m0p50"]]$cpl_u[ai], built[["p0p25"]]$cpl_u[ai]) && identical(built[["str"]]$cpl_u[ai], built[["m0p25"]]$cpl_u[ai]), "the anchor step of every chromosome is the same at every level")

# ---- 12. the measure on known landscapes ---------------------------------------------------------------------------------------------------
m08 <- median(vapply(160001:160005, function(S) kn_cpl_measure(kn_control_grf(S, 0.8), kn_cpl_region(2000L, 4L, sprintf("cpl|test|ctl|%d", S)))[["cpl"]], 1))
ok(m08 < -0.9, sprintf("the single wave field at 0.8 is strongly coupled on the near region (median cpl %.3f; the note: -0.96)", m08))
mg <- kn_landscape(kn_spec_mixture(J = 3, gate = "softmax", patch = 4, boundary = "gradual", amplitudes = TRUE, eta = 0.5, scale = 1), 160001L)
mgm <- kn_cpl_measure(mg, kn_cpl_region(2000L, 4L, "cpl|test|mg")); ok(mgm[["cpl"]] < -0.2 && mgm[["cpl"]] > -0.9 && is.finite(mgm[["n_units"]]), sprintf("the study's background MG-J3-P4-g has cpl %.3f on this seed", mgm[["cpl"]]))

# ---- 13. the replacement rule (12.1) with a stand-in ---------------------------------------------------------------------------------------------
mk_eval <- function(fail) function(S) list(pass = !(S %in% fail), reasons = if (S %in% fail) "unreachable" else character(0), bg_cpl = -0.5)
sel <- kn_cpl_select_bases(evaluate = mk_eval(integer(0)))
ok(sel$status == "ok" && identical(sel$final, 169001:169015) && identical(sel$alfak, 169001:169005) && sel$counted == 0L, "all 15 pass: the slots are the seeds 169001 to 169015; ABM-alfak on the first five")
sel <- kn_cpl_select_bases(evaluate = mk_eval(169003L))
ok(sel$status == "ok" && sel$final[3L] == 169031L && sel$final[4L] == 169004L && sel$counted == 1L && identical(sel$alfak, c(169001L, 169002L, 169031L, 169004L, 169005L)),
   "one truth failure: the first reserve takes its slot (169031 in slot 3); ABM-alfak runs the occupants of slots 1 to 5")
sel <- kn_cpl_select_bases(evaluate = mk_eval(c(169003L, 169008L, 169012L)))
ok(sel$status == "ok" && sel$counted == 3L && identical(sel$final[c(3, 8, 12)], 169031:169033), "three replaced: allowed (the cap is more than 3); reserves taken in ascending order")
sel <- kn_cpl_select_bases(evaluate = mk_eval(c(169003L, 169008L, 169012L, 169014L)))
ok(sel$status == "stop_cap" && sel$counted == 4L, "four slots replaced for a truth-only reason: stop before any population")
sel <- kn_cpl_select_bases(evaluate = mk_eval(c(169003L, 169031L, 169032L, 169033L)))
ok(sel$status == "stop_cap" && sel$counted == 4L && sum(sel$trials$role == "reserve" & sel$trials$kind == "truth") == 3L, "reserves passed over for a truth-only reason count towards the cap (1 slot + 3 reserves = 4)")
sel <- kn_cpl_select_bases(evaluate = mk_eval(c(169003L, 169031L)))
ok(sel$status == "ok" && sel$final[3L] == 169032L && sel$counted == 2L, "a reserve that fails is passed over, counted, and the next one is tried (169032 in slot 3)")
hit <- function(S) S %in% c(169002L, 169005L, 169009L, 169011L, 169013L)
sel <- kn_cpl_select_bases(seed_hit = hit, evaluate = mk_eval(integer(0)))
ok(sel$status == "ok" && sel$counted == 0L && identical(sel$final[hit(169001:169015)], 169031:169035), "five seed-check hits: replaced without counting towards the cap")
sel <- kn_cpl_select_bases(seed_hit = function(S) S %in% c(169002L, 169031L), evaluate = mk_eval(integer(0)))
ok(sel$status == "ok" && sel$final[2L] == 169032L && sel$counted == 0L, "a reserve that is itself a seed-check hit is passed over and not counted")
sel <- kn_cpl_select_bases(seed_hit = function(S) S %in% 169001:169012, evaluate = mk_eval(integer(0)))
ok(sel$status == "stop_no_reserve", "12 seed-check hits against 10 reserves: no reserve left, stop")
sel <- kn_cpl_select_bases(seed_hit = function(S) S %in% c(169002L, 169004L, 169006L, 169008L), evaluate = mk_eval(169010L))
ok(sel$status == "ok" && sel$counted == 1L && sel$final[10L] == 169035L, "the order of the reserves: hits and failures take them in turn, in ascending order of the slots")
ok(!any(sel$final %in% c(169016:169030, 169041:170000)) && all(sel$final %in% c(169001:169015, 169031:169040)), "no seed outside the slots and the reserves is ever taken")
# the real evaluation on calibration seeds, with the cap logic left out
ev <- kn_cpl_eval_seed(160001L)
ok(ev$pass && !length(ev$reasons) && nrow(ev$per_landscape) == 6L && all(ev$per_landscape$founder_dead_share <= 0.5), "kn_cpl_eval_seed on a calibration seed: the five levels, `str` and the twin, no reason to replace it")
ev2 <- kn_cpl_eval_seed(160001L, levels = -0.99)
ok(!ev2$pass && "unreachable" %in% ev2$reasons, "a level out of reach is reason (i): unreachable")

# ---- 14. the old-path gate (11.0): the gate script, in separate processes for the two libraries ---------------------------------------------------------
gd <- file.path(tempdir(), "oldgate"); dir.create(gd)
S <- 160001L
mg1 <- kn_landscape(kn_spec_mixture(J = 3, gate = "softmax", patch = 4, boundary = "gradual", amplitudes = TRUE, eta = 0.5, scale = 1), S)
objs <- list(G0p2 = kn_control_grf(S, 0.2), G0p4 = kn_control_grf(S, 0.4), G0p8 = kn_control_grf(S, 0.8), G1p6 = kn_control_grf(S, 1.6), MG = mg1,
             MGglobal = kn_landscape(kn_spec_mixture(J = 3, gate = "global", amplitudes = TRUE, eta = 0.5, scale = 1), S),
             MDchr = kn_driver(mg1, S, kinds = "chromosome", effect = 2), MDiso = kn_driver(kn_control_grf(S, 0.8), S, kinds = character(0), effect = 2, iso = TRUE))
land_tab <- do.call(rbind, lapply(names(objs), function(nm) {
  f <- file.path(gd, paste0("calib_", nm, ".rds")); saveRDS(if (nm %in% c("G0p2", "MG")) list(landscape = objs[[nm]]) else objs[[nm]], f)
  data.frame(check = "landscape", task_id = paste0("L_", nm), condition_id = nm, landscape_id = paste0("calib_", nm), split = "development", file = f, stringsAsFactors = FALSE)
}))
# stored populations made by the unpatched library, in a separate process
mk <- file.path(gd, "make_pops.R")
writeLines(c(
  'a <- commandArgs(TRUE); study <- Sys.getenv("KN_STUDY"); source(file.path(study, "landscape", "code", "kn_launch.R"))',
  'Sys.setenv(ROUND_HOME = a[1], RVSIM_LIB = a[2]); source(file.path(a[1], "sim", "sim_api.R")); source(file.path(a[1], "sim", "landscape", "kn_landscape.R")); rv_load_simulators()',
  'ls <- readRDS(a[3]); ini <- stats::setNames(3000, paste(rep(2L, 22L), collapse = "."))',
  'for (sim in c("abm_karst", "abm_alfak")) {',
  '  run <- rv_sim_run(sim, ls, ini, beta = 5e-5, seed = 11L, record_days = c(0.5, 1, 1.5, 2), end_day = 2)',
  '  saveRDS(list(simulator = sim, landscape = ls, initial = ini, snapshots = run$snapshots, settings = run$settings), file.path(a[4], paste0("calib_pop_", sim, ".rds")))',
  '}'), mk)
saveRDS(mg1, file.path(gd, "mg1.rds"))
st <- system2(rscript, c(shQuote(mk), shQuote(code_old), shQuote(lib_old), shQuote(file.path(gd, "mg1.rds")), shQuote(gd)), env = sub_env, stdout = TRUE, stderr = TRUE)
if (!file.exists(file.path(gd, "calib_pop_abm_alfak.rds"))) cat(utils::tail(st, 8L), sep = "\n")
ok(file.exists(file.path(gd, "calib_pop_abm_karst.rds")) && file.exists(file.path(gd, "calib_pop_abm_alfak.rds")), "two small stored populations (one per simulator) were made with the unpatched library")
pop_tab <- do.call(rbind, lapply(c("abm_karst", "abm_alfak"), function(sim) data.frame(check = "population", task_id = paste0("P_", sim), condition_id = "MG-J3-P4-g", landscape_id = "calib_MG",
                                                                                    split = "development", file = file.path(gd, paste0("calib_pop_", sim, ".rds")), stringsAsFactors = FALSE)))
tasks_file <- file.path(gd, "gate_tasks.tsv"); utils::write.table(rbind(land_tab, pop_tab), tasks_file, sep = "\t", quote = FALSE, row.names = FALSE)
gate <- file.path(study, "R", "kn_l2d_cpl_gate_old.R")
run_gate <- function(a) { o <- suppressWarnings(system2(rscript, c(shQuote(gate), a), env = sub_env, stdout = TRUE, stderr = TRUE)); list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o) }
r1 <- run_gate(c("--mode", "values", "--side", "old", "--home", shQuote(code_old), "--lib", shQuote(lib_old), "--tasks", shQuote(tasks_file), "--out", shQuote(gd)))
r2 <- run_gate(c("--mode", "values", "--side", "new", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tasks_file), "--out", shQuote(gd)))
r3 <- run_gate(c("--mode", "population", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tasks_file), "--out", shQuote(gd)))
ok(r1$status == 0L && r2$status == 0L && r3$status == 0L && file.exists(file.path(gd, "values_old.rds")) && file.exists(file.path(gd, "values_new.rds")), "the gate script runs its three modes (old values, new values, populations)")
r4 <- run_gate(c("--mode", "compare", "--out", shQuote(gd), "--verdict", shQuote(file.path(gd, "verdict.txt"))))
tab <- utils::read.delim(file.path(gd, "old_path_gate.tsv"))
ok(r4$status == 0L && identical(readLines(file.path(gd, "verdict.txt"), n = 1L), "PASS") && all(tab$identical), "old path: the patched library equals the study's own library on every task (verdict PASS)")
ok(sum(tab$check == "landscape") == 16L && sum(tab$check == "parts") == 16L && sum(tab$check == "population") == 2L, "16 fitness rows (8 conditions x 2 styles), 16 parts rows and 2 populations were compared")
vn <- readRDS(file.path(gd, "values_new.rds")); vo <- readRDS(file.path(gd, "values_old.rds"))
ok(identical(vn$L_MG$n_near, 45L) && identical(vn$L_MG$n_omega16, 5000L) && length(vn$L_MG$fitness_style0) == 5045L, "each landscape is evaluated at the 45 karyotypes of the founder's neighbourhood and 5,000 of Omega_16")
ok(identical(names(vn$L_MDchr$parts_style0), names(rv_landscape_parts(objs$MDchr, K0, 0L))), "parts: the same names in the same order")
# the gate fails on one bit
vn2 <- vn; v <- vn2$L_G0p4$fitness_style1; v[100] <- v[100] * (1 + 2e-16); vn2$L_G0p4$fitness_style1 <- v
gd2 <- file.path(tempdir(), "oldgate_bad1"); dir.create(gd2); invisible(file.copy(file.path(gd, c("values_old.rds", "population_new.rds")), gd2)); saveRDS(vn2, file.path(gd2, "values_new.rds"))
r5 <- run_gate(c("--mode", "compare", "--out", shQuote(gd2), "--verdict", shQuote(file.path(gd2, "verdict.txt"))))
ok(r5$status == 1L && identical(readLines(file.path(gd2, "verdict.txt"), n = 1L), "FAIL"), "one differing bit of one fitness fails the gate")
vn3 <- vn; vn3$L_MDchr$parts_style0$weights[7, 2] <- vn3$L_MDchr$parts_style0$weights[7, 2] + 1e-15
gd3 <- file.path(tempdir(), "oldgate_bad2"); dir.create(gd3); invisible(file.copy(file.path(gd, c("values_old.rds", "population_new.rds")), gd3)); saveRDS(vn3, file.path(gd3, "values_new.rds"))
r6 <- run_gate(c("--mode", "compare", "--out", shQuote(gd3), "--verdict", shQuote(file.path(gd3, "verdict.txt"))))
ok(r6$status == 1L, "one differing weight in the parts of a driver layer fails the gate")
sp <- readRDS(file.path(gd, "calib_pop_abm_karst.rds")); nm1 <- names(sp$snapshots[[2L]])[1L]; sp$snapshots[[2L]][[nm1]] <- sp$snapshots[[2L]][[nm1]] + 1
saveRDS(sp, file.path(gd, "calib_pop_abm_karst.rds"))
r7 <- run_gate(c("--mode", "population", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tasks_file), "--out", shQuote(gd)))
r8 <- run_gate(c("--mode", "compare", "--out", shQuote(gd), "--verdict", shQuote(file.path(gd, "verdict2.txt"))))
ok(r8$status == 1L && identical(readLines(file.path(gd, "verdict2.txt"), n = 1L), "FAIL"), "a stored population that differs by one cell fails the gate")
# a task table whose rows name a sealed id is refused by the guard before anything is read: not exercised here (no sealed id is written in this file)

# ---- 15. the law gate script ---------------------------------------------------------------------------------------------------------------------------------
lg <- file.path(study, "R", "kn_l2d_cpl_gate_law.R")
ld <- file.path(tempdir(), "lawgate"); lf <- tempfile(fileext = ".rds")
o <- suppressWarnings(system2(rscript, c(shQuote(lg), "--out", shQuote(ld)), env = sub_env, stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && identical(readLines(file.path(ld, "law_gate_verdict.txt"), n = 1L), "PASS") && nrow(utils::read.delim(file.path(ld, "law_gate.tsv"))) == 9L, "the law gate script passes on 2,000 layers and writes its table and verdict")
lands <- data.frame(task_id = c("T_str", "T_m0p25", "T_hng"), landscape_id = paste0("calib_", c("str", "m0p25", "hng")), split = "development", file = file.path(tempdir(), paste0("calib_law_", c("str", "m0p25", "hng"), ".rds")), stringsAsFactors = FALSE)
for (i in 1:3) saveRDS(built[[c("str", "m0p25", "hng")[i]]], lands$file[i])
lt <- tempfile(fileext = ".tsv"); utils::write.table(lands, lt, sep = "\t", quote = FALSE, row.names = FALSE)
o <- suppressWarnings(system2(rscript, c(shQuote(lg), "--out", shQuote(ld), "--landscapes", shQuote(lt)), env = sub_env, stdout = TRUE, stderr = TRUE))
tt <- utils::read.delim(file.path(ld, "law_gate_tables.tsv"))
ok(is.null(attr(o, "status")) && nrow(tt) == 3L && all(tt$pass), "the law gate checks the tables of stored landscapes against tau x the generator at the stored phi")
bad <- built[["m0p25"]]; bad$cpl_table[3, 6] <- bad$cpl_table[3, 6] + 1e-9; saveRDS(bad, lands$file[2]); 
o <- suppressWarnings(system2(rscript, c(shQuote(lg), "--out", shQuote(ld), "--landscapes", shQuote(lt)), env = sub_env, stdout = TRUE, stderr = TRUE))
ok(identical(attr(o, "status"), 1L) && identical(readLines(file.path(ld, "law_gate_verdict.txt"), n = 1L), "FAIL"), "a table changed by 1e-9 fails the law gate")

cat(sprintf("\n%d check(s) failed\n", fails))
quit(status = if (fails == 0L) 0L else 1L)
