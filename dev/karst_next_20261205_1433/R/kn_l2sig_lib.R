# kn_l2sig_lib.R -- pure parts of L2-SIG (brief briefs/L2_SIG.md; an exploratory check after D8 of PLAN_Ver6 8.3, no fit):
# the per-sample statistic of the true driver chromosome, read from the L2 records that exist, and the pooled test over n
# independent samples (arithmetic on single-sample statistics only; no joint fit). Functions on objects in memory: no file is
# read or written here. The reader is R/kn_l2sig.R; R/tests/test_kn_l2sig.R tests these functions on constructed data.
# Needs, sourced by the caller: R/kn_run2_lib.R (kn_run2_seed), R/kn_measures.R (km_edge_truth).
# Fix round 1 (audit log/L2_SIG_A.md F1-F9, rulings of the main session S8, 2026-12-14): version top3 (the main reading),
# draws that never repeat a data set within a base, the independent range, the two-fold held-out false rate split by base
# landscape, the leave-one-base-out range, base keys = base seed, ICC within groups.
#
# The statistics (log/L2_SIG.md gives the reasons):
#   S          R_j of stage 1 of the L2-S screen (design/D5_L2.md 5.1 a): the pair statistic of note 3 for chromosome j at the
#              default fit F (prior = null = the shared scales of F, kappa_min 1e-4). The records keep the three largest only
#              (R1-R3 with their chromosomes; RECORD_SPEC 14). The other 19 values are censored: they lie in [0, R3].
#              Versions of every pooled number:
#                top3  THE MAIN READING (F1): R_j where j is among R1-R3 of the row, else 0, in every row and every column
#                      (null, driver and others alike). An exact test on the recorded fields; no bracket.
#                imp   beside: censored values drawn from chi-square(2) truncated to [0, R3] (the null law of note 3, truncated;
#                      it overstates a row whose pair keeps fewer than 2 directions, and KARST's narrow uncertainty may shift
#                      the null law: F9)
#                cons  beside: null rows and non-driver values of driver rows at R3, a censored driver value at 0 (lower bound)
#                opt   beside: null rows and non-driver values at 0, a censored driver value at R3 (upper bound)
#              Per draw cons <= top3 <= opt.
#   T (beside) r_c^2 of the L2-T fit at the frozen nu, every chromosome (extra$l2$table). Not censored, but a posterior-mode
#              distance under the t prior, not the default fit and not note 3's statistic. One version, "exact".
#
# The pooled test (brief goal 3, fixed before any result): the pooled statistic of a chromosome over n samples is the sum of
# its n per-sample statistics. Threshold: the (a + 1)-th largest of B resampled null maxima over the 22 chromosomes,
# a = floor(0.02 B). Main null cells (F3): the calibration's own cells, C1 = arm x interval over lit1-lit4, C1r = r1 by
# interval (design/D5_L2.md 7.2); per-(arm, rate, interval) cells beside. Null and chr n-sets take their samples from
# different base landscapes (key: base seed, F4); a data set is never drawn twice within an n-set while its base has an unused
# one (F2). Power: the share of resampled chr n-sets (same arm, rate, effect, interval) whose true driver's pooled value is
# above the threshold and above every other chromosome's pooled value; each sample's driver column is swapped onto the first
# sample's driver column. Independent range: n <= min(chr bases, null bases); n_50 / n_80 are read inside it only, beyond it
# in separate "extrapolation" columns (F2). Beside: the chi-square threshold qchisq((1 - target)^(1 / 22), 2 n).

