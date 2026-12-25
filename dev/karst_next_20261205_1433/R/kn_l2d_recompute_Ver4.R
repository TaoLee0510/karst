# kn_l2d_recompute_Ver4.R (fix round L2D_1.6_fix3: staged writes with a per-column breakdown, M5 measure names as in the summary, own SHA-256 seed when a stored seed is missing, --boot none by default, data-set coverage report) (Ver3: fix round L2D_1.6_fix2: column types from the data, no forced numeric) (Ver2: fix round L2D_1.6_fix: --out must not exist, created after the guard; later table read with require_split) -- independent re-computation of the stage-1 summary numbers of line L2d (brief L2D_1.6).
#
# Written from design/D2d_PROFILE_r4.md sections 3 to 5 and 7 (the definitions), not from the profile code. It reads the
# per-unit table (l2d_units.tsv.gz) and the per-data-set table (l2d_perds.tsv.gz) of every group folder, and (when present)
# the row-level M7 table (l2d_later.tsv[.gz]), and compares its own numbers with the summary tables, key by key.
# Counts: exact equality. Other numbers: |difference| <= 1e-9. Bootstrap intervals: see section "Bootstrap" below.
#
# Usage (Rscript, from the study folder; no absolute path is written in this file):
#   Rscript R/kn_l2d_recompute.R --root <results folder of the label> --summary <summary folder> --out <new output folder>
#           [--boot all|main|none] [--conv den|all] [--split-source stored|derived]
#   --root     folder that holds the group folders iso, chr, ctx, bg-G, bg-MG
#   --summary  folder with l2d_base.tsv.gz, l2d_cell.tsv, l2d_outcome.tsv, l2d_m6.tsv, l2d_m7.tsv, l2d_counts.tsv, l2d_checks83.tsv
#   --out      output folder (created); holds the comparison tables and recompute_report.txt
#   --boot     none (default in Ver4): no bootstrap (point values only; five-base intervals still exact by rule); all: own bootstrap interval in every cell with 6 or more bases; main: only the cells of the outcome
#              rows of the main cell; none: no bootstrap
#   --conv     den (default) or all: what `n_units` counts for the M1 shares (units in the denominator, or every unit of the
#              set). The note does not say; the script computes both and writes which one agrees with the summary.
#   --split-source  stored (default): the split levels of the primary status are read from the unit columns; derived: from
#              the script's own re-derivation. The secondary status always uses the re-derivation (no stored columns).
# Where it runs: any machine with R (base only; no package is loaded). Memory about 3 to 5 times the size of the unit
# table in memory; the time is dominated by the bootstrap (about 0.1 s per cell with 10,000 resamples).
#
# Guard (PLAN_Ver5 section 5): kn_guard_install() first, no library() call, kn_split_guard_start() last; kn_split_guard_active() is
# checked after the setup and before every read. Every table with a `split` column is cut with kn_dev_rows. Nothing reads a
# truth object or a fit record.
#
# Bootstrap. The note fixes the rule (4.0): 10,000 resamples of whole bases, 95% percentile interval, with exactly 5 bases the
# smallest and the largest base value; the seed of a cell row is km_seed(key) (D1e 5.4). The code of km_seed and of the
# resampling routine is not in this script's reading list. So the script uses the `seed` stored in l2d_cell.tsv as ITS OWN
# seed for set.seed() and its own resampling (sample.int, quantile type 7). The median is exact; the interval is labelled
# "own". It reproduces the summary's interval exactly only if the profile code resamples in the same way; the report says
# how many intervals agree to 1e-9 and the largest relative difference. Five-base intervals are exact by rule.

RC <- list(
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG"),
  group_sets = list(pool3 = c("iso", "chr", "ctx"), iso = "iso", chr = "chr", ctx = "ctx", `bg-G` = "bg-G", `bg-MG` = "bg-MG",
                    pool5 = c("iso", "chr", "ctx", "bg-G", "bg-MG")),
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3"), lit1 = "lit1", lit2 = "lit2", lit3 = "lit3", r1 = "r1"),
  arms_of = list(`lit1-3` = c("oracle", "default"), lit1 = c("oracle", "default"), lit2 = c("oracle", "default"),
                 lit3 = c("oracle", "default"), r1 = "both"),
  main_cell = c(group_set = "pool3", arm = "oracle", rate_set = "lit1-3"),
  statuses = c("primary", "secondary"), unit_sets = c("all", "base", "partner"),
  min_side_level = 5L, min_units_ds = 3L, min_half_sides = 3L,
  min_units_base = 20L, min_ds_base = 3L, min_base_cell = 5L, base_lt10 = 10L, min_units_row4 = 200L,
  row_hi = 1.05, row_lo = 0.95, n_boot = 10000L, tol = 1e-9,
  text_cols = c("dataset_id", "base_id", "split", "group", "background", "rate_id", "generator", "arm", "fit_id", "major", "gain_kary",
                "loss_kary", "karyotype", "side", "class", "class_sec", "horizon", "scale_src", "abs_route", "major_check", "condition_id",
                "group_set", "rate_set", "status", "unit_set", "stratum", "level", "measure", "role", "key", "cell_status", "form", "case",
                "predictor", "item", "check", "lev_half", "marked_side", "inf_side", "inf_large", "class_p", "class_s", "m6_case", "band", "scale_check",
                "scale_src_oracle", "scale_src_default", "abs_route_oracle", "abs_route_default", "drop_reason"),
  lgl_cols = c("gain_obs", "loss_obs", "gain_info", "loss_info", "gain_is_major", "loss_is_major", "all_base", "is_ref", "is_founder",
               "in_m2", "clean", "low_A0", "high_A0", "low_A1", "high_A1", "low_A0n", "high_A0n", "low_A1n", "high_A1n")
)
RC$forms <- c("raw", "s", "n")

# ---- small helpers ----------------------------------------------------------------------------------------------------------------
rc_med <- function(x) { x <- x[is.finite(x)]; if (length(x)) stats::median(x) else NA_real_ }
rc_log <- function(...) { s <- paste0(...); cat(s, "\n", sep = ""); if (!is.null(.rc$con)) cat(s, "\n", sep = "", file = .rc$con, append = TRUE) }
.rc <- new.env(parent = emptyenv()); .rc$con <- NULL

# The one table reader. Header first (through the guard, which is active), then the table with typed columns; a table with a
# `split` column is cut to its development rows with kn_dev_rows. `keep`: names of the columns to read (NULL = all);
# `typed`: TRUE sets numeric / logical / character classes from the name lists, FALSE leaves the type to R except for text columns.
rc_read <- function(f, keep = NULL, typed = FALSE, require_split = FALSE) {
  if (!isTRUE(kn_split_guard_active())) stop("kn_l2d_recompute: the split guard is not active; no table is read", call. = FALSE)
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt")
  hd <- strsplit(readLines(con, n = 1L), "\t", fixed = TRUE)[[1L]]
  close(con)
  cc <- rep(NA_character_, length(hd)); names(cc) <- hd
  # Ver3: no column is forced to numeric or logical (the per-data-set table holds text labels such as band = free/three/two and
  # scale_check = pass/fail/not_applied:<reason>; units and later tables hold other labels). Only the identifier and label columns are
  # forced to character; every other column gets the type R detects from its values (all-NA columns read as logical NA, which every
  # use below treats as missing). `typed` is kept for the callers' signature and ignored.
  cc[hd %in% RC$text_cols] <- "character"
  if (!is.null(keep)) cc[!(hd %in% c(keep, "split"))] <- "NULL"
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt")
  on.exit(close(con))
  x <- utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA", colClasses = cc)
  if ("split" %in% names(x)) x <- kn_dev_rows(x)
  else if (require_split) stop(sprintf("kn_l2d_recompute: %s has no split column", basename(f)), call. = FALSE)
  x
}
rc_write <- function(x, f) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  con <- if (grepl("\\.gz$", f)) gzfile(f, "w") else file(f, "w")
  utils::write.table(x, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  close(con)
  invisible(f)
}

