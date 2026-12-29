# test_ua_det_check2.R -- tests of R/kn_ua_det_check2.R (step 2A.2D). Made-up toy maps, answers worked out by hand.
# Usage (from the study folder): Rscript R/tests/test_ua_det_check2.R [--big]
#   --big also times one 5,000-node run.
args_all <- commandArgs(FALSE)
me <- sub("^--file=", "", grep("^--file=", args_all, value = TRUE)[1L])
src <- file.path(dirname(me), "..", "kn_ua_det_check2.R")

near <- function(a, b, tol = 1e-12) {
  length(a) == length(b) && all(is.finite(a)) && all(abs(as.numeric(a) - as.numeric(b)) <= tol)
}
refused <- function(expr, pattern) {
  m <- tryCatch({ force(expr); "" }, error = function(e) conditionMessage(e))
  grepl(pattern, m)
}
share <- function(v) v / sum(v)

# Closed form of the chance of change delta with m copies (multinomial counts of +1, -1, 0), the tests' own.
closed <- function(m, delta, b) vapply(seq_along(m), function(i) {
  mi <- m[i]; di <- abs(delta[i])
  if (di > mi) return(0)
  k <- 0:floor((mi - di) / 2)
  sum(factorial(mi) / (factorial(k) * factorial(k + di) * factorial(mi - 2 * k - di)) *
        (b / 2)^(2 * k + di) * (1 - b)^(mi - 2 * k - di))
}, numeric(1))