KL2 <- list(
  version = "L2-SIG Ver2 (fix round 1)",
  n_chr = 22L,
  n_grid = c(1L, 2L, 3L, 5L, 8L, 12L, 20L, 30L, 50L),
  target = 0.02,
  levels = c(0.5, 0.8),
  intervals = c(11, 26, 70),
  main_rates = c("lit1", "lit2", "lit3", "lit4"),        # C1 pools these (note 7.2); r1 is C1r
  B_null = 10000L, B_chr = 2000L,                          # fixed (F6): the wrapper refuses other values
  versions_S = c("top3", "imp", "cons", "opt"),
  main = list(stat = "S", version = "top3", null_scope = "C1"),   # the main reading (F1, F3), fixed before any result
  reading_label = "l2sig_v1",                              # F6: the first complete run with this label is the reading
  min_null_bases = 50L,                                    # F3 (d): fewer distinct null landscapes -> "nominal 0.02"
  nominal_text = "nominal 0.02 (true rate roughly 0.005-0.06)",
  repro_share = 0.99,                                      # F6: stage-1 reproducibility rule (CAL-S against D8-null)
  repro_rel = 1e-6,
  null_groups = c("ctrl", "flat"),
  repeats_m = c(2L, 5L, 10L, 20L),
  stop_zero = "no ranking statistic above 0",
  # planned rows of the development half (design/D5_L2.md 7.1 and 10.1; R/kn_d5_make_tables_Ver2.R KD5T$plan)
  planned = c(null_S = 2160L, chr_S = 1260L, d8null_S = 2160L, null_T = 2160L, chr_T = 1260L)
)

# ---- labels from the condition id ----------------------------------------------------------------------------------------
# Effect size of a driver condition ("x1.3" or "x2"); NA for any other condition.
kl2_effect <- function(condition_id) {
  c <- as.character(condition_id)
  m <- regmatches(c, regexec("^MD-(G0p8|J3P4g)-chr-(x1p3|x2)$", c))
  vapply(m, function(x) if (length(x) == 3L) c(x1p3 = "x1.3", x2 = "x2")[[x[3L]]] else NA_character_, "")
}
kl2_background <- function(condition_id) {
  c <- as.character(condition_id)
  m <- regmatches(c, regexec("^MD-(G0p8|J3P4g)-chr-(x1p3|x2)$", c))
  vapply(m, function(x) if (length(x) == 3L) x[2L] else NA_character_, "")
}

# ---- one record -> one row -----------------------------------------------------------------------------------------------
.kl2_get <- function(x, k) if (is.list(x)) x[[k, exact = TRUE]] else NULL
.kl2_num1 <- function(x) if (length(x) == 1L && (is.numeric(x) || is.logical(x))) as.numeric(x) else NA_real_
.kl2_int1 <- function(x) if (length(x) == 1L && (is.numeric(x) || is.logical(x)) && !is.na(x)) as.integer(x) else NA_integer_

# The S fields of one L2-S fit record (a list as readRDS gives it). Returns a one-row data frame: status, stop, usable (TRUE
# when stage 1's ranking is known), reason (why not), R1-R3 and chromosome1-3 (the three largest R_j of stage 1; non-finite
# values as 0), candidate (stage 1's k), T1 and eligible1 (stage 1's test statistic and eligibility), all_zero (TRUE when the
# screen stopped because no R_j was above 0: every R_j is 0 then, and the row is usable with all values 0).
kl2_s_fields <- function(rec, n_chr = KL2$n_chr) {
  out <- data.frame(status = NA_character_, stop = NA_character_, usable = FALSE, reason = "", R1 = NA_real_, chromosome1 = NA_integer_,
                    R2 = NA_real_, chromosome2 = NA_integer_, R3 = NA_real_, chromosome3 = NA_integer_, candidate = NA_integer_,
                    T1 = NA_real_, eligible1 = NA, all_zero = FALSE, stringsAsFactors = FALSE)
  st <- .kl2_get(rec, "status")
  out$status <- if (length(st) == 1L) as.character(st) else NA_character_
  l2 <- .kl2_get(.kl2_get(rec, "extra"), "l2")
  if (!identical(out$status, "ok")) { out$reason <- "record status is not ok"; return(out) }
  if (is.null(l2) || !identical(.kl2_get(l2, "form"), "S")) { out$reason <- "no L2-S block in extra$l2"; return(out) }
  sp <- .kl2_get(l2, "stop"); out$stop <- if (length(sp) == 1L) as.character(sp) else NA_character_
  stages <- .kl2_get(l2, "stages")
  first <- if (is.data.frame(stages) && nrow(stages) && "stage" %in% names(stages)) stages[stages$stage %in% 1L, , drop = FALSE] else NULL
  if (is.null(first) || nrow(first) == 0L) {
    if (identical(out$stop, KL2$stop_zero)) {
      out$usable <- TRUE; out$all_zero <- TRUE
      out$R1 <- 0; out$R2 <- 0; out$R3 <- 0
      return(out)
    }
    out$reason <- paste0("no stage 1 (", out$stop, ")")
    return(out)
  }
  if (nrow(first) != 1L) { out$reason <- "more than one stage-1 row"; return(out) }
  need <- c("R1", "chromosome1", "R2", "chromosome2", "R3", "chromosome3", "chromosome")
  if (!all(need %in% names(first))) { out$reason <- "the stage table lacks R1-R3 or their chromosomes"; return(out) }
  R <- vapply(1:3, function(i) .kl2_num1(first[[paste0("R", i)]]), 0)
  ch <- vapply(1:3, function(i) .kl2_int1(first[[paste0("chromosome", i)]]), 0L)
  R[!is.finite(R)] <- 0
  okc <- ch[!is.na(ch)]
  if (!length(okc) || any(okc < 1L | okc > n_chr) || anyDuplicated(okc) || any(R < 0) || is.unsorted(rev(R))) {
    out$reason <- "inconsistent stage-1 row (chromosomes or the order of R1-R3)"; return(out)
  }
  # a missing chromosome (fewer than 3 outside S) can only come with a 0 value
  if (any(is.na(ch) & R > 0)) { out$reason <- "a positive R without its chromosome"; return(out) }
  out$R1 <- R[1L]; out$R2 <- R[2L]; out$R3 <- R[3L]
  out$chromosome1 <- ch[1L]; out$chromosome2 <- ch[2L]; out$chromosome3 <- ch[3L]
  out$candidate <- .kl2_int1(first$chromosome)
  el <- if ("eligible" %in% names(first)) isTRUE(first$eligible) && identical(as.character(first$status), "ok") else FALSE
  out$eligible1 <- el
  out$T1 <- if (el) .kl2_num1(first$T) else NA_real_
  out$usable <- TRUE
  out
}

