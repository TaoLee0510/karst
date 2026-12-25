# Fills the template of report/REP_L2d_forecast_vs_alfak_Ver2.md (line L2d, Amendment 4, step 4.3b).
# Every table, and every number written as {{...}} in the template, comes from the score tables in S or, for the
# compute, from the job lines kn2_l2d_a4[ocn]_* of log/L2D_hpc_actual.md (each job id once).
# Use, from the study folder: Rscript --vanilla R/kn_l2d_a4_report_tab_Ver2.R [template] [report]
a <- commandArgs(TRUE)
S    <- "results_local/l2d_a4_recompute/input/score_s2"
TPL  <- if (length(a) >= 1) a[1] else "results_local/l2d_a4_report/REP_template_Ver2.md"
REP  <- if (length(a) >= 2) a[2] else "report/REP_L2d_forecast_vs_alfak_Ver2.md"
rd <- function(f) read.delim(file.path(S, paste0(f, ".tsv")), quote = "", strip.white = TRUE, stringsAsFactors = FALSE)
cells <- rd("a4_cells"); place <- rd("a4_place"); pairs <- rd("a4_pairs"); lines_ <- rd("a4_lines")
overall <- rd("a4_overall"); miss <- rd("a4_missing"); nomap <- rd("a4_alfak_nomap"); upb <- rd("a4_units_per_base")
builds <- rd("a4_builds"); bb <- rd("a4_build_bases"); stc <- rd("a4_stagec_rows")
cells$rd <- ifelse(cells$list == "main", cells$reading, ifelse(cells$list == "second", "second", "fc53"))

FO  <- c("U1", "U2", "U3", "U4a", "U4b"); ME <- c("K0", FO)
SH  <- c(K0 = "Default", U1 = "Shared scale", U2 = "Split at reference", U3 = "Split everywhere",
         U4a = "Learned, from 0.5", U4b = "Learned, from 0.1", Astar = "alfak")
SET <- c(own_pool3 = "Own landscapes with a driver event", cpl_str = "Coupling: strongest", cpl_m0p50 = "Coupling set at −0.50",
         cpl_m0p25 = "Coupling set at −0.25", cpl_p0p00 = "Coupling set at 0", cpl_p0p25 = "Coupling set at +0.25")
CPL <- names(SET)[-1]
OTH <- c(own_lit1 = "rate 1.1e-4", own_lit2 = "rate 4.9e-4", own_lit3 = "rate 2.2e-3", own_r1 = "rate 5e-5",
         `own_bg-G` = "no event, smooth background", `own_bg-MG` = "no event, patchy background",
         own_iso = "event on scattered single karyotypes", own_chr = "event on a chromosome",
         own_ctx = "event in a certain context", cpl_hng = "Hinge twin (beside −0.25)")
LAB <- c(SET, OTH)
WD  <- c(better = "better", `no difference` = "no difference", ahead = "ahead, size open", behind = "behind, size open",
         `not decided` = "not decided", `not read` = "not read")
# 2.9: a level missed on old or new seeds is marked in every reading (the stored column leaves out 10 beside rows)
MK  <- c("cpl_m0p50 U4a", "cpl_p0p25 U4a", "cpl_str U4b", "cpl_m0p50 U4b", "cpl_m0p25 U4b")
mk  <- function(ce, f) ifelse(paste(ce, f) %in% MK, " ‡", "")
stopifnot(all(paste(cells$cell, cells$form)[cells$dagger] %in% MK),
          sum(paste(cells$cell, cells$form) %in% MK & !cells$dagger) == 10)

