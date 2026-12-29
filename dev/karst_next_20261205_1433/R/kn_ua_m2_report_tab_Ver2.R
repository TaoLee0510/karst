# kn_ua_m2_report_tab.R -- line UA, module M2: fills the numbers of the score tables into the two text templates. Author: UA_M2.10, 2026-12-29.
#   Rscript R/kn_ua_m2_report_tab_Ver2.R      run from the study folder, under the lock results_local/l2d_mac_r_lock
# Version 2, by the main session: the templates _Ver2 after the number check (log/UA_M2.11.md). report/fig_UA_M2/REP_text_Ver2.md -> report/REP_UA_M2_Ver2.md; NOTE_text_Ver2.md -> report/NOTE_UA_GM2_Ver2.md
# {{ expression }} in a template is replaced by the value of the R expression. Every table is checked against the manifest first.
S <- "results_local/ua/ua_s3m2_20261229/score_m2"; T <- TRUE
SHA <- "b4e6a39d4000fdba27468b5a6fb22c8ea9b9ce5dae57c3efaf46eb441f24a6fa"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
mf <- file.path(S, "m2_manifest.tsv"); stopifnot(sha(mf) == SHA); man <- read.delim(mf)
rd <- function(n) { f <- file.path(S, n); stopifnot(sha(f) == man$sha256[man$role == "output" & man$file == n]); d <- read.delim(f, check.names = FALSE, quote = ""); stopifnot(!"split" %in% names(d)); d }
M <- rd("m2_map.tsv"); B <- rd("m2_map_by.tsv"); CH <- rd("m2_changes.tsv"); G <- rd("m2_guardrails.tsv"); FC <- rd("m2_fc.tsv"); FB <- rd("m2_fc_by.tsv"); V <- rd("m2_verdict.tsv")

one <- function(d, ...) { k <- list(...); i <- rep(TRUE, nrow(d)); for (n in names(k)) i <- i & !is.na(d[[n]]) & d[[n]] == k[[n]]; r <- d[i, , drop = FALSE]; if (nrow(r) != 1L) stop("rows: ", nrow(r), " for ", paste(names(k), unlist(k), collapse = ", ")); r }
mi <- function(x) gsub("-", "\u2212", x)
sgn <- function(x, k) { s <- sprintf(paste0("%+.", k, "f"), x); z <- as.numeric(s) == 0; s[z] <- sprintf(paste0("%.", k, "f"), 0); mi(s) }
num <- function(x) format(x, big.mark = ",", trim = TRUE)
pc <- function(x, k = 1) sprintf(paste0("%.", k, "f%%"), 100 * x)
pt <- function(x, k = 1) sgn(100 * x, k)
iv <- function(lo, hi, k = 1) if (is.na(lo)) "no interval" else sprintf("[%s, %s]", pt(lo, k), pt(hi, k))
row <- function(...) paste0("| ", paste(..., sep = " | "), " |")
tab <- function(head, rows) paste(c(row2(head), row2(rep("---", length(head))), rows), collapse = "\n")
row2 <- function(v) paste0("| ", paste(v, collapse = " | "), " |")
SETN <- c(own_pool3 = "Own", cpl_old15 = "Coupled", `bg-G` = "Controls A", `bg-MG` = "Controls B")
GIV <- c(true = "true", default = "default")
FN <- c(E = "Large steps fitted too low", S = "Wrong sign on large steps", W = "Steps off by at least the threshold")
WS <- c(falls = "**falls**", rises = "**rises: broken**", `not shown to rise` = "not shown to rise", `not shown` = "no fall shown")