# The T values of one L2-T fit record: a list with usable, reason, nu, and r2 (numeric n_chr: r_c^2 of chromosome c).
kl2_t_fields <- function(rec, n_chr = KL2$n_chr) {
  out <- list(status = NA_character_, usable = FALSE, reason = "", nu = NA_real_, r2 = rep(NA_real_, n_chr))
  st <- .kl2_get(rec, "status")
  out$status <- if (length(st) == 1L) as.character(st) else NA_character_
  l2 <- .kl2_get(.kl2_get(rec, "extra"), "l2")
  if (!identical(out$status, "ok")) { out$reason <- "record status is not ok"; return(out) }
  if (is.null(l2) || !identical(.kl2_get(l2, "form"), "T")) { out$reason <- "no L2-T block in extra$l2"; return(out) }
  out$nu <- .kl2_num1(.kl2_get(l2, "nu"))
  tab <- .kl2_get(l2, "table")
  if (!is.data.frame(tab) || !all(c("chromosome", "r") %in% names(tab))) { out$reason <- "no per-chromosome table"; return(out) }
  ch <- suppressWarnings(as.integer(tab$chromosome))
  if (anyNA(ch) || anyDuplicated(ch) || any(ch < 1L | ch > n_chr) || length(ch) != n_chr) { out$reason <- "the table does not hold each chromosome once"; return(out) }
  r <- as.numeric(tab$r)
  if (any(!is.finite(r))) { out$reason <- "a non-finite r"; return(out) }
  out$r2[ch] <- r^2
  out$usable <- TRUE
  out
}

# The true driver chromosomes of a data set from its truth record (km_edge_truth: edges whose ends have different driver
# multipliers, D1 3.1 "event"): sorted integer vector; NULL when the record holds no truth.
kl2_truth_drivers <- function(trec) {
  tr <- .kl2_get(trec, "truth")
  if (is.null(tr)) return(NULL)
  e <- km_edge_truth(tr)
  sort(unique(as.integer(e$chromosome[e$event %in% TRUE])))
}

# Rank of the driver among the 22 from the S fields: 1, 2 or 3 when it is among R1-R3; NA when censored (below R3). For a
# row with all_zero, NA (every value is 0: no rank).
kl2_s_driver_rank <- function(f, driver) {
  if (!isTRUE(f$usable) || is.na(driver) || isTRUE(f$all_zero)) return(NA_integer_)
  m <- match(driver, c(f$chromosome1, f$chromosome2, f$chromosome3))
  if (is.na(m)) NA_integer_ else m
}


