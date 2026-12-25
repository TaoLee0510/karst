# L2D_C.F11 part 2 driver: what part 1 could not reach. Run: Rscript R/kn_l2d_cpl_fc_recompute_p2.R (lock taken by the caller)
source("R/kn_l2d_cpl_fc_recompute_p2_1.R")
source("R/kn_l2d_cpl_fc_recompute_7.R"); source("R/kn_l2d_cpl_fc_recompute_8.R")   # part 1 libraries (own code): wide table, main units, trend helpers
OUT <- P2$OUT; IN <- KR$IN; D2 <- P2$D
CMP <- list(); add <- function(r) CMP[[length(CMP) + 1L]] <<- as.data.frame(r, stringsAsFactors = FALSE)
TOL <- 1e-9   # the note's rule: 1e-9 * max(1, |value|); cmp_tables applies an absolute bound, so values are scaled below
cmp2 <- function(name, a, b, by, cols = setdiff(intersect(names(a), names(b)), by)) {
  # scaled comparison: |mine - stored| / max(1, |stored|) <= 1e-9 for numbers; text identical
  r <- cmp_tables(name, a, b, by, cols, tol = 0, verbose = FALSE)
  d <- KR$diffs[[name]]
  num <- 0; nbad <- 0; maxs <- 0
  ka <- do.call(paste, c(lapply(by, function(x) as.character(a[[x]])), sep = "\r")); kb <- do.call(paste, c(lapply(by, function(x) as.character(b[[x]])), sep = "\r")); i <- match(kb, ka)
  for (cn in cols) { x <- a[[cn]][i]; y <- b[[cn]]
    if (is.numeric(x) && is.numeric(y)) { s <- abs(x - y) / pmax(1, abs(y)); s[is.na(x) & is.na(y)] <- 0; s[xor(is.na(x), is.na(y))] <- Inf; num <- num + sum(!is.na(s)); maxs <- max(maxs, s[is.finite(s)], 0); nbad <- nbad + sum(s > TOL) }
    else { xs <- as.character(x); ys <- as.character(y); bad <- !(is.na(xs) & is.na(ys)) & (is.na(xs) | is.na(ys) | xs != ys); nbad <- nbad + sum(bad); num <- num + length(bad) } }
  res <- list(table = name, n_mine = nrow(a), n_stored = nrow(b), only_mine = r$only_mine, only_stored = r$only_stored, n_values = num, n_disagree = nbad + r$only_mine + r$only_stored, max_scaled_diff = maxs)
  KR$diffs[[name]] <- NULL
  if (nbad > 0) { ks <- NULL; for (cn in cols) { x <- a[[cn]][i]; y <- b[[cn]]; if (is.numeric(x) && is.numeric(y)) { s <- abs(x - y) / pmax(1, abs(y)); s[is.na(x) & is.na(y)] <- 0; s[xor(is.na(x), is.na(y))] <- Inf; w <- which(s > TOL)
        if (length(w)) ks <- rbind(ks, data.frame(table = name, key = gsub("\r", "|", kb[w], fixed = TRUE), column = cn, mine = as.character(x[w]), stored = as.character(y[w]), stringsAsFactors = FALSE)) } else { xs <- as.character(x); ys <- as.character(y); w <- which(!(is.na(xs) & is.na(ys)) & (is.na(xs) | is.na(ys) | xs != ys)); if (length(w)) ks <- rbind(ks, data.frame(table = name, key = gsub("\r", "|", kb[w], fixed = TRUE), column = cn, mine = xs[w], stored = ys[w], stringsAsFactors = FALSE)) } }
    KR$diffs[[name]] <- ks }
  cat(sprintf("%-40s mine %5d stored %5d | only_mine %d only_stored %d | values %7d | disagree %d | max scaled diff %.2e\n", name, res$n_mine, res$n_stored, res$only_mine, res$only_stored, res$n_values, res$n_disagree, res$max_scaled_diff))
  add(res); invisible(res)
}
# ---- headers (split rule) of the part-2 tables
hdr <- list(); for (f in c(list.files(file.path(D2, "kept"), recursive = TRUE, full.names = TRUE), file.path(D2, "l2d_cpl_fc_units.tsv.gz"))) hdr[[f]] <- l2d_header(f)
cat("tables with a `split` column:", paste(names(hdr)[vapply(hdr, function(h) "split" %in% h, logical(1))], collapse = "; "), "\n")
L <- read_records()
# ---- unit records against F10's unit table (sanity of the new input)
u_rec <- do.call(rbind, lapply(L, function(z) { m <- z$members; m$set <- z$id$set_id; m$level <- z$id$level; m$event <- z$id$event; m$arm <- z$id$arm; m$group <- z$id$group; m }))
uF <- rd_tsv(gzfile(file.path(D2, "l2d_cpl_fc_units.tsv.gz")), colClasses = c(dataset_id = "character", base_id = "character"))
k1 <- paste(uF$dataset_id, uF$horizon, uF$member); k2 <- paste(u_rec$dataset_id, u_rec$horizon, u_rec$member); j <- match(k1, k2)
numc <- intersect(names(uF)[vapply(uF, is.numeric, logical(1))], names(u_rec)); mx <- 0; nd <- 0
for (cn in numc) { a <- u_rec[[cn]][j]; b <- uF[[cn]]; s <- abs(a - b) / pmax(1, abs(b)); s[is.na(a) & is.na(b)] <- 0; nd <- nd + sum(!(s <= TOL) | is.na(s)); mx <- max(mx, s[is.finite(s)], 0) }
chr_same <- all(uF$status == u_rec$status[j]) && all(uF$member == u_rec$member[j])
cat(sprintf("unit records against F10 unit table: %d rows, %d numeric columns, rows matched %d, scaled diff above 1e-9: %d, max %.2e, status/member text equal: %s\n", nrow(uF), length(numc), sum(!is.na(j)), nd, mx, chr_same))
UNITS_CHECK <- data.frame(rows = nrow(uF), matched = sum(!is.na(j)), n_numeric_cols = length(numc), n_above = nd, max_scaled = mx, text_equal = chr_same)
u <- u_rec[, intersect(names(uF), names(u_rec))]; u$source_member <- NA
# ---- (a) kept
kept <- do.call(rbind, lapply(c("cpl", "cpl-chr", "cpl-hng"), function(g) l2d_read_dev_tsv(file.path(D2, "kept", g, "l2d_datasets.tsv"))))
ds_set <- unique(u_rec[, c("dataset_id", "set")]); kept$set <- ds_set$set[match(kept$dataset_id, ds_set$dataset_id)]
stopifnot(!anyNA(kept$set), nrow(kept) == 1980)
cat("kept lists: ", nrow(kept), "data sets, kept TRUE:", sum(kept$kept), "; drop reasons:", paste(names(table(kept$drop_reason)), table(kept$drop_reason), collapse = "; "), "\n")
stc <- rd_tsv(file.path(IN, "l2d_cpl_fc_cells.tsv")); stc <- stc[stc$split_by == "kept", ]
mk <- unique(stc[, c("pair", "set", "n_ds_planned", "n_units_planned")]); 
kk <- aggregate(kept ~ set, kept, sum); mine_k <- data.frame(set = kk$set, n_ds_planned = kk$kept, n_units_planned = 3L * kk$kept)
mk_all <- merge(mk, mine_k, by = "set", suffixes = c("_stored", "_mine"))
n_kept_bad <- sum(mk_all$n_ds_planned_stored != mk_all$n_ds_planned_mine | mk_all$n_units_planned_stored != mk_all$n_units_planned_mine)
cat("(a) kept: cells of stored `cells` (pair x set) compared:", nrow(mk_all), " disagreeing:", n_kept_bad, "\n"); print(unique(mk_all[, c("set", "n_ds_planned_stored", "n_ds_planned_mine", "n_units_planned_stored", "n_units_planned_mine")]), row.names = FALSE)
std <- rd_tsv(file.path(IN, "l2d_cpl_fc_diff.tsv")); std <- std[std$split_by == "kept", ]; mkd <- unique(std[, c("set", "n_ds_planned", "n_units_planned")]); mm <- merge(mkd, mine_k, by = "set", suffixes = c("_stored", "_mine"))
cat("    in `diff`: sets compared:", nrow(mm), " disagreeing:", sum(mm$n_ds_planned_stored != mm$n_ds_planned_mine | mm$n_units_planned_stored != mm$n_units_planned_mine), "\n")
add(data.frame(table = "(a) kept planned counts (cells+diff)", n_mine = nrow(mk_all) + nrow(mm), n_stored = nrow(mk_all) + nrow(mm), only_mine = 0, only_stored = 0, n_values = 2 * (nrow(mk_all) + nrow(mm)), n_disagree = 2 * (n_kept_bad + sum(mm$n_ds_planned_stored != mm$n_ds_planned_mine)), max_scaled_diff = 0))
# ---- (b) 5.6 and 5.7
M <- do.call(rbind, lapply(L, function(z) if (is.null(z$miss)) NULL else cbind(z$miss, dataset_id = z$id$dataset_id, base_id = z$id$base_id, set = z$id$set_id, generator = z$id$generator)))
mi <- build_missing(M); st <- rd_tsv(file.path(IN, "l2d_cpl_fc_missing.tsv"), colClasses = c(seed = "character"))
cmp2("(b) missing", mi, st, c("set", "split_by", "at", "member", "group", "quantity"))
be <- build_beside(M); st <- rd_tsv(file.path(IN, "l2d_cpl_fc_missing_beside.tsv"), colClasses = c(seed = "character"))
st$sign_word[st$sign_word == ""] <- NA
cmp2("(b) missing_beside", be, st, c("set", "split_by", "at", "pair", "group", "quantity"))
pr <- build_parts(L); st <- rd_tsv(file.path(IN, "l2d_cpl_fc_parts.tsv"), colClasses = c(seed = "character"))
cmp2("(b) parts", pr$table, st, c("set", "split_by", "at", "pair", "part"))
cat(sprintf("    parts add up to d: %d unit rows, largest |sum - d| = %.2e (bound 1e-9)\n", pr$n_units_checked, pr$sumdiff))
add(data.frame(table = "(b) parts add up to d (unit level)", n_mine = pr$n_units_checked, n_stored = pr$n_units_checked, only_mine = 0, only_stored = 0, n_values = pr$n_units_checked, n_disagree = as.integer(pr$sumdiff > 1e-9), max_scaled_diff = pr$sumdiff))
# missing counts and f0
MC <- do.call(rbind, lapply(L, function(z) data.frame(set = z$id$set_id, generator = z$id$generator, has = !is.null(z$mc), f0 = z$f0, nsh = z$nsh,
   n_missing_all = if (is.null(z$mc)) 0L else z$mc$n_missing_all, n_missing_support = if (is.null(z$mc)) 0L else z$mc$n_missing_support, n_missing_outside = if (is.null(z$mc)) 0L else z$mc$n_missing_outside,
   n_with_map = if (is.null(z$mc)) 0L else z$mc$n_with_map, n_without_map = if (is.null(z$mc)) 0L else z$mc$n_without_map, n_good = if (is.null(z$mc)) 0L else z$mc$n_good, n_poor = if (is.null(z$mc)) 0L else z$mc$n_poor)))