m0 <- function(x) gsub("-", "−", x, fixed = TRUE)
num <- function(x, d = 3) ifelse(is.na(x), "n/a", m0(sprintf(paste0("%+.", d, "f"), x)))
abs_ <- function(x, d = 3) m0(sprintf(paste0("%.", d, "f"), x))
iv <- function(x, l, h, d = 3) paste0(num(x, d), " [", num(l, d), ", ", num(h, d), "]")
big <- function(n) format(n, big.mark = ",", trim = TRUE)
C1 <- function(ce, r, f, q = if (f == "K0") "A" else "B") {
  x <- cells[cells$cell == ce & cells$rd == r & cells$form == f & cells$question == q, ]; stopifnot(nrow(x) == 1); x }
P1 <- function(ce, r, m, ag) {
  x <- place[place$cell == ce & place$reading == r & place$member == m & place$against == ag, ]; stopifnot(nrow(x) == 1); x }
rng <- function(v, d = 3, f = num) paste(f(min(v), d), "to", f(max(v), d))
Dr <- function(ce, r = "main", fs = FO, q = "B", col = "D", d = 3, f = num)          # range over forms
  rng(vapply(fs, function(z) C1(ce, r, z, if (z == "K0") "A" else q)[[col]], 0), d, f)
words <- function(ce, r, fs = ME) vapply(fs, function(z) C1(ce, r, z)$word, "")
md <- function(head, rows, right = integer()) {
  al <- rep("---", length(head)); al[right] <- "---:"
  c(paste0("| ", paste(head, collapse = " | "), " |"), paste0("|", paste(al, collapse = "|"), "|"),
    vapply(rows, function(r) paste0("| ", paste(r, collapse = " | "), " |"), "")) }
plw <- c(above = "above", below = "below", `not shown to differ` = "not shown to differ", `not read` = "not read")
pcell <- function(ce, r, m, ag, d = 3) { x <- P1(ce, r, m, ag); paste0(iv(x$D, x$D_low, x$D_high, d), " ", plw[x$place]) }
pword <- function(ce, r, ag) {                    # one word for the six KARST members, split where they differ
  w <- vapply(ME, function(m) P1(ce, r, m, ag)$place, "")
  if (length(unique(w)) == 1) return(plw[[w[1]]])
  t <- names(sort(table(w), decreasing = TRUE))
  paste(vapply(t, function(z) paste0(plw[[z]], " (", paste(SH[names(w)[w == z]], collapse = "; "), ")"), ""), collapse = ", ") }

# rows of the score table that carry the note "fewer than 10 bases"
few <- function(x) if (isTRUE(x$fewer_than_10_bases)) " (fewer than 10 bases)" else ""
# alfak's recorded causes and the runs without a forecast: the main session's count files
CS <- "results_local/l2d_a4_report/count_sources"
rc <- function(f) do.call(rbind, lapply(f, read.delim, quote = "", stringsAsFactors = FALSE))
erf <- list(old = rc(list.files(CS, "^old_.*fit_errors", full.names = TRUE)), new = rc(list.files(CS, "^new_.*fit_errors", full.names = TRUE)))
er <- function(w, b, m) { z <- erf[[w]]; z <- z[z$arm == "oracle" & z$build == paste0("alfak-", b) & grepl(m, z$message, fixed = TRUE), ]; stopifnot(nrow(z) >= 1); sum(z$n) }
stopifnot(er("old", "main", "no frequent") == 349, er("old", "main", "non-numeric") == 275, er("old", "main", "colinear") == 46, er("old", "main", "subscript") == 38,
          er("old", "main", "missing value") == 3, er("old", "dev", "no frequent") == 349, er("old", "dev", "colinear") == 37,
          sum(erf$new$n[erf$new$arm == "oracle" & erf$new$build == "alfak-dev"]) == er("new", "dev", "no frequent") + er("new", "dev", "colinear"))
