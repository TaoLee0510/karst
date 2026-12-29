# test_ua_p3_Ver2.R -- Ver2 (fix round UA_P3F: the tests of M1, M2, S1, S3, R1, R2). Line UA, pre-diagnostic P3 (design/D_UA_P3_r2.md part 4): the five rows of the test table, the walks, the rule with each outcome, the refusals, and one planted defect per check.
# A new file. Made-up data only; no real record is read; no score of a real data set is made.
#
#   Rscript R/tests/test_ua_p3_Ver2.R [pattern ...]   one core; patterns select checks by name. Without karst and alfakR in R_LIBS the blocks on a real objective are left out and said so; with them (R_LIBS = lib_alfak_dev_f93b2d2 and the
#                                           pinned karst library) they run: the gradient row of part 4 and the whole chain count, pick, task, score on made-up counts.
#   KT_STUDY the study folder whose frozen files are sourced (default: two levels above this file); KT_CODE: folder whose own files are tested (default: the study)
# A planted defect is a copy of one own file with one piece of text replaced (the piece must occur exactly once), loaded apart; the named check must fail on it.
# Exit 0 = every check passes on the code and fails on its planted defect.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(Sys.getenv("KT_STUDY", file.path(dirname(this), "..", "..")))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
Sys.setenv(KN_STUDY = KT_STUDY)
suppressPackageStartupMessages(library(digest))
for (f in c("kn_ua_p3_quadrature_Ver2.R", "kn_ua_p3_pick_Ver2.R")) sys.source(file.path(KT_CODE, "R", f), globalenv())
kup3_load(KT_STUDY)
source(file.path(KT_CODE, "R", "tests", "kn_ua_p3_test_lib_Ver2.R"))
# the split guard, on made-up design tables, from here on: no real table is opened by any check
kn_split_guard_start(tables_dir = file.path(kt_study_base("guard_0", "kt_guard0"), "design", "tables"))
HAVE_PKG <- requireNamespace("karst", quietly = TRUE) && requireNamespace("alfakR", quietly = TRUE)
if (HAVE_PKG) invisible(suppressPackageStartupMessages({ loadNamespace("karst"); loadNamespace("alfakR") }))

OWN <- c(quadrature = "R/kn_ua_p3_quadrature_Ver2.R", pick = "R/kn_ua_p3_pick_Ver2.R", score = "R/kn_ua_p3_score_Ver2.R")
kt_env <- function(planted = NULL) {
  E <- new.env(parent = globalenv())
  for (n in names(OWN)) {
    f <- file.path(KT_CODE, OWN[[n]])
    if (!is.null(planted) && planted$file == n) {
      txt <- paste(readLines(f), collapse = "\n")
      hits <- gregexpr(planted$from, txt, fixed = TRUE)[[1L]]
      if (length(hits) != 1L || hits[1L] < 0L) stop("the planted defect's text does not occur exactly once: ", planted$from, call. = FALSE)
      eval(parse(text = sub(planted$from, planted$to, txt, fixed = TRUE)), E)
    } else sys.source(f, envir = E)
  }
  E
}
stops <- function(expr, pattern) { e <- tryCatch({ expr; NULL }, error = function(e) e); !is.null(e) && grepl(pattern, conditionMessage(e)) }
near <- function(a, b, tol) length(a) == length(b) && all(is.finite(a)) && all(is.finite(b)) && max(abs(a - b)) <= tol

CHECKS <- list(); PLANTED <- list()
check <- function(name, fun, planted = list()) { CHECKS[[name]] <<- fun; PLANTED[[name]] <<- planted }
plant <- function(file, from, to) list(file = file, from = from, to = to)

# ---- the rule and the grid ------------------------------------------------------------------------------------------------------------------

check("Gauss-Hermite: the 5-point rule is the tabulated one and integrates x^8 exp(-x^2)", function(E) {
  g <- E$kup3_gh(5L)
  near(g$x, c(-2.020182870456086, -0.958572464613819, 0, 0.958572464613819, 2.020182870456086), 1e-12) &&
    near(g$w, c(0.01995324205905, 0.3936193231522, 0.9453087204829, 0.3936193231522, 0.01995324205905), 1e-12) && near(sum(g$w * g$x^8), sqrt(pi) * 105 / 16, 1e-10) &&
    nrow(E$kup3_grid(7L)$z) == 49L && near(sum(exp(E$kup3_grid(7L)$logw)), pi, 1e-10)
}, list(plant("quadrature", "w <- sqrt(pi) * e$vectors[1L, o]^2", "w <- pi * e$vectors[1L, o]^2")))

# ---- rows 1 and 2 of part 4 -------------------------------------------------------------------------------------------------------------------

check("row 1: Gaussian ell with the package's A: quad = normal (and curv = normal) within 1e-10", function(E) {
  t <- kt_gauss(E)
  v <- E$kup3_values(t$model, t$states, "kt", chunk = 1L, n_full = 0L)
  n <- v$nodes
  nrow(n) == 2L && near(n$quad, n$normal, 1e-10) && near(n$sd_quad, n$sd_normal, 1e-10) && near(n$curv, n$normal, 1e-10) && v$sd_check <= 1e-8
}, list(plant("quadrature", "kup3_logw_quad <- function(grid, dl) grid$logw + dl + rowSums(grid$z^2)", "kup3_logw_quad <- function(grid, dl) grid$logw + dl + 0.5 * rowSums(grid$z^2)"),
        plant("quadrature", "B <- Cc %*% Ci", "B <- Cc %*% diag(1 / diag(Cii))"),
        plant("quadrature", "kup3_logw_curv <- function(grid, d, D) grid$logw - 0.5 * rowSums((d %*% D) * d)", "kup3_logw_curv <- function(grid, d, D) grid$logw - 1.0 * rowSums((d %*% D) * d)")))

check("row 2: a linear map of g in place of exp: normal = mode within 1e-10 (value and sd)", function(E) {
  t <- kt_gauss(E, h = function(x) 0.3 + 2 * x, dh = function(x) rep(2, length(x)))
  v <- E$kup3_values(t$model, t$states, "kt", n_full = 0L)
  near(v$nodes$normal, v$nodes$mode, 1e-10) && near(v$nodes$sd_normal, v$nodes$sd_model, 1e-10) && all(v$nodes$var_rest > 0)
}, list(plant("quadrature", "var_rest <- max(states$sd_model[cs[j]]^2 - pr$var_path, 0)", "var_rest <- states$sd_model[cs[j]]^2"),
        plant("quadrature", "sd = sqrt(sum(W * (r - v)^2) + var_rest)", "sd = sqrt(sum(W * (r - v)^2))")))

check("the reference is weighted as the package does: the value at u_hat is the mode value", function(E) {
  t <- kt_gauss(E)
  near(vapply(1:4, function(i) E$kup3_r(t$model, t$model$uhat, i), 0), t$states$mode, 1e-12)
}, list(plant("quadrature", "omega = omega / sum(omega)", "omega = omega / length(omega)")))

check("the linearised sd along the whole of C is relative_sd_model (a changed model sd is seen)", function(E) {
  t <- kt_gauss(E)
  s <- t$states; s$sd_model <- s$sd_model * 1.01
  E$kup3_values(t$model, t$states, "kt", n_full = 0L)$sd_check <= 1e-8 && E$kup3_values(t$model, s, "kt", n_full = 0L)$sd_check > 1e-3
}, list(plant("quadrature", "sd_check <- max(abs(sd_lin - states$sd_model[sp]) / (1e-8 + states$sd_model[sp]))", "sd_check <- 0")))

# ---- rows 3 and 4 of part 4: one node against an 801 x 801 grid -------------------------------------------------------------------------------

ROW3 <- new.env(); ROW4 <- new.env()
check("row 3: residual sd 0.02, counts 0 and 1, 11 and 26 days: quad (5 points) within 0.01 sd of the grid", function(E) {
  ok <- TRUE
  for (dt in c(11, 26)) {
    t <- kt_one_node(E, c(0, 1), dt, 0.02)
    key <- paste("r3", dt); if (is.null(ROW3[[key]])) ROW3[[key]] <- t$answer()
    a <- ROW3[[key]]
    v <- E$kup3_values(t$model, t$states, "kt", n_full = 0L)
    e <- abs(v$nodes$quad - a[["mean"]]) / a[["sd"]]
    if (!isTRUE(ROW3$said)) cat(sprintf("    row 3, %d days: |quad - grid| = %.5f sd, mode off by %.3f sd\n", dt, e, abs(v$nodes$mode - a[["mean"]]) / a[["sd"]]))
    ok <- ok && e <= 0.01
  }
  ROW3$said <- TRUE
  ok
}, list(plant("quadrature", "kup3_logw_quad <- function(grid, dl) grid$logw + dl + rowSums(grid$z^2)", "kup3_logw_quad <- function(grid, dl) grid$logw + dl")))