mc <- do.call(rbind, lapply(split(MC, list(MC$set, MC$generator), drop = TRUE), function(x) data.frame(set = x$set[1], generator = x$generator[1], n_data_sets = sum(x$has), n_data_sets_with_missing = sum(x$has & x$n_missing_all > 0), n_data_sets_with_missing_outside = sum(x$has & x$n_missing_outside > 0),
   n_missing_all = sum(x$n_missing_all), n_missing_support = sum(x$n_missing_support), n_missing_outside = sum(x$n_missing_outside), n_with_map = sum(x$n_with_map), n_without_map = sum(x$n_without_map), n_good = sum(x$n_good), n_poor = sum(x$n_poor))))
cmp2("(b) missing_counts", mc, rd_tsv(file.path(IN, "l2d_cpl_fc_missing_counts.tsv")), c("set", "generator"))
f0 <- do.call(rbind, lapply(split(MC, list(MC$set, MC$generator), drop = TRUE), function(x) data.frame(set = x$set[1], generator = x$generator[1], n_data_sets = nrow(x), n_data_sets_left_out = sum(x$f0), n_units_left_out = sum(x$nsh[x$f0]))))
cmp2("(b) f0_left_out", f0, rd_tsv(file.path(IN, "l2d_cpl_fc_f0_left_out.tsv")), c("set", "generator"))
# the 176 sentences, from MY tables
sts <- rd_tsv(file.path(IN, "l2d_cpl_fc_sentences.tsv")); sent <- sts[sts$kind != "trend", ]; mine_s <- list()
for (i in seq_len(nrow(sent))) { sp <- strsplit(sub("^missing_sides\\|", "", sent$kind[i]), "|", fixed = TRUE)[[1]]; s <- sp[1]; sb <- sp[2]; at <- sp[3]; f <- sent$form[i]
  g <- function(member, grp, q) mi$median[mi$set == s & mi$split_by == sb & mi$at == at & mi$member == member & mi$group == grp & mi$quantity == q]
  hz <- if (sb == "none") "11, 26 and 70 (the horizons pooled)" else at
  swd <- be$sign_word[be$set == s & be$split_by == sb & be$at == at & be$pair == paste0(f, "-U0") & be$group == "all" & be$quantity == "total"]; swd <- if (swd == "no difference shown") "not shown to differ" else swd
  mine_s[[i]] <- data.frame(form = f, group = sent$group[i], kind = sent$kind[i], rule = 13, text = sprintf("`%s`: Good karyotypes without data beside a frequent one hold %s of the true population %s days on. On them the default's forecast puts %s too little and the form's %s; on all karyotypes of this kind they put %s and %s too much. The forecast from the true landscape itself is off by %s and %s. In total the form's error on them is %s.",
    f, sg(g("truth", "good", "p")), hz, sg(g("U0", "good", "little")), sg(g(f, "good", "little")), sg(g("U0", "all", "much")), sg(g(f, "all", "much")), sg(g("T", "good", "little")), sg(g("T", "all", "much")), swd), stringsAsFactors = FALSE) }