# ---- the view of one status (3.2, 3.3, 3.5) ----------------------------------------------------------------------------------------
# U: unit rows of ONE arm value (or all). Returns vectors of the length of U. Levels are the stored ones (the re-derivation is a
# separate check, rc_levels / rc_split_halves).
rc_view <- function(U, status) {
  sec <- identical(status, "secondary"); sf <- if (sec) "_s" else "_p"
  cls <- if (sec) U$class_s else U$class_p
  os <- cls %in% c("gain_only", "loss_only"); ig <- cls %in% "gain_only"
  P <- function(g, l) ifelse(ig, g, l)            # value at the informed side (rows that are one-sided)
  Q <- function(g, l) ifelse(ig, l, g)            # value at the uninformed side
  pn_gain <- U$p_gain - U$off_gain; pn_loss <- U$p_loss - U$off_loss
  v <- list(cls = cls, os = os, ig = ig, status = status,
            lev_fit = U[[paste0("lev_fit", sf)]], levn = U[[paste0("levn_fit", sf)]], levg = U[[paste0("levg_fit", sf)]],
            lev_true = U[[paste0("lev_true", sf)]], n_lev = U[[paste0("n_lev", sf)]],
            p_inf = P(U$p_gain, U$p_loss), p_unf = Q(U$p_gain, U$p_loss), t_inf = P(U$t_gain, U$t_loss), t_unf = Q(U$t_gain, U$t_loss),
            pn_inf = P(pn_gain, pn_loss), pn_unf = Q(pn_gain, pn_loss), off_unf = Q(U$off_gain, U$off_loss),
            g_inf = P(U$g_gain, U$g_loss), g_unf = Q(U$g_gain, U$g_loss),
            inf_major = ifelse(ig, U$gain_is_major, U$loss_is_major),
            inf_side = ifelse(ig, "gain", ifelse(os, "loss", NA_character_)))
  fin <- is.finite
  # M2 forms (4.2): I = informed side minus level, U = uninformed side minus level
  v$I <- v$p_inf - v$lev_fit;  v$Uu <- v$p_unf - v$lev_fit
  v$In <- v$pn_inf - v$levn;   v$Un <- v$pn_unf - v$levn
  v$Ig <- v$g_inf - v$levg;    v$Ug <- v$g_unf - v$levg
  v$It <- v$t_inf - v$lev_true; v$Ut <- v$t_unf - v$lev_true
  d8 <- os & !(v$inf_major %in% TRUE)                                # M2, M3 leave out a unit whose informed side is a major (D8)
  v$e_m2 <- d8 & fin(v$I) & fin(v$Uu)
  v$e_m2n <- d8 & fin(v$In) & fin(v$Un)
  v$e_m2g <- d8 & fin(U$g_gain) & fin(U$g_loss) & fin(v$Ig) & fin(v$Ug)
  v$e_m3 <- v$e_m2 & fin(v$It) & fin(v$Ut)
  # M4 (4.4): t = true step at the uninformed side; a0, a1 per form; M2 to M5 use the units with a one-sided class and a level
  t <- v$t_unf
  a0 <- list(raw = v$p_unf, s = v$p_unf, n = v$pn_unf)
  a1 <- list(raw = v$lev_fit, s = v$levn + v$off_unf, n = v$levn)
  v$m4 <- lapply(RC$forms, function(f) {
    e <- os & fin(a0[[f]]) & fin(a1[[f]]) & fin(t)
    d0 <- a0[[f]] - t; d1 <- a1[[f]] - t; dd <- a0[[f]] - a1[[f]]
    list(e = e, e0sq = d0^2, e1sq = d1^2, d2 = dd^2, cr = dd * (t - a1[[f]]), err0 = d0, err1 = d1)
  })
  names(v$m4) <- RC$forms
  # M5 (4.5): wrongly low: a - t <= -theta; wrongly high: a - t >= theta
  th <- U$theta
  v$m5 <- list(low_A0_raw = list(e = v$m4$raw$e, x = v$m4$raw$err0 <= -th), high_A0_raw = list(e = v$m4$raw$e, x = v$m4$raw$err0 >= th),
               low_A1_raw = list(e = v$m4$raw$e, x = v$m4$raw$err1 <= -th), high_A1_raw = list(e = v$m4$raw$e, x = v$m4$raw$err1 >= th),
               low_A0_n = list(e = v$m4$n$e, x = v$m4$n$err0 <= -th), high_A0_n = list(e = v$m4$n$e, x = v$m4$n$err0 >= th),
               low_A1_n = list(e = v$m4$n$e, x = v$m4$n$err1 <= -th), high_A1_n = list(e = v$m4$n$e, x = v$m4$n$err1 >= th))
  # both-sided units (4.3): gain on loss, around the true level / the fitted level
  bo <- cls %in% "both"; nomaj <- bo & !(U$gain_is_major %in% TRUE) & !(U$loss_is_major %in% TRUE)
  v$bo <- bo
  v$bg_t <- U$t_gain - v$lev_true; v$bl_t <- U$t_loss - v$lev_true
  v$e_bt <- bo & fin(v$bg_t) & fin(v$bl_t)
  v$e_btn <- nomaj & fin(v$bg_t) & fin(v$bl_t)
  v$bg_f <- U$p_gain - v$lev_fit; v$bl_f <- U$p_loss - v$lev_fit
  v$e_bfn <- nomaj & fin(v$bg_t) & fin(v$bl_t) & fin(v$bg_f) & fin(v$bl_f)
  v$nomaj <- nomaj
  v$haslev <- fin(v$lev_fit)
  v
}

# split levels (3.5): halves A and B; the sides of a half are both sides of each unit of class none (no neighbour in M).
# Returns data.frame(lev_half, levA_fit, levB_fit, levA_true, levB_true, lev_half_ok) of the rows of U.
rc_split_halves <- function(U, status) {
  cls <- if (identical(status, "secondary")) U$class_s else U$class_p
  n <- nrow(U)
  k0 <- which(cls %in% "none" & !(U$gain_is_major %in% TRUE) & !(U$loss_is_major %in% TRUE))
  key <- paste(U$dataset_id, U$arm, U$major, sep = "\r")
  half <- rep(NA_character_, n)
  out <- data.frame(lev_half = half, levA_fit = rep(NA_real_, n), levB_fit = NA_real_, levA_true = NA_real_, levB_true = NA_real_, stringsAsFactors = FALSE)
  if (!length(k0)) return(out)
  o <- k0[order(key[k0], U$chrom[k0])]                              # by major, then chromosome number
  rk <- ave(seq_along(o), key[o], FUN = seq_along)
  ng <- ave(seq_along(o), key[o], FUN = length)
  ok <- ng >= 4L                                                    # four units of class none: two units (four sides) in each half
  h <- ifelse(rk %% 2L == 1L, "A", "B")
  half[o[ok]] <- h[ok]
  out$lev_half <- half
  ix <- o[ok]
  if (length(ix)) {
    hk <- paste(key[ix], h[ok], sep = "\t")
    mk <- function(g, l) { v <- c(g[ix], l[ix]); kk <- c(hk, hk); r <- tapply(v, kk, rc_med); r }
    fa <- mk(U$p_gain, U$p_loss); ta <- mk(U$t_gain, U$t_loss)
    kA <- paste(key, "A", sep = "\t"); kB <- paste(key, "B", sep = "\t")
    has <- !is.na(match(key, sub("\t[AB]$", "", names(fa))))
    out$levA_fit <- ifelse(has, unname(fa[kA]), NA_real_); out$levB_fit <- ifelse(has, unname(fa[kB]), NA_real_)
    out$levA_true <- ifelse(has, unname(ta[kA]), NA_real_); out$levB_true <- ifelse(has, unname(ta[kB]), NA_real_)
  }
  out
}

# the levels (3.5): median over N0(K) = sides of units of class none without a neighbour in M; at least 5 sides.
rc_levels <- function(U, status) {
  cls <- if (identical(status, "secondary")) U$class_s else U$class_p
  k0 <- which(cls %in% "none" & !(U$gain_is_major %in% TRUE) & !(U$loss_is_major %in% TRUE))
  key <- paste(U$dataset_id, U$arm, U$major, sep = "\r")
  out <- data.frame(n_lev = rep(NA_real_, nrow(U)), lev_fit = NA_real_, levn = NA_real_, levg = NA_real_, lev_true = NA_real_)
  if (!length(k0)) return(out)
  kk <- c(key[k0], key[k0])
  ns <- tapply(rep(1L, length(kk)), kk, sum)
  mk <- function(g, l) tapply(c(g[k0], l[k0]), kk, rc_med)
  lf <- mk(U$p_gain, U$p_loss); ln <- mk(U$p_gain - U$off_gain, U$p_loss - U$off_loss); lg <- mk(U$g_gain, U$g_loss); lt <- mk(U$t_gain, U$t_loss)
  m <- match(key, names(ns)); good <- !is.na(m) & ns[m] >= RC$min_side_level
  pick <- function(r) ifelse(good, unname(r[match(key, names(r))]), NA_real_)
  out$n_lev <- ifelse(is.na(m), 0, unname(ns[m])); out$lev_fit <- pick(lf); out$levn <- pick(ln); out$levg <- pick(lg); out$lev_true <- pick(lt)
  out
}

# ---- aggregation by base landscape (4.0) -------------------------------------------------------------------------------------------
# ix: rows of the cell; e: logical (rows that count as units for the measure); M: numeric matrix of per-row quantities to be summed.
# Returns NULL or list(base = codes, n = rows per base, nds = data sets per base, S = sums by base).
rc_agg <- function(ix, e, M, bc, dc, nb) {
  k <- ix[e[ix]]
  if (!length(k)) return(NULL)
  b <- bc[k]
  S <- rowsum(M[k, , drop = FALSE], b, reorder = FALSE)
  n <- as.vector(rowsum(rep(1, length(k)), b, reorder = FALSE))
  key <- as.numeric(b) * (max(dc) + 1) + dc[k]; ud <- !duplicated(key)
  base <- as.integer(rownames(S))
  list(base = base, n = n, nds = tabulate(b[ud], nbins = nb)[base], S = S)
}
rc_ok <- function(ag) ag$n >= RC$min_units_base & ag$nds >= RC$min_ds_base
# a ratio of sums (slope, share): value = S[a] / S[b], base value only with enough units, data sets and a positive denominator
rc_ratio_base <- function(ag) {
  if (is.null(ag)) return(NULL)
  ok <- rc_ok(ag) & ag$S[, "b"] > 0
  if (!any(ok)) return(NULL)
  data.frame(base = ag$base[ok], value = ag$S[ok, "a"] / ag$S[ok, "b"], n_units = ag$n[ok], n_datasets = ag$nds[ok])
}
rc_m4_base <- function(ag) {
  if (is.null(ag)) return(NULL)
  A1 <- sqrt(ag$S[, "e1sq"] / ag$n); A0 <- sqrt(ag$S[, "e0sq"] / ag$n)
  ok <- rc_ok(ag) & A1 > 0
  if (!any(ok)) return(NULL)
  data.frame(base = ag$base[ok], A0 = A0[ok], A1 = A1[ok], ratio = A0[ok] / A1[ok], msU = ag$S[ok, "d2"] / ag$n[ok], cross = ag$S[ok, "cr"] / ag$n[ok],
             n_units = ag$n[ok], n_datasets = ag$nds[ok])
}


# ---- own seed: SHA-256 of an identity key (no path in it), pure R (R 4.4 has no tools::sha256sum) -----------------------------------------
.rc_x32 <- function(f, a, b) { ah <- a %/% 65536; bh <- b %/% 65536; al <- a %% 65536; bl <- b %% 65536; f(ah, bh) * 65536 + f(al, bl) }
.rc_xor <- function(a, b) .rc_x32(bitwXor, a, b); .rc_and <- function(a, b) .rc_x32(bitwAnd, a, b)
.rc_rotr <- function(x, n) (x %/% 2^n) + (x %% 2^n) * 2^(32 - n)
.rc_shr <- function(x, n) x %/% 2^n
.rc_K <- c(0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
           0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
           0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
           0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2)
