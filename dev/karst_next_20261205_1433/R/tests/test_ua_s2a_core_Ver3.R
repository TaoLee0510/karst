# test_ua_s2a_core_Ver3.R -- Ver2 of the fix round 2A.2F (the _Ver2 files of propagate and det_checks; V2 asks for V1's DET library). The tests of line UA, step 2A.2 part A: the rows of the test table in part 8 of design/D_UA_STAGE2A_r3.md up to "value of 0 or less", the maps, the draws, the bundle, the
# forecast records, checks V1 and V2 on made-up tables, and the refusals. A new file. Made-up data only; no real record is read; no score is made.
#
#   Rscript R/tests/test_ua_s2a_core_Ver3.R          R_LIBS: a karst library and an alfakR with predict_evo (f93b2d2 on RED). One core.
#   KT_CODE  folder whose own files are tested (default: the study; a mutation run points it at a changed copy)
#   KT_PART  "pure" leaves out the parts that fit (default: all)
# Exit 0 = every test passes.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
for (f in c("R/kn_guard.R", "R/kn_ua_s1_io.R", "R/kn_ua_s2a_lib.R")) source(kt_code_path(f))
for (f in kua2_deps(c("fit", "fc"))) source(file.path(KT_STUDY, f))
for (f in c("R/kn_ua_f1c.R", "R/kn_ua_det.R", "R/kn_ua_fit.R", "R/kn_ua_propagate_Ver2.R", "R/kn_ua_det_checks_Ver2.R")) source(kt_code_path(f))
for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
pij <- kua2_pij()
part <- Sys.getenv("KT_PART", "all")

# ---- the scripts load on their own --------------------------------------------------------------------------------------------------------------

kt_block("scripts load before their setup", {
  for (f in c("R/kn_ua_det.R", "R/kn_ua_f1c.R", "R/kn_ua_fit.R", "R/kn_ua_propagate_Ver2.R", "R/kn_ua_det_checks_Ver2.R"))
    kt_ok(paste(f, "needs nothing when it is read (run as a script, its setup comes last)"), { sys.source(kt_code_path(f), envir = new.env(parent = baseenv())); TRUE })
})

# ---- F1c ------------------------------------------------------------------------------------------------------------------------------------

kt_block("F1c offsets", {
  b <- kt_bundle()
  D <- c("1.4.4", "4.1.2", "5.2.1")
  off <- kua2_f1c_offsets(b)
  h <- kt_hand_offsets(b, D)
  kt_ok("F1c: D is the dropped starting karyotypes off R_d", identical(off$D, D) && off$applied)
  kt_ok("F1c: offsets equal the hand values", kt_close(unname(off$o[D]), unname(h$o), 1e-12))
  kt_ok("F1c: cell-weighted mean of the offsets is 0 within 1e-12", abs(sum(h$w * off$o[D]) / sum(h$w)) <= 1e-12 && max(abs(off$o)) > 0.05)
  want <- numeric(nrow(b$nodes)); want[match(D, b$nodes$k)] <- h$delta
  kt_ok("F1c: the change of the value is (2P - 1)(exp(level + o) - exp(level)) / v on D and 0 elsewhere", kt_close(off$delta, want, 1e-12))
  kt_ok("F1c: the largest offset is reported", isTRUE(all.equal(off$max_abs_offset, max(abs(h$o)), tolerance = 1e-12)))
  for (level in c("g0", "m")) {
    f1b <- kua2_method_map(paste0("F1b-", level), b, b$parent)
    f1c <- kua2_method_map(paste0("F1c-", level), b, b$parent)
    moved <- f1c$map$mean - f1b$map$mean
    kt_ok(sprintf("F1c-%s: the map is the F1b map plus the change", level), kt_close(moved, want, 1e-12) && identical(f1c$map$k, f1b$map$k))
    kt_ok(sprintf("F1c-%s: offset switched off = F1b bit for bit", level), identical(kua2_method_map(paste0("F1c-", level), b, b$parent, offset_on = FALSE)$map, f1b$map))
  }
  one <- b; one$nodes$dropped <- one$nodes$k == "1.4.4"
  kt_ok("F1c: one dropped karyotype off R_d = F1b bit for bit", identical(kua2_method_map("F1c-m", one, one$parent)$map, kua2_method_map("F1b-m", one, one$parent)$map) && !kua2_f1c_offsets(one)$applied)
  none <- b; none$observed_level <- NULL
  kt_ok("F1c: no observed_level = F1b bit for bit", identical(kua2_method_map("F1c-g0", none, none$parent)$map, kua2_method_map("F1b-g0", none, none$parent)$map))
  dr <- matrix(c(0.3, -0.7), nrow(b$nodes), 2)
  kt_ok("F1c: the draws move by the same fixed amount", kt_close(as.numeric(kua2_f1c_draws(dr, off) - dr), rep(want, 2), 1e-12))
  kt_stops("F1c: a trend of another size is refused", kua2_design_coef(1:7, c(2, 2, 2)), "coefficients")
})

# ---- the arm maps ---------------------------------------------------------------------------------------------------------------------------

