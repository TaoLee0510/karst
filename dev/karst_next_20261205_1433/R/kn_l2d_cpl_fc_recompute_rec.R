# L2D_C.F11: independent re-computation of stage C's forecast tables (line L2d).
# Run from the study folder:  Rscript R/kn_l2d_cpl_fc_recompute.R   (one heavy R process; the lock is taken by the caller)
# Written from design/D2d_COUPLING_FC_r4.md and the documents it names; no code of the scorer was read.
Sys.setenv(KN_STUDY = normalizePath("."))
source("R/kn_l2d_cpl_fc_recompute_0.R")   # split guard + header reader (copies of the two allowed functions)
source("R/kn_l2d_cpl_fc_recompute_9.R"); source("R/kn_l2d_cpl_fc_recompute_4.R")
OUT <- "results_local/l2d_cpl_fc_recompute/part2/rec_run"; IN <- KR$IN
source("R/kn_l2d_cpl_fc_recompute_p2_0.R")   # part 2: unit records at full precision
t_start <- Sys.time()
# ---- split rule: headers only first
tabs <- sort(list.files(IN, pattern = "\\.(tsv|tsv\\.gz)$"))
has_split <- vapply(tabs, function(f) "split" %in% l2d_header(file.path(IN, f)), logical(1))
cat("tables with a column named exactly `split`:", if (any(has_split)) paste(tabs[has_split], collapse = ", ") else "none", "\n")
stopifnot(!any(has_split))   # none: the tables are read with rd_tsv(); a table with the column would go through l2d_read_dev_tsv()

# ---- inputs
L_ <- read_records()
u <- do.call(rbind, lapply(L_, function(z) { m <- z$members; m$set <- z$id$set_id; m$level <- z$id$level; m$event <- z$id$event; m$arm <- z$id$arm; m$group <- z$id$group; m }))
u$source_member <- u$member; w <- make_wide(u)
p <- do.call(rbind, lapply(L_, function(z) { x <- z$pair; x$set <- z$id$set_id; x }))
rm(L_)
NPLAN <- length(unique(u$dataset_id)) * 3L
CMP <- list()
add <- function(r) CMP[[length(CMP) + 1L]] <<- as.data.frame(r, stringsAsFactors = FALSE)
st_read <- function(f, ...) rd_tsv(file.path(IN, f), ...)
fix_seed <- function(x) { if ("seed" %in% names(x)) x$seed <- as.character(round(x$seed)); x }

# ---- cells (5.1, 5.2, 5.8)
t0 <- Sys.time(); cells <- fix_seed(build_cells(w)); saveRDS(cells, file.path(OUT, "cells_mine.rds")); cat("cells", round(as.numeric(Sys.time() - t0, units = "secs")), "s\n")
st <- st_read("l2d_cpl_fc_cells.tsv", colClasses = c(seed = "character"))
add(cmp_tables("cells", cells, st, c("pair", "set", "split_by", "at", "measure"), cols = setdiff(intersect(names(cells), names(st)), c("pair", "set", "split_by", "at", "measure", "n_base_wide"))))
# ---- diff (direct pairs)
df <- fix_seed(build_diff(w)); st <- st_read("l2d_cpl_fc_diff.tsv", colClasses = c(seed = "character"))
add(cmp_tables("diff", df, st, c("pair", "set", "split_by", "at", "measure"), cols = setdiff(intersect(names(df), names(st)), c("pair", "set", "split_by", "at", "measure", "n_base_wide"))))
# ---- row F, levels
rf <- build_rowF(w, cells); st <- st_read("l2d_cpl_fc_rowF.tsv")
add(cmp_tables("rowF", rf, st, c("form", "set", "split_by", "at")))
lev <- list()
for (f in KR$forms) for (set in c(KR$sets_free, KR$sets_chr)) {
  r <- rf[rf$form == f & rf$set == set & rf$split_by == "none", ]; m <- main_units(w, f, set); sm <- function(col) stats::median(tapply(m[[col]], m$base_id, mean))
  lev[[length(lev) + 1]] <- data.frame(form = f, set = set, level = r$level, axis = r$axis, axis_label = r$axis_label, axis_own_event = r$axis_own_event, n_base = r$n_base, fewer_than_10_bases = r$fewer_than_10_bases,
    D = r$D, D_low = r$D_low, D_high = r$D_high, gamma = r$gamma, gamma_low = r$gamma_low, gamma_high = r$gamma_high, margin = r$margin, ratio = r$ratio, word = r$word, row = r$row,
    start_share_T = sm("start_T"), start_share_default = sm("start_def"), coverage_T = sm("cov_T"), coverage_default = sm("cov_def"), stringsAsFactors = FALSE) }
