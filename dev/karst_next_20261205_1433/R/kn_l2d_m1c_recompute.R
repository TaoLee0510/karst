# L2D_M1.16x: independent re-computation of the M1 core scoring from the score_core tables.
# Written from design/D2d_RATE_M1_r2.md (7, 8, 9) and design/D2d_RATE_M1_core_decisions.md only.
# Run on the Mac, one R process, after taking results_local/l2d_mac_r_lock.
# Usage: Rscript R/kn_l2d_m1c_recompute.R   (from the study root)

t_start <- Sys.time()
source("R/kn_split_guard.R"); kn_split_guard_start()
IN  <- "results_hpc/l2d/l2d_m1c_20261219/score_core/"
OUT <- "results_local/l2d_m1c_recompute/"
rd <- function(n) read.delim(paste0(IN, n, "_core.tsv"), stringsAsFactors = FALSE, check.names = FALSE,
                             na.strings = c("NA", ""))
LOG <- character()
say <- function(...) { s <- paste0(...); LOG <<- c(LOG, s); cat(s, "\n", sep = "") }
TOL <- 1e-10
SUMMARY <- list()

# compare two tables on keys; numeric columns by abs diff, others by equality
cmp <- function(name, mine, theirs, keys, cols = NULL) {
  kk <- function(x) do.call(paste, c(x[keys], sep = "\r"))
  mine$.k <- kk(mine); theirs$.k <- kk(theirs)
  say("-- ", name, ": mine ", nrow(mine), " rows, scorer ", nrow(theirs), " rows; keys only in mine ",
      sum(!mine$.k %in% theirs$.k), ", only in scorer ", sum(!theirs$.k %in% mine$.k),
      ", duplicate keys mine/scorer ", sum(duplicated(mine$.k)), "/", sum(duplicated(theirs$.k)))
  if (is.null(cols)) cols <- setdiff(intersect(names(mine), names(theirs)), c(keys, ".k"))
  m <- merge(mine, theirs, by = ".k", suffixes = c(".m", ".t"))
  res <- NULL
  for (cn in cols) {
    a <- m[[paste0(cn, ".m")]]; b <- m[[paste0(cn, ".t")]]
    if (is.numeric(a) && is.numeric(b)) {
      bothna <- is.na(a) & is.na(b); oneNA <- xor(is.na(a), is.na(b))
      dd <- abs(a - b); mx <- if (all(is.na(dd))) 0 else max(dd, na.rm = TRUE)
      nbad <- sum(dd > TOL, na.rm = TRUE) + sum(oneNA)
      say("   ", cn, ": compared ", nrow(m), ", equal(<=1e-10) ", nrow(m) - nbad, ", largest abs diff ", format(mx, digits = 4),
          if (sum(oneNA) > 0) paste0(", NA mismatches ", sum(oneNA)) else "")
      res <- rbind(res, data.frame(table = name, col = cn, n = nrow(m), n_bad = nbad, max_diff = mx))
    } else {
      a <- as.character(a); b <- as.character(b)
      nbad <- sum(xor(is.na(a), is.na(b))) + sum(a != b, na.rm = TRUE)
      say("   ", cn, " (text): compared ", nrow(m), ", equal ", nrow(m) - nbad, ", differing ", nbad)
      res <- rbind(res, data.frame(table = name, col = cn, n = nrow(m), n_bad = nbad, max_diff = NA))
    }
  }
  nk <- sum(!mine$.k %in% theirs$.k) + sum(!theirs$.k %in% mine$.k)
  res <- rbind(res, data.frame(table = name, col = "(key sets)", n = nrow(m), n_bad = nk, max_diff = NA))
  SUMMARY[[name]] <<- res
  invisible(m)
}

mkcell <- function(d) paste(d$true_rule, d$rate_id, d$generator, d$condition_id, sep = "|")

# ------------------------------------------------------------------ inputs
fs  <- rd("fit_status");   fs$cell <- mkcell(fs)
fr  <- rd("fit_readouts"); fr$cell <- mkcell(fr)
lv  <- rd("level_by_fit"); lv$cell <- mkcell(lv)
pt  <- rd("pair_tables_by_data_set")
fu  <- rd("forecast_units")
op  <- rd("outcome_rows")
sbT <- rd("per_base_seed_sb")
bsT <- rd("bootstrap_settings")
mf  <- rd("majors_founder_distance")
for (n in c("fit_status","fit_readouts","level_by_fit","pair_tables_by_data_set","forecast_units","outcome_rows",
            "per_base_seed_sb","bootstrap_settings","majors_founder_distance"))
  if ("split" %in% names(rd(n))) stop("split column in ", n)
say("L2D_M1.16x run ", format(t_start), "; tables read: fit_status ", nrow(fs), ", fit_readouts ", nrow(fr),
    ", level_by_fit ", nrow(lv), ", pair_tables ", nrow(pt), ", forecast_units ", nrow(fu), ", outcome_rows ", nrow(op))