kt_block("arm maps", {
  b <- kt_bundle(); P <- b$parent; n <- b$nodes
  rd <- n$k[n$on_rd]
  on <- c("2.2.2", "2.1.2", "2.2.3", "3.3.2", "4.2.2")                 # starting karyotypes on R_d
  off <- c("1.4.4", "2.4.1", "4.1.2", "5.2.1")
  for (level in list(c("K0", "mean_g0"), c("K0m", "mean_model"))) {
    m <- kua2_method_map(level[1L], b, P)$map
    kt_ok(paste(level[1L], "is R_d in its order at", level[2L]), identical(m$k, rd) && identical(m$mean, n[[level[2L]]][n$on_rd]))
  }
  w <- n$cells_p0[match(on, n$k)]
  for (a in list(c("F1a-g0", "mean_g0"), c("F1a-m", "mean_model"))) {
    m <- kua2_method_map(a[1L], b, P)$map
    fill <- sum(w * n[[a[2L]]][match(on, n$k)]) / sum(w)
    kt_ok(paste(a[1L], "gives the cells-weighted mean on R_d to every starting karyotype off it"),
          identical(m$k, c(rd, sort(off, method = "radix"))) && identical(m$mean[seq_along(rd)], n[[a[2L]]][n$on_rd]) && kt_close(m$mean[-seq_along(rd)], rep(fill, 4), 1e-12))
  }
  for (a in list(c("F1b-g0", "mean_g0"), c("F1b-m", "mean_model"))) {
    m <- kua2_method_map(a[1L], b, P)$map
    kt_ok(paste(a[1L], "is every node at", a[2L]), identical(m$k, n$k) && identical(m$mean, n[[a[2L]]]))
  }
  neg <- b; neg$nodes$mean_g0[neg$nodes$on_rd] <- c(-0.9, 0.3, -0.2, -0.5, -0.1, -0.3)
  x <- kua2_method_map("F1a-g0", neg, P)
  kt_ok("F1a: a constant of 0 or less is a recorded outcome", is.null(x$map) && identical(x$outcome, "mean level not positive"))
  away <- b; away$nodes$cells_p0 <- ifelse(away$nodes$on_rd, 0, away$nodes$cells_p0); away$nodes$on_p0 <- away$nodes$cells_p0 > 0
  away$parent <- stats::setNames(away$nodes$cells_p0[away$nodes$on_p0], away$nodes$k[away$nodes$on_p0])
  x <- kua2_method_map("F1a-m", away, away$parent)
  kt_ok("F1a: no starting cell on R_d is a recorded outcome", is.null(x$map) && identical(x$outcome, "no start cell on the map"))
  kt_ok("F1b is defined without a starting cell on R_d", is.null(kua2_method_map("F1b-m", away, away$parent)$outcome))

  inb <- b; inb$nodes <- n[n$on_rd, ]; inb$parent <- P[names(P) %in% rd]; inb$nodes$on_p0 <- inb$nodes$cells_p0 > 0
  for (a in c("F1a-g0", "F1b-g0", "F1c-g0")) kt_ok(paste(a, "with the start inside R_d = K0 bit for bit"), identical(kua2_method_map(a, inb, inb$parent)$map, kua2_method_map("K0", inb, inb$parent)$map))
  for (a in c("F1a-m", "F1b-m", "F1c-m")) kt_ok(paste(a, "with the start inside R_d = K0m bit for bit"), identical(kua2_method_map(a, inb, inb$parent)$map, kua2_method_map("K0m", inb, inb$parent)$map))
  kt_stops("a start other than the bundle's is refused", kua2_method_map("K0", b, P * 2), "start")

  stored <- list(map = data.frame(k = n$k, mean = 0.83, stringsAsFactors = FALSE), status = "ok")
  for (a in list(c("N-g0", "mean_g0"), c("N-gm", "mean_model"))) {
    m <- kua2_reference_map(a[1L], stored, b, P)
    lv <- sum(w * n[[a[2L]]][match(on, n$k)]) / sum(w)
    kt_ok(paste(a[1L], "sets every value of N's map to the mean of", a[2L], "over the starting cells on R_d"), identical(m$map$k, n$k) && kt_close(m$map$mean, rep(lv, nrow(n)), 1e-12))
  }
  tm <- list(map = data.frame(k = n$k, mean = n$mean_g0 * 1.7, stringsAsFactors = FALSE))
  kt_ok("N and T keep the stored map", identical(kua2_reference_map("T", tm, b, P)$map, tm$map) && identical(kua2_reference_map("N", stored, b, P)$map, stored$map))
  kt_ok("a reference record without a map is a recorded outcome", is.null(kua2_reference_map("T", list(map = NULL, status = "x"), b, P)$map))
  kt_ok("N-g0 without a bundle level is a recorded outcome", identical(kua2_reference_map("N-g0", stored, list(nodes = NULL), P)$outcome, "no start cell on K's map (no level)"))
  kt_ok("N-g0 with a level of 0 or less is a recorded outcome", identical(kua2_reference_map("N-g0", stored, neg, P)$outcome, "mean level not positive"))
  kt_ok("the reference plug-in alone may read truth", isTRUE(kua2_plugin_reference$needs_truth) && isFALSE(kua2_plugin_method$needs_truth) &&
          setequal(c(kua2_plugin_method$arms(), kua2_plugin_reference$arms()), names(KUA2$arms)) && setequal(kua2_plugin_reference$arms(), c("N", "T", "N-g0", "N-gm")))
  kt_ok("records carry the method of their arm", identical(vapply(c("K0", "F1c-m", "N", "N-gm", "T"), kua2_method_of, ""),
                                                           c(K0 = "karst", `F1c-m` = "karst", N = "ref_neutral", `N-gm` = "ref_neutral", T = "ref_true_landscape")))
  kt_stops("an engine that stage 2A-1 does not run for an arm is refused", kua2_check_arm("F1a-g0", "abm5"), "not run")
})

# ---- DET ------------------------------------------------------------------------------------------------------------------------------------

det_dir <- file.path(normalizePath(tempdir()), "kt_det")
unlink(det_dir, recursive = TRUE)
DL <- NULL
kt_block("DET build", {
  kt_stops("DET: a build into another folder is refused", kua2_det_build(kt_code_path("src/kn_ua_det.cpp"), file.path(det_dir, "x"), det_dir), "refused")
  kua2_det_build(kt_code_path("src/kn_ua_det.cpp"), det_dir, det_dir)
  DL <- kua2_det_load(det_dir, kt_code_path("src/kn_ua_det.cpp"))
  kt_ok("DET: the library is built once and loaded by hash", !is.null(DL) && identical(kua2_det_build(kt_code_path("src/kn_ua_det.cpp"), det_dir, det_dir)[["lib"]], DL$lib_sha256))
  other <- file.path(det_dir, "other.cpp"); writeLines(c(readLines(kt_code_path("src/kn_ua_det.cpp")), "// changed"), other)
  kt_stops("DET: a library of another source is not overwritten", kua2_det_build(other, det_dir, det_dir), "another source")
  kt_stops("DET: a load for another source is refused", kua2_det_load(det_dir, other), "another source")
  # Ver3 (main session, 2026-12-25): the change is made in a copy of the build folder. Ver2 changed and rewrote the library file that this process had loaded; on Linux that takes the loaded
  # code away (segmentation fault at the next call, job 25952898 on RED), on the Mac it does not.
  changed <- paste0(det_dir, "_changed"); unlink(changed, recursive = TRUE); dir.create(changed)
  file.copy(list.files(det_dir, full.names = TRUE), changed)
  kt_ok("DET: the copy of the build is accepted before it is changed", identical(kua2_det_manifest(changed)[["lib"]], DL$lib_sha256))
  cat("x", file = kua2_det_paths(changed)[["lib"]], append = TRUE)
  kt_stops("DET: a changed library is refused by its manifest", kua2_det_manifest(changed), "differs")
  unlink(changed, recursive = TRUE)
})