nf <- function(f, m, arm = "oracle") { z <- rc(file.path(CS, f)); z <- z[z$member == m & z$arm == arm, ]; stopifnot(nrow(z) == 1); z$n_expected - z$bT_evaluated }
FO_ <- "old_l2d_a4c_fc_perfc_counts_all.tsv"; FN_ <- "new_fc_perfc_counts.tsv"
stopifnot(nf(FO_, "F-L2d-U0", "default") == 502, nf(FO_, "F-L2d-U1") == 502, nf(FO_, "F-L2d-U4b", "default") == 502, nf(FO_, "alfak-dev") == 533, nf(FO_, "alfak-main") == 781,
          all(vapply(paste0("F-L2d-", c("U0", "U1", "U2", "U3", "U4a", "U4b")), function(m) nf(FN_, m), 0) == 219), nf(FN_, "alfak-dev") == 228, nf(FN_, "alfak-main") == 365)
CM <- cells[cells$cell %in% names(SET) & cells$rd == "main" & cells$question == "C", ]; stopifnot(nrow(CM) == 30)

T <- list()
## first page ---------------------------------------------------------------------------------------------------
T$first <- md(c("Landscape set", "Default minus alfak [99%]", "% of possible gain", "Five forms minus alfak, lowest to highest median",
                "% of possible gain", "Forms minus default, lowest to highest median", "KARST, all six, against neutral", "KARST, all six, against no change"),
  lapply(names(SET), function(ce) { k <- C1(ce, "main", "K0")
    c(SET[ce], iv(k$D, k$D_low, k$D_high), abs_(k$pct, 1), Dr(ce), Dr(ce, col = "pct", d = 1, f = abs_), Dr(ce, q = "C", d = 4),
      pword(ce, "main", "N"), pword(ce, "main", "P")) }))
T$overall <- md(c("Member", "Against alfak: overall answer", "Sets marked ‡ (start check)", "Answer if marked sets do not count", "Against the default, each of the six sets"),
  lapply(ME, function(f) { o <- overall[overall$form == f, ]
    s <- names(SET)[paste(names(SET), f) %in% MK]
    cw <- if (f == "K0") "(is the default)" else { w <- unique(vapply(names(SET), function(ce) C1(ce, "main", f, "C")$word, "")); stopifnot(length(w) == 1); WD[w] }
    c(SH[f], paste0("**", o$answer, "**: ", "better in all six sets"[o$b == 6], if (length(s)) paste0(". \"The fit of this form may depend on where it starts here\" (", paste(SET[s], collapse = "; "), ")")), if (length(s)) paste(SET[s], collapse = "; ") else "none",
      if (nzchar(o$answer_without_dagger) && !is.na(o$answer_without_dagger)) o$answer_without_dagger else "the same", cw) }))
mp <- function(ce) { nomap$arm != "default" & switch(ce, own_pool3 = nomap$landscape_set == "own" & nomap$group %in% c("iso", "chr", "ctx") & nomap$rate != "r1",
  own_r1 = nomap$landscape_set == "own" & nomap$rate == "r1", own_bg = nomap$landscape_set == "own" & nomap$group %in% c("bg-G", "bg-MG") & nomap$rate != "r1",
  nomap$landscape_set == "cpl" & nomap$group == sub("cpl_", "", ce)) }
NM <- function(ce, b, what = "n_without") sum(nomap[[what]][mp(ce) & nomap$build == b])
T$nomap <- md(c("Landscapes", "Data sets", "alfak-dev: no usable landscape", "alfak-main: no usable landscape"),
  lapply(c("own_pool3", "own_r1", "own_bg", CPL, "cpl_hng"), function(ce) { n <- NM(ce, "Ad", "n_datasets")
    c(c(own_bg = "Own, no event, three higher rates", own_r1 = "Own, rate 5e-5, with and without event", LAB)[ce][[1]], big(n),
      paste0(NM(ce, "Ad"), " (", abs_(100 * NM(ce, "Ad") / n, 0), "%)"), paste0(NM(ce, "Am"), " (", abs_(100 * NM(ce, "Am") / n, 0), "%)")) }), 2:4)

