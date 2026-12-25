# kn_trj_fig_Ver2.R -- step 7.3 of line TRJ (brief briefs/TRJ_7_3.md): figures of the second report, in plain names.
#   Rscript R/kn_trj_fig_Ver2.R [fig1 fig2 fig3 fig3f fig4 fig5 ...]   (no argument: all; one R process per call)
# Inputs (Mac, mirrored tables, no split column): results_hpc/trj/trj_20261219_main/{trj_combined,trj_levels}.tsv,
#   results_hpc/trj/trj_20261219_main_sup3/{trj_same_populations,trj_ratio}.tsv
# Outputs: report/TRJ_fig_Ver2/<name>.pdf, .png (300 dpi), <name>_data.tsv ; trj_local/step7_3/counts_<name>.tsv
suppressPackageStartupMessages({library(ggplot2); library(patchwork)})
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
STUDY <- normalizePath(file.path(dirname(this), ".."))
MIR <- file.path(STUDY, "results_hpc/trj/trj_20261219_main"); SUP3 <- file.path(STUDY, "results_hpc/trj/trj_20261219_main_sup3")
OUT <- file.path(STUDY, "report/TRJ_fig_Ver2"); LOC <- file.path(STUDY, "trj_local/step7_3")
dir.create(OUT, recursive = TRUE, showWarnings = FALSE); dir.create(LOC, recursive = TRUE, showWarnings = FALSE)
rd <- function(d, f) utils::read.delim(file.path(d, f), quote = "", comment.char = "", stringsAsFactors = FALSE, check.names = FALSE, na.strings = "NA", strip.white = TRUE)
want <- commandArgs(trailingOnly = TRUE); todo <- function(n) !length(want) || n %in% want

# ---- plain names ----------------------------------------------------------------------------------------------------------------
TYPES <- c("M-G controls", "M-G global", "M-G patchy", "M-G variants", "M-F", "M-D", "N-flat")
LNAME <- c(`M-G controls` = "Random, one length scale", `M-G global` = "Random, mixed length scales, same mixture everywhere",
           `M-G patchy` = "Random, mixed length scales in patches", `M-G variants` = "Three variants of the patchy landscape",
           `M-F` = "Structured landscapes", `M-D` = "Landscapes with drivers", `N-flat` = "Flat landscape",
           `M-F:A` = "Structured: additive optimum", `M-F:E` = "Structured: pairwise epistasis", `M-F:D` = "Structured: dosage balance",
           `M-F:P` = "Structured: competing peaks", `M-F:K` = "Structured: multistate NK", `M-D:chr` = "Drivers: chromosome event",
           `M-D:ctx` = "Drivers: context-dependent event", `M-D:iso` = "Drivers: isolated karyotypes")
SUBS_F <- c("M-F:A", "M-F:E", "M-F:D", "M-F:P", "M-F:K"); SUBS_D <- c("M-D:chr", "M-D:ctx", "M-D:iso")
RATES <- c("r1", "lit1", "lit2", "lit3", "lit4"); RNAME <- c(r1 = "5e-5", lit1 = "1.1e-4", lit2 = "4.9e-4", lit3 = "2.2e-3", lit4 = "1e-2")
CASES <- c("A", "B", "C"); CNAME <- c(A = "time points 1 and 2", B = "time points 1 to 4", C = "time points 1 and 4")
CNAME2 <- c(A = "time points\n1 and 2", B = "time points\n1 to 4", C = "time points\n1 and 4")
BUILDS <- c("dev", "main"); BNAME <- c(dev = "alfak-dev", main = "alfak-main"); PAIRS <- c(dev = "M-dev", main = "M-main")
MSHORT <- c(rmse_rel_zero_d0 = "error, observed", rmse_rel_zero_d1 = "error, one step", sign_acc_01 = "right sign", pearson_d0 = "correlation, observed", pearson_d1 = "correlation, one step", cosine_pred = "similarity", change_cor = "direction", ratio = "distance moved", log_score = "log score", rmse_d0 = "error, observed", rmse_d1 = "error, one step")
MEASN <- c(rmse_rel_zero_d0 = "Fitness error, observed karyotypes", rmse_rel_zero_d1 = "Fitness error, one step away",
           sign_acc_01 = "Right sign of fitness differences", pearson_d0 = "Correlation with true fitness, observed karyotypes",
           pearson_d1 = "Correlation with true fitness, one step away", cosine_pred = "Similarity of forecast and later data",
           log_score = "Log score of the forecast", change_cor = "Agreement in the direction of change",
           ratio = "Distance moved, forecast / data", rmse_d0 = "Plain fitness error, observed karyotypes", rmse_d1 = "Plain fitness error, one step away")
FIT3 <- c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01"); FC3 <- c("cosine_pred", "change_cor", "log_score")
SIX <- c(FIT3, "cosine_pred", "log_score", "change_cor")
slug <- function(x) gsub("^_|_$", "", gsub("[^a-z0-9]+", "_", tolower(x)))
STATE_COL <- c(better = "#0072B2", worse = "#D55E00", mixed = "#F0E442", unclear = "#DDDDDD", `not evaluable` = "#FFFFFF")
STATE_TXT <- c(better = "white", worse = "white", mixed = "black", unclear = "black", `not evaluable` = "grey35")
MCOL <- c(KARST = "#0072B2", `alfak-dev` = "#E69F00", `alfak-main` = "#009E73", `KARST pairwise` = "#56B4E9", `KARST state-space` = "#CC79A7",
          `flat-landscape forecast` = "#888888", `true-landscape forecast` = "#000000")