# map: single values for the text
mp <- function(point, f, s, r) one(M, point = point, fault = f, set = s, rate = r)
by <- function(f, s, r, b, l) one(B, fault = f, set = s, rate = r, by = b, level = l)
d1 <- function(x, k = 1) paste(pt(x$diff_mean, k), iv(x$lo, x$hi, k))
t_map <- function() { d <- M[M$point == 2, ]
  tab(c("Fault", "Landscapes", "Rate given", "Bases / data sets / pairs", "Default trend", "New trend", "Mean difference [99.5%], for a rise", "98.3% interval, for a fall", "Median difference [95%]", "Reading"),
    vapply(seq_len(nrow(d)), function(i) { x <- d[i, ]; a <- M[M$point == 1 & M$fault == x$fault & M$set == x$set & M$rate == x$rate, ]; stopifnot(nrow(a) <= 1L)
      row2(c(FN[x$fault], SETN[x$set], GIV[x$rate], paste(x$n_bases, num(x$n_data_sets), num(x$n_pairs), sep = " / "), pc(x$share_default), pc(x$share_g3), d1(x), if (nrow(a)) iv(a$lo, a$hi, if (x$fault == "E") 2 else 1) else "–", paste(pt(x$diff_median), iv(x$med_lo, x$med_hi)), if (nrow(a) && a$state == "falls") WS["falls"] else WS[x$state])) }, "")) }
cell <- function(x) if (x$n_bases == 0) "no base" else sprintf("%s → %s; %s; median %s", pc(x$share_default), pc(x$share_g3), if (is.na(x$lo)) pt(x$diff_mean) else d1(x), pt(x$diff_median))
t_by <- function(rows, first) { L <- strsplit(rows, ";", fixed = TRUE)
  tab(c(first, "Bases / data sets / pairs", "True rate given", "Default rate given"), vapply(L, function(z) { z <- trimws(z); a <- by(z[1], z[2], "true", z[3], z[4]); b <- by(z[1], z[2], "default", z[3], z[4]); stopifnot(a$n_bases == b$n_bases, a$n_pairs == b$n_pairs)
    row2(c(z[5], paste(a$n_bases, num(a$n_data_sets), num(a$n_pairs), sep = " / "), cell(a), cell(b))) }, "")) }
t_ch <- function(sets) { o <- unique(CH[CH$set %in% sets, c("fault", "set")]); o <- o[order(match(o$set, names(SETN)), o$fault), ]
  g <- function(f, s, r) { x <- one(CH, fault = f, set = s, rate = r); c(num(x$n_pairs), sprintf("%s → %s; %s repaired, %s new", num(x$n_fault_default), num(x$n_fault_g3), num(x$n_repaired), num(x$n_new))) }
  tab(c("Landscapes", "Fault", "Pairs", "True rate given", "Default rate given"), vapply(seq_len(nrow(o)), function(i) { a <- g(o$fault[i], o$set[i], "true"); b <- g(o$fault[i], o$set[i], "default"); stopifnot(a[1] == b[1]); row2(c(SETN[o$set[i]], FN[o$fault[i]], a[1], a[2], b[2])) }, "")) }
ch <- function(f, s, r, col) num(one(CH, fault = f, set = s, rate = r)[[col]])

# guardrails
gr <- function(id, m, s, r = "true", dist = NA) { i <- G$id == id & G$measure == m & G$set == s & G$rate == r & (if (is.na(dist)) is.na(G$distance) else !is.na(G$distance) & G$distance == dist); stopifnot(sum(i) == 1L); G[i, ] }
MS <- list(c("N-a", "error ratio", 0, "Error of the fitted fitness, new / default, karyotypes in the data"), c("N-a", "error ratio", 1, "The same, one step from the data"), c("N-a", "error ratio", 2, "The same, two steps"),
  c("N-a", "rank correlation, G3 minus default", 0, "Rank correlation with the truth, in the data"), c("N-a", "coverage, G3 minus default", 0, "Coverage of the 95% intervals, in the data"), c("N-a", "coverage, G3 minus default", 1, "The same, one step"), c("N-a", "coverage, G3 minus default", 2, "The same, two steps"),
  c("N-b", "error ratio", 0, "11-day interval: error, new / default, in the data"), c("N-b", "error ratio", 1, "The same, one step"), c("N-b", "error ratio", 2, "The same, two steps"), c("N-b", "one-step sign accuracy, G3 minus default", 1, "11-day interval: sign accuracy, one step"),
  c("N-c", "failed fits, G3 minus default", NA, "Failed fits, new minus default"), c("N-c", "share of convergence code 1, G3 minus default", NA, "Share of fits that stopped without full convergence (code 1)"), c("N-c", "fitting time, median of G3 / default by data set (different runs)", NA, "Fitting time, new / default (timed in different runs)"))