run_tests <- function(E, big = FALSE) {
  det <- E$kua_det2
  res <- list()
  t_ <- function(name, expr) res[[name]] <<- isTRUE(tryCatch(expr, error = function(e) FALSE))
  b <- 0.2

  t_("beta0_one_step", {
    r <- det(c("2", "3"), c(1, 2), c(5, 5), 0, steps = 1)
    near(r$shares[, 1], c(.55, .60) / 1.15) && near(r$lost_mass, 0)
  })
  # one chromosome: by hand for 2, 3, 4 copies at beta 0.2
  t_("change_by_hand", {
    near(E$kua_det2_change(2, b), c(.01, .16, .66, .16, .01)) &&
      near(E$kua_det2_change(3, b), c(.001, .024, .195, .56, .195, .024, .001)) &&
      near(E$kua_det2_change(4, b)[3:5], c(.0388, .2144, .487))
  })
  t_("change_sums_to_1", all(vapply(c(1, 2, 5, 11, 30), function(m)
    all(vapply(c(0, 5e-5, .3, 1), function(bb) near(sum(E$kua_det2_change(m, bb)), 1), TRUE)), TRUE)))
  # all 3^m outcomes, enumerated
  t_("change_enumerated", {
    g <- as.matrix(expand.grid(rep(list(-1:1), 5)))
    p <- apply(g, 1, function(z) prod(ifelse(z == 0, 1 - .3, .15)))
    near(E$kua_det2_change(5, .3), tapply(p, rowSums(g), sum))
  })
  # 2.2 and 3.2: Q = [.66*.66, .16*.66; .195*.66, .56*.66]; errors cancelling inside a chromosome are in .66, .56
  two <- function(steps) det(c("2.2", "3.2"), c(1, 1.5), c(.4, .6), b, steps = steps)
  t_("pair_one_error", {
    r <- two(1)
    near(r$shares[, 1], share(c(.418014, .584976))) && near(r$lost_mass, .063505 / .13)
  })
  t_("pair_two_steps_cumulative", {
    r <- two(c(1, 2))
    d <- c(.1 * .418014, .15 * .584976)
    x <- c(.418014, .584976) - d + 2 * c(.4356 * d[1] + .1287 * d[2], .1056 * d[1] + .3696 * d[2])
    near(r$shares[, 2], share(x)) &&
      near(r$lost_mass[2], (.063505 + .4588 * d[1] + .5017 * d[2]) / (.13 + sum(d)))
  })
  t_("zero_and_negative_value", {
    r <- det(c("2", "3", "4"), c(0, -1, 1), c(1, 1, 1), b, steps = 1)
    d <- .1 / 3
    near(r$shares[, 1], share(c(1 / 3 + 2 * .0388 * d, 1 / 3 + 2 * .2144 * d, 1 / 3 - d + 2 * .487 * d))) &&
      r$checks$nodes_value_not_above_0 == 2
  })
  t_("empty_start_node", {
    r <- det(c("2", "3"), c(1, 1), c(7, 0), b, steps = 1)
    near(r$shares[, 1], share(c(1.032, .032))) && near(r$lost_mass, .18)
  })
  t_("neighbour_off_map", {
    r <- det("2", 1, 1, b, steps = 1)
    near(r$checks$ledger[1, ], c(1, .1, .068, 1.032)) && near(r$lost_mass, .34)
  })
  t_("all_divide_at_most_once", {
    r <- det(c("2", "3"), c(20, 5), c(1, 1), 0, steps = 1)
    near(r$shares[, 1], share(c(1, .75)))
  })
  t_("balance_each_step", {
    r <- det(c("1.2", "2.2", "3.2", "2.3", "2.1"), c(.4, 1, 1.3, -.2, 2), c(1, 3, 0, 2, 1), b, steps = 40)
    L <- r$checks$ledger
    nrow(L) == 40 && near(L[, "after"] + L[, "lost"], L[, "before"] + L[, "divisions"], 1e-10) &&
      near(L[-1, "before"], L[-40, "after"]) && all(L[, "lost"] > 0)
  })
  t_("equal_values_beta0_unchanged", {
    r <- det(c("2.2", "3.1", "4.4"), rep(.7, 3), c(1, 2, 7), 0, steps = c(1, 50, 700))
    near(r$shares, rep(c(.1, .2, .7), 3)) && near(r$lost_mass, c(0, 0, 0))
  })
  t_("rescale_shares_and_lost", {
    r <- det("2", 20, 1, b, steps = c(10, 1000))
    r2 <- det(c("2", "3"), c(20, 20), c(1, 3), 0, steps = 700)
    r$checks$n_rescale >= 1 && near(r$lost_mass, c(.34, .34)) && r2$checks$n_rescale >= 1 &&
      near(r2$shares[, 1], c(.25, .75)) && max(r$checks$ledger[, "before"]) <= 1e100
  })
  # beta 1e-7: 2.2 -> 3.3 needs an error in both chromosomes, about 1e-14
  t_("cut_drops_small_entries", {
    bb <- 1e-7
    q23 <- (bb * (1 - bb))^2
    s22 <- ((1 - bb)^2 + bb^2 / 2)^2
    r <- det(c("2.2", "3.3"), c(1, 1), c(1, 0), bb, steps = 1)
    r0 <- det(c("2.2", "3.3"), c(1, 1), c(1, 0), bb, steps = 1, cut = 0)
    r$shares[2, 1] == 0 && r$checks$dropped_entries == 2 && near(r$lost_mass, 1 - s22, 1e-14) &&
      abs(r0$shares[2, 1] / (.2 * q23 / (.9 + .2 * s22)) - 1) < 1e-6 && r0$checks$dropped_entries == 0
  })
  # 22 chromosomes: one error in chromosome 5 only
  t_("22_chromosomes", {
    a <- rep(2, 22); c3 <- a; c3[5] <- 3
    nd <- c(paste(a, collapse = "."), paste(c3, collapse = "."))
    bb <- 5e-3
    s2 <- (1 - bb)^2 + bb^2 / 2
    r <- det(nd, c(1, 1), c(1, 0), bb, steps = 1)
    near(r$shares[, 1], share(c(.9 + .2 * s2^22, .2 * bb * (1 - bb) * s2^21)), 1e-14)
  })
  # 750 nodes (more than one column block), against the tests' own closed-form kernel
  t_("more_than_one_block", {
    g <- expand.grid(a = 1:30, c = 1:25)
    n <- nrow(g)
    Q <- matrix(1, n, n)
    for (k in 1:2) {
      A <- outer(1:30, 1:30, function(m, h) closed(m, h - m, .1))
      Q <- Q * A[g[[k]], g[[k]]]
    }
    Q[Q < 1e-12] <- 0
    f <- 0.5 + (seq_len(n) %% 7) / 10
    s <- share(1 + (seq_len(n) %% 11))
    d <- .1 * f * s
    x <- s - d + 2 * as.vector(t(Q) %*% d)
    r <- det(paste(g$a, g$c, sep = "."), f, s, .1, steps = 1)
    near(r$shares[, 1], share(x), 1e-12) && near(r$lost_mass, sum(d * (1 - rowSums(Q))) / sum(d), 1e-10)
  })
  ok <- c("2", "3")
  t_("refuse_na_node", refused(det(c("2", NA), c(1, 1), c(1, 1), b), "NA in nodes"))
  t_("refuse_text_node", refused(det(c("2", "x"), c(1, 1), c(1, 1), b), "whole copy numbers"))
  t_("refuse_duplicate", refused(det(c("2.2", "02.2"), c(1, 1), c(1, 1), b), "duplicate"))
  t_("refuse_unequal_length", refused(det(c("2", "2.2"), c(1, 1), c(1, 1), b), "number of chromosomes"))
  t_("refuse_zero_copy", refused(det(c("2.0", "2.1"), c(1, 1), c(1, 1), b), "0 copies"))
  t_("refuse_negative_copy", refused(det(c("2.-1", "2.1"), c(1, 1), c(1, 1), b), "negative copy"))
  t_("refuse_na_value", refused(det(ok, c(1, NA), c(1, 1), b), "in values"))
  t_("refuse_na_start", refused(det(ok, c(1, 1), c(NA, 1), b), "in start"))
  t_("refuse_length", refused(det(ok, 1, c(1, 1), b), "one entry per node"))
  t_("refuse_names", refused(det(ok, c("3" = 1, "2" = 1), c(1, 1), b), "names of values"))
  t_("refuse_negative_start", refused(det(ok, c(1, 1), c(2, -1), b), "negative start"))
  t_("refuse_empty_start", refused(det(ok, c(1, 1), c(0, 0), b), "positive finite sum"))
  t_("refuse_beta", all(vapply(list(-.1, 1.1, NA_real_, c(.1, .2)), function(z)
    refused(det(ok, c(1, 1), c(1, 1), z), "beta must"), TRUE)))
  t_("refuse_steps", refused(det(ok, c(1, 1), c(1, 1), b, steps = c(2, 1)), "steps must"))
  res
}