## section 2 ----------------------------------------------------------------------------------------------------
T$main <- unlist(lapply(names(SET), function(ce) { k <- C1(ce, "main", "K0")
  c("", paste0("**", SET[ce], ".** ", big(k$n_units), " units, ", k$n_base, " bases. Possible gain over alfak ", abs_(k$gamma), " [", abs_(k$gamma_low), ", ", abs_(k$gamma_high), "]; 10% of it is ", abs_(k$margin), "."), "",
    md(c("Member", "Minus alfak [99%]", "% of possible gain [99%]", "Word", "Word at 95%", "Minus neutral [95%]", "Minus no change [95%]"),
      c(lapply(ME, function(f) { x <- C1(ce, "main", f)
        c(paste0(SH[f], mk(ce, f)), iv(x$D, x$D_low, x$D_high), paste0(abs_(x$pct, 1), " [", abs_(x$pct_low, 1), ", ", abs_(x$pct_high, 1), "]"),
          WD[x$word], WD[x$word95], pcell(ce, "main", f, "N"), pcell(ce, "main", f, "P")) }),
        list(c("alfak, chosen build", "", "", "", "", pcell(ce, "main", "Astar", "N"), pcell(ce, "main", "Astar", "P")))))) }))
T$formsC <- md(c("Landscape set", "Possible gain over the default [95%]", "10% of it", SH[FO]),
  lapply(names(SET), function(ce) { k <- C1(ce, "main", "U1", "C")
    c(SET[ce], paste0(abs_(k$gamma), " [", abs_(k$gamma_low), ", ", abs_(k$gamma_high), "]"), abs_(k$margin),
      vapply(FO, function(f) { x <- C1(ce, "main", f, "C"); paste0(iv(x$D, x$D_low, x$D_high, 4), "; ", num(x$pct, 1), "% [", num(x$pct_low, 1), ", ", num(x$pct_high, 1), "]", mk(ce, f)) }, "")) }))
T$lines <- unlist(lapply(FO, function(f) { l <- lines_[lines_$form == f, ]; b <- unique(sub(" The fit of this form may depend on where it starts here\\.$", "", l$line)); stopifnot(length(b) == 1, nrow(l) == 6)
  s <- l$cell[grepl("may depend on where it starts here", l$line)]
  c(paste0("- **", SH[f], ".** \"", b, "\"", if (length(s)) paste0(" In these sets the line goes on: \"The fit of this form may depend on where it starts here.\" (", paste(SET[names(SET) %in% s], collapse = "; "), ")") else "")) }))

## section 3: by day --------------------------------------------------------------------------------------------
dayt <- function(cs, first, lab) md(c("Member", first, "Bases", "Day 11", "Day 26", "Day 70"),
  unlist(lapply(ME, function(f) lapply(cs, function(ce) c(paste0(SH[f], mk(ce, f)), lab[ce], paste0(C1(ce, "day11", f)$n_base, few(C1(ce, "day11", f))),
    vapply(c("day11", "day26", "day70"), function(r) { x <- C1(ce, r, f); paste0(iv(x$D, x$D_low, x$D_high), " ", if (x$word == "better") "better" else paste0("*", WD[x$word], "*")) }, "")))), FALSE))
rl <- c(own_lit1 = "1.1e-4", own_lit2 = "4.9e-4", own_lit3 = "2.2e-3", own_r1 = "5e-5 (beside)")
ll <- setNames(sub("^Coupling: |^Coupling set at ", "", SET[CPL]), CPL)
T$dayown <- dayt(names(rl), "Rate", rl); T$daycpl <- dayt(CPL, "Level", ll)
dayp <- function(cs, first, lab) md(c(first, "Day", "Units", "KARST, all six, against neutral", "alfak against neutral", "KARST, all six, against no change", "alfak against no change"),
  unlist(lapply(cs, function(ce) lapply(c("day11", "day26", "day70"), function(r) c(paste0(lab[ce], few(C1(ce, r, "K0"))), sub("day", "", r), big(P1(ce, r, "K0", "N")$n_units),
    paste0(rng(vapply(ME, function(m) P1(ce, r, m, "N")$D, 0)), "; ", pword(ce, r, "N")), pcell(ce, r, "Astar", "N"),
    paste0(rng(vapply(ME, function(m) P1(ce, r, m, "P")$D, 0)), "; ", pword(ce, r, "P")), pcell(ce, r, "Astar", "P")))), FALSE))