check("row 4: residual sd 0.05 and 0.2, 11, 26, 70 days, counts 0/0, 0/1, 1/1: at 25 points mean within 0.02 sd and sd within 2% of the grid", function(E) {
  ok <- TRUE; worst <- c(m25 = 0, s25 = 0, m5 = 0, s5 = 0, m7 = 0, s7 = 0)
  for (res in c(0.05, 0.2)) for (dt in c(11, 26, 70)) for (y in list(c(0, 0), c(0, 1), c(1, 1))) {
    key <- paste(res, dt, y[1L], y[2L])
    t <- kt_one_node(E, y, dt, res)
    if (is.null(ROW4[[key]])) ROW4[[key]] <- t$answer()
    a <- ROW4[[key]]
    v25 <- E$kup3_values(t$model, t$states, "kt", n_pts = 25L, n_full = 0L)$nodes
    e <- c(abs(v25$quad - a[["mean"]]) / a[["sd"]], abs(v25$sd_quad / a[["sd"]] - 1))
    if (!isTRUE(ROW4$said)) {
      v5 <- E$kup3_values(t$model, t$states, "kt", n_full = 0L)$nodes
      worst <- pmax(worst, c(e, abs(v5$quad - a[["mean"]]) / a[["sd"]], abs(v5$sd_quad / a[["sd"]] - 1), abs(v5$quad7 - a[["mean"]]) / a[["sd"]], abs(v5$sd_quad7 / a[["sd"]] - 1)))
    }
    ok <- ok && all(is.finite(e)) && e[1L] <= 0.02 && e[2L] <= 0.02
  }
  if (!isTRUE(ROW4$said)) cat(sprintf("    row 4, worst of 18 cases: 25 points mean %.4f sd, sd %.2f%%; reported, not judged: 5 points mean %.3f sd, sd %.1f%%; 7 points mean %.3f sd, sd %.1f%%\n",
                                      worst[1L], 100 * worst[2L], worst[3L], 100 * worst[4L], worst[5L], 100 * worst[6L]))
  ROW4$said <- TRUE
  ok
}, list(plant("quadrature", "kup3_r <- function(model, u, i) model$s[i] * model$h(u[model$g[i]])", "kup3_r <- function(model, u, i) model$h(u[model$g[i]])"),
        plant("quadrature", "d <- sqrt(2) * grid$z %*% t(prep$L)", "d <- grid$z %*% t(prep$L) / 2")))

# ---- full ---------------------------------------------------------------------------------------------------------------------------------

check("full: on a Gaussian ell it equals normal", function(E) {
  t <- kt_gauss(E)
  v <- E$kup3_values(t$model, t$states, "kt")
  all(v$nodes$full_sel) && near(v$nodes$full, v$nodes$normal, 1e-7) && near(v$nodes$sd_full, v$nodes$sd_normal, 1e-7) && v$n_eval[["full"]] > 0
}, list(plant("quadrature", "r[k] <- kup3_r(model, z$u, prep$i)", "r[k] <- kup3_r(model, z$u, prep$i) * 1.001")))

FULL <- new.env()
check("full: conditional mode and -1/2 log det reproduce the fine grid where the Laplace step is exact (25 points, within 0.02 sd)", function(E) {
  t <- kt_cond(E)
  if (is.null(FULL$a)) FULL$a <- t$answer()
  a <- FULL$a
  pr <- E$kup3_prep(t$model, E$kup3_ref(t$model), 1L, E$kup3_columns(t$model, 1L))
  f <- E$kup3_full(t$model, pr, E$kup3_grid(25L), 0)
  f$ok && abs(f$value - a[["mean"]]) <= 0.02 * a[["sd"]] && abs(f$sd / a[["sd"]] - 1) <= 0.02
}, list(plant("quadrature", "- 0.5 * z$logdet + sum", "+ sum"),
        plant("quadrature", "if (max(abs(gr)) < tol) { converged <- TRUE; break }", "{ converged <- TRUE; break }")))

check("full: the nodes are the first 20 by SHA-256 of UA|p3|full|<dataset_id>|<karyotype>", function(E) {
  k <- paste0("2.2.", 1:40)
  h <- vapply(k, function(x) digest(paste0("UA|p3|full|ds_a|", x), algo = "sha256", serialize = FALSE), "")
  want <- names(sort(h, method = "radix"))[1:20]
  identical(E$kup3_full_pick("ds_a", k), unname(want)) && length(E$kup3_full_pick("ds_a", k[1:7])) == 7L && !identical(E$kup3_full_pick("ds_b", k), unname(want))
}, list(plant("quadrature", "karyotypes[order(h, method = \"radix\")]", "karyotypes[order(karyotypes, method = \"radix\")]")))

# ---- sparse nodes, unstable -------------------------------------------------------------------------------------------------------------------

check("sparse node: not a major and y0 + y1 at most 2", function(E) {
  s <- data.frame(major = c(TRUE, FALSE, FALSE, FALSE, FALSE), y0 = c(0, 0, 1, 2, 3), y1 = c(0, 0, 1, 0, 0))
  identical(E$kup3_sparse_states(s), 2:4)
}, list(plant("quadrature", "states$y0 + states$y1 <= max_cells", "states$y0 + states$y1 < max_cells")))

check("unstable: value by 0.1 sd, sd by 10% of the 5-point sd (or of the 7-point sd), a weight above 0.9, or no value", function(E) {
  u <- function(...) E$kup3_unstable(...)
  identical(u(c(0, 0), c(0.09, 0.11), c(1, 1), c(1, 1), c(1, 1), c(0.5, 0.5)), c(FALSE, TRUE)) &&
    identical(u(c(0, 0), c(0, 0), c(1, 1), c(1.09, 1.11), c(1, 1), c(0.5, 0.5)), c(FALSE, TRUE)) &&
    identical(u(c(0, 0), c(0, 0), c(1, 1), c(1, 1), c(1, 1), c(0.89, 0.91)), c(FALSE, TRUE)) && u(NA_real_, 0, 1, 1, 1, 0.5) &&
    !u(0, 0, 1, 0.905, 1, 0.5) && u(0, 0, 1, 0.905, 1, 0.5, ref = "seven")
}, list(plant("quadrature", "w_max > KUP3$unstable_weight", "w_max > 1"), plant("quadrature", "abs(v5 - v7) > KUP3$unstable_value * sd_model", "abs(v5 - v7) > sd_model")))

# ---- the count and the walks --------------------------------------------------------------------------------------------------------------------

check("count: sparse, a benchmark node of the node table, with a finite rate", function(E) {
  nodes <- data.frame(karyotype = c("a", "b", "c", "d", "e", "f"), in_benchmark = c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE), rate = c(1, 1, 1, NA, 1, 1))
  E$kup3_count_one(nodes, c("a", "b", "c", "d", "e", "f"), "a", c(a = 100, b = 2, c = 3, d = 1, zz = 1)) == 2L
}, list(plant("pick", "& is.finite(nodes$rate)", ""), plant("pick", "cells <= max_cells", "cells <= max_cells + 1"), plant("pick", "cells[is.na(cells)] <- 0", "cells[is.na(cells)] <- 99")))

# A second walk written apart: walks over the hash order, one more data set per base allowed at each walk.
kt_walk_ref <- function(x, rate) {
  z <- x[x$rate_id == rate & x$n_scored >= 20, ]
  z <- z[order(vapply(z$dataset_id, function(d) digest(paste0("UA|p3|", d), algo = "sha256", serialize = FALSE), ""), method = "radix"), ]
  got <- character(0)
  for (allowed in 1:10) for (i in seq_len(nrow(z))) {
    if (length(got) == 4L) return(got)
    if (!(z$dataset_id[i] %in% got) && sum(z$base_seed[match(got, z$dataset_id)] == z$base_seed[i]) < allowed) got <- c(got, z$dataset_id[i])
  }
  got
}
WALK_X <- rbind(data.frame(dataset_id = sprintf("a%02d", 1:8), rate_id = "lit1", base_seed = c("b1", "b1", "b1", "b1", "b2", "b2", "b2", "b2"), n_scored = 30L),
                data.frame(dataset_id = sprintf("c%02d", 1:12), rate_id = "lit2", base_seed = rep(c("b1", "b2", "b3", "b4", "b5", "b6"), 2), n_scored = c(19L, 20L, rep(30L, 10))),
                data.frame(dataset_id = sprintf("e%02d", 1:9), rate_id = "lit3", base_seed = rep(c("b1", "b2", "b3"), 3), n_scored = 25L))
