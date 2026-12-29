# UA_1.8 round 2: as kn_ua_s1_report_check.R; the report and the note are arguments 1 and 2.
args <- commandArgs(trailingOnly = TRUE); stopifnot(length(args) == 2)
# against the score tables S. Base R only. Run from the study folder. Writes nothing.
S <- "results_local/ua/ua_s1_20261225/score/"
rd <- function(f) read.delim(paste0(S, f), check.names = FALSE, quote = "", stringsAsFactors = FALSE)
P2 <- rd("forecast/ua_part2.tsv"); G0 <- rd("forecast/ua_part2_g0_over_f0.tsv")
P3 <- rd("forecast/ua_part3.tsv"); P3C <- rd("forecast/ua_part3_counts.tsv")
SP <- rd("forecast/ua_coupled_old15_split.tsv"); EQ <- rd("forecast/ua_coupled_old15_equal_levels.tsv")
CM <- rd("forecast/ua_coupled_old15_compare.tsv")
BI <- rd("forecast/ua_part5_bins.tsv"); DE <- rd("forecast/ua_part5_design.tsv")
KH <- rd("forecast/kh/ua_kh.tsv"); KR <- rd("forecast/kh/ua_kh_ratio.tsv"); KL <- rd("forecast/kh/ua_kh_left_out.tsv")
IT <- lapply(setNames(1:6, 1:6), function(i) rd(sprintf("axis1/ua_item%d.tsv", i)))
IB <- rd("axis1/ua_item6_beside.tsv")

lines <- readLines(args[1], encoding = "UTF-8")
isT <- startsWith(lines, "|")
g <- rle(isT); e <- cumsum(g$lengths); s <- e - g$lengths + 1
tabs <- Map(function(a, b) list(at = a, rows = lapply(lines[a:b], function(l) {
  x <- strsplit(sub("^\\|", "", l), "|", fixed = TRUE)[[1]]; trimws(x) })), s[g$values], e[g$values])
norm <- function(x) gsub("\u2212", "-", x)
nums <- function(x) { x <- norm(x); x <- gsub("(?<=\\d),(?=\\d{3})", "", x, perl = TRUE)
  regmatches(x, gregexpr("[-+]?\\d+(\\.\\d+)?", x))[[1]] }
res <- list(); bad <- character()
# printed cell against a vector of source values (NA = nothing printed for it)
chk <- function(tab, row, col, cell, val, txt = NULL) {
  val <- val[!is.na(val)]; p <- nums(cell)
  ok <- length(p) == length(val)
  if (ok && length(p)) { d <- ifelse(grepl("\\.", p), nchar(sub("^[^.]*\\.?", "", p)), 0)
    ok <- all(abs(as.numeric(p) - val) <= 0.5 * 10^-d + 1e-9) }
  if (!is.null(txt)) ok <- ok && all(vapply(txt, function(t) grepl(t, cell, fixed = TRUE), TRUE))
  k <- as.character(tab)
  if (is.null(res[[k]])) res[[k]] <<- c(n = 0, cells = 0, bad = 0)
  res[[k]] <<- res[[k]] + c(length(p), 1, !ok)
  if (!ok) bad <<- c(bad, sprintf("line %d col %d: printed [%s] source [%s] %s", tabs[[tab]]$at + row - 1, col, cell,
    paste(signif(val, 6), collapse = " "), paste(txt, collapse = "/")))
}
one <- function(d, ...) { a <- list(...); k <- rep(TRUE, nrow(d)); for (n in names(a)) k <- k & d[[n]] == a[[n]]
  if (sum(k) > 1) stop("more than one row: ", paste(a, collapse = " ")); d[k, , drop = FALSE] }
setcode <- function(x) {
  m <- c("Own landscapes" = "own_pool3", "Coupled landscapes" = "cpl_old15", "Coupled landscapes together" = "cpl_old15",
    "Coupled" = "cpl_old15", "Controls A" = "bg-G", "Controls B" = "bg-MG", "Coupling: strongest" = "cpl_str_old",
    "Coupling set at \u22120.50" = "cpl_m0p50_old", "Coupling set at \u22120.25" = "cpl_m0p25_old",
    "Coupling set at 0" = "cpl_p0p00_old", "Coupling set at +0.25" = "cpl_p0p25_old")
  r <- unname(m[x]); if (is.na(r)) stop("set ", x); r }