# ------------------------------------------------------------------ exact interval rank
# r = largest rank with P(B <= r-1) <= 576/32768, B ~ Binomial(n, 1/2); exact integer arithmetic
# (choose() of n <= 30 is an exact double; products stay below 2^53)
exact_rank <- function(n) {
  if (n < 2) return(NA_integer_)
  r <- 0L
  repeat {
    nxt <- r + 1L
    s <- sum(choose(n, 0:(nxt - 1L)))                 # sum_{j<=nxt-1} C(n,j)
    if (s * 32768 <= 576 * 2^n) r <- nxt else break   # s / 2^n <= 576/32768 without division
  }
  r
}
RANKS <- data.frame(n = 10:15, r = sapply(10:15, exact_rank))
note7 <- data.frame(n = 10:15, r = c(2, 2, 2, 3, 3, 4))
say("rank rule for n = 10..15: ", paste(RANKS$n, RANKS$r, sep = ":", collapse = " "),
    "; equals the table of item 7 of the decisions: ", identical(as.numeric(RANKS$r), note7$r))
say("coverage 1 - 2 P(B <= r-1), n=15: ", format(1 - 2 * 576 / 32768, digits = 7))

word_of <- function(M, lo, hi, m) {
  if (is.na(M) || is.na(lo) || is.na(hi)) return(NA_character_)
  if (M > m && lo > 0) "UP" else if (M < -m && hi < 0) "DOWN" else if (lo >= -m && hi <= m) "NONE" else "UNCLEAR"
}

# ------------------------------------------------------------------ per-base-seed values
# every outcome row of the scorer names (cell, pair, statistic); I rebuild s_b for each from the tables
split_pair <- function(p) strsplit(p, " vs ", fixed = TRUE)[[1]]
ls_pair <- function(p) {     # "LS(a,b) - LS(c,d)" -> list(c(a,b), c(c,d))
  m <- regmatches(p, gregexpr("LS\\(([a-z0-9]+),([a-z0-9]+)\\)", p))[[1]]
  lapply(m, function(z) strsplit(sub("^LS\\((.*)\\)$", "\\1", z), ",")[[1]])
}
# data-set level frame of fits (ok, truth valid) for Q2-scale
fsok <- fs[fs$status == "ok", ]
fr_key <- paste(fr$dataset_id, fr$fit_rule)
fr$truth_valid <- fs$truth_valid[match(fr_key, paste(fs$dataset_id, fs$fit_rule))]

stat_levels <- unique(op[, c("cell", "pair", "statistic")])
SB <- list()   # my s_b rows
for (i in seq_len(nrow(stat_levels))) {
  cl <- stat_levels$cell[i]; pr <- stat_levels$pair[i]; st <- stat_levels$statistic[i]
  rows <- NULL
  if (st %in% c("Q1-move", "Q2-curv", "Q2-dos", "Q2-share")) {
    p <- pt[pt$cell == cl & pt$pair == pr, ]
    if (nrow(p)) {
      if (st %in% c("Q1-move", "Q2-share")) {
        a <- tapply(p$A1, p$base_seed, mean); n <- tapply(p$A1, p$base_seed, length)
        rows <- data.frame(statistic = if (st == "Q2-share") "Q2-share:A1" else st, base_seed = as.integer(names(a)), s_b = as.numeric(a), n_units = as.integer(n))
      }
      if (st == "Q2-curv" || st == "Q2-share") {
        a <- tapply(p$Aq, p$base_seed, mean); n <- tapply(p$Aq, p$base_seed, length)
        rows <- rbind(rows, data.frame(statistic = if (st == "Q2-share") "Q2-share:Aq" else st, base_seed = as.integer(names(a)), s_b = as.numeric(a), n_units = as.integer(n)))
      }
      if (st == "Q2-dos") {
        a <- tapply(p$dos_net, p$base_seed, mean); n <- tapply(p$dos_net, p$base_seed, length)
        rows <- data.frame(statistic = st, base_seed = as.integer(names(a)), s_b = as.numeric(a), n_units = as.integer(n))
      }
    }
  } else if (st == "Q1-depth") {   # depth 3 minus depth 1, paired within interval, within base seed
    p <- pt[pt$cell == cl & pt$pair == pr, ]
    out <- NULL
    for (b in sort(unique(p$base_seed))) {
      q <- p[p$base_seed == b, ]
      dif <- sapply(1:3, function(iv) {
        h <- q$A1[q$interval == iv & q$depth == 3]; l <- q$A1[q$interval == iv & q$depth == 1]
        if (length(h) && length(l)) mean(h) - mean(l) else NA_real_ })
      if (any(!is.na(dif))) out <- rbind(out, data.frame(statistic = st, base_seed = b, s_b = mean(dif, na.rm = TRUE), n_units = sum(!is.na(dif))))
    }
    rows <- out
  } else if (grepl("^Q2-scale", st)) {
    col <- if (grepl("curvature", st)) "scale_curvature" else "scale_residual"
    ab <- split_pair(pr); tr <- strsplit(cl, "|", fixed = TRUE)[[1]][1]
    f <- fr[fr$cell == cl & !is.na(fr$truth_valid) & fr$truth_valid, ]
    A <- f[f$fit_rule == ab[1], c("dataset_id", "base_seed", col)]; B <- f[f$fit_rule == ab[2], c("dataset_id", col)]
    m <- merge(A, B, by = "dataset_id", suffixes = c(".A", ".B"))
    m$d <- log(m[[paste0(col, ".A")]]) - log(m[[paste0(col, ".B")]])
    a <- tapply(m$d, m$base_seed, mean); n <- tapply(m$d, m$base_seed, length)
    rows <- data.frame(statistic = st, base_seed = as.integer(names(a)), s_b = as.numeric(a), n_units = as.integer(n))
  } else {   # Q3-gain, Q3-cancel, Q4-cost : LS differences of forecast units
    lp <- ls_pair(pr); f <- fu[fu$cell == cl & fu$kind %in% c("own", "crossing"), ]
    getls <- function(z) { g <- f[f$fit_rule == z[1] & f$engine_rule == z[2], ]; setNames(g$ls, paste(g$dataset_id, g$horizon)) }
    x <- getls(lp[[1]]); y <- getls(lp[[2]]); k <- intersect(names(x), names(y))
    dd <- x[k] - y[k]
    ds <- sub(" [0-9]+$", "", k); bs <- as.integer(sub("^.*__S([0-9]+)__.*$", "\\1", ds))
    a <- tapply(dd, bs, mean); n <- tapply(dd, bs, length)
    rows <- data.frame(statistic = st, base_seed = as.integer(names(a)), s_b = as.numeric(a), n_units = as.integer(n))
  }
  if (!is.null(rows) && nrow(rows)) { rows$cell <- cl; rows$pair <- pr; rows$outcome_stat <- st; SB[[length(SB) + 1]] <- rows }
}
SBm <- do.call(rbind, SB)
cmp("per_base_seed_sb", SBm, sbT, c("cell", "pair", "statistic", "base_seed"), c("s_b", "n_units"))

