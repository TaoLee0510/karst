# L2D_A4_4.4b: the Ver1 check run on REP_L2d_forecast_vs_alfak_Ver2.md, plus the new tables, notes and marks
# against the score tables (S) and the count sources. Read-only; prints differences.
study <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
S <- file.path(study, "results_local/l2d_a4_recompute/input/score_s2")
CS <- file.path(study, "results_local/l2d_a4_report/count_sources")
rd <- function(f, d = S) read.delim(file.path(d, f), check.names = FALSE, quote = "")
cells <- rd("a4_cells.tsv"); place <- rd("a4_place.tsv"); pairs <- rd("a4_pairs.tsv")
nomap <- rd("a4_alfak_nomap.tsv"); miss <- rd("a4_missing.tsv"); ovr <- rd("a4_overall.tsv")
builds <- rd("a4_builds.tsv"); upb <- rd("a4_units_per_base.tsv"); sc <- rd("a4_stagec_rows.tsv")
items <- rd("a4_items.tsv"); fs <- rd("a4_failshare.tsv")

txt <- readLines(file.path(study, "report/REP_L2d_forecast_vs_alfak_Ver2.md"), encoding = "UTF-8")
norm <- function(x) trimws(gsub("\u2212", "-", x))
is_tab <- grepl("^\\s*\\|", txt)
starts <- which(is_tab & !c(FALSE, head(is_tab, -1)))
tabs <- lapply(starts, function(s) {
  e <- s; while (e < length(txt) && is_tab[e + 1]) e <- e + 1
  rows <- lapply(s:e, function(i) norm(strsplit(sub("\\|\\s*$", "", sub("^\\s*\\|", "", txt[i])), "|", fixed = TRUE)[[1]]))
  list(line = s, head = rows[[1]], rows = rows[-(1:2)], lines = (s + 2):e)
})
names(tabs) <- paste0("L", sapply(tabs, `[[`, "line"))
v1 <- c(9,22,39,59,88,117,129,141,153,165,177,199,226,261,282,325,351,364,375,379,386,395,408,418,430,441,454,465,476,496,506,518,529,560,576,593,638,677,698,718,729,740,751,761,771,781,791,810,835,848)
new <- which(sapply(tabs, function(t) identical(t$head[1:2], c("Landscapes", "Word")) || t$head[1] == "Pair" && (t$head[2] == "Day" || (t$head[2] == "Coupling: strongest"))))
stopifnot(length(new) == 4, length(tabs) - length(new) == length(v1))
NEW <- tabs[new]; names(NEW) <- c("open", "byday", "new10", "old15")
tabs <- tabs[-new]; V2LINE <- sapply(tabs, `[[`, "line"); names(tabs) <- paste0("L", v1)
cat("tables found:", length(tabs), paste(names(tabs), collapse = " "), "\n")

count_num <- function(x) lengths(regmatches(x, gregexpr("(?<![A-Za-z0-9_])[+-]?[0-9][0-9,]*(\\.[0-9]+)?(e-?[0-9]+)?", x, perl = TRUE)))
stat <- list()
cmp <- function(tab, line, col, got, exp) {
  if (is.null(stat[[tab]])) stat[[tab]] <<- c(cells = 0, numbers = 0, diffcells = 0)
  stat[[tab]] <<- stat[[tab]] + c(1, count_num(exp), got != exp)
  if (got != exp) cat(sprintf("DIFF %s line %d col %s\n   report: %s\n   source: %s\n", tab, line, col, got, exp))
}

f <- function(x, d, sign = TRUE) ifelse(is.na(x), "NA", sprintf(paste0(if (sign) "%+." else "%.", d, "f"), x))
big <- function(x) formatC(x, format = "d", big.mark = ",")
sets <- c("Own landscapes with a driver event" = "own_pool3", "Coupling: strongest" = "cpl_str",
  "Coupling set at -0.50" = "cpl_m0p50", "Coupling set at -0.25" = "cpl_m0p25",
  "Coupling set at 0" = "cpl_p0p00", "Coupling set at +0.25" = "cpl_p0p25",
  "rate 5e-5" = "own_r1", "no event, smooth background" = "own_bg-G", "no event, patchy background" = "own_bg-MG",
  "event on scattered single karyotypes" = "own_iso", "event on a chromosome" = "own_chr",
  "event in a certain context" = "own_ctx", "rate 1.1e-4" = "own_lit1", "rate 4.9e-4" = "own_lit2",
  "rate 2.2e-3" = "own_lit3", "strongest" = "cpl_str", "-0.50" = "cpl_m0p50", "-0.25" = "cpl_m0p25",
  "0" = "cpl_p0p00", "+0.25" = "cpl_p0p25", "Level -0.25, without an event" = "cpl_m0p25",
  "Hinge twin (holds no event data)" = "cpl_hng", "Hinge twin (beside -0.25)" = "cpl_hng",
  "1.1e-4" = "own_lit1", "4.9e-4" = "own_lit2", "2.2e-3" = "own_lit3", "5e-5 (beside)" = "own_r1")