# ---- the per-sample matrices ---------------------------------------------------------------------------------------------
# S rows (a data frame with R1-R3, chromosome1-3, all_zero) -> K: rows x n_chr, known values, NA where censored; b: the
# censoring bound of each row (R3; 0 for an all-zero row).
kl2_s_matrix <- function(x, n_chr = KL2$n_chr) {
  K <- matrix(NA_real_, nrow(x), n_chr)
  for (i in 1:3) {
    ch <- x[[paste0("chromosome", i)]]; v <- x[[paste0("R", i)]]
    ok <- !is.na(ch)
    K[cbind(which(ok), ch[ok])] <- v[ok]
  }
  b <- ifelse(is.finite(x$R3), x$R3, 0)
  z <- x$all_zero %in% TRUE
  K[z, ] <- 0
  b[z] <- 0
  list(K = K, b = b)
}

# Values of the drawn rows `idx` (vector) for one version. `driver`: NULL for null rows, else the driver chromosome of every
# row of K (the censored driver value is set apart in cons and opt). Draws of the imp version use the current RNG stream.
kl2_fill <- function(K, b, idx, version, driver = NULL) {
  V <- K[idx, , drop = FALSE]
  unk <- is.na(V)
  if (!any(unk)) return(V)
  bb <- matrix(b[idx], nrow(V), ncol(V))
  dpos <- if (is.null(driver)) NULL else cbind(seq_len(nrow(V)), driver[idx])
  dunk <- if (is.null(dpos)) logical(0) else unk[dpos]
  if (version == "top3") {
    V[unk] <- 0                                                  # F1: every censored value 0, driver included
  } else if (version == "imp") {
    u <- stats::runif(sum(unk))
    V[unk] <- -2 * log1p(u * expm1(-bb[unk] / 2))               # chi-square(2) truncated to [0, b] (inverse CDF)
  } else if (version == "cons") {
    V[unk] <- bb[unk]
    if (length(dunk) && any(dunk)) V[dpos[dunk, , drop = FALSE]] <- 0
  } else if (version == "opt") {
    V[unk] <- 0
    if (length(dunk) && any(dunk)) V[dpos[dunk, , drop = FALSE]] <- bb[dpos[dunk, , drop = FALSE]]
  } else if (version == "exact") {
    stop("kl2_fill: the exact version has no censored value", call. = FALSE)
  } else stop("kl2_fill: unknown version ", version, call. = FALSE)
  V
}

# ---- resampling ----------------------------------------------------------------------------------------------------------
# B n-sets of rows from different base landscapes: a B x n matrix of row indices. Each n-set takes its bases from a random
# order of the distinct bases (block 1); when n exceeds their number, further random orders follow (blocks 2, 3, ...; each base
# then at most ceiling(n / bases) times). Within a base the row is drawn at random, and (F2) never repeats a row of the same
# base in the same n-set while that base has an unused row: the r-th use of a base with L rows differs from its earlier uses in
# the same cycle ((use - 1) %/% L). Uses the current RNG stream.
kl2_draw <- function(base, B, n) {
  base <- as.character(base)
  ub <- unique(base); nb <- length(ub)
  if (!nb) stop("kl2_draw: no row", call. = FALSE)
  by <- split(seq_along(base), factor(base, levels = ub))
  len <- lengths(by); start <- c(0L, cumsum(len))[seq_len(nb)]; flat <- unlist(by, use.names = FALSE)
  lenm <- matrix(len, B, nb, byrow = TRUE)
  reps <- ceiling(n / nb)
  perm <- function() if (nb == 1L) matrix(1L, B, 1L) else t(apply(matrix(stats::runif(B * nb), B, nb), 1L, order))
  out <- matrix(NA_integer_, B, n); picks <- list()
  for (r in seq_len(reps)) {
    bs <- perm()                                                 # block r: the order of the bases in each n-set
    off <- matrix(floor(stats::runif(B * nb) * lenm), B, nb)     # block r: the row (offset within its base) of base j
    cyc <- (r - 1L) %/% len
    done <- FALSE
    for (it in seq_len(10000L)) {
      clash <- matrix(FALSE, B, nb)
      for (q in seq_len(r - 1L)) {
        same <- ((q - 1L) %/% len) == cyc
        if (any(same)) clash <- clash | (off == picks[[q]] & matrix(same, B, nb, byrow = TRUE))
      }
      if (!any(clash)) { done <- TRUE; break }
      off[clash] <- floor(stats::runif(sum(clash)) * lenm[clash])
    }
    if (!done) stop("kl2_draw: could not draw distinct rows within a base", call. = FALSE)
    picks[[r]] <- off
    cols <- ((r - 1L) * nb + 1L):min(r * nb, n)
    k <- length(cols); bsel <- bs[, seq_len(k), drop = FALSE]
    out[, cols] <- flat[start[bsel] + 1L + off[cbind(rep(seq_len(B), k), as.vector(bsel))]]
  }
  out
}