check("walks: per rate, one per base first, then a second; fewer than 20 scored nodes struck out", function(E) {
  w <- E$kup3_walk(WALK_X)
  ok <- nrow(w) == 12L && !("c01" %in% w$dataset_id)
  for (r in c("lit1", "lit2", "lit3")) ok <- ok && identical(w$dataset_id[w$rate_id == r], kt_walk_ref(WALK_X, r))
  ok <- ok && identical(sort(w$walk[w$rate_id == "lit1"]), c(1L, 1L, 2L, 2L)) && all(w$walk[w$rate_id == "lit2"] == 1L) && identical(sort(w$walk[w$rate_id == "lit3"]), c(1L, 1L, 1L, 2L))
  x <- WALK_X; x$n_scored[x$rate_id == "lit2"] <- 20L
  ok && nrow(E$kup3_walk(x)) == 12L && stops(E$kup3_walk(x[x$dataset_id %in% c("c01", "c02", "c03") | x$rate_id != "lit2", ]), "rate lit2 has 3")
}, list(plant("pick", "if (have <= round)", "if (TRUE)"), plant("pick", "x$n_scored >= min_scored", "x$n_scored > min_scored"),
        plant("pick", "z <- z[order(kup3_walk_hash(z$dataset_id), method = \"radix\"), , drop = FALSE]", "z <- z")))

check("walks: the bases of a rate's walk count for that rate only; the other reading (all rates) differs", function(E) {
  x <- rbind(data.frame(dataset_id = sprintf("p%d", 1:4), rate_id = "lit1", base_seed = sprintf("b%d", 1:4), n_scored = 30L),
             data.frame(dataset_id = sprintf("q%d", 1:8), rate_id = "lit2", base_seed = sprintf("b%d", 1:8), n_scored = 30L),
             data.frame(dataset_id = sprintf("r%d", 1:4), rate_id = "lit3", base_seed = sprintf("b%d", 1:4), n_scored = 30L))
  a <- E$kup3_walk(x); b <- E$kup3_walk(x, scope = "all")
  identical(a$dataset_id[a$rate_id == "lit2"], kt_walk_ref(x, "lit2")) && setequal(b$base_seed[b$rate_id == "lit2"], sprintf("b%d", 5:8)) && !setequal(a$dataset_id, b$dataset_id)
}, list(plant("pick", "if (scope == \"all\") have <- have + sum(done == base[i])", "have <- have + sum(done == base[i])")))

# ---- the rule, each outcome ---------------------------------------------------------------------------------------------------------------------

kt_rule_frame <- function(se = 12, cov = 12, slow = 0, full = 0) {
  data.frame(se_mode = rep(1, 12), se_quad = c(rep(0.9, se), rep(1.1, 12 - se)), cov_mode = rep(0.80, 12), cov_quad = c(rep(0.90, cov), rep(0.70, 12 - cov)),
             time_quad = c(rep(9, slow), rep(2, 12 - slow)), time_fit = rep(10, 12), full_med_sd = c(rep(0.2, full), rep(0.05, 12 - full)))
}
reading <- function(E, ...) E$kup3_decide(kt_rule_frame(...))$reading
check("rule: 10 of 12, 10 of 12 and time in all 12: M5 may be proposed", function(E) {
  d <- E$kup3_decide(kt_rule_frame(10, 10))
  d$reading == "M5 may be proposed at G2B" && d$rule1_sets == 10L && near(d$rule1_sign_p, 79 / 4096, 1e-12) && reading(E) == "M5 may be proposed at G2B"
}, list(plant("score", "r1 <- sum(se_better) >= KUP3$sets_needed", "r1 <- sum(se_better) > KUP3$sets_needed"), plant("score", "r2 <- sum(cov_better) >= KUP3$sets_needed", "r2 <- sum(cov_better) > KUP3$sets_needed")))
check("rule: 9 of 12 in the error or in the coverage: M5 closes", function(E) reading(E, se = 9) == "M5 closes" && reading(E, cov = 9) == "M5 closes",
      list(plant("score", "r1 <- sum(se_better) >= KUP3$sets_needed", "r1 <- sum(se_better) >= 9L")))
check("rule: only the time fails, in one data set: M5 closes and time alone is named", function(E) {
  d <- E$kup3_decide(kt_rule_frame(slow = 1))
  d$reading == "M5 closes; time alone closed it" && d$only_rule3_failed && d$rule3_sets == 11L
}, list(plant("score", "r3 <- all(time_ok)", "r3 <- mean(time_ok) > 0.5")))
check("rule: rules fail and |full - quad| above 0.1 sd in 3 data sets: not decided by this shortcut (2 sets: M5 closes)", function(E) {
  reading(E, se = 9, full = 3) == "not decided by this shortcut" && reading(E, se = 9, full = 2) == "M5 closes" && reading(E, full = 12) == "M5 may be proposed at G2B"
}, list(plant("score", "shortcut <- n_full >= KUP3$full_sets", "shortcut <- n_full > KUP3$full_sets")))
check("rule: only the time fails and the shortcut's condition holds: time alone (the other reading: not decided)", function(E) {
  d <- kt_rule_frame(slow = 2, full = 4)
  E$kup3_decide(d)$reading == "M5 closes; time alone closed it" && E$kup3_decide(d, time_alone_beats_shortcut = FALSE)$reading == "not decided by this shortcut"
}, list(plant("score", "time_only && (time_alone_beats_shortcut || !shortcut)", "time_only && !shortcut")))
check("rule: a tie counts as not met (error, and coverage 1.00 against 0.90); time exactly 0.5 of the fit is met", function(E) {
  d <- kt_rule_frame(); d$se_quad[1:3] <- 1
  e <- kt_rule_frame(); e$cov_mode[1:3] <- 1.0; e$cov_quad[1:3] <- 0.9      # both 0.05 from 0.95: in doubles |0.9 - 0.95| is the smaller by 1e-16
  g <- kt_rule_frame(); g$time_quad <- rep(5, 12)
  f <- kt_rule_frame(); f$se_quad[1] <- NA
  E$kup3_decide(d)$rule1_sets == 9L && E$kup3_decide(e)$rule2_sets == 9L && E$kup3_decide(g)$rule3_met && E$kup3_decide(f)$rule1_sets == 11L && stops(E$kup3_decide(d[-1, ]), "needs 12")
}, list(plant("score", "cov_better <- (abs(d$cov_mode - 0.95) - abs(d$cov_quad - 0.95)) > tol", "cov_better <- abs(d$cov_quad - 0.95) < abs(d$cov_mode - 0.95)"),
        plant("score", "se_better <- (d$se_mode - d$se_quad) > tol * pmax(d$se_mode, d$se_quad)", "se_better <- d$se_quad <= d$se_mode")))

# ---- scoring of one data set, by hand -------------------------------------------------------------------------------------------------------------