lev <- do.call(rbind, lev); add(cmp_tables("levels", lev, st_read("l2d_cpl_fc_levels.tsv"), c("form", "set")))
# ---- common margin (5.5)
cm <- list()
for (f in KR$forms) { L <- lev[lev$form == f & lev$set %in% KR$sets_free, ]; use <- L[L$n_base >= 6 & L$gamma_low > 0, ]
  m0 <- if (nrow(use) >= 3) 0.10 * stats::median(use$gamma) else NA_real_
  for (i in seq_len(nrow(L))) { r <- L[i, ]
    wm <- if (is.na(m0)) NA_character_ else if (!(r$gamma_low > 0)) "no headroom at this level" else if (r$D < -m0 && r$D_high < 0) "cost" else if (r$D > m0 && r$D_low > 0) "help" else if (r$D_low >= -m0 && r$D_high <= m0) "none" else "open"
    cm[[length(cm) + 1]] <- data.frame(form = f, set = r$set, axis = r$axis, word_own = r$word, margin_own = r$margin, m0 = m0, word_m0 = wm, D = r$D, stringsAsFactors = FALSE) } }
cm <- do.call(rbind, cm); sc <- st_read("l2d_cpl_fc_commonmargin.tsv"); sc$axis <- as.numeric(trimws(sc$axis)); add(cmp_tables("commonmargin", cm, sc, c("form", "set")))
# ---- trends (5.4) and trend sentences
trs <- list(); slopes_store <- list()
for (f in KR$forms) for (grp in c("cpl", "cpl-chr")) {
  sets <- if (grp == "cpl") KR$sets_free else KR$sets_chr; xs <- vapply(sets, axis_val, numeric(1))
  mu <- lapply(setNames(sets, sets), function(s) main_units(w, f, s)); rfm <- rf[rf$form == f & rf$split_by == "none" & rf$set %in% sets, ]
  key1 <- sprintf("L2F|slope|%s-U0|l2d_cpl|%s|oracle|log_score", f, grp)
  M <- base_level_means(mu); t1 <- slope_cell(M, xs, key1)
  cid <- lapply(mu, function(m) paste(m$base_id, m$generator, m$design_id, m$horizon, sep = "|")); common <- Reduce(intersect, cid)
  mup <- lapply(setNames(sets, sets), function(s) mu[[s]][cid[[s]] %in% common, ]); Mp <- base_level_means(mup); tp <- slope_cell(Mp, xs, paste0(key1, "|paired"))
  key2 <- sprintf("L2F|slope|%s-U0|l2d_cpl|%s|oracle|ratio", f, grp); t2 <- trend2_cell(mu, rfm, sets, key2)
  trs[[length(trs) + 1]] <- list(form = f, group = grp, t1 = t1, tp = tp, t2 = t2, key1 = key1, key2 = key2, mu = mu, mup = mup, sets = sets, xs = xs, rfm = rfm, M = M, Mp = Mp)
}
tt <- build_trend_table(trs); tt$seed <- as.character(round(tt$seed)); st <- st_read("l2d_cpl_fc_trend.tsv", colClasses = c(seed = "character"))
st$axis_own_event_medians[st$axis_own_event_medians == ""] <- NA; st$lost_by_level[st$lost_by_level == ""] <- NA
add(cmp_tables("trend (24 recomputed rows)", tt[tt$trend != "trend1_set_level", ], st[st$trend != "trend1_set_level", ], c("form", "group", "trend")))
add(cmp_tables("trend (8 set-level rows: key, seed only)", tt[tt$trend == "trend1_set_level", ], st[st$trend == "trend1_set_level", ], c("form", "group", "trend"), cols = c("key", "seed")))
ss <- do.call(rbind, lapply(KR$forms, function(f) rbind(trend_sentence(f, "cpl", tt, rf), trend_sentence(f, "cpl-chr", tt, rf))))
sts <- st_read("l2d_cpl_fc_sentences.tsv"); add(cmp_tables("sentences (8 trend sentences)", ss, sts[sts$kind == "trend", ], c("form", "group", "kind")))
# ---- counts, default share (5.3)
cn <- build_counts(w); sc <- st_read("l2d_cpl_fc_counts.tsv"); sc$cause[is.na(sc$cause)] <- ""; add(cmp_tables("counts", cn, sc, c("form", "set", "generator", "horizon", "class", "cause")))
ds <- build_default_share(w); add(cmp_tables("default_share", ds, st_read("l2d_cpl_fc_default_share.tsv"), "set"))
# ---- position, fig 2d, map facts (5.7)
ps <- build_position(w); ps$seed <- as.character(round(ps$seed)); add(cmp_tables("position", ps, st_read("l2d_cpl_fc_position.tsv", colClasses = c(seed = "character")), c("form", "set", "split_by", "at", "member")))
t0 <- Sys.time(); fg <- do.call(rbind, lapply(KR$forms, function(f) do.call(rbind, lapply(KR$sets_all, function(s) fig2d_cell(w[w$set == s, ], f, s)))))
sf <- st_read("l2d_cpl_fc_fig2d.tsv"); sf$horizon <- as.character(sf$horizon); add(cmp_tables("fig2d", fg, sf, c("form", "set", "member", "horizon"))); cat("fig2d", round(as.numeric(Sys.time() - t0, units = "secs")), "s\n")
mf <- build_mapfacts(p); add(cmp_tables("mapfacts", mf, st_read("l2d_cpl_fc_mapfacts.tsv"), c("member", "set")))
# ---- identity
idn <- build_identity(p, cn, NPLAN); si <- st_read("l2d_cpl_fc_identity.tsv"); idn$pass <- idn$failed == 0; add(cmp_tables("identity", idn, si, "item"))
# ---- first lines and checks.txt
fl <- c(sprintf("The readings below go by the realised coupling at the frequent karyotypes: medians %s at the five levels. The levels were to span 0.743 and span %.3f: this condition was missed. The work went on with Tao's consent of 20 December 2026. Nothing is said about couplings outside about -0.6 to +0.05.",
          paste(sprintf("%+.3f", KR$axis), collapse = ", "), KR$axis[["p0p25"]] - KR$axis[["str"]]),
        sprintf("The share of units where the default has no forecast differs by %.3f between event-free levels (more than 0.10): it can happen by chance with 20 populations per level, and it decides no row.", ds$gap_event_free[1]))