MC <- list(c("N-d", "one-step error relative to zero, G3 / default", 1, "One-step error relative to zero, new / default"), c("N-d", "share of steps called large, G3 minus default", NA, "Share of steps called large, new minus default"))
gfmt <- function(x, m, v) if (grepl("failed", m)) sprintf("%d", as.integer(v)) else if (grepl("ratio|time|relative", m)) sprintf(if (grepl("time", m)) "%.2f" else "%.4f", v) else sgn(v, 4)
gcell <- function(x, m) { stopifnot(x$state == "holds"); mar <- if (x$sense == "<=") x$bound - x$value else x$value - x$bound; sprintf("%s (margin %s)", gfmt(x, m, x$value), if (grepl("failed", m)) sprintf("%d", as.integer(mar)) else sprintf(if (grepl("time", m)) "%.2f" else "%.4f", mar)) }
t_gr <- function(ms, s2) tab(c("Guardrail", "Bound", SETN[s2]), vapply(ms, function(z) { ds <- suppressWarnings(as.numeric(z[3])); a <- lapply(s2, function(s) gr(z[1], z[2], s, dist = ds)); b <- a[[1]]
  row2(c(z[4], paste(if (b$sense == "<=") "at most" else "at least", if (grepl("failed|time", z[2])) sprintf("%d", as.integer(b$bound)) else if (grepl("ratio|relative", z[2])) sprintf("%.2f", b$bound) else sgn(b$bound, 2)), vapply(a, gcell, "", m = z[2]))) }, ""))
stopifnot(all(G$state == "holds"))

# forecast
f3 <- function(v, lo, hi, k = 4) if (is.na(lo)) paste0(sgn(v, k), " (no interval)") else sprintf("%s [%s, %s]", sgn(v, k), sgn(lo, k), sgn(hi, k))  # 4 decimals: the differences between the two trends are small
fc <- function(s, r) one(FC, kind = "log_score", set = s, rate = r)
sfx <- function(a, r) if (r == "default" && a != "-") paste0(a, "+default") else a
fb <- function(s, r, b, l, m = "log_score", a = "G3", ref = "F1b-m") one(FB, set = s, rate = r, by = b, level = l, measure = m, arm = sfx(a, r), ref = sfx(ref, r))
wd <- function(w) c(`not decided` = "not decided", `not read` = "not known (too few bases)")[w]
word <- function(w) { x <- wd(w); if (is.na(x)) w else unname(x) }
t_fc <- function(sets) tab(c("Landscapes", "Rate given", "Bases / data sets", "New minus default trend, nat per cell [95%]", "Possible gain", "Word", "Rule"), unlist(lapply(sets, function(s) vapply(c("true", "default"), function(r) { x <- fc(s, r)
  row2(c(SETN[s], GIV[r], paste(x$n_base, num(ND[s]), sep = " / "), f3(x$D, x$lo, x$hi), if (is.na(x$gamma)) "none exists" else sprintf("%.3f", x$gamma), word(x$word), if (x$role == "rule") x$state else "no rule")) }, ""))))
ND <- c(own_pool3 = 755, cpl_old15 = 1011, `bg-G` = 82, `bg-MG` = 126)  # spec part 2; checked: scores of day 11
stopifnot(all(vapply(names(ND), function(s) fb(s, "true", "day", "11")$n_units == ND[s], TRUE)))
t_fb <- function(rows, first) { L <- strsplit(rows, ";", fixed = TRUE)
  tab(c(first, "Bases / scores", "True rate given", "Default rate given"), vapply(L, function(z) { z <- trimws(z); a <- fb(z[1], "true", z[2], z[3]); b <- fb(z[1], "default", z[2], z[3]); stopifnot(a$n_base == b$n_base, a$n_units == b$n_units)
    row2(c(z[4], paste(a$n_base, num(a$n_units), sep = " / "), paste(f3(a$value, a$lo, a$hi), word(a$word)), paste(f3(b$value, b$lo, b$hi), word(b$word)))) }, "")) }