num <- function(x) if (is.numeric(x)) ifelse(is.na(x), "NA", formatC(x, digits = 12, format = "g")) else ifelse(is.na(x), "NA", as.character(x))
wrap <- function(s, w) paste(strwrap(s, w), collapse = "\n")
write_data <- function(name, data, counts) {
  d <- as.data.frame(lapply(data, num), stringsAsFactors = FALSE)
  utils::write.table(d, file.path(OUT, paste0(name, "_data.tsv")), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!is.null(counts)) utils::write.table(cbind(figure = name, counts), file.path(LOC, paste0("counts_", name, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
}
save_fig <- function(p, name, w, h, data, counts = NULL) {
  ggsave(file.path(OUT, paste0(name, ".pdf")), p, width = w, height = h, device = grDevices::pdf, useDingbats = FALSE)
  ggsave(file.path(OUT, paste0(name, ".png")), p, width = w, height = h, dpi = 300, device = ragg::agg_png)
  write_data(name, data, counts); cat("wrote", name, "rows", nrow(data), "\n")
}

CB <- rd(MIR, "trj_combined.tsv"); LV <- rd(MIR, "trj_levels.tsv"); SP <- rd(SUP3, "trj_same_populations.tsv"); RA <- rd(SUP3, "trj_ratio.tsv")

# ---- the matrix drawing (figures 1 and 2) ---------------------------------------------------------------------------------------
# tiles: li (landscape index), ri (rate index), ci (input 1..3), bi (1 dev, 2 main), word (state), t1 (big text), t2 (small text)
draw_matrix <- function(tiles, rates, lands, title, caption, legend_words, w = 12, h = 15.5, subs_label = FALSE) {
  G <- 0.35; nr <- length(rates); nl <- length(lands); GY <- 0.4
  tiles$x <- (tiles$ri - 1) * (3 + G) + tiles$ci - 0.5; tiles$y <- -((tiles$li - 1) * (2 + GY) + tiles$bi - 0.5)
  tiles$word <- factor(tiles$word, names(STATE_COL))
  xr <- (nr - 1) * (3 + G) + 3; ytop <- 0; ybot <- -((nl - 1) * (2 + GY) + 2)
  tiles$ne <- tiles$word == "not evaluable"
  heads <- data.frame(x = (seq_len(nr) - 1) * (3 + G) + 1.5, y = 1.45, lab = paste("Missegregation rate", RNAME[rates]))
  inl <- expand.grid(ci = 1:3, ri = seq_len(nr)); inl$x <- (inl$ri - 1) * (3 + G) + inl$ci - 0.5; inl$y <- 0.55; inl$lab <- CNAME2[CASES[inl$ci]]
  rowl <- data.frame(li = seq_len(nl)); rowl$y <- -((rowl$li - 1) * (2 + GY) + 1); rowl$lab <- vapply(LNAME[lands], wrap, "", 24)
  bl <- expand.grid(li = seq_len(nl), bi = 1:2); bl$y <- -((bl$li - 1) * (2 + GY) + bl$bi - 0.5); bl$lab <- c("against\nalfak-dev", "against\nalfak-main")[bl$bi]
  fields <- expand.grid(li = seq_len(nl), ri = seq_len(nr)); fields$xmin <- (fields$ri - 1) * (3 + G); fields$xmax <- fields$xmin + 3
  fields$ymax <- -((fields$li - 1) * (2 + GY)); fields$ymin <- fields$ymax - 2
  # legend row
  lg <- data.frame(word = factor(names(legend_words), names(STATE_COL)), lab = unname(legend_words))
  lg$x <- 0.5 + (seq_len(nrow(lg)) - 1) * min(3.4, (xr - 1) / nrow(lg)); lg$y <- ybot - 1.2
  cap_y <- ybot - 2.4
  p <- ggplot() +
    geom_tile(data = tiles, aes(x, y, fill = word), width = 0.94, height = 0.94, colour = "grey50", linewidth = 0.15) +
    geom_segment(data = tiles[tiles$ne, ], aes(x = x - 0.47, xend = x + 0.47, y = y - 0.47, yend = y + 0.47), colour = "grey88", linewidth = 0.2) +
    geom_rect(data = fields, aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax), fill = NA, colour = "black", linewidth = 0.4) +
    geom_text(data = tiles, aes(x, y + 0.08, label = t1, colour = word), size = 2.3, lineheight = 0.85, vjust = 0, show.legend = FALSE) +
    geom_text(data = tiles[nzchar(tiles$t2), ], aes(x, y - 0.06, label = t2, colour = word), size = 2.15, lineheight = 0.85, vjust = 1, show.legend = FALSE) +
    geom_text(data = heads, aes(x, y, label = lab), size = 2.8, fontface = "bold") +
    geom_text(data = inl, aes(x, y, label = lab), size = 2.15, lineheight = 0.85, vjust = 0) +
    geom_text(data = rowl, aes(-2.3, y, label = lab), size = 2.5, hjust = 1, lineheight = 0.9) +
    geom_text(data = bl, aes(-0.1, y, label = lab), size = 2.15, hjust = 1, lineheight = 0.85) +
    geom_tile(data = lg, aes(x, y, fill = word), width = 0.7, height = 0.7, colour = "grey50", linewidth = 0.2) +
    geom_text(data = lg, aes(x + 0.55, y, label = lab), size = 2.3, hjust = 0, lineheight = 0.9) +
    annotate("text", x = -6.8, y = cap_y, label = wrap(caption, floor(w * 14.5)), hjust = 0, vjust = 1, size = 2.4, lineheight = 0.95) +
    annotate("text", x = -6.8, y = 2.8, label = title, hjust = 0, vjust = 1, size = 3.6, fontface = "bold") +
    scale_fill_manual(values = STATE_COL, guide = "none") + scale_colour_manual(values = STATE_TXT, guide = "none") +
    coord_cartesian(xlim = c(-6.8, xr + 0.1), ylim = c(cap_y - 1.5, 2.9), expand = FALSE) + theme_void() +
    theme(plot.margin = margin(4, 4, 4, 4), plot.background = element_rect(fill = "white", colour = NA))
  p
}
word_counts <- function(lab3) {
  nb <- rowSums(lab3 == "better"); nw <- rowSums(lab3 == "worse")
  ifelse(nb + nw == 0, "", paste0(ifelse(nb > 0, paste0(nb, " better"), ""), ifelse(nb > 0 & nw > 0, "\n", ""), ifelse(nw > 0, paste0(nw, " worse"), "")))
}
wrap_ne <- function(s) ifelse(s == "not evaluable", "not\nevaluable", s)

# ---- figure 1: the two matrices ----------------------------------------------------------------------------------------------------
fig1 <- function(kind, armname) {
  rates <- if (armname == "default") RATES else RATES[-1]
  labs3 <- if (kind == "fitted") paste0("label_", FIT3) else paste0("label_", c("change_cor", "cosine_pred", "log_score"))
  sumcol <- if (kind == "fitted") "summary_2" else "summary_1"
  d <- CB[CB$arm == armname & CB$type %in% TYPES & CB$rate_set %in% rates, ]
  d$li <- match(d$type, TYPES); d$ri <- match(d$rate_set, rates); d$ci <- match(d$case, CASES); d$bi <- match(d$build, BUILDS)
  d$word <- d[[sumcol]]; lab3 <- as.matrix(d[, labs3]); d$n_better <- rowSums(lab3 == "better"); d$n_worse <- rowSums(lab3 == "worse")
  d$t2 <- word_counts(lab3); d$t1 <- wrap_ne(d$word)
  nm <- if (kind == "fitted") "matrix_fitted_landscape" else "matrix_forecast"; if (armname == "oracle") nm <- paste0(nm, "_true_rate")
  ttl <- paste0(if (kind == "fitted") "Fitted landscape: KARST compared with alfak, " else "Forecast of later time points: KARST compared with alfak, ",
                if (armname == "default") "rate assumed to be 5e-5" else "true rate given to the method")
  meas <- if (kind == "fitted") "fitness error at observed karyotypes, fitness error one step away, right sign of fitness differences" else "similarity of forecast and later data, log score of the forecast, agreement in the direction of change"
  cap <- paste0("Each field (landscape and missegregation rate) holds 2 x 3 tiles: upper row against alfak-dev, lower row against alfak-main; columns are the three inputs. ",
                "A tile summarises three measures (", meas, "), each compared on the same populations. Rule: better = at least one of the three is better and none is worse; ",
                "worse = at least one is worse and none is better; mixed = at least one better and at least one worse; unclear = none better, none worse, at least one unclear; ",
                "not evaluable = all three not evaluable (fewer than 6 base landscapes). The lines in a tile give how many of the three are better or worse.",
                if (kind == "fitted") " On the flat landscape no relative fitness measure exists, so its tiles are not evaluable." else "")
  p <- draw_matrix(d, rates, TYPES, ttl, cap, c(better = "better", worse = "worse", mixed = "mixed", unclear = "unclear", `not evaluable` = "not evaluable"))
  dat <- data.frame(source = "trj_combined.tsv", key = paste(d$arm, d$type, d$rate_set, d$case, d$build, sep = "|"), summary_column = sumcol, landscape = LNAME[d$type],
                    missegregation_rate = RNAME[d$rate_set], input = CNAME[d$case], against = BNAME[d$build], word = d$word, n_better = d$n_better, n_worse = d$n_worse,
                    lab1 = lab3[, 1], lab2 = lab3[, 2], lab3 = lab3[, 3], row.names = NULL)
  cnt <- data.frame(expected = length(TYPES) * length(rates) * 6, in_source = nrow(d), drawn = nrow(d),
                    empty_fields = sum(d$word == "not evaluable"), reason = "every field has a row; tiles 'not evaluable' are drawn as such (fewer than 6 base landscapes, or no relative measure on the flat landscape)")
  save_fig(p, nm, 12, 15.5, dat, cnt)
}
if (todo("fig1")) for (k in c("fitted", "forecast")) for (a in c("default", "oracle")) fig1(k, a)

# ---- figure 2: one matrix per measure -----------------------------------------------------------------------------------------------
fig2 <- function(ms, armname) {
  rates <- if (armname == "default") RATES else RATES[-1]
  d <- SP[SP$arm == armname & SP$measure == ms & SP$landscape_key %in% TYPES & SP$rate_key %in% rates & SP$points == (if (ms %in% FIT3) "-" else "pooled"), ]
  d$li <- match(d$landscape_key, TYPES); d$ri <- match(d$rate_key, rates); d$ci <- match(d$case, CASES); d$bi <- ifelse(d$pair == "M-dev", 1L, 2L)
  d$word <- ifelse(is.na(d$label), "unclear", d$label); stopifnot(!any(is.na(d$label)), all(d$published))
  d$t1 <- wrap_ne(d$word); d$t2 <- paste0("n = ", d$n_pop)
  nm <- paste0("measure_", slug(MEASN[ms])); if (armname == "oracle") nm <- paste0(nm, "_true_rate")
  ttl <- paste0(MEASN[ms], ": KARST compared with alfak, ", if (armname == "default") "rate assumed to be 5e-5" else "true rate given to the method")
  scale_txt <- c(rmse_rel_zero_d0 = "1 = no better than assuming no differences; lower is better", rmse_rel_zero_d1 = "1 = no better than assuming no differences; lower is better",
                 sign_acc_01 = "0.5 = chance; higher is better", cosine_pred = "higher is better", log_score = "higher is better", change_cor = "higher is better")
  cap <- paste0("Measure: ", MEASN[ms], " (", scale_txt[ms], "). Each field (landscape and missegregation rate) holds 2 x 3 tiles: upper row against alfak-dev, lower row against alfak-main; ",
                "columns are the three inputs. A tile gives the published label of KARST against the alfak build, with the number of populations behind it (n); both methods are compared on the same populations. ",
                "Not evaluable: fewer than 6 base landscapes",
                if (ms %in% FIT3) "; on the flat landscape no relative fitness measure exists." else ".")
  p <- draw_matrix(d, rates, TYPES, ttl, cap, c(better = "KARST better", worse = "KARST worse", unclear = "unclear", `not evaluable` = "not evaluable"))
  dat <- data.frame(source = "trj_same_populations.tsv", key = d$key_karst, landscape = LNAME[d$landscape_key], missegregation_rate = RNAME[d$rate_key], input = CNAME[d$case],
                    against = BNAME[ifelse(d$pair == "M-dev", "dev", "main")], measure = MEASN[ms], label = d$word, n_pop = d$n_pop, n_base = d$n_base, row.names = NULL)
  cnt <- data.frame(expected = length(TYPES) * length(rates) * 6, in_source = nrow(d), drawn = nrow(d), empty_fields = sum(d$word == "not evaluable"),
                    reason = "every field has a row; 'not evaluable' tiles are drawn as such")
  save_fig(p, nm, 12, 15.5, dat, cnt)
}
if (todo("fig2")) for (ms in SIX) for (a in c("default", "oracle")) fig2(ms, a)

# ---- figure 3: two pages per landscape ---------------------------------------------------------------------------------------------
OFF <- c(`M-dev|K` = -0.36, `M-dev|A` = -0.2, `M-main|K` = 0.2, `M-main|A` = 0.36)
REFV <- c(rmse_rel_zero_d0 = 1, rmse_rel_zero_d1 = 1, sign_acc_01 = 0.5, pearson_d0 = 0, pearson_d1 = 0, change_cor = 0, ratio = 1)
page_block <- function(land, ms, ylim, yname, with_flat, tag) {
  d <- SP[SP$arm == "default" & SP$landscape_key == land & SP$measure %in% ms & SP$rate_key %in% RATES, ]
  d <- d[d$points == (if (any(ms %in% c(FIT3, "pearson_d0", "pearson_d1", "rmse_d0", "rmse_d1"))) "-" else "pooled"), ]
  d$m <- match(d$measure, ms)
  mk <- function(who) {
    k <- if (who == "K") "karst" else "alfak"
    data.frame(source = "trj_same_populations.tsv", key = d[[paste0("key_", k)]], measure = d$measure, case = d$case, rate_key = d$rate_key, pair = d$pair,
               method = if (who == "K") "KARST" else BNAME[ifelse(d$pair == "M-dev", "dev", "main")], m = d$m,
               level = d[[paste0("level_", k)]], low = d[[paste0("level_", k, "_low")]], high = d[[paste0("level_", k, "_high")]],
               xpos = d$m + OFF[paste0(d$pair, "|", who)], n_pop = d$n_pop, n_base = d$n_base, label = d$label, published = d$published, stringsAsFactors = FALSE)
  }
  pts <- rbind(mk("K"), mk("A"))
  lo <- ylim[1] + 0.06 * diff(ylim); hi <- ylim[2] - 0.0 * diff(ylim)
  pts$plot_y <- pmin(pmax(pts$level, lo), hi); pts$plot_lo <- pmin(pmax(pts$low, lo), hi); pts$plot_hi <- pmin(pmax(pts$high, lo), hi)
  pts$beyond <- ifelse(is.finite(pts$level) & pts$level > hi, "above", ifelse(is.finite(pts$level) & pts$level < lo, "below", ""))
  pts$input <- factor(CNAME[pts$case], CNAME); pts$rate <- factor(paste("Missegregation rate", RNAME[pts$rate_key]), paste("Missegregation rate", RNAME[RATES]))
  pts$method <- factor(pts$method, names(MCOL))
  # pair marks and counts (one per pair and measure)
  pr <- d; pr$input <- factor(CNAME[pr$case], CNAME); pr$rate <- factor(paste("Missegregation rate", RNAME[pr$rate_key]), paste("Missegregation rate", RNAME[RATES]))
  pr$xc <- pr$m + ifelse(pr$pair == "M-dev", -0.28, 0.28)
  pr$few <- pr$n_base < 6
  pr$mark <- ifelse(pr$few, "too few", ifelse(is.na(pr$label), "none", ifelse(pr$label == "better", "KARST better", ifelse(pr$label == "worse", "KARST worse", "unclear"))))
  ymark <- ylim[2] + 0.235 * diff(ylim); ycount <- ylim[1] + 0.0 * diff(ylim)
  pr$ymark <- ymark; pr$ycount <- ycount
  # references
  ref <- data.frame(measure = names(REFV), v = REFV); ref <- ref[ref$measure %in% ms, ]; ref$m <- match(ref$measure, ms)
  # flat-landscape and true-landscape forecast marks
  fl <- NULL
  if (with_flat) {
    lv <- LV[LV$analysis == 1 & LV$arm == "default" & LV$type == land & LV$member %in% c("N", "T") & LV$measure %in% setdiff(ms, "ratio") & LV$points == "pooled", ]
    f1 <- data.frame(source = "trj_levels.tsv", key = paste(lv$analysis, lv$member, lv$case, lv$arm, lv$type, lv$rate_set, lv$points, lv$generator, lv$support, lv$measure, sep = "|"),
                     measure = lv$measure, case = lv$case, rate_key = lv$rate_set, method = ifelse(lv$member == "N", "flat-landscape forecast", "true-landscape forecast"),
                     level = lv$median, low = lv$low, high = lv$high, n_pop = lv$n_units, n_base = lv$n_base, stringsAsFactors = FALSE)
    if ("ratio" %in% ms) {
      rr <- RA[RA$arm == "default" & RA$landscape_key == land & RA$member %in% c("N", "T") & RA$points == "pooled", ]
      f2 <- data.frame(source = "trj_ratio.tsv", key = rr$key, measure = "ratio", case = rr$case, rate_key = rr$rate_key, method = rr$method, level = rr$median, low = rr$low,
                       high = rr$high, n_pop = rr$n_pop, n_base = rr$n_base, stringsAsFactors = FALSE)
      f1 <- rbind(f1, f2)
    }
    f1$m <- match(f1$measure, ms); f1$xpos <- f1$m + ifelse(f1$method == "flat-landscape forecast", -0.06, 0.06)
    f1 <- f1[is.finite(f1$level), ]
    f1$plot_y <- pmin(pmax(f1$level, lo), hi); f1$beyond <- ifelse(f1$level > hi, "above", ifelse(f1$level < lo, "below", ""))
    f1$input <- factor(CNAME[f1$case], CNAME); f1$rate <- factor(paste("Missegregation rate", RNAME[f1$rate_key]), paste("Missegregation rate", RNAME[RATES]))
    f1$method <- factor(f1$method, names(MCOL)); fl <- f1
  }
  beyond <- pts[pts$beyond != "", ]; if (!is.null(fl)) beyond <- rbind(beyond[, c("input", "rate", "m", "xpos", "plot_y", "level", "beyond", "method")], fl[fl$beyond != "", c("input", "rate", "m", "xpos", "plot_y", "level", "beyond", "method")])
  beyond$lab <- paste0(ifelse(beyond$beyond == "above", "^", "v"), trimws(formatC(beyond$level, digits = 3, format = "g")))
  R <- diff(ylim)
  beyond$rowk <- 1 + (beyond$m %% 2)
  beyond$ylab <- ylim[2] + (0.045 + 0.085 * (beyond$rowk - 1)) * R
  beyond$xlab <- ifelse(is.na(match(as.character(beyond$method), c("KARST", "alfak-dev", "alfak-main"))), beyond$m, beyond$xpos)
  p <- ggplot() +
    geom_segment(data = ref[rep(1, 0), ], aes(x = m, xend = m, y = v, yend = v)) +
    { if (nrow(ref)) geom_segment(data = merge(ref, expand.grid(input = factor(CNAME, CNAME), rate = factor(paste("Missegregation rate", RNAME[RATES]), paste("Missegregation rate", RNAME[RATES])))),
                                  aes(x = m - 0.44, xend = m + 0.44, y = v, yend = v), colour = "grey45", linewidth = 0.5) } +
    geom_linerange(data = pts[is.finite(pts$level), ], aes(x = xpos, ymin = plot_lo, ymax = plot_hi, colour = method), linewidth = 0.3) +
    geom_point(data = pts[is.finite(pts$level), ], aes(x = xpos, y = plot_y, colour = method), size = 1.3, shape = 16) +
    { if (!is.null(fl)) geom_point(data = fl, aes(x = xpos, y = plot_y, colour = method), size = 1.1, shape = 18, alpha = 0.6) } +
    geom_text(data = beyond, aes(x = xlab, y = ylab, label = lab, colour = method), size = 2.15, hjust = 0.5, vjust = 0.5, show.legend = FALSE) +
    geom_point(data = pr[pr$mark != "none", ], aes(x = xc, y = ymark, shape = mark), size = 1.6, colour = "black", stroke = 0.5) +
    geom_text(data = pr, aes(x = xc, y = ycount, label = n_pop), size = 2.15, vjust = 1.1) +
    geom_point(data = data.frame(x = NA_real_, y = NA_real_, mark = c("KARST better", "KARST worse", "unclear", "too few")), aes(x = x, y = y, shape = mark), colour = "black", size = 1.6, stroke = 0.5, na.rm = TRUE, show.legend = c(shape = TRUE, colour = FALSE), inherit.aes = FALSE) +
    geom_point(data = data.frame(x = NA_real_, y = NA_real_, method = factor(if (with_flat) names(MCOL)[c(1:3, 6:7)] else names(MCOL)[1:3], names(MCOL))), aes(x = x, y = y, colour = method), size = 1.3, shape = 16, na.rm = TRUE, show.legend = c(colour = TRUE, shape = FALSE), inherit.aes = FALSE) +
    facet_grid(input ~ rate, scales = "fixed") +
    scale_x_continuous(breaks = seq_along(ms), labels = unname(MSHORT[ms]), limits = c(0.45, length(ms) + 0.55), expand = c(0, 0)) +
    scale_y_continuous(limits = c(ylim[1] - 0.12 * diff(ylim), ylim[2] + 0.30 * diff(ylim)), breaks = pretty(ylim, 5)[pretty(ylim, 5) >= ylim[1] & pretty(ylim, 5) <= ylim[2]], expand = c(0, 0)) +
    scale_colour_manual(NULL, values = MCOL, breaks = if (with_flat) names(MCOL)[c(1:3, 6:7)] else names(MCOL)[1:3], limits = if (with_flat) names(MCOL)[c(1:3, 6:7)] else names(MCOL)[1:3], drop = FALSE) +
    scale_shape_manual("Published label", values = c(`KARST better` = 2, `KARST worse` = 6, unclear = 1, `too few` = 4), limits = c("KARST better", "KARST worse", "unclear", "too few"), labels = c("KARST better", "KARST worse", "unclear", "too few base landscapes (no value)"), drop = FALSE) +
    labs(x = NULL, y = yname) + theme_bw(base_size = 7) +
    theme(strip.text = element_text(size = 6.5), axis.text.x = element_text(size = 6.2, angle = 40, hjust = 1, vjust = 1), axis.text.y = element_text(size = 6), legend.position = "bottom",
          panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(), panel.spacing = unit(0.2, "lines"), legend.text = element_text(size = 6.5),
          legend.title = element_text(size = 6.5), axis.title.y = element_text(size = 6.5), legend.key.size = unit(0.35, "cm"))
  dat <- rbind(cbind(pts[, c("source", "key", "measure", "case", "rate_key", "method", "level", "low", "high", "n_pop", "n_base")], published_label = pts$label, plotted_value = pts$plot_y, beyond_axis = pts$beyond),
               if (!is.null(fl)) cbind(fl[, c("source", "key", "measure", "case", "rate_key", "method", "level", "low", "high", "n_pop", "n_base")], published_label = NA_character_, plotted_value = fl$plot_y, beyond_axis = fl$beyond))
  list(p = p, data = dat, exp_pairs = nrow(d), few = sum(pr$few), tag = tag)
}
LANDS3 <- TYPES
fig3_fitness <- function(land) {
  flat <- land == "N-flat"; ms <- if (flat) c("rmse_d0", "rmse_d1") else c(FIT3, "pearson_d0", "pearson_d1")
  lim <- if (flat) c(-0.06, 0.45) else c(-0.5, 1.5)
  b <- page_block(land, ms, lim, if (flat) "Plain fitness error" else "Value (references: error 1, sign 0.5, correlation 0)", FALSE, "fit")
  nm <- paste0("page_", slug(LNAME[land]), "_fitness")
  ttl <- paste0(LNAME[land], ": fitted landscape, KARST and alfak on the same populations, rate assumed to be 5e-5")
  cap <- paste0("Dots: median over base landscapes with 95% interval; KARST and one alfak build are compared on the same populations (pair of dots), once for alfak-dev and once for alfak-main; ",
                "the number under a pair is the number of populations. Mark above a pair: published label (KARST better, KARST worse, unclear); a cross = fewer than 6 base landscapes, no value shown. ",
                if (flat) "On the flat landscape the relative fitness error does not exist (all true fitnesses are equal, so assuming no differences is exact), so the plain errors are shown; lower is better."
                else "Fitness errors: 1 = no better than assuming no differences, lower is better. Right sign: 0.5 = chance. Correlation: 0 = none. Values beyond the axis are drawn at its edge and written in the lines above the panel (^ above, v below). Grey line: reference value. Axis names in full: 'error, observed' = Fitness error, observed karyotypes; 'error, one step' = Fitness error, one step away; 'right sign' = Right sign of fitness differences; 'correlation, observed / one step' = Correlation with true fitness, at observed karyotypes / one step away.")
  p <- b$p + plot_annotation(title = ttl, caption = wrap(cap, 200), theme = theme(plot.title = element_text(size = 9, face = "bold"), plot.caption = element_text(size = 6.2, hjust = 0, lineheight = 0.95)))
  cnt <- data.frame(expected_pairs = b$exp_pairs, expected_expected = length(RATES) * 3 * 2 * length(ms), drawn_pairs = b$exp_pairs - b$few, marked_too_few = b$few,
                    reason = "pair with fewer than 6 base landscapes is marked 'too few' with its number of populations")
  save_fig(p, nm, 12, 8.6, b$data, cnt)
}
fig3_forecast <- function(land) {
  b1 <- page_block(land, c("cosine_pred", "change_cor", "ratio"), c(-1, 2.5), "Value (references: direction 0, distance 1)", TRUE, "fc1")
  lsv <- SP[SP$arm == "default" & SP$landscape_key == land & SP$measure == "log_score" & SP$points == "pooled", ]
  q <- c(lsv$level_karst, lsv$level_alfak, LV$median[LV$analysis == 1 & LV$arm == "default" & LV$type == land & LV$measure == "log_score" & LV$points == "pooled" & LV$member %in% c("N", "T")])
  q <- q[is.finite(q)]; lim2 <- c(floor(min(q) - 0.5), ceiling(max(q) + 0.5)); if (!is.finite(lim2[1])) lim2 <- c(-16, 0)
  b2 <- page_block(land, "log_score", lim2, "Log score (own scale)", TRUE, "fc2")
  nm <- paste0("page_", slug(LNAME[land]), "_forecast")
  ttl <- paste0(LNAME[land], ": forecast of later time points, KARST and alfak on the same populations, rate assumed to be 5e-5")
  cap <- paste0("Dots: median over base landscapes with 95% interval; KARST and one alfak build are compared on the same populations (pair of dots), once for alfak-dev and once for alfak-main; the number under a pair is the number of populations. ",
                "Mark above a pair: published label; a cross = fewer than 6 base landscapes, no value shown. Diamonds: forecast from the flat landscape and from the true landscape; they rest on their own populations, not the pair's. ",
                "Similarity and direction: higher is better; distance moved: 1 = right, above = too far, below = too little. Lower block: log score on its own scale, higher is better. Values beyond the axis are drawn at its edge and written in the lines above the panel (^ above, v below). Axis names in full: similarity = Similarity of forecast and later data; direction = Agreement in the direction of change; distance moved = Distance moved, forecast / data.")
  p <- (b1$p + theme(legend.position = "none")) / (b2$p + theme(strip.text.x = element_blank())) + plot_layout(heights = c(1, 0.9))
  p <- p + plot_annotation(title = ttl, caption = wrap(cap, 200), theme = theme(plot.title = element_text(size = 9, face = "bold"), plot.caption = element_text(size = 6.2, hjust = 0, lineheight = 0.95)))
  dat <- rbind(cbind(block = "similarity, direction, distance", b1$data), cbind(block = "log score", b2$data))
  cnt <- data.frame(expected_pairs = b1$exp_pairs + b2$exp_pairs, expected_expected = length(RATES) * 3 * 2 * 4, drawn_pairs = b1$exp_pairs + b2$exp_pairs - b1$few - b2$few,
                    marked_too_few = b1$few + b2$few, reason = "pair with fewer than 6 base landscapes is marked 'too few' with its number of populations")
  save_fig(p, nm, 12, 12.5, dat, cnt)
}
if (todo("fig3")) for (l in LANDS3) fig3_fitness(l)
if (todo("fig3f")) for (l in LANDS3) fig3_forecast(l)

# ---- figure 4: sub-types ---------------------------------------------------------------------------------------------------------------
fig4 <- function(subs, nmbase) for (ms in SIX) {
  d <- SP[SP$arm == "default" & SP$landscape_key %in% subs & SP$measure == ms & SP$points == (if (ms %in% FIT3) "-" else "pooled"), ]
  d$ri <- match(d$rate_key, RATES); d$row <- (match(d$landscape_key, subs) - 1) * 3 + match(d$case, CASES); d$b <- ifelse(d$pair == "M-dev", "alfak-dev", "alfak-main")
  d$share <- (d$n_better - d$n_worse) / pmax(d$n_pop, 1); d$share[d$n_pop == 0] <- NA
  d$txt <- ifelse(d$n_pop == 0, "none", paste0(d$n_better, " / ", d$n_equal, " / ", d$n_worse, ifelse(d$n_base < 6, " *", "")))
  d$ry <- factor(d$row, rev(seq_len(length(subs) * 3)), rev(paste0(LNAME[rep(subs, each = 3)], ", ", CNAME[rep(CASES, length(subs))])))
  d$rx <- factor(RNAME[d$rate_key], RNAME[RATES]); d$bf <- factor(d$b, c("alfak-dev", "alfak-main"))
  nm <- paste0(nmbase, "_", slug(MEASN[ms]))
  ttl <- paste0(if (nmbase == "subtypes_structured") "Structured landscapes by type: " else "Landscapes with drivers by type: ", MEASN[ms], ", rate assumed to be 5e-5")
  cap <- paste0("Each tile gives the number of populations in which KARST is better / equal / worse than the alfak build, on the same populations; colour = share better minus share worse (blue: more better, red: more worse, white: balanced; grey: no populations). ",
                "* = fewer than 6 base landscapes. These are counts of populations and no test: no label exists for the fitted landscape of a sub-type. Columns: missegregation rate.")
  p <- ggplot(d, aes(rx, ry, fill = share)) + geom_tile(colour = "grey50", linewidth = 0.2) +
    geom_text(aes(label = txt, colour = !is.na(share) & abs(share) > 0.6), size = 2.2, show.legend = FALSE) +
    scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = "black")) +
    scale_fill_gradient2(low = "#D55E00", mid = "white", high = "#0072B2", midpoint = 0, limits = c(-1, 1), na.value = "grey85", name = "Share better minus share worse") +
    facet_wrap(~bf, nrow = 1) + labs(title = ttl, caption = wrap(cap, 190), x = "Missegregation rate", y = NULL) + theme_bw(base_size = 7) +
    theme(panel.grid = element_blank(), axis.text.y = element_text(size = 6.2), axis.text.x = element_text(size = 6.2), legend.position = "bottom", legend.text = element_text(size = 6.2),
          legend.title = element_text(size = 6.5), strip.text = element_text(size = 7), plot.title = element_text(size = 9, face = "bold"), plot.caption = element_text(size = 6.2, hjust = 0, lineheight = 0.95),
          legend.key.width = unit(1.2, "cm"), legend.key.height = unit(0.3, "cm"))
  dat <- data.frame(source = "trj_same_populations.tsv", key = d$key_karst, landscape = LNAME[d$landscape_key], input = CNAME[d$case], missegregation_rate = RNAME[d$rate_key], against = d$b,
                    measure = MEASN[ms], n_better = d$n_better, n_equal = d$n_equal, n_worse = d$n_worse, n_pop = d$n_pop, n_base = d$n_base, share_better_minus_worse = d$share, tile_text = d$txt, row.names = NULL)
  cnt <- data.frame(expected = length(subs) * 3 * 5 * 2, in_source = nrow(d), drawn = nrow(d), empty_fields = sum(d$n_pop == 0), reason = "tiles with no populations are drawn grey with 'none'")
  save_fig(p, nm, 12, if (length(subs) == 5) 8.6 else 6.2, dat, cnt)
}
if (todo("fig4")) { fig4(SUBS_F, "subtypes_structured"); fig4(SUBS_D, "subtypes_drivers") }