setcode <- function(x) { x <- trimws(x); if (is.na(sets[x])) stop("unknown set: ", x); unname(sets[x]) }
forms <- c("Default" = "K0", "Shared scale" = "U1", "Split at reference" = "U2", "Split everywhere" = "U3",
  "Learned, from 0.5" = "U4a", "Learned, from 0.1" = "U4b")
fname <- names(forms); names(fname) <- forms
dag <- list(U4a = c("cpl_m0p50", "cpl_p0p25"), U4b = c("cpl_str", "cpl_m0p50", "cpl_m0p25"))
mark <- function(form, cell) if (!is.null(dag[[form]]) && cell %in% dag[[form]]) " \u2021" else ""
C <- function(cell, form, q = if (form == "K0") "A" else "B", reading = "main", list = "main") {
  r <- cells[cells$cell == cell & cells$form == form & cells$question == q & cells$reading == reading & cells$list == list, ]
  if (nrow(r) != 1) stop(paste("cells rows", nrow(r), cell, form, q, reading, list)); r
}
P <- function(cell, member, against, reading = "main") {
  r <- place[place$cell == cell & place$member == member & place$against == against & place$reading == reading, ]
  if (nrow(r) != 1) stop(paste("place rows", nrow(r), cell, member, against, reading)); r
}
wordf <- function(w) ifelse(w == "ahead", "ahead, size open", ifelse(w == "behind", "behind, size open", w))
ital <- function(w, plain = "better") if (w == plain) w else paste0("*", w, "*")
ci <- function(r, d = 3) sprintf("%s [%s, %s]", f(r$D, d), f(r$D_low, d), f(r$D_high, d))
# compressed place over the six KARST members
plc <- function(cell, against, reading = "main") {
  v <- sapply(forms, function(m) P(cell, m, against, reading)$place)
  u <- unique(v[order(match(v, c("above", "below", "not shown to differ")))])
  if (length(u) == 1) return(u)
  paste(sapply(u, function(p) sprintf("%s (%s)", p, paste(names(forms)[v == p], collapse = "; "))), collapse = ", ")
}
alfp <- function(cell, reading = "main") paste0(P(cell, "Astar", "N", reading)$place, "; ", P(cell, "Astar", "P", reading)$place)
rng <- function(v, d, sign = TRUE) paste(f(min(v), d, sign), "to", f(max(v), d, sign))

few <- function(flag) ifelse(flag %in% TRUE, " (fewer than 10 bases)", "")
nbf <- function(x) paste0(x$n_base, few(x$fewer_than_10_bases))

## first page sizes
t <- tabs[["L22"]]
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; s <- setcode(r[1]); a <- C(s, "K0"); ln <- t$lines[i]
  b <- do.call(rbind, lapply(forms[-1], function(m) C(s, m)))
  cc <- do.call(rbind, lapply(forms[-1], function(m) C(s, m, q = "C")))
  cmp("L22", ln, "Default", r[2], sprintf("%s [%s, %s]", f(a$D, 3), f(a$D_low, 3), f(a$D_high, 3)))
  cmp("L22", ln, "pct", r[3], f(a$pct, 1, FALSE))
  cmp("L22", ln, "forms D", r[4], rng(b$D, 3))
  cmp("L22", ln, "forms pct", r[5], rng(b$pct, 1, FALSE))
  cmp("L22", ln, "C D", r[6], rng(cc$D, 4))
  cmp("L22", ln, "vs N", r[7], plc(s, "N"))
  cmp("L22", ln, "vs P", r[8], plc(s, "P"))
}