rc_sha256 <- function(txt) {
  b <- as.integer(charToRaw(enc2utf8(txt))); n <- length(b)
  b <- c(b, 128L, rep(0L, (56L - (n + 1L) %% 64L) %% 64L)); bits <- n * 8
  b <- c(b, as.integer(rev(floor(bits / 256^(0:7)) %% 256)))
  H <- c(0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19)
  for (blk in seq_len(length(b) / 64L)) {
    w <- numeric(64); o <- (blk - 1L) * 64L
    for (i in 0:15) w[i + 1L] <- b[o + 4L * i + 1L] * 16777216 + b[o + 4L * i + 2L] * 65536 + b[o + 4L * i + 3L] * 256 + b[o + 4L * i + 4L]
    for (i in 17:64) {
      s0 <- .rc_xor(.rc_xor(.rc_rotr(w[i - 15L], 7), .rc_rotr(w[i - 15L], 18)), .rc_shr(w[i - 15L], 3))
      s1 <- .rc_xor(.rc_xor(.rc_rotr(w[i - 2L], 17), .rc_rotr(w[i - 2L], 19)), .rc_shr(w[i - 2L], 10))
      w[i] <- (w[i - 16L] + s0 + w[i - 7L] + s1) %% 4294967296
    }
    a <- H[1]; bb <- H[2]; c <- H[3]; d <- H[4]; e <- H[5]; f <- H[6]; g <- H[7]; h <- H[8]
    for (i in 1:64) {
      S1 <- .rc_xor(.rc_xor(.rc_rotr(e, 6), .rc_rotr(e, 11)), .rc_rotr(e, 25))
      ch <- .rc_xor(.rc_and(e, f), .rc_and(4294967295 - e, g))
      t1 <- (h + S1 + ch + .rc_K[i] + w[i]) %% 4294967296
      S0 <- .rc_xor(.rc_xor(.rc_rotr(a, 2), .rc_rotr(a, 13)), .rc_rotr(a, 22))
      mj <- .rc_xor(.rc_xor(.rc_and(a, bb), .rc_and(a, c)), .rc_and(bb, c))
      t2 <- (S0 + mj) %% 4294967296
      h <- g; g <- f; f <- e; e <- (d + t1) %% 4294967296; d <- c; c <- bb; bb <- a; a <- (t1 + t2) %% 4294967296
    }
    H <- (H + c(a, bb, c, d, e, f, g, h)) %% 4294967296
  }
  paste(sprintf("%04x%04x", as.integer(H %/% 65536), as.integer(H %% 65536)), collapse = "")
}
rc_own_seed <- function(key) as.integer(strtoi(substr(rc_sha256(key), 1L, 7L), 16L))     # 28 bits: a valid positive integer seed

# own bootstrap interval (see the header). With exactly five bases: smallest and largest base value.
rc_boot <- function(v, seed) {
  n <- length(v)
  if (n == RC$min_base_cell) return(c(min(v), max(v)))
  set.seed(if (is.finite(seed)) as.integer(seed) else 1L)
  idx <- matrix(sample.int(n, n * RC$n_boot, replace = TRUE), nrow = n)
  m <- apply(matrix(v[idx], nrow = n), 2L, stats::median)
  unname(stats::quantile(m, c(0.025, 0.975), type = 7))
}
# the outcome row of 5.2 (tried in the order 4, 1, 2, 3)
rc_row <- function(median, lo, hi, n_base, n_units) {
  if (!is.finite(n_base) || n_base < RC$min_base_cell || !is.finite(n_units) || n_units < RC$min_units_row4 || !is.finite(median) || !is.finite(lo) || !is.finite(hi)) return(4L)
  if (median > RC$row_hi && lo > 1) return(1L)
  if (median < RC$row_lo && hi < 1) return(2L)
  3L
}

# ---- base table of every measure (stratum "all" only) -----------------------------------------------------------------------------
# U: all unit rows; conv: "den" or "all" (n_units of the M1 shares). Returns list(base = data.frame, cellspec = ...).
rc_base_table <- function(U, conv = "den", progress = TRUE) {
  U$base_id <- as.character(U$base_id)
  B <- list()                                  # one entry per (cell, measure): data.frame of base values
  add <- function(kp, m, bv) {
    if (is.null(bv) || !nrow(bv)) return(invisible())
    B[[length(B) + 1L]] <<- data.frame(group_set = kp[["group_set"]], arm = kp[["arm"]], rate_set = kp[["rate_set"]], status = kp[["status"]],
                                       unit_set = kp[["unit_set"]], stratum = "all", level = "all", measure = m, base_id = bv$base_id,
                                       value = bv$value, n_units = as.integer(bv$n_units), n_datasets = as.integer(bv$n_datasets), stringsAsFactors = FALSE)
  }
  for (pass in c("oracle", "default", "both")) {
    Up <- U[U$arm == pass, , drop = FALSE]
    if (!nrow(Up)) next
    bl <- sort(unique(Up$base_id), method = "radix"); bc <- match(Up$base_id, bl); dc <- match(Up$dataset_id, unique(Up$dataset_id)); nb <- length(bl)
    dummy <- rep(0, nrow(Up))
    for (status in RC$statuses) {
      V <- rc_view(Up, status)
      H <- if (status == "secondary") rc_split_halves(Up, status) else if (identical(.rc$split_source, "derived")) rc_split_halves(Up, status) else
        data.frame(levA_fit = Up$levA_fit, levB_fit = Up$levB_fit, levA_true = Up$levA_true, levB_true = Up$levB_true)
      fin <- is.finite
      # pooled specs: name -> list(e, a, b)
      sp <- list()
      sp$m2_slope <- list(e = V$e_m2, a = V$Uu * V$I, b = V$I^2)
      sp$m2_net <- list(e = V$e_m2n, a = V$Un * V$In, b = V$In^2)
      sp$m2_g <- list(e = V$e_m2g, a = V$Ug * V$Ig, b = V$Ig^2)
      ef <- V$e_m2 & fin(H$levA_fit) & fin(H$levB_fit)
      sp$m2_split <- list(e = ef, a = (V$p_unf - H$levB_fit) * (V$p_inf - H$levA_fit), b = (V$p_inf - H$levA_fit) * (V$p_inf - H$levB_fit))
      sp$m3_slope <- list(e = V$e_m3, a = V$Ut * V$It, b = V$It^2)
      et <- V$e_m3 & fin(H$levA_true) & fin(H$levB_true)
      sp$m3_split <- list(e = et, a = (V$t_unf - H$levB_true) * (V$t_inf - H$levA_true), b = (V$t_inf - H$levA_true) * (V$t_inf - H$levB_true))
      sp$m3_both <- list(e = V$e_bt, a = V$bg_t * V$bl_t, b = V$bl_t^2)
      sp$m3_both_nomaj <- list(e = V$e_btn, a = V$bg_t * V$bl_t, b = V$bl_t^2)
      sp$m2_both <- list(e = V$e_bfn, a = V$bg_f * V$bl_f, b = V$bl_f^2)
      ebs <- V$e_bt & fin(H$levA_true) & fin(H$levB_true)
      sp$m3_both_split <- list(e = ebs, a = (Up$t_gain - H$levB_true) * (Up$t_loss - H$levA_true), b = (Up$t_loss - H$levA_true) * (Up$t_loss - H$levB_true))
      # M1 (4.1): shares on pooled counts. e: rows counted in n_units (conv).
      one <- V$os; den <- V$cls %in% c("both", "gain_only", "loss_only"); allr <- !is.na(V$cls)
      lev <- fin(V$lev_fit)
      sh <- function(num, dn, rows) list(e = if (conv == "den") dn & rows else allr & rows, a = ifelse(dn & rows & num, 1, 0), b = ifelse(dn & rows, 1, 0))
      sp$share_one_sided <- sh(one, den, rep(TRUE, nrow(Up)))
      sp$share_gain <- sh(V$ig, one, rep(TRUE, nrow(Up)))
      sp$share_one_sided_lev <- sh(one, den, lev)
      for (rs in names(RC$rate_sets)) {
        if (!(pass %in% RC$arms_of[[rs]])) next
        in_rs <- Up$rate_id %in% RC$rate_sets[[rs]]
        for (gs in names(RC$group_sets)) {
          in_gs <- in_rs & Up$group %in% RC$group_sets[[gs]]
          if (!any(in_gs)) next
          for (us in RC$unit_sets) {
            ix <- which(in_gs & (us == "all" | (us == "base" & Up$all_base %in% TRUE) | (us == "partner" & !(Up$all_base %in% TRUE))))
            if (!length(ix)) next
            kp <- c(group_set = gs, arm = pass, rate_set = rs, status = status, unit_set = us)
            for (m in names(sp)) {
              s <- sp[[m]]
              ag <- rc_agg(ix, s$e, cbind(a = s$a, b = s$b), bc, dc, nb)
              bv <- rc_ratio_base(ag)
              if (!is.null(bv)) { bv$base_id <- bl[bv$base]; add(kp, m, bv) }
            }
            for (f in RC$forms) {
              q <- V$m4[[f]]
              ag <- rc_agg(ix, q$e, cbind(e0sq = q$e0sq, e1sq = q$e1sq, d2 = q$d2, cr = q$cr), bc, dc, nb)
              bv <- rc_m4_base(ag)
              if (!is.null(bv)) {
                bv$base_id <- bl[bv$base]
                for (w in c("A0", "A1", "ratio", "msU", "cross")) add(kp, paste(w, f, sep = "_"), data.frame(base_id = bv$base_id, value = bv[[w]], n_units = bv$n_units, n_datasets = bv$n_datasets))
              }
            }
            for (m in names(V$m5)) {
              q <- V$m5[[m]]
              ag <- rc_agg(ix, q$e, cbind(a = ifelse(q$x %in% TRUE, 1, 0), b = rep(1, nrow(Up))), bc, dc, nb)
              bv <- rc_ratio_base(ag)
              if (!is.null(bv)) { bv$base_id <- bl[bv$base]; add(kp, m, bv) }
            }
          }
        }
      }
      if (progress) rc_log("  base table: arm ", pass, ", status ", status, " done")
    }
  }
  do.call(rbind, B)
}