kt_score_input <- function() {
  nodes <- data.frame(karyotype = c("K", "L", "s1", "s2", "s3", "x", "y"), distance = c(0L, 0L, 1L, 1L, 1L, 1L, 1L), count_t0 = c(4, 20, 0, 0, 1, 0, 0), count_t1 = c(6, 10, 0, 1, 1, 0, 0),
                      in_benchmark = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE), rate = c(1.00, 1.20, 0.90, 1.05, 0.70, 1.0, NA), stringsAsFactors = FALSE)
  s <- data.frame(karyotype = c("s1", "s2", "s3", "x", "y"), y0 = c(0, 0, 1, 0, 0), y1 = c(0, 1, 1, 0, 0),
                  mode = c(-0.20, 0.00, -0.55, 0, 0), sd_model = c(0.10, 0.05, 0.10, 0.1, 0.1), sd_cal = c(0.30, 0.20, 0.30, 0.1, 0.1),
                  normal = c(-0.18, -0.02, -0.52, 0, 0), sd_normal = c(0.10, 0.05, 0.10, 0.1, 0.1), curv = c(-0.19, -0.02, -0.52, 0, 0), sd_curv = c(0.10, 0.05, 0.10, 0.1, 0.1),
                  quad = c(-0.16, -0.03, -0.45, 0, 0), sd_quad = c(0.02, 0.05, 0.10, 0.1, 0.1), quad7 = c(-0.16, -0.03, -0.45, 0, 0), sd_quad7 = c(0.02, 0.05, 0.1, 0.1, 0.1),
                  w_max = 0.3, var_rest = 0, var_path = 0, full_sel = c(TRUE, TRUE, TRUE, FALSE, FALSE), full = c(-0.13, -0.03, -0.41, NA, NA), sd_full = 0.1, full_why = "",
                  quad25 = c(-0.15, -0.03, -0.45, NA, NA), sd_quad25 = c(0.025, 0.05, 0.10, NA, NA), n_zero = c(0L, 2L, 3L, 0L, 0L), sd_extra = c(0.20, 0.10, 0.20, 0, 0), unstable = c(FALSE, TRUE, FALSE, FALSE, FALSE), stringsAsFactors = FALSE)
  rec <- list(dataset_id = "ds_h", rate_id = "lit1", nodes = s, mode_all = data.frame(karyotype = c("K", "L", "s1"), mode = c(-0.10, 0.04, -0.2)), fit_seconds = 8, quad_seconds = 3,
              n_eval = c(total = 77), sec_per_eval = 0.001, fit_source = "refit", rebuild_seconds = 0.7)
  list(rec = rec, nodes = nodes)
}
check("score: centring from the mode values for every kind of value; squared error, coverage, cells, full, times", function(E) {
  t <- kt_score_input()
  z <- E$kup3_score_one(t$rec, t$nodes)
  shift <- (10 * -0.10 + 30 * 0.04) / 40; tshift <- (10 * 1.00 + 30 * 1.20) / 40
  truth <- c(0.90, 1.05, 0.70) - tshift
  err_m <- c(-0.20, 0.00, -0.55) - shift - truth; err_q <- c(-0.16, -0.03, -0.45) - shift - truth
  cov_m <- mean(abs(err_m) <= 1.96 * c(0.10, 0.05, 0.10)); cov_q <- mean(abs(err_q) <= 1.96 * c(0.02, 0.05, 0.10))
  cal_q <- mean(abs(err_q) <= 1.96 * sqrt(c(0.02, 0.05, 0.10)^2 + c(0.20, 0.10, 0.20)^2))
  g <- z$groups
  d <- abs(c(-0.13, -0.03, -0.41) - c(-0.16, -0.03, -0.45)) / c(0.10, 0.05, 0.10)
  r <- z$row
  r$n_sparse == 5L && r$n_scored == 3L && near(r$se_mode, mean(err_m^2), 1e-12) && near(r$se_quad, mean(err_q^2), 1e-12) && near(r$se_change_pct, 100 * (mean(err_q^2) / mean(err_m^2) - 1), 1e-9) &&
    near(r$cov_mode, cov_m, 1e-12) && near(r$cov_quad, cov_q, 1e-12) && near(r$cov_cal_quad, cal_q, 1e-12) && r$n_cells0 == 1L && r$n_cells12 == 2L &&
    near(g$se[g$value == "quad" & g$group == "cells0"], err_q[1]^2, 1e-12) && near(g$se[g$value == "quad" & g$group == "cells12"], mean(err_q[2:3]^2), 1e-12) &&
    r$n_zero == 5L && r$rebuild_seconds == 0.7 && near(r$quad25_max_sd, 0.1, 1e-12) && near(r$quad25_sd_max_rel, 0.2, 1e-12) &&
    near(r$full_med_sd, stats::median(d), 1e-12) && r$full_n == 3L && near(r$time_ratio, 0.375, 1e-12) && near(r$unstable_scored, 1 / 3, 1e-12) &&
    near(E$kup3_score_one(t$rec, t$nodes, full_sd_ref = "quad")$row$full_med_sd, stats::median(abs(c(-0.13, -0.03, -0.41) - c(-0.16, -0.03, -0.45)) / c(0.02, 0.05, 0.10)), 1e-12)
}, list(plant("score", "err <- (values[[v]] - shift) - truth_rel", "err <- values[[v]] - mean(values[[v]]) - truth_rel"),
        plant("score", "mean(abs(err[k]) <= KUP3$z * sds[[v]][k])", "mean(abs(err[k]) <= sds[[v]][k])"),
        plant("score", "shift <- sum(w[w > 0] * mv)", "shift <- mean(mv)"),
        plant("score", "quad = sqrt(s$sd_quad^2 + s$sd_extra^2))", "quad = s$sd_quad)"),
        plant("score", "d_full <- abs(fu$full - fu$quad) / base", "d_full <- abs(fu$full - fu$mode) / base")))

# ---- the checks of the task ----------------------------------------------------------------------------------------------------------------------

check("gradient check: equal within 1e-8 passes, 2e-8 apart does not", function(E) {
  t <- kt_one_node(E, c(0, 1), 11, 0.1, grid_n = 11L)
  m <- t$model; m$uhat <- m$uhat + c(0.01, 0)
  g <- max(abs(m$grad(m$uhat)))
  E$kup3_gradient_check(m, g)$pass && !E$kup3_gradient_check(m, g + 2e-8)$pass && !E$kup3_gradient_check(m, NA_real_)$pass
}, list(plant("quadrature", "abs(ours - stored_gradient) <= tol", "abs(ours - stored_gradient) <= 1")))

check("the timing refit must equal the fit that is evaluated", function(E) {
  a <- list(summary = data.frame(karyotype = c("a", "b"), relative_fitness = c(0.1, -0.2), relative_sd_model = c(0.02, 0.03)))
  b <- a; b$summary <- b$summary[2:1, ]; c1 <- a; c1$summary$relative_fitness[2] <- -0.2 + 1e-6; d <- a; d$summary$karyotype[2] <- "z"; e <- a; e$summary$relative_sd_model[1] <- 0.02001
  E$kup3_compare_fits(a, b) == 0 && E$kup3_compare_fits(a, c1) > 1e-8 && E$kup3_compare_fits(a, d) == Inf && E$kup3_compare_fits(a, e) > 1e-8
}, list(plant("quadrature", "if (nrow(a) != nrow(b) || anyNA(m)) return(Inf)", "if (nrow(a) != nrow(b) || anyNA(m)) return(0)"),
        plant("quadrature", "max(abs(a$relative_fitness - b$relative_fitness[m]), abs(a$relative_sd_model - b$relative_sd_model[m]))", "max(abs(a$relative_fitness - b$relative_fitness[m]))")))

check("the values part declares needs_truth = FALSE and names no truth object", function(E) {
  src <- paste(deparse(E$kup3_task), deparse(E$kup3_values), deparse(E$kup3_provider), collapse = "\n")
  identical(E$KUP3$needs_truth, FALSE) && !grepl("__truth|truths|in_benchmark|nodes\\$rate", src)
}, list(plant("quadrature", "needs_truth = FALSE,", "needs_truth = TRUE,")))

check("a bundle of step 2A is used only when its check against the stored map passed and it was made from the named records", function(E) {
  ids <- "bd_1"
  fs <- kt_study_base(ids, "kt_bundle")
  dir <- file.path(fs, "results_hpc", "ua", "ua_s2a_20261225"); root <- file.path(fs, "results_hpc", "ua", "ua_p3_20261225")
  row <- list(dataset_id = "bd_1", rate_id = "lit1", ua_group = "pool3", fit_sha = strrep("a", 64), k_sha = strrep("b", 64))
  put <- function(pass = TRUE, fit_sha = row$fit_sha, outcome = "") {
    ff <- kua2_refit_file(dir, "lit1", "bd_1"); dir.create(dirname(ff), recursive = TRUE, showWarnings = FALSE); saveRDS(list(made_up = 1), ff)
    kt_store(kua2_bundle_file(dir, "lit1", "bd_1"), list(dataset_id = "bd_1", outcome = outcome, checks = data.frame(check = "a_map_bit_for_bit", pass = pass), fit_sha256 = kn_run2_sha256(ff),
             sources = data.frame(role = c("K0", "fit"), sha256 = c(row$k_sha, fit_sha), stringsAsFactors = FALSE)))
  }
  get <- function() E$kup3_provider(fs, root, "unused", 1L, row, dir)
  put(); g <- get()
  ok <- g$source == "bundle" && identical(g$fit, list(made_up = 1))
  put(pass = FALSE); ok <- ok && stops(get(), "did not pass")
  put(fit_sha = strrep("c", 64)); ok <- ok && stops(get(), "other stored records")
  put(outcome = "no map"); ok <- ok && stops(get(), "has no map")
  put(); saveRDS(list(made_up = 2), kua2_refit_file(dir, "lit1", "bd_1")); ok && stops(get(), "differs from the sha256")
}, list(plant("quadrature", "if (any(b$checks$pass %in% FALSE) ||", "if (FALSE &&"),
        plant("quadrature", "if (!identical(s$sha256[s$role == \"fit\"], row$fit_sha) ||", "if (FALSE ||"),
        plant("quadrature", "if (!identical(kn_run2_sha256(ff), b$fit_sha256))", "if (FALSE)")))