## the six size tables
for (nm in c("L117", "L129", "L141", "L153", "L165", "L177")) {
  t <- tabs[[nm]]
  hdr <- max(grep("^\\*\\*(Own|Coupling)", txt[1:t$line]))
  s <- setcode(sub("^\\*\\*(.*?)\\.\\*\\*.*", "\\1", norm(txt[hdr])))
  a <- C(s, "K0")
  cmp(paste0(nm, "_head"), hdr, "head", norm(sub("^\\*\\*.*?\\*\\*\\s*", "", txt[hdr], perl = TRUE)),
      sprintf("%s units, %d bases. Possible gain over alfak %s [%s, %s]; 10%% of it is %s.", big(a$n_units), a$n_base,
              f(a$gamma, 3, FALSE), f(a$gamma_low, 3, FALSE), f(a$gamma_high, 3, FALSE), f(a$margin, 3, FALSE)))
  for (i in seq_along(t$rows)) {
    r <- t$rows[[i]]; ln <- t$lines[i]
    if (r[1] == "alfak, chosen build") {
      for (k in 2:5) cmp(nm, ln, paste("blank", k), r[k], "")
      for (k in c(6, 7)) { p <- P(s, "Astar", c("N", "P")[k - 5])
        cmp(nm, ln, c("N", "P")[k - 5], r[k], paste(ci(p), p$place)) }
      next
    }
    nmf <- sub(" \u2021$", "", r[1]); m <- forms[[nmf]]; x <- C(s, m)
    cmp(nm, ln, "name", r[1], paste0(nmf, mark(m, s)))
    cmp(nm, ln, "D", r[2], ci(x))
    cmp(nm, ln, "pct", r[3], sprintf("%s [%s, %s]", f(x$pct, 1, FALSE), f(x$pct_low, 1, FALSE), f(x$pct_high, 1, FALSE)))
    cmp(nm, ln, "word", r[4], wordf(x$word))
    cmp(nm, ln, "word95", r[5], wordf(x$word95))
    p <- P(s, m, "N"); cmp(nm, ln, "N", r[6], paste(ci(p), p$place))
    p <- P(s, m, "P"); cmp(nm, ln, "P", r[7], paste(ci(p), p$place))
  }
}

## question C main table
t <- tabs[["L199"]]
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; s <- setcode(r[1]); x <- C(s, "U1", "C"); ln <- t$lines[i]
  cmp("L199", ln, "gamma", r[2], sprintf("%s [%s, %s]", f(x$gamma, 3, FALSE), f(x$gamma_low, 3, FALSE), f(x$gamma_high, 3, FALSE)))
  cmp("L199", ln, "margin", r[3], f(x$margin, 3, FALSE))
  for (k in 4:8) { m <- forms[[t$head[k]]]; x <- C(s, m, "C")
    if (x$word != "no difference") cat("C word not nodiff", s, m, x$word, "\n")
    cmp("L199", ln, t$head[k], r[k], sprintf("%s [%s, %s]; %s%% [%s, %s]%s", f(x$D, 4), f(x$D_low, 4), f(x$D_high, 4),
      f(x$pct, 1), f(x$pct_low, 1), f(x$pct_high, 1), mark(m, s))) }
}

## own by rate and day
t <- tabs[["L226"]]
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; m <- forms[[r[1]]]; s <- setcode(r[2])
  x <- C(s, m, reading = "day11"); cmp("L226", ln, "bases", r[3], nbf(x))
  for (k in 1:3) { x <- C(s, m, reading = c("day11", "day26", "day70")[k])
    if (x$n_base != as.integer(sub(" .*", "", r[3]))) cat("n_base differs by day", s, m, k, x$n_base, "\n")
    cmp("L226", ln, k, r[3 + k], paste(ci(x), ital(wordf(x$word)))) }
}

## places by day
placeday <- function(nm, sets_col) {
  t <- tabs[[nm]]
  for (i in seq_along(t$rows)) {
    r <- t$rows[[i]]; ln <- t$lines[i]; nm1 <- sub(" \\(fewer than 10 bases\\)$", "", r[1]); s <- setcode(nm1); day <- paste0("day", r[2])
    cmp(nm, ln, "note", r[1], paste0(nm1, few(C(s, "K0", reading = day)$fewer_than_10_bases)))
    cmp(nm, ln, "units", r[3], big(C(s, "K0", reading = day)$n_units))
    for (j in 1:2) {
      ag <- c("N", "P")[j]
      v <- sapply(forms, function(m) P(s, m, ag, day)$D)
      cmp(nm, ln, paste("KARST", ag), r[c(4, 6)[j]], paste0(rng(v, 3), "; ", plc(s, ag, day)))
      p <- P(s, "Astar", ag, day)
      cmp(nm, ln, paste("alfak", ag), r[c(5, 7)[j]], paste(ci(p), p$place))
    }
  }
}
placeday("L261"); placeday("L325")

## coupled by level and day
t <- tabs[["L282"]]
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; nmf <- sub(" \u2021$", "", r[1]); m <- forms[[nmf]]; s <- setcode(r[2])
  cmp("L282", ln, "name", r[1], paste0(nmf, mark(m, s)))
  cmp("L282", ln, "bases", r[3], nbf(C(s, m, reading = "day11")))
  for (k in 1:3) { x <- C(s, m, reading = c("day11", "day26", "day70")[k])
    cmp("L282", ln, k, r[3 + k], paste(ci(x), ital(wordf(x$word)))) }
}

