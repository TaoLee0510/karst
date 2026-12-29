# kn_ua_s1_report_tab_Ver2.R | line UA, step 1.7s, version 2 (one column head changed; rows of the gap report by rate and day added). Fills the text templates of the report and of the G1 note
# with numbers read from the score tables. Numbers are formatted here, never changed.
# Usage: Rscript R/kn_ua_s1_report_tab_Ver2.R <template.md> <output.md>     (working folder = STUDY)
options(stringsAsFactors = FALSE, warn = 2)
arg <- commandArgs(TRUE); stopifnot(length(arg) == 2L)
S <- "results_local/ua/ua_s1_20261225/score"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
MAN <- c(forecast = "4e8abe57b5ab3867c560d7f4fbbf95fa4e6bdf04eed4cf9e674999e2f69e2730",
         axis1 = "6ac806ae53c95f47e807223b18c1261a588575647e1cd3b8f6da3cdf709fc49f")
rd <- function(f) read.delim(f, check.names = FALSE, quote = "", na.strings = "NA")
for (d in names(MAN)) {
  m <- file.path(S, d, "ua_manifest.tsv"); stopifnot(sha(m) == MAN[[d]])
  t <- rd(m); for (i in seq_len(nrow(t))) stopifnot(sha(file.path(S, d, t$file[i])) == t$sha256[i])
}
F <- function(x) rd(file.path(S, "forecast", x)); A <- function(x) rd(file.path(S, "axis1", x))
key <- function(t, cols) { t$.k <- do.call(paste, c(t[cols], sep = "|")); stopifnot(!anyDuplicated(t$.k)); t }
ik <- c("set", "cell", "nodes", "arm", "rates", "quantity")
TB <- list(
  part2 = key(F("ua_part2.tsv"), c("set", "reading")),
  ratio = key(F("ua_part2_g0_over_f0.tsv"), c("set", "reading")),
  nonv  = key(F("ua_part2_non_viable.tsv"), "set"),
  part3 = key(F("ua_part3.tsv"), c("set", "comparison")),
  p3n   = key(F("ua_part3_counts.tsv"), "set"),
  split = key(F("ua_coupled_old15_split.tsv"), "reading"),
  equal = key(F("ua_coupled_old15_equal_levels.tsv"), "reading"),
  comp  = key(F("ua_coupled_old15_compare.tsv"), c("reading", "comparison")),
  bins  = key(F("ua_part5_bins.tsv"), c("set", "reading", "quantity")),
  des   = key(F("ua_part5_design.tsv"), c("set", "reading", "quantity")),
  kh    = key(F("kh/ua_kh.tsv"), c("set", "reading", "quantity", "of_a_base")),
  khr   = key(F("kh/ua_kh_ratio.tsv"), c("set", "reading")),
  khl   = key(F("kh/ua_kh_left_out.tsv"), c("set", "reading")),
  fail  = key(F("ua_failures.tsv"), "member"),
  rows  = key(F("ua_part7_rows.tsv"), c("row", "set")),
  rule  = key(A("ua_item2_rule.tsv"), "set"),
  cnt   = key(A("ua_counts.tsv"), c("what", "group")),
  i6b   = key(A("ua_item6_beside.tsv"), ik))
for (i in 1:6) TB[[paste0("i", i)]] <- key(A(sprintf("ua_item%d.tsv", i)), ik)

# ---- number formats -------------------------------------------------------------------------------
fmt1 <- function(x, f) {
  if (is.na(x)) return("no value")
  d <- as.integer(substr(f, 2, 2)); k <- substr(f, 1, 1)
  if (k == "n") return(format(x, big.mark = ",", scientific = FALSE, trim = TRUE))
  if (k == "p") x <- 100 * x
  s <- sprintf(if (k == "s") "%+.*f" else "%.*f", d, x)
  sub("-", "\u2212", s, fixed = TRUE)
}
row1 <- function(tab, k) { t <- TB[[tab]]; r <- t[t$.k == k, ]; if (nrow(r) != 1L) stop("row not found: ", tab, " ", k); r }
V <- function(tab, k, col, f = "n0") { r <- row1(tab, k); stopifnot(col %in% names(r)); x <- r[[col]]
  if (is.character(x)) x else fmt1(x, f) }
