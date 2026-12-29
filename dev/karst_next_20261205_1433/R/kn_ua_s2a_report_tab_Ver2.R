# Version 2 (briefs/UA_2A.8r_corrections.md): adds the reading X1 (section 4) and takes in the number check.
# Fills the text templates of step 2A.8 with numbers from the tables of stage 2A-1.
# Author: agent UA_2A.8. Run from the study folder: Rscript R/kn_ua_s2a_report_tab_Ver2.R
#   report/fig_UA_stage2A1/REP_text_Ver2.md  -> report/REP_UA_stage2A1_Ver2.md
#   report/fig_UA_stage2A1/NOTE_text_Ver2.md -> report/NOTE_UA_G2A1_Ver2.md
# A place {{ expression }} in a template is an R expression over the helpers below. Every file of S and Z is
# checked against its manifest before it is read. chk() stops the run when a general sentence does not hold.

RUN <- "results_local/ua/ua_s2a_20261225"
S <- file.path(RUN, "score"); Z <- file.path(RUN, "zsheet")
DIR <- "report/fig_UA_stage2A1"
S_MAN <- "390dccf5431ba6f8f6774fdfc26f3c37b786462f960fd0c9d21294b9cb61e27f"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
stopifnot(sha(file.path(S, "ua_manifest.tsv")) == S_MAN)
manS <- subset(read.delim(file.path(S, "ua_manifest.tsv")), role == "output")
manZ <- subset(read.delim(file.path(Z, "ua_z_manifest.tsv")), role == "output")
stopifnot(nrow(manS) == 19, nrow(manZ) == 5)
for (i in seq_len(nrow(manS))) stopifnot(sha(file.path(S, manS$file[i])) == manS$sha256[i])
for (i in seq_len(nrow(manZ))) stopifnot(sha(file.path(Z, manZ$file[i])) == manZ$sha256[i])
rd <- function(dir, f) {
  d <- read.delim(file.path(dir, f), check.names = FALSE, na.strings = "NA")
  stopifnot(!"split" %in% names(d)); d
}
DI <- rd(S, "ua_diff.tsv"); FI <- rd(S, "ua_fig2d.tsv"); FD <- rd(S, "ua_fig2d_by_day.tsv")
PM <- rd(S, "ua_per_major.tsv"); W1 <- rd(S, "ua_w1.tsv"); LS <- rd(S, "ua_ls.tsv"); SS <- rd(S, "ua_start_share.tsv")
LO <- rd(S, "ua_lost.tsv"); GU <- rd(S, "ua_guardrails.tsv"); LA <- rd(S, "ua_ladder.tsv"); LV <- rd(S, "ua_levels.tsv")
BD <- rd(S, "ua_beside_design.tsv"); BB <- rd(S, "ua_beside_bins.tsv"); KH <- rd(S, "kh/ua_kh.tsv")
V2 <- rd(S, "ua_v2_ls_w1.tsv"); V3 <- rd(S, "ua_v3.tsv"); FA <- rd(S, "ua_failures.tsv"); CO <- rd(S, "ua_counts.tsv")
ZS <- rd(Z, "ua_z_shares.tsv"); ZR <- rd(Z, "ua_z_rules.tsv"); ZD <- rd(Z, "ua_z_sd.tsv")

X <- file.path(RUN, "x1_start_jump")
X_SHA <- c(x1_by_day.tsv = "ac8637a932ce8f38d8efb3a250522f3b1f1a592fa347f326a8f5bbbf5fe2867c",
  x1_diff.tsv = "591ea6090fc504d0e2324eae67e14e6b2254c29c02b4786a54de45f00986e515",
  x1_jump_share.tsv = "46b59ade19881904b06674e0b8ab0682dde8efa93820cb1eb5227b4aeb5b827f")
for (f in names(X_SHA)) stopifnot(sha(file.path(X, f)) == X_SHA[[f]])
XB <- rd(X, "x1_by_day.tsv"); XF <- rd(X, "x1_diff.tsv"); XJ <- rd(X, "x1_jump_share.tsv")

SET <- c(own = "pilot_own_pool3", cpl = "pilot_cpl_old15", A = "pilot_bg-G", B = "pilot_bg-MG")
SNAME <- c(own = "Own landscapes", cpl = "Coupled landscapes", A = "Controls A", B = "Controls B")
sname <- function(x) unname(SNAME[match(x, SET)])
ANAME <- c("K0" = "Default KARST", "K0m" = "KARST at the model's level",
  "F1a-m" = "First form", "F1b-m" = "Second form", "F1c-m" = "Third form",
  "F1a-g0" = "First form at default KARST's level", "F1b-g0" = "Second form at default KARST's level",
  "F1c-g0" = "Third form at default KARST's level", "N" = "Neutral", "N-g0" = "Neutral at default KARST's level",
  "N-gm" = "Neutral at the model's level", "T" = "True landscape")
ENG <- c(abm5 = "simulation", det = "propagator")
FORMS <- c("F1a-m", "F1b-m", "F1c-m")