keys <- c("2.2.2", "3.2.2", "1.2.2", "2.3.1", "2.2.3", "4.2.2", "1.1.3")
fv <- c(0.73, 0.41, -0.28, 0, 0.517, 0.091, 0.66)
x0 <- c(0.37, 0.21, 0.13, 0.11, 0.09, 0.05, 0.04)
dense <- function(Q, n) { m <- matrix(0, n, n); for (i in seq_len(n)) if (Q$ptr[i + 1L] > Q$ptr[i]) { e <- (Q$ptr[i] + 1L):Q$ptr[i + 1L]; m[i, Q$col[e] + 1L] <- Q$val[e] }; m }

kt_block("DET kernel", {
  for (beta in c(0.2, 0.002)) {
    Q <- kua2_det_kernel(DL, keys, beta, pij)
    M <- dense(Q, length(keys))
    hand <- outer(seq_along(keys), seq_along(keys), Vectorize(function(i, j) kt_q(keys[i], keys[j], beta)))
    hand[hand < 1e-12] <- 0
    kt_ok(sprintf("DET kernel (beta %g): entries are the chance of rule 5, chromosome by chromosome", beta), kt_close(as.numeric(M), as.numeric(hand), 1e-15))
    prod_pij <- outer(seq_along(keys), seq_along(keys), Vectorize(function(i, j) { a <- kt_copies(keys[i]); b <- kt_copies(keys[j]); prod(vapply(1:3, function(c) pij(a[c], b[c], beta), 0)) }))
    prod_pij[prod_pij < 1e-12] <- 0
    kt_ok(sprintf("DET kernel (beta %g): entries are the product of karst_pij_cpp", beta), kt_close(as.numeric(M), as.numeric(prod_pij), 1e-15))
    self <- utils::getFromNamespace("sparse_joint_self_probability", "karst")(utils::getFromNamespace("parse_karyotypes", "karst")(keys), beta)
    kt_ok(sprintf("DET kernel (beta %g): the diagonal is sparse_joint_self_probability", beta), kt_close(diag(M), unname(self), 1e-14))
  }
  Qc <- kua2_det_kernel(DL, keys, 0.2, pij, cut = 1e-3)
  full <- outer(seq_along(keys), seq_along(keys), Vectorize(function(i, j) kt_q(keys[i], keys[j], 0.2)))
  kt_ok("DET kernel: entries below the cut are dropped, the others kept", length(Qc$val) == sum(full >= 1e-3) && sum(full > 0 & full < 1e-3) > 0 && min(Qc$val) >= 1e-3)
})

kt_block("DET steps", {
  Q0 <- kua2_det_kernel(DL, keys, 0, pij)
  r <- kua2_det_steps(DL, Q0, fv, x0, 1L)
  hand <- x0 * (1 + 0.1 * pmax(fv, 0))
  kt_ok("DET beta = 0, one step: x (1 + 0.1 f), normalised, within 1e-12", kt_close(r$x[, 1L] / sum(r$x[, 1L]), hand / sum(hand), 1e-12) && kt_close(r$x[, 1L], hand, 1e-12))
  r <- kua2_det_steps(DL, Q0, rep(0.6, length(keys)), x0, c(1L, 110L, 700L))
  sh <- sweep(r$x, 2L, colSums(r$x), "/")
  kt_ok("DET equal values and beta = 0: shares do not change", kt_close(as.numeric(sh), rep(x0, 3L), 1e-12))
  for (beta in c(0.2, 0.002)) {
    Q <- kua2_det_kernel(DL, keys, beta, pij)
    s <- kua2_det_steps(DL, Q, fv, x0, c(1L, 2L, 70L, 700L))
    lhs <- colSums(s$x) + s$lost; rhs <- sum(x0) + s$divided
    kt_ok(sprintf("DET mass (beta %g): cells after + lost daughters = cells before + divisions, 1e-10 relative", beta),
          all(abs(lhs - rhs) <= 1e-10 * rhs) && all(s$lost > 0) && all(abs(s$born - 2 * s$divided) <= 1e-12 * s$born))
  }
  # one step by hand: three nodes, the third one off reach of nothing
  k3 <- c("2.2", "3.2", "1.2"); f3 <- c(0.62, 0, -0.35); n3 <- c(2311, 1187, 1043); beta <- 0.2
  Q <- kua2_det_kernel(DL, k3, beta, pij)
  d1 <- 0.1 * 0.62 * 2311
  into <- vapply(k3, function(k) 2 * kt_q("2.2", k, beta) * d1, 0)
  want <- unname(c(2311 - d1 + into[1L], 1187 + into[2L], 1043 + into[3L]))
  s <- kua2_det_steps(DL, Q, f3, n3, 1L)
  kt_ok("DET, one step by hand: a value of 0 or less keeps its cells and the daughters that arrive", kt_close(s$x[, 1L], want, 1e-9) && s$x[2L, 1L] > 1187 && s$x[3L, 1L] > 1043)
  kt_ok("DET, one step by hand: the lost daughters are those off the map", isTRUE(all.equal(s$lost, 2 * d1 * (1 - sum(vapply(k3, function(k) kt_q("2.2", k, beta), 0))), tolerance = 1e-10)) &&
          isTRUE(all.equal(s$born, 2 * d1, tolerance = 1e-12)) && isTRUE(all.equal(s$divided, d1, tolerance = 1e-12)))
  lone <- kua2_det_steps(DL, kua2_det_kernel(DL, c("2.2", "7.7"), 0.2, pij), c(0.62, -0.4), c(100, 57), c(1L, 50L))
  kt_ok("DET: a value of 0 or less with nothing arriving stays as it was", kt_close(lone$x[2L, ], c(57, 57), 1e-9))
  cap <- kua2_det_steps(DL, Q0, c(25, rep(0, 6)), x0, 1L)
  kt_ok("DET: a cell divides at most once in a step", isTRUE(all.equal(cap$x[1L, 1L], 2 * x0[1L], tolerance = 1e-12)))
  a <- kua2_det_steps(DL, Q <- kua2_det_kernel(DL, keys, 0.02, pij), fv, x0, c(110L, 700L))
  b <- kua2_det_steps(DL, Q, fv, x0, c(110L, 700L), rescale_at = 5)
  same_sh <- kt_close(as.numeric(sweep(a$x, 2L, colSums(a$x), "/")), as.numeric(sweep(b$x, 2L, colSums(b$x), "/")), 1e-12)
  kt_ok("DET: the rescaling changes neither the shares nor the lost share, and is kept as a factor",
        same_sh && kt_close(a$lost / a$born, b$lost / b$born, 1e-12) && kt_close(colSums(a$x), colSums(b$x) * exp(b$log_scale), 1e-8 * colSums(a$x)) && b$log_scale[2L] > 0)
  kt_ok("DET: days 11, 26, 70 are steps 110, 260, 700", identical(kua2_det_day_steps(c(11, 26, 70)), c(110L, 260L, 700L)))
})