# Pooled sums of drawn n-sets: values V (one row per drawn sample, in the column-major order of the B x n index matrix) ->
# B x n_chr matrix of sums.
kl2_pool <- function(V, B, n) {
  set <- rep(seq_len(B), times = n)
  rowsum(V, set, reorder = TRUE)
}
.kl2_rowmax <- function(P) { m <- P[, 1L]; if (ncol(P) > 1L) for (c in 2:ncol(P)) m <- pmax(m, P[, c]); m }

# The threshold of a sample of null maxima: the (a + 1)-th largest, a = floor(target * B): at most a maxima lie above it.
kl2_threshold <- function(maxes, target = KL2$target) {
  a <- floor(target * length(maxes))
  sort(maxes, decreasing = TRUE)[a + 1L]
}
kl2_chisq_threshold <- function(n, target = KL2$target, n_chr = KL2$n_chr) stats::qchisq((1 - target)^(1 / n_chr), df = 2 * n)

# Values of the drawn rows for a version: S versions through kl2_fill; T ("exact") the known matrix.
.kl2_values <- function(M, idx, version, driver = NULL) {
  if (version == "exact") M$K[idx, , drop = FALSE] else kl2_fill(M$K, M$b, idx, version, driver)
}
.kl2_rows <- function(M, i) list(K = M$K[i, , drop = FALSE], b = M$b[i])

# Null maxima of B n-sets of the null rows (M = list(K, b); base = base key of each row). Seeds: `seed_draw` for the draws,
# `seed_fill` for the imputation. Returns the B maxima.
kl2_null_max <- function(M, base, n, B, version, seed_draw, seed_fill) {
  set.seed(seed_draw); idx <- kl2_draw(base, B, n)
  set.seed(seed_fill); V <- .kl2_values(M, as.vector(idx), version)
  .kl2_rowmax(kl2_pool(V, B, n))
}

# Driver n-sets: B n-sets of the driver rows. Returns a data frame of B rows: driver (pooled value of the aligned driver
# column), others (largest pooled value of the other columns).
kl2_driver_sets <- function(M, base, driver, n, B, version, seed_draw, seed_fill) {
  set.seed(seed_draw); idx <- kl2_draw(base, B, n)
  iv <- as.vector(idx)
  set.seed(seed_fill); V <- .kl2_values(M, iv, version, driver)
  target <- rep(driver[idx[, 1L]], times = n)                    # the first sample's driver column, per drawn sample
  d <- driver[iv]
  sw <- which(d != target)
  if (length(sw)) {
    a <- V[cbind(sw, d[sw])]; V[cbind(sw, d[sw])] <- V[cbind(sw, target[sw])]; V[cbind(sw, target[sw])] <- a
  }
  P <- kl2_pool(V, B, n)
  tcol <- driver[idx[, 1L]]
  dv <- P[cbind(seq_len(B), tcol)]
  P[cbind(seq_len(B), tcol)] <- -Inf
  data.frame(driver = dv, others = .kl2_rowmax(P))
}

# ---- the power table -----------------------------------------------------------------------------------------------------
# Seeds from SHA-256 of identity keys (kn_run2_seed of R/kn_run2_lib.R; no path in a key).
kl2_seed <- function(...) kn_run2_seed(paste(c("L2SIG", ...), collapse = "|"))