num <- function(x, d = 3, s = FALSE) {
  if (length(x) != 1) stop("not one value")
  if (is.na(x)) return("none")
  r <- round(x, d); if (r == 0) r <- 0
  out <- formatC(abs(r), format = "f", digits = d, big.mark = ",")
  paste0(if (r < 0) "−" else if (s && r > 0) "+" else "", out)
}
ci <- function(v, lo, hi, d = 3, s = TRUE)
  paste0(num(v, d, s), if (is.na(lo)) " [no interval]" else paste0(" [", num(lo, d, s), ", ", num(hi, d, s), "]"))
one <- function(d, ...) {
  q <- list(...); k <- rep(TRUE, nrow(d))
  for (n in names(q)) k <- k & d[[n]] == q[[n]]
  if (sum(k) != 1) stop("rows found: ", sum(k), " for ", paste(names(q), q, collapse = " "))
  d[k, ]
}
dd <- function(s, a, r, e = "abm5") one(DI, set = SET[[s]], engine = e, arm = a, ref = r)
D <- function(s, a, r, e = "abm5", d = 3) { x <- dd(s, a, r, e); ci(x$D, x$lo, x$hi, d) }
W <- function(s, a, r, e = "abm5") dd(s, a, r, e)$word
DW <- function(s, a, r, e = "abm5") { w <- W(s, a, r, e); paste0(D(s, a, r, e), " ", if (w == "not decided") "not decided (not known)" else w) }
part <- function(s, a, r, e = "abm5") { x <- dd(s, a, r, e); num(100 * x$D / x$gamma, 0) }   # % of the possible gain
ff <- function(s, a, r, e = "abm5") one(FI, set = SET[[s]], engine = e, arm = a, ref = r)
R <- function(s, a, r, e = "abm5", d = 3) { x <- ff(s, a, r, e); ci(x$estimate, x$ci_low, x$ci_high, d) }
rho <- function(s, a, day, e = "abm5", d = 2) {
  if (a == "K0") return(num(one(FD, set = SET[[s]], engine = e, arm = "T", ref = "K0", horizon = day)$rho_b, d))
  num(one(FD, set = SET[[s]], engine = e, arm = a, ref = "K0", horizon = day)$rho_a, d)
}
rhod <- function(s, a, day, e = "abm5", d = 2) num(one(FD, set = SET[[s]], engine = e, arm = a, ref = "K0", horizon = day)$diff, d, TRUE)
pm <- function(s, a, d = 3) {
  v <- if (a == "K0") one(PM, set = SET[[s]], engine = "abm5", arm = "T", ref = "K0")$ref_median else
    one(PM, set = SET[[s]], engine = "abm5", arm = a, ref = "K0")$arm_median
  num(v, d)
}
pmr <- function(s, a, r = "K0", d = 2) num(one(PM, set = SET[[s]], engine = "abm5", arm = a, ref = r)$ratio, d)
v1 <- function(t, s, a, d, e = "abm5", k = 1, sg = FALSE) { x <- one(t, set = SET[[s]], engine = e, arm = a); ci(k * x$value, k * x$lo, k * x$hi, d, sg) }
bases <- function(s) dd(s, "K0m", "K0")$n_base
units <- function(s, a = "K0m", r = "K0") dd(s, a, r)$n_units
nds <- function(s) one(CO, set = SET[[s]], arm = "K0m", engine = "abm5", status = "ok")$n
gd <- function(s, a, id) one(GU, set = SET[[s]], arm = a, id = id)
v2 <- function(m, q, dist) { x <- one(V2, map = m, quantity = q, distance = dist); paste(x$n_closer, "of", x$n_complete) }
kh <- function(s, a, reading, version = "map", nodes = "all") one(KH, set = SET[[s]], arm = a, reading = reading, version = version, nodes = nodes)
khr <- function(...) num(kh(...)$ratio, 2)
zs <- function(s, st, den = "s_floor") one(ZS, set = SET[[s]], denominator = den, stratum = st)
row <- function(...) paste0("| ", paste(c(...), collapse = " | "), " |")
tab <- function(head, rows) paste(c(row(head), row(rep("---", length(head))), rows), collapse = "\n")
chk <- function(what, ok) if (!isTRUE(all(ok))) stop("sentence does not hold: ", what)

# ---- general sentences of the text, checked here ------------------------------------------------------------
S4 <- names(SET); S2 <- c("own", "cpl")
g <- function(f, sets, arms) unlist(lapply(sets, function(s) lapply(arms, function(a) f(s, a))))
m <- 0.1 * DI$gamma
wrule <- with(DI, ifelse(gamma > 0 & lo > -m & hi < m, "no difference", ifelse(lo > 0, ifelse(D > m, "better", "ahead"),
  ifelse(hi < 0, ifelse(gamma > 0 & D < -m, "worse", "behind"), "not decided"))))