check("gates: the spec gate and the pilot gate (PASS and the table's sha256) refuse", function(E) {
  fs <- kt_study_base("g_1", "kt_gate")
  sha <- strrep("d", 64)
  ok <- E$kup3_spec_gate(fs) && stops(E$kup3_pilot_gate(fs, sha), "pilot gate file is missing")
  kt_pilot_gate(fs, sha)
  ok <- ok && E$kup3_pilot_gate(fs, sha) && stops(E$kup3_pilot_gate(fs, strrep("e", 64)), "does not hold the sha256") && stops(E$kup3_pilot_gate(fs, "xx"), "64 hex")
  l <- readLines(file.path(fs, "log", "gate_ua_s1_pilot.txt")); l[1L] <- "RECORDED"; writeLines(l, file.path(fs, "log", "gate_ua_s1_pilot.txt"))
  ok <- ok && stops(E$kup3_pilot_gate(fs, sha), "does not say PASS")
  writeLines(c("FAIL", "345c0a59e0326ff96e0f8bf8f3b77cef19dbf048005255a0024a693b0831548c"), file.path(fs, "log", "gate_ua_p3_spec.txt"))
  ok <- ok && stops(E$kup3_spec_gate(fs), "does not hold PASS")
  writeLines(c("PASS", "345c0a59e0326ff96e0f8bf8f3b77cef19dbf048005255a0024a693b0831548c"), file.path(fs, "log", "gate_ua_p3_spec.txt"))
  cat("changed\n", file = file.path(fs, "design", "D_UA_P3_r2.md"), append = TRUE)
  ok && stops(E$kup3_spec_gate(fs), "differs from its frozen")
}, list(plant("quadrature", "if (!isTRUE(r$ok))", "if (FALSE)"), plant("quadrature", "if (length(l) < 2L || l[1L] != \"PASS\" ||", "if (FALSE ||")))

# ---- the fix round (log/UA_P3_audit.md: M1, M2, S1, S3, R1) --------------------------------------------------------------------------------------

check("constants against the spec's numbers: unstable above 0.1 sd, time at most 0.5 of the fit", function(E) identical(E$KUP3$unstable_value, 0.1) && identical(E$KUP3$time_ratio, 0.5),
      list(plant("quadrature", "unstable_value = 0.1,", "unstable_value = 0.105,"), plant("quadrature", "time_ratio = 0.5,", "time_ratio = 0.51,")))

check("M2: a gradient held above the tolerance by rounding does not make full fail", function(E) {
  t <- kt_gauss(E)
  g0 <- t$model$grad
  t$model$grad <- function(u) (round(g0(u) * 1e6) + 0.5) * 1e-6
  n <- E$kup3_values(t$model, t$states, "kt")$nodes
  all(n$full_why == "") && near(n$full, n$normal, 1e-7)
}, list(plant("quadrature", "if (!damped && -sum(gr * p) < KUP3$newton_decrement) { converged <- TRUE; break }", "")))

check("M2: a node where full fails counts as infinitely far off (11 of 20: median Inf)", function(E) {
  t <- kt_score_input()
  s <- t$rec$nodes
  more <- s[rep(3L, 17L), ]; more$karyotype <- paste0("z", 1:17)
  n <- rbind(s, more)
  n$full_sel <- TRUE; n$full_sel[4:5] <- FALSE
  n$full[n$full_sel] <- n$quad[n$full_sel]
  t$rec$nodes <- n
  a <- E$kup3_score_one(t$rec, t$nodes)$row
  n$full[which(n$full_sel)[1:11]] <- NA; t$rec$nodes <- n
  b <- E$kup3_score_one(t$rec, t$nodes)$row
  d <- kt_rule_frame(se = 9); d$full_med_sd[1:3] <- b$full_med_sd
  a$full_n == 20L && a$full_failed == 0L && a$full_med_sd == 0 && b$full_failed == 11L && identical(b$full_med_sd, Inf) && E$kup3_decide(d)$reading == "not decided by this shortcut"
}, list(plant("score", "full_failed <- sum(!is.finite(d_full)); d_full[!is.finite(d_full)] <- Inf", "full_failed <- 0L; d_full[!is.finite(d_full)] <- Inf"),
        plant("score", "d_full[!is.finite(d_full)] <- Inf", "d_full <- d_full[is.finite(d_full)]")))

check("S1: points where ell is NaN get weight 0 (quad, quad25 and full stay finite) and are counted in n_zero", function(E) {
  t <- kt_gauss(E)
  l0 <- t$model$ell; u0 <- t$model$uhat; z <- t$model$zeta; g <- t$model$g
  t$model$ell <- function(u) if (any(u[z[3:4]] > u0[z[3:4]] + 1e-9 & u[g[3:4]] > u0[g[3:4]] + 1e-9)) NaN else l0(u)
  n <- E$kup3_values(t$model, t$states, "kt")$nodes
  all(is.finite(n$quad)) && all(is.finite(n$quad25)) && all(is.finite(n$full)) && all(n$full_why == "") && all(n$n_zero > 0L) && all(n$n_zero < 25L) &&
    all(E$kup3_values(kt_gauss(E)$model, t$states, "kt", n_full = 0L)$nodes$n_zero == 0L)
}, list(plant("quadrature", "dl[is.nan(dl)] <- -Inf", "dl <- dl"),
        plant("quadrature", "if (!is.finite(model$ell(p$U[, k]))) { logW[k] <- -Inf; next }", ""),
        plant("quadrature", "n_zero[at] <- sum(ev$dl == -Inf)", "n_zero[at] <- 0L")))

check("S3: quad7 is the 7-point value", function(E) {
  t <- kt_one_node(E, c(0, 0), 26, 0.2)
  v5 <- E$kup3_values(t$model, t$states, "kt", n_full = 0L)$nodes
  v7 <- E$kup3_values(t$model, t$states, "kt", n_pts = 7L, n_full = 0L)$nodes
  near(v5$quad7, v7$quad, 1e-14) && abs(v5$quad7 - v5$quad) > 1e-6
}, list(plant("quadrature", "ev <- kup3_eval(model, pr, grid_chk, ell0)\n      cb <- kup3_combine(ev$r, kup3_logw_quad(grid_chk, ev$dl), vr)",
              "ev <- kup3_eval(model, pr, grid, ell0)\n      cb <- kup3_combine(ev$r, kup3_logw_quad(grid, ev$dl), vr)")))

check("S3: curv is the sum with the Hessian at u_hat, worked out apart", function(E) {
  t <- kt_one_node(E, c(0, 1), 26, 0.2)
  n <- E$kup3_values(t$model, t$states, "kt", n_full = 0L)$nodes
  H <- t$model$hess(t$model$uhat)
  C <- t$model$solve(diag(2)); C <- (C + t(C)) / 2
  grid <- E$kup3_grid(5L)
  d <- sqrt(2) * grid$z %*% chol(C)
  r <- t$model$s[1L] * exp(t$model$uhat[2L] + d[, 2L])
  W <- exp(grid$logw - 0.5 * rowSums((d %*% H) * d) + rowSums(grid$z^2)); W <- W / sum(W)
  v <- sum(W * r)
  near(n$curv, v, 1e-10) && near(n$sd_curv, sqrt(sum(W * (r - v)^2) + n$var_rest), 1e-10)
}, list(plant("quadrature", "H <- model$hess(model$uhat)\n", "H <- model$hess(model$uhat + 0.05)\n")))