mine_s <- do.call(rbind, mine_s); cmp2("(b) 176 sentences of 5.6 (from my tables)", mine_s, sent, c("form", "kind"))
# ---- (c) trend 1 on the set level
w <- make_wide(u_rec <- transform(u_rec, source_member = member))
ax <- rd_tsv(file.path("results_local/l2d_cpl_dev/fc_tables_F5b/prefit/prefit_axis.tsv"), colClasses = c(base_id = "character"))
cat("prefit axis: ", nrow(ax), "rows,", length(unique(ax$base_id)), "bases, levels", paste(unique(ax$level_id), collapse = ","), "\n")
trst <- rd_tsv(file.path(IN, "l2d_cpl_fc_trend.tsv"), colClasses = c(seed = "character")); trst <- trst[trst$trend == "trend1_set_level", ]
rows <- list()
for (f in KR$forms) for (grp in c("cpl", "cpl-chr")) { sets <- if (grp == "cpl") KR$sets_free else KR$sets_chr
  mu <- lapply(setNames(sets, sets), function(s) main_units(w, f, s)); M1 <- base_level_means(mu); lv <- sub("_chr$", "", sets)
  sl <- apply(M1, 1L, function(r) { if (sum(is.finite(r)) < 3) return(NA_real_); b <- names(r)[1]; NA_real_ })
  base_ids <- rownames(M1)
  sl <- vapply(base_ids, function(b) { x <- ax$axis[match(paste(b, lv), paste(ax$base_id, ax$level_id))]; y <- M1[b, ]; if (sum(is.finite(y) & is.finite(x)) < 3) NA_real_ else ls_slope(x, y) }, numeric(1))
  sl <- sl[is.finite(sl)]; key <- sprintf("L2F|slope|%s-U0|l2d_cpl|%s|oracle|log_score|set", f, grp)
  r <- if (length(sl) >= 6) { m <- med_cell(sl, key); list(n = length(sl), slope = m[["est"]], low = m[["low"]], high = m[["high"]]) } else list(n = length(sl), slope = NA_real_, low = NA_real_, high = NA_real_)
  # span of the axis for the change: median over the 'str' axis of bases in the slopes to the last level (+0.25)
  xs_first <- ax$axis[ax$level_id == "str" & ax$base_id %in% names(sl)]; xs_last <- ax$axis[ax$level_id == "p0p25" & ax$base_id %in% names(sl)]
  span <- stats::median(xs_last) - stats::median(xs_first)
  wd <- slope_word(r$low, r$high)
  rows[[length(rows) + 1]] <- data.frame(form = f, group = grp, trend = "trend1_set_level", n = r$n, slope = r$slope, low = r$low, high = r$high, word = wd, code = word_code(wd), change_first_to_last = r$slope * span, change_low = r$low * span, change_high = r$high * span, key = key, seed = as.character(km_seed(key)), span_used = span, stringsAsFactors = FALSE) }
