# A Sankey diagram of the paper's Supp. Fig. 2f / 4b kind: stacked blocks per
# axis (factor columns `axes` of `d`) and ribbons between consecutive axes,
# coloured by the column `route`.
sankey_plot <- function(d, axes, axis_lab, route_col, title) {
  # stacked rectangles per axis, ribbons between consecutive axes
  n <- nrow(d)
  rects <- do.call(rbind, lapply(seq_along(axes), function(i) {
    lv <- levels(d[[axes[i]]]); cnt <- as.numeric(table(d[[axes[i]]])[lv])
    top <- cumsum(cnt); bot <- top - cnt
    data.frame(axis = i, level = lv, ymin = bot / n, ymax = top / n)
  }))
  flows <- do.call(rbind, lapply(seq_len(length(axes) - 1), function(i) {
    a <- axes[i]; b2 <- axes[i + 1]
    tt <- as.data.frame(table(d[[a]], d[[b2]], d$route), stringsAsFactors = FALSE)
    names(tt) <- c("from", "to", "route", "n"); tt <- tt[tt$n > 0, ]
    la <- levels(d[[a]]); lb <- levels(d[[b2]])
    tt <- tt[order(match(tt$from, la), match(tt$to, lb), tt$route), ]
    # left offsets within each source block, right offsets within each target block
    ra <- rects[rects$axis == i, ]; rb <- rects[rects$axis == i + 1, ]
    tt$y0 <- ra$ymin[match(tt$from, ra$level)] + stats::ave(tt$n, tt$from, FUN = function(v) cumsum(v) - v) / n
    tt2 <- tt[order(match(tt$to, lb), match(tt$from, la), tt$route), ]
    tt2$y1 <- rb$ymin[match(tt2$to, rb$level)] + stats::ave(tt2$n, tt2$to, FUN = function(v) cumsum(v) - v) / n
    tt <- merge(tt, tt2[c("from", "to", "route", "y1")], by = c("from", "to", "route"))
    tt$axis <- i
    tt
  }))
  poly <- do.call(rbind, lapply(seq_len(nrow(flows)), function(j) {
    f <- flows[j, ]; h <- f$n / n; xs <- seq(0, 1, length.out = 30); s <- (1 - cos(pi * xs)) / 2
    x0 <- f$axis + 0.06; x1 <- f$axis + 1 - 0.06
    data.frame(id = j, route = f$route, x = c(x0 + xs * (x1 - x0), rev(x0 + xs * (x1 - x0))),
               y = c(f$y0 + s * (f$y1 - f$y0), rev(f$y0 + h + s * (f$y1 - f$y0))))
  }))
  ggplot() +
    geom_polygon(data = poly, aes(x, y, group = id, fill = route), alpha = 0.75, colour = NA) +
    geom_rect(data = rects, aes(xmin = axis - 0.06, xmax = axis + 0.06, ymin = ymin, ymax = ymax), fill = "white",
              colour = INK, linewidth = 0.3) +
    geom_text(data = rects[(rects$ymax - rects$ymin) > 0.035, ], aes(x = axis, y = (ymin + ymax) / 2, label = level),
              size = 2, family = FONT, colour = INK) +
    scale_fill_manual(values = route_col, name = NULL) +
    scale_x_continuous(breaks = seq_along(axes), labels = axis_lab) +
    scale_y_continuous(NULL, breaks = NULL) +
    labs(x = NULL, title = title) +
    theme(axis.line = element_blank(), axis.ticks = element_blank(), panel.grid = element_blank(),
          plot.title = element_text(size = 9, face = "bold"))
}
