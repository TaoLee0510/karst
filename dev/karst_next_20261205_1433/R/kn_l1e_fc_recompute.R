# kn_l1e_fc_recompute.R -- independent recomputation of the stage F main reading (step F.7 recomputation; brief OL1E_F_7_recompute).
# Written from design/D1e_FORECAST.md 2.3, 4.3, 7, 8, 10 only. It uses none of R/kn_l1e_fc_lib.R, R/kn_e4_lib.R, R/kn_forecast_measures.R, R/kn_measures.R.
#   Rscript R/kn_l1e_fc_recompute.R --explore --score-dir D --out-dir O     names and category counts of the two tables (no row printed)
#   Rscript R/kn_l1e_fc_recompute.R --run     --score-dir D --out-dir O     the main-reading numbers
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))                                  # only for kn_run2_assert_guard
kn_split_guard_start()                                                             # (3) the guard, last
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k) if (k %in% a) a[match(k, a) + 1L] else NULL
mode <- intersect(a, c("--explore", "--run"))
score_dir <- opt("--score-dir"); out_dir <- opt("--out-dir")
stopifnot(length(mode) == 1L, !is.null(score_dir), !is.null(out_dir))
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
read_dev <- function(f) {
  kn_run2_assert_guard()
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "")
  kn_dev_rows(x)
}
units <- read_dev(file.path(score_dir, "l1e_fc_units.tsv.gz"))
pairs <- read_dev(file.path(score_dir, "l1e_fc_pairs.tsv.gz"))

if (mode == "--explore") {
  sink(file.path(out_dir, "explore.txt"))
  cat("units:", nrow(units), "rows;", ncol(units), "columns\n"); print(names(units)); str(units[, setdiff(names(units), c("dataset_id", "forecast_id", "base_id")), drop = FALSE], give.attr = FALSE, vec.len = 2)
  cat("pairs:", nrow(pairs), "rows;", ncol(pairs), "columns\n"); print(names(pairs)); str(pairs[, setdiff(names(pairs), c("dataset_id", "base_id")), drop = FALSE], give.attr = FALSE, vec.len = 2)
  for (cn in c("member", "group", "arm", "rate_id", "generator", "status", "scored", "cell_invalem", "cell_invalid", "truth_valid", "source_member", "horizon")) if (cn %in% names(units)) { cat("\nunits$", cn, "\n", sep = ""); print(table(units[[cn]], useNA = "ifany")) }
  for (cn in c("pair", "group", "arm", "rate_id", "first", "baseline", "default_source", "id_a", "id_b", "id_c", "reason", "acted", "ol1c_group", "map_identical", "q_identical_11")) if (cn %in% names(pairs)) { cat("\npairs$", cn, "\n", sep = ""); print(table(pairs[[cn]], useNA = "ifany")) }
  cat("\nunique base_id: units", length(unique(units$base_id)), "pairs", length(unique(pairs$base_id)), "\n")
  cat("pair x group x arm x rate_id\n"); print(table(pairs$pair, pairs$group, pairs$arm))
  sink(); quit(status = 0L)
}