## section 4 reading tables: set | units; bases | 6 forms | [KARST N | KARST P | alfak N; P]
rtab <- function(nm, reading = "main", list = "main", cellfun = setcode, places = TRUE) {
  t <- tabs[[nm]]
  for (i in seq_along(t$rows)) {
    r <- t$rows[[i]]; ln <- t$lines[i]; s <- cellfun(r[1])
    rdg <- if (is.function(reading)) reading(r[1]) else reading
    a <- C(s, "K0", reading = rdg, list = list)
    cmp(nm, ln, "units", r[2], paste0(big(a$n_units), "; ", nbf(a)))
    for (k in 3:8) { m <- forms[[t$head[k]]]; x <- C(s, m, reading = rdg, list = list)
      if (x$n_units != a$n_units || x$n_base != a$n_base) cat("units differ by form", nm, s, m, "\n")
      cmp(nm, ln, t$head[k], r[k], paste0(ci(x), " ", ital(wordf(x$word)), mark(m, s))) }
    if (places) {
      cmp(nm, ln, "KARST N", r[9], plc(s, "N", rdg))
      cmp(nm, ln, "KARST P", r[10], plc(s, "P", rdg))
      cmp(nm, ln, "alfak", r[11], alfp(s, rdg))
    }
  }
}
rtab("L351", "default_arm")
rtab("L364", "main", "second", places = FALSE)
rtab("L375")
rtab("L379", function(x) if (grepl("without", x)) "event_free" else "event_with", cellfun = function(x) "own_r1")
rtab("L386"); rtab("L395")
rtab("L408", "event_free"); rtab("L418", "event_with")
rtab("L430", "sim_abm_karst"); rtab("L441", "sim_abm_alfak")
rtab("L454", "build_Ad"); rtab("L465", "build_Am")
rtab("L496", "new10"); rtab("L506", "old15")
rtab("L518", function(x) if (grepl("^Level", x)) "event_free" else "main")

## builds: bases judged
t <- tabs[["L476"]]
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; L <- r[1]; rate <- r[2]; b <- c("alfak-dev" = "Ad", "alfak-main" = "Am")[r[3]]
  grp <- if (grepl("driver", L)) "pool3" else if (grepl("rate 5e-5", L)) "r1" else if (grepl("smooth", L)) "bg-G" else if (grepl("patchy", L)) "bg-MG" else "cpl"
  arm <- if (grp == "r1") "both" else if (rate == "own") "oracle" else "default"
  z <- builds[builds$group == grp & builds$arm == arm & builds$build == b, ]
  cmp("L476", ln, "bases", r[4], as.character(sum(z$n_bases_judged)))
}
cat("build rows in S (group arm build):", nrow(unique(builds[, c("group", "arm", "build")])), " report rows:", length(t$rows), "\n")

## pairs
pmark <- function(pr, s) if (any(sapply(strsplit(pr, "-")[[1]], mark, cell = s) != "")) " \u2021" else ""
t <- tabs[["L529"]]
pname <- function(x) { p <- strsplit(x, " minus ")[[1]]; cap <- function(z) paste0(toupper(substr(z, 1, 1)), substring(z, 2))
  paste0(forms[[cap(p[1])]], "-", forms[[cap(p[2])]]) }
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; pr <- pname(r[1])
  for (k in 2:7) { s <- setcode(t$head[k]); x <- pairs[pairs$pair == pr & pairs$cell == s & pairs$reading == "main", ]
    sg <- if (x$sign == "no difference shown") "n.d.s." else paste0("**", x$sign, "**")
    cmp("L529", ln, paste(pr, s), r[k], paste0(ci(x, 4), " ", sg, pmark(pr, s))) }
}

## alfak no usable map
t <- tabs[["L560"]]
ar <- nomap[nomap$arm %in% c("oracle", "both"), ]
pick <- function(L) switch(L,
  "Own landscapes with a driver event" = ar$landscape_set == "own" & ar$group %in% c("iso", "chr", "ctx") & ar$rate != "r1",
  "Own, rate 5e-5, with and without event" = ar$landscape_set == "own" & ar$rate == "r1",
  "Own, no event, three higher rates" = ar$landscape_set == "own" & ar$group %in% c("bg-G", "bg-MG") & ar$rate != "r1",
  ar$landscape_set == "cpl" & ar$group == sub("cpl_", "", setcode(L)))
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; z <- ar[pick(r[1]), ]
  nd <- tapply(z$n_datasets, z$build, sum); nw <- tapply(z$n_without, z$build, sum)
  cmp("L560", ln, "n", r[2], big(nd[["Ad"]])); if (nd[["Ad"]] != nd[["Am"]]) cat("n_datasets differ by build", r[1], "\n")
  cmp("L560", ln, "Ad", r[3], sprintf("%s (%.0f%%)", big(nw[["Ad"]]), 100 * nw[["Ad"]] / nd[["Ad"]]))
  cmp("L560", ln, "Am", r[4], sprintf("%s (%.0f%%)", big(nw[["Am"]]), 100 * nw[["Am"]] / nd[["Am"]]))
}