load_fun <- function(lines) {
  E <- new.env(parent = globalenv())
  # sys.nframe() > 0 inside eval, so the script part does not run
  eval(parse(text = lines), envir = E)
  E
}
lines <- readLines(src)
E <- load_fun(lines)
res <- run_tests(E)

# script use: round trip, sha256, refusal to overwrite
dir <- tempfile("kua_det2_test_"); dir.create(dir)
inp <- file.path(dir, "in.rds"); out <- file.path(dir, "out.rds")
saveRDS(list(nodes = c("2.2", "3.2"), values = c(1, 1.5), start = c(.4, .6), beta = .2), inp)
rs <- file.path(R.home("bin"), "Rscript")
run <- function() suppressWarnings(system2(rs, c(shQuote(src), "--input", shQuote(inp), "--out", shQuote(out)),
                                           stdout = TRUE, stderr = TRUE))
o1 <- run()
res$script_writes <- is.null(attr(o1, "status")) && file.exists(out) && {
  z <- readRDS(out)
  identical(z$shares, E$kua_det2(c("2.2", "3.2"), c(1, 1.5), c(.4, .6), .2)$shares) &&
    identical(z$input_sha256, E$kua_det2_sha256(inp)) && nchar(z$input_sha256) == 64L &&
    identical(colnames(z$shares), c("110", "260", "700"))
}
h <- unname(tools::md5sum(out))
o2 <- run()
res$script_refuses_overwrite <- !is.null(attr(o2, "status")) && any(grepl("overwrite", o2)) &&
  identical(h, unname(tools::md5sum(out)))