kt_block("DET engine", {
  eng <- kua2_det_engine(DL, pij, "made-up")
  map <- data.frame(k = keys, mean = fv, stringsAsFactors = FALSE)
  parent <- c(`2.2.2` = 61, `3.2.2` = 23, `2.3.1` = 7, `9.9.9` = 9)
  res <- eng(map, parent, 0.002, c(11, 26, 70), 1:5, letters[1:5])
  want <- stats::setNames(c(61, 23, 0, 7, 0, 0, 0) / 91, keys)
  kt_ok("DET engine: the start is the parent's cells on the map as shares", kt_close(unname(res$x0), unname(want), 1e-12) && isTRUE(all.equal(res$start_share, 91 / 100, tolerance = 1e-12)))
  Q <- kua2_det_kernel(DL, keys, 0.002, pij)
  s <- kua2_det_steps(DL, Q, fv, want, c(110L, 260L, 700L))
  got <- vapply(1:3, function(i) max(abs(kn_e2_on(res$q[[i]], keys) - s$x[, i] / sum(s$x[, i]))), 0)
  kt_ok("DET engine: q is x / sum(x) at days 11, 26, 70, under their names", all(got <= 1e-14) && identical(names(res$q), c("11", "26", "70")) && all(res$status == "ok"))
  kt_ok("DET engine: the lost share is lost over born, per day", kt_close(unname(res$extra$lost), s$lost / s$born, 1e-14))
  kt_ok("DET engine: no starting cell on the map is a recorded outcome", identical(unname(eng(map, c(`9.9.9` = 4), 0.002, c(11, 26, 70), 1:5, letters[1:5])$status[1L]), "no start cell on the map"))
})

# ---- V1 and V2 on made-up counts and tables ---------------------------------------------------------------------------------------------------

kt_block("V1 rules", {
  det_v <- c(a = 100, b = 40, c = 7)
  counts <- cbind(a = c(101, 99, 103, 97), b = c(40, 40, 40, 40), c = c(4, 6, 5, 5))
  j <- kua2_v1_judge(counts, det_v)
  se_c <- stats::sd(c(4, 6, 5, 5)) / 2
  kt_ok("V1: within 3 standard errors passes, outside fails", j$pass[1L] && !j$pass[3L] && abs(7 - 5) > 3 * se_c && isTRUE(all.equal(j$se[3L], se_c)))
  kt_ok("V1: a count that is the same in every seed must equal DET within 1e-9 relative",
        j$pass[2L] && j$constant[2L] && !kua2_v1_judge(counts, c(a = 100, b = 40 * (1 + 1e-8), c = 5))$pass[2L] && kua2_v1_judge(counts, c(a = 100, b = 40 * (1 + 1e-10), c = 5))$pass[2L])
  se <- stats::sd(c(4, 6, 5, 5)) / 2
  near <- function(times) kua2_v1_judge(counts, c(a = 100, b = 40, c = 5 + times * se))$pass[3L]
  kt_ok("V1: the line is 3 standard errors, on both sides", near(2.9) && near(-2.9) && !near(3.1) && !near(-3.1))
  kt_stops("V1: other karyotypes are a defect", kua2_v1_judge(counts, c(a = 1, b = 2, d = 3)), "other karyotypes")
  toys <- list(list(name = "t1", beta = 0.2, steps = 1L, nodes = data.frame(k = "2.2", f = 1, x0 = 1000)))
  noise <- function(s) c(-3, 3, -1, 1)[s %% 4L + 1L]
  run <- function(shift_first, shift_again) {
    used <- integer(0)
    eng <- function(toy, seed) { used <<- c(used, seed); c(`2.2` = 1100 + noise(seed) + if (seed <= 40L) shift_first else shift_again) }
    list(r = kua2_v1_run(toys, function(t) c(`2.2` = 1100), eng, n1 = 40L, n2 = 160L), seeds = used)
  }
  ok <- run(0, 0); off <- run(5, 0); bad <- run(5, 5)
  kt_ok("V1: a toy inside is not run again", ok$r$summary$pass && !ok$r$summary$rerun && identical(ok$seeds, 1:40))
  kt_ok("V1: a count outside is run once more with new seeds and passes when they are inside", off$r$summary$pass && off$r$summary$rerun && identical(off$seeds, 1:200))
  kt_ok("V1: it fails when a count is outside again", !bad$r$summary$pass && bad$r$summary$rerun)
  t <- kua2_v1_toys()
  all_n <- do.call(rbind, lapply(t, function(z) z$nodes))
  kt_ok("V1 toys: 3 to 5 karyotypes; a value of 0 and a negative one; beta 0.002 and 0.2; 1 and 20 steps (two toys)", all(vapply(t, function(z) nrow(z$nodes), 1L) %in% 3:5) &&
          any(all_n$f == 0) && any(all_n$f < 0) && setequal(vapply(t, `[[`, 0, "beta"), c(0.002, 0.2)) && sum(vapply(t, `[[`, 0, "steps") == 20) == 2L &&
          all(all_n$x0 == 0 | all_n$x0 >= 1000) && any(all_n$x0 == 0) && all(all_n$f * 0.1 <= 0.1))
})