t_ref <- function() { rr <- list(c("N", "neutral"), c("K0", "default KARST"), c("T", "the true landscape"))
  tab(c("Repaired forecast against", "Rate given", "Own, default trend", "Own, new trend", "Coupled, default trend", "Coupled, new trend"), unlist(lapply(rr, function(z) unlist(lapply(c("true", "default"), function(r) { if (z[1] == "T" && r == "default") return(NULL)
    row2(c(z[2], GIV[r], unlist(lapply(c("own_pool3", "cpl_old15"), function(s) vapply(c("F1b-m", "G3"), function(a) { x <- fb(s, r, "all", "all", a = a, ref = z[1]); paste(f3(x$value, x$lo, x$hi, 3), word(x$word)) }, ""))))) }))))) }
t_sel <- function() tab(c("Landscapes", "Rate given", "Selection signal, default trend", "New trend", "Difference [95%]", "Error at frequent karyotypes, default trend", "New trend"), unlist(lapply(names(SETN), function(s) vapply(c("true", "default"), function(r) { x <- fb(s, r, "all", "all", "selection_signal")
  row2(c(SETN[s], GIV[r], sprintf("%.3f", fb(s, r, "all", "all", "selection_signal", "F1b-m", "-")$value), sprintf("%.3f", fb(s, r, "all", "all", "selection_signal", "G3", "-")$value), f3(x$value, x$lo, x$hi), sprintf("%.4f", fb(s, r, "all", "all", "error_frequent", "F1b-m", "G3")$value), sprintf("%.4f", fb(s, r, "all", "all", "error_frequent")$value))) }, ""))))

# statements of the text that rest on the tables
verdict <- one(V, item = "verdict")$value; stopifnot(verdict == "does not pass", sum(V$item == "broken") == 5L, sum(M$state == "rises") == 5L, sum(M$state == "falls") == 1L)
stopifnot(all(FC$n_missing[FC$kind == "records"] == 0), all(FC$state == "holds"), min(M$n_bases) >= 6L)
# E, true rate: no pair is newly wrong, so no base rises; median 0 over 11 bases = at least 6 unchanged; 1.1e-4: median < 0 over 5 = at least 3 fall; 4.9e-4: median 0 over 4 = at most 1 falls, mean < 0 = exactly 1; 2.2e-3: 0. So 4 or 5 fall.
e <- lapply(c("lit1", "lit2", "lit3"), function(l) by("E", "own_pool3", "true", "true_rate", l))
stopifnot(one(CH, fault = "E", set = "own_pool3", rate = "true")$n_new == 0, mp(1, "E", "own_pool3", "true")$diff_median == 0, e[[1]]$n_bases == 5, e[[1]]$diff_median < 0, e[[2]]$n_bases == 4, e[[2]]$diff_median == 0, e[[2]]$diff_mean < 0, e[[3]]$diff_mean == 0, e[[3]]$n_bases == 2)

fill <- function(src, dst) { x <- paste(readLines(src, encoding = "UTF-8", warn = FALSE), collapse = "\n"); m <- gregexpr("\\{\\{.*?\\}\\}", x, perl = TRUE); k <- regmatches(x, m)[[1L]]
  v <- vapply(k, function(z) { r <- as.character(eval(parse(text = substr(z, 3L, nchar(z) - 2L)), globalenv())); stopifnot(length(r) == 1L, !is.na(r)); r }, ""); regmatches(x, m) <- list(unname(v)); writeLines(x, dst, useBytes = TRUE); cat(dst, length(k), "values\n") }
fill("report/fig_UA_M2/REP_text_Ver2.md", "report/REP_UA_M2_Ver2.md"); fill("report/fig_UA_M2/NOTE_text_Ver2.md", "report/NOTE_UA_GM2_Ver2.md")
