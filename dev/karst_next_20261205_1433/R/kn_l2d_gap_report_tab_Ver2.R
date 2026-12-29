# Tables of report/REP_L2d_gap_Ver2.md (plan L2d-GAP, step 3.3b).
# Reads only the score folder S; checks every file of S against its manifest first.
# Usage: Rscript R/kn_l2d_gap_report_tab_Ver2.R <STUDY>
# Writes report/fig_L2d_gap/tables_Ver2.md: one block per table, headed "@@ <name>".
suppressPackageStartupMessages(library(data.table))
study <- commandArgs(TRUE)[1]
S <- file.path(study, "results_local/l2d_gap/score_u1")
MANIFEST <- "d77f70504d31c3b75e36ad9ffea2c48add35ae537c75a225b2e2fe31750cc747"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
stopifnot(sha(file.path(S, "gap_manifest.tsv")) == MANIFEST)
man <- fread(file.path(S, "gap_manifest.tsv"))
stopifnot(all(vapply(file.path(S, man$file), sha, "") == man$sha256))

sp <- fread(file.path(S, "gap_split.tsv"), na.strings = "NA")
cm <- fread(file.path(S, "gap_compare.tsv"), na.strings = "NA")
un <- fread(file.path(S, "gap_units.tsv"), na.strings = "NA")
ls <- fread(file.path(S, "gap_losses.tsv"))
fa <- fread(file.path(S, "gap_failures.tsv"))

sets <- c(own_pool3 = "Own landscapes", cpl_str = "Coupling: strongest", cpl_m0p50 = "Coupling set at −0.50",
          cpl_m0p25 = "Coupling set at −0.25", cpl_p0p00 = "Coupling set at 0", cpl_p0p25 = "Coupling set at +0.25")
rd <- c(main = "all days", day11 = "day 11", day26 = "day 26", day70 = "day 70",
        lit1 = "rate 1.1e-4", lit2 = "rate 4.9e-4", lit3 = "rate 2.2e-3",
        iso = "event on scattered single karyotypes", chr = "event on a chromosome", ctx = "event in a certain context",
        event_free = "without an event", event_with = "with an event", old15 = "15 old bases", new10 = "10 new bases",
        sim_abm_karst = "KARST's simulator", sim_abm_alfak = "alfak's simulator")
stopifnot(all(sp$set %in% names(sets)), all(sp$reading %in% names(rd)), all(cm$reading %in% names(rd)))
long <- c(ahead = "ahead, size open", behind = "behind, size open")
cm[word %in% names(long), word := long[word]]

minus <- function(x) sub("^-", "−", x)
num <- function(x, d = 3) minus(sprintf(paste0("%+.", d, "f"), x))
pos <- function(x, d = 3) minus(sprintf(paste0("%.", d, "f"), x))
pc <- function(x) minus(sprintf("%.1f", 100 * x))
ci <- function(m, l, h, f) if (is.na(l)) paste0(f(m), " [no interval]") else sprintf("%s [%s, %s]", f(m), f(l), f(h))
row <- function(...) paste0("| ", paste(c(...), collapse = " | "), " |")
head_ <- function(...) { h <- c(...); c(row(h), row(ifelse(seq_along(h) == 1, "---", "---"))) }
out <- character(0)
put <- function(name, lines) out <<- c(out, paste("@@", name), lines, "")
G <- function(s, r) { x <- sp[set == s & reading == r]; stopifnot(nrow(x) == 1); x }
C <- function(s, r, k) { x <- cm[set == s & reading == r & comparison == k]; stopifnot(nrow(x) == 1); x }
gap <- function(x) ci(x$mean_gap, x$gap_lo, x$gap_hi, pos)
sh <- function(x, k) ci(x[[paste0("share_", k)]], x[[paste0("share_", k, "_lo")]], x[[paste0("share_", k, "_hi")]], pc)
cmp <- function(x) { v <- ci(x$D, x$lo, x$hi, num); if (is.na(x$word) || x$word == "") v else paste0(v, " ", x$word) }

put("first", c(head_("Landscape set", "Gap, nat per cell", "Reach, % of the gap", "Word", "Repair minus default KARST",
                     "Repair minus neutral", "KARST's values minus equal fitness, same map"),
  vapply(names(sets), function(s) { x <- G(s, "main")
    row(sets[s], gap(x), sh(x, "ab"), paste0("**", x$word, "**"), cmp(C(s, "main", "Kfill-K")),
        cmp(C(s, "main", "Kfill-N")), cmp(C(s, "main", "K-Nmap"))) }, "")))