rdg <- function(x) {
  if (x %in% c("all", "all days")) return("main")
  if (grepl("-day interval$", x)) return(paste0("int", sub("-.*", "", x)))
  if (grepl("day \\d+$", x)) return(paste0("day", sub(".*day ", "", x)))
  m <- c("without a driver event" = "event_free", "with a driver event" = "event_with",
    "KARST's simulator" = "sim_abm_karst", "alfak's simulator" = "sim_abm_alfak"); unname(m[x]) }
bn <- function(x) c("below 1" = "p5:bin:below1", "1 to 3" = "p5:bin:1to3", "above 3" = "p5:bin:above3")[[x]]
ci <- function(r, v = "median", m = 1) { if (nrow(r) != 1) stop("no row"); m * c(r[[v]], r$lo, r$hi) }
ivl <- function(x, col, m = 1) m * c(x[[col]], x[[paste0(col, "_lo")]], x[[paste0(col, "_hi")]])
shr <- function(x, col) 100 * c(x[[paste0("share_", col)]], x[[paste0("share_", col, "_lo")]], x[[paste0("share_", col, "_hi")]])
mn <- function(x, col) c(x[[paste0("mean_", col)]], x[[paste0("mean_", col, "_lo")]], x[[paste0("mean_", col, "_hi")]])
units_p2 <- function(set, r) one(P2, set = set, reading = paste0("p2:", r))$n_units

