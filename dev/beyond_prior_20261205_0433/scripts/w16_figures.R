# Figures of brief W1.6 (beyond-prior study, step 1). Written by W1.6 (claude-sonnet-5-5).
#
#   Rscript scripts/w16_figures.R [tables_dir] [figures_dir]
#
# Draws from the TSV tables of <study>/results/step1/analysis/all/ (default) and the per-set folders. Per-landscape
# points are recomputed from values.tsv and datasets.tsv of the same folder with the analysis' own helpers
# (R/bp_analyse.R, sourced, not edited), so that the point of a landscape is the number the table's median is made of.
# Medians and intervals are always read from the tables. Nothing here changes a table.

suppressMessages({ library(ggplot2); library(dplyr); library(tidyr) })
file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- if (length(file_arg)) dirname(normalizePath(sub("^--file=", "", file_arg[1L]))) else getwd()
study <- normalizePath(file.path(here, ".."))
args <- commandArgs(TRUE)
tdir <- if (length(args) >= 1L) args[[1L]] else file.path(study, "results", "step1", "analysis", "all")
fdir <- if (length(args) >= 2L) args[[2L]] else file.path(study, "report", "figures")
dir.create(fdir, recursive = TRUE, showWarnings = FALSE)
source(file.path(study, "R", "bp_measures.R"))
source(file.path(study, "R", "bp_analyse.R"))

rd <- function(name, dir = tdir) {
  p <- file.path(dir, paste0(name, ".tsv"))
  if (!file.exists(p)) return(NULL)
  x <- utils::read.delim(p, stringsAsFactors = FALSE, check.names = FALSE)
  if ("effect" %in% names(x)) x$effect <- as.character(x$effect)
  if ("note" %in% names(x) && ncol(x) == 1L) return(NULL)
  x
}
att <- rd("attribution"); inter <- rd("interaction"); info <- rd("datasets"); vals <- rd("values"); fits <- rd("fits")
cand <- rd("step3_candidates"); ctx <- rd("step3_criterion2"); places <- rd("step3_places"); verdict <- rd("step3_verdict")
h13 <- rd("h1_h3"); h4 <- rd("h4_scales"); health <- rd("fit_health"); hcls <- rd("fit_health_b7b_by_absent_class")
info$absent_t1_class <- if ("absent_t1_class" %in% names(info)) info$absent_t1_class else NA_character_
idx <- bp_value_index(vals)
cidx <- bp_conv_index(fits)
n_note <- character()

# ---- helpers -------------------------------------------------------------------------------
theme_w <- theme_bw(base_size = 9) + theme(panel.grid.minor = element_blank(), strip.background = element_rect(fill = "grey92"),
                                          legend.position = "bottom")
only <- Sys.getenv("W16_ONLY", "")   # e.g. "fig06a": write only the figures whose name starts with it
save_fig <- function(p, name, w, h) {
  if (nzchar(only) && !startsWith(name, only)) return(invisible(NULL))
  ggsave(file.path(fdir, paste0(name, ".pdf")), p, width = w, height = h, device = "pdf")
  ggsave(file.path(fdir, paste0(name, ".png")), p, width = w, height = h, dpi = 150, device = ragg::agg_png)
}
base_of <- function(label) {
  b <- ifelse(grepl("@", label), sub("^.*@", "", label), ifelse(grepl("^X", label), "A1", "A0"))
  b[label == "A1"] <- "A0"
  b
}
key_of <- function(label) sub("@.*$", "", label)
# per-landscape values of a paired gain (with - without) for a set of info rows
pts <- function(rows, with, without, measure, pooled, code0 = FALSE, type = "diff") {
  if (!nrow(rows)) return(numeric())
  ids <- rows$dataset_id
  if (!bp_has(idx, ids, with, measure)) return(numeric())
  x <- bp_paired(idx, cidx, ids, with, if (is.na(without)) NULL else without, measure, type, code0)
  v <- bp_landscape_values(rows, x, pooled)
  v[is.finite(v)]
}
cell_rows <- function(set, timing, effect, test = "P-A") {
  r <- info[info$set == set & !is.na(info$test) & info$test == test & info$timing == timing, , drop = FALSE]
  if (identical(effect, "pooled_1.3_2")) r[r$effect %in% c(1.3, 2), , drop = FALSE] else r[r$effect == as.numeric(effect), , drop = FALSE]
}
ref_theme_lines <- list(geom_vline(xintercept = 0, colour = "grey30"), geom_vline(xintercept = 0.10, linetype = "dashed", colour = "firebrick"))

