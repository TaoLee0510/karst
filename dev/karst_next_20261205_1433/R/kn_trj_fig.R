# kn_trj_fig.R -- step 6.1 part B of line TRJ (brief briefs/TRJ_6_1.md): the figures of the report, from the mirrored tables only (no split column, no id).
#   Rscript R/kn_trj_fig.R [fig1 fig1s fig2 fig2o fig3 fig4 fig5 ...]      (no argument: all; at most 2 R processes at a time, so run one list per process)
# Inputs (Mac): results_hpc/trj/trj_20261219_main/{trj_levels,trj_cells,trj_position,trj_combined}.tsv and
#               results_hpc/trj/trj_20261219_main_sup/trj_levels_tp.tsv (part A). Outputs: report/TRJ_fig/<name>.pdf, .png (300 dpi), <name>_data.tsv, and
#               counts_<name>.tsv (rows expected, drawn, and the reason for each missing cell).
suppressPackageStartupMessages(library(ggplot2))
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
STUDY <- normalizePath(file.path(dirname(this), ".."))
MIR <- file.path(STUDY, "results_hpc/trj/trj_20261219_main"); SUP <- file.path(STUDY, "results_hpc/trj/trj_20261219_main_sup")
OUT <- file.path(STUDY, "report/TRJ_fig"); dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
rd <- function(d, f) utils::read.delim(file.path(d, f), quote = "", comment.char = "", stringsAsFactors = FALSE, check.names = FALSE, na.strings = "NA")
want <- commandArgs(trailingOnly = TRUE)
todo <- function(n) !length(want) || n %in% want

# ---- names, colours ------------------------------------------------------------------------------------------------------------
MEMBERS <- c("K", "K-pw", "K-ss", "A-dev", "A-main", "N", "T", "NC")
MNAME <- c(K = "KARST default", `K-pw` = "KARST pairwise", `K-ss` = "KARST state-space", `A-dev` = "alfak-dev", `A-main` = "alfak-main",
           N = "flat-landscape reference", T = "true-landscape reference", NC = "no change")
# Okabe-Ito colours; line type and shape as second cue
MCOL <- c(K = "#0072B2", `K-pw` = "#56B4E9", `K-ss` = "#CC79A7", `A-dev` = "#E69F00", `A-main` = "#009E73", N = "#666666", T = "#000000", NC = "#A6761D")
MSHP <- c(K = 16, `K-pw` = 3, `K-ss` = 4, `A-dev` = 17, `A-main` = 15, N = 1, T = 8, NC = 5)
MLTY <- c(K = "solid", `K-pw` = "solid", `K-ss` = "solid", `A-dev` = "solid", `A-main` = "solid", N = "dashed", T = "dotted", NC = "dotdash")
TYPES <- c("M-G controls", "N-flat", "M-G global", "M-G patchy", "M-G variants", "M-F", "M-D")
TNAME <- c(`M-G controls` = "Single-wavelength GRF\ncontrols (M-G controls)", `N-flat` = "Flat landscape\n(N-flat)", `M-G global` = "Mixed GRF, global\n(M-G global)",
           `M-G patchy` = "Mixed GRF, patchy\n(M-G patchy)", `M-G variants` = "Variants of one mix\n(M-G variants)", `M-F` = "Families A, E, D, P, K\n(M-F)", `M-D` = "Driver layer\n(M-D)")