chk("the words follow the rule told in section 1", wrule == DI$word & DI$n_base >= 6)
chk("level: interval above 0 in all four sets", g(function(s, a) dd(s, a, "K0")$lo > 0, S4, "K0m"))
chk("level: selection signal moves by less than 0.01 in the main sets", g(function(s, a) abs(ff(s, a, "K0")$estimate) < 0.01, S2, "K0m"))
chk("level: that interval holds 0 in the main sets", g(function(s, a) ff(s, a, "K0")$ci_low < 0 & ff(s, a, "K0")$ci_high > 0, S2, "K0m"))
chk("level: by day below 0.01", subset(FD, engine == "abm5" & arm == "K0m" & ref == "K0" & set %in% SET[S2])$diff |> abs() < 0.01)
chk("three forms better than KARST at the model's level in all four sets", g(function(s, a) W(s, a, "K0m") == "better", S4, FORMS))
chk("three forms better than default KARST in all four sets", g(function(s, a) W(s, a, "K0") == "better", S4, FORMS))
chk("coupled: all forms worse than neutral", g(function(s, a) W(s, a, "N") == "worse", c("cpl", "B"), c("K0m", FORMS)))
chk("controls A: not decided against neutral", g(function(s, a) W(s, a, "N") == "not decided", "A", c("K0m", FORMS)))
chk("own: forms above neutral in the simulation", g(function(s, a) dd(s, a, "N")$lo > 0, "own", FORMS))
chk("own: not decided against neutral on the propagator", g(function(s, a) W(s, a, "N", "det") == "not decided", "own", FORMS))
chk("own: selection interval wholly below -0.03 for every form", g(function(s, a) ff(s, a, "K0")$ci_high < -0.03, "own", FORMS))
chk("coupled: the same for the first form", ff("cpl", "F1a-m", "K0")$ci_high < -0.03)
chk("coupled: second and third form, interval holds -0.03 and 0", g(function(s, a) ff(s, a, "K0")$ci_low < -0.03 & ff(s, a, "K0")$ci_high > 0, "cpl", FORMS[2:3]))
chk("controls A: selection interval below 0 for every form", g(function(s, a) ff(s, a, "K0")$ci_high < 0, "A", FORMS))
chk("controls B: selection interval holds 0 for every form", g(function(s, a) ff(s, a, "K0")$ci_low < 0 & ff(s, a, "K0")$ci_high > 0, "B", FORMS))
chk("own: loss of selection signal largest on day 11", sapply(FORMS, function(a) { x <- subset(FD, set == SET["own"] & engine == "abm5" & arm == a & ref == "K0"); x$horizon[which.min(x$diff)] == 11 }))
chk("coupled, first form: the same", { x <- subset(FD, set == SET["cpl"] & engine == "abm5" & arm == "F1a-m" & ref == "K0"); x$horizon[which.min(x$diff)] == 11 })
chk("every arm behind the true landscape in every set", subset(DI, ref == "T" & engine == "abm5")$hi < 0)
chk("only selection guardrails are broken; none unreadable", all(grepl("Fig. 2d", subset(GU, state == "broken")$id)) & !any(GU$state == "unreadable"))
chk("KARST at the model's level breaks none", subset(GU, arm == "K0m")$state == "holds")
chk("five broken states", sum(GU$state == "broken") == 5)
chk("no missing unit", subset(GU, grepl("^F-d", id))$value == 0)
chk("V3 same sign everywhere, every simulation interval above 0", V3$result == "same sign" & V3$abm_lo > 0 & nrow(V3) == 8)
chk("no failure above 5%, no engine failure", FA$above_5pct == "no" & FA$n_other_failure == 0)
chk("no map karyotype outside the reference set", CO$n_map_out == 0)
chk("ladder ends on KARST at the model's level", LA$current_after == "K0m" & nrow(LA) == 4)
chk("neutral at the model's level: no difference in the main sets", g(function(s, a) W(s, a, "N", "det") == "no difference", S2, "N-gm"))
chk("nothing set to neutral, no 'no effect'", !ZR$both)
chk("sheet: only the left-out karyotypes differ between the main sets", ZR$stratum[ZR$pool3 != ZR$stageC_old] == "dropped")
chk("model's level: default level lower in every design", with(merge(subset(LV, quantity == "ratio_g0"), subset(LV, quantity == "ratio_m"), by = c("set", "design_id")), value.x < value.y & value.x < 1))
chk("bins: gain of the forms smallest above 3, largest below 1, main sets", sapply(S2, function(s) sapply(FORMS, function(a) { v <- sapply(c("below1", "1to3", "above3"), function(b) one(BB, set = SET[[s]], engine = "abm5", arm = a, bin = b)$value); v[1] > v[2] & v[2] > v[3] })))
chk("K_h: KARST's ratio below 1 on every day in the main sets, all karyotypes", subset(KH, set %in% SET[S2] & grepl("^day", reading) & nodes == "all" & arm %in% c("K0", "K0m", FORMS))$ratio < 1)
chk("K_h: common karyotypes equal KARST at the model's level", sapply(S2, function(s) sapply(c("day11", "day26", "day70"), function(r) sapply(FORMS, function(a) abs(kh(s, a, r, "map", "common")$Kh - kh(s, "K0m", r)$Kh) < 1e-9))))
chk("W1: forms below default KARST by the point value in the main sets", g(function(s, a) one(W1, set = SET[[s]], engine = "abm5", arm = a)$value < one(W1, set = SET[[s]], engine = "abm5", arm = "K0")$value, S2, c("K0m", FORMS)))

