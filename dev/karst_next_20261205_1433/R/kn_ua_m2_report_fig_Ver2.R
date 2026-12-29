# kn_ua_m2_report_fig_Ver2.R -- line UA, module M2: figures of report/REP_UA_M2_Ver2.md (labels corrected after the number check, by the main session). Author: UA_M2.10, 2026-12-29.
#   Rscript R/kn_ua_m2_report_fig_Ver2.R      run from the study folder, under the lock results_local/l2d_mac_r_lock
# Reads m2_map.tsv, m2_map_by.tsv, m2_fc.tsv, m2_fc_by.tsv of the scoring; each is checked against the manifest.
suppressPackageStartupMessages(library(ggplot2))
S <- "results_local/ua/ua_s3m2_20261229/score_m2"; OUT <- "report/fig_UA_M2"
SHA <- "b4e6a39d4000fdba27468b5a6fb22c8ea9b9ce5dae57c3efaf46eb441f24a6fa"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
mf <- file.path(S, "m2_manifest.tsv"); stopifnot(sha(mf) == SHA); man <- read.delim(mf)
rd <- function(n) { f <- file.path(S, n); stopifnot(sha(f) == man$sha256[man$role == "output" & man$file == n]); d <- read.delim(f, check.names = FALSE, quote = ""); stopifnot(!"split" %in% names(d)); d }
M <- rd("m2_map.tsv"); B <- rd("m2_map_by.tsv"); FC <- rd("m2_fc.tsv"); FB <- rd("m2_fc_by.tsv")

INK <- "#191919"; INK2 <- "#666666"; GRID <- "#e7e7e7"; BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; GREY <- "#8a8a8a"
base <- theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = GRID, linewidth = 0.3),
        strip.text = element_text(face = "bold", colour = INK, hjust = 0), axis.text = element_text(colour = INK2), axis.text.y = element_text(hjust = 0), axis.title = element_text(colour = INK2),
        legend.position = "top", legend.justification = "left", legend.title = element_blank(), legend.text = element_text(colour = INK), plot.caption = element_text(colour = INK2, hjust = 0, size = 8),
        plot.caption.position = "plot", plot.background = element_rect(fill = "white", colour = NA), panel.spacing = unit(1.2, "lines"))
save2 <- function(p, name, w, h) {
  ggsave(file.path(OUT, paste0(name, "_Ver2.pdf")), p, width = w, height = h, useDingbats = FALSE)
  ggsave(file.path(OUT, paste0(name, "_Ver2.png")), p, width = w, height = h, dpi = 200)
}
SETN <- c(own_pool3 = "Own landscapes", cpl_old15 = "Coupled landscapes")
FAULT <- c(E = "Large steps fitted too low", S = "Wrong sign on large steps", W = "Steps off by at least the threshold")
GIVEN <- c(true = "true rate given", default = "default rate given")

# ---- figure 1: the readings of the map; the reading that fell is drawn with its own interval (98.3%), the ten others with 99.5% ----
d <- M[(M$point == 2 & !(M$fault == "E" & M$rate == "true")) | (M$point == 1 & M$fault == "E"), ]; stopifnot(nrow(d) == 10L)
d$row <- factor(paste0(FAULT[d$fault], ",\n", GIVEN[d$rate]), levels = rev(as.vector(t(outer(FAULT, GIVEN, paste, sep = ",\n")))))
d$panel <- factor(SETN[d$set], levels = SETN)
d$what <- factor(c(rises = "Shown to rise (breaks the rule)", falls = "Shown to fall", `not shown to rise` = "No change counted by the rule")[d$state], levels = c("Shown to rise (breaks the rule)", "Shown to fall", "No change counted by the rule"))
stopifnot(!anyNA(d$what), !anyNA(d$row))
p1 <- ggplot(d, aes(y = row)) + geom_vline(xintercept = 0, colour = INK2, linewidth = 0.4) + geom_vline(xintercept = 1, colour = INK2, linewidth = 0.3, linetype = "dashed") +
  geom_errorbar(aes(xmin = 100 * lo, xmax = 100 * hi, colour = what), width = 0, linewidth = 0.9, orientation = "y") +
  geom_point(aes(x = 100 * diff_mean, colour = what), size = 3) +
  geom_point(aes(x = 100 * diff_median), shape = 23, size = 2.2, fill = "white", colour = INK, position = position_nudge(y = -0.22)) +
  facet_wrap(~panel) + scale_colour_manual(values = c(ORANGE, BLUE, GREY), drop = FALSE) +
  labs(x = "New trend minus default trend, share of cases, points (left of 0: fewer faults)", y = NULL,
       caption = "Dot and line: mean over base landscapes, 99.5% interval (large steps fitted too low, true rate given: 98.3%). White diamond: median over base landscapes.\nDashed: 1 point, the smallest rise the rule counts. The first fault (event only on the side with cells) does not occur on the coupled landscapes.") + base
save2(p1, "fig1_map_readings", 10, 5)