kt_block("V2 rules", {
  kt_ok("V2: TV is half the sum of the absolute differences over the union", isTRUE(all.equal(kua2_tv(c(a = 0.7, b = 0.3), c(a = 0.5, c = 0.5)), 0.5 * (0.2 + 0.3 + 0.5))))
  runs <- function(seed) { set.seed(seed); lapply(1:20, function(i) { m <- lapply(c(`11` = 1, `26` = 2, `70` = 3), function(h) { p <- c(a = 0.5, b = 0.3, c = 0.2) + stats::runif(3, -0.09, 0.09); p / sum(p) }); m }) }
  rec <- function(id, arm, reps) list(dataset_id = id, ua_arm = arm, ua_engine = "abm20", replicates = reps,
                                      q = stats::setNames(lapply(c("11", "26", "70"), function(h) kn_e2_replicate_mean(lapply(reps, function(r) r[[h]]))), c("11", "26", "70")))
  reps <- runs(7)
  d <- list(dataset_id = "u", ua_arm = "K0", ua_engine = "det", q = list(`11` = c(a = 0.52, b = 0.29, c = 0.19), `26` = c(a = 0.45, b = 0.35, c = 0.2), `70` = c(a = 0.6, c = 0.4)))
  got <- kua2_v2_days(rec("u", "K0", reps), d)
  mean_of <- function(i, h) { m <- Reduce(`+`, lapply(reps[i], function(r) r[[h]][c("a", "b", "c")])) / length(i); m / sum(m) }
  tv <- function(q, p) { z <- c(a = 0, b = 0, c = 0); z[names(p)] <- p; 0.5 * sum(abs(q - z)) }
  h5 <- vapply(c("11", "26", "70"), function(h) tv(mean_of(1:5, h), d$q[[h]]), 0); h20 <- vapply(c("11", "26", "70"), function(h) tv(mean_of(1:20, h), d$q[[h]]), 0)
  kt_ok("V2: q5 is the mean of the first five runs, q20 of all twenty, each day", kt_close(got$tv5, unname(h5), 1e-12) && kt_close(got$tv20, unname(h20), 1e-12) && kt_close(got$ratio, unname(h20 / h5), 1e-12))
  kt_stops("V2: records of two data sets are a defect", kua2_v2_days(rec("v", "K0", reps), d), "one data set")
  o <- function(held, r, n = 40L) kua2_v2_outcome(held, n, r)
  kt_ok("V2 table: held and at most 0.65", identical(o(30L, c(0.4, 0.65, 0.5)), "passed"))
  kt_ok("V2 table: held, above 0.65 and at most 0.8", identical(o(31L, c(0.4, 0.651, 0.5)), "passed once the cause is explained in writing") && identical(o(40L, c(0.8, 0.2, 0.2)), "passed once the cause is explained in writing"))
  kt_ok("V2 table: any line and above 0.8", identical(o(40L, c(0.801, 0.2, 0.2)), "not passed: the code is searched for an error") && identical(o(3L, c(0.3, 0.9, 0.3)), "not passed: the code is searched for an error"))
  kt_ok("V2 table: line not held and at most 0.8", identical(o(29L, c(0.4, 0.4, 0.4)), "not passed: no evidence of an error in the code") && identical(o(29L, c(0.79, 0.4, 0.4)), "not passed: no evidence of an error in the code"))
  kt_ok("V2 table: a data set without a value leaves the outcome open", grepl("^not determined", o(39L, c(0.4, 0.4, 0.4), 39L)) && grepl("^not determined", o(40L, c(0.4, NA, 0.4))))
  days <- data.frame(dataset_id = rep(c("p", "q", "r"), each = 3L), map = "K0", horizon = rep(c(11, 26, 70), 3L), tv5 = c(0.10, 0.10, 0.10, 0.20, 0.02, 0.02, 0.05, 0.05, 0.05),
                     tv20 = c(0.04, 0.05, 0.06, 0.10, 0.05, 0.05, 0.06, 0.07, 0.02), stringsAsFactors = FALSE)
  days$ratio <- days$tv20 / days$tv5
  s <- kua2_v2_summary(days, n_need = 3L, line = 2L)
  # p: 0.05 < 0.10 held; q: 0.0667 < 0.08 held (two days are not closer); r: 0.05 = 0.05 not held
  kt_ok("V2: a data set counts when its mean over the three days is closer", s$summary$n_closer == 2L && identical(s$datasets$closer, c(TRUE, TRUE, FALSE)))
  kt_ok("V2: the ratio is taken per data set and day, then the median per day", kt_close(c(s$summary$median_ratio_day11, s$summary$median_ratio_day26, s$summary$median_ratio_day70), c(0.5, 1.4, 0.6), 1e-12) &&
          isTRUE(all.equal(s$summary$largest_median_ratio, 1.4)) && grepl("searched", s$summary$outcome))
  both <- rbind(days, transform(days, map = "K0m", tv20 = tv5 / 2, ratio = 0.5))
  s2 <- kua2_v2_summary(both, n_need = 3L, line = 2L)
  kt_ok("V2: each map is judged on its own", identical(s2$summary$map, c("K0", "K0m")) && identical(s2$summary$outcome[2L], "passed"))
  kt_stops("V2: another number of data sets is a defect", kua2_v2_summary(days), "40 data sets")
})

# ---- V1 on the engine of f93b2d2: the source copy, compiled here ------------------------------------------------------------------------------

kt_block("V1 on the f93b2d2 engine source", {
  src <- file.path(KT_STUDY, "results_local", "ua", "engine_src_alfakR_f93b2d2", "abm_core.cpp")
  if (file.exists(src)) {
    kt_ok("V1: the engine source is the copy of f93b2d2", identical(substr(digest::digest(file = src, algo = "sha256"), 1L, 8L), "8bf1d368"))
    build <- file.path(normalizePath(tempdir()), "kt_abm"); dir.create(build, showWarnings = FALSE)
    file.copy(src, file.path(build, "abm_core.cpp"), overwrite = TRUE)
    e <- new.env(); Rcpp::sourceCpp(file.path(build, "abm_core.cpp"), env = e, cacheDir = build)
    eng <- function(toy, seed) kua2_v1_engine(toy, seed, abm = e$run_karyotype_abm)
    r <- kua2_v1_run(kua2_v1_toys(), function(t) kua2_v1_det(DL, pij, t), engine = eng)
    print(r$summary, row.names = FALSE)
    kt_ok("V1: DET passes all toys against the f93b2d2 rules (2,000 seeds)", all(r$summary$pass))
  } else cat("  the engine source copy is not here: skipped\n")
})

# ---- refusals ---------------------------------------------------------------------------------------------------------------------------------

kt_block("output and input refusals", {
  st <- file.path(normalizePath(tempdir()), "kt_ref")
  root <- file.path(st, "results_hpc", "ua", "ua_s2a_20261225")
  dir.create(file.path(root, "det"), recursive = TRUE, showWarnings = FALSE)
  kt_ok("output root: the dated folder under results_hpc/ua is taken", identical(kua2_out_root(st, paste0(root, "/")), root))
  for (bad in c("", file.path(st, "results_hpc", "ua"), file.path(st, "results_hpc", "ua", "ua_s2a_x"), file.path(st, "results_hpc", "l2d", "ua_s2a_20261225"),
                file.path(st, "results_local", "ua", "ua_s2a_20261225"), file.path(root, "sub"), "results_hpc/ua/ua_s2a_20261225"))
    kt_stops(paste0("output root refused: '", sub(st, "<study>", bad, fixed = TRUE), "'"), kua2_out_root(st, bad), "refused")
  kt_ok("a file below the root is taken", !is.null(kua2_assert_out(file.path(root, "det", "a.rds"), root)))
  kt_stops("a file outside the root is refused", kua2_assert_out(file.path(st, "results_hpc", "a.rds"), root), "outside")
  kt_stops("a path with a step upwards is refused", kua2_assert_out(paste(root, "det", "..", "..", "a.rds", sep = "/"), root), "outside")
  kt_stops("a root that only shares a prefix is refused", kua2_assert_out(paste0(root, "_b/a.rds"), root), "outside")
  dir.create(file.path(st, "elsewhere"), showWarnings = FALSE); file.symlink(file.path(st, "elsewhere"), file.path(root, "link"))
  kt_stops("a symbolic link below the root is refused", kua2_assert_out(file.path(root, "link", "a.rds"), root), "symbolic link")
  kt_stops("absent inputs stop with their names", kua2_need(c(`the bundle` = file.path(st, "none.rds"))), "the bundle", "kn_run2_input_missing")
  kt_ok("records with their run records", identical(unname(kua2_with_run(c(a = "f"))), c("f", "f.run.tsv")))
})

