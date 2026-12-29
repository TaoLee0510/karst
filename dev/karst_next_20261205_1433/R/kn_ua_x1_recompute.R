# kn_ua_x1_recompute.R -- line UA: second computation of the exploratory reading X1 (brief briefs/UA_X1_recompute.md).
# Written from that brief only. Readers, unit selection, rank correlation and interval: those of the second program
# R/kn_ua_s2a2_recompute_Ver7.R (sourced; its own code list is checked by its setup).
# usage (study folder): kn_ua_x1_recompute.R test | dist --chunk I --of N | tables
Sys.setenv(U2R_NO_MAIN = "1")
suppressPackageStartupMessages(library(digest))
source("R/kn_ua_s2a2_recompute_Ver7.R")

X1 <- list(out = "x1_recompute", theirs = "x1_start_jump",
  cols = c("jump", "K0", "K0m", "own", "F1a-m", "F1b-m", "F1c-m", "N", "T"),
  pairs = list(c("jump", "K0"), c("own", "K0"), c("own", "N"), c("F1a-m", "own"), c("F1b-m", "own"), c("F1c-m", "own"),
               c("F1b-m", "jump"), c("pred0_K0m", "K0"), c("F1b-m", "K0")),
  expected = c("pilot_own_pool3" = 360L, "pilot_cpl_old15" = 502L, "pilot_bg-G" = 72L, "pilot_bg-MG" = 78L))

# W1 of two named distributions on the parsed copy numbers
x1_w1 <- function(a, b) {
  a <- a[a > 0]; b <- b[b > 0]
  if (!length(a) || !length(b)) return(NA_real_)
  k <- sort(unique(c(names(a), names(b))))
  fm_w1(fm_cn(k), fm_on(a, k), fm_on(b, k))
}
# jump and own of one data set from the bundle's parent and the 5-run record of K0m
x1_dist_one <- function(parent, rec) {
  x0 <- if (is.null(rec)) NULL else rec$x0
  jump <- if (is.null(x0)) NA_real_ else x1_w1(parent, x0)
  own <- vapply(U2R$days, function(d) {
    q <- rec$q[[as.character(d)]]
    if (is.null(x0) || is.null(q) || !identical(as.character(unname(rec$status[as.character(d)])), "ok")) NA_real_ else x1_w1(x0, q)
  }, numeric(1L))
  data.frame(horizon = U2R$days, jump = jump, own = own)
}
# u: base, day, d and the columns of X1$cols (and pred0_K0m)
x1_by_day <- function(u, set) {
  do.call(rbind, lapply(sort(unique(u$day)), function(d) {
    x <- u[u$day == d, , drop = FALSE]
    r <- data.frame(set = set, day = d, n_units = nrow(x))
    for (cn in X1$cols) { k <- is.finite(x$d) & is.finite(x[[cn]]); r[[paste0("rho_", cn)]] <- u2r_spearman(x$d[k], x[[cn]][k]); r[[paste0("n_", cn)]] <- sum(k) }
    for (cn in c("jump", "own", "d")) r[[paste0("median_", if (cn == "d") "d_base" else cn)]] <- stats::median(x[[cn]], na.rm = TRUE)
    r
  }))
}
# Fig. 2d difference a - b: days with at least 20 units (fixed by the full table), interval from 6 bases
x1_diff_one <- function(u, set, a, b) {
  x <- u[is.finite(u$d) & is.finite(u[[a]]) & is.finite(u[[b]]), , drop = FALSE]
  out <- data.frame(set = set, a = a, b = b, n_units = nrow(x), n_base = length(unique(x$base)), estimate = NA_real_, ci_low = NA_real_,
                    ci_high = NA_real_, horizons = "")
  if (!nrow(x)) return(out)
  n <- table(x$day); keep <- as.numeric(names(n))[n >= U2R$min_units_rho]
  out$horizons <- paste(sort(keep), collapse = ";")
  if (!length(keep)) return(out)
  diff_of <- function(r) u2r_spearman(x$d[r], x[[a]][r]) - u2r_spearman(x$d[r], x[[b]][r])
  by <- lapply(sort(keep), function(d) which(x$day == d))
  est <- mean(vapply(by, diff_of, numeric(1L)))
  out$estimate <- est
  ids <- u2r_radix(x$base)
  if (length(ids) >= U2R$min_base && is.finite(est)) {
    idx <- fm_boot_indices(ids, paste0("UA|2A|X1|", set, "|", a, "|", b), U2R$n_boot)$idx
    rows <- lapply(by, function(r) split(r, factor(x$base[r], levels = ids)))
    boot <- apply(idx, 1L, function(ix) mean(vapply(rows, function(z) diff_of(unlist(z[ix], use.names = FALSE)), numeric(1L))))
    q <- u2r_ci(boot); out$ci_low <- q[1L]; out$ci_high <- q[2L]
  }
  out
}
# one set: units with valid truth and a counting score of K0, K0m, N and T on abm5
x1_units <- function(D, set, dist) {
  W <- u2r_wide(D, set, "abm5")
  i <- u2r_comp(W, "K0m", "K0")
  un <- W$units[i, , drop = FALSE]
  u <- data.frame(dataset_id = un$dataset_id, base = un$base, day = un$horizon, d = W$A[["K0"]]$d_base[i])
  j <- match(paste(u$dataset_id, u$day), paste(dist$dataset_id, dist$horizon))
  if (anyNA(j)) stop("a unit has no distance row", call. = FALSE)
  u$jump <- dist$jump[j]; u$own <- dist$own[j]
  for (a in c("K0", "K0m", "F1a-m", "F1b-m", "F1c-m", "N", "T")) u[[a]] <- if (a %in% W$arms) W$A[[a]]$pred0[i] else NA_real_
  u$pred0_K0m <- u$K0m
  other <- vapply(c("K0m", "F1a-m", "F1b-m", "F1c-m", "N", "T"), function(a) {
    if (!a %in% W$arms) return(0L); x <- W$A[[a]]$d_base[i]; sum(is.finite(x) & abs(x - u$d) > 1e-6) }, numeric(1L))
  attr(u, "d_base_other_arm") <- sum(other)
  u
}
x1_test <- function() {
  n_fail <- 0L
  ok <- function(name, cond) if (!isTRUE(cond)) { n_fail <<- n_fail + 1L; cat("FAIL:", name, "\n") } else cat("pass:", name, "\n")
  U2R$n_boot <- 300L
  P <- c("2.2" = 3, "4.2" = 1); x0 <- c("2.2" = 1)
  rec <- list(x0 = x0, q = list("11" = c("2.2" = 1), "26" = c("2.2" = 0.5, "3.2" = 0.5), "70" = c("3.2" = 1)), status = c("11" = "ok", "26" = "ok", "70" = "no positive population"))
  z <- x1_dist_one(P, rec)
  ok("jump by hand (a quarter of the mass moves by 2)", all(abs(z$jump - 0.5) < 1e-9))
  ok("own by hand, and NA for a day without a forecast", abs(z$own[1L]) < 1e-12 && abs(z$own[2L] - 0.5) < 1e-9 && is.na(z$own[3L]))
  set.seed(3)
  u <- expand.grid(k = 1:30, day = U2R$days); u$base <- as.character(100 + (u$k - 1) %% 8); u$d <- u$k + u$day
  for (cn in c(X1$cols, "pred0_K0m")) u[[cn]] <- u$d
  u$K0 <- -u$d; u$own <- 1
  t1 <- x1_by_day(u, "s")
  ok("correlations by construction", all(t1$rho_jump == 1) && all(t1$rho_K0 == -1) && all(t1$rho_own == 0) && all(t1$n_units == 30L) && all(t1$median_own == 1))
  r <- x1_diff_one(u, "s", "jump", "K0")
  ok("difference and interval by construction", abs(r$estimate - 2) < 1e-12 && abs(r$ci_low - 2) < 1e-12 && abs(r$ci_high - 2) < 1e-12 && r$horizons == "11;26;70")
  u$jump[u$day == 70 & u$k <= 11] <- NA
  r <- x1_diff_one(u, "s", "jump", "K0")
  ok("a day with 19 units is left out", r$horizons == "11;26" && r$n_units == 79L)
  r <- x1_diff_one(u[u$base %in% as.character(100:104), ], "s", "K0m", "K0")
  ok("5 bases: no interval", is.na(r$ci_low))
  cat(if (n_fail == 0L) "all tests passed\n" else "tests failed\n")
  if (n_fail) quit(status = 1L)
}

