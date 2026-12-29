# kn_ua_s2b_report_fig.R -- line UA, step 2B.4: figures 1 to 3 of report/REP_UA_stage2B_Ver1.md. Author: main session of line UA, 2026-12-27; written and tried on the pilot tables before the scoring.
#   Rscript R/kn_ua_s2b_report_fig.R TABLES OUT MANIFEST_SHA        run from the study folder; TABLES = score_s2b of the main label
#   Rscript R/kn_ua_s2b_report_fig.R TABLES OUT pilot-test          TABLES = tables of check A5 (pilot set names, no manifest); every figure is marked as a trial
# Reads ua_diff.tsv, ua_by_landscape.tsv and ua_guard52.tsv of the scoring, and ua_diff.tsv, ua_guard52.tsv of the pilot (stage 2A-2), each checked against its manifest.
suppressPackageStartupMessages(library(ggplot2))
a <- commandArgs(trailingOnly = TRUE); stopifnot(length(a) == 3L, dir.exists(a[1L]), dir.exists(a[2L]))
S <- a[1L]; OUT <- a[2L]; trial <- a[3L] == "pilot-test"
PD <- "results_local/ua/ua_s2a2_20261226/score_main"; PD_SHA <- "a9f6d98f9234c94193410a27aab457f557692092949affa49906ce4972cf5cf4"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
read_checked <- function(dir, file, man_sha) {
  f <- file.path(dir, file)
  if (!is.na(man_sha)) {
    mf <- file.path(dir, "ua_manifest.tsv"); stopifnot(sha(mf) == man_sha)
    man <- read.delim(mf); stopifnot(sha(f) == man$sha256[man$role == "output" & man$file == file])
  }
  d <- read.delim(f, check.names = FALSE); stopifnot(!"split" %in% names(d)); d
}
new_sha <- if (trial) NA_character_ else a[3L]
D <- read_checked(S, "ua_diff.tsv", new_sha); L <- read_checked(S, "ua_by_landscape.tsv", new_sha); G <- read_checked(S, "ua_guard52.tsv", new_sha)
PDf <- read_checked(PD, "ua_diff.tsv", PD_SHA); PG <- read_checked(PD, "ua_guard52.tsv", PD_SHA)
if (trial) { map <- c(pilot_own_pool3 = "held_own_pool3", pilot_cpl_old15 = "held_cpl_old15"); for (n in c("D", "L", "G")) { x <- get(n); i <- x$set %in% names(map); x$set[i] <- map[x$set[i]]; assign(n, x) } }

INK <- "#191919"; INK2 <- "#666666"; GRID <- "#e7e7e7"; BLUE <- "#2a78d6"; ORANGE <- "#eb6834"
base <- theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = GRID, linewidth = 0.3),
        strip.text = element_text(face = "bold", colour = INK, hjust = 0), axis.text = element_text(colour = INK2), axis.text.y = element_text(hjust = 0), axis.title = element_text(colour = INK2),
        legend.position = "top", legend.justification = "left", legend.text = element_text(colour = INK), plot.caption = element_text(colour = INK2, hjust = 0, size = 8),
        plot.caption.position = "plot", plot.background = element_rect(fill = "white", colour = NA), panel.spacing = unit(1.2, "lines"))
save2 <- function(p, name, w, h) {
  if (trial) p <- p + labs(title = "TRIAL ON THE PILOT TABLES, NOT A RESULT")
  ggsave(file.path(OUT, paste0(name, ".pdf")), p, width = w, height = h, useDingbats = FALSE)
  ggsave(file.path(OUT, paste0(name, ".png")), p, width = w, height = h, dpi = 200)
}
SETN <- c(held_own_pool3 = "Own landscapes", held_cpl_old15 = "Coupled landscapes")
PILN <- c(held_own_pool3 = "pilot_own_pool3", held_cpl_old15 = "pilot_cpl_old15")
WHEN <- c("New landscapes (this test)", "Pilot landscapes (used to choose)")
one <- function(d, ...) { k <- list(...); i <- rep(TRUE, nrow(d)); for (n in names(k)) i <- i & d[[n]] == k[[n]]; r <- d[i, , drop = FALSE]; stopifnot(nrow(r) == 1L); r }

# ---- figure 1: the differences of the log score, new against pilot landscapes, true rate ----
PAIR <- data.frame(arm = c("K0m", "F1b-m", "F1b-m", "K0m", "F1b-m"), ref = c("K0", "K0", "K0m", "N", "N"),
                   lab = c("Route 1 minus default KARST", "Route 2 minus default KARST", "Route 2 minus route 1", "Route 1 minus neutral", "Route 2 minus neutral"), stringsAsFactors = FALSE)