chk("forms at default KARST's level against KARST at the model's level", g(function(s, a) W(s, a, "K0m") == c(own = "not decided", cpl = "better")[[s]], S2, c("F1a-g0", "F1b-g0", "F1c-g0")))
chk("two coupled units without a valid truth, both on day 70", subset(FD, set == SET["cpl"] & engine == "abm5" & arm == "K0m" & ref == "K0")$n_units == c(168, 168, 166))
chk("map values of 0 or less after 70 days: 29% to 100%", round(100 * range(subset(LV, quantity == "node_le0_g0" & grepl("-i3-", design_id))$value)) == c(29, 100))
chk("added karyotypes: ratio between 0.88 and 1.15", round(range(subset(KH, set %in% SET[S2] & arm %in% FORMS[2:3] & version == "map" & nodes == "added" & grepl("^day", reading))$ratio), 2) == c(0.88, 1.15))

# ---- tables of the body -------------------------------------------------------------------------------------
wd <- function(w) if (w == "not decided") "not decided (not known)" else w
T_level_first <- tab(c("Set", "Bases", "Data sets", "KARST at the model's level minus default KARST", "Left to neutral", "Left to the true landscape"),
  sapply(S4, function(s) row(SNAME[[s]], bases(s), nds(s), paste0(D(s, "K0m", "K0"), " **", W(s, "K0m", "K0"), "**"),
    DW(s, "K0m", "N"), D(s, "K0m", "T"))))
T_forms_first <- tab(c("Set", "Form", "Log score minus KARST at the model's level", "Log score minus neutral", "Selection signal minus default KARST"),
  unlist(lapply(S2, function(s) sapply(FORMS, function(a) row(SNAME[[s]], sub(" form", "", ANAME[[a]]), paste0(D(s, a, "K0m"), " **", W(s, a, "K0m"), "**"),
    DW(s, a, "N"), paste0(R(s, a, "K0"), if (gd(s, a, "F-c Fig. 2d against the reference")$state == "broken") " **line broken**" else " line holds"))))))
rng <- function(s, i, q, d = 2) {
  x <- subset(LV, set == SET[[s]] & quantity == q & grepl(paste0("-i", i, "-"), design_id)); stopifnot(nrow(x) == 3)
  a <- num(min(x$value), d); b <- num(max(x$value), d); if (a == b) a else paste(a, "to", b)
}
rngp <- function(s, i, q) { x <- subset(LV, set == SET[[s]] & quantity == q & grepl(paste0("-i", i, "-"), design_id)); a <- num(100 * min(x$value), 0); b <- num(100 * max(x$value), 0); if (a == b) a else paste(a, "to", b) }
rngb <- function(s, i) { x <- subset(LV, set == SET[[s]] & quantity == "ratio_m" & grepl(paste0("-i", i, "-"), design_id)); a <- min(x$n_base); b <- max(x$n_base); if (a == b) a else paste(a, "to", b) }
IV <- c("11", "26", "70")
T_levels <- tab(c("Set", "Training interval, days", "Bases per design", "Default KARST's level over the true one", "The model's level over the true one", "Map values of 0 or less at default KARST's level, %", "Starting cells above one division per day at the model's level, %"),
  unlist(lapply(S4, function(s) sapply(1:3, function(i) row(SNAME[[s]], IV[i], rngb(s, i), rng(s, i, "ratio_g0"), rng(s, i, "ratio_m"), rngp(s, i, "node_le0_g0"), rngp(s, i, "cell_gt1_m"))))))
T_neutral3 <- tab(c("Set", "Neutral at default KARST's level minus neutral", "Neutral at the model's level minus neutral"),
  sapply(S4, function(s) row(SNAME[[s]], DW(s, "N-g0", "N", "det"), DW(s, "N-gm", "N", "det"))))
gtxt <- function(a) {
  x <- subset(GU, arm == a & state == "broken")
  if (!nrow(x)) return("all hold")
  paste(sprintf("%s: selection signal %s", sname(x$set), ifelse(grepl("above N", x$id), "not above neutral", "too far below default KARST")), collapse = "; ")
}
T_ladder <- tab(c("Step", "Tested", "Own landscapes", "Coupled landscapes", "Score condition met", "Guardrails that do not hold", "Result"),
  sapply(seq_len(4), function(i) { a <- LA$option[i]; r <- LA$against[i]
    row(c("Level", "Start", "Start", "Start")[i], paste0(ANAME[[a]], ", against ", if (r == "K0") "default KARST" else "KARST at the model's level"),
      paste0(D("own", a, r), " ", W("own", a, r)), paste0(D("cpl", a, r), " ", W("cpl", a, r)), LA$step_up[i], gtxt(a),
      if (i == 1) "taken" else "stays out; KARST at the model's level remains") }))