sfl <- readLines(file.path(IN, "l2d_cpl_fc_first_lines.txt"))
add(data.frame(table = "first_lines.txt", n_mine = length(fl), n_stored = length(sfl), only_mine = 0L, only_stored = 0L, dup_mine = 0L, dup_stored = 0L, n_values = length(fl), n_disagree = sum(fl != sfl[seq_along(fl)]) + abs(length(fl) - length(sfl)), max_abs_diff = 0))
scl <- readLines(file.path(IN, "checks.txt"))
a_line <- sprintf("checks (a): %d pairs asked, %d failed; (b): %d asked, %d failed; (c): %d asked, %d failed; one-sided no-map or no-start-cell outcomes: %d", idn$compared[2], idn$failed[2], idn$compared[3], idn$failed[3], idn$compared[4], idn$failed[4], idn$failed[5])
nok <- sum(cells$status == "ok") + sum(df$status == "ok")
rowF_line <- paste0("row F (main reading): ", paste(unlist(lapply(KR$forms, function(f) lapply(KR$sets_free, function(s) { r <- rf[rf$form == f & rf$set == s & rf$split_by == "none", ]; sprintf("%s %s=%s", f, s, r$row) }))), collapse = " "))
mine_lines <- c(sprintf("planned data sets %d, unit records %d, units %d", length(unique(u$dataset_id)), length(unique(u$dataset_id)), NPLAN),
  sprintf("item D: %d pairs compared, %d equal", idn$compared[1], idn$compared[1] - idn$failed[1]), a_line,
  sprintf("the classes of 5.3 add up to the planned units for every form (%d units each)", NPLAN),
  sprintf("cells: %d rows (%d with status ok)", nrow(cells) + nrow(df), nok), rowF_line)