T$placeown <- dayp(names(rl), "Rate", rl); T$placecpl <- dayp(CPL, "Level", ll)

## section 4: other readings ------------------------------------------------------------------------------------
beside <- function(cs, r, lab = LAB, pl = TRUE) md(c("Landscape set", "Units; bases", SH[ME], if (pl) c("KARST against neutral", "KARST against no change", "alfak against neutral; no change")),
  lapply(cs, function(ce) { k <- C1(ce, r, "K0")
    c(lab[ce], paste0(big(k$n_units), "; ", k$n_base, few(k)), vapply(ME, function(f) { x <- C1(ce, r, f); paste0(iv(x$D, x$D_low, x$D_high), " ", if (x$word == "better") "better" else paste0("*", WD[x$word], "*"), mk(ce, f)) }, ""),
      if (pl) c(pword(ce, r, "N"), pword(ce, r, "P"), paste0(plw[P1(ce, r, "Astar", "N")$place], "; ", plw[P1(ce, r, "Astar", "P")$place]))) }))
T$default <- beside(names(SET), "default_arm"); T$second <- beside(names(SET), "second", pl = FALSE)
T$r1 <- beside(c("own_r1"), "main"); T$r1ev <- c(beside("own_r1", "event_free", c(own_r1 = "rate 5e-5, without an event")), beside("own_r1", "event_with", c(own_r1 = "rate 5e-5, with an event"))[3])
T$noev <- beside(c("own_bg-G", "own_bg-MG"), "main")
T$groups <- beside(c("own_iso", "own_chr", "own_ctx", "own_lit1", "own_lit2", "own_lit3"), "main")
T$evfree <- beside(CPL, "event_free"); T$evwith <- beside(CPL, "event_with")
T$simk <- beside(names(SET), "sim_abm_karst"); T$sima <- beside(names(SET), "sim_abm_alfak")
T$dev <- beside(names(SET), "build_Ad"); T$mainb <- beside(names(SET), "build_Am")
T$new10 <- beside(CPL, "new10"); T$old15 <- beside(CPL, "old15")
T$hng <- c(beside(c("cpl_m0p25"), "event_free", c(cpl_m0p25 = "Level −0.25, without an event")), beside("cpl_hng", "main", c(cpl_hng = "Hinge twin (holds no event data)"))[3])
bn <- c(pool3 = "Own, with a driver event", r1 = "Own, rate 5e-5", `bg-G` = "Own, no event, smooth background", `bg-MG` = "Own, no event, patchy background", cpl = "Coupled landscapes, all levels")
bb <- bb[order(match(bb$group, names(bn)), bb$arm != "oracle", bb$build), ]
T$buildbases <- md(c("Landscapes", "Rate given to the methods", "Build", "Bases judged with it"),
  lapply(seq_len(nrow(bb)), function(i) c(bn[bb$group[i]], c(oracle = "own", default = "5e-5", both = "5e-5, which is the own rate")[bb$arm[i]], c(Ad = "alfak-dev", Am = "alfak-main")[bb$build[i]], bb$n_bases[i])))
cbes <- function(cs, r) md(c("Landscape set", "Units; bases", "10% of the possible gain", SH[FO]), lapply(cs, function(ce) { k <- C1(ce, r, "U1", "C")
  c(SET[ce], paste0(big(k$n_units), "; ", k$n_base, few(k)), abs_(k$margin), vapply(FO, function(f) { x <- C1(ce, r, f, "C"); paste0(iv(x$D, x$D_low, x$D_high, 4), if (x$word != "no difference") paste0(" *", WD[x$word], "*"), mk(ce, f)) }, "")) }))