P1 <- do.call(rbind, lapply(names(SETN), function(s) do.call(rbind, lapply(seq_len(nrow(PAIR)), function(i) {
  x <- one(D, set = s, engine = "abm5", arm = PAIR$arm[i], ref = PAIR$ref[i]); y <- one(PDf, set = PILN[[s]], engine = "abm5", arm = PAIR$arm[i], ref = PAIR$ref[i])
  data.frame(set = s, lab = PAIR$lab[i], when = WHEN, D = c(x$D, y$D), lo = c(x$lo, y$lo), hi = c(x$hi, y$hi), n_base = c(x$n_base, y$n_base))
}))))
nb <- vapply(names(SETN), function(s) sprintf("%s (%d new, %d pilot bases)", SETN[[s]], P1$n_base[P1$set == s & P1$when == WHEN[1L]][1L], P1$n_base[P1$set == s & P1$when == WHEN[2L]][1L]), "")
P1$panel <- factor(nb[P1$set], nb); P1$lab <- factor(P1$lab, rev(PAIR$lab)); P1$when <- factor(P1$when, WHEN)
p1 <- ggplot(P1, aes(x = D, y = lab, colour = when, shape = when)) + geom_vline(xintercept = 0, colour = INK2, linewidth = 0.4) +
  geom_linerange(aes(xmin = lo, xmax = hi), position = position_dodge(width = -0.5), linewidth = 0.8, na.rm = TRUE) + geom_point(position = position_dodge(width = -0.5), size = 2.6) +
  facet_wrap(~panel, nrow = 1) + scale_colour_manual(values = c(BLUE, ORANGE), name = NULL) + scale_shape_manual(values = c(16, 17), name = NULL) +
  labs(x = "Difference of the log score, nat per cell (above 0 = the first forecast is better)", y = NULL, caption = "Medians over base landscapes, 95% intervals. True missegregation rate given.") + base
save2(p1, "fig1_new_and_pilot", 9.2, 3.9)

# ---- figure 2: route 2 (and route 1) minus default KARST and minus neutral, by landscape and missegregation rate ----
KIND <- c(chr = "Whole-chromosome event", ctx = "Context-dependent event", iso = "Isolated-karyotype event"); RATE <- c(lit1 = "1.1e-4", lit2 = "4.9e-4", lit3 = "2.2e-3")
LEV <- c(str = "strongest", m0p50 = "-0.50", m0p25 = "-0.25", p0p00 = "0", p0p25 = "+0.25"); EV <- c(yes = "with event", no = "without event")
own <- expand.grid(b = names(RATE), a = names(KIND), stringsAsFactors = FALSE); own$class <- paste0(own$a, ":", own$b); own$lab <- paste0(KIND[own$a], ", rate ", RATE[own$b])
cpl <- expand.grid(b = names(EV), a = names(LEV), stringsAsFactors = FALSE); cpl$class <- paste0(cpl$a, ":event_", cpl$b); cpl$lab <- paste0("Coupling ", LEV[cpl$a], ", ", EV[cpl$b])
ROUTE <- c(K0m = "Route 1: KARST's map only", "F1b-m" = "Route 2: all starting cells"); REF <- c(K0 = "minus default KARST", N = "minus neutral")
fig_land <- function(set, cl, name, title_note) {
  x <- L[L$set == set & grepl("true", L$rate) & L$class %in% cl$class & L$arm %in% names(ROUTE) & L$ref %in% names(REF), ]
  n <- unique(x[x$arm == "F1b-m" & x$ref == "K0", c("class", "n_data_sets", "n_base")])
  cl$lab <- sprintf("%s  (%s sets, %s bases)", cl$lab, n$n_data_sets[match(cl$class, n$class)], n$n_base[match(cl$class, n$class)])
  x$lab <- factor(cl$lab[match(x$class, cl$class)], rev(cl$lab)); x$route <- factor(ROUTE[x$arm], ROUTE); x$against <- factor(REF[x$ref], REF)
  p <- ggplot(x, aes(x = D, y = lab, colour = route, shape = route)) + geom_vline(xintercept = 0, colour = INK2, linewidth = 0.4) +
    geom_linerange(data = x[is.finite(x$lo), ], aes(xmin = lo, xmax = hi), position = position_dodge(width = -0.5), linewidth = 0.8) + geom_point(position = position_dodge(width = -0.5), size = 2.4) +
    facet_wrap(~against, nrow = 1) + scale_y_discrete(limits = rev(cl$lab)) + scale_colour_manual(values = c(BLUE, ORANGE), name = NULL) + scale_shape_manual(values = c(16, 17), name = NULL) +
    labs(x = "Difference of the log score, nat per cell (above 0 = the route is better)", y = NULL, caption = title_note) + base
  save2(p, name, 10, 0.42 * nrow(cl) + 1.5)
}
fig_land("held_own_pool3", own, "fig2_own_by_landscape", "Medians over base landscapes. No interval: fewer than 6 bases. True missegregation rate given.")
fig_land("held_cpl_old15", cpl, "fig3_coupled_by_landscape", "Medians over base landscapes, 95% intervals from 6 bases on. Missegregation rate 4.9e-4, given to the forecast.")
cat("figures written: 3\n")