## forecast units
am <- miss[miss$arm %in% c("oracle", "both"), ]
cat("missing categories:", paste(unique(am$category), collapse = " / "), "\ncauses:", paste(unique(am$cause), collapse = " / "), "\nT_missing sum:", sum(am$T_missing), "\n")
msel <- function(L) switch(L,
  "Own landscapes with a driver event" = am$landscape_set == "own" & am$group %in% c("iso", "chr", "ctx") & am$rate != "r1",
  "rate 5e-5" = am$landscape_set == "own" & am$rate == "r1",
  "no event, smooth background" = am$landscape_set == "own" & am$group == "bg-G" & am$rate != "r1",
  "no event, patchy background" = am$landscape_set == "own" & am$group == "bg-MG" & am$rate != "r1",
  am$landscape_set == "cpl" & am$group == sub("cpl_", "", setcode(L)))
t <- tabs[["L576"]]
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; z <- am[msel(r[1]), ]
  g <- function(c) sum(z$n_units[z$category == c])
  vals <- c(sum(z$n_units), g("none"), g("all"), g("Am and Ad"), g("only Am"), sum(z$n_units) - g("none") - g("all") - g("Am and Ad") - g("only Am"))
  for (k in 1:6) cmp("L576", ln, t$head[k + 1], r[k + 1], big(vals[k]))
  x <- C(setcode(r[1]), "K0")
  cmp("L576", ln, "not on list", r[8], sprintf("%s (%.1f%%)", big(x$n_valid_units - x$n_units), 100 * x$share_lost))
  if (x$n_valid_units != vals[1]) cat("valid units differ", r[1], x$n_valid_units, vals[1], "\n")
}
t <- tabs[["L593"]]
catmap <- c("all" = "all", "both alfak builds" = "Am and Ad", "alfak-main only" = "only Am", "KARST only" = "only K0")
causes <- c("outcome: fit failed", "outcome: fit failed | outcome: fit has no map", "outcome: fit failed | outcome: no start cell on the map", "outcome: no start cell on the map")
seen <- character()
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; z <- am[msel(r[1]), ]
  cg <- if (r[2] == "KARST only") setdiff(unique(z$category), c("none", "all", "Am and Ad", "only Am")) else catmap[[r[2]]]
  seen <- c(seen, paste(r[1], paste(cg, collapse = "+")))
  for (k in 1:4) cmp("L593", ln, k, r[2 + k], big(sum(z$n_units[z$category %in% cg & z$cause == causes[k]])))
}
for (L in unique(sapply(t$rows, `[`, 1))) { z <- am[msel(L) & am$category != "none", ]
  have <- unique(z$category[z$n_units > 0]); shown <- sapply(t$rows[sapply(t$rows, `[`, 1) == L], function(r) if (r[2] == "KARST only") "KARSTonly" else catmap[[r[2]]])
  lost <- setdiff(have, c(shown, if ("KARSTonly" %in% shown) setdiff(have, c("all", "Am and Ad", "only Am"))))
  if (length(lost)) cat("CAUSE TABLE omits", L, lost, "\n")
  if (any(!z$cause %in% causes)) cat("cause outside the four:", L, unique(z$cause[!z$cause %in% causes]), "\n") }

## counts of no forecast (count sources)
o <- rd("old_l2d_a4c_fc_perfc_counts_all.tsv", CS); n <- rd("new_fc_perfc_counts.tsv", CS)
t <- tabs[["L59"]]
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; z <- if (grepl("old", r[1])) o else n
  nd <- if (grepl("old", r[1])) 1980 else 900
  cmp("L59", ln, "n", r[2], big(nd))
  for (k in 3:5) { mm <- c("K0|U0", "Ad", "Am")[k - 2]
    zz <- z[grepl(c("-U0$", "(Ad|alfak-dev|[-_]ad)$", "(Am|alfak-main|[-_]am)$")[k - 2], z$member, ignore.case = FALSE) & z$arm == "oracle", ]
    v <- unique(zz$n_expected - zz$bT_evaluated)
    cmp("L59", ln, t$head[k], r[k], paste(big(v), collapse = "/")) }
}
for (z in list(o, n)) print(cbind(z[, c("member", "arm", "n_expected", "bT_evaluated")], missing = z$n_expected - z$bT_evaluated))

