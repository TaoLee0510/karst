# L2D_GAP_3.4b: the check of R/kn_l2d_gap_report_check.R; report file = first argument (relative to the study folder).
root <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
S <- file.path(root, "results_local/l2d_gap/score_u1")
rd <- function(f) read.delim(file.path(S, f), stringsAsFactors = FALSE, check.names = FALSE, na.strings = c("NA", ""))
sp <- rd("gap_split.tsv"); cp <- rd("gap_compare.tsv"); un <- rd("gap_units.tsv")
fl <- rd("gap_failures.tsv"); ls_ <- rd("gap_losses.tsv")
md <- readLines(file.path(root, commandArgs(TRUE)[1]))

sets <- c("Own landscapes" = "own_pool3", "Coupling: strongest" = "cpl_str", "Coupling set at −0.50" = "cpl_m0p50",
  "Coupling set at −0.25" = "cpl_m0p25", "Coupling set at 0" = "cpl_p0p00", "Coupling set at +0.25" = "cpl_p0p25")
rdg <- c("all days" = "main", "day 11" = "day11", "day 26" = "day26", "day 70" = "day70", "rate 1.1e-4" = "lit1",
  "rate 4.9e-4" = "lit2", "rate 2.2e-3" = "lit3", "event on scattered single karyotypes" = "iso",
  "event on a chromosome" = "chr", "event in a certain context" = "ctx", "KARST's simulator" = "sim_abm_karst",
  "alfak's simulator" = "sim_abm_alfak", "without an event" = "event_free", "with an event" = "event_with",
  "15 old bases" = "old15", "10 new bases" = "new10")

# tables of the report: list of list(line, header, rows)
tabs <- list(); i <- 1
while (i <= length(md)) {
  if (grepl("^\\s*\\|", md[i])) {
    j <- i; while (j <= length(md) && grepl("^\\s*\\|", md[j])) j <- j + 1
    cells <- lapply(md[i:(j - 1)], function(l) trimws(strsplit(sub("^\\s*\\|", "", sub("\\|\\s*$", "", l)), "|", fixed = TRUE)[[1]]))
    tabs[[length(tabs) + 1]] <- list(line = i, h = cells[[1]], r = cells[-(1:2)]); i <- j
  } else i <- i + 1
}
cat("tables:", length(tabs), "at lines", sapply(tabs, `[[`, "line"), "\n")

stat <- new.env()
note <- function(tab, ok, msg) {
  s <- if (is.null(stat[[tab]])) c(0, 0) else stat[[tab]]
  stat[[tab]] <- s + c(1, !ok)
  if (!ok) cat("DIFF", tab, msg, "\n")
}
nums <- function(s) {
  s <- gsub("−", "-", gsub("(?<=\\d),(?=\\d{3})", "", s, perl = TRUE))
  m <- regmatches(s, gregexpr("[-+]?\\d+(\\.\\d+)?", s))[[1]]
  list(v = as.numeric(m), d = nchar(sub("^[^.]*\\.?", "", m)), neg = startsWith(m, "-"))
}
# compare printed numbers in a cell with source values, in order
cn <- function(tab, cell, val, where) {
  x <- nums(cell)
  if (length(x$v) != length(val)) return(note(tab, FALSE, paste(where, "count", cell, paste(val, collapse = " "))))
  for (k in seq_along(val)) {
    ok <- abs(x$v[k] - val[k]) <= 0.5 * 10^-x$d[k] + 1e-9 && !(x$neg[k] && val[k] > 0) && !(!x$neg[k] && val[k] < 0 && x$v[k] != 0)
    note(tab, ok, paste(where, "| printed", cell, "| source", signif(val[k], 8)))
  }
}
cw <- function(tab, got, want, where) note(tab, identical(gsub("\\*", "", got), want), paste(where, "| word", got, "| source", want))
g <- function(set, r) { z <- sp[sp$set == set & sp$reading == r, ]; stopifnot(nrow(z) == 1); z }
q <- function(set, r, c) { z <- cp[cp$set == set & cp$reading == r & cp$comparison == c, ]; stopifnot(nrow(z) == 1); z }
ci <- function(z) c(z$D, if (!is.na(z$lo)) c(z$lo, z$hi))
# a comparison cell: "x [lo, hi] word" or "x [no interval] word"
cc <- function(tab, cell, z, where, word = TRUE) {
  w <- trimws(sub("^.*\\]", "", cell)); head <- sub("\\][^]]*$", "]", cell)
  cn(tab, head, ci(z), where)
  if (grepl("no interval", cell)) note(tab, is.na(z$lo), paste(where, "has interval"))
  if (word) cw(tab, w, as.character(z$word), where) else note(tab, w == "" && is.na(z$word), paste(where, "word present", cell))
}
shc <- function(z, p) 100 * c(z[[paste0("share_", p)]], if (!is.na(z[[paste0("share_", p, "_lo")]])) c(z[[paste0("share_", p, "_lo")]], z[[paste0("share_", p, "_hi")]]))
gapc <- function(z) c(z$mean_gap, if (!is.na(z$gap_lo)) c(z$gap_lo, z$gap_hi))
gamc <- function(z) c(z$gamma, if (!is.na(z$gamma_lo)) c(z$gamma_lo, z$gamma_hi))
pct <- function(set, r, c) { z <- q(set, r, c); 100 * z$D / z$gamma }