for (r in c("default_arm", "second", "fc53")) T[[paste0("C_", r)]] <- cbes(names(SET), r)
for (r in c("event_free", "event_with", "new10", "old15")) T[[paste0("C_", r)]] <- cbes(CPL, r)
T$C_day70 <- cbes(names(SET), "day70")

## section 5: pairs ---------------------------------------------------------------------------------------------
pn <- unique(pairs$pair); pq <- function(p, ce, r) { x <- pairs[pairs$pair == p & pairs$cell == ce & pairs$reading == r, ]; stopifnot(nrow(x) == 1); x }
pname <- function(p) { z <- strsplit(p, "-")[[1]]; paste(SH[z[1]], "minus", tolower(SH[z[2]])) }
sg <- c(higher = "higher", lower = "lower", `no difference shown` = "n.d.s.")
mkp <- function(ce, p) if (any(paste(ce, strsplit(p, "-")[[1]]) %in% MK)) " ‡" else ""     # one of the two forms at a marked level
pc <- function(p, ce, r) { x <- pq(p, ce, r); w <- sg[x$sign]; paste0(iv(x$D, x$D_low, x$D_high, 4), " ", if (w == "n.d.s.") w else paste0("**", w, "**"), mkp(ce, p)) }
T$pairs <- md(c("Pair", SET), lapply(pn, function(p) c(pname(p), vapply(names(SET), function(ce) pc(p, ce, "main"), ""))))
T$pairs_day <- md(c("Pair", "Day", SET), unlist(lapply(pn, function(p) lapply(c("day11", "day26", "day70"), function(r) c(pname(p), sub("day", "", r), vapply(names(SET), function(ce) pc(p, ce, r), "")))), FALSE))
for (r in c("new10", "old15")) T[[paste0("pairs_", r)]] <- md(c("Pair", SET[CPL]), lapply(pn, function(p) c(pname(p), vapply(CPL, function(ce) pc(p, ce, r), ""))))
both <- lapply(CPL, function(ce) { p <- pn[vapply(pn, function(p) { a <- pq(p, ce, "new10")$sign; a != "no difference shown" && a == pq(p, ce, "old15")$sign }, TRUE)]
  if (length(p)) paste0(ll[ce], ": ", paste(vapply(p, function(q) paste0(pname(q), " (", pq(q, ce, "new10")$sign, ")"), ""), collapse = "; ")) })
T$pairsboth <- paste0("- ", unlist(both))

## section 6: missing -------------------------------------------------------------------------------------------
miss$cause[miss$cause == ""] <- "-"
mm <- miss[miss$arm != "default", ]
mm$cell <- ifelse(mm$landscape_set == "cpl", paste0("cpl_", mm$group), ifelse(mm$rate == "r1", "own_r1", ifelse(mm$group %in% c("iso", "chr", "ctx"), "own_pool3", paste0("own_", mm$group))))
MC <- c("own_pool3", "own_r1", "own_bg-G", "own_bg-MG", CPL, "cpl_hng"); CT <- c("none", "all", "Am and Ad", "only Am", "only KARST")
ms <- function(ce, ca, cs = NULL) sum(mm$n_units[mm$cell == ce & mm$category == ca & (if (is.null(cs)) TRUE else mm$cause == cs)])
stopifnot(all(mm$category %in% CT), all(vapply(MC, function(ce) sum(mm$n_units[mm$cell == ce]) == C1(ce, "main", "K0")$n_valid_units, TRUE)))
T$miss <- md(c("Landscapes", "Units with valid truth", "All methods have a forecast", "Missing for KARST and both alfak builds", "Missing for both alfak builds only", "Missing for alfak-main only", "Missing for KARST only", "Not on the main list"),
  lapply(MC, function(ce) { k <- C1(ce, "main", "K0"); c(LAB[ce], big(k$n_valid_units), vapply(CT, function(z) big(ms(ce, z)), ""), paste0(big(k$n_valid_units - k$n_units), " (", abs_(100 * k$share_lost, 1), "%)")) }), 2:8)
