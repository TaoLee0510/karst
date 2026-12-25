# kn_l2d_cpl_report_u4.R | line L2d, step C.16a: readings 4 and 5 of the curve without the dropped levels.
#
# The mode check of U4 was missed at U4a -0.5, U4a +0.25 and U4b -0.25. The readings of U4's split are dropped
# there, and R (which needs both settings) at these three levels. The stored tables l2d_cpl_curve_u4_words.tsv
# and l2d_cpl_curve_R.tsv hold all levels. This script
#   1. makes the stored numbers again with all levels at or below 0 (test of the code);
#   2. makes them with the levels that remain: U4a over str, -0.25, 0; U4b over str, -0.5, 0; R at str and 0.
# Rules: PLAN_L2d_AMENDMENT_3_r3.md 8.6 items 4 and 5, and 6.4 (R). Seeds: SHA-256 of "karst_next|<key>",
# first 8 hex digits, Mersenne-Twister, Inversion, Rejection; one sample.int(n, n * 10000); type-7 quantiles;
# with exactly 5 bases the interval is the smallest and the largest value. New readings: key + "|kept".
# Reads: tables/l2d_cpl_fits.tsv, tables/l2d_cpl_curve_u4_words.tsv, tables/l2d_cpl_share.tsv, prefit/prefit_axis.tsv.
# Run from the study folder: KN_STUDY=$PWD Rscript R/kn_l2d_cpl_report_u4.R

source("R/kn_split_guard.R"); kn_split_guard_start()
ROOT <- "results_hpc/l2d/l2d_cpl_20261220"
rd <- function(f) {
  d <- read.delim(file.path(ROOT, f), stringsAsFactors = FALSE, check.names = FALSE)
  stopifnot(!"split" %in% names(d)); d
}
fits <- rd("tables/l2d_cpl_fits.tsv")
fits <- fits[fits$setting %in% c("U4a", "U4b") & fits$cond_group %in% c("cpl", "cpl-chr"), ]
stopifnot(all(fits$status == "ok"), !anyDuplicated(fits$fit_id))
ax <- rd("prefit/prefit_axis.tsv")
axis_of <- setNames(ax$axis, paste(ax$base_id, ax$level_id))