# ---- cells and outcome rows from the base table ------------------------------------------------------------------------------------
# seeds: named vector (key -> seed) from the summary's l2d_cell, or NULL. boot: "all", "main" or "none".
rc_cells <- function(BASE, seeds = NULL, boot = "all") {
  kcol <- c("group_set", "arm", "rate_set", "status", "unit_set", "stratum", "level", "measure")
  key <- do.call(paste, c(BASE[kcol], sep = "\r"))
  idx <- split(seq_len(nrow(BASE)), factor(key, levels = unique(key)))
  rows <- vector("list", length(idx))
  for (i in seq_along(idx)) {
    j <- idx[[i]]; b <- BASE[j, , drop = FALSE]; nb <- nrow(b); v <- b$value
    k1 <- b[1L, kcol]
    skey <- paste(k1$group_set, k1$arm, k1$rate_set, k1$status, k1$unit_set, k1$stratum, k1$level, k1$measure, sep = "\r")
    main_ratio <- k1$measure == "ratio_raw" && k1$stratum == "all" && k1$unit_set == "all" && k1$status == "primary"
    med <- NA_real_; lo <- NA_real_; hi <- NA_real_; lo_exact <- NA; seed_src <- NA_character_
    if (nb >= RC$min_base_cell) {
      med <- stats::median(v)
      do_boot <- nb == RC$min_base_cell || boot == "all" || (boot == "main" && main_ratio)
      if (do_boot) {
        sd1 <- if (!is.null(seeds)) unname(seeds[skey]) else NA_real_
        seed_src <- if (length(sd1) == 1L && is.finite(sd1)) "stored" else "own_sha256"
        if (seed_src == "own_sha256") sd1 <- rc_own_seed(paste("karst-l2d-recompute", gsub("\r", "|", skey, fixed = TRUE), sep = "|"))     # key has no path in it; never stops
        ci <- rc_boot(v, sd1); lo <- ci[1L]; hi <- ci[2L]
      }
      lo_exact <- nb == RC$min_base_cell
    }
    rows[[i]] <- data.frame(k1, n_base = nb, n_base_lt10 = nb >= RC$min_base_cell && nb < RC$base_lt10, n_units = sum(b$n_units), n_datasets = sum(b$n_datasets),
                            median = med, lo = lo, hi = hi, cell_status = if (nb >= RC$min_base_cell) "ok" else "insufficient", ci_exact_by_rule = lo_exact, seed_src = seed_src, stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
rc_outcomes <- function(CELL) {
  key <- c("group_set", "arm", "rate_set", "status", "unit_set")
  r <- CELL[CELL$measure %in% paste0("ratio_", RC$forms) & CELL$stratum == "all", , drop = FALSE]
  o <- data.frame(r[key], form = sub("^ratio_", "", r$measure), n_base = r$n_base, n_units = r$n_units, median = r$median, lo = r$lo, hi = r$hi, stringsAsFactors = FALSE)
  o$row <- mapply(rc_row, o$median, o$lo, o$hi, o$n_base, o$n_units)
  o$role <- ifelse(o$group_set == RC$main_cell[["group_set"]] & o$arm == RC$main_cell[["arm"]] & o$rate_set == RC$main_cell[["rate_set"]] & o$status == "primary" & o$unit_set == "all" & o$form == "raw", "main", "beside")
  o
}

# ---- per data set (4.1 to 4.3; 7.3 l2d_perds) --------------------------------------------------------------------------------------
rc_perds <- function(U) {
  out <- list()
  for (status in RC$statuses) {
    V <- rc_view(U, status)
    H <- if (status == "secondary" || identical(.rc$split_source, "derived")) rc_split_halves(U, status) else data.frame(levA_fit = U$levA_fit, levB_fit = U$levB_fit, levA_true = U$levA_true, levB_true = U$levB_true)
    fin <- is.finite
    one <- V$os; den <- V$cls %in% c("both", "gain_only", "loss_only")
    id <- paste(U$dataset_id, U$arm, sep = "\r"); f <- factor(id, levels = unique(id))
    slope <- function(e, a, b) {                     # per data set: at least 3 units and a positive denominator
      a[!e] <- 0; b[!e] <- 0
      n <- tapply(as.numeric(e), f, sum); sa <- tapply(a, f, sum); sb <- tapply(b, f, sum)
      ifelse(n >= RC$min_units_ds & sb > 0, sa / sb, NA_real_)
    }
    cnt <- function(x) as.numeric(tapply(as.numeric(x), f, sum))
    df <- data.frame(dataset_id = U$dataset_id[match(levels(f), id)], arm = U$arm[match(levels(f), id)], status = status,
                     n_both = cnt(V$cls %in% "both"), n_gain_only = cnt(V$cls %in% "gain_only"), n_loss_only = cnt(V$cls %in% "loss_only"), n_none = cnt(V$cls %in% "none"),
                     stringsAsFactors = FALSE)
    den_n <- df$n_both + df$n_gain_only + df$n_loss_only
    df$share_one_sided <- ifelse(den_n > 0, (df$n_gain_only + df$n_loss_only) / den_n, NA_real_)
    lv <- fin(V$lev_fit)
    dl <- cnt(den & lv); df$share_one_sided_lev <- ifelse(dl > 0, cnt(one & lv) / dl, NA_real_)
    df$n_m2 <- cnt(V$e_m2)
    df$m2_slope <- slope(V$e_m2, V$Uu * V$I, V$I^2); df$m2_net <- slope(V$e_m2n, V$Un * V$In, V$In^2); df$m2_g <- slope(V$e_m2g, V$Ug * V$Ig, V$Ig^2)
    ef <- V$e_m2 & fin(H$levA_fit) & fin(H$levB_fit)
    df$m2_split <- slope(ef, (V$p_unf - H$levB_fit) * (V$p_inf - H$levA_fit), (V$p_inf - H$levA_fit) * (V$p_inf - H$levB_fit))
    df$m2_both <- slope(V$e_bfn, V$bg_f * V$bl_f, V$bl_f^2)
    df$m3_slope <- slope(V$e_m3, V$Ut * V$It, V$It^2)
    et <- V$e_m3 & fin(H$levA_true) & fin(H$levB_true)
    df$m3_split <- slope(et, (V$t_unf - H$levB_true) * (V$t_inf - H$levA_true), (V$t_inf - H$levA_true) * (V$t_inf - H$levB_true))
    df$m3_both <- slope(V$e_bt, V$bg_t * V$bl_t, V$bl_t^2); df$m3_both_nomaj <- slope(V$e_btn, V$bg_t * V$bl_t, V$bl_t^2)
    ebs <- V$e_bt & fin(H$levA_true) & fin(H$levB_true)
    df$m3_both_split <- slope(ebs, (U$t_gain - H$levB_true) * (U$t_loss - H$levA_true), (U$t_loss - H$levA_true) * (U$t_loss - H$levB_true))
    out[[length(out) + 1L]] <- df
  }
  do.call(rbind, out)
}

# ---- M6 (4.6) -----------------------------------------------------------------------------------------------------------------------
# the event unit and its case (derived from the marks; the stored m6_case is compared separately)
rc_m6_case <- function(U, status) {
  sec <- identical(status, "secondary")
  gi <- if (sec) U$gain_info else U$gain_obs; li <- if (sec) U$loss_info else U$loss_obs
  mg <- U$gain_mult != U$major_mult; ml <- U$loss_mult != U$major_mult
  ev <- (U$is_founder %in% TRUE) & U$group %in% c("chr", "ctx") & xor(mg, ml)
  fav_gain <- mg & U$gain_mult > U$major_mult; fav_loss <- ml & U$loss_mult > U$major_mult
  ev <- ev & (fav_gain | fav_loss)                                    # exactly one marked side, and it holds the larger multiplier
  fi <- ifelse(fav_gain, gi, li); oi <- ifelse(fav_gain, li, gi)      # favoured side informed, other side informed
  case <- ifelse(!ev, NA_character_, ifelse(fi & !oi, "a", ifelse(!fi & oi, "b", ifelse(fi & oi, "both", "none"))))
  case
}
rc_m6_table <- function(U, seeds_m6 = NULL) {
  U$base_id <- as.character(U$base_id)
  rows <- list()
  for (pass in c("oracle", "default", "both")) {
    Up <- U[U$arm == pass & U$group %in% c("chr", "ctx"), , drop = FALSE]
    if (!nrow(Up)) next
    for (status in RC$statuses) {
      V <- rc_view(Up, status); cs0 <- rc_m6_case(Up, status)
      for (rs in names(RC$rate_sets)) {
        if (!(pass %in% RC$arms_of[[rs]])) next
        for (gs in c("chr", "ctx")) {
          sel <- !is.na(cs0) & Up$rate_id %in% RC$rate_sets[[rs]] & Up$group == gs
          if (!any(sel)) next
          for (cs in c("a", "b", "both", "none")) {
            i <- which(sel & cs0 == cs)
            if (cs %in% c("both", "none")) {
              rows[[length(rows) + 1L]] <- data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, case = cs, predictor = NA_character_, form = NA_character_,
                                                      n = length(i), n_base = length(unique(Up$base_id[i])), mean_err = NA_real_, median_err = NA_real_, rmse = NA_real_,
                                                      share_low = NA_real_, share_high = NA_real_, median_ratio = NA_real_, rmse_base_median = NA_real_, lo = NA_real_, hi = NA_real_, stringsAsFactors = FALSE)
              next
            }
            i <- i[V$m4$raw$e[i]]                                       # a major without a level has no M6 value
            for (pr in c("A0", "A1")) for (f in c("raw", "n")) {
              q <- V$m4[[f]]; e <- if (pr == "A0") q$err0[i] else q$err1[i]; th <- Up$theta[i]
              ok <- is.finite(e); i2 <- i[ok]; e <- e[ok]; th <- th[ok]
              pb <- if (length(i2)) tapply(e^2, Up$base_id[i2], function(v) sqrt(mean(v))) else numeric(0)
              ci <- if (length(pb) >= RC$min_base_cell) rc_boot(as.numeric(pb), 1L) else c(NA_real_, NA_real_)      # own seed (fixed 1): label "own"
              rows[[length(rows) + 1L]] <- data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, case = cs, predictor = pr, form = f, n = length(e),
                n_base = length(pb), mean_err = if (length(e)) mean(e) else NA_real_, median_err = if (length(e)) stats::median(e) else NA_real_,
                rmse = if (length(e)) sqrt(mean(e^2)) else NA_real_, share_low = if (length(e)) mean(e <= -th) else NA_real_, share_high = if (length(e)) mean(e >= th) else NA_real_,
                median_ratio = if (pr == "A0" && f == "raw") rc_med(V$Uu[i2] / V$I[i2]) else NA_real_,
                rmse_base_median = if (length(pb)) stats::median(pb) else NA_real_, lo = ci[1L], hi = ci[2L], stringsAsFactors = FALSE)
            }
          }
        }
      }
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# ---- M7 (4.7) from the row-level table l2d_later (columns of 7.3), when it is present --------------------------------------------------
rc_m7_table <- function(L) {
  rows <- list()
  for (pass in c("oracle", "default", "both")) {
    Lp <- L[L$arm == pass, , drop = FALSE]
    if (!nrow(Lp)) next
    for (rs in names(RC$rate_sets)) {
      if (!(pass %in% RC$arms_of[[rs]])) next
      for (gs in names(RC$group_sets)) {
        sel <- Lp$rate_id %in% RC$rate_sets[[rs]] & Lp$group %in% RC$group_sets[[gs]]
        for (status in RC$statuses) {
          cl <- if (status == "primary") Lp$class else Lp$class_sec
          cand <- if (status == "primary") (Lp$c0 + Lp$c1) == 0 else (Lp$c0 * Lp$c1) == 0
          for (k in c("all", "both", "gain_only", "loss_only", "none", "not_unit")) {
            i <- which(sel & cand & (k == "all" | cl == k))
            if (!length(i) && k != "all") next
            sh <- function(col) { if (status == "secondary" && col %in% c("low_A1", "low_A1n") && paste0(col, "_s") %in% names(Lp)) col <- paste0(col, "_s")
              v <- Lp[[col]][i]; v <- v[!is.na(v)]; if (length(v)) mean(as.numeric(v)) else NA_real_ }
            rows[[length(rows) + 1L]] <- data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, class = k, n = length(i),
              share_low_A0 = sh("low_A0"), share_low_A1 = sh("low_A1"), share_low_A0n = sh("low_A0n"), share_low_A1n = sh("low_A1n"), stringsAsFactors = FALSE)
          }
        }
      }
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# ---- counts (7.3 l2d_counts; only the items that are functions of the unit table) ------------------------------------------------------
rc_counts <- function(U) {
  rows <- list(); add <- function(g, r, a, item, v) rows[[length(rows) + 1L]] <<- data.frame(group = g, rate_id = r, arm = a, item = item, value = as.numeric(v), stringsAsFactors = FALSE)
  for (g in unique(U$group)) for (r in unique(U$rate_id[U$group == g])) {
    u <- U[U$group == g & U$rate_id == r, , drop = FALSE]
    a_main <- if (r == "r1") "both" else "oracle"
    add(g, r, "all", "units", sum(u$arm == a_main))
    for (a in unique(u$arm)) {
      ua <- u[u$arm == a, , drop = FALSE]
      for (st in RC$statuses) { cls <- if (st == "primary") ua$class_p else ua$class_s; for (x in c("both", "gain_only", "loss_only", "none")) add(g, r, a, paste0("units_", st, "_", x), sum(cls == x)) }
      os <- ua$class_p %in% c("gain_only", "loss_only")
      add(g, r, a, "no_level_units", sum(!is.finite(ua$lev_fit_p)))
      add(g, r, a, "inf_is_major", sum(os & ifelse(ua$class_p == "gain_only", ua$gain_is_major, ua$loss_is_major)))
      add(g, r, a, "no_log_step", sum(os & !(is.finite(ua$g_gain) & is.finite(ua$g_loss))))
    }
  }
  do.call(rbind, rows)
}

# ---- comparison -------------------------------------------------------------------------------------------------------------------------
# mine, theirs: data frames; keys: key column names (character columns, joined as text); cols: columns to compare;
# exact: columns compared for equality (counts, text, logical); the others |difference| <= tol (NA equals NA only).
rc_compare <- function(name, mine, theirs, keys, cols, exact = character(0), tol = RC$tol, outdir = NULL, notes = "", by = NULL, stage = TRUE) {
  r <- rc_compare0(name, mine, theirs, keys, cols, exact, tol, outdir, notes, by)
  if (stage && !is.null(.rc$out)) rc_stage(name, r)
  r
}
rc_compare0 <- function(name, mine, theirs, keys, cols, exact = character(0), tol = RC$tol, outdir = NULL, notes = "", by = NULL) {
  if (is.null(mine) || is.null(theirs) || !nrow(theirs)) {
    return(data.frame(table = name, column = "(keys)", n_mine = if (is.null(mine)) 0L else nrow(mine), n_theirs = if (is.null(theirs)) 0L else nrow(theirs), n_both = 0L, only_mine = NA_integer_, only_theirs = NA_integer_,
                      n_compared = 0L, n_mismatch = NA_integer_, max_abs_diff = NA_real_, note = paste("not compared;", notes), stringsAsFactors = FALSE))
  }
  km <- do.call(paste, c(lapply(mine[keys], as.character), sep = "\r")); kt <- do.call(paste, c(lapply(theirs[keys], as.character), sep = "\r"))
  dup_m <- sum(duplicated(km)); dup_t <- sum(duplicated(kt))
  m <- match(kt, km); both <- which(!is.na(m))
  res <- list(); bad_rows <- list(); byrows <- list()
  ex3 <- function(w, vals_a, vals_b) paste(vapply(utils::head(w, 3L), function(j) paste0(do.call(paste, c(lapply(theirs[both[j], keys, drop = FALSE], as.character), sep = "|")), " mine=", vals_a[j], " theirs=", vals_b[j]), ""), collapse = " ; ")
  head1 <- data.frame(table = name, column = "(keys)", n_mine = nrow(mine), n_theirs = nrow(theirs), n_both = length(both), only_mine = length(setdiff(km, kt)), only_theirs = sum(is.na(m)),
                      n_compared = length(both), n_mismatch = dup_m + dup_t, max_abs_diff = NA_real_, note = paste0("duplicate keys mine/theirs: ", dup_m, "/", dup_t, if (nzchar(notes)) paste0("; ", notes) else ""), stringsAsFactors = FALSE)
  head1$examples <- paste0("only_theirs: ", paste(utils::head(kt[is.na(m)], 2L), collapse = " ; "), " || only_mine: ", paste(utils::head(setdiff(km, kt), 2L), collapse = " ; "))
  head1$examples <- gsub("\r", "|", head1$examples, fixed = TRUE)
  res[[1L]] <- head1
  if (!is.null(by) && by %in% names(theirs)) {                                         # only_theirs / only_mine by `by`
    ot <- table(theirs[[by]][is.na(m)]); om <- table(mine[[by]][!(km %in% kt)])
    for (nm in names(ot)) byrows[[length(byrows) + 1L]] <- data.frame(table = name, by = nm, column = "(only_theirs)", n_compared = NA_integer_, n_mismatch = as.integer(ot[[nm]]), max_abs_diff = NA_real_, stringsAsFactors = FALSE)
    for (nm in names(om)) byrows[[length(byrows) + 1L]] <- data.frame(table = name, by = nm, column = "(only_mine)", n_compared = NA_integer_, n_mismatch = as.integer(om[[nm]]), max_abs_diff = NA_real_, stringsAsFactors = FALSE)
  }
  for (cn in intersect(cols, intersect(names(mine), names(theirs)))) {
    a <- mine[[cn]][m[both]]; b <- theirs[[cn]][both]
    if (cn %in% exact || !is.numeric(a) || !is.numeric(b)) {
      ne <- !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & as.character(a) == as.character(b)))
      if (is.numeric(a) && is.numeric(b)) ne <- !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b))
      mx <- NA_real_
    } else {
      d <- abs(a - b)
      ne <- !((is.na(a) & is.na(b)) | (is.finite(a) & is.finite(b) & d <= tol) | (a %in% c(Inf, -Inf) & a == b))
      mx <- if (any(is.finite(d))) max(d[is.finite(d)]) else NA_real_
    }
    res[[length(res) + 1L]] <- data.frame(table = name, column = cn, n_mine = nrow(mine), n_theirs = nrow(theirs), n_both = length(both), only_mine = NA_integer_, only_theirs = NA_integer_,
                                          n_compared = length(a), n_mismatch = sum(ne), max_abs_diff = mx, note = if (cn %in% exact) "exact" else paste0("tol ", tol), stringsAsFactors = FALSE)
    res[[length(res)]]$examples <- if (any(ne)) gsub("\r", "|", ex3(which(ne), as.character(a), as.character(b)), fixed = TRUE) else ""
    if (!is.null(by) && by %in% names(theirs) && any(ne)) {
      bv <- theirs[[by]][both]; dd <- if (is.numeric(a) && is.numeric(b)) abs(a - b) else rep(NA_real_, length(a))
      for (lv in unique(bv[ne])) { sel <- bv == lv; byrows[[length(byrows) + 1L]] <- data.frame(table = name, by = lv, column = cn, n_compared = sum(sel), n_mismatch = sum(ne & sel),
                                                                                              max_abs_diff = if (any(is.finite(dd[ne & sel]))) max(dd[ne & sel][is.finite(dd[ne & sel])]) else NA_real_, stringsAsFactors = FALSE) }
    }
    if (any(ne) && !is.null(outdir)) {
      w <- which(ne)[seq_len(min(sum(ne), 20L))]
      bad_rows[[length(bad_rows) + 1L]] <- data.frame(table = name, column = cn, theirs[both[w], keys, drop = FALSE], mine = as.character(a[w]), theirs_value = as.character(b[w]), stringsAsFactors = FALSE)
    }
  }
  if (!is.null(outdir) && length(bad_rows)) rc_write(do.call(rbind, lapply(bad_rows, function(x) { x$key <- do.call(paste, c(x[keys], sep = "|")); x[c("table", "column", "key", "mine", "theirs_value")] })), file.path(outdir, paste0("mismatch_", name, ".tsv")))
  out <- do.call(rbind, res)
  if (length(byrows)) attr(out, "by") <- do.call(rbind, byrows)
  out
}

# Stage output: the comparison rows of one table go to <out>/compare_<table>.tsv at once, the breakdown per `by` value to
# compare_<table>_by.tsv, and the log gets one line per column with mismatches (count, max |diff|, examples).
rc_stage <- function(name, r) {
  rc_write(r, file.path(.rc$out, paste0("compare_", name, ".tsv")))
  by <- attr(r, "by")
  if (!is.null(by) && nrow(by)) { by <- by[order(-by$n_mismatch), , drop = FALSE]; rc_write(by, file.path(.rc$out, paste0("compare_", name, "_by.tsv"))) }
  rc_log("[stage ", name, "] ", nrow(r), " comparison rows written; mismatching rows below")
  for (i in seq_len(nrow(r))) if (isTRUE(r$n_mismatch[i] > 0) || (!is.na(r$only_mine[i]) && r$only_mine[i] > 0) || (!is.na(r$only_theirs[i]) && r$only_theirs[i] > 0))
    rc_log("    ", r$column[i], ": mismatch ", r$n_mismatch[i], " of ", r$n_compared[i], ", max|diff| ", if (is.na(r$max_abs_diff[i])) "NA" else format(r$max_abs_diff[i], digits = 4),
           if (!is.na(r$only_theirs[i])) paste0(", only_theirs ", r$only_theirs[i], ", only_mine ", r$only_mine[i]) else "", " | e.g. ", substr(if ("examples" %in% names(r)) r$examples[i] else "", 1, 300))
  if (!is.null(by) && nrow(by)) { rc_log("    breakdown by key part (top 12, see compare_", name, "_by.tsv):"); for (i in seq_len(min(12L, nrow(by)))) rc_log("      ", by$by[i], " / ", by$column[i], ": ", by$n_mismatch[i], if (is.na(by$max_abs_diff[i])) "" else paste0(", max|diff| ", format(by$max_abs_diff[i], digits = 4))) }
  invisible(NULL)
}

# ---- main ------------------------------------------------------------------------------------------------------------------------------
rc_args <- function(argv) {
  o <- list(root = NULL, summary = NULL, out = NULL, boot = "none", conv = "den", split_source = "stored")
  i <- 1L
  while (i <= length(argv)) {
    k <- sub("^--", "", argv[i]); v <- if (i < length(argv)) argv[i + 1L] else NA_character_
    if (!(k %in% c("root", "summary", "out", "boot", "conv", "split-source"))) stop("unknown argument: ", argv[i], call. = FALSE)
    o[[sub("-", "_", k)]] <- v; i <- i + 2L
  }
  if (is.null(o$root) || is.null(o$summary) || is.null(o$out)) stop("usage: Rscript R/kn_l2d_recompute.R --root DIR --summary DIR --out DIR [--boot all|main|none] [--conv den|all] [--split-source stored|derived]", call. = FALSE)
  stopifnot(o$boot %in% c("all", "main", "none"), o$conv %in% c("den", "all"), o$split_source %in% c("stored", "derived"))
  o
}

rc_main <- function(argv) {
  o <- rc_args(argv)
  study <- Sys.getenv("KN_STUDY", unset = "")
  if (!nzchar(study)) {
    fa <- grep("^--file=", commandArgs(), value = TRUE)
    study <- if (length(fa)) normalizePath(file.path(dirname(sub("^--file=", "", fa[1L])), ".."), mustWork = TRUE) else getwd()
  }
  if (file.exists(o$out)) stop("kn_l2d_recompute: --out exists; give a new folder (nothing is overwritten)", call. = FALSE)   # Ver2 fix 1: before any write
  .rc$split_source <- o$split_source; .rc$out <- NULL
  # ---- guard set-up (PLAN_Ver5 section 5, rule 1): kn_guard_install first, no library() call, kn_split_guard_start last
  source(file.path(study, "R", "kn_guard.R"))
  source(file.path(study, "R", "kn_split_guard.R"))
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = c(study, o$root, o$summary, o$out), strict = TRUE)
  tab <- kn_split_guard_start()
  if (!isTRUE(kn_split_guard_active())) stop("kn_l2d_recompute: the split guard is not active after the set-up", call. = FALSE)
  dir.create(o$out, recursive = TRUE, showWarnings = FALSE)                        # Ver2 fix 1: created after the guard set-up
  .rc$con <- file.path(o$out, "recompute_report.txt"); cat("", file = .rc$con)
  .rc$out <- o$out
  rc_log("kn_l2d_recompute: boot=", o$boot, " conv=", o$conv, " split_source=", o$split_source)
  # ---- read the per-unit and per-data-set tables of every group (rule 2: liveness before each read loop)
  need <- c("dataset_id", "base_id", "group", "rate_id", "arm", "theta", "major", "chrom", "class_p", "class_s", "is_founder", "major_mult",
            "gain_obs", "loss_obs", "gain_info", "loss_info", "gain_is_major", "loss_is_major", "all_base", "gain_mult", "loss_mult",
            "t_gain", "t_loss", "p_gain", "p_loss", "off_gain", "off_loss", "g_gain", "g_loss",
            "n_lev_p", "lev_fit_p", "levn_fit_p", "levg_fit_p", "lev_true_p", "n_lev_s", "lev_fit_s", "levn_fit_s", "levg_fit_s", "lev_true_s",
            "lev_half", "levA_fit", "levB_fit", "levA_true", "levB_true", "m6_case", "in_m2",
            "I_fit", "U_fit", "In_fit", "Un_fit", "Ig_fit", "Ug_fit", "I_true", "U_true", "err_A0", "err_A1", "err_A1s", "err_A0n", "err_A1n",
            "low_A0", "high_A0", "low_A1", "high_A1", "low_A0n", "high_A0n", "low_A1n", "high_A1n")
  U <- list(); PD <- list(); LT <- list(); found <- character(0)
  for (g in RC$groups) {
    if (!isTRUE(kn_split_guard_active())) stop("kn_l2d_recompute: the split guard is no longer active", call. = FALSE)
    fu <- file.path(o$root, g, "l2d_units.tsv.gz"); fp <- file.path(o$root, g, "l2d_perds.tsv.gz")
    fl <- c(file.path(o$root, g, "l2d_later.tsv.gz"), file.path(o$root, g, "l2d_later.tsv"))
    if (!file.exists(fu)) { rc_log("  group ", g, ": no l2d_units.tsv.gz (skipped)"); next }
    found <- c(found, g)
    U[[g]] <- rc_read(fu, keep = need, require_split = TRUE)
    if (file.exists(fp)) PD[[g]] <- rc_read(fp, require_split = TRUE)
    fl <- fl[file.exists(fl)]; if (length(fl)) LT[[g]] <- rc_read(fl[1L], require_split = TRUE)   # Ver2 fix 2
    rc_log("  group ", g, ": ", nrow(U[[g]]), " unit rows, ", if (!is.null(PD[[g]])) nrow(PD[[g]]) else 0L, " per-data-set rows", if (length(fl)) paste0(", later table ", nrow(LT[[g]]), " rows") else ", no later table")
  }
  U <- do.call(rbind, U); PD <- if (length(PD)) do.call(rbind, PD) else NULL; LT <- if (length(LT)) do.call(rbind, LT) else NULL
  U$base_id <- as.character(U$base_id)
  rc_log("units: ", nrow(U), " rows, ", length(unique(U$dataset_id)), " data sets, ", length(unique(U$base_id)), " bases; groups read: ", paste(found, collapse = ","))
  if (!isTRUE(kn_split_guard_active())) stop("kn_l2d_recompute: the split guard is no longer active", call. = FALSE)
  S <- list(); sf <- function(n) file.path(o$summary, n)
  # Ver2 fix 3: the seven summary tables are keyed without a split column (note 7.3 lists no split column for them), so require_split = TRUE
  # would stop the run on a correct table. They are read through rc_read, which cuts by kn_dev_rows whenever a split column is present;
  # the log says for each table whether it had one.
  S$base <- rc_read(sf("l2d_base.tsv.gz")); S$cell <- rc_read(sf("l2d_cell.tsv")); S$outcome <- rc_read(sf("l2d_outcome.tsv"))
  S$m6 <- rc_read(sf("l2d_m6.tsv")); S$m7 <- rc_read(sf("l2d_m7.tsv")); S$counts <- rc_read(sf("l2d_counts.tsv")); S$checks83 <- rc_read(sf("l2d_checks83.tsv"))
  for (nm in names(S)) rc_log("summary table ", nm, ": split column ", if ("split" %in% names(S[[nm]])) "present (cut to development rows)" else "absent (read as stored; the guard is active)")
  cmp <- list()
  K8 <- c("group_set", "arm", "rate_set", "status", "unit_set", "stratum", "level")
  # ---- (0) unit-level cross-checks: stored columns against the script's own derivation
  tryCatch({
  for (st in "primary") {
    V <- rc_view(U, st)
    lv <- rc_levels(U, st); sh <- rc_split_halves(U, st)
    chk <- function(nm, mine, theirs, exact = FALSE) {
      d <- if (exact) !((is.na(mine) & is.na(theirs)) | (!is.na(mine) & !is.na(theirs) & mine == theirs)) else !((is.na(mine) & is.na(theirs)) | (is.finite(mine) & is.finite(theirs) & abs(mine - theirs) <= RC$tol))
      data.frame(table = "units_xcheck", column = nm, n_mine = length(mine), n_theirs = length(theirs), n_both = length(mine), only_mine = NA_integer_, only_theirs = NA_integer_,
                 n_compared = length(mine), n_mismatch = sum(d), max_abs_diff = if (exact) NA_real_ else { x <- abs(mine - theirs); if (any(is.finite(x))) max(x[is.finite(x)]) else NA_real_ },
                 note = if (exact) "exact" else paste0("tol ", RC$tol), stringsAsFactors = FALSE)
    }
    x <- list(chk("n_lev_p (re-derived N0 sides)", lv$n_lev, ifelse(is.na(U$n_lev_p), 0, U$n_lev_p), TRUE),
              chk("lev_fit_p", lv$lev_fit, U$lev_fit_p), chk("levn_fit_p", lv$levn, U$levn_fit_p), chk("levg_fit_p", lv$levg, U$levg_fit_p), chk("lev_true_p", lv$lev_true, U$lev_true_p),
              chk("lev_half", ifelse(is.na(sh$lev_half), NA_real_, ifelse(sh$lev_half == "A", 1, 2)), ifelse(is.na(U$lev_half), NA_real_, ifelse(U$lev_half == "A", 1, 2)), TRUE),
              chk("levA_fit", sh$levA_fit, U$levA_fit), chk("levB_fit", sh$levB_fit, U$levB_fit), chk("levA_true", sh$levA_true, U$levA_true), chk("levB_true", sh$levB_true, U$levB_true),
              chk("I_fit", V$I, U$I_fit), chk("U_fit", V$Uu, U$U_fit), chk("In_fit", V$In, U$In_fit), chk("Un_fit", V$Un, U$Un_fit), chk("Ig_fit", V$Ig, U$Ig_fit), chk("Ug_fit", V$Ug, U$Ug_fit),
              chk("I_true", V$It, U$I_true), chk("U_true", V$Ut, U$U_true),
              chk("err_A0", V$m4$raw$err0, U$err_A0), chk("err_A1", V$m4$raw$err1, U$err_A1), chk("err_A1s", V$m4$s$err1, U$err_A1s), chk("err_A0n", V$m4$n$err0, U$err_A0n), chk("err_A1n", V$m4$n$err1, U$err_A1n),
              chk("in_m2 (units with a level, one-sided, informed side not a major; raw)", as.numeric(V$e_m2), as.numeric(U$in_m2), TRUE),
              chk("m6_case", ifelse(is.na(U$m6_case), -1, match(U$m6_case, c("a", "b", "both", "none"))), ifelse(is.na(rc_m6_case(U, "primary")), -1, match(rc_m6_case(U, "primary"), c("a", "b", "both", "none"))), TRUE))
    for (nm in names(V$m5)) { uc <- U[[sub("_n$", "n", sub("_raw$", "", nm))]]; if (!is.null(uc)) { ok <- V$m5[[nm]]$e; x[[length(x) + 1L]] <- chk(nm, ifelse(ok, as.numeric(V$m5[[nm]]$x), NA_real_), ifelse(ok, as.numeric(uc), NA_real_), TRUE) } }
    cmp$xcheck <- do.call(rbind, x); rc_stage("xcheck", cmp$xcheck)
  }
  }, error = function(e) rc_log("STAGE FAILED (", '(0) uni', "): ", conditionMessage(e)))
  # ---- (1) per data set
  tryCatch({
  PDm <- rc_perds(U); cmp$perds <- NULL
  if (!is.null(PD)) {
    pcols <- c("n_both", "n_gain_only", "n_loss_only", "n_none", "share_one_sided", "share_one_sided_lev", "n_m2", "m2_slope", "m2_net", "m2_g", "m2_split", "m2_both",
               "m3_slope", "m3_split", "m3_both", "m3_both_nomaj", "m3_both_split")
    cmp$perds <- rc_compare("perds", PDm, PD, c("dataset_id", "arm", "status"), pcols, exact = c("n_both", "n_gain_only", "n_loss_only", "n_none", "n_m2"), outdir = o$out, by = "status")
    rc_write(PDm, file.path(o$out, "recompute_perds.tsv.gz"))
  } else rc_log("no l2d_perds.tsv.gz was found: the per-data-set table is not compared")
  }, error = function(e) rc_log("STAGE FAILED (", '(1) per', "): ", conditionMessage(e)))
  # ---- (2) base values, both conventions for the n_units of the M1 shares
  tryCatch({
  conv_try <- unique(c(o$conv, "den", "all")); BASEs <- list(); score <- numeric(0)
  skip_strata <- S$base[S$base$stratum == "all" & S$base$level == "all", , drop = FALSE]
  for (cv in conv_try) {
    B <- rc_base_table(U, cv, progress = identical(cv, o$conv))
    cm <- rc_compare(paste0("base_conv_", cv), B, skip_strata, c(K8, "measure", "base_id"), c("value", "n_units", "n_datasets"), exact = c("n_units", "n_datasets"), outdir = if (identical(cv, o$conv)) o$out else NULL, by = "measure", stage = FALSE)
    BASEs[[cv]] <- list(B = B, cm = cm); score[cv] <- sum(cm$n_mismatch, na.rm = TRUE) + sum(cm$only_mine, na.rm = TRUE) + sum(cm$only_theirs, na.rm = TRUE)
    rc_log("base table, conv=", cv, ": total mismatches ", score[cv])
  }
  cv_best <- names(which.min(score)); rc_log("convention for n_units of M1 shares that agrees better with the summary: ", cv_best)
  Bm <- BASEs[[cv_best]]$B
  cmp$base <- BASEs[[cv_best]]$cm; cmp$base$note <- paste0(cmp$base$note, "; conv=", cv_best); rc_stage("base", cmp$base)
  nm_theirs <- setdiff(unique(skip_strata$measure), unique(Bm$measure))
  rc_log("summary measures (stratum all) that the script does not compute: ", if (length(nm_theirs)) paste(nm_theirs, collapse = ",") else "none")
  rc_log("summary base rows in strata other than all (not compared): ", sum(!(S$base$stratum == "all" & S$base$level == "all")))
  rc_write(Bm, file.path(o$out, "recompute_base.tsv.gz"))
  }, error = function(e) rc_log("STAGE FAILED (", '(2) bas', "): ", conditionMessage(e)))
  # ---- (3) cells and outcome rows; the seed of each cell is the one stored in the summary (own resampling, see the header)
  tryCatch({
  sd <- NULL
  if ("seed" %in% names(S$cell)) { cc <- S$cell[S$cell$stratum == "all" & S$cell$level == "all", , drop = FALSE]
    sd <- stats::setNames(as.numeric(cc$seed), do.call(paste, c(cc[c("group_set", "arm", "rate_set", "status", "unit_set", "stratum", "level", "measure")], sep = "\r"))) }
  Cm <- rc_cells(Bm, sd, o$boot)
  S$cell$cell_status <- if ("cell_status" %in% names(S$cell)) S$cell$cell_status else S$cell$status
  cc <- S$cell[S$cell$stratum == "all" & S$cell$level == "all", , drop = FALSE]
  cmp$cell <- rc_compare("cell", Cm, cc, c(K8, "measure"), c("n_base", "n_base_lt10", "n_units", "n_datasets", "median", "cell_status"), exact = c("n_base", "n_base_lt10", "n_units", "n_datasets", "cell_status"), outdir = o$out, by = "measure")
  # interval: exact by rule with five bases; otherwise the script's own interval
  m <- match(do.call(paste, c(cc[c(K8, "measure")], sep = "\r")), do.call(paste, c(Cm[c(K8, "measure")], sep = "\r")))
  b5 <- which(!is.na(m) & Cm$n_base[m] == RC$min_base_cell); b6 <- which(!is.na(m) & Cm$n_base[m] > RC$min_base_cell & is.finite(Cm$lo[m]))
  dlo <- abs(Cm$lo[m] - cc$lo); dhi <- abs(Cm$hi[m] - cc$hi); wd <- pmax(cc$hi - cc$lo, 1e-12)
  rc_log("cell intervals, five bases (exact by rule): ", length(b5), " cells, mismatches (> 1e-9): ", sum(dlo[b5] > RC$tol | dhi[b5] > RC$tol, na.rm = TRUE))
  rc_log("cell intervals, six or more bases (OWN resampling with the stored seed): ", length(b6), " cells; agree to 1e-9: ", sum(dlo[b6] <= RC$tol & dhi[b6] <= RC$tol, na.rm = TRUE),
         "; largest |diff| / width: ", if (length(b6)) signif(max(pmax(dlo[b6], dhi[b6]) / wd[b6], na.rm = TRUE), 3) else NA)
  cmp$cell_ci <- data.frame(table = "cell_interval_own", column = c("lo", "hi"), n_mine = nrow(Cm), n_theirs = nrow(cc), n_both = sum(!is.na(m)), only_mine = NA_integer_, only_theirs = NA_integer_,
                            n_compared = length(b6), n_mismatch = c(sum(dlo[b6] > RC$tol, na.rm = TRUE), sum(dhi[b6] > RC$tol, na.rm = TRUE)),
                            max_abs_diff = c(if (length(b6)) max(dlo[b6], na.rm = TRUE) else NA_real_, if (length(b6)) max(dhi[b6], na.rm = TRUE) else NA_real_),
                            note = "informational: own bootstrap, six or more bases", stringsAsFactors = FALSE)
  rc_write(Cm, file.path(o$out, "recompute_cell.tsv"))
  Om <- rc_outcomes(Cm)
  Om$row_with_summary_ci <- {
    mm <- match(do.call(paste, c(Om[c("group_set", "arm", "rate_set", "status", "unit_set")], Om["form"], sep = "\r")), do.call(paste, c(S$outcome[c("group_set", "arm", "rate_set", "status", "unit_set")], S$outcome["form"], sep = "\r")))
    mapply(rc_row, Om$median, S$outcome$lo[mm], S$outcome$hi[mm], Om$n_base, Om$n_units)
  }
  cmp$outcome <- rc_compare("outcome", Om, S$outcome, c("group_set", "arm", "rate_set", "status", "unit_set", "form"), c("n_base", "n_units", "median", if (o$boot != "none") "row", "role"), exact = c("n_base", "n_units", "row", "role"), outdir = o$out, by = "form",
                          notes = if (o$boot == "none") "boot none: the row is compared only with the summary interval (outcome_row_from_summary_ci)" else "")
  cmp$outcome_rowsci <- rc_compare("outcome_row_from_summary_ci", data.frame(Om[c("group_set", "arm", "rate_set", "status", "unit_set", "form")], row = Om$row_with_summary_ci), S$outcome,
                                   c("group_set", "arm", "rate_set", "status", "unit_set", "form"), "row", exact = "row", outdir = o$out, notes = "my median and counts with the summary's own interval")
  rc_write(Om, file.path(o$out, "recompute_outcome.tsv"))
  mr <- Om[Om$role == "main", , drop = FALSE]
  rc_log("MAIN READING (cell ", paste(RC$main_cell, collapse = "|"), ", primary, all units, raw ratio): n_base ", mr$n_base, ", n_units ", mr$n_units, ", median ", format(mr$median, digits = 15),
         ", own interval [", format(mr$lo, digits = 15), ", ", format(mr$hi, digits = 15), "], outcome row ", mr$row, " (row from the summary's interval: ", mr$row_with_summary_ci, ")")
  mt <- S$outcome[S$outcome$group_set == RC$main_cell[["group_set"]] & S$outcome$arm == RC$main_cell[["arm"]] & S$outcome$rate_set == RC$main_cell[["rate_set"]] &
                    S$outcome$status == "primary" & S$outcome$unit_set == "all" & S$outcome$form == "raw", , drop = FALSE]
  rc_log("  summary: median ", format(mt$median, digits = 15), ", interval [", format(mt$lo, digits = 15), ", ", format(mt$hi, digits = 15), "], row ", mt$row)
  }, error = function(e) rc_log("STAGE FAILED (", '(3) cel', "): ", conditionMessage(e)))
  # ---- (4) M6
  tryCatch({
  M6m <- rc_m6_table(U)
  cmp$m6 <- rc_compare("m6", M6m, S$m6, c("group_set", "arm", "rate_set", "status", "case", "predictor", "form"),
                       c("n", "n_base", "mean_err", "median_err", "rmse", "share_low", "share_high", "median_ratio", "rmse_base_median"), exact = c("n", "n_base"), outdir = o$out)
  if (!is.null(M6m)) { cmp$m6_ci <- rc_compare("m6_interval_own", M6m, S$m6, c("group_set", "arm", "rate_set", "status", "case", "predictor", "form"), c("lo", "hi"), tol = 0.05 * 1e0,
                                                notes = "informational: own seed 1, tolerance here is 0.05 in absolute value, not 1e-9"); rc_write(M6m, file.path(o$out, "recompute_m6.tsv")) }
  }, error = function(e) rc_log("STAGE FAILED (", '(4) M6', "): ", conditionMessage(e)))
  # ---- (5) M7
  tryCatch({
  if (!is.null(LT)) {
    M7m <- rc_m7_table(LT)
    cmp$m7 <- rc_compare("m7", M7m, S$m7, c("group_set", "arm", "rate_set", "status", "class"), c("n", "share_low_A0", "share_low_A1", "share_low_A0n", "share_low_A1n"), exact = "n", outdir = o$out, by = "class")
    rc_write(M7m, file.path(o$out, "recompute_m7.tsv"))
  } else {
    rc_log("M7: no l2d_later table in the group folders; M7 is NOT recomputed (the per-unit table holds no row of M7)")
    cmp$m7 <- rc_compare("m7", NULL, S$m7, character(0), character(0), notes = "no row-level M7 table")
  }
  }, error = function(e) rc_log("STAGE FAILED (", '(5) M7', "): ", conditionMessage(e)))
  # ---- (6) counts that are functions of the unit table
  tryCatch({
  Cn <- rc_counts(U)
  cmp$counts <- rc_compare("counts", Cn, S$counts[S$counts$item %in% Cn$item, , drop = FALSE], c("group", "rate_id", "arm", "item"), "value", exact = "value", outdir = o$out, notes = "items that are functions of the unit table only")
  # Ver4 item 4: data sets with units against kept data sets, and why they differ (from the tables read)
  kept <- S$counts[S$counts$item == "kept", c("group", "rate_id", "value"), drop = FALSE]
  du <- unique(U[c("group", "rate_id", "dataset_id")]); nds <- as.data.frame(table(group = du$group, rate_id = du$rate_id), stringsAsFactors = FALSE)
  cov <- merge(kept, nds, by = c("group", "rate_id"), all = TRUE); names(cov)[3:4] <- c("kept_in_counts", "datasets_with_units"); cov[is.na(cov)] <- 0
  cov$kept_without_units <- cov$kept_in_counts - cov$datasets_with_units
  drs <- S$counts[grepl("^dropped_", S$counts$item), , drop = FALSE]; drs <- tapply(drs$value, drs$item, sum)
  trs <- S$counts[grepl("^triples_", S$counts$item), , drop = FALSE]; trs <- tapply(trs$value, trs$item, sum)
  mjs <- S$counts[grepl("^major_check_|^m6_", S$counts$item), , drop = FALSE]
  rc_write(cov, file.path(o$out, "dataset_coverage.tsv"))
  rc_log("DATA SETS: with units (unit table) ", length(unique(U$dataset_id)), "; kept (summary counts, item kept) ", sum(kept$value), "; kept without any unit row ", sum(cov$kept_without_units),
         "; summary dropped_* (planned minus kept): ", paste(names(drs), drs, sep = "=", collapse = " "), "; summary triples_* dropped: ", paste(names(trs), trs, sep = "=", collapse = " "))
  if (!is.null(PD)) { zero <- unique(PD$dataset_id[(PD$n_both + PD$n_gain_only + PD$n_loss_only + PD$n_none) == 0]); rc_log("  data sets in the per-data-set table with zero units: ", length(zero), "; not in the unit table: ", length(setdiff(unique(PD$dataset_id), unique(U$dataset_id)))) }
  rc_log("  a kept data set with no unit row has all 22 x n_major triples dropped (the triples_* items) or no major; see dataset_coverage.tsv per group and rate level")
  rc_log("count items in the summary not re-derived (they need the data-set table): ", paste(setdiff(unique(S$counts$item), unique(Cn$item)), collapse = ","))
  }, error = function(e) rc_log("STAGE FAILED (", '(6) cou', "): ", conditionMessage(e)))
  # ---- (7) checks of 8.3 that are functions of the unit table
  tryCatch({
  ukey <- function(x) paste(x$dataset_id, x$major, x$chrom, x$class_p, x$class_s, sep = "\r")
  ko <- ukey(U[U$arm == "oracle", , drop = FALSE]); kd <- ukey(U[U$arm == "default", , drop = FALSE]); kb <- ukey(U[U$arm == "both", , drop = FALSE])
  V1 <- rc_view(U, "primary"); e <- (U$err_A0 - U$err_A1s) - (U$err_A0n - U$err_A1n); ok <- is.finite(e)
  Cm83 <- data.frame(check = c("unit keys and classes of the arms oracle and default", "r1 data set (arm both) holds each unit key once", "every unit in M2 has a level with n_lev >= 5",
                               "no unit of class none is in M2 to M5", "(err_A0 - err_A1s) = (err_A0n - err_A1n)"),
                     n = c(length(ko) + length(kd), length(kb), sum(U$in_m2 %in% TRUE), nrow(U), sum(ok)),
                     n_bad = c(length(setdiff(ko, kd)) + length(setdiff(kd, ko)), sum(duplicated(kb)), sum((U$in_m2 %in% TRUE) & !(U$n_lev_p >= RC$min_side_level)),
                               sum(V1$cls == "none" & ((U$in_m2 %in% TRUE) | V1$m4$raw$e)), sum(abs(e[ok]) > 1e-12)), stringsAsFactors = FALSE)
  ch <- S$checks83; pat <- c("unit keys and classes of the arms", "an r1 data set", "every unit in M2 has a level", "no unit of class none", "err_A0 - err_A1s")
  cmp$checks83 <- do.call(rbind, lapply(seq_along(pat), function(i) { r <- ch[grepl(pat[i], ch$check, fixed = TRUE), , drop = FALSE]
    data.frame(table = "checks83", column = Cm83$check[i], n_mine = Cm83$n[i], n_theirs = if (nrow(r)) r$n[1L] else NA_real_, n_both = nrow(r), only_mine = NA_integer_, only_theirs = NA_integer_,
               n_compared = nrow(r), n_mismatch = if (nrow(r)) (Cm83$n[i] != r$n[1L]) + (Cm83$n_bad[i] != r$n_bad[1L]) else NA_integer_,
               max_abs_diff = NA_real_, note = paste0("mine n=", Cm83$n[i], " n_bad=", Cm83$n_bad[i], if (nrow(r)) paste0("; summary n=", r$n[1L], " n_bad=", r$n_bad[1L]) else "; no such row in the summary"), stringsAsFactors = FALSE) }))
  # the identity A0^2 = A1^2 + msU - 2 cross on the script's own base rows (stratum all)
  idn <- vapply(RC$forms, function(f) { b <- Bm[Bm$measure %in% paste0(c("A0", "A1", "msU", "cross"), "_", f), , drop = FALSE]
    k <- do.call(paste, c(b[c(K8, "base_id")], sep = "\r")); w <- stats::reshape(data.frame(k = k, w = sub("_.*$", "", b$measure), v = b$value), idvar = "k", timevar = "w", direction = "wide")
    sum(abs(w$v.A0^2 - (w$v.A1^2 + w$v.msU - 2 * w$v.cross)) > 1e-12, na.rm = TRUE) }, 1)
  rc_log("identity A0^2 = A1^2 + msU - 2 cross on my base rows, rows violating (raw, s, n): ", paste(idn, collapse = ", "))
  }, error = function(e) rc_log("STAGE FAILED (", '(7) che', "): ", conditionMessage(e)))
  # ---- summary of the comparison
  allc <- unique(unlist(lapply(cmp, names))); cmp <- lapply(cmp, function(d) { attr(d, "by") <- NULL; for (cn in setdiff(allc, names(d))) d[[cn]] <- NA; d[allc] })
  CS <- do.call(rbind, cmp); rownames(CS) <- NULL
  rc_write(CS, file.path(o$out, "recompute_compare_summary.tsv"))
  rc_log("")
  rc_log("COMPARISON SUMMARY (table, column: compared, mismatches, largest |diff|)")
  for (i in seq_len(nrow(CS))) rc_log(sprintf("  %-28s %-34s compared %8s mismatch %8s maxdiff %s%s", CS$table[i], substr(CS$column[i], 1, 34), CS$n_compared[i], CS$n_mismatch[i],
                                              if (is.na(CS$max_abs_diff[i])) "NA" else format(CS$max_abs_diff[i], digits = 3), if (!is.na(CS$only_mine[i]) || !is.na(CS$only_theirs[i])) sprintf("  only_mine %s only_theirs %s", CS$only_mine[i], CS$only_theirs[i]) else ""))
  rc_log("total mismatches in tolerance-checked or exact columns (informational interval rows excluded): ",
         sum(CS$n_mismatch[!(CS$table %in% c("cell_interval_own", "m6_interval_own", "outcome_row_from_summary_ci"))], na.rm = TRUE))
  invisible(CS)
}

if (!interactive() && !nzchar(Sys.getenv("RC_NO_MAIN", unset = "")) && length(grep("^--file=.*kn_l2d_recompute", commandArgs()))) rc_main(commandArgs(trailingOnly = TRUE))