if (part == "pure") quit(status = if (kt_done()) 1L else 0L)

# ---- the made-up study: fit bundle, draws, forecasts --------------------------------------------------------------------------------------------

Sys.setenv(KN_E2_TEST_ENGINE_POP = "4000")
own <- cpl <- fs <- NULL
kt_block("made-up study", {
  fs <<- kt_fake_study(c(KUA2_FIT_CODE, KUA2_FC_CODE, kua2_deps(c("fit", "fc"))))
  kt_guard(fs); kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))
  own <<- kt_dataset(fs, "kt_own", "popA", kt_counts_off(), coupled = FALSE)
  cpl <<- kt_dataset(fs, "kt_cpl", "popB", kt_counts_in(), coupled = TRUE)
  kt_ok("made-up study: stored records are written", !is.null(own$k_sha) && !is.null(cpl$fit_sha))
})
root <- file.path(fs, "results_hpc", "ua", "ua_s2a_20261225")

B <- NULL
kt_block("input check before reading", {
  tf <- kt_table(fs, "bad.tsv", list(c(list(task = 1L, row_id = "kt_own__ua__bundle", kind = "bundle"), utils::modifyList(own, list(fit_id = "absent_fit")))))
  df <- file.path(fs, "data", "datasets", "made_up", "kt_own.rds"); keep <- readBin(df, "raw", file.size(df))
  writeLines("not a record", df)
  kt_stops("an absent fit record stops the bundle before any record is read", kua2_fit_task(fs, root, tf, 1L), "nothing was read", "kn_run2_input_missing")
  writeBin(keep, df)
  tf <- kt_table(fs, "bad_fc.tsv", list(kt_fc_row(own, 1L, "K0", "det")))
  kt_stops("an absent bundle stops the forecast before any record is read", kua2_fc_task(fs, root, tf, 1L, det_dir), "nothing was read", "kn_run2_input_missing")
})