gcell <- function(s, a, id, bound = FALSE) { x <- gd(s, a, id); paste0(num(x$value, 3, !bound), if (bound) paste0(" (at most ", num(x$bound, 3), ")"), if (x$state == "broken") " **broken**" else " holds") }
G <- c("K0m", FORMS)
grow <- function(txt, s, id, b = FALSE) row(SNAME[[s]], txt, sapply(G, function(a) gcell(s, a, id, b)))
T_guard <- tab(c("Set", "Guardrail", ANAME[G]), c(
  grow("Log score against default KARST: lower interval end at least −0.02", "A", "F-b log score"),
  grow("the same", "B", "F-b log score"),
  unlist(lapply(S2, function(s) c(
    grow("Selection signal against neutral: lower interval end above 0", s, "F-c Fig. 2d above N"),
    grow("Selection signal against default KARST: point value at least −0.03", s, "F-c Fig. 2d against the reference"),
    grow("Error at frequent karyotypes: at most 1.05 times that of default KARST", s, "F-c per-major error", TRUE)))),
  row("All four", "At most 5% of the scores missing; every record passes its check", rep("0% holds", 4))))
T_days <- tab(c("Set", "Forecast day", "Default KARST", ANAME[c("K0m", FORMS, "N", "T")]),
  unlist(lapply(S2, function(s) sapply(c(11, 26, 70), function(h) row(SNAME[[s]], h, sapply(c("K0", "K0m", FORMS, "N", "T"), function(a) rho(s, a, h)))))))
T_arms <- tab(c("Set", "Forecast", "Log score minus default KARST", "Log score minus neutral", "Selection signal minus default KARST", "Selection signal minus neutral", "Wasserstein distance", "Error at frequent karyotypes"),
  unlist(lapply(S4, function(s) sapply(c("K0", "K0m", FORMS, "N", "T"), function(a) row(SNAME[[s]], ANAME[[a]],
    if (a == "K0") "0" else paste(D(s, a, "K0"), wd(W(s, a, "K0"))), if (a == "N") "0" else paste(D(s, a, "N"), wd(W(s, a, "N"))),
    if (a == "K0") "0" else R(s, a, "K0", d = 2), if (a == "N") "0" else R(s, a, "N", d = 2), v1(W1, s, a, 2), pm(s, a))))))
dcell <- function(s, a, de, e = "abm5", r = "K0") { x <- subset(BD, set == SET[[s]] & engine == e & arm == a & ref == r & design_id == de); if (!nrow(x)) return("none"); ci(x$value, x$lo, x$hi, 2) }
dform <- function(s, de) { v <- sapply(FORMS, function(a) one(BD, set = SET[[s]], engine = "abm5", arm = a, ref = "K0", design_id = de)$value); a <- num(min(v), 2, TRUE); b <- num(max(v), 2, TRUE); if (a == b) a else paste(a, "to", b) }
T_design <- tab(c("Set", "Training interval", paste("Depth", 1:3)),
  unlist(lapply(S2, function(s) sapply(1:3, function(i) row(SNAME[[s]], paste(IV[i], "days"), sapply(1:3, function(k) { de <- sprintf("T2-i%d-d%d", i, k); x <- one(BD, set = SET[[s]], engine = "abm5", arm = "K0m", ref = "K0", design_id = de)
    paste0(num(x$value, 2, TRUE), "; ", dform(s, de), " (", x$n_base, ")") }))))))
T_kh <- tab(c("Set", "Forecast day", "Units", "Default KARST, map values", "Default KARST, values the engine uses", "KARST at the model's level", "First form", "Second form", "Third form", "Added karyotypes only: second form", "Added karyotypes only: third form"),
  unlist(lapply(S2, function(s) sapply(c("day11", "day26", "day70"), function(r) row(SNAME[[s]], sub("day", "", r), kh(s, "K0m", r)$n_units,
    khr(s, "K0", r), khr(s, "K0", r, "clamp"), sapply(c("K0m", FORMS), function(a) khr(s, a, r)), khr(s, "F1b-m", r, "map", "added"), khr(s, "F1c-m", r, "map", "added"))))))
STR <- c(majors = "Frequent karyotypes", domain_with_cells = "Other karyotypes with cells, inside the fit", domain_without_cells = "Karyotypes without cells, inside the fit",
         dropped = "Karyotypes with cells that the fit left out", outside_without_cells = "Karyotypes without cells, outside the fit", all = "All")
p3 <- function(a, b, c) if (is.na(a)) "no cells" else paste(num(100 * a, 0), num(100 * b, 0), num(100 * c, 0), sep = " / ")
T_sheet <- tab(c("Kind of karyotype", "Own: by starting cells", "Own: by karyotype", "Coupled: by starting cells", "Coupled: by karyotype"),
  sapply(names(STR), function(k) row(STR[[k]], unlist(lapply(S2, function(s) { x <- zs(s, k); c(p3(x$cells_w0, x$cells_mid, x$cells_hi), p3(x$node_w0, x$node_mid, x$node_hi)) })))))
v3c <- function(a, s) { x <- one(V3, arm = a, set = SET[[s]]); paste0(ci(x$abm_D, x$abm_lo, x$abm_hi), "; ", num(x$det_D, 3, TRUE)) }
T_v3 <- tab(c("Step", "Own: simulation; propagator", "Coupled: simulation; propagator"),
  sapply(G, function(a) row(paste0(ANAME[[a]], " minus ", if (a == "K0m") "default KARST" else "KARST at the model's level"), v3c(a, "own"), v3c(a, "cpl"))))