for (ti in seq_along(tabs)) {
  T <- tabs[[ti]]$rows; h <- T[[1]]; at <- tabs[[ti]]$at; body <- T[-(1:2)]
  sec <- tail(grep("^##", lines[1:at], value = TRUE), 1)
  for (i in seq_along(body)) {
    r <- body[[i]]; row <- i + 2; C <- function(j, val, txt = NULL) chk(ti, row, j, r[j], val, txt)
    if (h[1] == "Pilot set" && h[2] == "Bases") {                       # first page
      set <- paste0("pilot_", setcode(r[1])); x <- one(P2, set = set, reading = "p2:main")
      C(2, x$n_bases); C(3, units_p2(set, "day11")); C(4, c(x$mean_gap, x$gap_lo, x$gap_hi))
      C(5, shr(x, "level")); C(6, if (grepl("not sep", x$word)) 10 else 10, x$word)
      C(7, shr(x, "support")); C(8, shr(x, "values"))
    } else if (h[1] == "Pilot set" && h[2] == "Reading" && length(h) == 8) {   # three parts, nat
      set <- paste0("pilot_", setcode(r[1])); x <- one(P2, set = set, reading = paste0("p2:", rdg(r[2])))
      C(3, x$n_units); C(4, x$n_bases)
      v <- function(c1) c(x[[paste0("mean_", c1)]], x[[paste0("mean_", c1, if (c1 == "gap") "" else "", "_lo")]], x[[paste0("mean_", c1, "_hi")]])
      C(5, c(x$mean_gap, x$gap_lo, x$gap_hi)); C(6, v("level")); C(7, v("support")); C(8, v("values"))
    } else if (h[1] == "Pilot set" && h[2] == "11-day interval") {
      set <- paste0("pilot_", setcode(r[1]))
      y <- lapply(c(11, 26, 70), function(k) one(G0, set = set, reading = paste0("p2:int", k)))
      for (j in 1:3) C(j + 1, c(y[[j]]$median, y[[j]]$lo, y[[j]]$hi))
      C(5, sapply(y, `[[`, "n_bases"))
    } else if (h[1] == "Landscapes") {
      set <- if (startsWith(r[1], "Own")) "edge_own" else "edge_cpl"
      a <- one(P3, set = set, comparison = "Kedge-N"); b <- one(P3, set = set, comparison = "Kedge-T")
      C(2, a$n_units); C(3, a$n_bases); C(4, c(a$median, a$lo, a$hi), a$word); C(5, c(b$median, b$lo, b$hi), b$word)
    } else if (h[1] == "Reading" && h[2] == "Bases") {                  # split
      eq <- grepl("equal weight", r[1])
      x <- if (eq) EQ else one(SP, reading = rdg(r[1]))
      C(2, x$n_bases); C(3, c(x$mean_gap, x$gap_lo, x$gap_hi))
      for (j in 4:7) C(j, shr(x, c("a", "b", "c", "ab")[j - 3]))
      if (!eq) C(8, numeric(), x$word)
    } else if (h[1] == "Reading" && h[2] == "Median gap") {
      y <- one(CM, reading = rdg(r[1]), comparison = "Kfill-K")
      C(2, c(y$gamma, y$gamma_lo, y$gamma_hi))
      for (j in 3:5) { z <- one(CM, reading = rdg(r[1]), comparison = c("Kfill-K", "Kfill-N", "K-Nmap")[j - 2])
        w <- if (z$word == "ahead") "ahead, size open" else if (z$word == "behind") "behind, size open" else z$word
        C(j, c(z$D, z$lo, z$hi), w) }
    } else if (h[1] == "Reading" && startsWith(h[2], "Cost of reach")) {
      for (j in 2:3) { z <- one(CM, reading = rdg(r[1]), comparison = c("N-Nmap", "Tmap-Nmap")[j - 1]); C(j, c(z$D, z$lo, z$hi)) }
    } else if (h[1] == "Landscape set" && h[2] == "Training interval") {
      set <- setcode(r[1]); int <- c("11 days" = 1, "26 days" = 2, "70 days" = 3)[[r[2]]]
      for (d in 1:3) C(2 + d, ci(one(DE, set = set, reading = sprintf("p5:design:T2-i%d-d%d", int, d), quantity = "Kfill-N")))
    } else if (h[1] == "Landscape set" && h[2] == "Forecast day") {
      set <- setcode(r[1]); rr <- paste0("kh:day", r[2])
      q <- function(n) one(KH, set = set, reading = rr, quantity = n, of_a_base = "mean")
      C(3, q("Kh_K")$n_units); C(4, one(KL, set = set, reading = rr)$n_left_out_fewer_than_2)
      C(5, ci(q("Kh_K"))); C(6, ci(q("Kh_N_on_K"))); C(7, ci(one(KR, set = set, reading = rr))); C(8, ci(q("C_K"), m = 100))
    } else if (h[1] == "Landscape set" && h[2] == "Rate; fit") {
      set <- if (startsWith(r[1], "Controls")) setcode(r[1]) else setcode(r[1])
      arm <- if (grepl("true rate", r[2])) "oracle" else if (grepl("default", r[2])) "default" else "both"
      rates <- if (grepl("three rates", r[2])) "lit1-3" else if (grepl("lowest", r[2])) "r1" else
        if (grepl("1.1e-4", r[2])) "lit1" else if (grepl("4.9e-4", r[2])) "lit2" else "lit3"
      nodes_bench <- at > 0 && grepl("without the event partners", paste(lines[(at - 3):(at - 1)], collapse = " "))
      I <- function(k, cell, nodes, q) { d <- IT[[as.character(k)]]
        d[d$set == set & d$cell == cell & d$nodes == nodes & d$arm == arm & d$rates == rates & d$quantity == q, ] }
      V <- function(x, m = 1) { if (nrow(x) != 1 || x$n_bases == 0) return(numeric()); m * c(x$median, x$lo, x$hi) }
      NI <- function(x) if (nrow(x) != 1 || x$n_bases == 0) NULL else if (is.na(x$lo)) "no interval" else NULL
      CV <- function(j, x, m = 1) C(j, V(x, m), NI(x))
      if (any(grepl("Their % of all squared error", h))) {
        x <- I(1, "counted", "bench", "share_dropped"); C(3, x$n_bases)
        CV(4, x, 100); CV(5, I(1, "counted", "bench", "share_sqerr"), 100); CV(6, I(1, "counted", "bench", "rmse_rel_zero"))
        CV(7, I(1, "allnodes", "bench", "share_dropped"), 100); CV(8, I(1, "allnodes", "bench", "share_sqerr"), 100)
      } else if (any(grepl("Spread of their", h))) {
        x <- I(2, "all", "bench", "share_dropped_of_off_map"); C(3, x$n_bases); CV(4, x, 100)
        CV(5, I(2, "all", "bench", "share_dropped_off_of_all_start"), 100); CV(6, I(2, "all", "bench", "sd_true_rate_x70"))
      } else if (any(grepl("Side opposite", h))) {
        nd <- if (nodes_bench) "bench" else "study"
        cells <- c("event", "onesided", if (length(h) == 11) "event_loose")
        j <- 3
        for (cl in cells) {
          a <- I(3, cl, nd, "wrongly_low"); b <- I(3, cl, nd, "wrong_sign")
          if (nrow(a) == 0) { C(j, numeric(), "not defined"); j <- j + 3; next }
          C(j, c(a$n_units, a$n_bases))
          if (a$n_units == 0) C(j + 1, numeric(), "no unit") else CV(j + 1, a, 100)
          if (b$n_units == 0) C(j + 2, numeric(), "no unit") else if (cl == "event") CV(j + 2, b, 100) else
            C(j + 2, c(V(b, 100), b$n_units, b$n_bases), NI(b))
          j <- j + 3 }
      } else if (any(grepl("Their % of all large-step", h))) {
        nd <- if (nodes_bench) "bench" else "study"
        x <- I(4, "all", nd, "size_share_abs"); C(3, x$n_bases); CV(4, x, 100)
        CV(5, I(4, "all", nd, "r_large_risen_end")); CV(6, I(4, "all", nd, "r_large_other")); CV(7, I(4, "all", nd, "deficit_other_minus_risen"))
      } else if (h[3] == "0 cells") {
        before <- paste(lines[(at - 3):(at - 1)], collapse = " ")
        qn <- if (grepl("Recovery of large", before)) "r_large" else if (grepl("Error of small", before)) "r_small" else "share_of_small_sqerr"
        cl <- c("far0", "far1", "far2-4", "far5-19", "far20+")
        for (j in 1:5) { x <- I(5, cl[j], "study", qn); m <- if (qn == "share_of_small_sqerr") 100 else 1
          nb <- if (nrow(x)) x$n_bases else 0
          C(2 + j, c(V(x, m), nb), if (nb == 0) "no value" else NI(x)) }
      } else if (any(grepl("11 d, with", h))) {
        xs <- list()
        for (k in 1:6) { cl <- paste0("int", c(11, 26, 70), ":", rep(c("cells", "nocells"), each = 3))[k]
          xs[[k]] <- I(6, cl, "bench", "median_step_error"); CV(3 + k, xs[[k]]) }
        nb <- sapply(xs, `[[`, "n_bases"); C(3, unique(range(nb)))
      } else if (h[3] == "11 days") {
        for (k in 1:3) { x <- IB[IB$set == set & IB$cell == paste0("int", c(11, 26, 70)[k]) & IB$arm == arm & IB$rates == rates, ]
          CV(2 + k, x) }
      } else stop("unknown rate table at ", at)
    } else if (h[1] == "Pilot set" && h[5] == "Lead") {                  # B1 shares
      set <- paste0("pilot_", setcode(r[1])); x <- one(P2, set = set, reading = paste0("p2:", rdg(r[2])))
      C(3, x$n_units); C(4, x$n_bases); C(5, c(x$mean_gap, x$gap_lo, x$gap_hi))
      for (j in 6:8) { v <- shr(x, c("level", "support", "values")[j - 5])
        C(j, v, if (all(is.na(v))) "no value" else if (is.na(v[2])) "no interval") }
      C(9, c(x$median_gap, x$median_level, x$median_support, x$median_values))
      w <- if (is.na(x$word)) "" else x$word
      C(10, if (nzchar(w) && grepl("10%", w)) 10 else numeric(), if (nzchar(w)) w); if (!nzchar(w) && nzchar(r[10])) C(10, numeric(), "<no word in S>")
      C(11, x$n_resamples_left_out)
    } else if (h[1] == "Set" && "Repair minus neutral" %in% h) {        # B3, B4 first
      set <- setcode(r[1])
      rr <- if (grepl("depth", r[2])) { m <- as.numeric(nums(r[2])); sprintf("p5:design:T2-i%d-d%d", match(m[1], c(11, 26, 70)), m[2]) } else bn(r[2])
      d <- if (grepl("depth", r[2])) DE else BI
      q <- c("a", "b", "c", "T-K", "K-N", "K-Nmap", "Kfill-K", "Kfill-N")
      x <- one(d, set = set, reading = rr, quantity = "a"); C(3, x$n_units); C(4, x$n_bases)
      for (j in 1:8) C(4 + j, ci(one(d, set = set, reading = rr, quantity = q[j])), if (x$n_bases < 6) "no interval")
    } else if (h[1] == "Set" && "Growth level" %in% h) {                # B3, B4 pilot
      set <- paste0("pilot_", setcode(r[1]))
      rr <- if (grepl("depth", r[2])) { m <- as.numeric(nums(r[2])); sprintf("p5:design:T2-i%d-d%d", match(m[1], c(11, 26, 70)), m[2]) } else bn(r[2])
      d <- if (grepl("depth", r[2])) DE else BI
      x <- one(d, set = set, reading = rr, quantity = "gap"); C(3, x$n_units); C(4, x$n_bases)
      q <- c("gap", "level_part", "support_part", "values_part")
      for (j in 1:4) C(4 + j, ci(one(d, set = set, reading = rr, quantity = q[j])), if (x$n_bases < 6) "no interval")
    } else if (h[1] == "Set" && "Equal, same map" %in% h) {             # B5
      set <- setcode(r[1]); rr <- if (grepl("^day", r[2])) paste0("kh:", sub(" ", "", r[2])) else sub("p5:", "kh:", bn(r[2]))
      q <- function(n) one(KH, set = set, reading = rr, quantity = n, of_a_base = "mean")
      x <- q("Kh_K"); C(3, x$n_units); C(4, x$n_bases)
      nm <- c("Kh_K", "Kh_N_on_K", "Kh_fill", "Kh_N_on_fill", "Kh_N")
      for (j in 1:5) C(4 + j, ci(q(nm[j])), if (x$n_bases < 6) "no interval")
      C(10, ci(one(KR, set = set, reading = rr)), if (x$n_bases < 6) "no interval")
      for (j in 1:3) C(10 + j, ci(q(c("C_K", "C_fill", "C_N")[j]), m = 100))
    } else if (h[1] %in% c("Name in this report", "File")) next
    else stop("unknown table at line ", at, ": ", paste(h, collapse = "|"))
  }
}
for (k in names(res)) cat(sprintf("table %s at line %d: cells %d, numbers %d, cells differing %d\n", k,
  tabs[[as.integer(k)]]$at, res[[k]][["cells"]], res[[k]][["n"]], res[[k]][["bad"]]))