kt_block("fit bundle", {
  tf <- kt_table(fs, "bundles.tsv", list(c(list(task = 1L, row_id = "kt_own__ua__bundle", kind = "bundle"), own), c(list(task = 2L, row_id = "kt_cpl__ua__bundle", kind = "bundle"), cpl)))
  for (i in 1:2) kua2_fit_task(fs, root, tf, i)
  B <<- kua2_read_done(kua2_bundle_file(root, "r1", "kt_own"))$rec
  Bc <- kua2_read_done(kua2_bundle_file(root, "r1", "kt_cpl"))$rec
  kt_ok("bundle: every check passes (own and coupled)", all(B$checks$pass) && all(Bc$checks$pass) && all(c("a_map_bit_for_bit", "b_closed_formula", "c_library_build", "d_engine_build") %in% B$checks$check))
  kt_ok("bundle: the refitted fit is kept for an own data set only", file.exists(kua2_refit_file(root, "r1", "kt_own")) && !file.exists(kua2_refit_file(root, "r1", "kt_cpl")))
  n <- B$nodes; counts <- kt_counts_off()
  K <- readRDS(kua2_record_file(fs, "stored", "forecast", "karst", "r1", own$k_id))
  rd <- K$map$k; off <- sort(setdiff(rownames(counts)[counts[, 2L] > 0], rd), method = "radix")
  kt_ok("bundle: nodes are R_d in the stored order, then the rest of the start in radix order", identical(n$k, c(rd, off)) && length(off) >= 2L && all(n$on_rd == (n$k %in% rd)))
  kt_ok("bundle: the start and its cells", identical(B$parent, counts[counts[, 2L] > 0, 2L]) && identical(n$cells_p0[n$on_p0], unname(B$parent[n$k[n$on_p0]])) && all(n$on_p0 == (n$k %in% names(B$parent))))
  hit <- match(n$k, rownames(counts))
  kt_ok("bundle: training cells per time point", identical(n$cells_t1, ifelse(is.na(hit), 0, unname(counts[hit, 1L]))) && identical(n$cells_t2, ifelse(is.na(hit), 0, unname(counts[hit, 2L]))))
  fit <- readRDS(kua2_refit_file(root, "r1", "kt_own"))
  kt_ok("bundle: dropped = a training cell and outside the fit domain", setequal(n$k[n$dropped], intersect(as.character(fit$dropped), rownames(counts))) && sum(n$dropped & !n$on_rd) >= 2L && sum(n$dropped & n$on_rd) >= 1L)
  pr <- stats::predict(fit, n$k)
  selfh <- vapply(n$k, function(k) kt_q(k, k, 5e-5), 0)
  kt_ok("bundle: v is 2P - 1 of the karyotype itself", kt_close(n$self, unname(selfh), 1e-12) && kt_close(n$v, unname(pmax(2 * selfh - 1, 0.05)), 1e-12) && !any(n$floor_hit))
  vh <- unname(2 * selfh - 1)
  kt_ok("bundle: mean_model = (r + F) / v", kt_close(n$mean_model, (pr$relative_fitness + fit$trend$reference$fitness) / vh, 1e-9))
  kt_ok("bundle: mean_g0 on R_d is as_alfak's own output, off R_d (r + L) / v", identical(n$mean_g0[seq_along(rd)], K$map$mean) && kt_close(n$mean_g0[-seq_along(rd)], (pr$relative_fitness[-seq_along(rd)] + B$L) / vh[-seq_along(rd)], 1e-9))
  kt_ok("bundle: the two standard deviations are the model's and the calibrated one over v", kt_close(n$sd_model, pr$relative_sd_model / vh, 1e-9) && kt_close(n$sd_cal, pr$relative_sd / vh, 1e-9) && any(n$sd_cal > n$sd_model * 1.0001))

  d <- readRDS(kua2_draws_file(root, "r1", "kt_own"))
  point <- n$r / n$v
  for (set in c("model", "cal")) {
    m <- d[[set]]; sd <- if (set == "model") n$sd_model else n$sd_cal
    odd <- seq(1L, 49L, 2L)
    kt_ok(paste("draws", set, ": 50 columns, row means are the point value within 1e-10"), ncol(m) == 50L && kt_close(rowMeans(m), point, 1e-10))
    kt_ok(paste("draws", set, ": row standard deviation is the stated one"), kt_close(apply(m, 1L, stats::sd), sd, 1e-10))
    kt_ok(paste("draws", set, ": pair j is columns 2j - 1 and 2j, mirrored about the point"), kt_close(as.numeric((m[, odd] + m[, odd + 1L]) / 2), rep(point, 25L), 1e-10) && max(abs(m[, odd] - point)) > 0)
  }
  # the two sets by hand: same generator state (from the key), relative_sd replaced for the model set, 25 deviations over all nodes, mirrored and scaled
  solver <- utils::getFromNamespace("sparse_joint_rebuild", "karst")(fit)$solver
  hex <- digest::digest("karst_next|UA|draws|kt_own", algo = "sha256", serialize = FALSE)
  seed <- as.integer((strtoi(substr(hex, 1L, 4L), 16L) * 65536 + strtoi(substr(hex, 5L, 8L), 16L)) %% 2147483647)
  kind <- utils::getFromNamespace("alfak_rng_kind", "karst")
  for (set in c("model", "cal")) {
    p <- pr; if (set == "model") p$relative_sd <- pr$relative_sd_model
    RNGkind(kind[[1L]], kind[[2L]], kind[[3L]]); set.seed(seed)
    z <- utils::getFromNamespace("sparse_joint_relative_draws", "karst")(fit, solver, n$k, p, 25L)$relative
    suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))
    sd <- if (set == "model") pr$relative_sd_model else pr$relative_sd
    spread <- sqrt(2 * rowSums(z^2) / 49)
    want <- (pr$relative_fitness + z[, 3L] * sd / spread) / vh
    kt_ok(paste("draws", set, ": column 5 by hand (pair 3, from the stated seed)"), kt_close(unname(d[[set]][, 5L]), want, 1e-10))
  }
  kt_ok("draws: the generator is left as it was", identical(RNGkind()[1L], "Mersenne-Twister"))

  # check (a): a stored map that differs in one value is seen
  aa <- list(minobs = 10L, nboot = 500L, n0 = 5e4, nb = 2e6, first_time = 0)
  kmap <- K$map; kmap$mean[3L] <- kmap$mean[3L] + 1e-12
  sub <- kn_e2_subseed(paste0("fit|kt_own|karst|default"), "as_alfak")
  bb <- kua2_bundle(fit, kmap, counts, 5e-5, aa, sub, TRUE, "kt_own", kua2_api())$bundle
  kt_ok("bundle check (a): a stored map that differs by 1e-12 fails", !bb$checks$pass[bb$checks$check == "a_map_bit_for_bit"] && bb$checks$pass[bb$checks$check == "b_closed_formula"])
  bb <- kua2_bundle(fit, K$map, counts, 5.01e-5, aa, sub, TRUE, "kt_own", kua2_api())$bundle
  kt_ok("bundle: a beta of the fit other than the forecast beta fails", !bb$checks$pass[bb$checks$check == "beta_of_fit_is_the_forecast_beta"])
  kt_ok("check (b) leaves out floor hits and sees the others", kua2_closed_diff(c(1, 2), c(0.05, 1), 0.5, c(99, 2.5), c(TRUE, FALSE)) == 0 && isTRUE(all.equal(kua2_closed_diff(c(1, 2), c(0.5, 1), 0.5, c(3, 2.6), c(FALSE, FALSE)), 0.1)))
  kt_ok("the floor of v is 0.05", identical(KUA2$floor_v, 0.05))
  # checks (c) and (d): another library build than the stored record's is a stop
  again <- kua2_bundle_file(root, "r1", "kt_cpl")
  unlink(c(again, paste0(again, ".run.tsv")))
  other <- paste(strrep("0", 64L), strrep("1", 64L), sep = ";")
  Ff <- kua2_record_file(fs, "stored", "fit", "karst", "r1", cpl$fit_id); Kc <- kua2_record_file(fs, "stored", "forecast", "karst", "r1", cpl$k_id)
  bundle_with <- function(f, change, field) kt_altered(f, change, function(sha) {
    x <- cpl
    if (field == "fit") {
      x$fit_sha <- sha
      kt_altered(Kc, function(r) { r$fit_ids$sha256 <- sha; r }, function(ksha) { x$k_sha <- ksha; kua2_fit_task(fs, root, kt_table(fs, "one.tsv", list(c(list(task = 1L, row_id = "x", kind = "bundle"), x))), 1L) })
    } else { x$k_sha <- sha; kua2_fit_task(fs, root, kt_table(fs, "one.tsv", list(c(list(task = 1L, row_id = "x", kind = "bundle"), x))), 1L) }
  })
  kt_stops("check (c): a fit record of another karst build is a stop", bundle_with(Ff, function(r) { r$extra$build$build_id <- other; r }, "fit"), "check \\(c\\)")
  kt_stops("check (d): a K0 record of another engine build is a stop", bundle_with(Kc, function(r) { r$engine$build$build_id <- other; r }, "K0"), "check \\(d\\)")
  kt_stops("a fit record other than the one K0 was made from is refused", bundle_with(Ff, function(r) { r$extra$note <- 1; r }, "K0"), "")
  kt_ok("no bundle is left after a failed check", !file.exists(again))
  invisible(utils::capture.output(kua2_fit_task(fs, root, kt_table(fs, "one.tsv", list(c(list(task = 1L, row_id = "x", kind = "bundle"), cpl))), 1L)))
})