hit <- vapply(mine_lines, function(l) any(scl == l), logical(1))
add(data.frame(table = "checks.txt (6 recomputable lines)", n_mine = length(mine_lines), n_stored = length(scl), only_mine = sum(!hit), only_stored = 0L, dup_mine = 0L, dup_stored = 0L, n_values = length(mine_lines), n_disagree = sum(!hit), max_abs_diff = 0))
if (any(!hit)) print(mine_lines[!hit])

# ---- 5.6 tables: not recomputable; checks of what the inputs allow (keys, seeds, sign words, sentences)
chk56 <- list()
ms <- st_read("l2d_cpl_fc_missing.tsv", colClasses = c(seed = "character")); mb <- st_read("l2d_cpl_fc_missing_beside.tsv", colClasses = c(seed = "character")); pa <- st_read("l2d_cpl_fc_parts.tsv", colClasses = c(seed = "character"))
kc <- function(x, key) c(n = nrow(x), key_ok = sum(x$key == key), seed_ok = sum(as.character(vapply(x$key, km_seed, numeric(1))) == x$seed))
chk56$missing <- kc(ms, sprintf("L2F|stake|%s|l2d_cpl|%s|oracle|%s|%s|%s|%s", ms$member, ms$set, ms$split_by, ms$at, ms$group, ms$quantity))
chk56$missing_beside <- kc(mb, sprintf("L2F|stake|%s|l2d_cpl|%s|oracle|%s|%s|%s|%s", mb$pair, mb$set, mb$split_by, mb$at, mb$group, mb$quantity))
chk56$parts <- kc(pa, sprintf("L2F|stake|%s|l2d_cpl|%s|oracle|%s|%s|%s|d", pa$pair, pa$set, pa$split_by, pa$at, pa$part))
tot <- mb[mb$quantity == "total" & mb$group == "all", ]
sw <- mapply(sign_word_of, tot$low, tot$high, tot$n_base)
chk56$sign_words <- c(n = nrow(tot), word_ok = sum(sw == tot$sign_word))
# the 176 sentences of 5.6: rebuilt from the stored tables' numbers
sent <- sts[sts$kind != "trend", ]; ok_s <- 0L
for (i in seq_len(nrow(sent))) {
  sp <- strsplit(sub("^missing_sides\\|", "", sent$kind[i]), "|", fixed = TRUE)[[1]]; set <- sp[1]; sb <- sp[2]; at <- sp[3]; f <- sent$form[i]
  g <- function(member, grp, q) ms$median[ms$set == set & ms$split_by == sb & ms$at == at & ms$member == member & ms$group == grp & ms$quantity == q]
  U <- if (f == "U2") "U2" else f
  hz <- if (sb == "none") "11, 26 and 70 (the horizons pooled)" else at
  swd <- tot$sign_word[tot$set == set & tot$split_by == sb & tot$at == at & tot$pair == paste0(f, "-U0")]
  swd <- if (swd == "no difference shown") "not shown to differ" else swd
  txt <- sprintf("`%s`: Good karyotypes without data beside a frequent one hold %s of the true population %s days on. On them the default's forecast puts %s too little and the form's %s; on all karyotypes of this kind they put %s and %s too much. The forecast from the true landscape itself is off by %s and %s. In total the form's error on them is %s.",
    f, sg(g("truth", "good", "p")), hz, sg(g("U0", "good", "little")), sg(g(f, "good", "little")), sg(g("U0", "all", "much")), sg(g(f, "all", "much")), sg(g("T", "good", "little")), sg(g("T", "all", "much")), swd)
  ok_s <- ok_s + (identical(txt, sent$text[i]))
}
chk56$sentences <- c(n = nrow(sent), text_ok = ok_s)