cz <- c("outcome: fit failed", "outcome: fit failed | outcome: fit has no map", "outcome: fit failed | outcome: no start cell on the map", "outcome: no start cell on the map")
stopifnot(all(mm$cause %in% c("-", cz)))
T$cause <- md(c("Landscapes", "Who has none", "Fit failed", "Fit failed for one, fit without a landscape for the other", "Fit failed for one, start cell not on the landscape for the other", "Start cell not on the landscape"),
  unlist(lapply(MC, function(ce) lapply(CT[-1][vapply(CT[-1], function(z) ms(ce, z) > 0, TRUE)], function(z) c(LAB[ce], c(all = "all", `Am and Ad` = "both alfak builds", `only Am` = "alfak-main only", `only KARST` = "KARST only")[z], vapply(cz, function(q) big(ms(ce, z, q)), "")))), FALSE), 3:6)

## section 12: every reading of A and B whose word is not "better" ---------------------------------------------------
RN <- c(main = "all days together", day11 = "day 11", day26 = "day 26", day70 = "day 70", default_arm = "default rate 5e-5", event_free = "without an event",
        event_with = "with an event", sim_abm_karst = "KARST's simulator alone", sim_abm_alfak = "alfak's simulator alone", build_Ad = "against alfak-dev",
        build_Am = "against alfak-main", new10 = "ten new bases", old15 = "fifteen old bases", second = "second version")
op <- cells[cells$question %in% c("A", "B") & cells$word != "better", ]; stopifnot(all(op$rd %in% names(RN)), all(op$cell %in% names(LAB)), all(op$n_base[op$word == "not read"] < 8))
op$rn <- match(op$rd, names(RN)); op$cn <- match(op$cell, names(LAB))
one <- do.call(rbind, lapply(split(op, paste(op$cn, op$rn)), function(z) { stopifnot(length(unique(z$word)) == 1, length(unique(z$n_base)) == 1)
  f <- ME[ME %in% z$form]; data.frame(cn = z$cn[1], rn = z$rn[1], word = z$word[1], n = z$n_base[1], who = if (length(f) == 6) "all six" else paste(SH[f], collapse = "; ")) }))
one$wn <- match(one$word, c("ahead", "not decided", "not read")); stopifnot(!anyNA(one$wn), sum(ifelse(one$who == "all six", 6, lengths(strsplit(one$who, "; ")))) == nrow(op))
gr <- split(one, sprintf("%d %02d %s", one$wn, one$cn, one$who))
T$open <- md(c("Landscapes", "Word", "Members", "Readings (number of bases)"), lapply(gr, function(z) { z <- z[order(z$rn), ]
  nm <- names(LAB)[z$cn[1]]; c(paste0(if (nm %in% setdiff(names(OTH), "cpl_hng")) "Own landscapes, ", LAB[nm]), if (z$word[1] == "not read") "no word (fewer than 8 bases)" else WD[z$word[1]], z$who[1], paste0(RN[z$rn], " (", z$n, ")", collapse = "; ")) }))
cat("open readings:", nrow(one), "cells of the reading table,", nrow(op), "rows,", length(gr), "table rows\n")