check("S3 and R1: quad_seconds is the time of the 5-point pass alone (no 7-point check, no quad25)", function(E) {
  t <- kt_gauss(E)
  l0 <- t$model$ell
  t$model$ell <- function(u) { Sys.sleep(0.004); l0(u) }
  a <- E$kup3_values(t$model, t$states, "kt", n_full = 0L)$quad_seconds
  b <- E$kup3_values(t$model, t$states, "kt", n_full = 1L)$quad_seconds
  a >= 0.2 && a < 0.59 && b >= 0.2 && b < 0.59
}, list(plant("quadrature", "quad_seconds <- proc.time()[[\"elapsed\"]] - t0", "quad_seconds <- (proc.time()[[\"elapsed\"]] - t0) / 10")))

check("R1: quad25 and its sd are the 25-point quad, at the full nodes only", function(E) {
  t <- kt_one_node(E, c(0, 1), 26, 0.2)
  a <- E$kup3_values(t$model, t$states, "kt")
  b <- E$kup3_values(t$model, t$states, "kt", n_pts = 25L, n_full = 0L)$nodes
  g <- kt_gauss(E)
  n <- E$kup3_values(g$model, g$states, "kt", n_full = 1L)$nodes
  near(a$nodes$quad25, b$quad, 1e-14) && near(a$nodes$sd_quad25, b$sd_quad, 1e-14) && a$n_eval[["quad25"]] == 625 && is.na(b$quad25) && identical(is.finite(n$quad25), n$full_sel)
}, list(plant("quadrature", "n_ref = 25L,", "n_ref = 9L,")))

check("S3: full stops on a gradient that is not finite", function(E) {
  t <- kt_gauss(E)
  g0 <- t$model$grad
  t$model$grad <- function(u) { x <- g0(u); x[1L] <- NaN; x }
  z <- E$kup3_conditional(t$model, t$model$uhat, c(t$model$zeta[3L], t$model$g[3L]))
  !z$ok && z$why == "gradient not finite"
}, list(plant("quadrature", "if (any(!is.finite(gr))) return", "if (FALSE) return")))

check("S3: the scorer stops on a reference karyotype without a value at the mode", function(E) {
  t <- kt_score_input()
  t$rec$mode_all <- t$rec$mode_all[t$rec$mode_all$karyotype != "L", ]
  stops(E$kup3_score_one(t$rec, t$nodes), "reference karyotype has no value")
}, list(plant("score", "if (any(!is.finite(mv)))", "if (FALSE)")))

# ---- count, pick, score on a made-up study (no fit: a stand-in domain and made-up value records) ---------------------------------------------------

# Three rates, six data sets each on three bases; 30 one-step neighbours of one major in the domain.
kt_chain <- function(E) {
  sets <- do.call(rbind, lapply(1:3, function(r) data.frame(dataset_id = sprintf("uap3_%d%d__T2-i1-d1", r, 1:6), rate_id = paste0("lit", r), base_seed = sprintf("%d", rep(c(11, 12, 13), 2)),
                                                           group = "iso", design_id = "T2-i1-d1", beta = 1.1e-4, ua_group = "pool3", event = "yes", stringsAsFactors = FALSE)))
  dom <- c("M", sprintf("n%02d", 1:30))
  few <- sets$dataset_id[1L]                                   # fewer than 20 scored nodes: struck out
  fs <- kt_study_base(sets$dataset_id, "kt_chain")
  st <- kt_stored(fs, sets, function(i, s) {
    counts <- matrix(c(100, 1, 0, 2, 120, 0, 1, 0), 4L, dimnames = list(c("M", "n01", "n02", "n03"), c("0", "11")))
    nb <- if (s$dataset_id == few) 10L else 30L
    nodes <- data.frame(karyotype = dom, distance = c(0L, rep(1L, 30)), count_t0 = c(counts[, 1L], rep(0, 27)), count_t1 = c(counts[, 2L], rep(0, 27)),
                        in_benchmark = c(TRUE, seq_len(30) <= nb), rate = c(1, 0.5 + seq_len(30) / 100), stringsAsFactors = FALSE)
    list(counts = counts, truth_nodes = nodes, map = data.frame(k = "M", mean = 1),
         fit_record = list(dataset_id = s$dataset_id, arm = "oracle", domain = dom, extra = list(build = list(build_id = "build-made-up"))))
  })
  domain_fn <- function(counts, dt) list(labels = dom, n_major = 1L, counts = counts, dropped = character(0))
  root <- file.path(fs, "results_hpc", "ua", "ua_p3_20261225")
  list(fs = fs, root = root, sets = sets, st = st, domain_fn = domain_fn, few = few, dom = dom)
}
# Value records whose `quad` is nearer the truth than `mode` in every data set.
kt_values <- function(c1, list_tab) {
  for (i in seq_len(nrow(list_tab))) {
    id <- list_tab$dataset_id[i]; rate <- list_tab$rate_id[i]
    truth <- 0.5 + (1:30) / 100 - 1
    n <- data.frame(karyotype = c1$dom[-1L], y0 = c(1, 0, 2, rep(0, 27)), y1 = c(0, 1, 0, rep(0, 27)), mode = truth + 0.2, sd_model = 0.05, sd_cal = 0.1, normal = truth + 0.1, sd_normal = 0.06,
                    curv = truth + 0.1, sd_curv = 0.06, quad = truth + 0.01, sd_quad = 0.06, quad7 = truth + 0.01, sd_quad7 = 0.06, w_max = 0.2, var_rest = 0, var_path = 0,
                    full_sel = c(rep(TRUE, 20), rep(FALSE, 10)), full = c(truth[1:20] + 0.01, rep(NA, 10)), sd_full = 0.06, full_why = "", sd_extra = 0.08, unstable = FALSE, stringsAsFactors = FALSE)
    n$quad25 <- n$full; n$sd_quad25 <- 0.06; n$n_zero <- 0L
    rec <- list(format = "ua_p3_values_v2", rebuild_seconds = 0.5, dataset_id = id, rate_id = rate, nodes = n, mode_all = data.frame(karyotype = "M", mode = 0), fit_seconds = 10, quad_seconds = 1,
                n_eval = c(total = 1000), sec_per_eval = 0.001, fit_source = "refit")
    kt_store(file.path(c1$root, "values", rate, paste0(id, "__ua__p3.rds")), rec)
  }
}
check("chain: count (one number per data set; empty slots of the pilot table passed over), pick (12 data sets, the list only), score once", function(E) {
  c1 <- kt_chain(E)
  fs <- c1$fs; root <- c1$root
  invisible(capture.output(E$kup3_count(fs, root, c1$st$pilot, c1$st$pilot_sha, c1$domain_fn)))
  counts <- utils::read.delim(file.path(root, "tables", "ua_p3_counts.tsv"), colClasses = "character")
  ok <- identical(names(counts), c("dataset_id", "n_scored")) && nrow(counts) == 18L && all(as.integer(counts$n_scored[counts$dataset_id != c1$few]) == 30L) && counts$n_scored[counts$dataset_id == c1$few] == "10"
  ok <- ok && stops(E$kup3_count(fs, root, c1$st$pilot, c1$st$pilot_sha, c1$domain_fn), "exist already")
  ok <- ok && stops(E$kup3_pick(fs, root, c(`/x/lib_d2_base` = "another-build")), "no karst library")
  invisible(capture.output(w <- E$kup3_pick(fs, root, c(`/x/lib_d2_base` = "build-made-up"))))
  l <- kl2g_read_table(file.path(root, "tables", "ua_p3_list.tsv"))
  tab <- kl2g_read_table(file.path(root, "tables", "tasks_ua_p3_lib1.tsv"))
  man <- kl2g_read_plain(file.path(root, "tables", "ua_p3_manifest.tsv"))
  ok <- ok && nrow(l) == 12L && !(c1$few %in% l$dataset_id) && setequal(tab$dataset_id, l$dataset_id) && all(tab$kind == "bundle") && !any(grepl("scored", names(tab))) &&
    identical(man$sha256[man$role == "lib"], "/x/lib_d2_base") && man$sha256[man$role == "rows" & man$file == "tasks_ua_p3_lib1.tsv"] == "12"
  ok <- ok && stops(E$kup3_pick(fs, root, c(x = "build-made-up")), "exist already")
  ok <- ok && stops(E$kup3_score(fs, root), "not complete")
  kt_values(c1, l)
  # one altered number of the counts (its sha256 in the count manifest altered with it) stops the scorer
  cf <- file.path(root, "tables", "ua_p3_counts.tsv"); mf <- file.path(root, "tables", "ua_p3_count_manifest.tsv")
  keep_c <- readLines(cf); keep_m <- readLines(mf)
  k <- kl2g_read_plain(cf); k$n_scored[k$dataset_id == l$dataset_id[1L]] <- "31"; kt_tsv(k, cf)
  m <- kl2g_read_plain(mf); m$sha256[m$role == "output"] <- kn_run2_sha256(cf); kt_tsv(m, mf)
  ok <- ok && stops(E$kup3_score(fs, root), "the count step found")
  writeLines(keep_c, cf); writeLines(keep_m, mf)
  invisible(capture.output(r <- E$kup3_score(fs, root)))
  ok <- ok && r$decision$reading == "M5 may be proposed at G2B" && all(r$d$n_scored == 30L) && file.exists(file.path(root, "score", "p3_reading.tsv")) &&
    file.exists(file.path(fs, "results_local", "ua", "p3", "ua_p3_20261225", "p3_datasets.tsv"))
  ok && stops(E$kup3_score(fs, root), "runs once")
}, list(plant("score", "if (file.exists(out) || file.exists(summary_dir))", "if (FALSE)"),
        plant("score", "z$row$n_scored != want", "FALSE"), plant("pick", "if (is.null(build) || !length(hit))", "if (FALSE)"),
        plant("pick", "!is.na(pil$dataset_id) & pil$ua_group %in% \"pool3\" & pil$event %in% \"yes\" & pil$rate_id %in% KUP3$rates", "pil$ua_group %in% \"pool3\""),
        plant("pick", "write(cbind(data.frame(task = seq_len(nrow(y)), row_id = paste0(y$dataset_id, \"__ua__bundle\"), kind = \"bundle\", stringsAsFactors = FALSE), y[, KUP3P$row_cols]), name)",
              "write(cbind(data.frame(task = seq_len(nrow(y)), row_id = paste0(y$dataset_id, \"__ua__bundle\"), kind = \"bundle\", stringsAsFactors = FALSE), y[, KUP3P$row_cols], n_scored = 1), name)")))