# gain table rows: variants against their base
gain_rows <- function(set = "TB-D", measure, effect, analysis = "main", subset = "all") {
  a <- att[att$analysis == analysis & att$set == set & att$subset == subset & att$measure == measure & att$statistic == "paired_difference" &
             att$effect == effect & att$test == "P-A" & !is.na(att$comparator), , drop = FALSE]
  a$base <- base_of(a$label)
  a <- a[a$comparator == a$base & !is.na(a$place) & !a$place %in% c("default"), , drop = FALSE]
  a$variant <- key_of(a$label)
  a[!is.na(a$median), , drop = FALSE]
}
add_points <- function(g, measure, effect, analysis = "main", set = "TB-D") {
  if (!nrow(g)) return(NULL)
  pooled <- identical(effect, "pooled_1.3_2")
  code0 <- analysis == "code0"
  out <- list()
  for (i in seq_len(nrow(g))) {
    r <- cell_rows(set, g$timing[i], effect)
    v <- pts(r, g$label[i], g$comparator[i], measure, pooled, code0)
    if (length(v)) out[[length(out) + 1L]] <- data.frame(timing = g$timing[i], variant = g$variant[i], base = g$base[i], label = g$label[i],
                                                         effect = effect, value = unname(v), stringsAsFactors = FALSE)
  }
  if (length(out)) do.call(rbind, out) else NULL
}
variant_order <- function(v) {
  v <- unique(v)
  pl <- bp_place(paste0(v, "@A0")); pl[v == "A1"] <- "P0"; pl[grepl("^X", v)] <- "X"
  v[order(pl, v)]
}
# gain panels: one per timing; variants on y; A0 and A1 side by side
gain_plot <- function(g, p, title, xlab) {
  if (is.null(g) || !nrow(g)) return(ggplot() + theme_void() + ggtitle(paste(title, "- no rows")))
  g$variant <- factor(g$variant, levels = rev(variant_order(g$variant)))
  g$base <- factor(g$base, levels = c("A0", "A1"))
  ggplot(g, aes(y = variant, colour = base)) + ref_theme_lines +
    { if (!is.null(p) && nrow(p)) geom_point(data = transform(p, variant = factor(variant, levels = levels(g$variant)), base = factor(base, levels = c("A0", "A1"))),
                                              aes(x = value), position = position_dodge(width = 0.7), alpha = 0.18, size = 0.5, shape = 16) } +
    geom_pointrange(aes(x = median, xmin = ci_low, xmax = ci_high), position = position_dodge(width = 0.7), size = 0.3, linewidth = 0.5) +
    facet_wrap(~ paste("timing", timing), nrow = 1) +
    scale_colour_manual(values = c(A0 = "#1b6ca8", A1 = "#d95f02"), name = "base the gain is measured on", drop = FALSE) +
    labs(title = title, x = xlab, y = NULL) + theme_w
}