# The two folds of a null cell, split by base landscape (F3 b): bases ordered by their seed of "<key>|fold|<base>"; the first
# ceiling(bases / 2) form fold A. Returns TRUE for the rows of fold A.
kl2_fold_a <- function(base, key) {
  ub <- sort(unique(as.character(base)))
  o <- ub[order(vapply(ub, function(b) kl2_seed(key, "fold", b), 1L), ub)]
  as.character(base) %in% o[seq_len(ceiling(length(o) / 2))]
}

# The thresholds of one null cell, every n of the grid, one statistic and version. `nul`: list(M = list(K, b), base). `key`:
# the null cell's identity text (no path). Beside the threshold:
#   false_rate_mc_same_pool  the share of an independent second resample OF THE SAME POOL above it (Monte-Carlo error only)
#   heldout_rate_ab / _ba    two-fold held-out false rate split by base landscape: threshold from fold A, rate on fold B, and
#                            the reverse (F3 b); NA with fewer than 2 bases, and NA for n above the smaller fold's number of
#                            bases (beyond it a fold's n-sets reuse its few bases and the rate says nothing about the target)
#   threshold_label          "0.02", or KL2$nominal_text when the cell has fewer than KL2$min_null_bases distinct bases
#   the chi-square threshold and the null rate it gives.
kl2_null_cell <- function(nul, key, version, n_grid = KL2$n_grid, B_null = KL2$B_null, target = KL2$target) {
  nb <- length(unique(nul$base))
  fa <- kl2_fold_a(nul$base, key); ia <- which(fa); ib <- which(!fa)
  two <- length(unique(nul$base[ia])) >= 1L && length(unique(nul$base[ib])) >= 1L
  do.call(rbind, lapply(n_grid, function(n) {
    nk <- paste0("n", n)
    mx <- kl2_null_max(nul$M, nul$base, n, B_null, version, kl2_seed(key, nk, "draw"), kl2_seed(key, nk, version, "fill"))
    thr <- kl2_threshold(mx, target)
    chk <- kl2_null_max(nul$M, nul$base, n, B_null, version, kl2_seed(key, nk, "check", "draw"), kl2_seed(key, nk, version, "check", "fill"))
    ho <- c(NA_real_, NA_real_)
    if (two && n <= min(length(unique(nul$base[ia])), length(unique(nul$base[ib])))) {
      ma <- kl2_null_max(.kl2_rows(nul$M, ia), nul$base[ia], n, B_null, version, kl2_seed(key, nk, "foldA", "draw"), kl2_seed(key, nk, version, "foldA", "fill"))
      mb <- kl2_null_max(.kl2_rows(nul$M, ib), nul$base[ib], n, B_null, version, kl2_seed(key, nk, "foldB", "draw"), kl2_seed(key, nk, version, "foldB", "fill"))
      ho <- c(mean(mb > kl2_threshold(ma, target)), mean(ma > kl2_threshold(mb, target)))
    }
    cq <- kl2_chisq_threshold(n, target)
    data.frame(version = version, n = n, null_rows = length(nul$base), null_bases = nb, independent_null = n <= nb, B_null = B_null,
               threshold = thr, threshold_label = if (nb < KL2$min_null_bases) KL2$nominal_text else "0.02",
               false_rate_mc_same_pool = mean(chk > thr), heldout_rate_ab = ho[1L], heldout_rate_ba = ho[2L], heldout_rate_mean = mean(ho),
               fold_bases_a = length(unique(nul$base[ia])), fold_bases_b = length(unique(nul$base[ib])),
               chisq_threshold = cq, null_rate_chisq = mean(mx > cq), null_max_median = stats::median(mx), stringsAsFactors = FALSE)
  }))
}

# The in-pool false rate of a subset of null rows (one rate level of a C1 cell, F3 a: the C2 view) at the thresholds `nt` of
# its main cell. One row per n.
kl2_rate_at <- function(nul, nt, key, version, B = KL2$B_null) {
  do.call(rbind, lapply(seq_len(nrow(nt)), function(i) {
    n <- nt$n[i]; nk <- paste0("n", n)
    mx <- kl2_null_max(nul$M, nul$base, n, B, version, kl2_seed(key, nk, "rate", "draw"), kl2_seed(key, nk, version, "rate", "fill"))
    data.frame(version = version, n = n, rows = length(nul$base), bases = length(unique(nul$base)), threshold = nt$threshold[i],
               rate_in_pool = mean(mx > nt$threshold[i]), stringsAsFactors = FALSE)
  }))
}