check("chain: count, pick, the value task and the scorer refuse without the pilot gate", function(E) {
  c1 <- kt_chain(E)
  fs <- c1$fs; root <- c1$root
  gate <- file.path(fs, "log", "gate_ua_s1_pilot.txt")
  keep <- readLines(gate)
  unlink(gate)
  ok <- stops(E$kup3_count(fs, root, c1$st$pilot, c1$st$pilot_sha, c1$domain_fn), "pilot gate") && !file.exists(file.path(root, "tables", "ua_p3_counts.tsv"))
  writeLines(keep, gate)
  invisible(capture.output(E$kup3_count(fs, root, c1$st$pilot, c1$st$pilot_sha, c1$domain_fn)))
  unlink(gate)
  ok <- ok && stops(E$kup3_pick(fs, root, c(x = "build-made-up")), "pilot gate")
  writeLines(keep, gate)
  invisible(capture.output(E$kup3_pick(fs, root, c(`/x/lib` = "build-made-up"))))
  unlink(gate)
  ok && stops(E$kup3_task(fs, root, file.path(root, "tables", "tasks_ua_p3_lib1.tsv"), 1L, api = NULL), "pilot gate") && stops(E$kup3_score(fs, root), "pilot gate")
}, list(plant("quadrature", "if (!isTRUE(r$ok)) kup3_defect", "if (FALSE) kup3_defect")))

# ---- on a real objective (karst and alfakR in R_LIBS): row 5 of part 4 and the whole chain --------------------------------------------------------