# ---- the reading made after the results were seen (X1) ---
XR <- function(s, col, day, d = 2) num(one(XB, set = SET[[s]], horizon = day)[[col]], d)
xf <- function(s, a, b) one(XF, set = SET[[s]], a = a, b = b)
XD <- function(s, a, b, d = 3) { x <- xf(s, a, b); stopifnot(x$status == "ok"); ci(x$estimate, x$ci_low, x$ci_high, d) }
XS <- function(s, day = 11) one(XJ, set = SET[[s]], horizon = day)
xshare <- function(s, day) { x <- XS(s, day); paste0(num(100 * x$median_share, 0), " [", num(100 * x$share_q25, 0), ", ", num(100 * x$share_q75, 0), "]") }
XC <- c("K0", "jump_alone", "K0m", "K0m_own_start", "F1a_m", "F1b_m", "F1c_m")
XH <- c("Default KARST", "Day-0 distance alone", "KARST at the model's level", "The same, own start", "First form", "Second form", "Third form")
T_x <- tab(c("Set", "Forecast day", "Day-0 distance, % of the predicted one", XH),
  unlist(lapply(S2, function(s) c(sapply(c(11, 26, 70), function(h) row(SNAME[[s]], h, xshare(s, h), sapply(XC, function(k) XR(s, k, h)))),
    row(SNAME[[s]], "Difference to default KARST", "", "0", XD(s, "jump", "K0"), XD(s, "pred0_K0m", "K0"), XD(s, "own", "K0"), sapply(FORMS, function(a) R(s, a, "K0"))),
    row(SNAME[[s]], "Difference to KARST at the model's level, own start", "", "", "", "", "0", sapply(FORMS, function(a) XD(s, a, "own")))))))
lo0 <- function(s, a, b) xf(s, a, b)$ci_low; hi0 <- function(s, a, b) xf(s, a, b)$ci_high
holds0 <- function(s, a, b) lo0(s, a, b) < 0 & hi0(s, a, b) > 0
chk("X1 and S give the same signals", sapply(S4, function(s) sapply(c(11, 26, 70), function(h) c(XR(s, "K0", h, 6) == rho(s, "K0", h, d = 6), sapply(FORMS, function(a) XR(s, sub("-", "_", a), h, 6) == rho(s, a, h, d = 6))))))
chk("X1: day-0 distance alone, own lower than default, coupled not shown", c(hi0("own", "jump", "K0") < 0, holds0("cpl", "jump", "K0")))
chk("X1: own start lower than default on both main sets", c(hi0("own", "own", "K0") < 0, hi0("cpl", "own", "K0") < 0))
chk("X1: forms against own start, own landscapes", c(hi0("own", "F1a-m", "own") < 0, holds0("own", "F1b-m", "own"), holds0("own", "F1c-m", "own")))
chk("X1: forms against own start, coupled", c(holds0("cpl", "F1a-m", "own"), lo0("cpl", "F1b-m", "own") > 0, lo0("cpl", "F1c-m", "own") > 0))
chk("X1: share falls with the day; all coupled data sets have a day-0 distance", c(sapply(S2, function(s) diff(sapply(c(11, 26, 70), function(h) XS(s, h)$median_share)) < 0), XS("cpl")$n_with_jump == XS("cpl")$n_units))
chk("model's level above neutral in signal on the main sets, not known in the controls", c(ff("own", "K0m", "N")$ci_low > 0, ff("cpl", "K0m", "N")$ci_low > 0, sapply(c("A", "B"), function(s) ff(s, "K0m", "N")$ci_low < 0 & ff(s, "K0m", "N")$ci_high > 0)))
chk("true landscape against default in signal", c(ff("cpl", "T", "K0")$ci_low > 0, sapply(c("own", "A", "B"), function(s) ff(s, "T", "K0")$ci_low < 0 & ff(s, "T", "K0")$ci_high > 0)))
chk("added karyotypes, controls by day: 0.77 to 1.25", round(range(subset(KH, set %in% SET[c("A", "B")] & arm %in% FORMS[2:3] & version == "map" & nodes == "added" & grepl("^day", reading))$ratio), 2) == c(0.77, 1.25))
chk("controls: guardrail on the log score holds for all", subset(GU, grepl("^F-b", id))$state == "holds")
B_x_day <- tab(c("Set", "Forecast day", "Data sets", "Day-0 distance, % of the predicted one", XH, "Neutral", "True landscape"),
  unlist(lapply(S4, function(s) sapply(c(11, 26, 70), function(h) row(SNAME[[s]], h, paste0(XS(s, h)$n_units, " (", XS(s, h)$n_with_jump, ")"), xshare(s, h), sapply(c(XC, "N", "T"), function(k) XR(s, k, h)))))))
XN <- c(jump = "Day-0 distance alone", own = "KARST at the model's level, own start", pred0_K0m = "KARST at the model's level", ANAME)
B_x_diff <- { d <- XF[order(match(XF$set, SET)), ]; tab(c("Set", "Signal of", "Minus", "Units", "Bases", "Difference"),
  sapply(seq_len(nrow(d)), function(i) row(sname(d$set[i]), XN[[d$a[i]]], XN[[d$b[i]]], d$n_units[i], d$n_base[i], ci(d$estimate[i], d$ci_low[i], d$ci_high[i])))) }