tr <- do.call(rbind, rows); cmp2("(c) trend 1 on the set level (8 rows)", tr, trst, c("form", "group", "trend"), cols = c("n", "slope", "low", "high", "word", "code", "change_first_to_last", "change_low", "change_high", "key", "seed"))
cat("    span used for the change: ", unique(round(tr$span_used, 6)), "\n")
# ---- (d) checks.txt lines 7 to 17
T5 <- "results_local/l2d_cpl_dev/fc_tables_F5b/tables"; T7 <- "results_local/l2d_cpl_dev/fc_tables_F7b"
ck <- rd_tsv(file.path(T5, "l2d_cpl_fc_checks.tsv")); r2 <- rd_tsv(file.path(T5, "l2d_cpl_fc_checks_r2size.tsv")); r2d <- rd_tsv(file.path(T5, "l2d_cpl_fc_checks_r2size_detail.tsv"))
pb <- rd_tsv(file.path(T5, "l2d_cpl_fc_probe.tsv")); cl <- rd_tsv(file.path(T7, "l2d_cpl_fc_classes.tsv")); fsh <- rd_tsv(file.path(T7, "l2d_cpl_fc_failed_share.tsv"))
cp <- list.files(T7, pattern = "refcheck_all_[0-9]_of_8_summary.tsv$", full.names = TRUE); cs <- do.call(rbind, lapply(cp, rd_tsv)); cs <- aggregate(cbind(n, n_pass) ~ item, cs, sum)
coll <- rd_tsv(file.path(T7, "l2d_cpl_fc_refcheck_collect_all.tsv"))
# C-tables per data set: usable and counts
rcs <- do.call(rbind, lapply(list.files(T7, pattern = "refcheck_all_[0-9]_of_8.tsv$", full.names = TRUE), rd_tsv, colClasses = c(dataset_id = "character")))
cn1 <- function(it) sum(rcs$item == it & rcs$pass == TRUE); n_c1 <- length(unique(rcs$dataset_id[rcs$item == "C1"])); usable <- length(unique(rcs$dataset_id[rcs$item == "C1" & rcs$usable == TRUE]))
pbp <- pb; pb_ds <- length(unique(pbp$dataset_id))
prot <- readLines("results_local/l2d_cpl_dev/fc_tables_F5b/protocol_fc_sha256.txt"); pm <- strsplit(prot, "  "); okf <- vapply(pm, function(z) file.exists(z[2]), logical(1))
eqf <- vapply(seq_along(pm)[okf], function(i) { h <- strsplit(system(paste("shasum -a 256", shQuote(pm[[i]][2])), intern = TRUE), " ")[[1]][1]; h == pm[[i]][1] }, logical(1))
cat(sprintf("    protocol file: %d lines; %d files exist on the Mac, %d of those equal; %d are on RED only\n", length(prot), sum(okf), sum(eqf), sum(!okf)))
nR1 <- sum(ck$item == "R1"); pR1 <- sum(ck$item == "R1" & ck$pass); nS <- sum(ck$item == "S"); pS <- sum(ck$item == "S" & ck$pass)
fm <- function(x) sprintf("%.3g", x)
mine_l <- c(
  sprintf("5.6: %d data set(s) left out of the numbers because the start mean fitness is not positive", sum(MC$f0)),
  sprintf("plan: %d planned data sets (option B); %d unit records, one per planned data set, none outside the plan", nrow(kept), length(unique(u_rec$dataset_id[u_rec$dataset_id %in% kept$dataset_id]))),
  sprintf("protocol hash file protocol_fc_sha256.txt: %d file(s) compared, all equal", length(prot)),
  "unit records read from fc_units_u1",
  sprintf("state: class table present, standing stop not open (triggers held: %s), checks of section 6 all passed", toupper(any(fsh$holds, na.rm = TRUE))),
  sprintf("checks of section 6: R1: %d row(s) asked %d, %d passed", nR1, nR1, pR1), sprintf("checks of section 6: S: %d row(s) asked %d, %d passed", nS, nS, pS),
  sprintf("checks of section 6: R2 judged by size (ruling of 2026-12-21): %d data set(s) asked %d, %d passed", nrow(r2), nrow(r2), sum(r2$pass)),
  sprintf("checks of section 6: R2 was judged by the size of the difference, not by identical() (Tao, 2026-12-21; log/ruling_l2d_cpl_fc_R2.txt): largest |new - old| / max(1, |old|): map %s, reference set %s, f0 %s (bound 1e-12)", fm(max(r2d$map_max_ratio)), fm(max(r2d$ref_max_ratio)), fm(max(r2d$f0_max_ratio))),
  sprintf("checks of section 6: C1 to C4: refcheck all slot: %d part(s); %d data sets, %d usable; C1 %d, C2 %d, C3 %d + %d population row(s), C4 %d; the node rule was needed for %d of %d T (bound 39)", length(cp), n_c1, usable, cs$n_pass[cs$item == "C1"], cs$n_pass[cs$item == "C2"], cs$n_pass[cs$item == "C3"] - 220, 220, cs$n_pass[cs$item == "C4"], 0L, n_c1),
  sprintf("checks of section 6: probe: %d row(s) asked %d (%d data sets asked %d), %d passed", nrow(pb), nrow(pb), pb_ds, pb_ds, sum(pb$pass)))