# Made-up counts on 8 chromosomes: two large clones, a smaller one and a few cells around them.
kt_counts8 <- function(i) {
  set.seed(100L + i)
  k <- function(ch, d) { v <- rep(2L, 8L); v[ch] <- v[ch] + d; paste(v, collapse = ".") }
  keys <- c(k(1, 0), k(1, 1), k(2, 1), k(3, -1), k(4, 1), k(5, -1), k(c(1, 2), c(1, 1)), k(6, 1))
  m <- cbind(c(300 + 7 * i, 150, 60 + i, 2, 1, 0, 3, 1), c(280, 240 + 5 * i, 40, 0, 1, 1, 6, 0))
  dimnames(m) <- list(keys, c("0", "11"))
  m
}
REAL <- new.env()
kt_real <- function() {
  if (!is.null(REAL$fs)) return(REAL)
  sets <- do.call(rbind, lapply(1:3, function(r) data.frame(dataset_id = sprintf("uap3r_%d%d__T2-i1-d1", r, 1:4), rate_id = paste0("lit", r), base_seed = sprintf("%d", 1:4),
                                                           group = "iso", design_id = "T2-i1-d1", beta = 5e-4, ua_group = "pool3", event = "yes", stringsAsFactors = FALSE)))
  fs <- kt_study_base(sets$dataset_id, "kt_real")
  st <- kt_stored(fs, sets, function(i, s) {
    counts <- kt_counts8(i)
    seed_key <- paste0("fit|", s$dataset_id, "|karst|oracle")
    seed <- kn_run2_seed(seed_key)
    res <- kn_e2_run_karst(list(train = list(counts = counts), seed = seed, seed_key = seed_key, beta = s$beta), list())
    obs <- rownames(counts)
    dom <- res$domain
    all_k <- unique(c(obs, dom))
    cells <- matrix(0, length(all_k), 2L, dimnames = list(all_k, NULL)); cells[obs, ] <- counts
    set.seed(i)
    nodes <- data.frame(karyotype = all_k, distance = ifelse(rowSums(cells) > 0, 0L, 1L), count_t0 = cells[, 1L], count_t1 = cells[, 2L], in_benchmark = TRUE, rate = stats::runif(length(all_k), 0.5, 1.2),
                        stringsAsFactors = FALSE)
    list(counts = counts, truth_nodes = nodes, map = res$map[, c("k", "mean")],
         fit_record = list(dataset_id = s$dataset_id, arm = "oracle", seed = seed, seed_key = seed_key, beta_given = s$beta, minobs = res$minobs, map = res$map, extra = res$extra, domain = dom, state = NULL))
  })
  REAL$st <- st; REAL$sets <- sets; REAL$root <- file.path(fs, "results_hpc", "ua", "ua_p3_20261225"); REAL$fs <- fs
  REAL
}
kt_one_fit <- function() {
  if (is.null(REAL$fit)) { set.seed(1L); REAL$fit <- karst::fit_sparse_joint(kt_counts8(1L), dt = 11, beta = 5e-4) }
  REAL$fit
}
REAL_CHECKS <- character(0)
if (HAVE_PKG) {
  REAL_CHECKS <- c("row 5: the gradient of ell at u_hat equals the one of sparse_joint_rebuild() within 1e-8; u_hat gives the package's values and A its sd", "real objective: the chain count, pick, task, bundle reuse, score")
  check(REAL_CHECKS[1L], function(E) {
    fit <- kt_one_fit()
    rb <- kua2_api()$rebuild(fit)
    fm <- E$kup3_fit_model(fit, rb)
    g <- E$kup3_gradient_check(fm$model, rb$solver$gradient)
    u <- fm$model$uhat; e <- 1e-4
    fd <- vapply(c(1L, length(u) %/% 2L, length(u)), function(j) { d <- numeric(length(u)); d[j] <- e; abs((fm$model$ell(u + d) - fm$model$ell(u - d)) / (2 * e) - fm$model$grad(u)[j]) }, 0)
    mode <- vapply(seq_len(nrow(fm$states)), function(i) E$kup3_r(fm$model, u, i), 0)
    v <- E$kup3_values(fm$model, fm$states, "kt_real")
    same_curv <- identical(E$kup3_values(fm$model, fm$states, "kt_real", n_full = 0L)$nodes$curv, v$nodes$curv)   # M1: full must not change H
    if (is.null(REAL$said)) cat(sprintf("    row 5: gradient %.3g, rebuild %.3g; %d states, %d sparse; mode off by %.2g; sd check %.2g; finite difference %.2g; full - quad median %.3g sd\n", g$ours, g$rebuild,
                                         nrow(fm$states), nrow(v$nodes), max(abs(mode - fm$states$mode)), v$sd_check, max(fd), stats::median(abs(v$nodes$full - v$nodes$quad)[v$nodes$full_sel] / v$nodes$sd_model[v$nodes$full_sel])))
    REAL$said <- TRUE
    H <- fm$model$hess(u)
    same_curv && g$pass && max(fd) < 1e-3 && max(abs(mode - fm$states$mode)) <= 1e-8 && v$sd_check <= 1e-8 && all(is.finite(v$nodes$quad)) && all(is.finite(v$nodes$curv)) && all(v$nodes$full_why == "") &&
      all(is.finite(v$nodes$full[v$nodes$full_sel])) && nrow(H) == length(u) && v$quad_seconds >= 0
  }, list(plant("quadrature", "H@x <- H@x + 0; H }", "H }"),
          plant("quadrature", "grad = function(u) -as.numeric(obj$env$f(u, order = 1))", "grad = function(u) -as.numeric(obj$env$f(u + 1e-4, order = 1))"),
          plant("quadrature", "self <- 2 * exp(rb$problem$kernel$log_self) - 1", "self <- exp(rb$problem$kernel$log_self)"),
          plant("quadrature", "omega = total[majors]),", "omega = total[majors]^2),")))
  check(REAL_CHECKS[2L], function(E) {
    R <- kt_real()
    fs <- R$fs; root <- R$root
    unlink(file.path(fs, "results_hpc", "ua"), recursive = TRUE); unlink(file.path(fs, "results_local", "ua"), recursive = TRUE)   # outputs of an earlier call only
    libs <- E$kup3_karst_libs(fs)
    pkg <- kax_pkg()
    invisible(capture.output(E$kup3_count(fs, root, R$st$pilot, R$st$pilot_sha, pkg$domain)))
    invisible(capture.output(E$kup3_pick(fs, root, libs)))
    tf <- file.path(root, "tables", "tasks_ua_p3_lib1.tsv")
    tab <- kl2g_read_table(tf)
    for (i in seq_len(nrow(tab))) invisible(capture.output(suppressMessages(E$kup3_task(fs, root, tf, i))))
    recs <- lapply(seq_len(nrow(tab)), function(i) readRDS(E$kup3_values_file(root, tab$rate_id[i], tab$dataset_id[i])))
    ok <- nrow(tab) == 12L && all(vapply(recs, function(r) r$fit_source == "refit" && r$quad_seconds > 0 && r$fit_seconds > 0 && !r$truth_read, NA))
    # a second label reuses the bundle of the first and gives the same values
    root2 <- file.path(fs, "results_hpc", "ua", "ua_p3_20261226")
    dir.create(root2, recursive = TRUE); file.copy(file.path(root, "tables"), root2, recursive = TRUE)
    invisible(capture.output(E$kup3_task(fs, root2, file.path(root2, "tables", basename(tf)), 1L, bundle_root = root)))
    r2 <- readRDS(E$kup3_values_file(root2, tab$rate_id[1L], tab$dataset_id[1L]))
    ok <- ok && r2$fit_source == "bundle" && identical(r2$nodes$quad, recs[[1L]]$nodes$quad) && !dir.exists(file.path(root2, "maps"))
    invisible(capture.output(E$kup3_task(fs, root, tf, 1L)))                    # an existing record is left as it is
    # the two stops of the task and the times it records; each in its own label, with the bundle of the first
    other <- function(day) {
      r <- file.path(fs, "results_hpc", "ua", paste0("ua_p3_202612", day))
      dir.create(r, recursive = TRUE); file.copy(file.path(root, "tables"), r, recursive = TRUE)
      r
    }
    run <- function(r, api = kua2_api()) invisible(capture.output(E$kup3_task(fs, r, file.path(r, "tables", basename(tf)), 1L, bundle_root = root, api = api)))
    api2 <- kua2_api(); rb0 <- api2$rebuild
    api2$rebuild <- function(fit) { x <- rb0(fit); x$solver$gradient <- x$solver$gradient + 1e-6; x }
    ok <- ok && stops(run(other("27"), api2), "gradient check fails")
    fm0 <- E$kup3_fit_model
    E$kup3_fit_model <- function(fit, rb) { x <- fm0(fit, rb); x$states$mode <- x$states$mode + 1e-3; x }
    ok <- stops(run(other("28")), "value at the mode") && ok
    E$kup3_fit_model <- fm0
    tr0 <- E$kup3_timing_refit
    E$kup3_timing_refit <- function(counts, fr) { x <- tr0(counts, fr); x$diagnostics$seconds <- 123.4; x }
    api3 <- kua2_api(); api3$rebuild <- function(fit) { Sys.sleep(0.5); rb0(fit) }
    r5 <- other("29")
    run(r5, api3)
    E$kup3_timing_refit <- tr0
    r5 <- readRDS(E$kup3_values_file(r5, tab$rate_id[1L], tab$dataset_id[1L]))
    ok <- ok && r5$fit_seconds == 123.4 && r5$rebuild_seconds >= 0.5 && all(vapply(recs, function(r) is.finite(r$rebuild_seconds) && r$rebuild_seconds > 0, NA))
    invisible(capture.output(r <- E$kup3_score(fs, root)))
    cat(sprintf("    real chain: %d data sets; reading on made-up truth: %s; quadrature %.1f to %.1f s, fit %.1f to %.1f s\n", nrow(r$d), r$decision$reading, min(r$d$time_quad), max(r$d$time_quad),
                min(r$d$time_fit), max(r$d$time_fit)))
    ok && nrow(r$d) == 12L && r$decision$reading %in% c("M5 may be proposed at G2B", "M5 closes", "M5 closes; time alone closed it", "not decided by this shortcut")
  }, list(plant("quadrature", "d_fit <- kup3_compare_fits(got$fit, timed)", "d_fit <- 1"),
          plant("quadrature", "fit_seconds <- timed$diagnostics$seconds", "fit_seconds <- 100 * timed$diagnostics$seconds"),
          plant("quadrature", "if (!gc_row$pass)", "if (FALSE)"),
          plant("quadrature", "if (!(mode_diff <= KUP3$tol_mode))", "if (FALSE)")))
}

# ---- run -------------------------------------------------------------------------------------------------------------------------------------------

ONLY <- commandArgs(trailingOnly = TRUE)
names_run <- if (length(ONLY)) names(CHECKS)[grepl(paste(ONLY, collapse = "|"), names(CHECKS))] else names(CHECKS)
E0 <- kt_env()
n_pass <- 0L; n_fail <- 0L; n_caught <- 0L; n_missed <- 0L
result <- function(name, E) tryCatch(suppressWarnings(isTRUE(CHECKS[[name]](E))), error = function(e) structure(FALSE, why = conditionMessage(e)))
for (name in names_run) {
  r <- result(name, E0)
  if (isTRUE(as.vector(r))) n_pass <- n_pass + 1L else n_fail <- n_fail + 1L
  cat(if (isTRUE(as.vector(r))) "PASS " else "FAIL ", name, if (!is.null(attr(r, "why"))) paste0(": ", attr(r, "why")), "\n", sep = "")
  for (p in PLANTED[[name]]) {
    E <- tryCatch(kt_env(p), error = function(e) e)
    if (inherits(E, "error")) { n_missed <- n_missed + 1L; cat("  NOT PLANTED: ", conditionMessage(E), "\n", sep = ""); next }
    r <- result(name, E)
    if (isTRUE(as.vector(r))) { n_missed <- n_missed + 1L; cat("  MISSED planted defect: ", p$from, "\n", sep = "") } else {
      n_caught <- n_caught + 1L
      cat("  caught: [", p$file, "] ", substr(p$from, 1L, 70), if (!is.null(attr(r, "why"))) paste0("  (stopped: ", substr(attr(r, "why"), 1L, 80), ")"), "\n", sep = "")
    }
  }
}
cat(sprintf("\n%d checks: %d passed, %d failed; %d planted defects: %d caught, %d missed\n", length(names_run), n_pass, n_fail, n_caught + n_missed, n_caught, n_missed))
if (!HAVE_PKG) cat("NOT RUN here (karst and alfakR are not in R_LIBS): row 5 of part 4 and the chain on a real objective\n")
quit(status = if (n_fail == 0L && n_missed == 0L) 0L else 1L)