# ---- figure 5: distance moved by time point -----------------------------------------------------------------------------------------------
fig5 <- function(case) {
  d <- RA[RA$arm == "default" & RA$case == case & RA$points != "pooled" & RA$landscape_key %in% TYPES & RA$rate_key %in% RATES, ]
  d$x <- as.integer(sub("^tp", "", d$points)); d$land <- factor(vapply(LNAME[d$landscape_key], wrap, "", 22), vapply(LNAME[TYPES], wrap, "", 22)); d$rate <- factor(paste("Missegregation rate", RNAME[d$rate_key]), paste("Missegregation rate", RNAME[RATES]))
  d$method <- factor(d$method, names(MCOL)); mem <- levels(droplevels(d$method)); off <- (match(d$method, levels(droplevels(d$method))) - (length(mem) + 1) / 2) * 0.09; d$xn <- d$x + off
  p <- ggplot(d[is.finite(d$median), ], aes(xn, median, colour = method)) + geom_hline(yintercept = 1, colour = "grey40", linewidth = 0.3) +
    geom_linerange(aes(ymin = low, ymax = high), linewidth = 0.3, na.rm = TRUE) + geom_point(size = 0.8, na.rm = TRUE) +
    facet_grid(land ~ rate) + scale_x_continuous(breaks = sort(unique(d$x))) + scale_y_log10() + scale_colour_manual(NULL, values = MCOL, drop = TRUE) +
    labs(title = paste0("Distance moved by the forecast, divided by the distance moved by the data, per time point; input ", CNAME[case], ", rate assumed to be 5e-5"),
         caption = wrap(paste0("Median over base landscapes with 95% interval (log scale); line at 1 = right distance, above = forecast moves too far, below = too little. Missing points: fewer than 6 base landscapes or no value at that time point. ",
                               "Forecast from the flat landscape and from the true landscape rest on their own populations."), 190), x = "Time point", y = "Distance moved, forecast / data") +
    theme_bw(base_size = 7) + theme(strip.text.y = element_text(size = 6.2, angle = 0, hjust = 0), strip.text.x = element_text(size = 6.5), legend.position = "bottom", panel.grid.minor = element_blank(),
                                    axis.text = element_text(size = 6), legend.text = element_text(size = 6.5), plot.title = element_text(size = 9, face = "bold"), plot.caption = element_text(size = 6.2, hjust = 0, lineheight = 0.95),
                                    panel.spacing = unit(0.2, "lines"))
  nm <- paste0("distance_by_time_point_", slug(CNAME[case]))
  dat <- data.frame(source = "trj_ratio.tsv", key = d$key, landscape = LNAME[d$landscape_key], missegregation_rate = RNAME[d$rate_key], input = CNAME[d$case], method = as.character(d$method), time_point = d$x,
                    n_pop = d$n_pop, n_base = d$n_base, median = d$median, low = d$low, high = d$high, row.names = NULL)
  cnt <- data.frame(expected = length(TYPES) * 5 * length(mem) * length(unique(d$x)), in_source = nrow(d), drawn = sum(is.finite(d$median)), empty_fields = sum(!is.finite(d$median)), reason = "no value: fewer than 6 base landscapes")
  save_fig(p, nm, 12, 15, dat, cnt)
}
if (todo("fig5")) for (cs in CASES) fig5(cs)