# ---- figure 2: the shares by missegregation rate of the landscape ----
b <- B[B$by == "true_rate" & B$fault %in% c("S", "W") & B$set %in% names(SETN), ]
LV <- c("own_pool3 lit1" = "Own, 1.1e-4", "own_pool3 lit2" = "Own, 4.9e-4", "own_pool3 lit3" = "Own, 2.2e-3", "cpl_old15 lit2" = "Coupled, 4.9e-4")
b$row <- factor(LV[paste(b$set, b$level)], levels = rev(LV)); stopifnot(nrow(b) == 16L, !anyNA(b$row))
FW <- c(S = "Wrong sign on\nlarge steps", W = "Steps off by at least\nthe threshold"); b$fr <- factor(FW[b$fault], levels = FW); b$gc <- factor(c(true = "True rate given to the fit", default = "Default rate (5e-5) given to the fit")[b$rate], levels = c("True rate given to the fit", "Default rate (5e-5) given to the fit"))
sg <- function(x) sub("-", "\u2212", ifelse(round(100 * x, 1) == 0, "0.0", sprintf("%+.1f", 100 * x)))
b$lab <- sprintf("%s [%s, %s]", sg(b$diff_mean), sg(b$lo), sg(b$hi))
l <- rbind(data.frame(b[c("row", "fr", "gc")], x = b$share_default, form = "Default trend"), data.frame(b[c("row", "fr", "gc")], x = b$share_g3, form = "New trend"))
p2 <- ggplot(b, aes(y = row)) + geom_segment(aes(x = 100 * share_default, xend = 100 * share_g3, yend = row), colour = GREY, linewidth = 0.8) +
  geom_point(data = l, aes(x = 100 * x, fill = form), shape = 21, size = 3, colour = INK) + geom_text(aes(x = 116, label = lab), hjust = 1, size = 3, colour = INK2) +
  facet_grid(fr ~ gc) + scale_fill_manual(values = c(`Default trend` = "white", `New trend` = BLUE)) + scale_x_continuous(limits = c(0, 118), breaks = seq(0, 80, 20)) +
  labs(x = "Share of cases with the fault, %, mean over base landscapes", y = NULL, caption = "Rows: landscape set and true missegregation rate. Right: difference in points with its 95% interval.") + base + theme(strip.text.y = element_text(angle = -90, hjust = 0.5))
save2(p2, "fig2_map_by_rate", 10.5, 5.2)

# ---- figure 3: the forecast, new minus default trend ----
a <- FC[FC$kind == "log_score", ]; a <- data.frame(set = a$set, rate = a$rate, level = "all", v = a$D, lo = a$lo, hi = a$hi)
f <- FB[FB$measure == "log_score" & FB$arm %in% c("G3", "G3+default") & FB$ref %in% c("F1b-m", "F1b-m+default") & ((FB$set == "own_pool3" & FB$by == "true_rate") | (FB$set == "cpl_old15" & FB$by == "coupling")), ]
f <- rbind(a, data.frame(set = f$set, rate = f$rate, level = f$level, v = f$value, lo = f$lo, hi = f$hi)); stopifnot(nrow(f) == 24L, !anyNA(f$lo))
RL <- c("own_pool3 all" = "All own landscapes", "own_pool3 lit1" = "True rate 1.1e-4", "own_pool3 lit2" = "True rate 4.9e-4", "own_pool3 lit3" = "True rate 2.2e-3", "cpl_old15 all" = "All coupled landscapes", "cpl_old15 str" = "Coupling strongest",
        "cpl_old15 m0p50" = "Coupling \u22120.50", "cpl_old15 m0p25" = "Coupling \u22120.25", "cpl_old15 p0p00" = "Coupling 0", "cpl_old15 p0p25" = "Coupling +0.25", "bg-G all" = "Controls A", "bg-MG all" = "Controls B")
f$row <- factor(RL[paste(f$set, f$level)], levels = rev(RL)); f$panel <- factor(c(own_pool3 = "Own landscapes", cpl_old15 = "Coupled landscapes,\ntrue rate 4.9e-4", `bg-G` = "Controls", `bg-MG` = "Controls")[f$set], levels = c("Own landscapes", "Coupled landscapes,\ntrue rate 4.9e-4", "Controls"))
stopifnot(!anyNA(f$row)); f$given <- factor(c(true = "True rate given", default = "Default rate given")[f$rate], levels = c("Default rate given", "True rate given"))
pd <- position_dodge(width = 0.55)
p3 <- ggplot(f, aes(y = row, x = v, colour = given)) + geom_vline(xintercept = 0, colour = INK2, linewidth = 0.4) +
  geom_errorbar(aes(xmin = lo, xmax = hi), width = 0, linewidth = 0.8, orientation = "y", position = pd) + geom_point(size = 2.4, position = pd) +
  facet_grid(panel ~ ., scales = "free_y", space = "free_y") + scale_colour_manual(values = c(`True rate given` = BLUE, `Default rate given` = ORANGE), breaks = c("True rate given", "Default rate given")) +
  labs(x = "Log score, new trend minus default trend, nat per cell (right of 0: the new trend is better)", y = NULL,
       caption = "Median over base landscapes, 95% interval. For scale: the possible gain (true landscape minus default trend) is 0.75 (own) and 0.68 (coupled) at the true rate.") + base + theme(strip.text.y = element_text(angle = 0))
stopifnot(sprintf("%.2f", FC$gamma[FC$kind == "log_score" & FC$rate == "true" & FC$set == "own_pool3"]) == "0.75", sprintf("%.2f", FC$gamma[FC$kind == "log_score" & FC$rate == "true" & FC$set == "cpl_old15"]) == "0.68")
save2(p3, "fig3_forecast", 9.5, 6)
cat("figures written\n")