# ------------------------------------------------------------------ cell medians, intervals, words
MARG <- function(st) if (st %in% c("Q1-move", "Q1-depth", "Q2-curv", "Q2-dos")) 0.001 else if (grepl("^Q2-scale", st)) 0.10 else 0.01
mk <- op[, c("cell", "pair", "statistic")]
mk$gen <- sapply(strsplit(mk$cell, "|", fixed = TRUE), `[`, 3)
mk$tr  <- sapply(strsplit(mk$cell, "|", fixed = TRUE), `[`, 1)
# note 7.2: Q1 and Q2 (curv, dos, share) are read where A is the true rule, or W-len on the W-uni truth (pair "A vs W-uni")
primary <- function(tr, pr, st) {
  if (!st %in% c("Q1-move", "Q1-depth", "Q2-curv", "Q2-dos", "Q2-share")) return(TRUE)
  (pr == "wlen vs wuni" && tr %in% c("wuni", "wlen")) || (pr == "wlin3 vs wuni" && tr == "wlin3")
}
mine <- list()
for (i in seq_len(nrow(mk))) {
  cl <- mk$cell[i]; pr <- mk$pair[i]; st <- mk$statistic[i]
  if (st == "Q2-share") { mine[[i]] <- data.frame(cell = cl, pair = pr, statistic = st, n_base = NA, median = NA, lo = NA, hi = NA, word = NA); next }
  s <- SBm[SBm$cell == cl & SBm$pair == pr & SBm$statistic == st, ]
  n <- nrow(s); v <- sort(s$s_b); M <- if (n) median(s$s_b) else NA
  lo <- hi <- NA; w <- NA_character_
  if (n >= 10 && n <= 15 && mk$gen[i] != "abm_alfak" && primary(mk$tr[i], pr, st)) {
    r <- RANKS$r[RANKS$n == n]; lo <- v[r]; hi <- v[n + 1 - r]; w <- word_of(M, lo, hi, MARG(st))
  }
  mine[[i]] <- data.frame(cell = cl, pair = pr, statistic = st, n_base = n, median = M, lo = lo, hi = hi, word = w)
}
mine <- do.call(rbind, mine)

# Q2-share point value, and my own bootstrap (seed key not reproduced: different RNG stream, reported as such)
set.seed(20261220)
shr <- NULL
for (i in which(mine$statistic == "Q2-share")) {
  cl <- mine$cell[i]; pr <- mine$pair[i]
  a1 <- SBm[SBm$cell == cl & SBm$pair == pr & SBm$statistic == "Q2-share:A1", ]
  aq <- SBm[SBm$cell == cl & SBm$pair == pr & SBm$statistic == "Q2-share:Aq", ]
  if (!nrow(a1)) next
  if (mk$gen[i] == "abm_alfak" || !primary(mk$tr[i], pr, "Q2-share")) next
  k <- intersect(a1$base_seed, aq$base_seed); x <- a1$s_b[match(k, a1$base_seed)]; y <- aq$s_b[match(k, aq$base_seed)]
  mine$n_base[i] <- length(k); mine$median[i] <- median(y) / median(x)
  q1 <- mine$word[mine$cell == cl & mine$pair == pr & mine$statistic == "Q1-move"]
  if (mk$gen[i] == "abm_alfak" || !primary(mk$tr[i], pr, "Q2-share")) next
  if (!(q1 %in% c("UP", "DOWN"))) next
  if (length(k) < 10) next
  R <- replicate(10000, { j <- sample.int(length(k), replace = TRUE); median(y[j]) / median(x[j]) })
  ci <- quantile(R, c(0.025, 0.975), names = FALSE, na.rm = TRUE)
  mine$lo[i] <- ci[1]; mine$hi[i] <- ci[2]
  mine$word[i] <- if (ci[1] > 0.5) "mostly in curvature" else if (ci[2] < 0.5) "mostly elsewhere (residuals, dosage)" else "too little to tell"
}
# Q1-move word for the cells where the scorer made the Q2-share bootstrap rows
# words of non-share rows come from word_of; for table-only rows (scorer) no word; I check the set of word-bearing rows below
theirs <- op[, c("cell", "pair", "statistic", "n_base", "median", "lo", "hi", "word", "row")]
theirs$word2 <- ifelse(theirs$statistic == "Q2-share" & !is.na(theirs$row) & theirs$row %in% c("mostly in curvature", "too little to tell", "mostly elsewhere (residuals, dosage)"), theirs$row, theirs$word)
tt <- theirs; tt$word <- tt$word2
m <- cmp("outcome_rows (exact rows)", mine[mine$statistic != "Q2-share", ], tt[tt$statistic != "Q2-share", c("cell", "pair", "statistic", "n_base", "median", "lo", "hi", "word")],
         c("cell", "pair", "statistic"), c("n_base", "median", "lo", "hi", "word"))