# rate levels, ordered by value (values: R/kn_run2_lib.R beta_levels; the note DT_TRJ.md holds no values)
RATES <- c("r1", "lit1", "lit2", "lit3", "lit4"); RLAB <- c(r1 = "5e-5 (r1)", lit1 = "1.1e-4 (lit1)", lit2 = "4.9e-4 (lit2)", lit3 = "2.2e-3 (lit3)", lit4 = "1e-2 (lit4)")
CASES <- c("A", "B", "C"); CNAME <- c(A = "Case A: first 2 time points", B = "Case B: first 4 time points", C = "Case C: time points 1 and 4")
CSH <- c(A = "A: first 2 time points", B = "B: first 4 time points", C = "C: time points 1 and 4")
TNAME_ONE <- c(`M-G controls` = "Single-wavelength controls", `N-flat` = "Flat landscape", `M-G global` = "Mixed global", `M-G patchy` = "Mixed patchy", `M-G variants` = "Mixed variants", `M-F` = "Families A-K (M-F)", `M-D` = "Driver layer (M-D)")
MEAS <- c(change_cor = "Change correlation", cosine_pred = "Cosine similarity, forecast vs observed", log_score = "Log score",
          rmse_rel_zero_d0 = "Relative RMSE, nodes at distance 0 (lower is better)", rmse_rel_zero_d1 = "Relative RMSE, nodes at distance 1 (lower is better)",
          sign_acc_01 = "Sign accuracy, pairs at distance 0 and 1")
fT <- function(x) factor(x, TYPES, TNAME[TYPES]); fR <- function(x) factor(x, RATES, RLAB[RATES]); fC <- function(x) factor(x, CASES, CNAME[CASES])
fM <- function(x) factor(x, MEMBERS, MNAME[MEMBERS])
scale_member <- function(lty = TRUE) list(scale_colour_manual(NULL, values = setNames(MCOL, MNAME[names(MCOL)]), drop = TRUE), scale_shape_manual(NULL, values = setNames(MSHP, MNAME[names(MSHP)]), drop = TRUE),
                                if (lty) scale_linetype_manual(NULL, values = setNames(MLTY, MNAME[names(MLTY)]), drop = TRUE))
base_theme <- function() theme_bw(base_size = 9) + theme(strip.text.y = element_text(angle = 0, size = 7, hjust = 0), strip.text.x = element_text(size = 7.5), legend.position = "bottom",
                                                         panel.grid.minor = element_blank(), panel.spacing = unit(0.25, "lines"), plot.title = element_text(size = 10, face = "bold"),
                                                         plot.subtitle = element_text(size = 8), axis.text = element_text(size = 6.5))