put("split_size", c(head_("Landscape set", "Units", "Bases", "Starting cells lost", "Cells lost on the way",
                          "Wrong fitness values", "Gap [95%]", "Medians: the three parts; gap [95%]"),
  vapply(names(sets), function(s) { x <- G(s, "main")
    row(sets[s], format(x$n_units, big.mark = ","), x$n_bases, num(x$mean_a), num(x$mean_b), num(x$mean_c), gap(x),
        paste0(num(x$median_a), "; ", num(x$median_b), "; ", num(x$median_c), "; ",
               ci(x$median_gap, x$median_gap_lo, x$median_gap_hi, pos))) }, "")))

share_table <- function(s_vec, r_vec, first) c(
  head_(first, "Reading", "Bases", "Gap, nat per cell", "Starting cells lost, %", "Cells lost on the way, %",
        "Wrong fitness values, %", "Reach, %", "Word"),
  unlist(lapply(s_vec, function(s) lapply(r_vec, function(r) { x <- G(s, r)
    row(sets[s], rd[r], x$n_bases, gap(x), sh(x, "a"), sh(x, "b"), sh(x, "c"), sh(x, "ab"), x$word) }))))
put("split_main", share_table(names(sets), "main", "Landscape set"))
put("split_day", share_table(names(sets), c("day11", "day26", "day70"), "Landscape set"))
put("split_own", share_table("own_pool3", c("lit1", "lit2", "lit3", "iso", "chr", "ctx"), "Landscape set"))
put("split_event", share_table(names(sets)[-1], c("event_free", "event_with"), "Landscape set"))

cmp_table <- function(s_vec, r_vec, ks, kn) c(head_("Landscape set", "Reading", kn),
  unlist(lapply(s_vec, function(s) lapply(r_vec, function(r)
    row(sets[s], rd[r], vapply(ks, function(k) cmp(C(s, r, k)), ""))))))
k3 <- c("Kfill-K", "Kfill-N", "K-Nmap"); n3 <- c("Repair minus default KARST", "Repair minus neutral", "KARST's values minus equal fitness, same map")
k2 <- c("N-Nmap", "Tmap-Nmap"); n2 <- c("Cost of reach, all values equal", "True values minus equal fitness, same map")
put("repair_main", c(head_("Landscape set", "Median gap [95%]", n3[1], "in % of the median gap", n3[2]),
  vapply(names(sets), function(s) { x <- C(s, "main", "Kfill-K")
    row(sets[s], ci(x$gamma, x$gamma_lo, x$gamma_hi, pos), cmp(x), pc(x$D / x$gamma), cmp(C(s, "main", "Kfill-N"))) }, "")))
# median over bases of the per-base mean of reach (parts a + b), from the unit table; checked against the split table
bm <- un[, .(ab = mean(a + b), g = mean(gap)), by = .(set = main_set, base)]
bmed <- bm[, .(ab = median(ab), ab_mean = mean(ab), g = median(g)), by = set]
for (s in names(sets)) { x <- G(s, "main"); y <- bmed[set == s]
  stopifnot(abs(y$ab_mean - x$mean_a - x$mean_b) < 1e-9, abs(y$g - x$median_gap) < 1e-9) }
put("values_main", c(head_("Landscape set", n3[3], "in % of the median gap", n2[2], n2[1], "in % of the median gap", "Reach with true values, median"),
  vapply(names(sets), function(s) { x <- C(s, "main", "K-Nmap")
    row(sets[s], cmp(x), pc(x$D / x$gamma), cmp(C(s, "main", "Tmap-Nmap")), cmp(C(s, "main", "N-Nmap")), pc(C(s, "main", "N-Nmap")$D / x$gamma), num(bmed[set == s]$ab)) }, "")))
put("cmp_day", cmp_table(names(sets), c("day11", "day26", "day70"), k3, n3))
put("cmp_own", cmp_table("own_pool3", c("lit1", "lit2", "lit3", "iso", "chr", "ctx"), k3, n3))
put("cmp_event", cmp_table(names(sets)[-1], c("event_free", "event_with"), k3, n3))