# ---- Figure 1: attribution, pooled x1.3 + x2 ------------------------------------------------
fig1 <- function(measure, nm, title) {
  g <- gain_rows("TB-D", measure, "pooled_1.3_2")
  # A1 as a reference: its gain over A0 appears on the A0 side of every panel (variant "A1")
  p <- add_points(g, measure, "pooled_1.3_2")
  w <- 10; h <- max(4, 0.17 * length(unique(g$variant)) + 1.8)
  save_fig(gain_plot(g, p, title, "paired gain over its base (median over landscapes, 95% interval; points = landscapes)"), nm, w, h)
  invisible(g)
}
if (nrow(att)) {
  fig1("major_recovery", "fig01a_attribution_major_recovery", "Fig 1a. Major-level recovery: gain of each variant over its base (TB-D, P-A, pooled x1.3 + x2)")
  fig1("driver_part_all", "fig01b_attribution_driver_part_M1", "Fig 1b. Driver part of M1 over all pairs: gain over base (TB-D, P-A, pooled x1.3 + x2)")
  fig1("m1_all", "fig01c_attribution_m1_all", "Fig 1c. M1 over all pairs (P0 only has an oracle for it): gain over base (TB-D, P-A, pooled x1.3 + x2)")

  # ---- Figure 2: per cell (supplementary) ----------------------------------------------------
  for (ms in c("major_recovery", "driver_part_all")) {
    gg <- list(); pp <- list()
    for (e in c("1.1", "1.3", "2")) {
      g <- gain_rows("TB-D", ms, e); if (!nrow(g)) next
      g$cell <- paste("effect x", e); gg[[e]] <- g
      p <- add_points(g, ms, e); if (!is.null(p)) { p$cell <- paste("effect x", e); pp[[e]] <- p }
    }
    if (length(gg)) {
      g <- do.call(rbind, gg); p <- if (length(pp)) do.call(rbind, pp) else NULL
      g$variant <- factor(g$variant, levels = rev(variant_order(g$variant)))
      pl <- ggplot(g, aes(y = variant, colour = factor(base, levels = c("A0", "A1")))) + ref_theme_lines +
        { if (!is.null(p)) geom_point(data = transform(p, variant = factor(variant, levels = levels(g$variant)), base = factor(base, levels = c("A0", "A1"))),
                                      aes(x = value), position = position_dodge(width = 0.7), alpha = 0.15, size = 0.4, shape = 16) } +
        geom_pointrange(aes(x = median, xmin = ci_low, xmax = ci_high), position = position_dodge(width = 0.7), size = 0.25, linewidth = 0.4) +
        facet_grid(paste("timing", timing) ~ cell) +
        scale_colour_manual(values = c(A0 = "#1b6ca8", A1 = "#d95f02"), name = "base", drop = FALSE) +
        labs(title = paste("Fig 2 (supplementary, outside the rule):", ms, "per cell"), x = "paired gain over base", y = NULL) + theme_w
      save_fig(pl, paste0("fig02_per_cell_", ms), 11, max(5, 0.28 * length(unique(g$variant)) + 2))
    }
  }
}

# ---- Figure 3: interaction (P1 variants) ------------------------------------------------------
if (!is.null(inter) && nrow(inter)) {
  d <- inter[inter$analysis == "main" & inter$set == "TB-D" & inter$effect == "pooled_1.3_2" & inter$test == "P-A" & inter$place == "P1" &
               inter$measure %in% c("major_recovery", "driver_part_all"), , drop = FALSE]
  d <- d[!is.na(d$median), , drop = FALSE]
  if (nrow(d)) {
    pt <- list()
    for (i in seq_len(nrow(d))) {
      r <- cell_rows("TB-D", d$timing[i], "pooled_1.3_2")
      x <- bp_interaction_values(idx, cidx, r$dataset_id, d$key[i], d$measure[i], FALSE)
      v <- bp_landscape_values(r, x, TRUE); v <- v[is.finite(v)]
      if (length(v)) pt[[i]] <- data.frame(timing = d$timing[i], key = d$key[i], measure = d$measure[i], value = unname(v))
    }
    pt <- if (length(pt)) do.call(rbind, pt) else NULL
    d$key <- factor(d$key, levels = rev(sort(unique(d$key))))
    pl <- ggplot(d, aes(y = key)) + ref_theme_lines +
      { if (!is.null(pt)) geom_point(data = transform(pt, key = factor(key, levels = levels(d$key))), aes(x = value), alpha = 0.2, size = 0.5, shape = 16) } +
      geom_pointrange(aes(x = median, xmin = ci_low, xmax = ci_high), colour = "#7b3294", size = 0.3) +
      facet_grid(measure ~ paste("timing", timing)) +
      labs(title = "Fig 3. Interaction of P1 variants with the driver: gain on A0 minus gain on A1 (TB-D, P-A, pooled x1.3 + x2)",
           x = "(V@A0 - A0) - (V@A1 - A1)", y = NULL) + theme_w
    save_fig(pl, "fig03_interaction_P1", 9, max(4, 0.3 * nlevels(d$key) + 2))
  } else n_note <- c(n_note, "fig03: no interaction rows with values")
}