lims <- function(r, col) {
  if (paste0(col, "_lo") %in% names(r)) return(c(r[[paste0(col, "_lo")]], r[[paste0(col, "_hi")]]))
  if (col == "mean_gap") return(c(r$gap_lo, r$gap_hi))
  stopifnot(col %in% c("D", "median")); c(r$lo, r$hi)
}
CI <- function(tab, k, col, f) { l <- lims(row1(tab, k), col); if (anyNA(l)) "[no interval]" else sprintf("[%s, %s]", fmt1(l[1], f), fmt1(l[2], f)) }
IV <- function(tab, k, col = "median", f = "u3") { r <- row1(tab, k); if (is.na(r[[col]])) return("no value"); paste(fmt1(r[[col]], f), CI(tab, k, col, f)) }
hd <- function(...) { h <- c(...); paste0("| ", paste(h, collapse = " | "), " |\n| ", paste(rep("---", length(h)), collapse = " | "), " |") }
ln <- function(...) paste0("| ", paste(c(...), collapse = " | "), " |")
tb <- function(h, rows) paste(c(hd(h), rows), collapse = "\n")

SN <- c(own_pool3 = "Own landscapes", cpl_old15 = "Coupled landscapes together",
        "bg-G" = "Controls A", "bg-MG" = "Controls B",
        pilot_own_pool3 = "Own landscapes", pilot_cpl_old15 = "Coupled landscapes",
        "pilot_bg-G" = "Controls A", "pilot_bg-MG" = "Controls B",
        cpl_str_old = "Coupling: strongest", cpl_m0p50_old = "Coupling set at \u22120.50", cpl_m0p25_old = "Coupling set at \u22120.25",
        cpl_p0p00_old = "Coupling set at 0", cpl_p0p25_old = "Coupling set at +0.25",
        edge_own = "Own landscapes", edge_cpl = "Coupled landscapes")
RN <- c(main = "all days", day11 = "day 11", day26 = "day 26", day70 = "day 70", event_free = "without a driver event",
        event_with = "with a driver event", sim_abm_karst = "KARST's simulator", sim_abm_alfak = "alfak's simulator",
        "p2:main" = "all", "p2:int11" = "11-day interval", "p2:int26" = "26-day interval", "p2:int70" = "70-day interval",
        "p2:day11" = "forecast day 11", "p2:day26" = "forecast day 26", "p2:day70" = "forecast day 70",
        below1 = "below 1", "1to3" = "1 to 3", above3 = "above 3")
LV <- c("lit1-3" = "three rates", lit1 = "rate 1.1e-4", lit2 = "rate 4.9e-4", lit3 = "rate 2.2e-3", r1 = "lowest rate")
AN <- c(oracle = "true rate", default = "default rate", both = "the two are one")
WD <- c(ahead = "ahead, size open", behind = "behind, size open", "not separated from 10%" = "not separated from 10% (not known)",
        "not shown to differ" = "not shown to differ (not known)", "not decided" = "not decided (not known)")
wd <- function(w) if (is.na(w) || w == "") "" else if (w %in% names(WD)) WD[[w]] else w
P4 <- c("pilot_own_pool3", "pilot_cpl_old15", "pilot_bg-G", "pilot_bg-MG")

# ---- tables of the text ---------------------------------------------------------------------------
T_first <- function() tb(c("Pilot set", "Bases", "Data sets", "Neutral's lead, nat per cell", "Growth level, %", "Word for the level", "Karyotypes missing from the map, %", "Relative fitness values, %"),
  sapply(P4, function(s) { k <- paste0(s, "|p2:main"); ln(SN[[s]], V("part2", k, "n_bases"), V("part2", paste0(s, "|p2:day11"), "n_units"), IV("part2", k, "mean_gap"),
    IV("part2", k, "share_level", "p1"), paste0("**", wd(row1("part2", k)$word), "**"), IV("part2", k, "share_support", "p1"), IV("part2", k, "share_values", "p1")) }))