m2 <- cmp("outcome_rows (Q2-share: point ratio exact; interval by my own bootstrap, not reproducible)", mine[mine$statistic == "Q2-share", ], tt[tt$statistic == "Q2-share", c("cell", "pair", "statistic", "n_base", "median", "lo", "hi", "word")],
          c("cell", "pair", "statistic"), c("n_base", "median", "lo", "hi", "word"))

# word-bearing set: which rows carry a word in the scorer, and in mine
wb_t <- !is.na(tt$word); wb_m <- !is.na(mine$word)
say("rows with a word: scorer ", sum(wb_t), " (of 400), mine ", sum(wb_m), "; word-bearing sets identical: ", identical(wb_t, wb_m[match(paste(tt$cell, tt$pair, tt$statistic), paste(mine$cell, mine$pair, mine$statistic))]))
j <- match(paste(tt$cell, tt$pair, tt$statistic), paste(mine$cell, mine$pair, mine$statistic))
dw <- tt[(is.na(tt$word) != is.na(mine$word[j])) | (!is.na(tt$word) & !is.na(mine$word[j]) & tt$word != mine$word[j]), ]
say("rows whose word differs or is missing on one side: ", nrow(dw))
if (nrow(dw)) { print(cbind(dw[, c("cell", "pair", "statistic", "word")], mine_word = mine$word[match(paste(dw$cell, dw$pair, dw$statistic), paste(mine$cell, mine$pair, mine$statistic))])) }
# table-only rows: cells with an n not covered by the decisions
say("n_base of rows the decisions do not cover (n < 10 or abm_alfak): ",
    paste(names(table(mine$n_base[mine$gen == "abm_alfak" | (!is.na(mine$n_base) & mine$n_base < 10)], useNA = "a")), table(mine$n_base[mine$gen == "abm_alfak" | (!is.na(mine$n_base) & mine$n_base < 10)], useNA = "a"), sep = "x", collapse = "; "))
say("scorer holds for them: lo/hi NA ", all(is.na(theirs$lo[theirs$row == "table only (no outcome row)"])), ", word NA ", all(is.na(theirs$word[theirs$row == "table only (no outcome row)"])),
    ", median and n_base present (Q2-share without n_base/median where not read: ",
    sum(is.na(theirs$median[theirs$row == "table only (no outcome row)"])), " rows)")

# bootstrap settings table: rank and n per row
bs_exact <- bsT[bsT$status == "exact_order_statistic", ]
nb_m <- mine$n_base[match(paste(bs_exact$cell, bs_exact$pair, bs_exact$statistic), paste(mine$cell, mine$pair, mine$statistic))]
rk_m <- RANKS$r[match(nb_m, RANKS$n)]
say("bootstrap_settings exact rows ", nrow(bs_exact), ": exact_n equal to my n ", sum(bs_exact$exact_n == nb_m), ", exact_rank equal to my rank ", sum(bs_exact$exact_rank == rk_m),
    ", exact_coverage equal (1e-10) ", sum(abs(bs_exact$exact_coverage - (1 - 2 * sapply(seq_along(nb_m), function(z) sum(choose(nb_m[z], 0:(rk_m[z] - 1))) / 2^nb_m[z]))) < TOL),
    "; margin equal ", sum(abs(bs_exact$margin - sapply(bs_exact$statistic, MARG)) < TOL))