# ======================================= run mode: the main reading =======================================
# Definitions (design/D1e_FORECAST.md): 2.3 pairs; 4.3 noise floor; 7.2 D, Gamma, ratio and the bootstrap; 8.1 labels; 8.2 outcome.
N_BOOT <- 10000L; MARGIN <- 0.10; MIN_BASE <- 6L
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
my_seed <- function(key) {                                                         # 7.2 "Key": km_seed(key) = first 8 hex digits of SHA-256("karst_next|<key>") mod 2^31-1
  h <- digest::digest(enc2utf8(paste0("karst_next|", key)), algo = "sha256", serialize = FALSE)
  as.integer((strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647)
}
boot_key <- function(pair, group, arm, rate_set, stratum, level, measure) paste("L1F|boot", pair, group, arm, rate_set, stratum, level, measure, sep = "|")
# s, g: one value per unit; base: base landscape of each unit. Returns the statistics of 7.2.
cell_stat <- function(s, g, base, key) {
  ids <- sort(unique(as.character(base)), method = "radix")
  out <- list(n_units = length(s), n_base = length(ids), D = NA_real_, D_low = NA_real_, D_high = NA_real_, gamma = NA_real_, gamma_low = NA_real_, gamma_high = NA_real_,
              ratio = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_, n_boot_gamma_nonpos = NA_integer_, status = "ok")
  if (length(ids) < MIN_BASE) { out$status <- "not evaluable"; return(out) }
  sb <- as.numeric(tapply(s, factor(as.character(base), levels = ids), mean)); gb <- as.numeric(tapply(g, factor(as.character(base), levels = ids), mean))
  n <- length(ids)
  set.seed(my_seed(key))
  idx <- matrix(sample.int(n, n * N_BOOT, replace = TRUE), nrow = N_BOOT)
  Ds <- apply(matrix(sb[idx], nrow = N_BOOT), 1L, stats::median); Gs <- apply(matrix(gb[idx], nrow = N_BOOT), 1L, stats::median)
  qi <- function(x) { x <- x[is.finite(x)]; if (!length(x)) c(NA_real_, NA_real_) else stats::quantile(x, c(0.025, 0.975), names = FALSE) }
  out$D <- stats::median(sb); out$gamma <- stats::median(gb)
  q <- qi(Ds); out$D_low <- q[1L]; out$D_high <- q[2L]
  q <- qi(Gs); out$gamma_low <- q[1L]; out$gamma_high <- q[2L]
  out$n_boot_gamma_nonpos <- sum(Gs <= 0)
  if (isTRUE(out$gamma_low > 0)) {
    out$ratio <- out$D / out$gamma
    q <- qi(Ds[Gs > 0] / Gs[Gs > 0]); out$ratio_low <- q[1L]; out$ratio_high <- q[2L]
  }
  out
}
label_of <- function(st) {                                                         # 8.1, first rule that holds
  if (st$n_base < MIN_BASE) return("not evaluable")
  if (st$D_low > 0) return("better")
  if (st$D_high < 0) return("worse")
  head_ok <- isTRUE(st$gamma_low > 0)
  if (head_ok && st$D_low >= -MARGIN * st$gamma && st$D_high <= MARGIN * st$gamma) return("no change")
  if (!head_ok) return("no headroom")
  "unclear"
}
label_wide_of <- function(st) if (st$n_base < MIN_BASE) "not evaluable" else if (st$D_low > 0) "better" else if (st$D_high < 0) "worse" else "neither"

# ---- unit lookup per member -----------------------------------------------------------------------------
ukey <- paste(units$dataset_id, units$horizon, sep = "|")
member_vals <- function(m, col) { i <- which(units$member == m); v <- units[[col]][i]; names(v) <- NULL; v[match(.key_of, ukey[i])] }
ok_of <- function(m, key) { i <- which(units$member == m); j <- match(key, ukey[i]); st <- units$status[i][j]; v <- units$log_score[i][j]; !is.na(st) & st == "ok" & is.finite(v) }
val_of <- function(m, key) { i <- which(units$member == m); units$log_score[i][match(key, ukey[i])] }
tv_of <- function(key) { i <- which(units$member == "T"); units$truth_valid[i][match(key, ukey[i])] }
HOR <- c(11L, 26L, 70L)

# Expand pair rows (one pair, a set of data sets) to units with the measures of 6 and 7.2.
expand_pair <- function(prow, first, baseline) {
  n <- nrow(prow)
  u <- data.frame(dataset_id = rep(prow$dataset_id, each = 3L), horizon = rep(HOR, times = n), base_id = rep(prow$base_id, each = 3L), stringsAsFactors = FALSE)
  # a pair is usable only when identities (b) and (c) did not fail (a FALSE); NA = not defined for the pair
  okid <- rep(!(prow$id_b %in% FALSE) & !(prow$id_c %in% FALSE) & !(prow$id_a %in% FALSE), each = 3L)
  q_id <- c(prow$q_identical_11, prow$q_identical_26, prow$q_identical_70)
  u$q_identical <- as.vector(t(cbind(prow$q_identical_11, prow$q_identical_26, prow$q_identical_70)))
  k <- paste(u$dataset_id, u$horizon, sep = "|")
  u$tv <- tv_of(k) %in% TRUE & okid
  u$ok_first <- ok_of(first, k); u$ok_base <- ok_of(baseline, k); u$ok_T <- ok_of("T", k)
  lf <- val_of(first, k); lb <- val_of(baseline, k); lt <- val_of("T", k)
  u$d <- lf - lb; u$g <- lt - lb
  u$E <- u$tv & u$ok_first & u$ok_base & u$ok_T
  u$W <- u$tv & u$ok_first & u$ok_base
  u
}
fmt <- function(x) if (is.numeric(x)) ifelse(is.na(x), "NA", format(x, digits = 15, scientific = FALSE, trim = TRUE)) else ifelse(is.na(x), "NA", as.character(x))

main_pairs <- c("P1", "P2", "P3", "P4", "P5"); floor_pairs <- c("P1", "P2", "P4", "P5")
is_main_cell <- function(p) p$group == "iso" & p$arm == "oracle" & p$rate_id %in% c("lit1", "lit2", "lit3")
cells <- list(); labels <- list(); floors <- list(); info <- list()
for (pp in main_pairs) {
  pr <- pairs[pairs$pair == pp, , drop = FALSE]
  first <- unique(pr$first); baseline <- unique(pr$baseline); stopifnot(length(first) == 1L, length(baseline) == 1L)
  info[[pp]] <- list(first = first, baseline = baseline)
  mc <- pr[is_main_cell(pr), , drop = FALSE]
  u <- expand_pair(mc, first, baseline); u$acted <- rep(mc$acted, each = 3L)
  one_cell <- function(uu, stratum, level) {
    E <- uu[uu$E, , drop = FALSE]
    st <- cell_stat(E$d, E$g, E$base_id, boot_key(pp, "iso", "oracle", "lit1-3", stratum, level, "log_score"))
    Wd <- uu[uu$W, , drop = FALSE]
    sw <- cell_stat(Wd$d, Wd$d, Wd$base_id, boot_key(pp, "iso", "oracle", "lit1-3", paste0(stratum, "_wide"), level, "log_score"))
    tvu <- uu[uu$tv, , drop = FALSE]
    nf <- !tvu$ok_first; nb <- !tvu$ok_base; nt <- !tvu$ok_T; nn <- nf + nb + nt
    c(list(pair = pp, stratum = stratum, level = level, n_ds_kept = length(unique(uu$dataset_id)), n_ds_usable = length(unique(E$dataset_id)), n_units_ab = sum(uu$W), n_base_wide = sw$n_base,
           D_wide = sw$D, D_wide_low = sw$D_low, D_wide_high = sw$D_high, label_wide = label_wide_of(sw),
           n_lost_first = sum(nn == 1 & nf), n_lost_baseline = sum(nn == 1 & nb), n_lost_T = sum(nn == 1 & nt), n_lost_several = sum(nn >= 2)),
      st, list(label = label_of(st), key = boot_key(pp, "iso", "oracle", "lit1-3", stratum, level, "log_score"), seed = my_seed(boot_key(pp, "iso", "oracle", "lit1-3", stratum, level, "log_score"))))
  }
  cl_all <- one_cell(u, "all", "all"); cells[[length(cells) + 1L]] <- cl_all
  if (pp %in% floor_pairs) {
    cl_yes <- one_cell(u[u$acted %in% TRUE, , drop = FALSE], "acted", "yes"); cells[[length(cells) + 1L]] <- cl_yes
    cl_no <- one_cell(u[u$acted %in% FALSE, , drop = FALSE], "acted", "no"); cells[[length(cells) + 1L]] <- cl_no
    # noise floor (4.3): D0 on the units of the not-acted set; the cell if it has >= 6 base landscapes, else the widest pooling
    fl <- list()
    pool_rows <- pr[pr$acted %in% FALSE, , drop = FALSE]
    up <- expand_pair(pool_rows, first, baseline)
    E0p <- up[up$E, , drop = FALSE]
    stp <- cell_stat(E0p$d, E0p$g, E0p$base_id, boot_key(pp, "all", "all", "all", "acted", "no", "log_score"))
    u0 <- u[u$acted %in% FALSE & u$E, , drop = FALSE]
    qi_share <- function(x) { qq <- ifelse(x$horizon == 11L, 1L, 0L); NA }
    qid <- function(x) mean(x$q_identical, na.rm = FALSE)
    for (sc in c("cell", "pooled")) {
      if (sc == "cell") { E0 <- u0; st0 <- cl_no } else { E0 <- E0p; st0 <- stp }
      fl[[sc]] <- list(pair = pp, scope = sc, n_ds0 = length(unique(E0p$dataset_id)), n_units0 = nrow(E0p), n_units0_scope = nrow(E0), n_base0 = length(unique(E0$base_id)),
                       D0 = st0$D, D0_low = st0$D_low, D0_high = st0$D_high, share_q_identical = if (nrow(E0)) mean(E0$q_identical) else NA_real_,
                       share_within_1e9 = if (nrow(E0)) mean(abs(E0$d) <= 1e-9) else NA_real_, A0 = if (nrow(E0)) max(abs(E0$d)) else NA_real_)
    }
    # whole noise-floor set of the pair (all groups, rate levels, views), the alternative reading of "the pair's whole noise-floor set"
    fl$cell$A0_whole <- if (nrow(E0p)) max(abs(E0p$d)) else NA_real_
    fl$cell$share_q_identical_whole <- if (nrow(E0p)) mean(E0p$q_identical) else NA_real_
    fl$cell$share_within_1e9_whole <- if (nrow(E0p)) mean(abs(E0p$d) <= 1e-9) else NA_real_
    fl$pooled$A0_whole <- fl$cell$A0_whole; fl$pooled$share_q_identical_whole <- fl$cell$share_q_identical_whole; fl$pooled$share_within_1e9_whole <- fl$cell$share_within_1e9_whole
    floors[[pp]] <- fl
    info[[pp]]$acted <- list(n_ds_acted = cl_yes$n_ds_usable, n_base_acted = length(unique(u$base_id[u$acted %in% TRUE & u$E])), n_units_acted = cl_yes$n_units, label_acted = cl_yes$label)
    info[[pp]]$n_ds_acted_main <- sum(mc$acted %in% TRUE); info[[pp]]$n_base_acted_main <- length(unique(mc$base_id[mc$acted %in% TRUE]))
    info[[pp]]$n_ds_notacted_main <- sum(mc$acted %in% FALSE)
  }
}
cl_main <- Filter(function(x) x$stratum == "all", cells); names(cl_main) <- vapply(cl_main, function(x) x$pair, "")
# floor verdicts (4.3): pass when D0's interval is inside +-0.10 * gamma-hat and gamma's interval lies above 0; not measured passes on A0
verdict <- list()
for (pp in floor_pairs) {
  cm <- cl_main[[pp]]; fl <- floors[[pp]]
  src <- if (fl$cell$n_base0 >= MIN_BASE && !is.na(fl$cell$D0)) "cell" else if (!is.na(fl$pooled$D0)) "pooled" else "not measured"
  f <- if (src == "not measured") list(D0 = NA_real_, D0_low = NA_real_, D0_high = NA_real_, A0 = fl$pooled$A0, n_units0 = fl$pooled$n_units0) else fl[[src]]
  head_ok <- isTRUE(cm$gamma_low > 0)
  mar <- if (head_ok) MARGIN * cm$gamma else NA_real_
  v <- if (!head_ok) "not judged" else if (src == "not measured") (if (isTRUE(f$n_units0 >= 1) && isTRUE(f$A0 <= mar)) "pass" else "not measured") else (if (f$D0_low >= -mar && f$D0_high <= mar) "pass" else "fail")
  verdict[[pp]] <- list(source = src, f = f, margin = mar, floor = v, D0_inside_0p01 = if (src == "not measured") NA else (f$D0_low >= -0.01 && f$D0_high <= 0.01))
}
issued <- all(vapply(verdict, function(v) v$floor == "pass", NA))
lab5 <- vapply(main_pairs, function(p) cl_main[[p]]$label, "")
names(lab5) <- main_pairs
four <- lab5[floor_pairs]
outrow <- if (!issued) "not issued" else if (any(four == "better")) "1" else if (any(four == "worse")) "2" else if (all(four == "no change")) "3" else "4"

# ---- write -----------------------------------------------------------------------------------------------
wr <- function(rows, file) {
  nm <- unique(unlist(lapply(rows, names)))
  m <- do.call(rbind, lapply(rows, function(r) vapply(nm, function(k) { v <- r[[k]]; if (is.null(v) || !length(v)) "NA" else fmt(v)[1L] }, "")))
  utils::write.table(m, file.path(out_dir, file), sep = "\t", quote = FALSE, row.names = FALSE, col.names = nm)
}
wr(cells, "recompute_cells.tsv")
labrows <- lapply(main_pairs, function(pp) {
  cm <- cl_main[[pp]]; v <- verdict[[pp]]; ia <- info[[pp]]$acted
  c(list(pair = pp, group = "iso", arm = "oracle", rate_set = "lit1-3", stratum = "all", level = "all", label = cm$label,
         within_margin = isTRUE(cm$gamma_low > 0) && cm$D_low >= -MARGIN * cm$gamma && cm$D_high <= MARGIN * cm$gamma, headroom = isTRUE(cm$gamma_low > 0)),
    cm[c("D", "D_low", "D_high", "gamma", "gamma_low", "gamma_high", "ratio", "ratio_low", "ratio_high")],
    if (!is.null(v)) list(D0 = v$f$D0, D0_low = v$f$D0_low, D0_high = v$f$D0_high, D0_source = v$source, floor = v$floor, A0 = v$f$A0, margin = v$margin),
    list(n_base = cm$n_base, n_units = cm$n_units, label_wide = cm$label_wide),
    if (!is.null(ia)) list(n_ds_acted = ia$n_ds_acted, n_base_acted = ia$n_base_acted, label_acted = ia$label_acted),
    list(D_interval_degenerate = isTRUE(cm$D_low == cm$D_high)),
    list(issued = issued))
})
wr(labrows, "recompute_labels.tsv")
frows <- unlist(lapply(floor_pairs, function(pp) lapply(c("cell", "pooled"), function(sc) { f <- floors[[pp]][[sc]]; c(f, list(margin = verdict[[pp]]$margin, floor = verdict[[pp]]$floor, D0_inside_0p01 = verdict[[pp]]$D0_inside_0p01, used = verdict[[pp]]$source == sc)) })), recursive = FALSE)
wr(frows, "recompute_floor.tsv")
orow <- c(setNames(as.list(lab5), paste0("label_", main_pairs)), setNames(lapply(floor_pairs, function(p) verdict[[p]]$floor), paste0("floor_", floor_pairs)),
          list(issued = issued, outcome_row = outrow, also_worse = paste(names(lab5)[lab5 == "worse"], collapse = ",")),
          unlist(lapply(floor_pairs, function(p) setNames(list(info[[p]]$acted$n_ds_acted, info[[p]]$acted$n_base_acted, info[[p]]$acted$label_acted, isTRUE(cl_main[[p]]$D_low == cl_main[[p]]$D_high)),
                                                           paste0(c("n_ds_acted_", "n_base_acted_", "label_acted_", "D_interval_degenerate_"), p))), recursive = FALSE))
wr(list(orow), "recompute_outcome.tsv")
cat("recompute: labels", paste(names(lab5), lab5, sep = "=", collapse = " "), "; floors", paste(floor_pairs, vapply(verdict, function(v) v$floor, ""), sep = "=", collapse = " "), "; issued", issued, "; outcome", outrow, "\n")