## overall answers
t <- tabs[["L88"]]
short <- c("the study's own landscapes" = "Own", "strongest coupling" = "Coupling: strongest", "-0.50" = "Coupling set at -0.50", "-0.25" = "Coupling set at -0.25", "coupling 0" = "Coupling set at 0", "+0.25" = "Coupling set at +0.25")
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; m <- forms[[r[1]]]; x <- ovr[ovr$form == m, ]
  dc <- if (is.na(x$dagger_cells) || x$dagger_cells == "") "none" else paste(sapply(strsplit(x$dagger_cells, "; ")[[1]], function(z) short[[names(short)[sapply(names(short), grepl, x = z, fixed = TRUE)][1]]]), collapse = "; ")
  cmp("L88", ln, "answer", r[2], paste0(sprintf("**%s**: better in all six sets", x$answer), if (dc == "none") "" else sprintf(". \"The fit of this form may depend on where it starts here\" (%s)", dc)))
  cmp("L88", ln, "marked", r[3], dc)
  cmp("L88", ln, "without", r[4], if (dc == "none") "the same" else x$answer_without_dagger)
  words <- unique(sapply(c("own_pool3","cpl_str","cpl_m0p50","cpl_m0p25","cpl_p0p00","cpl_p0p25"), function(s) if (m == "K0") "(is the default)" else C(s, m, "C")$word))
  cmp("L88", ln, "vs default", r[5], paste(words, collapse = "/"))
  if (x$b != 6 || x$K != 6) cat("b/K", m, x$b, x$K, "\n")
}

## checks table
t <- tabs[["L638"]]
ic <- items
cmp("L638", t$lines[1], "stored", t$rows[[1]][2], sprintf("%s of %s", big(sum(ic$n_units_equal)), big(sum(ic$n_units_compared))))
ch <- readLines(file.path(S, "checks.txt")); d <- sub(".*pairs (\\d+), equal (\\d+)", "\\2 of \\1", grep("item D", ch, value = TRUE))
cmp("L638", t$lines[2], "D", t$rows[[2]][2], d)
cmp("L638", t$lines[3], "stagec", t$rows[[3]][2], sprintf("%d rows, %s differing fields", nrow(sc), sub(".*rows, (\\d+) differing.*", "\\1", grep("stage C rows again", ch, value = TRUE))))
cpl <- fs[fs$landscape_set == "cpl", ]; own <- fs[fs$landscape_set == "own", ]
cmp("L638", t$lines[4], "final", t$rows[[4]][2], sprintf("%d of %s rows (coupled), %d of %s (own)", sum(cpl$n_final), big(unique(cpl$n_rows)), sum(own$n_final), big(unique(own$n_rows))))
cat("engine errors by member:\n"); print(fs[fs$n_engine_error > 0, c("landscape_set", "member", "n_engine_error", "n_rows")])

## appendix B tables
ctab <- function(nm, reading, list = "main") {
  t <- tabs[[nm]]
  for (i in seq_along(t$rows)) {
    r <- t$rows[[i]]; ln <- t$lines[i]; s <- setcode(r[1]); a <- C(s, "U1", "C", reading, list)
    cmp(nm, ln, "units", r[2], paste0(big(a$n_units), "; ", a$n_base))
    cmp(nm, ln, "margin", r[3], f(a$margin, 3, FALSE))
    for (k in 4:8) { m <- forms[[t$head[k]]]; x <- C(s, m, "C", reading, list)
      w <- if (x$word == "no difference") "" else paste0(" *", wordf(x$word), "*")
      cmp(nm, ln, t$head[k], r[k], paste0(ci(x, 4), w, mark(m, s))) }
  }
}
heads <- c(default_arm = "Default rate", second = "Second version", fc53 = "On the coupling", event_free = "Without an event", event_with = "With an event", new10 = "Ten new", old15 = "Fifteen old", day70 = "Day 70")
for (k in names(heads)) {
  h <- grep(paste0("^\\*\\*", heads[[k]]), txt); h <- h[h > grep("^## Appendix B", txt)][1]
  nm <- names(tabs)[sapply(tabs, `[[`, "line") > h][1]
  if (k %in% c("second", "fc53")) ctab(nm, "main", k) else ctab(nm, k)
}
# any non-'no difference' C word outside the appendix tables
z <- cells[cells$question == "C" & cells$word != "no difference", c("cell", "reading", "list", "form", "word", "n_base", "n_units")]
cat("C words other than no difference, outside the appendix B rows' sets/readings:\n")
print(z[!(z$cell %in% sets[1:6] & z$reading %in% c(names(heads), "main") ), ], row.names = FALSE)
cat("within main sets:\n"); print(z[z$cell %in% sets[1:6] & z$reading %in% c(names(heads), "main"), ], row.names = FALSE)