bm <- aggregate(cbind(a, b, c, gap) ~ main_set + base, un, mean)
reach <- sapply(sets, function(s) median(with(bm[bm$main_set == s, ], a + b)))

T_ <- function(line) { k <- which(sapply(tabs, `[[`, "line") == line); tabs[[k]] }
lines <- sapply(tabs, `[[`, "line")
for (t in tabs) {
  h <- t$h; L <- t$line; id <- paste0("L", L)
  for (r in t$r) {
    if (h[1] == "Landscape set" && h[2] == "Gap, nat per cell" && h[4] == "Word") {          # first page
      s <- sets[[r[1]]]; z <- g(s, "main")
      cn(id, r[2], gapc(z), r[1]); cn(id, r[3], shc(z, "ab"), r[1]); cw(id, r[4], z$word, r[1])
      cc(id, r[5], q(s, "main", "Kfill-K"), r[1]); cc(id, r[6], q(s, "main", "Kfill-N"), r[1]); cc(id, r[7], q(s, "main", "K-Nmap"), r[1])
    } else if (h[1] == "Landscape set" && h[2] == "Units" && h[3] == "Bases") {              # 2.1 sizes
      s <- sets[[r[1]]]; z <- g(s, "main")
      cn(id, r[2], z$n_units, r[1]); cn(id, r[3], z$n_bases, r[1]); cn(id, r[4], z$mean_a, r[1]); cn(id, r[5], z$mean_b, r[1]); cn(id, r[6], z$mean_c, r[1])
      cn(id, r[7], gapc(z), r[1]); cn(id, r[8], c(z$median_a, z$median_b, z$median_c, z$median_gap, z$median_gap_lo, z$median_gap_hi), r[1])
    } else if (h[1] == "Landscape set" && h[2] == "Reading" && h[3] == "Bases") {            # share tables
      s <- sets[[r[1]]]; z <- g(s, rdg[[r[2]]]); w <- paste(r[1], r[2])
      cn(id, r[3], z$n_bases, w); cn(id, r[4], gapc(z), w)
      for (k in 1:4) cn(id, r[4 + k], shc(z, c("a", "b", "c", "ab")[k]), w)
      cw(id, r[9], z$word, w)
    } else if (h[1] == "Landscape set" && h[2] == "Median gap [95%]") {                       # 3.1
      s <- sets[[r[1]]]; z <- q(s, "main", "Kfill-K")
      cn(id, r[2], gamc(z), r[1]); cc(id, r[3], z, r[1]); cn(id, r[4], pct(s, "main", "Kfill-K"), r[1]); cc(id, r[5], q(s, "main", "Kfill-N"), r[1])
    } else if (h[1] == "Landscape set" && grepl("^KARST's values minus", h[2])) {            # 3.2
      s <- sets[[r[1]]]
      cc(id, r[2], q(s, "main", "K-Nmap"), r[1]); cn(id, r[3], pct(s, "main", "K-Nmap"), r[1])
      cc(id, r[4], q(s, "main", "Tmap-Nmap"), r[1], FALSE); cc(id, r[5], q(s, "main", "N-Nmap"), r[1], FALSE)
      cn(id, r[6], pct(s, "main", "N-Nmap"), r[1]); cn(id, r[7], reach[[which(sets == s)]], r[1])
    } else if (h[1] == "Landscape set" && h[2] == "Reading" && grepl("^Repair", h[3])) {     # 3.4
      s <- sets[[r[1]]]; rr <- rdg[[r[2]]]; w <- paste(r[1], r[2])
      cc(id, r[3], q(s, rr, "Kfill-K"), w); cc(id, r[4], q(s, rr, "Kfill-N"), w); cc(id, r[5], q(s, rr, "K-Nmap"), w)
    } else if (h[1] == "Landscape set" && grepl("^Data sets in", h[2])) {                    # 5
      s <- sets[[r[1]]]; np <- unique(fl$n_planned[fl$set == s]); tot <- if (s == "own_pool3") 1502 else 540
      u <- un[un$main_set == s, ]; lo <- ls_[ls_$set == s, ]
      cnt <- sum(lo$n_units[lo$cause == "counted"]); inv <- sum(lo$n_units[lo$cause == "truth invalid"])
      note(id, nrow(u) == cnt && all(lo$cause %in% c("counted", "truth invalid")), paste(s, "units rows/causes"))
      v <- c(tot, np, tot - np, 3 * np, cnt, inv, length(unique(u$base)))
      note(id, cnt + inv == 3 * np, paste(s, "counted+invalid"))
      for (k in 1:7) cn(id, r[1 + k], v[k], paste(s, k))
    } else if (h[1] == "Landscape set" && grepl("^Karyotypes on", h[2])) {                   # limits, non-viable (brief 3.3)
      s <- sets[[r[1]]]
      br <- list(own_pool3 = c(451, 1296), cpl_str = c(11255, 287), cpl_m0p50 = c(4186, 378), cpl_m0p25 = c(2096, 420), cpl_p0p00 = c(677, 454), cpl_p0p25 = c(438, 473))[[s]]
      cn(id, r[2], br[1], s); cn(id, r[3], br[2], s); cn(id, r[4], br[1] / br[2], s)
    } else if (h[1] == "New forecast") {                                                      # limits, warnings (log 3.1)
      v <- list("True landscape, KARST's starting cells" = 2773, "True values on KARST's map" = 2638, "Neutral on KARST's map" = 2150,
                "KARST with the missing starting cells added" = 108)[[r[1]]]
      if (!is.null(v)) { cn(id, r[2], v, r[1]); cn(id, r[3], 100 * v / 3308, r[1]) } else note(id, r[2] == "not counted", r[1])
    } else if (h[1] == "Landscape set" && h[2] == "Reading" && h[3] == "About") { next
    } else if (h[1] == "Set" && h[2] == "Reading" && h[3] == "Units") {                       # App B split
      s <- sets[[r[1]]]; z <- g(s, rdg[[r[2]]]); w <- paste(r[1], r[2])
      cn(id, r[3], z$n_units, w); cn(id, r[4], z$n_bases, w); cn(id, r[5], gapc(z), w)
      cn(id, r[6], c(z$mean_a, z$mean_b, z$mean_c), w)
      for (k in 1:4) cn(id, r[6 + k], shc(z, c("a", "b", "c", "ab")[k]), w)
      cn(id, r[11], c(z$median_a, z$median_b, z$median_c, z$median_gap), w); cw(id, r[12], z$word, w)
    } else if (h[1] == "Landscape set" && h[2] == "Bases" && grepl("^Bases where", h[3])) {  # parts below 0
      s <- sets[[r[1]]]; u <- un[un$main_set == s, ]; b <- bm[bm$main_set == s, ]
      v <- c(nrow(b), sum(b$a < 0), sum(b$b < 0), sum(b$c < 0), nrow(u), sum(u$a < 0), sum(u$b < 0), sum(u$c < 0), sum(u$gap < 0))
      for (k in 1:9) cn(id, r[1 + k], v[k], paste(s, "col", k + 1))
    } else if (h[1] == "Set" && h[3] == "Median gap") {                                       # App B comparisons
      s <- sets[[r[1]]]; rr <- rdg[[r[2]]]; w <- paste(r[1], r[2])
      cn(id, r[3], gamc(q(s, rr, "Kfill-K")), w)
      cc(id, r[4], q(s, rr, "Kfill-K"), w); cc(id, r[5], q(s, rr, "Kfill-N"), w); cc(id, r[6], q(s, rr, "K-Nmap"), w)
      cc(id, r[7], q(s, rr, "N-Nmap"), w, FALSE); cc(id, r[8], q(s, rr, "Tmap-Nmap"), w, FALSE)
    }
  }
}
for (t in tabs) cat("table line", t$line, "rows", length(t$r), "compared/differ",
  if (is.null(stat[[paste0("L", t$line)]])) "0 0" else stat[[paste0("L", t$line)]], "|", t$h[1], "/", t$h[2], "\n")

