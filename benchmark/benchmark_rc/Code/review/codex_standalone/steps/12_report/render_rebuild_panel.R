# Produce a compact RED smoke-test panel from the regenerated forecast.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3L)
source("/rebuild/Code/config/isolated_rebuild.R")
data <- readRDS(args[[1L]])$scores
baseline <- readRDS(args[[2L]])$scores
models <- c("karst", "alfak_dev", "alfak_main")
stopifnot(all(models %in% data$method), any(data$target == "later"),
          all(is.finite(data$log_score[data$method %in% models & data$target == "later"])))

compare <- function(x, y) {
  fields <- c("actual_cells", "log_score", "log_gain", "w1", "angle", "overlap")
  ordered <- function(z) z[order(z$target, z$days), ]
  x <- ordered(x); y <- ordered(y)
  stopifnot(identical(x$target, y$target), identical(x$days, y$days))
  for (field in fields) {
    a <- x[[field]]; b <- y[[field]]
    stopifnot(identical(is.na(a), is.na(b)))
    present <- is.finite(b)
    stopifnot(identical(is.finite(a), present),
              all(abs(a[present] - b[present]) <= rebuild_tolerance$absolute +
                    rebuild_tolerance$relative * abs(b[present])))
  }
}

# Persistence is derived from the observed series and is independent of any
# fitted bootstrap draws. The smoke fit exports have separate status checks.
select <- function(x) x[x$method == "no_change" & x$target == "later", ]
compare(select(data), select(baseline))
later <- data[data$target == "later" & data$method %in% models, ]
later$display_method <- c(karst = "Karst", alfak_dev = "alfak-dev", alfak_main = "alfak-main")[later$method]
out <- args[[3L]]
utils::write.table(later, file.path(out, "forecast_panel.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
grDevices::pdf(file.path(out, "forecast_panel.pdf"), width = 7, height = 4)
graphics::plot(range(later$days), range(later$log_gain, 0), type = "n", xlab = "Forecast horizon (days)",
               ylab = "Log-score gain per cell over persistence", main = "Isolated RED rebuild")
graphics::abline(h = 0, lty = 2, col = "grey60")
colors <- c("#206773", "#AF5634", "#514585")
for (i in seq_along(models)) {
  points <- later[later$method == models[i], ]
  points <- points[order(points$days), ]
  graphics::lines(points$days, points$log_gain, type = "b", pch = i, col = colors[i])
}
graphics::legend("topright", legend = unique(later$display_method[match(models, later$method)]),
                 col = colors, lty = 1, pch = seq_along(models), bty = "n")
invisible(grDevices::dev.off())