## appendix: builds choice
nmA <- names(tabs)[sapply(tabs, function(t) t$head[1] == "Landscapes" && length(t$head) == 7 && t$head[3] == "Fold")]
t <- tabs[[nmA]]
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; L <- r[1]
  grp <- if (grepl("driver", L)) "pool3" else if (grepl("rate 5e-5", L)) "r1" else if (grepl("smooth", L)) "bg-G" else if (grepl("patchy", L)) "bg-MG" else "cpl"
  arm <- if (grp == "r1") "both" else if (r[2] == "own") "oracle" else "default"
  x <- builds[builds$group == grp & builds$arm == arm & builds$fold == as.integer(r[3]), ]
  cmp("builds", ln, "judged", r[4], as.character(x$n_bases_judged))
  cmp("builds", ln, "build", r[5], c(Ad = "alfak-dev", Am = "alfak-main")[[x$build]])
  cmp("builds", ln, "median", r[6], f(x$other_fold_median, 4))
  cmp("builds", ln, "other", r[7], paste0(x$other_fold_bases, "; ", big(x$other_fold_units)))
}
cat("builds rows S", nrow(builds), "report", length(t$rows), "\n")
## units per base
nmU <- names(tabs)[sapply(tabs, function(t) identical(t$head[1:3], c("Landscape set", "Bases", "Units")))]
t <- tabs[[nmU]]
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; v <- upb$n_units[upb$cell == setcode(r[1])]
  cmp("upb", ln, "bases", r[2], as.character(length(v))); cmp("upb", ln, "units", r[3], big(sum(v)))
  cmp("upb", ln, "min", r[4], as.character(min(v))); cmp("upb", ln, "med", r[5], as.character(median(v))); cmp("upb", ln, "max", r[6], as.character(max(v)))
}
## stage C rows
nmS <- names(tabs)[sapply(tabs, function(t) t$head[1] == "Form" && t$head[2] == "Level")]
t <- tabs[[nmS]]; lev <- c("strongest" = "str", "-0.50" = "m0p50", "-0.25" = "m0p25", "0" = "p0p00", "+0.25" = "p0p25")
for (i in seq_along(t$rows)) {
  r <- t$rows[[i]]; ln <- t$lines[i]; m <- forms[[sub(" \u2021$", "", r[1])]]; x <- sc[sc$form == m & sc$set == lev[[r[2]]], ]
  cmp("stagec", ln, "bases", r[3], as.character(x$n_base))
  cmp("stagec", ln, "D", r[4], ci(x, 4))
  cmp("stagec", ln, "gamma", r[5], sprintf("%s [%s, %s]", f(x$gamma, 3, FALSE), f(x$gamma_low, 3, FALSE), f(x$gamma_high, 3, FALSE)))
  cmp("stagec", ln, "pct", r[6], f(100 * x$ratio, 1))
  cmp("stagec", ln, "word", r[7], if (x$word == "none") "no material difference" else x$word)
}
cat("\nPER TABLE (cells compared, numbers compared, cells differing)\n")
print(do.call(rbind, stat))
cat("TOTAL", colSums(do.call(rbind, stat)), "\n")
cat("tables not compared by this script:", paste(setdiff(names(tabs), c(names(stat), nmA, nmU, nmS)), collapse = " "), "\n")

## ---- new in Ver2 ----
cat("\n== NEW TABLES AND NOTES\n")
new_stat <- stat; stat <- list()
## appendix D
cpls <- c("Coupling: strongest","Coupling set at -0.50","Coupling set at -0.25","Coupling set at 0","Coupling set at +0.25")
pcell <- function(pr, s, rdg) { x <- pairs[pairs$pair == pr & pairs$cell == s & pairs$reading == rdg, ]; stopifnot(nrow(x) == 1)
  paste0(ci(x, 4), " ", if (x$sign == "no difference shown") "n.d.s." else paste0("**", x$sign, "**"), pmark(pr, s)) }