cat("\n== App B words table: completeness\n")
ab <- c("the split" = "split", "repair against default KARST" = "Kfill-K", "repair against neutral" = "Kfill-N", "KARST's values against equal fitness" = "K-Nmap")
have <- character(); t <- tabs[[which(sapply(tabs, function(t) identical(t$h[3], "About")))]]
for (r in t$r) have <- c(have, paste(sets[[r[1]]], rdg[[r[2]]], ab[[r[3]]], r[4], r[5]))
want <- character()
for (s in sets) for (rr in setdiff(unique(sp$reading[sp$set == s]), "main")) {
  a <- g(s, "main")$word; b <- g(s, rr)$word; if (!identical(a, b)) want <- c(want, paste(s, rr, "split", a, b))
  for (c_ in c("Kfill-K", "Kfill-N", "K-Nmap")) { a <- q(s, "main", c_)$word; b <- q(s, rr, c_)$word; if (!identical(a, b)) want <- c(want, paste(s, rr, c_, a, b)) }
}
cat("rows", length(have), "expected", length(want), "\nmissing:", setdiff(want, have), "\nextra:", setdiff(have, want), "\n")

cat("\n== rules\n")
w <- with(sp, ifelse(n_bases < 6, "not read", ifelse(share_ab_lo > .5, "mainly reach", ifelse(share_ab_hi < .5, "mainly values", "both, not separated"))))
cat("split word differs:", sum(w != sp$word, na.rm = TRUE), " share sum max err:", max(abs(sp$share_a + sp$share_b + sp$share_c - 1)),
    " ab err:", max(abs(sp$share_a + sp$share_b - sp$share_ab)), " unit sum err:", max(abs(un$a + un$b + un$c - un$gap)), "\n")