T_p2nat <- function(sets, reads) tb(c("Pilot set", "Reading", "Units", "Bases", "Neutral's lead", "Growth level", "Karyotypes missing", "Relative values"),
  unlist(lapply(sets, function(s) sapply(reads, function(r) { k <- paste0(s, "|", r); ln(SN[[s]], RN[[r]], V("part2", k, "n_units"), V("part2", k, "n_bases"),
    IV("part2", k, "mean_gap", "s3"), IV("part2", k, "mean_level", "s3"), IV("part2", k, "mean_support", "s3"), IV("part2", k, "mean_values", "s3")) }))))
T_ratio <- function() tb(c("Pilot set", "11-day interval", "26-day interval", "70-day interval", "Bases"),
  sapply(P4, function(s) ln(SN[[s]], sapply(c("p2:int11", "p2:int26", "p2:int70"), function(r) IV("ratio", paste0(s, "|", r), "median", "u2")),
    paste(sapply(c("p2:int11", "p2:int26", "p2:int70"), function(r) V("ratio", paste0(s, "|", r), "n_bases")), collapse = ", "))))
T_part3 <- function() tb(c("Landscapes", "Units", "Bases", "Repair minus neutral", "Repair minus the forecast from the true landscape"),
  sapply(c("edge_own", "edge_cpl"), function(s) { a <- paste0(s, "|Kedge-N"); b <- paste0(s, "|Kedge-T")
    ln(SN[[s]], V("part3", a, "n_units"), V("part3", a, "n_bases"), paste(IV("part3", a, "median", "s3"), row1("part3", a)$word), paste(IV("part3", b, "median", "s3"), row1("part3", b)$word)) }))
RD <- c("main", "day11", "day26", "day70", "event_free", "event_with", "sim_abm_karst", "sim_abm_alfak")
T_split <- function(rd = RD, eq = TRUE) tb(c("Reading", "Bases", "Gap, nat per cell", "Starting cells lost, %", "Cells lost on the way, %", "Wrong fitness values, %", "Reach, %", "Word"),
  c(sapply(rd, function(r) ln(RN[[r]], V("split", r, "n_bases"), IV("split", r, "mean_gap"), IV("split", r, "share_a", "p1"), IV("split", r, "share_b", "p1"), IV("split", r, "share_c", "p1"), IV("split", r, "share_ab", "p1"), wd(row1("split", r)$word))),
    if (eq) ln("all days, equal weight per strength", V("equal", "main", "n_bases"), IV("equal", "main", "mean_gap"), IV("equal", "main", "share_a", "p1"), IV("equal", "main", "share_b", "p1"), IV("equal", "main", "share_c", "p1"), IV("equal", "main", "share_ab", "p1"), "no word by the spec")))
cw <- function(r, c0) { k <- paste0(r, "|", c0); trimws(paste(IV("comp", k, "D", "s3"), wd(row1("comp", k)$word))) }
T_comp <- function(rd = RD) tb(c("Reading", "Median gap", "Repair minus default KARST", "Repair minus neutral", "KARST's values minus equal fitness, same map"),
  sapply(rd, function(r) ln(RN[[r]], IV("comp", paste0(r, "|Kfill-K"), "gamma"), cw(r, "Kfill-K"), cw(r, "Kfill-N"), cw(r, "K-Nmap"))))