for (rdg in c("byday", "new10", "old15")) {
  t <- NEW[[rdg]]; first <- if (rdg == "byday") 3 else 2
  for (i in seq_along(t$rows)) { r <- t$rows[[i]]; pr <- pname(r[1])
    for (k in first:length(t$head)) cmp(paste0("appD_", rdg), t$lines[i], paste(pr, t$head[k]), r[k],
      pcell(pr, setcode(t$head[k]), if (rdg == "byday") paste0("day", r[2]) else rdg)) }
  keys <- sapply(t$rows, function(r) paste(pname(r[1]), if (rdg == "byday") r[2] else ""))
  cat("appD", rdg, "rows", length(t$rows), "distinct", length(unique(keys)), "columns", length(t$head) - first + 1, "\n")
}
cat("pairs rows in S by reading:\n"); print(table(pairs$reading, pairs$cell))
## causes on the ten new bases
ff <- list.files(CS, "^new_.*fit_errors", full.names = TRUE)
e <- do.call(rbind, lapply(ff, read.delim, quote = "")); e <- e[e$arm == "oracle", ]
e$k <- ifelse(e$cause == "no usable map", "nomap", sub(" .*", "", e$message))
print(aggregate(n ~ build + k, e, sum))
u <- read.delim(file.path(study, "results_local/l2d_a4_report/count_sources_new_levels.tsv"))
cat("usable per level:", paste(u$level_id, u$usable, u$datasets, collapse = "; "), "\n")
## open readings, section 12
rn <- function(rdg, list) if (list == "second") "second version" else c(main = "all days together", day11 = "day 11", day26 = "day 26", day70 = "day 70",
  default_arm = "default rate 5e-5", event_free = "without an event", event_with = "with an event", new10 = "ten new bases", old15 = "fifteen old bases",
  sim_abm_karst = "KARST's simulator alone", sim_abm_alfak = "alfak's simulator alone", build_Ad = "against alfak-dev", build_Am = "against alfak-main")[[rdg]]
cellname <- c(own_pool3 = "Own landscapes with a driver event", cpl_str = "Coupling: strongest", cpl_m0p50 = "Coupling set at -0.50",
  cpl_m0p25 = "Coupling set at -0.25", cpl_p0p00 = "Coupling set at 0", cpl_p0p25 = "Coupling set at +0.25",
  own_lit1 = "Own landscapes, rate 1.1e-4", own_lit2 = "Own landscapes, rate 4.9e-4", own_lit3 = "Own landscapes, rate 2.2e-3", own_r1 = "Own landscapes, rate 5e-5",
  "own_bg-G" = "Own landscapes, no event, smooth background", "own_bg-MG" = "Own landscapes, no event, patchy background",
  own_iso = "Own landscapes, event on scattered single karyotypes", own_chr = "Own landscapes, event on a chromosome",
  own_ctx = "Own landscapes, event in a certain context", cpl_hng = "Hinge twin (beside -0.25)")
wn <- function(w) ifelse(w == "not read", "no word (fewer than 8 bases)", wordf(w))
o <- cells[cells$question %in% c("A", "B") & cells$word != "better", ]
src <- paste(cellname[o$cell], wn(o$word), o$form, mapply(rn, o$reading, o$list), o$n_base, sep = " | ")
t <- NEW$open; rep_ <- character()
for (i in seq_along(t$rows)) { r <- t$rows[[i]]
  mem <- if (r[3] == "all six") unname(forms) else forms[strsplit(r[3], "; ")[[1]]]
  for (z in strsplit(r[4], "; ")[[1]]) { g <- regmatches(z, regexec("^(.*) \\(([0-9]+)\\)$", z))[[1]]
    rep_ <- c(rep_, paste(r[1], r[2], mem, g[2], g[3], sep = " | ")) } }
cat("open readings: S rows", length(src), "report entries", length(rep_), "duplicated", sum(duplicated(rep_)), "table rows", length(t$rows), "\n")
cat("in S, not in report:\n"); print(setdiff(src, rep_)); cat("in report, not in S:\n"); print(setdiff(rep_, src))
cat("open rows with a marked form at a marked level:", sum(mapply(function(f, cl) mark(f, cl) != "", o$form, o$cell)), "; marks in the table:", sum(grepl("\u2021", unlist(t$rows))), "\n")
cat("distinct (set, reading) pairs:", length(unique(paste(o$cell, o$reading, o$list))), "rows of S:", nrow(o), "\n")
## rows carrying the fewer-than-10 flag, by where they could stand
fl <- cells[cells$fewer_than_10_bases %in% TRUE, ]
cat("flagged cells rows (cell reading list question n_base):\n"); print(unique(fl[, c("cell", "reading", "list", "question", "n_base")]), row.names = FALSE)
if ("fewer_than_10_bases" %in% names(pairs)) cat("pairs flag present\n")
cat("stagec flags:", sum(sc$fewer_than_10_bases), "\n")
cat("all notes in report, by line:", paste(grep("fewer than 10 bases", txt), collapse = " "), "\n")
cat("\nNEW PER TABLE\n"); print(do.call(rbind, stat)); cat("NEW TOTAL", colSums(do.call(rbind, stat)), "\n")
cat("\nV1-TYPE TOTAL", colSums(do.call(rbind, new_stat)), "\n")