seed_of <- function(key) {
  v <- strtoi(substr(digest::digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE), 1, 7), 16L)
  w <- strtoi(substr(digest::digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE), 8, 8), 16L)
  as.integer((v * 16 + w) %% 2147483647)
}
boot <- function(x, key, B = 10000L) {
  n <- length(x)
  if (n < 5L) return(c(NA, NA))
  if (n == 5L) return(range(x))
  set.seed(seed_of(key), kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  m <- t(matrix(x[sample.int(n, n * B, replace = TRUE)], nrow = B)) # draws filled column by column: one column per base
  med <- if (requireNamespace("matrixStats", quietly = TRUE)) matrixStats::colMedians(m) else apply(m, 2, median)
  unname(quantile(med, c(0.025, 0.975), type = 7))
}
slope <- function(x, y) sum((x - mean(x)) * (y - mean(y))) / sum((x - mean(x))^2)

# per base and level: the statistic of a reading; NA where a base has too few fits at the level
base_level <- function(d, reading, min_n) {
  k <- if (reading == "displacement") d$flag == "one" else d$flag %in% c("upper", "lower")
  d <- d[k, ]
  v <- if (reading == "displacement") d$displacement else as.numeric(d$flag == "upper")
  g <- paste(d$base_id, d$level_id)
  if (!length(v)) return(data.frame(base_id = character(), level_id = character(), value = numeric()))
  s <- tapply(v, g, if (reading == "displacement") median else mean); n <- tapply(v, g, length)
  s <- s[n >= min_n]; p <- do.call(rbind, strsplit(names(s), " ", fixed = TRUE))
  if (!length(s)) return(data.frame(base_id = character(), level_id = character(), value = numeric()))
  data.frame(base_id = p[, 1], level_id = p[, 2], value = as.numeric(s))
}
MIN_N <- 3L
WORDS <- list(displacement = c("follows", "goes the other way"),
              branch = c("the branch follows", "goes the other way"))
reading4 <- function(setting, arm, cond, reading, levels, suffix = "") {
  d <- fits[fits$setting == setting & fits$arm == arm & fits$cond_group == cond & fits$level_id %in% levels, ]
  b <- base_level(d, reading, MIN_N)
  sl <- vapply(split(b, b$base_id), function(z) if (nrow(z) >= 3L)
    slope(axis_of[paste(z$base_id, z$level_id)], z$value) else NA_real_, 0)
  sl <- sl[!is.na(sl)]
  key <- paste0("d1|table|l2d_cpl|slope|", setting, "|", reading, "|", arm, "|", cond, suffix)
  ci <- boot(sl, key)
  w <- if (length(sl) < 5L) "too little to tell" else if (ci[2] < 0) WORDS[[reading]][1] else
    if (ci[1] > 0) WORDS[[reading]][2] else "no trend shown"
  data.frame(setting, arm, condition = cond, reading, levels = paste(levels, collapse = ","),
             n_base = length(sl), median_slope = if (length(sl) < 5L) NA else median(sl), lo = ci[1], hi = ci[2],
             word = w, key, seed = if (length(sl)) seed_of(key) else NA)
}
grid <- expand.grid(reading = c("displacement", "branch"), setting = c("U4a", "U4b"),
                    cell = c("oracle cpl", "default cpl", "oracle cpl-chr"), stringsAsFactors = FALSE)
run <- function(levels_of, suffix) do.call(rbind, lapply(seq_len(nrow(grid)), function(i) {
  ce <- strsplit(grid$cell[i], " ")[[1]]
  reading4(grid$setting[i], ce[1], ce[2], grid$reading[i], levels_of(grid$setting[i]), suffix)
}))

# --- reading 5: R per level (saddle fits left out: the stored main reading; and kept, beside)
R_of <- function(level, arm = "oracle", cond = "cpl", saddle = c("out", "in")) {
  saddle <- match.arg(saddle)
  col <- if (saddle == "out") "pi_ref" else "pi_ref_in"
  d <- fits[fits$level_id == level & fits$arm == arm & fits$cond_group == cond & !is.na(fits[[col]]), ]
  a <- d[d$setting == "U4a", ]; b <- d[d$setting == "U4b", ]
  b <- b[match(a$dataset_id, b$dataset_id), ]; k <- !is.na(b$dataset_id); a <- a[k, ]; b <- b[k, ]
  g <- a$share - b$share; g0 <- a[[col]] - b[[col]]
  n <- tapply(g, a$base_id, length)
  r <- tapply(g, a$base_id, sum) / tapply(g0, a$base_id, sum)
  r <- r[n >= 3 & tapply(g0, a$base_id, mean) >= 0.1]
  c(R = median(r), n_base = length(r), datasets = nrow(a))
}

# ---------------------------------------------------------------- 1. the test: all levels at or below 0
all_lv <- c("str", "m0p50", "m0p25", "p0p00")
tst <- run(function(s) all_lv, "")
st <- rd("tables/l2d_cpl_curve_u4_words.tsv")
i <- match(tst$key, st$key); stopifnot(!anyNA(i)); st <- st[i, ]
dif <- function(a, b) { stopifnot(identical(is.na(a), is.na(b))); max(c(0, abs(a - b)), na.rm = TRUE) }
cat(sprintf("test, reading 4, all levels: %d readings; bases equal %s; words equal %s; seeds equal %s; largest difference: median %.1e, lo %.1e, hi %.1e\n",
  nrow(tst), all(tst$n_base == st$n_base), all(tst$word == st$word), all(tst$seed == st$seed, na.rm = TRUE),
  dif(tst$median_slope, st$median_slope), dif(tst$lo, st$lo), dif(tst$hi, st$hi)))
print(tst[, c("setting", "arm", "condition", "reading", "n_base", "median_slope", "lo", "hi", "word")], row.names = FALSE, digits = 5)
sh <- rd("tables/l2d_cpl_share.tsv"); sh <- sh[sh$item == "R", ]
rr <- do.call(rbind, lapply(which(sh$stratum_set != "hng"), function(j) {
  lv <- sub("_chr$", "", sh$stratum_set[j]); cond <- if (grepl("_chr$", sh$stratum_set[j])) "cpl-chr" else "cpl"
  o <- R_of(lv, sh$arm[j], cond, sh$saddle[j]); data.frame(d = abs(o[["R"]] - sh$value[j]), n = o[["n_base"]] == sh$n_base[j])
}))
cat(sprintf("test, reading 5: R made again for %d cells; bases equal %s; largest difference of the median %.1e (intervals: read from the stored table)\n",
  nrow(rr), all(rr$n), max(rr$d)))

# ---------------------------------------------------------------- 2. the levels that remain
kept <- list(U4a = c("str", "m0p25", "p0p00"), U4b = c("str", "m0p50", "p0p00"))
k <- run(function(s) kept[[s]], "|kept")
cat("\nreading 4, the levels that remain (this report)\n")
print(k[, c("setting", "arm", "condition", "reading", "levels", "n_base", "median_slope", "lo", "hi", "word", "seed")], row.names = FALSE, digits = 5)
cat("\nkeys\n"); cat(k$key, sep = "\n")
cat("\nreading 5, R at the levels that remain (stored rows)\n")
R5 <- sh[sh$stratum_set %in% c("str", "p0p00") & sh$arm == "oracle", c("stratum_set", "saddle", "value", "lo", "hi", "n_base")]
print(R5, row.names = FALSE, digits = 4)
ro <- R5[R5$saddle == "out", ]
for (s in c("U4a", "U4b")) {
  w <- k$word[k$setting == s & k$arm == "oracle" & k$condition == "cpl"]
  cat(sprintf("%s: words of reading 4: %s | R wholly below 1 at str and 0: %s | the summary sentence's conditions hold on these levels: %s\n",
    s, paste(w, collapse = "; "), all(ro$hi < 1), any(w %in% c("follows", "the branch follows")) && all(ro$hi < 1)))
}