# ---- Figure 4: inflation -----------------------------------------------------------------------
if (nrow(att)) {
  ms <- c(inflation_primary = "primary: whole favoured class", inflation_fav_majors = "secondary: favoured majors", inflation_risers = "secondary: risers")
  d <- att[att$analysis == "main" & att$set == "TB-D" & att$subset == "all" & att$statistic == "level" & att$effect == "pooled_1.3_2" &
             att$test == "P-A" & att$measure %in% names(ms) & !is.na(att$median) & att$label %in% c("A0", "A1") |
             (att$analysis == "main" & att$set == "TB-D" & att$subset == "all" & att$statistic == "level" & att$effect == "pooled_1.3_2" &
                att$test == "P-A" & att$measure %in% names(ms) & !is.na(att$median) & !is.na(att$place) & att$place != "default"), , drop = FALSE]
  if (nrow(d)) {
    d$panel <- factor(ms[d$measure], levels = ms)
    d$base <- base_of(d$label); d$variant <- key_of(d$label)
    pt <- list()
    for (i in seq_len(nrow(d))) {
      v <- pts(cell_rows("TB-D", d$timing[i], "pooled_1.3_2"), d$label[i], NA_character_, d$measure[i], TRUE)
      if (length(v)) pt[[i]] <- data.frame(timing = d$timing[i], variant = d$variant[i], base = d$base[i], panel = d$panel[i], value = unname(v))
    }
    pt <- if (length(pt)) do.call(rbind, pt) else NULL
    lv <- rev(variant_order(d$variant)); d$variant <- factor(d$variant, levels = lv)
    pl <- ggplot(d, aes(y = variant, colour = factor(base, levels = c("A0", "A1")))) + geom_vline(xintercept = 0, colour = "grey30") +
      { if (!is.null(pt)) geom_point(data = transform(pt, variant = factor(variant, levels = lv), base = factor(base, levels = c("A0", "A1"))),
                                     aes(x = value), position = position_dodge(width = 0.7), alpha = 0.15, size = 0.4, shape = 16) } +
      geom_pointrange(aes(x = median, xmin = ci_low, xmax = ci_high), position = position_dodge(width = 0.7), size = 0.25, linewidth = 0.4) +
      facet_grid(paste("timing", timing) ~ panel) +
      scale_colour_manual(values = c(A0 = "#1b6ca8", A1 = "#d95f02"), name = "base", drop = FALSE) +
      labs(title = "Fig 4. Inflation log((expected + 0.5)/(counted + 0.5)) per variant and timing (TB-D, P-A, pooled x1.3 + x2)",
           x = "inflation (0 = expected equals counted)", y = NULL) + theme_w
    save_fig(pl, "fig04_inflation", 11, max(5, 0.3 * length(lv) + 2))
  }
}

# ---- Figure 5: criterion 2 contexts -------------------------------------------------------------
if (!is.null(cand) && !is.null(ctx)) {
  pass1 <- cand[cand$c1_status == "pass", c("place", "label", "measure", "timing", "test", "gain", "ci_low", "ci_high"), drop = FALSE]
  if (nrow(pass1)) {
    names(pass1)[6:8] <- c("median", "ci_low", "ci_high")
    pass1$context <- "criterion 1: gain on the default (no oracle)"
    cx <- ctx[, c("place", "label", "measure", "timing", "test", "context", "median", "ci_low", "ci_high", "status")]
    cx <- merge(cx, pass1[c("place", "label", "measure", "timing", "test")], by = c("place", "label", "measure", "timing", "test"))
    pass1$status <- "criterion 1"
    d <- rbind(pass1[names(cx)], cx)
    d$cand <- paste(d$label, d$measure, "timing", d$timing)
    d$context <- factor(d$context, levels = rev(unique(d$context)))
    pl <- ggplot(d, aes(y = context, colour = status)) + geom_vline(xintercept = 0, colour = "grey30") +
      geom_vline(xintercept = 0.05, linetype = "dashed", colour = "firebrick") +
      geom_pointrange(aes(x = median, xmin = ci_low, xmax = ci_high), size = 0.3) +
      facet_wrap(~ cand, scales = "free_y", ncol = 2) +
      labs(title = "Fig 5. Step-3 criterion 2: gain of each criterion-1 candidate with another place's oracle on (P-A, pooled x1.3 + x2)",
           x = "gain with the oracle on (median, 95% interval); dashed line = 0.05", y = NULL, colour = "status") + theme_w
    save_fig(pl, "fig05_criterion2_contexts", 11, max(4, 1.1 * ceiling(length(unique(d$cand)) / 2) + 2))
  } else {
    n_note <- c(n_note, "fig05: no candidate passes criterion 1 (the figure shows the best gains per place instead)")
    d <- places[!is.na(places$best_gain), , drop = FALSE]
    if (nrow(d)) {
      d$what <- paste(d$place, d$best_label, d$best_measure)
      pl <- ggplot(d, aes(y = what)) + geom_vline(xintercept = 0) + geom_vline(xintercept = 0.10, linetype = "dashed", colour = "firebrick") +
        geom_pointrange(aes(x = best_gain, xmin = best_ci_low, xmax = best_ci_high)) + facet_wrap(~ paste("timing", timing)) +
        labs(title = "Fig 5. No candidate meets criterion 1: best gain per place (P-A, pooled)", x = "gain (dashed line = 0.10)", y = NULL) + theme_w
      save_fig(pl, "fig05_criterion2_contexts", 9, 5)
    }
  }
}