T_bins <- function(sets) tb(c("Landscape set", "Forecast day over training interval", "Units", "Gap", "Repair minus default KARST", "Repair minus neutral", "KARST's values minus equal fitness, same map"),
  unlist(lapply(sets, function(s) sapply(c("below1", "1to3", "above3"), function(b) { k <- function(q) paste0(s, "|p5:bin:", b, "|", q)
    ln(SN[[s]], RN[[b]], V("bins", k("T-K"), "n_units"), IV("bins", k("T-K"), "median", "s3"), IV("bins", k("Kfill-K"), "median", "s3"), IV("bins", k("Kfill-N"), "median", "s3"), IV("bins", k("K-Nmap"), "median", "s3")) }))))
T_grid <- function(sets, q) tb(c("Landscape set", "Training interval", "Depth 1", "Depth 2", "Depth 3"),
  unlist(lapply(sets, function(s) sapply(1:3, function(i) ln(SN[[s]], paste(c(11, 26, 70)[i], "days"), sapply(1:3, function(d) IV("des", sprintf("%s|p5:design:T2-i%d-d%d|%s", s, i, d, q), "median", "s3")))))))
T_kh <- function(sets) tb(c("Landscape set", "Forecast day", "Units", "Left out", "KARST's values, nat", "Equal values, nat", "Ratio, KARST over equal", "True cells on KARST's map, %"),
  unlist(lapply(sets, function(s) sapply(c("day11", "day26", "day70"), function(d) { k <- paste0(s, "|kh:", d)
    ln(SN[[s]], sub("day", "", d), V("khr", k, "n_units"), V("khl", k, "n_left_out_fewer_than_2"), IV("kh", paste0(k, "|Kh_K|mean"), "median", "u1"), IV("kh", paste0(k, "|Kh_N_on_K|mean"), "median", "u1"),
       IV("khr", k, "median", "u2"), IV("kh", paste0(k, "|C_K|mean"), "median", "p0")) }))))

# ---- items ----------------------------------------------------------------------------------------
IK <- function(s, cell, nodes, arm, rate, q) paste(s, cell, nodes, arm, rate, q, sep = "|")
ROWS <- list(c("own_pool3", "oracle", "lit1-3"), c("own_pool3", "oracle", "lit1"), c("own_pool3", "oracle", "lit2"), c("own_pool3", "oracle", "lit3"),
  c("cpl_old15", "oracle", "lit2"), c("bg-G", "oracle", "lit1-3"), c("bg-MG", "oracle", "lit1-3"),
  c("own_pool3", "default", "lit1-3"), c("cpl_old15", "default", "lit2"), c("own_pool3", "both", "r1"))
ALLROWS <- c(list(c("own_pool3", "oracle", "lit1-3")), unlist(lapply(c("own_pool3", "bg-G", "bg-MG"), function(s) c(
  if (s != "own_pool3") list(c(s, "oracle", "lit1-3")), lapply(c("lit1", "lit2", "lit3"), function(r) c(s, "oracle", r)),
  lapply(c("lit1-3", "lit1", "lit2", "lit3"), function(r) c(s, "default", r)), list(c(s, "both", "r1")))), recursive = FALSE),
  list(c("cpl_old15", "oracle", "lit2"), c("cpl_old15", "default", "lit2")))
nm <- function(r) c(SN[[r[1]]], paste0(LV[[r[3]]], if (r[2] != "both") paste0("; fit with the ", AN[[r[2]]]) else "; one fit"))
itab <- function(tab, rows, spec, nodes, n0) tb(c("Landscape set", "Rate; fit", "Bases", names(spec)),
  sapply(rows, function(r) { k <- function(x) IK(r[1], x[1], nodes, r[2], r[3], x[2])
    ln(nm(r), V(tab, k(n0), "n_bases"), sapply(spec, function(x) IV(tab, k(x), "median", x[3]))) }))
S1 <- list("Dropped, % of karyotypes with cells" = c("counted", "share_dropped", "p1"), "Their % of the squared error there" = c("counted", "share_sqerr", "p1"),
  "Their error over that of equal values" = c("counted", "rmse_rel_zero", "u2"), "Dropped, % of all karyotypes scored" = c("allnodes", "share_dropped", "p1"), "Their % of all squared error" = c("allnodes", "share_sqerr", "p1"))