x <- cp[cp$comparison %in% c("Kfill-K", "K-Nmap"), ]
w <- with(x, ifelse(n_bases < 6, "not read", ifelse(lo > 0 & D > .1 * gamma & gamma_lo > 0, "better", ifelse(hi < 0 & D < -.1 * gamma & gamma_lo > 0, "worse",
  ifelse(lo >= -.1 * gamma & hi <= .1 * gamma & gamma_lo > 0, "no difference", ifelse(lo > 0, "ahead", ifelse(hi < 0, "behind", "not decided")))))))
x$mine <- w; y <- x[is.na(x$mine) | x$mine != sub(", size open", "", x$word), ]; cat("compare words differ:", nrow(y), "\n"); if (nrow(y)) print(y)
x <- cp[cp$comparison == "Kfill-N", ]; w <- with(x, ifelse(n_bases < 6, "not read", ifelse(lo > 0, "above", ifelse(hi < 0, "below", "not shown to differ"))))
cat("neutral words differ:", sum(w != x$word), "\n")
cat("left out resamples:", table(sp$n_resamples_left_out, useNA = "a"), "\n")

cat("\n== text checks\n")
for (s in sets) { z <- g(s, "main"); cat(s, "reach", 100 * c(z$share_ab, z$share_ab_lo, z$share_ab_hi), "N-Nmap%", pct(s, "main", "N-Nmap"), "reach med", reach[[which(sets == s)]], "\n") }
for (r in c("lit1", "lit2", "lit3", "old15")) { z <- g(if (r == "old15") "cpl_p0p25" else "own_pool3", r); cat(r, 100 * c(z$share_ab, z$share_ab_lo, z$share_ab_hi), "\n") }
cat("rates per set:\n"); print(unique(un[, c("main_set", "rate_id")]))
ub <- unique(un[un$main_set == "own_pool3", c("base", "rate_id")]); print(table(ub$rate_id)); cat("bases", length(unique(ub$base)), "pairs", nrow(ub), "\n")
for (s in sets) cat(s, "event diff", 100 * (g(s, "event_free")$share_ab - if (s == "own_pool3") NA else g(s, "event_with")$share_ab)[1], "\n") |> try(silent = TRUE)
bd <- aggregate(cbind(a, b, c) ~ main_set + base + horizon, un, mean)
cat("base-by-day means below 0:\n"); print(aggregate(cbind(a = a < 0, b = b < 0, c = c < 0) ~ main_set + horizon, bd, sum))
print(range(unlist(sp[sp$reading %in% c("main","day11","day26","day70"), c("share_a","share_b","share_c","share_ab")])))
cat("sim karst vs main:\n"); for (s in sets) cat(s, g(s,"sim_abm_karst")$word == g(s,"main")$word, sapply(c("Kfill-K","Kfill-N","K-Nmap"), function(c_) q(s,"sim_abm_karst",c_)$word == q(s,"main",c_)$word), "\n")