# ---- near-bound words with 200,000 resamples
nb <- near_bound_rowF(w, rf, cm); if (is.null(nb)) nb <- data.frame()
nbt <- list()
for (t in trs) for (nm in c("t1", "tp")) { x <- t[[nm]]; if (is.finite(x$low) && (abs(x$low) <= 0.005 || abs(x$high) <= 0.005)) {
    key <- if (nm == "t1") t$key1 else paste0(t$key1, "|paired"); M <- if (nm == "t1") t$M else t$Mp; n2 <- slope_cell(M, t$xs, key, B = 200000L)
    nbt[[length(nbt) + 1]] <- data.frame(where = paste("trend", nm), form = t$form, group = t$group, low = x$low, high = x$high, word_10000 = slope_word(x$low, x$high), low_2e5 = n2$low, high_2e5 = n2$high, word_2e5 = slope_word(n2$low, n2$high), stringsAsFactors = FALSE) } }
for (t in trs) { x <- t$t2; if (is.finite(x$low) && (abs(x$low) <= 0.005 || abs(x$high) <= 0.005)) { n2 <- trend2_cell(t$mu, t$rfm, t$sets, t$key2, B = 200000L)
    nbt[[length(nbt) + 1]] <- data.frame(where = "trend2", form = t$form, group = t$group, low = x$low, high = x$high, word_10000 = slope_word(x$low, x$high), low_2e5 = n2$low, high_2e5 = n2$high, word_2e5 = slope_word(n2$low, n2$high), stringsAsFactors = FALSE) } }
nbt <- if (length(nbt)) do.call(rbind, nbt) else data.frame()
# common-margin words: D interval end within 0.005 of 0 or +-m0
nbc <- list()
for (i in seq_len(nrow(cm))) { r <- cm[i, ]; if (!is.finite(r$m0)) next; L <- lev[lev$form == r$form & lev$set == r$set, ]
  if (!(L$gamma_low > 0)) next
  near <- any(abs(c(L$D_low, L$D_high) - rep(c(0, -r$m0, r$m0), each = 2)) <= 0.005)
  if (near) { v <- cell_vectors(w[w$set == r$set, ], r$form); n <- dg_cell(v$dv, v$gv, sprintf("L2F|boot|%s-U0|l2d_cpl|%s|oracle|lit2|none|all|log_score", r$form, r$set), B = 200000L)
    wm <- if (n$D < -r$m0 && n$D_high < 0) "cost" else if (n$D > r$m0 && n$D_low > 0) "help" else if (n$D_low >= -r$m0 && n$D_high <= r$m0) "none" else "open"
    nbc[[length(nbc) + 1]] <- data.frame(where = "commonmargin", form = r$form, set = r$set, word_10000 = r$word_m0, D_low_2e5 = n$D_low, D_high_2e5 = n$D_high, word_2e5 = wm, same = wm == r$word_m0, stringsAsFactors = FALSE) } }
nbc <- if (length(nbc)) do.call(rbind, nbc) else data.frame()