x1_main <- function(args) {
  what <- args[1L]
  opt <- function(n, d) { i <- match(paste0("--", n), args); if (is.na(i)) d else as.integer(args[i + 1L]) }
  study <- normalizePath(getwd())
  u2r_setup(study)
  if (what == "test") return(x1_test())
  out <- file.path(study, U2R$label, X1$out)
  dir.create(out, showWarnings = FALSE)
  if (what == "dist") {
    tasks <- kl2g_read_table(file.path(study, U2R$label, "tables", "tasks_ua_s2a_units.tsv"))
    tasks <- tasks[order(tasks$dataset_id, method = "radix"), , drop = FALSE]
    k <- opt("chunk", 1L); of <- opt("of", 1L)
    n_none <- 0L
    res <- lapply(which((seq_len(nrow(tasks)) - 1L) %% of == k - 1L), function(j) {
      row <- tasks[j, , drop = FALSE]
      B <- u2r_read_rec(u2r_bundle_file(study, "maps", row$rate_id, row$dataset_id), need_run = FALSE)
      rec <- u2r_record_of(study, row)("K0m", "abm5")
      if (is.null(rec) || is.null(rec$x0)) n_none <<- n_none + 1L
      cbind(dataset_id = row$dataset_id, x1_dist_one(B$parent, rec))
    })
    u2r_write(do.call(rbind, res), out, paste0("dist__", k, ".tsv"))
    cat("dist: data sets", length(res), "; without a record or x0", n_none, "\n")
  } else if (what == "tables") {
    dist <- u2r_mine(out, "dist")
    for (cn in c("horizon", "jump", "own")) dist[[cn]] <- as.numeric(dist[[cn]])
    D <- u2r_data(study)
    by <- list(); df <- list()
    for (s in U2R$sets) {
      u <- x1_units(D, s, dist)
      cat("set", s, ": units", nrow(u), "; expected", X1$expected[[s]], "; d_base of another arm beyond 1e-6:", attr(u, "d_base_other_arm"), "\n")
      by[[s]] <- x1_by_day(u, s)
      df[[s]] <- do.call(rbind, lapply(X1$pairs, function(p) x1_diff_one(u, s, p[1L], p[2L])))
    }
    u2r_write(do.call(rbind, by), out, "x1_by_day.tsv")
    u2r_write(do.call(rbind, df), out, "x1_diff.tsv")
    cat("tables written\n")
  } else stop("unknown part: ", what, call. = FALSE)
  invisible(TRUE)
}
x1_main(commandArgs(trailingOnly = TRUE))