unlink(dir, recursive = TRUE)

for (nm in names(res)) cat(sprintf("%-32s %s\n", nm, if (res[[nm]]) "PASS" else "FAIL"))
cat(sprintf("tests: %d of %d passed\n", sum(unlist(res)), length(res)))

# planted defects: one text change at a time in a copy of the function; the tests must fail
defects <- list(
  one_daughter_only    = c("x <- x - d + 2 * as.vector", "x <- x - d + as.vector"),
  parent_not_removed   = c("x <- x - d + 2 * as.vector", "x <- x + 2 * as.vector"),
  negative_value_used  = c("pmax(f, 0)", "f"),
  no_cap_at_one        = c("rate <- pmin(dt * pmax(f, 0), 1)", "rate <- dt * pmax(f, 0)"),
  kernel_transposed    = c("as.vector(crossprod(Q, d))", "as.vector(Q %*% d)"),
  full_beta_per_side   = c("one <- c(beta / 2, 1 - beta, beta / 2)", "one <- c(beta, 1 - 2 * beta, beta)"),
  lost_not_cumulative  = c("if (born_sum > 0) lost_sum / born_sum else 0", "if (born > 0) lost / born else 0"),
  lost_put_back        = c("crossprod(Q, d))", "crossprod(Q / pmax(kept, 1e-300), d))"),
  cut_not_applied      = c("B[small] <- 0", "NULL"),
  lost_not_rescaled    = c("lost_sum <- lost_sum / total", "NULL"),
  wrong_block_columns  = c("K[cols, k]", "K[seq_along(cols), k]"),
  one_chromosome_short = c("for (k in seq_len(nchr))", "for (k in seq_len(max(1L, nchr - 1L)))"),
  duplicates_accepted  = c("if (anyDuplicated(K))", "if (FALSE)"),
  negative_start_taken = c("if (any(s < 0))", "if (FALSE)"))
caught <- 0L
for (nm in names(defects)) {
  from <- defects[[nm]][1L]
  hit <- grep(from, lines, fixed = TRUE)
  if (length(hit) != 1L) { cat(sprintf("defect %-24s NOT PLANTED (%d matches)\n", nm, length(hit))); next }
  bad_lines <- lines
  bad_lines[hit] <- sub(from, defects[[nm]][2L], lines[hit], fixed = TRUE)
  r <- run_tests(load_fun(bad_lines))
  failed <- names(r)[!unlist(r)]
  caught <- caught + (length(failed) > 0L)
  cat(sprintf("defect %-24s %s\n", nm, if (length(failed)) paste("caught by", paste(failed, collapse = ", ")) else "MISSED"))
}
cat(sprintf("planted defects: %d of %d caught\n", caught, length(defects)))

if ("--big" %in% commandArgs(TRUE)) {
  g <- expand.grid(a = 1:10, c = 1:10, e = 1:10, h = 1:5)
  nd <- do.call(paste, c(g, sep = "."))
  invisible(gc(reset = TRUE))
  tm <- system.time(r <- E$kua_det2(nd, rep(1, 5000), rep(1, 5000), 5e-3))[["elapsed"]]; m <- gc()
  cat(sprintf("5000 nodes, 700 steps: %.1f s, R peak %.0f MB, balance %.1e\n", tm, sum(m[, ncol(m)]),
              r$checks$balance_max_rel_residual))
}
if (!all(unlist(res)) || caught != length(defects)) quit(status = 1L)