# ---- precision check: are the disagreements beyond 1e-10 explained by the 12-significant-digit input?
perturb <- function(w, seed) {
  set.seed(seed)
  cols <- grep("^(log_score|wasserstein_pred|angle)_", names(w), value = TRUE)
  for (cn in cols) { x <- w[[cn]]; ok <- is.finite(x) & x != 0; half <- 0.5 * 10^(floor(log10(abs(x[ok]))) - 11); x[ok] <- x[ok] + stats::runif(sum(ok), -1, 1) * half; w[[cn]] <- x }
  w
}
big <- do.call(rbind, lapply(names(KR$diffs), function(n) { d <- KR$diffs[[n]]; d$mine_n <- suppressWarnings(as.numeric(d$mine)); d$st_n <- suppressWarnings(as.numeric(d$stored)); d$ad <- abs(d$mine_n - d$st_n); d[is.finite(d$ad), ] }))
prec <- NULL
if (!is.null(big) && nrow(big)) {
  cc <- big[big$table %in% c("cells", "diff") & !big$column %in% c("n_ds_planned", "n_units_planned"), ]
  cc$cellkey <- cc$key
  uk <- unique(cc$cellkey); spl <- split_defs(w); res <- list()
  for (rep in 1:3) { wp <- perturb(w, 1000 + rep); sp2 <- split_defs(wp)
    for (k in uk) { z <- strsplit(k, "|", fixed = TRUE)[[1]]; pair <- z[1]; set <- z[2]; sb <- z[3]; at <- z[4]; me <- z[5]
      zz <- Filter(function(zz) zz[[1]] == sb && zz[[2]] == at, sp2)[[1]]; s <- wp[zz[[3]] & wp$set == set, ]
      pf <- strsplit(pair, "-", fixed = TRUE)[[1]]; r <- cell_one(s, pf[1], me, pair, set, sb, at, bm = if (pf[2] == "U0") "default" else pf[2])
      for (cname in unique(cc$column[cc$cellkey == k])) { mine_v <- cc$mine_n[cc$cellkey == k & cc$column == cname][1]; pv <- suppressWarnings(as.numeric(r[[cname]]))
        res[[length(res) + 1]] <- data.frame(rep = rep, key = k, column = cname, spread = abs(pv - mine_v), observed = cc$ad[cc$cellkey == k & cc$column == cname][1], stringsAsFactors = FALSE) } } }
  prec <- do.call(rbind, res)
}

# ---- the "D is below 0 / above 0 / not resolved" statements of the trend sentences at 200,000 resamples
dpos <- list()
for (f in KR$forms) for (set in c("str", "p0p25", "str_chr", "p0p25_chr")) { r <- rf[rf$form == f & rf$set == set & rf$split_by == "none", ]
  v <- cell_vectors(w[w$set == set, ], f); n <- dg_cell(v$dv, v$gv, sprintf("L2F|boot|%s-U0|l2d_cpl|%s|oracle|lit2|none|all|log_score", f, set), B = 200000L)
  dpos[[length(dpos) + 1]] <- data.frame(form = f, set = set, D_low = r$D_low, D_high = r$D_high, pos_10000 = pos_word(r$D_low, r$D_high), D_low_2e5 = n$D_low, D_high_2e5 = n$D_high, pos_2e5 = pos_word(n$D_low, n$D_high), stringsAsFactors = FALSE) }
dpos <- do.call(rbind, dpos); dpos$same <- dpos$pos_10000 == dpos$pos_2e5
utils::write.table(dpos, file.path(OUT, "near_bound_trend_sentence_D.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
# ---- write
summ <- do.call(rbind, lapply(CMP, function(x) x[, c("table", "n_mine", "n_stored", "only_mine", "only_stored", "n_values", "n_disagree", "max_abs_diff")]))
utils::write.table(summ, file.path(OUT, "comparison_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
alld <- do.call(rbind, KR$diffs); if (is.null(alld)) alld <- data.frame()
utils::write.table(alld, file.path(OUT, "disagreements.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
for (nm in c("cells", "df", "rf", "lev", "cm", "tt", "ss", "cn", "ds", "ps", "fg", "mf", "idn")) utils::write.table(get(nm), file.path(OUT, sprintf("mine_%s.tsv", nm)), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(nb, file.path(OUT, "near_bound_rowF.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(nbt, file.path(OUT, "near_bound_trends.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(nbc, file.path(OUT, "near_bound_commonmargin.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
if (!is.null(prec)) utils::write.table(prec, file.path(OUT, "precision_check.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
saveRDS(list(chk56 = chk56), file.path(OUT, "chk56.rds"))
cat("\n==== summary ====\n"); print(summ, row.names = FALSE)
cat("\n==== 5.6 partial checks ====\n"); print(chk56)
cat("\n==== near bound ====\n"); cat("rowF:", nrow(nb), "rows; changed word:", if (nrow(nb)) sum(!nb$same) else 0, "\n"); cat("trends:", nrow(nbt), "rows\n"); cat("D position statements of the trend sentences at 2e5: changed", sum(!dpos$same), "of", nrow(dpos), "\n"); cat("commonmargin:", nrow(nbc), "rows\n")
cat("total secs", round(as.numeric(Sys.time() - t_start, units = "secs")), "\n")