# One driver cell against the thresholds of its null cell (`nt`: kl2_null_cell of the same version), every n of `nt`.
# `chr`: list(M, base, driver). Returns one row per n (the null columns of `nt` included). independent: n <= min(chr bases,
# null bases) (F2). power_se_mc: the Monte-Carlo standard error only (not the error from the few base landscapes).
kl2_power_cell <- function(chr, nt, key, version, B_chr = KL2$B_chr) {
  nb <- length(unique(chr$base))
  do.call(rbind, lapply(seq_len(nrow(nt)), function(i) {
    n <- nt$n[i]; nk <- paste0("n", n)
    ds <- kl2_driver_sets(chr$M, chr$base, chr$driver, n, B_chr, version, kl2_seed(key, nk, "draw"), kl2_seed(key, nk, version, "fill"))
    top <- ds$driver > ds$others
    p <- mean(top & ds$driver > nt$threshold[i])
    cbind(nt[i, , drop = FALSE],
          data.frame(chr_rows = length(chr$base), chr_bases = nb, independent_chr = n <= nb, n_independent = min(nb, nt$null_bases[i]),
                     independent = n <= min(nb, nt$null_bases[i]), B_chr = B_chr,
                     power = p, power_se_mc = sqrt(p * (1 - p) / B_chr), power_chisq = mean(top & ds$driver > nt$chisq_threshold[i]),
                     driver_largest = mean(top), driver_pooled_median = stats::median(ds$driver),
                     others_pooled_median = stats::median(ds$others), stringsAsFactors = FALSE))
  }))
}

# The smallest n of the grid at which the power reaches each level, among n <= n_max (NA: not reached there). `p`: rows of
# one cell and version.
kl2_smallest_n <- function(p, levels = KL2$levels, n_max = Inf) {
  p <- p[order(p$n), , drop = FALSE]
  p <- p[p$n <= n_max, , drop = FALSE]
  vapply(levels, function(l) { i <- which(p$power >= l); if (length(i)) as.numeric(p$n[i[1L]]) else NA_real_ }, 0)
}

# Leave-one-base-out range of one driver cell (F2): for each chr base left out, the power at every n inside the independent
# range of the remaining bases (n <= min(bases - 1, null bases)) and the smallest n reaching each level there (Inf: not
# reached). Returns list(power = data frame n, loo_min, loo_max, loo_bases; n_level = data frame level, loo_min, loo_max).
kl2_loo <- function(chr, nt, key, version, B_chr = KL2$B_chr, levels = KL2$levels) {
  ub <- sort(unique(as.character(chr$base)))
  res <- list(); nl <- list()
  if (length(ub) >= 2L) for (b in ub) {
    keep <- which(as.character(chr$base) != b)
    nmax <- min(length(ub) - 1L, nt$null_bases[1L])
    ntb <- nt[nt$n <= nmax, , drop = FALSE]
    if (!nrow(ntb)) next
    pw <- kl2_power_cell(list(M = .kl2_rows(chr$M, keep), base = chr$base[keep], driver = chr$driver[keep]), ntb,
                         paste(key, "loo", b, sep = "|"), version, B_chr)
    res[[b]] <- pw[, c("n", "power")]
    s <- kl2_smallest_n(pw, levels, nmax); s[is.na(s)] <- Inf
    nl[[b]] <- s
  }
  if (!length(res)) return(list(power = data.frame(n = nt$n, loo_min = NA_real_, loo_max = NA_real_, loo_bases = 0L),
                                n_level = data.frame(level = levels, loo_min = NA_real_, loo_max = NA_real_)))
  al <- do.call(rbind, res)
  pw <- do.call(rbind, lapply(nt$n, function(n) { v <- al$power[al$n == n]
    data.frame(n = n, loo_min = if (length(v)) min(v) else NA_real_, loo_max = if (length(v)) max(v) else NA_real_, loo_bases = length(v)) }))
  m <- do.call(rbind, nl)
  list(power = pw, n_level = data.frame(level = levels, loo_min = apply(m, 2L, min), loo_max = apply(m, 2L, max)))
}