tot <- Reduce(`+`, res); print(tot)
cat(bad, sep = "\n")

# ---- the note: its two tables. Own rows 1-4 from the gap experiment, the rest from S.
GS <- read.delim("results_local/l2d_gap/score_u1/gap_split.tsv", quote = "", stringsAsFactors = FALSE)
GC <- read.delim("results_local/l2d_gap/score_u1/gap_compare.tsv", quote = "", stringsAsFactors = FALSE)
nl <- readLines(args[2], encoding = "UTF-8")
T1 <- nl[startsWith(nl, "|")]
cells <- function(l) trimws(strsplit(sub("^\\|", "", l), "|", fixed = TRUE)[[1]])
os <- one(GS, set = "own_pool3", reading = "main"); cs <- one(SP, reading = "main")
ok <- one(GC, set = "own_pool3", reading = "main", comparison = "Kfill-K"); ck <- one(CM, reading = "main", comparison = "Kfill-K")
lost <- function(w) w == "mainly reach"
rows <- function(w, k) c(lost(w) && k == "better", lost(w) && k %in% c("no difference", "worse", "behind"),
  w == "mainly values", w == "both, not separated")
a <- rows(os$word, ok$word); b <- rows(cs$word, ck$word)
lv <- lapply(c("pilot_own_pool3", "pilot_cpl_old15"), function(s) one(P2, set = s, reading = "p2:main"))
i2 <- lapply(c("own_pool3", "cpl_old15"), function(s) IT[["2"]][IT[["2"]]$set == s & IT[["2"]]$arm == "oracle" &
  IT[["2"]]$rates %in% c("lit1-3", "lit2") & IT[["2"]]$quantity == "share_dropped_of_off_map" &
  IT[["2"]]$rates == if (s == "own_pool3") "lit1-3" else "lit2", ])