# ---- Figure 6: B7 vs B7b by absent-t1 class -------------------------------------------------------
# attribution.tsv holds the absent-t1 subsets for B7b and X1-X3 only (bp_selected_code0), not for B7. All five series are
# therefore computed the same way from values.tsv / datasets.tsv with the analysis' own bp_cell_stat (pooled x1.3 + x2, P-A,
# paired gain over the label's base); for B7b@A0, B7b@A1 and X1 they are checked against attribution.tsv below.
if (nrow(att)) {
  cls <- c("0%", "1-9%", "10-39%", ">=40%")
  labs6 <- c("B7@A0", "B7@A1", "B7b@A0", "B7b@A1", "X1")
  rows6 <- list(); pt6 <- list()
  for (ms in c("major_recovery", "driver_part_all")) for (tm in c("a", "b")) for (cl in cls) for (lb in labs6) {
    r <- cell_rows("TB-D", tm, "pooled_1.3_2"); r <- r[r$absent_t1_class %in% cl, , drop = FALSE]
    if (!nrow(r) || !bp_has(idx, r$dataset_id, lb, ms)) next
    x <- bp_paired(idx, cidx, r$dataset_id, lb, base_of(lb), ms, "diff", FALSE)
    st <- bp_cell_stat(list(rows = r, pooled = TRUE), x)
    v <- bp_landscape_values(r, x, TRUE); v <- v[is.finite(v)]
    rows6[[length(rows6) + 1L]] <- data.frame(label = lb, timing = tm, class = cl, measure = ms, n = st$n_landscapes,
                                              median = st$median, ci_low = st$ci_low, ci_high = st$ci_high, stringsAsFactors = FALSE)
    if (length(v)) pt6[[length(pt6) + 1L]] <- data.frame(label = lb, timing = tm, class = cl, measure = ms, value = unname(v))
  }
  d <- do.call(rbind, rows6); pt <- if (length(pt6)) do.call(rbind, pt6) else NULL
  d$enough <- ifelse(d$n >= 10, "10 or more landscapes", "fewer than 10 landscapes (interval not shown as evidence)")
  d$class <- factor(d$class, levels = cls); if (!is.null(pt)) pt$class <- factor(pt$class, levels = cls)
  # check against the table of record where it has the rows
  chk <- att[att$analysis == "main" & att$set == "TB-D" & grepl("^absent_t1_", att$subset) & att$statistic == "paired_difference" &
               att$effect == "pooled_1.3_2" & att$test == "P-A" & att$label %in% c("B7b@A0", "B7b@A1", "X1") & !is.na(att$median), , drop = FALSE]
  chk$base <- base_of(chk$label); chk <- chk[chk$comparator == chk$base, , drop = FALSE]
  chk$class <- sub("^absent_t1_", "", chk$subset)
  m <- merge(d, chk, by.x = c("label", "timing", "class", "measure"), by.y = c("label", "timing", "class", "measure"))
  cat("fig06a check vs attribution.tsv:", nrow(m), "rows, max |median diff| =", max(abs(m$median.x - m$median.y)), ", max |ci diff| =",
      max(abs(m$ci_low.x - m$ci_low.y), abs(m$ci_high.x - m$ci_high.y)), "\n")
  utils::write.table(d, file.path(fdir, "fig06a_series.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  pl <- ggplot(d, aes(x = class, colour = label, shape = enough)) + geom_hline(yintercept = 0, colour = "grey30") +
    geom_hline(yintercept = 0.10, linetype = "dashed", colour = "firebrick") +
    { if (!is.null(pt)) geom_point(data = pt, inherit.aes = FALSE, mapping = aes(x = class, y = value, colour = label),
                                   position = position_dodge(width = 0.8), alpha = 0.15, size = 0.4, shape = 16) } +
    geom_linerange(aes(y = median, ymin = ci_low, ymax = ci_high, linetype = enough), position = position_dodge(width = 0.8), linewidth = 0.4) +
    geom_point(aes(y = median), position = position_dodge(width = 0.8), size = 1.8, stroke = 0.7) +
    geom_text(aes(y = -Inf, label = n), position = position_dodge(width = 0.8), vjust = -0.4, size = 1.6, show.legend = FALSE) +
    facet_grid(measure ~ paste("timing", timing)) +
    scale_shape_manual(values = c("10 or more landscapes" = 16, "fewer than 10 landscapes (interval not shown as evidence)" = 1), name = NULL) +
    scale_linetype_manual(values = c("10 or more landscapes" = "solid", "fewer than 10 landscapes (interval not shown as evidence)" = "dotted"), name = NULL) +
    labs(title = "Fig 6a. B7 and B7b by share of t1 cells on states absent at t0: gain over base (TB-D, P-A, pooled x1.3 + x2)",
         subtitle = "hollow point and dotted bar = fewer than 10 landscapes; number at the foot of each series = landscapes",
         x = "absent-t1 class", y = "paired gain over base", colour = "variant") + theme_w
  save_fig(pl, "fig06a_B7_vs_B7b_gain_by_class", 11, 7)
  if (!is.null(hcls) && nrow(hcls)) {
    h <- hcls[hcls$set == "TB-D" & hcls$timing %in% c("a", "b"), , drop = FALSE]
    h$class <- factor(h$absent_t1_class, levels = cls)
    pl <- ggplot(h, aes(x = class, y = code1_share, fill = label)) + geom_col(position = position_dodge(width = 0.8), width = 0.75) +
      geom_text(aes(label = n_fits), position = position_dodge(width = 0.8), vjust = -0.3, size = 2) +
      facet_wrap(~ paste("timing", timing)) + coord_cartesian(ylim = c(0, 1.05)) +
      labs(title = "Fig 6b. Share of fits with convergence code 1, by absent-t1 class (number above bar = fits)", x = "absent-t1 class", y = "code-1 share", fill = "fit") + theme_w
    save_fig(pl, "fig06b_code1_share_by_class", 10, 4.5)
  }
}

# ---- Figure 7: controls and TB-O --------------------------------------------------------------------
if (nrow(att)) {
  mm <- c("rmse_rel_zero", "spearman", "edge_sign_accuracy", "coverage95")
  mlab <- c(rmse_rel_zero = "RMSE relative to zero (change)", spearman = "Spearman (change)", edge_sign_accuracy = "sign accuracy (change)", coverage95 = "coverage 95% (change)")
  d <- att[att$analysis == "main" & att$set %in% c("TB-D controls", "TB-O") & att$statistic == "paired_difference" & att$subset == "all" &
             grepl(paste0("^(", paste(mm, collapse = "|"), ")_d[0-2]$"), att$measure) & att$comparator == "A0" & !is.na(att$median) & !is.na(att$place) & att$place != "default", , drop = FALSE]
  d <- d[d$set == "TB-D controls" | grepl("^pooled_", d$test), , drop = FALSE]
  d$m <- factor(sub("_d[0-2]$", "", d$measure), levels = mm, labels = mlab)
  d$dist <- sub("^.*_(d[0-2])$", "\\1", d$measure)
  d$panel <- ifelse(d$set == "TB-D controls", paste("TB-D controls, timing", d$timing, d$test), paste("TB-O", sub("^pooled_", "", d$test)))
  if (nrow(d)) {
    d$variant <- key_of(d$label)
    lv <- rev(variant_order(d$variant)); d$variant <- factor(d$variant, levels = lv)
    pl <- ggplot(d[!grepl("@A1$", d$label), ], aes(y = variant, colour = dist)) + geom_vline(xintercept = 0, colour = "grey30") +
      geom_pointrange(aes(x = median, xmin = ci_low, xmax = ci_high), position = position_dodge(width = 0.7), size = 0.2, linewidth = 0.35) +
      facet_grid(panel ~ m, scales = "free_x") +
      scale_colour_manual(values = c(d0 = "#1b6ca8", d1 = "#1b9e77", d2 = "#d95f02"), name = "distance") +
      labs(title = "Fig 7. Controls (TB-D) and TB-O (core, stress): change against A0 (RMSE: relative to zero, d0-d2)",
           x = "paired change against A0 (median, 95% interval)", y = NULL) + theme_w
    save_fig(pl, "fig07_controls_and_TBO", 13, max(6, 0.22 * length(lv) * length(unique(d$panel)) / 2 + 3))
  }
}

# ---- Figure 8: G1 -------------------------------------------------------------------------------------
if (nrow(att)) {
  d <- att[att$analysis == "main" & att$set %in% c("G1", "TB-D") & att$label %in% c("A0", "A1") & att$statistic == "level" & att$subset == "all" &
             att$measure %in% c("major_recovery", "driver_part_all") & att$effect == "pooled_1.3_2" & att$test == "P-A" & !is.na(att$median), , drop = FALSE]
  if (nrow(d)) {
    # TB-D source restricted to the G1 sources: from values via info
    g1src <- unique(info$source_id[info$set == "G1"])
    pt <- list(); src_rows <- NULL
    rowsel <- function(set, tm) {
      r <- cell_rows(set, tm, "pooled_1.3_2")
      if (set == "TB-D") r <- r[r$dataset_id %in% g1src, , drop = FALSE]
      r
    }
    dd <- do.call(rbind, lapply(seq_len(nrow(d)), function(i) {
      r <- rowsel(d$set[i], d$timing[i]); v <- pts(r, d$label[i], NA_character_, d$measure[i], TRUE)
      if (length(v)) data.frame(timing = d$timing[i], set = d$set[i], label = d$label[i], measure = d$measure[i], value = unname(v)) else NULL
    }))
    d$what <- ifelse(d$set == "G1", "G1 (depth x100)", "TB-D source (all TB-D, table of record)")
    if (!is.null(dd)) dd$what <- ifelse(dd$set == "G1", "G1 (depth x100)", "TB-D source (restricted to G1 sources)")
    pl <- ggplot(d, aes(x = what, colour = label)) + geom_hline(yintercept = 0, colour = "grey30") +
      { if (!is.null(dd)) geom_point(data = dd, aes(y = value), position = position_dodge(width = 0.7), alpha = 0.2, size = 0.5, shape = 16) } +
      geom_pointrange(aes(y = median, ymin = ci_low, ymax = ci_high), position = position_dodge(width = 0.7), size = 0.3) +
      facet_grid(measure ~ paste("timing", timing), scales = "free_y") +
      scale_colour_manual(values = c(A0 = "#1b6ca8", A1 = "#d95f02")) +
      labs(title = "Fig 8. Depth x100 (G1) beside its TB-D source: A0 and A1 recovery (P-A, pooled x1.3 + x2)", x = NULL, y = "level (median over landscapes, 95% interval)", colour = "fit") + theme_w +
      theme(axis.text.x = element_text(angle = 15, hjust = 1))
    save_fig(pl, "fig08_G1_depth_x100", 9, 6)
  } else n_note <- c(n_note, "fig08: no G1 / TB-D level rows")
}

# ---- Figure 9: H1-H4 ----------------------------------------------------------------------------------
if (!is.null(h13) && nrow(h13)) {
  rows <- lapply(seq_len(nrow(h13)), function(i) {
    v <- strsplit(h13$values[i], ",")[[1]]; r <- as.numeric(strsplit(h13$ratio_default_over_value[i], ",")[[1]])
    data.frame(family = h13$family[i], group = h13$group[i], distance = paste0("d", h13$distance[i]), value = v[-1], ratio = r, stringsAsFactors = FALSE)
  })
  d <- do.call(rbind, rows)
  d$value <- sub("^H[0-9]_", "", sub("@A0$", "", d$value))
  pl <- ggplot(d, aes(x = value, y = ratio, colour = distance, group = distance)) +
    annotate("rect", xmin = -Inf, xmax = Inf, ymin = 1, ymax = 1.02, fill = "grey80", alpha = 0.6) +
    geom_hline(yintercept = 1, colour = "grey30") + geom_line() + geom_point(size = 1.2) +
    facet_grid(group ~ family, scales = "free_x", labeller = labeller(group = label_wrap_gen(22))) +
    labs(title = "Fig 9a. H1-H3: RMSE ratio default / value tried (median over landscapes); grey band = ratio 1 to 1.02 (default within 0.02)",
         x = "value tried", y = "rmse(A0) / rmse(value)", colour = "distance") + theme_w +
    theme(axis.text.x = element_text(angle = 40, hjust = 1), strip.text.y = element_text(size = 6))
  save_fig(pl, "fig09a_H1_H3_rmse_ratio", 11, max(5, 0.9 * length(unique(d$group)) + 2))
}
if (!is.null(h4) && nrow(h4)) {
  d <- h4[h4$scale != "any" & h4$label %in% c("A0", "A1"), , drop = FALSE]
  if (nrow(d)) {
    pl <- ggplot(d, aes(x = scale, y = pmax(share_at_lower, 0, na.rm = TRUE) + pmax(share_at_upper, 0, na.rm = TRUE), fill = label)) +
      geom_col(position = "dodge") + facet_wrap(~ set) +
      labs(title = "Fig 9b. H4: share of fits with a free scale at a bound (lower + upper), per scale", x = NULL, y = "share at a bound", fill = "fit") + theme_w +
      theme(axis.text.x = element_text(angle = 40, hjust = 1))
    save_fig(pl, "fig09b_H4_share_at_bound", 9, 4.5)
  }
}

# ---- Figure 10: fit health ----------------------------------------------------------------------------
if (!is.null(health) && nrow(health)) {
  h <- health %>% filter(set == "TB-D" | set == "TB-O" | set == "G1") %>% group_by(set, label) %>%
    summarise(n_fits = sum(n_available), n_failed = sum(n_failed), code1_share = sum(code1_share * n_available, na.rm = TRUE) / max(sum(n_available[!is.na(code1_share)]), 1),
              median_seconds = median(median_seconds, na.rm = TRUE), .groups = "drop")
  hl <- h %>% pivot_longer(c(code1_share, n_failed, median_seconds), names_to = "what", values_to = "value")
  hl$what <- factor(hl$what, levels = c("code1_share", "n_failed", "median_seconds"), labels = c("code-1 share", "failed fits (n)", "median seconds (median over cells)"))
  lv <- rev(sort(unique(hl$label)))
  pl <- ggplot(hl, aes(x = value, y = factor(label, levels = lv), colour = set)) + geom_point(size = 1.2, alpha = 0.8) +
    facet_wrap(~ what, scales = "free_x", nrow = 1) +
    labs(title = "Fig 10a. Fit health per variant: code-1 share, failed fits, time", x = NULL, y = NULL, colour = "set") + theme_w
  save_fig(pl, "fig10a_fit_health", 11, max(5, 0.16 * length(lv) + 2))
}
if (nrow(att)) {
  m <- att[att$set == "TB-D" & att$subset == "all" & att$statistic == "paired_difference" & att$measure == "major_recovery" & att$effect == "pooled_1.3_2" & att$test == "P-A" & !is.na(att$median) & !is.na(att$place) & att$place != "default", , drop = FALSE]
  m$base <- base_of(m$label); m <- m[m$comparator == m$base, , drop = FALSE]
  m$variant <- key_of(m$label)
  if (!"note" %in% names(m)) m$note <- ""
  m$analysis <- ifelse(m$analysis == "main", "all fits", "code-0 fits only")
  m$sel <- ifelse(m$analysis == "code-0 fits only" & m$note != "" & !is.na(m$note), "selected subset", "complete set")
  m$label2 <- ifelse(m$sel == "selected subset", paste0(m$variant, " (selected subset)"), m$variant)
  if (nrow(m)) {
    lv <- rev(variant_order(m$variant))
    pl <- ggplot(m, aes(y = factor(variant, levels = lv), colour = analysis, shape = sel)) + ref_theme_lines +
      geom_pointrange(aes(x = median, xmin = ci_low, xmax = ci_high), position = position_dodge(width = 0.6), size = 0.25, linewidth = 0.4) +
      facet_grid(paste("timing", timing) ~ factor(base, levels = c("A0", "A1")), labeller = labeller(.cols = function(x) paste("on", x))) +
      scale_shape_manual(values = c("complete set" = 16, "selected subset" = 17), name = NULL) +
      labs(title = "Fig 10b. Code-0 sensitivity of Fig 1a beside all fits (major-level recovery gain; triangles = selected subset, B7b and X1-X3 drop absent-riser data sets)",
           x = "paired gain over base", y = NULL, colour = NULL) + theme_w
    save_fig(pl, "fig10b_code0_sensitivity", 11, max(5, 0.3 * length(lv) + 2))
  }
}
if (length(n_note)) writeLines(n_note, file.path(fdir, "FIGURE_NOTES.txt"))
cat("figures written to", fdir, "\n")