# ---- appendix B ---------------------------------------------------------------------------------------------
AR <- names(ANAME)
ord <- function(d) d[order(match(d$set, SET), match(d$arm, AR)), ]
B_diff <- function(e) { d <- ord(subset(DI, engine == e)); tab(c("Set", "Forecast", "Against", "Units", "Bases", "Log score difference", "Possible gain", "Word"),
  sapply(seq_len(nrow(d)), function(i) with(d[i, ], row(sname(set), ANAME[[arm]], ANAME[[ref]], n_units, n_base, ci(D, lo, hi), if (ref == "T") "0" else ci(gamma, g_lo, g_hi, 3, FALSE), wd(word))))) }
B_fig <- function(e) { d <- ord(subset(FI, engine == e)); f <- subset(FD, engine == e)
  tab(c("Set", "Forecast", "Against", "Units", "Bases", "Selection signal, difference", "Day 11: signal; difference", "Day 26", "Day 70"),
  sapply(seq_len(nrow(d)), function(i) { x <- d[i, ]; h <- sapply(c(11, 26, 70), function(k) { y <- one(f, set = x$set, arm = x$arm, ref = x$ref, horizon = k); paste0(num(y$rho_a, 2), "; ", num(y$diff, 2, TRUE)) })
    row(sname(x$set), ANAME[[x$arm]], ANAME[[x$ref]], x$n_units, x$n_base, ci(x$estimate, x$ci_low, x$ci_high), h) })) }
B_one <- function(e) { d <- ord(subset(LS, engine == e)); tab(c("Set", "Forecast", "Units", "Bases", "Log score", "Wasserstein distance", "Starting cells that take part, %"),
  sapply(seq_len(nrow(d)), function(i) with(d[i, ], row(sname(set), ANAME[[arm]], n_units, n_base, ci(value, lo, hi, 2, FALSE), v1(W1, names(SET)[match(set, SET)], arm, 2, e), v1(SS, names(SET)[match(set, SET)], arm, 0, e, 100))))) }
B_pm <- function(e) { d <- ord(subset(PM, engine == e)); tab(c("Set", "Forecast", "Against", "Units", "Its error", "Error of the other", "Ratio", "Data sets without a frequent karyotype"),
  sapply(seq_len(nrow(d)), function(i) with(d[i, ], row(sname(set), ANAME[[arm]], ANAME[[ref]], n_units, num(arm_median, 4), num(ref_median, 4), num(ratio, 2), n_data_sets_without_major)))) }
B_lost <- { d <- unique(ord(LO)[c("set", "arm")]); tab(c("Set", "Forecast", "Day 11, %", "Day 26, %", "Day 70, %"),
  sapply(seq_len(nrow(d)), function(i) row(sname(d$set[i]), ANAME[[d$arm[i]]], sapply(c(11, 26, 70), function(h) { x <- one(LO, set = d$set[i], arm = d$arm[i], horizon = h); ci(100 * x$value, 100 * x$lo, 100 * x$hi, 2, FALSE) })))) }
DES <- as.vector(t(outer(1:3, 1:3, function(i, k) sprintf("T2-i%d-d%d", i, k))))
B_des <- function(e) { d <- unique(ord(subset(BD, engine == e))[c("set", "arm", "ref")]); tab(c("Set", "Forecast", "Against", paste0(rep(IV, each = 3), " d, depth ", 1:3)),
  sapply(seq_len(nrow(d)), function(i) { s <- names(SET)[match(d$set[i], SET)]; row(sname(d$set[i]), ANAME[[d$arm[i]]], ANAME[[d$ref[i]]], sapply(DES, function(x) dcell(s, d$arm[i], x, e, d$ref[i]))) })) }
B_bin <- function(e) { d <- unique(ord(subset(BB, engine == e))[c("set", "arm")]); tab(c("Set", "Forecast", "Below 1", "1 to 3", "Above 3"),
  sapply(seq_len(nrow(d)), function(i) row(sname(d$set[i]), ANAME[[d$arm[i]]], sapply(c("below1", "1to3", "above3"), function(b) { x <- one(BB, set = d$set[i], engine = e, arm = d$arm[i], bin = b); ci(x$value, x$lo, x$hi) })))) }
B_lev <- { q <- c(ratio_g0 = 2, ratio_m = 2, node_le0_g0 = 0, cell_le0_g0 = 0, cell_gt1_g0 = 0, cell_gt1_m = 0); d <- unique(LV[c("set", "design_id")]); d <- d[order(match(d$set, SET), d$design_id), ]
  tab(c("Set", "Design", "Data sets", "Bases", "Default level over true", "Model's level over true", "Map values ≤ 0, default level, %", "Starting cells ≤ 0, default level, %", "Starting cells > 1 per day, default level, %", "The same, model's level, %"),
  sapply(seq_len(nrow(d)), function(i) { x <- lapply(names(q), function(k) one(LV, set = d$set[i], design_id = d$design_id[i], quantity = k))
    k <- as.integer(substr(d$design_id[i], 5, 5)); row(sname(d$set[i]), paste0(IV[k], " d, depth ", substr(d$design_id[i], 8, 8)), x[[1]]$n_data_sets, x[[1]]$n_base, sapply(seq_along(q), function(j) num(x[[j]]$value * if (j > 2) 100 else 1, if (j > 2) 1 else 2))) })) }