yn <- function(x) if (x) "yes" else "no"
exp_rows <- list(c(yn(a[1]), yn(b[1])), c(yn(a[2]), yn(b[2])), c(yn(a[3]), yn(b[3])), c(yn(a[4]), yn(b[4])),
  c(yn(lv[[1]]$word == "above 10%"), yn(lv[[2]]$word == "above 10%")),
  c(yn(i2[[1]]$median >= 0.1), yn(i2[[2]]$median >= 0.1)))
srcv <- list(
  list(100 * c(os$share_ab, os$share_ab_lo, os$share_ab_hi), 100 * c(cs$share_ab, cs$share_ab_lo, cs$share_ab_hi), c(os$word, cs$word)),
  list(c(ok$D, ok$lo, ok$hi), c(ck$D, ck$lo, ck$hi), c(ok$word, ck$word)),
  list(c(shr(lv[[1]], "level"), 10, lv[[1]]$n_bases), c(shr(lv[[2]], "level"), 10, lv[[2]]$n_bases), c(lv[[1]]$word, lv[[2]]$word)),
  list(100 * i2[[1]]$median, 100 * i2[[2]]$median, c("median", "median")))
numbad <- 0; nn <- 0; wn <- 0
cmp <- function(cell, val) { p <- nums(cell); d <- ifelse(grepl("\\.", p), nchar(sub("^[^.]*\\.?", "", p)), 0)
  nn <<- nn + length(p); if (length(p) != length(val) || any(abs(as.numeric(p) - val) > 0.5 * 10^-d + 1e-9)) {
    numbad <<- numbad + 1; cat("NOTE differs:", cell, "|", signif(val, 5), "\n") } }