T_i1 <- function(rows = ROWS) itab("i1", rows, S1, "bench", c("counted", "share_dropped"))
S2 <- list("Dropped, % of the starting cells off the map" = c("all", "share_dropped_of_off_map", "p1"), "Dropped and off the map, % of all starting cells" = c("all", "share_dropped_off_of_all_start", "p1"),
  "Spread of their true rates, times 70 days" = c("all", "sd_true_rate_x70", "u1"))
T_i2 <- function(rows = ROWS) itab("i2", rows, S2, "bench", c("all", "share_dropped_of_off_map"))
S4 <- list("Their % of all large-step size" = c("all", "size_share_abs", "p1"), "Recovery at steps with a late major" = c("all", "r_large_risen_end", "u2"),
  "Recovery at the other large steps" = c("all", "r_large_other", "u2"), "Other minus late" = c("all", "deficit_other_minus_risen", "s3"))
T_i4 <- function(rows = ROWS, nodes = "study") itab("i4", rows, S4, nodes, c("all", "size_share_abs"))
CL <- c(far0 = "0 cells", far1 = "1 cell", "far2-4" = "2 to 4", "far5-19" = "5 to 19", "far20+" = "20 or more")
T_i5 <- function(rows, q, f, nodes = "study") tb(c("Landscape set", "Rate; fit", CL),
  sapply(rows, function(r) ln(nm(r), sapply(names(CL), function(cl) { k <- IK(r[1], cl, nodes, r[2], r[3], q); x <- row1("i5", k); paste0(IV("i5", k, "median", f), " (", x$n_bases, ")") }))))
T_i3 <- function(rows, nodes = "study", loose = FALSE) tb(c("Landscape set", "Rate; fit", "Side opposite an event: units; bases", "Wrongly low, %", "Wrong sign, %", "All one-sided steps: units; bases", "Wrongly low, %", "Wrong sign, %", if (loose) c("Event, loose reading: units; bases", "Wrongly low, %", "Wrong sign, %")),
  sapply(rows, function(r) { g <- function(cell) { ks <- sapply(c("wrongly_low", "wrong_sign"), function(q) IK(r[1], cell, nodes, r[2], r[3], q))
      if (!all(ks %in% TB$i3$.k)) return(c("not defined", "", ""))
      f <- function(k) { x <- row1("i3", k); if (x$n_units == 0) "no unit" else paste0(IV("i3", k, "median", "p1")) }
      x <- row1("i3", ks[1]); y <- row1("i3", ks[2])
      c(paste0(fmt1(x$n_units, "n0"), "; ", x$n_bases), f(ks[1]), if (y$n_units == 0) "no unit" else paste0(f(ks[2]), " (", fmt1(y$n_units, "n0"), "; ", y$n_bases, ")")) }
    ln(nm(r), g("event"), g("onesided"), if (loose) g("event_loose")) }))
I6R <- list(c("own_pool3", "oracle", "lit1"), c("own_pool3", "oracle", "lit2"), c("own_pool3", "oracle", "lit3"), c("cpl_old15", "oracle", "lit2"),
  c("own_pool3", "default", "lit1"), c("own_pool3", "default", "lit2"), c("own_pool3", "default", "lit3"), c("cpl_old15", "default", "lit2"), c("own_pool3", "both", "r1"))
C6 <- c("int11:cells" = "11 d, with cells", "int26:cells" = "26 d, with cells", "int70:cells" = "70 d, with cells", "int11:nocells" = "11 d, no cells", "int26:nocells" = "26 d, no cells", "int70:nocells" = "70 d, no cells")
T_i6 <- function(rows = I6R) tb(c("Landscape set", "Rate; fit", "Bases", C6), sapply(rows, function(r) { nb <- sapply(names(C6), function(cl) row1("i6", IK(r[1], cl, "bench", r[2], r[3], "median_step_error"))$n_bases)
  ln(nm(r), if (length(unique(nb)) == 1) nb[1] else paste(range(nb), collapse = " to "), sapply(names(C6), function(cl) IV("i6", IK(r[1], cl, "bench", r[2], r[3], "median_step_error"), "median", "s3"))) }))