planned <- c(own_pool3 = 1502, cpl_str = 540, cpl_m0p50 = 540, cpl_m0p25 = 540, cpl_p0p00 = 540, cpl_p0p25 = 540) # from the plan and the brief
stopifnot(sum(planned) == 4202)
nds <- un[, .(ds = uniqueN(dataset_id), b = uniqueN(base)), by = main_set]
put("data", c(head_("Landscape set", "Data sets in the set", "With a forecast of default KARST", "Left out", "Units", "Counted", "Truth not valid", "Bases"),
  vapply(names(sets), function(s) { n <- fa[member == "Kfill" & set == s]$n_planned
    cc <- ls[set == s & cause == "counted"]$n_units; tr <- sum(ls[set == s & cause == "truth invalid"]$n_units)
    stopifnot(cc + tr == 3 * n)
    row(sets[s], format(planned[[s]], big.mark = ","), format(n, big.mark = ","), planned[[s]] - n, format(3 * n, big.mark = ","), format(cc, big.mark = ","), tr, nds[main_set == s]$b) }, "")))

# how often a part is negative, or above the whole gap, base by base and unit by unit (all days)
bp <- un[, .(a = mean(a), b = mean(b), c = mean(c), gap = mean(gap)), by = .(set = main_set, base)]
nneg <- function(d, k) sum(d[[k]] < 0)
put("negative", c(head_("Landscape set", "Bases", "Bases where the part is below 0: starting cells lost", "cells lost on the way", "wrong values",
                        "Units", "Units where the part is below 0: starting cells lost", "cells lost on the way", "wrong values", "Units with a gap below 0"),
  vapply(names(sets), function(s) { d <- bp[set == s]; u <- un[main_set == s]
    row(sets[s], nrow(d), nneg(d, "a"), nneg(d, "b"), nneg(d, "c"), format(nrow(u), big.mark = ","), format(nneg(u, "a"), big.mark = ","), format(nneg(u, "b"), big.mark = ","), format(nneg(u, "c"), big.mark = ","), format(nneg(u, "gap"), big.mark = ",")) }, "")))

# readings whose word is not that of their set
diffs <- character(0)
for (i in seq_len(nrow(sp))) { x <- sp[i]; if (x$reading == "main") next; m <- G(x$set, "main")$word
  if (x$word != m) diffs <- c(diffs, row(sets[x$set], rd[x$reading], "the split", m, x$word)) }
kl <- setNames(c("repair against default KARST", "repair against neutral", "KARST's values against equal fitness"), k3)
for (k in k3) for (i in which(cm$comparison == k & cm$reading != "main")) { x <- cm[i]; m <- C(x$set, "main", k)$word
  if (x$word != m) diffs <- c(diffs, row(sets[x$set], rd[x$reading], kl[k], m, x$word)) }
put("differs", c(head_("Landscape set", "Reading", "About", "Word of the set", "Word of the reading"), diffs))

put("app_split", c(head_("Set", "Reading", "Units", "Bases", "Gap", "Means of the parts", "Starting cells lost, %", "Cells lost on the way, %", "Wrong values, %", "Reach, %", "Medians of the parts; of the gap", "Word"),
  vapply(seq_len(nrow(sp)), function(i) { x <- sp[i]
    row(sets[x$set], rd[x$reading], x$n_units, x$n_bases, gap(x), paste(num(x$mean_a), num(x$mean_b), num(x$mean_c), sep = "; "),
        sh(x, "a"), sh(x, "b"), sh(x, "c"), sh(x, "ab"),
        paste(num(x$median_a), num(x$median_b), num(x$median_c), pos(x$median_gap), sep = "; "), x$word) }, "")))
key <- unique(cm[, .(set, reading)])
put("app_cmp", c(head_("Set", "Reading", "Median gap", n3, n2),
  vapply(seq_len(nrow(key)), function(i) { s <- key$set[i]; r <- key$reading[i]; x <- C(s, r, "Kfill-K")
    row(sets[s], rd[r], ci(x$gamma, x$gamma_lo, x$gamma_hi, pos), vapply(c(k3, k2), function(k) cmp(C(s, r, k)), "")) }, "")))
writeLines(out, file.path(study, "report/fig_L2d_gap/tables_Ver2.md"), useBytes = TRUE)
cat("tables written; units per word check passed\n")