body <- lapply(T1[3:11], cells)
order_rows <- c(1, 2, 3, 4)
for (k in 1:4) for (j in 2:3) { wn <- wn + 1; if (gsub("*", "", body[[k]][j], fixed = TRUE) != exp_rows[[k]][j - 1]) cat("NOTE word differs row", k, j, "\n") }
src_at <- c(5, 6, 7, 9)
# table lines: rows 1-4, two "rests on" lines, row 5, row 6
for (z in list(c(5, 1), c(6, 2))) for (j in 2:3) { cmp(body[[z[1]]][j], srcv[[z[2]]][[j - 1]]); wn <- wn + 1
  if (!grepl(srcv[[z[2]]][[3]][j - 1], body[[z[1]]][j], fixed = TRUE)) cat("NOTE word differs", z, j, "\n") }
for (z in list(c(7, 3, 5), c(8, 4, 6))) for (j in 2:3) { cmp(body[[z[1]]][j], srcv[[z[2]]][[j - 1]]); wn <- wn + 2
  if (!grepl(exp_rows[[z[3]]][j - 1], body[[z[1]]][j], fixed = TRUE)) cat("NOTE yes/no differs", z, j, "\n")
  if (!grepl(srcv[[z[2]]][[3]][j - 1], body[[z[1]]][j], fixed = TRUE) && z[2] == 3) cat("NOTE level word differs", z, j, "\n") }
cat("note table 1: numbers", nn, "cells differing", numbad, "words and yes/no compared", wn, "\n")
plan <- paste(readLines("../PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md", encoding = "UTF-8"), collapse = "\n")
for (l in T1[grepl("\"", T1)]) { q <- sub(".*\"(.*)\".*", "\\1", l)
  cat("note table 2, plan's words found:", grepl(q, plan, fixed = TRUE), "-", cells(l)[1], "\n") }