T_i6b <- function(rows) tb(c("Landscape set", "Rate; fit", "11 days", "26 days", "70 days"), sapply(rows, function(r) ln(nm(r), sapply(c("int11", "int26", "int70"), function(cl) IV("i6b", IK(r[1], cl, "bench", r[2], r[3], "two_beta_interval_f0"), "median", "u4")))))
ALL6 <- unlist(lapply(c("own_pool3", "bg-G", "bg-MG"), function(s) c(lapply(c("lit1", "lit2", "lit3"), function(r) c(s, "oracle", r)), lapply(c("lit1", "lit2", "lit3"), function(r) c(s, "default", r)), list(c(s, "both", "r1")))), recursive = FALSE)
ALL6 <- c(ALL6, list(c("cpl_old15", "oracle", "lit2"), c("cpl_old15", "default", "lit2")))

# ---- appendix tables of part 5 --------------------------------------------------------------------
S7 <- c("own_pool3", "cpl_old15", "cpl_str_old", "cpl_m0p50_old", "cpl_m0p25_old", "cpl_p0p00_old", "cpl_p0p25_old")
QS <- c(a = "Starting cells lost", b = "Lost on the way", c = "Wrong values", "T-K" = "Gap", "K-N" = "Default KARST minus neutral", "K-Nmap" = "KARST's values minus equal, same map", "Kfill-K" = "Repair minus default KARST", "Kfill-N" = "Repair minus neutral")
QP <- c(gap = "Neutral's lead", level_part = "Growth level", support_part = "Karyotypes missing", values_part = "Relative values")
A5 <- function(tab, sets, reads, qs, lab) tb(c("Set", "Reading", "Units", "Bases", qs), unlist(lapply(sets, function(s) sapply(reads, function(r) { k <- function(q) paste(s, r, q, sep = "|")
  if (!(k(names(qs)[1]) %in% TB[[tab]]$.k)) return(ln(SN[[s]], lab[[r]], "none", "none", rep("no value", length(qs))))
  ln(SN[[s]], lab[[r]], V(tab, k(names(qs)[1]), "n_units"), V(tab, k(names(qs)[1]), "n_bases"), sapply(names(qs), function(q) IV(tab, k(q), "median", "s3"))) }))))
BR <- c("p5:bin:below1" = "below 1", "p5:bin:1to3" = "1 to 3", "p5:bin:above3" = "above 3")
DR <- setNames(paste0(rep(c(11, 26, 70), each = 3), " days, depth ", 1:3), sprintf("p5:design:T2-i%d-d%d", rep(1:3, each = 3), 1:3))
KR <- c("kh:day11" = "day 11", "kh:day26" = "day 26", "kh:day70" = "day 70", "kh:bin:below1" = "below 1", "kh:bin:1to3" = "1 to 3", "kh:bin:above3" = "above 3")
T_khall <- function() tb(c("Set", "Reading", "Units", "Bases", "KARST's values", "Equal, same map", "Repair's map", "Equal, repair's map", "Neutral's map", "Ratio", "Cells on KARST's map, %", "on the repair's, %", "on neutral's, %"),
  unlist(lapply(S7, function(s) sapply(names(KR), function(r) { k <- paste0(s, "|", r); g <- function(q, f) IV("kh", paste(k, q, "mean", sep = "|"), "median", f)
    ln(SN[[s]], KR[[r]], V("khr", k, "n_units"), V("khr", k, "n_bases"), g("Kh_K", "u1"), g("Kh_N_on_K", "u1"), g("Kh_fill", "u1"), g("Kh_N_on_fill", "u1"), g("Kh_N", "u1"), IV("khr", k, "median", "u2"), g("C_K", "p0"), g("C_fill", "p0"), g("C_N", "p0")) }))))