num <- function(x) if (is.numeric(x)) ifelse(is.na(x), "NA", formatC(x, digits = 15, format = "g")) else ifelse(is.na(x), "NA", as.character(x))
save_fig <- function(p, name, w, h, data, counts) {
  st <- ggplot2::get_labs(p)$subtitle; if (!is.null(st)) p <- p + labs(subtitle = paste(strwrap(st, floor(w * 11)), collapse = "\n"))
  ggsave(file.path(OUT, paste0(name, ".pdf")), p, width = w, height = h, device = grDevices::pdf, useDingbats = FALSE)
  ggsave(file.path(OUT, paste0(name, ".png")), p, width = w, height = h, dpi = 300, device = ragg::agg_png)
  d <- as.data.frame(lapply(data, num), stringsAsFactors = FALSE)
  utils::write.table(d, file.path(OUT, paste0(name, "_data.tsv")), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!is.null(counts)) utils::write.table(counts, file.path(OUT, paste0("counts_", name, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
  cat("wrote", name, "rows", nrow(data), "\n")
}
# panels in which nothing is drawn get a text mark
empty_marks <- function(d, vars, valuecol) {
  g <- unique(d[, vars, drop = FALSE]); g$has <- vapply(seq_len(nrow(g)), function(i) any(is.finite(d[[valuecol]][Reduce(`&`, lapply(vars, function(v) d[[v]] == g[[v]][i]))])), NA)
  g[!g$has, vars, drop = FALSE]
}

LV <- rd(MIR, "trj_levels.tsv"); CE <- rd(MIR, "trj_cells.tsv"); PO <- rd(MIR, "trj_position.tsv"); CB <- rd(MIR, "trj_combined.tsv")
LKEY <- function(x) paste(x$analysis, x$member, x$case, x$arm, x$type, x$rate_set, x$points, x$generator, x$support, x$measure, sep = "|")

offx <- function(m, set, step) (match(m, set) - (length(set) + 1) / 2) * step     # explicit x offset per member: the same in every cell, present partner or not
SUBN <- " Each level is taken over the units where that member is evaluable, so the members of one panel can rest on different populations (mostly at lit3 and lit4); a gap between two lines is not a paired comparison (figure 2 is)."
# ---- figure 1 -----------------------------------------------------------------------------------------------------------------
if (todo("fig1")) for (case in CASES) for (ms in c("change_cor", "cosine_pred", "log_score")) {
  L <- rd(SUP, "trj_levels_tp.tsv"); L <- L[L$analysis == 1 & L$arm == "default" & L$case == case & L$measure == ms, ]
  mem <- c("K", "A-dev", "A-main", "N", "T", "NC"); w <- L[L$member %in% mem, ]; w$x <- as.integer(sub("^tp", "", w$points))
  nm <- sprintf("fig1_%s_case%s", ms, case)
  w$source <- "trj_levels_tp.tsv"; w$key <- LKEY(w)
  w$xn <- w$x + offx(w$member, mem, 0.11)
  d <- transform(w, member_f = fM(member), type_f = fT(type), rate_f = fR(rate_set))
  em <- empty_marks(d, c("type_f", "rate_f"), "median")
  p <- ggplot(d, aes(xn, median, colour = member_f, shape = member_f, linetype = member_f, group = member_f)) +
    geom_line(linewidth = 0.35, na.rm = TRUE) + geom_pointrange(aes(ymin = low, ymax = high), size = 0.12, linewidth = 0.25, na.rm = TRUE) +
    { if (nrow(em)) geom_text(data = transform(em, xx = mean(range(d$x))), aes(x = xx, y = Inf, label = "no level\n(fewer than 6 base landscapes)"), inherit.aes = FALSE, vjust = 1.2, size = 2, colour = "grey30") } +
    facet_grid(type_f ~ rate_f, scales = "free_y") + scale_x_continuous(breaks = sort(unique(d$x))) + scale_member() +
    labs(title = sprintf("%s at each trajectory point, %s, default arm", MEAS[[ms]], CNAME[[case]]), subtitle = paste0("Median over base landscapes of the per-landscape mean; bars: 95% interval; all methods in one panel; default arm = beta 5e-5 for all fits.", SUBN),
         x = "Trajectory point (time point number)", y = paste("Level of", tolower(MEAS[[ms]]))) + base_theme()
  exp_rows <- length(mem) * length(unique(d$x)) * 7 * 5
  cnt <- data.frame(figure = nm, expected = exp_rows, in_source = nrow(w), drawn = sum(is.finite(w$median)), absent_in_source = exp_rows - nrow(w), median_NA_below_6_base = sum(!is.finite(w$median)),
                    reason = "absent: member has no evaluable unit in the cell (e.g. no record at that rate or the reference has no value); NA: fewer than 6 base landscapes")
  save_fig(p, nm, 15, 15.5, w[, c("source", "key", "member", "case", "arm", "type", "rate_set", "points", "measure", "n_units", "n_base", "median", "low", "high")], cnt)
}
if (todo("fig1s")) for (ms in c("change_cor", "cosine_pred", "log_score")) {
  L <- rd(SUP, "trj_levels_tp.tsv"); L <- L[L$analysis == 1 & L$arm == "default" & L$case == "B" & L$measure == ms, ]
  mem <- c("K", "K-pw", "K-ss", "N", "T"); w <- L[L$member %in% mem, ]; w$x <- as.integer(sub("^tp", "", w$points)); nm <- sprintf("fig1s_%s", ms)
  w$source <- "trj_levels_tp.tsv"; w$key <- LKEY(w)
  w$xn <- w$x + offx(w$member, mem, 0.13)
  d <- transform(w, member_f = fM(member), type_f = fT(type), rate_f = fR(rate_set)); em <- empty_marks(d, c("type_f", "rate_f"), "median")
  p <- ggplot(d, aes(xn, median, colour = member_f, shape = member_f, linetype = member_f, group = member_f)) +
    geom_line(linewidth = 0.35, na.rm = TRUE) + geom_pointrange(aes(ymin = low, ymax = high), size = 0.12, linewidth = 0.25, na.rm = TRUE) +
    { if (nrow(em)) geom_text(data = transform(em, xx = mean(range(d$x))), aes(x = xx, y = Inf, label = "no level\n(fewer than 6 base landscapes)"), inherit.aes = FALSE, vjust = 1.2, size = 2, colour = "grey30") } +
    facet_grid(type_f ~ rate_f, scales = "free_y") + scale_x_continuous(breaks = sort(unique(d$x))) + scale_member() +
    labs(title = sprintf("%s at each trajectory point, case B (first 4 time points): KARST default, pairwise and state-space", MEAS[[ms]]), subtitle = paste0("Median over base landscapes; bars: 95% interval; flat- and true-landscape references for scale; default arm.", SUBN),
         x = "Trajectory point (time point number)", y = paste("Level of", tolower(MEAS[[ms]]))) + base_theme()
  exp_rows <- length(mem) * length(unique(d$x)) * 7 * 5
  cnt <- data.frame(figure = nm, expected = exp_rows, in_source = nrow(w), drawn = sum(is.finite(w$median)), absent_in_source = exp_rows - nrow(w), median_NA_below_6_base = sum(!is.finite(w$median)),
                    reason = "absent: member has no evaluable unit in the cell; NA: fewer than 6 base landscapes")
  save_fig(p, nm, 15, 15.5, w[, c("source", "key", "member", "case", "arm", "type", "rate_set", "points", "measure", "n_units", "n_base", "median", "low", "high")], cnt)
}

# ---- figures 2 and 2o ---------------------------------------------------------------------------------------------------------
PAIRN <- c(`M-dev` = "KARST default minus alfak-dev", `M-main` = "KARST default minus alfak-main"); PAIRC <- c(`M-dev` = unname(MCOL["A-dev"]), `M-main` = unname(MCOL["A-main"]))
fig2_core <- function(arm, prefix) for (ms in names(MEAS)) {
  an <- if (ms %in% c("change_cor", "cosine_pred", "log_score")) 1L else 2L
  x <- CE[CE$family == "M" & CE$pair %in% names(PAIRN) & CE$arm == arm & CE$measure == ms & CE$analysis == an & CE$generator == "all" & CE$type %in% TYPES & CE$rate_set %in% RATES, ]
  if (an == 1L) x <- x[x$points == "pooled", ] else x <- x[(x$pair == "M-dev" & x$support %in% "dev") | (x$pair == "M-main" & x$support %in% "main"), ]
  if (arm == "default") stopifnot(all(x$role == "main"))
  rates <- if (arm == "oracle") RATES[-1] else RATES
  x$source <- "trj_cells.tsv"; nm <- sprintf("%s_%s", prefix, ms)
  x$series <- factor(PAIRN[x$pair], PAIRN); x$ne <- x$label == "not evaluable"; x$yplot <- ifelse(x$ne, 0, x$D)
  x$kind <- factor(ifelse(x$ne, "not evaluable", ifelse(x$label == "unclear", "unclear (open)", x$label)), c("better", "worse", "unclear (open)", "not evaluable"))
  d <- transform(x, type_f = fT(type), case_f = fC(case), rate_f = factor(rate_set, rates, RLAB[rates]))
  d$xn <- as.integer(d$rate_f) + ifelse(d$pair == "M-dev", -0.17, 0.17); dd <- d[!d$ne, ]; dne <- d[d$ne, ]
  kinds <- factor(levels(d$kind), levels(d$kind)); dummy <- data.frame(kind = kinds, xn = NA_real_, yplot = NA_real_)
  p <- ggplot(d, aes(xn, yplot, colour = series)) + geom_hline(yintercept = 0, colour = "grey40", linewidth = 0.3) +
    geom_errorbar(data = dd, aes(ymin = D_low, ymax = D_high), width = 0.2, linewidth = 0.3) +
    geom_point(data = dd, aes(shape = kind), size = 1.7, fill = "white", stroke = 0.6, show.legend = FALSE) +
    geom_point(data = dne, aes(shape = kind), size = 1.5, colour = "grey55", show.legend = FALSE) +
    geom_point(data = dummy, aes(x = xn, y = yplot, shape = kind), inherit.aes = FALSE, colour = "grey30", fill = "white", na.rm = TRUE, size = 1.7, show.legend = TRUE) +
    facet_grid(type_f ~ case_f, scales = "free_y") + scale_colour_manual(NULL, values = setNames(PAIRC, PAIRN)) +
    scale_x_continuous(breaks = seq_along(rates), labels = RLAB[rates]) +
    (if (ms %in% c("rmse_rel_zero_d0", "rmse_rel_zero_d1")) scale_y_continuous(transform = scales::pseudo_log_trans(sigma = 0.05, base = 10), breaks = c(-1000, -100, -10, -1, -0.1, 0, 0.1, 1, 10, 100, 1000)) else NULL) +
    scale_shape_manual("Label", values = c(better = 16, worse = 17, `unclear (open)` = 21, `not evaluable` = 4), drop = FALSE) +
    guides(shape = guide_legend(override.aes = list(colour = "grey30", fill = "white"))) +
    labs(title = sprintf("Paired difference in %s, KARST default minus alfak, %s arm", tolower(MEAS[[ms]]), arm),
         subtitle = if (an == 2L) "Median over base landscapes of the paired unit differences with 95% interval; landscape measure on the common nodes of each pair (support dev for alfak-dev, main for alfak-main). Cross at 0 = not evaluable (fewer than 6 base landscapes)" else "Median over base landscapes of the paired unit differences with 95% interval, all trajectory points pooled. Cross at 0 = not evaluable (fewer than 6 base landscapes)",
         x = "Rate level (generating rate; lit levels as in the plan)", y = paste0("Paired difference D; above 0: KARST better", if (ms %in% c("rmse_rel_zero_d0", "rmse_rel_zero_d1")) " (signed log scale)" else "")) + base_theme() + theme(axis.text.x = element_text(angle = 30, hjust = 1))
  bd <- ggplot_build(p)$data; xe <- bd[[2]]$x; xp <- bd[[3]]$x; stopifnot(length(xe) == nrow(dd), isTRUE(all.equal(xe, xp)), isTRUE(all.equal(xp, dd$xn)))
  cat(nm, ": x of every point equals the x of its bar (", length(xe), "pairs )\n")
  exp_rows <- 2 * 7 * 3 * length(rates)
  cnt <- data.frame(figure = nm, expected = exp_rows, in_source = nrow(x), drawn = sum(!x$ne), marked_not_evaluable = sum(x$ne), missing = exp_rows - nrow(x),
                    reason = "not evaluable: fewer than 6 base landscapes with a unit value (N 8.4); for N-flat the landscape measures do not exist")
  save_fig(p, nm, 13, 14.5, x[, c("source", "key", "pair", "case", "arm", "type", "rate_set", "measure", "support", "n_base", "n_eval", "status", "D", "D_low", "D_high", "label", "yplot")], cnt)
}
if (todo("fig2")) fig2_core("default", "fig2")
if (todo("fig2o")) fig2_core("oracle", "fig2o")

# ---- figure 3 -----------------------------------------------------------------------------------------------------------------
DISTN <- c(rmse_rel_zero_d0 = "distance 0", rmse_rel_zero_d1 = "distance 1")
fig3_core <- function(name, ms_set, ylab, logy) {
  x <- LV[LV$analysis == 2 & LV$arm == "default" & LV$measure %in% ms_set & LV$support == "record", ]; x$source <- "trj_levels.tsv"; x$key <- LKEY(x)
  x$col <- paste0(if (length(ms_set) > 1) paste0("Nodes at ", DISTN[x$measure], "\n") else "", "Case ", CSH[x$case])
  lv <- if (length(ms_set) > 1) as.vector(t(outer(paste0("Nodes at ", DISTN[ms_set], "\n"), paste("Case", CSH), paste0))) else paste("Case", CSH)
  d <- transform(x, member_f = fM(member), type_f = fT(type), rate_f = fR(rate_set), col_f = factor(col, lv))
  d$xn <- as.integer(d$rate_f) + offx(d$member, MEMBERS[1:5], 0.14)
  p <- ggplot(d, aes(xn, median, colour = member_f, shape = member_f)) +
    geom_pointrange(aes(ymin = low, ymax = high), size = 0.15, linewidth = 0.3, na.rm = TRUE) + scale_x_continuous(breaks = 1:5, labels = RLAB[RATES]) +
    facet_grid(type_f ~ col_f, scales = "free_y") + scale_member(FALSE) + (if (logy) scale_y_log10() else NULL) +
    labs(title = sprintf("Landscape accuracy: %s, default arm", ylab), subtitle = paste0("Level on support 'record' (each method on its own nodes; not the common nodes of figure 2). Median over base landscapes, 95% interval. Panels without points: not evaluable (fewer than 6 base landscapes; N-flat has no fitness differences).", SUBN),
         x = "Rate level (generating rate)", y = paste0(ylab, if (logy) " (log scale)" else "")) + base_theme() + theme(axis.text.x = element_text(angle = 40, hjust = 1))
  # mark panels (type x column) where nothing at all is drawn
  pe <- do.call(rbind, lapply(split(d, list(d$type, d$col), drop = FALSE), function(z) data.frame(type = z$type[1], col = z$col[1], any = any(is.finite(z$median)))))
  allp <- expand.grid(type = TYPES, col = lv, stringsAsFactors = FALSE); allp$any <- pe$any[match(paste(allp$type, allp$col), paste(pe$type, pe$col))]; allp$any[is.na(allp$any)] <- FALSE
  mk <- allp[!allp$any, ]
  if (nrow(mk)) p <- p + geom_text(data = data.frame(type_f = fT(mk$type), col_f = factor(mk$col, lv), rate_f = factor(RLAB[["lit2"]], RLAB)), aes(x = 3, y = if (logy) 1 else 0.5, label = "not evaluable"), inherit.aes = FALSE, size = 2.3, colour = "grey30")
  exp_rows <- length(unique(paste(d$member, d$case))) * 7 * 5 * length(ms_set)
  cnt <- data.frame(figure = name, expected = exp_rows, in_source = nrow(d), drawn = sum(is.finite(d$median)), median_NA = sum(!is.finite(d$median)), missing = exp_rows - nrow(d),
                    reason = "missing or NA: fewer than 6 base landscapes, or the method has no record in the cell; N-flat has no landscape measures")
  save_fig(p, name, if (length(ms_set) > 1) 17 else 12, 14.5, d[, c("source", "key", "member", "case", "arm", "type", "rate_set", "measure", "support", "n_units", "n_base", "median", "low", "high")], cnt)
}
if (todo("fig3")) { fig3_core("fig3_rmse_rel_zero_d0_d1", c("rmse_rel_zero_d0", "rmse_rel_zero_d1"), "Relative RMSE (RMSE of the landscape estimate / RMSE of predicting zero; lower is better)", TRUE)
                    fig3_core("fig3_sign_acc_01", "sign_acc_01", "Sign accuracy over pairs one copy apart, distance 0 and 1 (higher is better)", FALSE) }

# ---- figure 4 -----------------------------------------------------------------------------------------------------------------
YL <- c(-3, 1.5)
if (todo("fig4")) for (case in CASES) {
  x <- PO[PO$case == case & PO$points == "pooled" & PO$member %in% c("K", "K-pw", "K-ss", "A-dev", "A-main"), ]; x$source <- "trj_position.tsv"
  x$key <- paste(x$case, x$arm, x$type, x$rate_set, x$points, x$member, sep = "|"); nm <- sprintf("fig4_case%s", case)
  x$nopos <- !is.finite(x$pos); x$beyond <- ifelse(is.finite(x$pos) & x$pos < YL[1], "below", ifelse(is.finite(x$pos) & x$pos > YL[2], "above", "in"))
  x$ypl <- ifelse(x$nopos, NA, pmin(pmax(x$pos, YL[1]), YL[2]))
  d <- transform(x, member_f = fM(member), type_f = fT(type), rate_f = fR(rate_set), arm_f = factor(arm, c("default", "oracle"), c("default", "oracle")))
  d$xn <- as.integer(d$arm_f) + offx(d$member, c("K", "K-pw", "K-ss", "A-dev", "A-main"), 0.15); db <- d[d$beyond != "in", ]; dn <- d[d$nopos, ]; dn$yn <- YL[1] + 0.25
  p <- ggplot(d[!d$nopos & d$beyond == "in", ], aes(xn, ypl, colour = member_f, shape = member_f)) + scale_x_continuous(breaks = 1:2, labels = c("default", "oracle"), limits = c(0.4, 2.6)) +
    geom_hline(yintercept = c(0, 1), colour = "grey45", linewidth = 0.3, linetype = "dashed") +
    geom_pointrange(aes(ymin = pos_low, ymax = pos_high), size = 0.15, linewidth = 0.3, na.rm = TRUE) +
    { if (nrow(db)) geom_point(data = db, aes(xn, ypl, colour = member_f), shape = ifelse(db$beyond == "below", 25, 24), fill = MCOL[db$member], size = 1.6, inherit.aes = FALSE, show.legend = FALSE) } +
    { if (nrow(dn)) geom_point(data = dn, aes(xn, yn, colour = member_f), shape = 4, size = 1.6, stroke = 0.5, inherit.aes = FALSE, show.legend = FALSE) } +
    facet_grid(type_f ~ rate_f) + scale_member(FALSE) + coord_cartesian(ylim = YL) +
    labs(title = sprintf("Position between the references, %s, all trajectory points pooled", CNAME[[case]]),
         subtitle = "Position 0 = forecast of the flat landscape, 1 = forecast of the true landscape; median over base landscapes with 95% interval. Cross at the bottom: no position (reference interval not above 0 or fewer than 6 base landscapes). Triangle at the edge: value beyond the axis (below -3 or above 1.5). r1 has no oracle arm",
         x = "Arm (default: beta 5e-5; oracle: the population's own rate)", y = "Position between the references") + base_theme()
  exp_rows <- 7 * 5 * 2 * length(unique(x$member))
  gr <- expand.grid(member = unique(x$member), arm = c("default", "oracle"), type = TYPES, rate_set = RATES, stringsAsFactors = FALSE)
  gr$present <- paste(gr$member, gr$arm, gr$type, gr$rate_set) %in% paste(x$member, x$arm, x$type, x$rate_set)
  ab <- gr[!gr$present, ]; ab$why <- ifelse(ab$rate_set == "r1" & ab$arm == "oracle", "r1 has no oracle arm", ifelse(ab$rate_set == "lit4", "no row in trj_position.tsv at lit4 (no unit evaluable for every member of the case)", "no row in trj_position.tsv (no unit evaluable for every member of the case)"))
  utils::write.table(ab[, c("member", "arm", "type", "rate_set", "why")], file.path(OUT, sprintf("counts_%s_absent.tsv", nm)), sep = "\t", quote = FALSE, row.names = FALSE)
  cnt <- data.frame(figure = nm, expected = exp_rows, in_source = nrow(x), drawn_in_axis = sum(!x$nopos & x$beyond == "in"), beyond_axis = sum(x$beyond != "in"), no_position = sum(x$nopos), absent_in_source = exp_rows - nrow(x),
                    reason = paste0("absent cells are listed in counts_", nm, "_absent.tsv with the reason; r1 oracle: ", sum(ab$why == "r1 has no oracle arm"), ", lit4: ", sum(grepl("lit4", ab$why)), ", other: ", sum(grepl("^no row in trj_position.tsv \\(", ab$why)), "; no position: G_T interval not above 0 or fewer than 6 base landscapes"))
  save_fig(p, nm, 13, 15, x[, c("source", "key", "case", "arm", "type", "rate_set", "points", "member", "n_units", "n_base", "G", "G_low", "G_high", "G_T", "G_T_low", "G_T_high", "pos", "pos_low", "pos_high", "beyond", "ypl")], cnt)
}

# ---- figure 5 -----------------------------------------------------------------------------------------------------------------
LABC <- c(better = "#0072B2", worse = "#D55E00", unclear = "#D9D9D9", mixed = "#CC79A7", `not evaluable` = "#FFFFFF")
LABT <- c(better = "B", worse = "W", unclear = "U", mixed = "M", `not evaluable` = "NE")
COLS5 <- c(label_change_cor = "Change\ncorrelation", label_cosine_pred = "Cosine\nsimilarity", label_log_score = "Log score",
           label_rmse_rel_zero_d0 = "RMSE d0\n(landscape)", label_rmse_rel_zero_d1 = "RMSE d1\n(landscape)", label_sign_acc_01 = "Sign acc.\n(landscape)",
           summary_1 = "Summary:\ntrajectory", summary_2 = "Summary:\nlandscape")
for (arm in c("default", "oracle")) if (todo(paste0("fig5_", arm))) {
  x <- CB[CB$arm == arm, ]; long <- do.call(rbind, lapply(names(COLS5), function(cn) data.frame(source = "trj_combined.tsv", arm = x$arm, type = x$type, rate_set = x$rate_set, case = x$case, build = x$build, column = cn, label = x[[cn]], stringsAsFactors = FALSE)))
  long$key <- paste(long$arm, long$type, long$rate_set, long$case, long$build, sep = "|"); long$label[is.na(long$label)] <- "not evaluable"
  long$text <- LABT[long$label]; stopifnot(!anyNA(long$text))
  rates <- if (arm == "oracle") RATES[-1] else RATES
  d <- transform(long, rowlab = factor(paste(TNAME_ONE[type], RLAB[rate_set]), rev(as.vector(t(outer(TNAME_ONE[TYPES], RLAB[rates], paste))))), col_f = factor(column, names(COLS5), COLS5), lab_f = factor(label, names(LABC)),
                 case_f = fC(case), build_f = factor(build, c("dev", "main"), c("vs alfak-dev (KARST - alfak-dev)", "vs alfak-main (KARST - alfak-main)")))
  p <- ggplot(d, aes(col_f, rowlab, fill = lab_f)) + geom_tile(colour = "grey70", linewidth = 0.2) + geom_text(aes(label = text), size = 1.7) +
    facet_grid(build_f ~ case_f) + scale_fill_manual("Label", values = LABC, drop = FALSE) +
    labs(title = sprintf("Combined table of labels, %s arm", arm), subtitle = "Colour and letter: B = KARST better, W = KARST worse, U = unclear, NE = not evaluable, M = mixed (summary only). RMSE = relative RMSE; d0, d1 = nodes at distance 0, 1. Summaries count the three primary labels of each analysis; no interval belongs to a summary",
         x = NULL, y = "Landscape type, rate level") + base_theme() + theme(axis.text.x = element_text(size = 5.5, angle = 0), axis.text.y = element_text(size = 5.5), strip.text.y = element_text(angle = 270, size = 7))
  exp_rows <- 7 * length(rates) * 3 * 2 * length(COLS5)
  cnt <- data.frame(figure = paste0("fig5_", arm), expected = exp_rows, in_source = nrow(long), drawn = nrow(long), not_evaluable_tiles = sum(long$label == "not evaluable"), missing = exp_rows - nrow(long),
                    reason = "not evaluable tiles are drawn white with NE; N-flat has no landscape primaries; cells with fewer than 6 base landscapes")
  save_fig(p, paste0("fig5_", arm), 13, 17, long[, c("source", "key", "arm", "type", "rate_set", "case", "build", "column", "label")], cnt)
}