# ---- repeated samples of one system --------------------------------------------------------------------------------------
# Normal scores of x within groups g (ties averaged).
kl2_normal_scores <- function(x, g) {
  z <- rep(NA_real_, length(x))
  for (k in unique(g)) { i <- which(g == k & !is.na(x)); if (length(i)) z[i] <- stats::qnorm((rank(x[i], ties.method = "average") - 0.5) / length(i)) }
  z
}
# Pearson correlation over unordered pairs (i, j) of a class, both orders stacked (symmetric); NA with fewer than 3 pairs.
.kl2_pair_cor <- function(z, i, j) {
  if (length(i) < 3L) return(NA_real_)
  x <- c(z[i], z[j]); y <- c(z[j], z[i])
  if (stats::sd(x) == 0) return(NA_real_)
  stats::cor(x, y)
}
# One-way ICC of z by group (ANOVA estimator); NA when it cannot be formed.
kl2_icc <- function(z, g) {
  ok <- !is.na(z); z <- z[ok]; g <- as.character(g[ok])
  k <- length(unique(g)); N <- length(z)
  if (k < 2L || N - k < 1L) return(NA_real_)
  ni <- as.numeric(table(g)); mi <- tapply(z, g, mean); m <- mean(z)
  msb <- sum(ni * (mi - m)^2) / (k - 1); msw <- sum((z - mi[g])^2) / (N - k)
  n0 <- (N - sum(ni^2) / N) / (k - 1)
  (msb - msw) / (msb + (n0 - 1) * msw)
}
# Correlation of the driver's statistic between data sets of one class of pairs. `x`: data frame with value, cell (the
# standardisation cell: arm, rate, effect, interval), group (the pairing set: arm, rate, effect), base, landscape
# (condition + base), and optionally dataset (a pair of one data set with itself, e.g. in two arms, is never formed).
# Pairs within `group`: same landscape (same system, other design or generator or interval), same base with another
# condition, different base. The ICC and the counts take the landscape within its group (F5), so rows of one data set in
# two arms, or of one landscape at other rate levels or effects, never form one ICC class.
kl2_repeat_cor <- function(x, m = KL2$repeats_m) {
  x$z <- kl2_normal_scores(x$value, x$cell)
  x <- x[!is.na(x$z), , drop = FALSE]
  I <- integer(0); J <- integer(0)
  for (g in unique(x$group)) {
    r <- which(x$group == g)
    if (length(r) < 2L) next
    pr <- utils::combn(r, 2L)
    I <- c(I, pr[1L, ]); J <- c(J, pr[2L, ])
  }
  if (!is.null(x$dataset)) { keep <- x$dataset[I] != x$dataset[J]; I <- I[keep]; J <- J[keep] }
  same_l <- x$landscape[I] == x$landscape[J]
  same_b <- x$base[I] == x$base[J]
  cl <- ifelse(same_l, "same_landscape", ifelse(same_b, "same_base_other_condition", "different_base"))
  rho_same <- .kl2_pair_cor(x$z, I[cl == "same_landscape"], J[cl == "same_landscape"])
  gl <- paste(x$group, x$landscape, sep = "#")
  out <- data.frame(n_rows = nrow(x), n_landscapes = length(unique(gl)), n_bases = length(unique(paste(x$group, x$base, sep = "#"))),
                    pairs_same_landscape = sum(cl == "same_landscape"), cor_same_landscape = rho_same,
                    pairs_same_base_other_condition = sum(cl == "same_base_other_condition"),
                    cor_same_base_other_condition = .kl2_pair_cor(x$z, I[cl == "same_base_other_condition"], J[cl == "same_base_other_condition"]),
                    pairs_different_base = sum(cl == "different_base"),
                    cor_different_base = .kl2_pair_cor(x$z, I[cl == "different_base"], J[cl == "different_base"]),
                    icc_landscape = kl2_icc(x$z, gl), stringsAsFactors = FALSE)
  for (k in m) out[[paste0("n_eff_m", k)]] <- if (is.finite(rho_same)) k / (1 + (k - 1) * max(rho_same, 0)) else NA_real_
  out
}