# near-bound list: any interval end within 0.005 of 0, +m, -m (word-bearing rows with lo/hi)
nb <- NULL
for (i in which(!is.na(mine$lo))) {
  mm <- MARG(mine$statistic[i]); if (mine$statistic[i] == "Q2-share") next
  for (e in c("lo", "hi")) for (bd in c(0, mm, -mm)) {
    dd <- abs(mine[[e]][i] - bd)
    if (dd < 0.005) nb <- rbind(nb, data.frame(cell = mine$cell[i], pair = mine$pair[i], statistic = mine$statistic[i], word = mine$word[i],
                                              end = e, value = mine[[e]][i], bound = bd, distance = dd, margin = mm))
  }
}
# also the median against +-m (the word's M condition), for completeness
nbM <- NULL
for (i in which(!is.na(mine$word) & mine$statistic != "Q2-share")) {
  mm <- MARG(mine$statistic[i])
  for (bd in c(mm, -mm)) if (abs(mine$median[i] - bd) < 0.005) nbM <- rbind(nbM, data.frame(cell = mine$cell[i], pair = mine$pair[i], statistic = mine$statistic[i], word = mine$word[i], median = mine$median[i], bound = bd))
}
write.table(nb, paste0(OUT, "near_bound_interval_ends.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
say("near-bound interval ends (|end - bound| < 0.005, bounds 0, +m, -m): ", if (is.null(nb)) 0 else nrow(nb))
if (!is.null(nb)) {
  nb$value <- signif(nb$value, 4); nb$distance <- signif(nb$distance, 3)
  options(width = 250); print(nb)
}
say("medians within 0.005 of +-m (word-bearing rows, for the M condition): ", if (is.null(nbM)) 0 else nrow(nbM))
if (!is.null(nbM)) print(nbM)
# Q2-share: bootstrap-end distance to 0.5
sh <- mine[mine$statistic == "Q2-share" & !is.na(mine$lo), ]
thS <- theirs[theirs$statistic == "Q2-share", ]; ix <- match(paste(sh$cell, sh$pair), paste(thS$cell, thS$pair))
sh$scorer_lo <- thS$lo[ix]; sh$scorer_hi <- thS$hi[ix]; sh$scorer_word <- thS$word2[ix]
say("Q2-share rows with a bootstrap word: ", nrow(sh), "; ends within 0.02 of 0.5 (scorer or mine): ",
    sum(abs(sh$scorer_lo - 0.5) < 0.02 | abs(sh$scorer_hi - 0.5) < 0.02 | abs(sh$lo - 0.5) < 0.02 | abs(sh$hi - 0.5) < 0.02, na.rm = TRUE),
    "; words equal ", sum(sh$word == sh$scorer_word), " of ", nrow(sh), "; largest |my end - scorer end| ", format(max(abs(sh$lo - sh$scorer_lo), abs(sh$hi - sh$scorer_hi), na.rm = TRUE), digits = 3))
print(sh[, c("cell", "pair", "median", "lo", "hi", "scorer_lo", "scorer_hi", "word", "scorer_word")])

# words side by side
cmpw <- data.frame(cell = tt$cell, pair = tt$pair, statistic = tt$statistic, scorer_word = tt$word, my_word = mine$word[j])
write.table(cmpw, paste0(OUT, "words_side_by_side.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "")
say("words side by side written (400 rows); word tally scorer: ", paste(names(table(cmpw$scorer_word)), table(cmpw$scorer_word), sep = "=", collapse = " "),
    "; mine: ", paste(names(table(cmpw$my_word)), table(cmpw$my_word), sep = "=", collapse = " "))

# fail row and counts row
cells <- unique(fs$cell)
fail_rows <- NULL
for (i in seq_len(nrow(mk))) {
  cl <- mk$cell[i]; pr <- mk$pair[i]; st <- mk$statistic[i]
  rules <- if (grepl("^LS", pr)) unique(sapply(ls_pair(pr), `[`, 1)) else split_pair(pr)
  if (length(rules) < 2) rules <- c(rules, strsplit(cl, "|", fixed = TRUE)[[1]][1])
  f <- fs[fs$cell == cl, ]
  w <- reshape(f[f$fit_rule %in% rules[1:2], c("dataset_id", "fit_rule", "status")], idvar = "dataset_id", timevar = "fit_rule", direction = "wide")
  sa <- w[[paste0("status.", rules[1])]]; sb2 <- w[[paste0("status.", rules[2])]]
  s1 <- mean(sa == "error" & sb2 == "ok"); s2 <- mean(sb2 == "error" & sa == "ok")
  fail_rows <- rbind(fail_rows, data.frame(cell = cl, pair = pr, statistic = st, share_a_fails = s1, share_b_fails = s2, n_ds = nrow(w)))
}
fmx <- max(c(fail_rows$share_a_fails, fail_rows$share_b_fails))
say("fail row: largest share of a cell's data sets where one fit of the pair ended in error and the other succeeded: ", format(fmx, digits = 4),
    " (threshold 0.05); rows above it: ", sum(fail_rows$share_a_fails > 0.05 | fail_rows$share_b_fails > 0.05), "; scorer rows with row == fail: ", sum(op$row == "fail", na.rm = TRUE))
nfloor <- mine[!is.na(mine$n_base) & mine$gen != "abm_alfak" & mine$n_base < 10, ]
say("counts row (< 10 base seeds, not abm_alfak): rows ", nrow(nfloor), "; scorer rows with row containing counts: ", sum(grepl("counts", op$row)))

# ------------------------------------------------------------------ fit reasons, totals
ok_nomap <- fs$status == "ok" & fs$no_map; ok_map <- fs$status == "ok" & !fs$no_map; er <- fs$status == "error"
say("fits ", nrow(fs), "; used ", sum(ok_map), "; used without a map ", sum(ok_nomap), "; skipped (fit not ok) ", sum(er), "; scorer level_counts: ",
    paste(paste(rd("level_counts")$reason, rd("level_counts")$n), collapse = "; "))
say("forecast units (evaluable + not ok), from unit_reasons sum: ", sum(rd("unit_reasons")$n), "; forecast_units rows without kind no_change: ", sum(fu$kind != "no_change"),
    " (evaluable: ", sum(fu$kind != "no_change"), ")  + not-ok in unit_reasons: ", sum(rd("unit_reasons")$n[!grepl("^evaluable", rd("unit_reasons")$reason)]),
    " = ", sum(fu$kind != "no_change") + sum(rd("unit_reasons")$n[!grepl("^evaluable", rd("unit_reasons")$reason)]))
say("outcome rows ", nrow(op))

# unit_reasons evaluable counts from forecast_units
ur <- rd("unit_reasons"); ev <- aggregate(ls ~ true_rule + method, fu[fu$kind != "no_change", ], length)
ur_e <- ur[ur$reason == "evaluable", ]; ur_e$k <- paste(ur_e$true_rule, ur_e$method); ev$k <- paste(ev$true_rule, ev$method)
say("unit_reasons evaluable vs forecast_units rows by true rule x method: equal ", sum(ur_e$n[match(ev$k, ur_e$k)] == ev$ls, na.rm = TRUE), " of ", nrow(ev))

# pair_counts
pc <- rd("pair_counts"); pcm <- NULL
for (i in seq_len(nrow(unique(pc[, c("cell", "pair")])))) {
  u <- unique(pc[, c("cell", "pair")])[i, ]; ab <- split_pair(u$pair)
  f <- fs[fs$cell == u$cell & fs$fit_rule %in% ab, ]
  w <- reshape(f[, c("dataset_id", "fit_rule", "status", "no_map")], idvar = "dataset_id", timevar = "fit_rule", direction = "wide")
  sA <- w[[paste0("status.", ab[1])]]; sB <- w[[paste0("status.", ab[2])]]; nA <- w[[paste0("no_map.", ab[1])]]; nB <- w[[paste0("no_map.", ab[2])]]
  skip <- sA != "ok" | sB != "ok"; nm <- !skip & (nA | nB)
  pcm <- rbind(pcm, data.frame(cell = u$cell, pair = u$pair, reason = c("skipped: a fit of the pair is not ok (error or no completed record)", "used", "used (a fit without a map; its read-outs are intact)"),
                               n = c(sum(skip), sum(!skip & !nm), sum(nm))))
}
pcm <- pcm[pcm$n > 0, ]
cmp("pair_counts", pcm, pc, c("cell", "pair", "reason"), "n")
# pair_tables rows = used + used-without-map
pcu <- aggregate(n ~ cell + pair, pc[grepl("^used", pc$reason), ], sum); ptn <- aggregate(A1 ~ cell + pair, pt, length)
cmp("pair_tables row counts vs used", data.frame(cell = ptn$cell, pair = ptn$pair, n = ptn$A1), pcu, c("cell", "pair"), "n")

# truth counts
tc <- rd("truth_counts")
tcm <- do.call(rbind, lapply(unique(fs$cell), function(cl) {
  f <- fs[fs$cell == cl, ]
  ev <- f[f$status == "ok" & f$truth_valid, ]
  w <- aggregate(fit_rule ~ dataset_id, f[f$status == "ok" & f$truth_valid, ], length)
  data.frame(cell = cl, measure = c("fits", "truth record found", "truth valid"), n_fits = nrow(f),
             n_fits_ok = c(sum(f$status == "ok"), sum(f$status == "ok" & f$truth_found), sum(f$status == "ok" & f$truth_valid)), n_data_sets = NA)
}))
tcs <- tc[tc$measure != "data sets evaluable (an ok fit and a valid truth)", ]
cmp("truth_counts (fits rows)", tcm, tcs, c("cell", "measure"), c("n_fits", "n_fits_ok"))
dsev <- do.call(rbind, lapply(unique(fs$cell), function(cl) { f <- fs[fs$cell == cl & fs$status == "ok" & fs$truth_valid, ]
  data.frame(cell = cl, measure = "data sets evaluable (an ok fit and a valid truth)", n_data_sets = length(unique(f$dataset_id))) }))
cmp("truth_counts (data sets evaluable)", dsev, tc[tc$measure == "data sets evaluable (an ok fit and a valid truth)", c("cell", "measure", "n_data_sets")], c("cell", "measure"), "n_data_sets")

# ------------------------------------------------------------------ comparison tables
c1 <- rd("table_c1"); c2 <- rd("table_c2"); c3 <- rd("table_c3"); c4 <- rd("table_c4"); c5 <- rd("table_c5")
fr2 <- merge(fr, lv[, c("dataset_id", "fit_rule", "rms", "rms_sym", "rms_anti")], by = c("dataset_id", "fit_rule"), all.x = TRUE)
own <- fu[fu$kind == "own", ]
c_stats <- function(g, byvars) {
  # g: fit_status rows of one group; computes C1 columns
  NULL
}
calc_c <- function(keys_fs, keys_fr, keys_fu) {
  NULL
}
mkC <- function(by) {   # by = character vector of grouping columns in fs (must exist in fs, fr2, own)
  gk <- function(d) do.call(paste, c(d[by], sep = "\r"))
  K <- unique(fs[by]); out <- list()
  # data sets with an ok fit under at least one other rule, per dataset
  for (z in seq_len(nrow(K))) {
    kk <- do.call(paste, c(K[z, , drop = FALSE], sep = "\r"))
    f <- fs[gk(fs) == kk, ]; r <- fr2[gk(fr2) == kk, ]; u <- own[gk(own) == kk, ]
    ok_ds <- f$dataset_id[f$status == "ok"]
    row <- data.frame(K[z, , drop = FALSE], attempted = nrow(f), ok = sum(f$status == "ok"), no_map = sum(f$no_map), error = sum(f$status == "error"),
                      missing = nrow(f) - sum(f$status == "ok") - sum(f$status == "error"))
    # share: data sets where this fit errored while another rule's fit of the same data set was ok, over the group's attempted
    oth <- fs[fs$cell == f$cell[1] & !(fs$fit_rule == f$fit_rule[1]), ]
    errds <- f$dataset_id[f$status == "error"]
    oth_ok <- unique(oth$dataset_id[oth$status == "ok"])
    row$share_error_where_other_ok <- sum(errds %in% oth_ok) / nrow(f)
    row$n_forecast_units <- nrow(u); row$ls_own_engine <- if (nrow(u)) mean(u$ls) else NA
    row$median_scale_dosage <- median(r$scale_dosage); row$median_scale_curvature <- median(r$scale_curvature)
    row$median_scale_residual <- median(r$scale_residual); row$median_intercept <- median(r$intercept)
    row$median_n_majors <- median(r$n_majors); row$median_founder_distance_median <- median(r$founder_distance_median)
    row$median_founder_distance_max <- median(r$founder_distance_max); row$max_founder_distance_max <- max(r$founder_distance_max)
    row$median_rms_step <- median(r$rms); row$median_rms_sym <- median(r$rms_sym); row$median_rms_anti <- median(r$rms_anti)
    out[[z]] <- row
  }
  do.call(rbind, out)
}
own$cell <- own$cell
C1m <- mkC(c("cell", "fit_rule"))
cmp("table_c1", C1m, c1, c("cell", "fit_rule"))
C2m <- mkC(c("design_id", "cell", "fit_rule"))
cmp("table_c2", C2m[, c("design_id", "cell", "fit_rule", "attempted", "ok", "no_map", "error", "missing", "share_error_where_other_ok", "n_forecast_units", "ls_own_engine")],
    c2, c("design_id", "cell", "fit_rule"))
# C3: fit x engine, by true rule x rate x generator x condition x kind (karst runs)
k3 <- fu[fu$kind %in% c("own", "crossing") & fu$true_rule != "wuni", ]   # note 8: non-uniform truths
c3m <- aggregate(ls ~ true_rule + rate_id + generator + condition_id + fit_rule + engine_rule + kind, k3, function(x) c(n = length(x), m = mean(x)))
c3m <- data.frame(c3m[, 1:7], n_units = c3m$ls[, "n"], ls_mean = c3m$ls[, "m"])
cmp("table_c3", c3m, c3, c("true_rule", "rate_id", "generator", "condition_id", "fit_rule", "engine_rule", "kind"), c("n_units", "ls_mean"))
# C4: references and no change
k4 <- fu[fu$kind %in% c("ref_neutral", "ref_true_landscape", "no_change"), ]
c4m <- aggregate(ls ~ true_rule + rate_id + generator + condition_id + kind, k4, function(x) c(n = length(x), m = mean(x)))
c4m <- data.frame(c4m[, 1:5], n_units = c4m$ls[, "n"], ls_mean = c4m$ls[, "m"]); names(c4m)[5] <- "method"
cmp("table_c4", c4m, c4, c("true_rule", "rate_id", "generator", "condition_id", "method"), c("n_units", "ls_mean"))
# C4 also holds rows for the karst fits? (list methods held)
say("table_c4 methods held: ", paste(unique(c4$method), collapse = ", "))
# C5 counts: fit rows and forecast outcome classes
ur <- rd("unit_reasons")
c5_ok_fit <- sum(fs$status == "ok"); c5_err_fit <- sum(fs$status == "error")
c5_fc_ok <- sum(ur$n[ur$reason == "evaluable"])
say("C5: fit ok mine ", c5_ok_fit, " scorer ", c5$n[c5$kind == "fit" & c5$class == "ok"], "; fit error mine ", c5_err_fit, " scorer sum ", sum(c5$n[c5$kind == "fit" & c5$class == "fit ended in error"]),
    "; forecast ok mine (evaluable per unit_reasons) ", c5_fc_ok, " scorer ", c5$n[grepl("^forecast", c5$kind) & c5$class == "ok"],
    "; forecast not-ok mine (unit_reasons) ", sum(ur$n[ur$reason != "evaluable"]), " scorer ", sum(c5$n[grepl("^forecast", c5$kind) & c5$class != "ok"]))
# the three class counts of forecast not-ok from the units table
say("C5 forecast by class, unit_reasons: no map ", sum(ur$n[grepl("no map", ur$reason)]), " (scorer ", c5$n[c5$class == "fit has no map"], "), no start cell ",
    sum(ur$n[grepl("no start", ur$reason)]), " (scorer ", c5$n[c5$class == "no start cell on the map"], "), fit error ", sum(ur$n[grepl("ended in error", ur$reason)]),
    " (scorer ", sum(c5$n[grepl("^forecast", c5$kind) & c5$class == "fit ended in error"]), ")")
# C5 cpu hours as given: internal consistency of TOTAL
cp <- rd("table_c5_cpu_hours")
body <- cp[!cp$kind %in% c("monitors_add_hours", "TOTAL_kinds"), ]
say("C5 CPU-hours (as given): sum of the seven kinds, totalcpu ", format(sum(body$cpu_h_totalcpu), nsmall = 3), " vs TOTAL_kinds row ", cp$cpu_h_totalcpu[cp$kind == "TOTAL_kinds"],
    "; cputime ", format(sum(body$cpu_h_cputime), nsmall = 3), " vs ", cp$cpu_h_cputime[cp$kind == "TOTAL_kinds"], "; tasks ", sum(body$tasks), " vs ", cp$tasks[cp$kind == "TOTAL_kinds"],
    " (the TOTAL row appears to include the monitors: ", sum(cp$tasks[cp$kind == "monitors_add_hours"]), " tasks)")

# majors table consistency with fit_readouts
mfd <- aggregate(founder_distance ~ dataset_id, mf, function(x) c(n = length(x), med = median(x), mx = max(x)))
mfd <- data.frame(dataset_id = mfd$dataset_id, n_majors = mfd$founder_distance[, "n"], founder_distance_median = mfd$founder_distance[, "med"], founder_distance_max = mfd$founder_distance[, "mx"])
fr1 <- fr[!duplicated(fr$dataset_id), c("dataset_id", "n_majors", "founder_distance_median", "founder_distance_max")]
cmp("majors_founder_distance vs fit_readouts (per data set)", mfd, fr1, "dataset_id")
# crosscheck true fitness
cx <- rd("crosscheck_true_fitness"); say("crosscheck_true_fitness: ", nrow(cx), " data sets, largest max_abs_difference ", format(max(cx$max_abs_difference, na.rm = TRUE), digits = 4), ", NA ", sum(is.na(cx$max_abs_difference)))

ex <- SBm[!paste(SBm$cell, SBm$pair, SBm$statistic, SBm$base_seed) %in% paste(sbT$cell, sbT$pair, sbT$statistic, sbT$base_seed), ]
say("s_b keys in mine only: ", nrow(ex), "; by statistic: ", paste(names(table(ex$statistic)), table(ex$statistic), sep = "=", collapse = " "),
    "; all are Q2-share inputs of rows the scorer does not read: ", all(grepl("^Q2-share", ex$statistic)))
# near-bound: m1 rows within 0.0005 (half the margin), m2/m3 rows within 0.005
if (!is.null(nb)) {
  nb$flag <- ifelse(nb$margin >= 0.01, nb$distance < 0.005, nb$distance < 0.0005)
  nbk <- nb[nb$flag, ]; write.table(nbk, paste0(OUT, "near_bound_scaled.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  say("near-bound ends, scaled (m2, m3 rows within 0.005; m1 rows within 0.0005): ", nrow(nbk)); print(nbk)
}
# decisive slack: how far a row is from changing its word (slack of the word's own condition; for UNCLEAR the smallest violation of the other three)
slk <- function(M, lo, hi, m) c(UP = min(lo - 0, M - m), DOWN = min(0 - hi, -m - M), NONE = min(lo + m, m - hi))
dec <- NULL
for (i in which(!is.na(mine$word) & mine$statistic != "Q2-share")) {
  m <- MARG(mine$statistic[i]); sl <- slk(mine$median[i], mine$lo[i], mine$hi[i], m)
  d <- if (mine$word[i] == "UNCLEAR") -max(sl) else sl[mine$word[i]]
  dec <- rbind(dec, data.frame(cell = mine$cell[i], pair = mine$pair[i], statistic = mine$statistic[i], word = mine$word[i], margin = m, flip_distance = as.numeric(d)))
}
dec$near <- ifelse(dec$margin >= 0.01, dec$flip_distance < 0.005, dec$flip_distance < 0.0005)
write.table(dec, paste0(OUT, "flip_distance_all_word_rows.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
say("word rows with flip distance < 0.005 (m2, m3) or < 0.0005 (m1): ", sum(dec$near), " of ", nrow(dec), "; flip distance < 0.005 absolute: ", sum(dec$flip_distance < 0.005))
print(dec[dec$flip_distance < 0.005, ][order(dec$flip_distance[dec$flip_distance < 0.005]), ])
# ------------------------------------------------------------------ write
write.table(SBm[, c("cell", "pair", "statistic", "base_seed", "s_b", "n_units")], paste0(OUT, "my_per_base_seed_sb.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
write.table(mine, paste0(OUT, "my_outcome_rows.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "")
SUMall <- do.call(rbind, SUMMARY); write.table(SUMall, paste0(OUT, "comparison_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
say("ALL COMPARED COLUMNS: ", nrow(SUMall), "; columns with any difference above 1e-10 (or text mismatch / key mismatch): ", sum(SUMall$n_bad > 0))
print(SUMall[SUMall$n_bad > 0, ])
run_s <- as.numeric(difftime(Sys.time(), t_start, units = "secs"))
say("run time (s): ", round(run_s, 1))
writeLines(LOG, paste0(OUT, "run_output.txt"))