## compute ------------------------------------------------------------------------------------------------------
jl <- grep("kn2_l2d_a4[ocn]_", readLines("log/L2D_hpc_actual.md"), value = TRUE)
g <- regmatches(jl, regexec("job ([0-9]+) \\((kn2_l2d_a4([ocn])_[^)]*)\\): ([0-9]+) task\\(s\\).*CPU hours ([0-9.]+).*failed ([0-9]+)", jl))
stopifnot(all(lengths(g) == 7)); J <- as.data.frame(do.call(rbind, g), stringsAsFactors = FALSE)[-1]
names(J) <- c("job", "name", "st", "tasks", "cpu", "failed"); nline <- nrow(J); J <- unique(J); stopifnot(!anyDuplicated(J$job))
for (v in c("tasks", "cpu", "failed")) J[[v]] <- as.numeric(J[[v]]); J$st[J$name == "kn2_l2d_a4o_score"] <- "s"
ex <- list(o = c("Own landscapes", "966", "1,463"), c = c("Coupled landscapes, 1,980 data sets", "2,890", "5,348"), n = c("Ten new base landscapes", "2,041", "3,533"), s = c("Scores (re-computation ran on the Mac)", "10", "20"))
T$compute <- md(c("Stage", "Jobs", "Tasks", "CPU-hours used", "Expected", "Upper"),
  c(lapply(names(ex), function(s) c(ex[[s]][1], sum(J$st == s), big(sum(J$tasks[J$st == s])), format(round(sum(J$cpu[J$st == s]), 1), big.mark = ",", nsmall = 1), ex[[s]][2:3])),
    list(c("**All**", nrow(J), big(sum(J$tasks)), paste0("**", format(round(sum(J$cpu), 1), big.mark = ",", nsmall = 1), "**"), "5,907", "10,364"))), 2:6)
badj <- J[J$failed > 0, ]

## appendix -----------------------------------------------------------------------------------------------------
T$stagec <- md(c("Form", "Level", "Bases", "Form minus default [95%]", "Possible gain [95%]", "% of possible gain", "Word"),
  lapply(seq_len(nrow(stc)), function(i) with(stc[i, ], c(paste0(SH[form], ifelse(paste0("cpl_", set, " ", form) %in% MK[c(1, 2, 5)], " ‡", "")), ll[paste0("cpl_", set)], n_base, iv(D, D_low, D_high, 4), paste0(abs_(gamma), " [", abs_(gamma_low), ", ", abs_(gamma_high), "]"), num(100 * ratio, 1), "no material difference"[word == "none"]))))
T$upb <- md(c("Landscape set", "Bases", "Units", "Fewest units in a base", "Median", "Most"),
  lapply(names(SET), function(ce) { u <- upb$n_units[upb$cell == ce]; c(SET[ce], length(u), big(sum(u)), min(u), median(u), max(u)) }), 2:6)
T$buildrule <- md(c("Landscapes", "Rate given", "Fold", "Bases judged", "Build", "Other fold: median of alfak-dev minus alfak-main", "Other fold: bases; units"),
  lapply(order(match(builds$group, names(bn)), builds$arm != "oracle", builds$fold), function(i) with(builds[i, ], c(bn[group], c(oracle = "own", default = "5e-5", both = "5e-5 (own)")[arm], fold, n_bases_judged, c(Ad = "alfak-dev", Am = "alfak-main")[build], num(other_fold_median, 4), paste0(other_fold_bases, "; ", big(other_fold_units))))))

## render -------------------------------------------------------------------------------------------------------
x <- readLines(TPL, encoding = "UTF-8"); out <- character()
for (l in x) {
  if (grepl("^@@[A-Za-z0-9_]+@@$", l)) { k <- gsub("@", "", l); if (is.null(T[[k]])) stop("no table ", k); out <- c(out, unname(T[[k]])); next }
  while (grepl("\\{\\{.*?\\}\\}", l, perl = TRUE)) {
    e <- regmatches(l, regexpr("\\{\\{.*?\\}\\}", l, perl = TRUE)); v <- eval(parse(text = substr(e, 3, nchar(e) - 2))); stopifnot(length(v) == 1, !is.na(v))
    l <- sub(e, as.character(v), l, fixed = TRUE) }
  out <- c(out, l) }
writeLines(out, REP, useBytes = TRUE); cat("written", REP, length(out), "lines\n")