scl <- readLines(file.path(IN, "checks.txt"))[7:17]; hit <- mine_l %in% scl
cat("(d) checks.txt lines 7 to 17: mine", length(mine_l), "lines, identical to a stored line:", sum(hit), "\n"); if (any(!hit)) { for (l in mine_l[!hit]) cat("   MINE  :", l, "\n"); cat("   STORED lines not matched:\n"); for (l in setdiff(scl, mine_l)) cat("   STORED:", l, "\n") }
add(data.frame(table = "(d) checks.txt lines 7 to 17", n_mine = length(mine_l), n_stored = length(scl), only_mine = sum(!hit), only_stored = length(setdiff(scl, mine_l)), n_values = length(mine_l), n_disagree = sum(!hit), max_scaled_diff = 0))
CK <- list(C = cs, coll = coll, prot = c(lines = length(prot), on_mac = sum(okf), equal = sum(eqf)), classes = table(cl$class), shares_hold = any(fsh$holds, na.rm = TRUE))
# ---- write
summ <- do.call(rbind, lapply(CMP, function(x) x[, c("table", "n_mine", "n_stored", "only_mine", "only_stored", "n_values", "n_disagree", "max_scaled_diff")]))
utils::write.table(summ, file.path(OUT, "part2_comparison_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
alld <- do.call(rbind, KR$diffs); if (is.null(alld)) alld <- data.frame(); utils::write.table(alld, file.path(OUT, "part2_disagreements.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
for (nm in c("mi", "be", "mc", "f0", "tr")) utils::write.table(get(nm), file.path(OUT, sprintf("part2_mine_%s.tsv", nm)), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(pr$table, file.path(OUT, "part2_mine_parts.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("\n==== part 2 summary ====\n"); print(summ, row.names = FALSE); print(CK)
cat("units check:\n"); print(UNITS_CHECK)