B_kh <- function(v) { d <- ord(unique(subset(KH, version == v)[c("set", "arm", "nodes")])); RD <- c("day11", "day26", "day70", "bin:below1", "bin:1to3", "bin:above3")
  tab(c("Set", "Forecast", "Karyotypes", "Day 11", "Day 26", "Day 70", "Below 1", "1 to 3", "Above 3"),
  sapply(seq_len(nrow(d)), function(i) row(sname(d$set[i]), ANAME[[d$arm[i]]], d$nodes[i], sapply(RD, function(r) { x <- one(KH, set = d$set[i], arm = d$arm[i], nodes = d$nodes[i], version = v, reading = r)
    paste0(ci(x$Kh, x$Kh_lo, x$Kh_hi, 1, FALSE), "; ", num(x$Kh_eq, 1), "; ", num(x$ratio, 2), "; ", x$n_units, "/", x$n_units_few) })))) }
DEN <- c(s_floor = "with the floor (primary)", s_model = "the model's own", s_cal = "calibrated")
ZS <- ZS[order(match(ZS$set, SET), match(ZS$denominator, names(DEN)), match(ZS$stratum, names(STR))), ]
ZD <- ZD[order(match(ZD$set, SET), match(ZD$stratum, names(STR))), ]
B_z <- tab(c("Set", "Standard deviation", "Kind", "Data sets: with starting cells; with a karyotype", "Bases", "By starting cells", "By karyotype"),
  sapply(seq_len(nrow(ZS)), function(i) with(ZS[i, ], row(sname(set), DEN[[denominator]], STR[[stratum]], paste0(n_data_sets_cells, "; ", n_data_sets_node), paste0(n_base_cells, "; ", n_base_node), p3(cells_w0, cells_mid, cells_hi), p3(node_w0, node_mid, node_hi)))))
B_zd <- tab(c("Set", "Kind", "Bases", "Spread of the distance over the draws", "The model's own standard deviation"),
  sapply(seq_len(nrow(ZD)), function(i) with(ZD[i, ], row(sname(set), STR[[stratum]], n_base, num(sd_delta, 4), num(s_model, 4)))))
B_fail <- { d <- subset(FA, n_failed > 0); tab(c("Forecast", "Way", "Planned", "Failed (level not above 0)"), sapply(seq_len(nrow(d)), function(i) row(ANAME[[d$arm[i]]], ENG[[d$engine[i]]], d$n_planned[i], d$n_failed[i]))) }
HASH <- function(f) tab(c("File", "sha256"), sapply(f, function(x) row(paste0("`", x, "`"), paste0("`", sha(x), "`"))))
C_hash <- function() HASH(c(file.path(S, "ua_manifest.tsv"), file.path(S, manS$file), file.path(Z, "ua_z_manifest.tsv"), file.path(Z, manZ$file), file.path(RUN, "V3/v3_summary.tsv"), file.path(X, names(X_SHA)), "R/kn_ua_x1_jump_share.py", "log/UA_X1r.md", "log/UA_2A.8c.md", "briefs/UA_2A.8r_corrections.md",
  "design/D_UA_STAGE2A_r3.md", "design/D_UA_STAGE1_r4.md", "briefs/UA_2A.8_report.md", "briefs/UA_2A.8_facts.md", "briefs/UA_2A.6_formats.md",
  "R/kn_ua_s2a_report_fig.R", "R/kn_ua_s2a_report_tab_Ver2.R", file.path(DIR, c("REP_text_Ver2.md", "NOTE_text_Ver2.md")), sort(list.files(DIR, "^fig.*[.](png|pdf)$", full.names = TRUE))))

# ---- fill ---------------------------------------------------------------------------------------------------
fill <- function(from, to) {
  x <- paste(readLines(from, encoding = "UTF-8"), collapse = "\n")
  repeat {
    k <- regexpr("\\{\\{.*?\\}\\}", x, perl = TRUE); if (k < 0) break
    e <- substr(x, k + 2, k + attr(k, "match.length") - 3)
    v <- eval(parse(text = e), envir = globalenv()); if (length(v) != 1) stop("no single text: ", e)
    x <- paste0(substr(x, 1, k - 1), v, substr(x, k + attr(k, "match.length"), nchar(x)))
  }
  stopifnot(!grepl("\\bNA\\b|NaN", x))
  writeLines(x, to, useBytes = TRUE); cat(to, length(strsplit(x, "\n")[[1]]), "lines\n")
}
fill(file.path(DIR, "REP_text_Ver2.md"), "report/REP_UA_stage2A1_Ver2.md")
fill(file.path(DIR, "NOTE_text_Ver2.md"), "report/NOTE_UA_G2A1_Ver2.md")