kt_block("forecasts", {
  mk <- list(c("K0", "abm5"), c("K0", "det"), c("K0", "abm20"), c("K0m", "abm5"), c("K0m", "det"), c("K0m", "abm20"), c("F1a-g0", "det"), c("F1a-m", "abm5"), c("F1a-m", "det"),
             c("F1b-g0", "abm5"), c("F1b-m", "det"), c("F1c-m", "abm5"), c("F1c-m", "det"), c("N", "det"), c("T", "det"), c("N-g0", "det"), c("N-gm", "det"))
  rows <- list(); i <- 0L
  for (ds in list(own, cpl)) for (m in mk) { i <- i + 1L; rows[[i]] <- kt_fc_row(ds, i, m[1L], m[2L]) }
  tf <- kt_table(fs, "fc.tsv", rows)
  for (j in seq_len(i)) invisible(utils::capture.output(kua2_fc_task(fs, root, tf, j, det_dir)))
  rec_of <- function(ds, a, e) kua2_read_done(kua2_fc_file(root, a, e, "r1", ds))$rec
  K <- readRDS(kua2_record_file(fs, "stored", "forecast", "karst", "r1", own$k_id))
  k5 <- rec_of("kt_own", "K0", "abm5")
  kt_ok("K0 on the ABM gives the stored record bit for bit", identical(k5$replicates, K$replicates) && identical(k5$q, K$q) && all(unlist(k5$extra$remake)))
  k20 <- rec_of("kt_own", "K0", "abm20")
  kt_ok("20 runs: the first five are the stored five, 6 to 20 follow the same key", length(k20$replicates) == 20L && identical(k20$replicates[1:5], K$replicates) &&
          identical(k20$seed_keys[c(6L, 20L)], c("E1|forecast_abm|kt_own|6", "E1|forecast_abm|kt_own|20")) && identical(k20$seeds, kn_run2_seed(k20$seed_keys)))
  m5 <- rec_of("kt_own", "K0m", "abm5"); m20 <- rec_of("kt_own", "K0m", "abm20")
  kt_ok("20 runs of K0m hold its 5 runs first", identical(m20$replicates[1:5], m5$replicates))
  r <- rec_of("kt_own", "F1b-m", "det")
  kt_ok("records carry arm, engine, method and variant", identical(c(r$ua_arm, r$ua_engine, r$method, r$variant, r$arm), c("F1b-m", "det", "karst", "none", "oracle")) &&
          identical(rec_of("kt_own", "T", "det")$method, "ref_true_landscape") && identical(rec_of("kt_own", "N-gm", "det")$method, "ref_neutral"))
  kt_ok("a reference record says that it read truth, a method record that it did not", isTRUE(rec_of("kt_own", "N-g0", "det")$truth_read) && isFALSE(r$truth_read))
  kt_ok("F1b holds every starting cell, K0 does not (start outside R_d)", isTRUE(all.equal(r$start_share, 1)) && rec_of("kt_own", "K0m", "det")$start_share < 1)
  kt_ok("DET records report the lost mass per day", all(names(r$extra$lost) == c("11", "26", "70")) && all(r$extra$lost > 0 & r$extra$lost < 1) && identical(r$engine$name, "DET"))
  cK <- readRDS(kua2_record_file(fs, "stored", "forecast", "karst", "r1", cpl$k_id))
  kt_ok("start inside R_d: F1 on the ABM = K0 bit for bit, end to end", identical(rec_of("kt_cpl", "F1b-g0", "abm5")$q, cK$q) && identical(rec_of("kt_cpl", "F1b-g0", "abm5")$replicates, cK$replicates) &&
          identical(rec_of("kt_cpl", "F1c-m", "abm5")$replicates, rec_of("kt_cpl", "K0m", "abm5")$replicates) && identical(rec_of("kt_cpl", "F1a-m", "abm5")$q, rec_of("kt_cpl", "K0m", "abm5")$q))
  kt_ok("start inside R_d: the DET maps agree too", identical(rec_of("kt_cpl", "F1a-g0", "det")$q, rec_of("kt_cpl", "K0", "det")$q) && identical(rec_of("kt_cpl", "F1b-m", "det")$q, rec_of("kt_cpl", "K0m", "det")$q))
  out <- utils::capture.output(kua2_fc_task(fs, root, tf, 1L, det_dir))
  kt_ok("a row that exists is verified and not run again", any(grepl("EXISTS", out)))
  # K0 must come out again: a stored record with one share moved is a stop
  Kf <- kua2_record_file(fs, "stored", "forecast", "karst", "r1", own$k_id)
  keep <- list(readBin(Kf, "raw", file.size(Kf)), readLines(paste0(Kf, ".run.tsv")))
  rec <- readRDS(Kf); rec$replicates[[1L]][[1L]][1L] <- rec$replicates[[1L]][[1L]][1L] * (1 + 1e-12)
  items <- utils::read.delim(paste0(Kf, ".run.tsv"), stringsAsFactors = FALSE, colClasses = "character")
  saveRDS(rec, Kf); items$value[items$item == "result_sha256"] <- digest::digest(file = Kf, algo = "sha256")
  utils::write.table(items, paste0(Kf, ".run.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  moved <- own; moved$k_sha <- digest::digest(file = Kf, algo = "sha256")
  unlink(kua2_fc_file(root, "K0", "abm5", "r1", "kt_own")); unlink(paste0(kua2_fc_file(root, "K0", "abm5", "r1", "kt_own"), ".run.tsv"))
  tf2 <- kt_table(fs, "fc2.tsv", list(kt_fc_row(moved, 1L, "K0", "abm5")))
  kt_stops("a stored record other than the bundle's is refused", kua2_fc_task(fs, root, tf2, 1L, det_dir), "another K0 record")
  kt_stops("a stored K0 that does not come out again is a stop", kua2_check_against_k0("K0", "abm5", k5, rec, "x"), "does not come out again")
  writeBin(keep[[1L]], Kf); writeLines(keep[[2L]], paste0(Kf, ".run.tsv"))

  # V2 from these records, with the number of data sets of this made-up study
  # V2 judges against the DET library that V1 judged, so V1's summary comes first
  v1f <- file.path(root, "det_checks", "V1", "v1_summary.tsv"); dir.create(dirname(v1f), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(data.frame(toy = "made_up", pass = TRUE, det_lib_sha256 = DL$lib_sha256), v1f, sep = "\t", quote = FALSE, row.names = FALSE)
  tv <- kt_table(fs, "v2.tsv", list(own, cpl))
  invisible(utils::capture.output(s <- kua2_v2_task(fs, root, tv, n_need = 2L, line = 2L)))
  kt_ok("V2 from stored records: both maps, three days, two data sets", identical(s$summary$map, c("K0", "K0m")) && all(s$summary$n_complete == 2L) && file.exists(file.path(root, "det_checks", "V2", "v2_summary.tsv")) &&
          nrow(utils::read.delim(file.path(root, "det_checks", "V2", "v2_days.tsv"))) == 12L)
  kt_stops("V2 is not written twice", kua2_v2_task(fs, root, tv, n_need = 2L, line = 2L), "already written")
  kt_stops("V2 takes 40 data sets", kua2_v2_task(fs, root, tv), "40 data sets")
})

quit(status = if (kt_done()) 1L else 0L)