T_compall <- function() tb(c("Reading", "Cost of reach, all values equal", "True values minus equal fitness, same map"), sapply(RD, function(r) ln(RN[[r]], cw(r, "N-Nmap"), cw(r, "Tmap-Nmap"))))

# ---- rows of gate G1, from the words of the tables and of the gap report; compared with the scorer's ---
GAPREP <- readLines("report/REP_L2d_gap_Ver2.md", encoding = "UTF-8")
gapown <- function() { l <- grep("^\\| Own landscapes \\| 1\\.291", GAPREP, value = TRUE)[1]; trimws(strsplit(sub("^\\|", "", l), "|", fixed = TRUE)[[1]]) }
GO <- function(i) gsub("**", "", gapown()[i], fixed = TRUE)   # 2 gap, 3 reach %, 4 word, 5 repair-default, 6 repair-neutral, 7 values
# row of the gap report for own landscapes by rate or day (sections 2.2 and 2.3): "reach [interval] %, word"
GR <- function(lab) { l <- grep(paste0("| Own landscapes | ", lab, " |"), GAPREP, value = TRUE, fixed = TRUE)[1]
  z <- trimws(strsplit(sub("^\\|", "", l), "|", fixed = TRUE)[[1]]); stopifnot(length(z) == 9L, z[1] == "Own landscapes", z[2] == lab)
  paste0(z[8], " %, \"", z[9], "\"") }
kword <- function(x) trimws(sub("^.*\\]", "", x))
g1 <- function() {
  w <- list(own_pool3 = c(GO(4), kword(GO(5))), cpl_old15 = c(row1("split", "main")$word, row1("comp", "main|Kfill-K")$word))
  lv <- sapply(c("pilot_own_pool3", "pilot_cpl_old15"), function(s) row1("part2", paste0(s, "|p2:main"))$word)
  h <- lapply(w, function(x) c(x[1] == "mainly reach" && x[2] == "better", x[1] == "mainly reach" && x[2] %in% c("no difference", "worse", "behind"), x[1] == "mainly values", x[1] == "both, not separated"))
  list(w = w, h = h, r5 = lv == "above 10%", r6 = c(row1("rule", "own_pool3")$median, row1("rule", "cpl_old15")$median) >= 0.10)
}
HOLD <- function(s, i) if (G$h[[s]][i]) "**yes**" else "no"   # for the note
G <- g1(); yn <- function(x) if (x) "yes" else "no"
rn <- c("1 lost cells, repair helps", "2 lost cells, repair does not help", "3 values", "4 both")
for (s in names(G$h)) for (i in 1:4) stopifnot(row1("rows", paste0(rn[i], "|", s))$holds == yn(G$h[[s]][i]),
  row1("rows", paste0(rn[i], "|", s))$told == sprintf("split word: %s; Kfill against K: %s", G$w[[s]][1], G$w[[s]][2]))
stopifnot(row1("rows", "5 level matters|pilot_own_pool3 or pilot_cpl_old15")$holds == yn(any(G$r5)), row1("rows", "6 F1c enters|own_pool3 or cpl_old15")$holds == yn(any(G$r6)))
cat("rows of gate G1: worked out again from the words, equal to ua_part7_rows.tsv (holds and told)\n")

# ---- fill -----------------------------------------------------------------------------------------
x <- paste(readLines(arg[1], encoding = "UTF-8"), collapse = "\n")
repeat { m <- regexpr("(?s)\\{\\{.*?\\}\\}", x, perl = TRUE); if (m < 0) break
  e <- substr(x, m + 2, m + attr(m, "match.length") - 3); v <- eval(parse(text = e)); stopifnot(length(v) == 1L)
  x <- paste0(substr(x, 1, m - 1), v, substr(x, m + attr(m, "match.length"), nchar(x))) }
con <- file(arg[2], open = "wb"); writeBin(charToRaw(enc2utf8(paste0(x, "\n"))), con); close(con)
cat("written:", arg[2], sha(arg[2]), "\n")
