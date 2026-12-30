args <- commandArgs(trailingOnly = TRUE)
project <- args[[1L]]
action <- match.arg(args[[2L]], c("grid", "fit", "combine", "report"))
results <- Sys.getenv("PROCESS_RESULTS")
gate <- read.delim(file.path(results, "G-N/PASS.tsv"))
stopifnot(identical(Sys.getenv("PROCESS_BUILD"), "deletion-fix"), identical(gate$build, "deletion-fix"),
          identical(gate$status, "PASS"), gate$compared == 2200L)
build_label <- "ProCESS 1.1.6 ec8cd8c with CLONES c28cebd plus whole-fragment deletion fix"
source(file.path(project, "Code/engines/native/passenger_cn.R"))
out <- file.path(results, "X6")
targets <- c(0.5, 2)
read_tissues <- function(stage, ids, file) {
  rows <- lapply(ids, function(id) read.delim(file.path(out, stage, id, file)))
  do.call(rbind, rows)
}

if (action != "combine") {
  ids <- strsplit(args[[3L]], ",", fixed = TRUE)[[1L]]
  stopifnot(length(ids) >= 4L, !anyDuplicated(ids))
}
suffix <- if (length(args) >= 4L) paste0("_", match.arg(args[[4L]], c("refined", "final"))) else ""
x6_table <- function(stem) file.path(out, paste0(stem, suffix, ".tsv"))
if (action == "grid") {
  info <- read_tissues("forests", ids, "growth.tsv")
  genome_size <- 2 * sum(native_cna_paths(project)$lengths$length)
  exposure <- genome_size * mean(info$mean_lineage_nodes)
  fitted_grid <- as.vector(outer(targets / exposure, c(0.75, 1, 1.25)))
  rates <- data.frame(rate = sort(c(0, fitted_grid)))
  native_write_tsv(rates, file.path(out, "pilot_rates.tsv"))
  print(rates)
} else if (action == "fit") {
  pilot <- read_tissues(paste0("pilot", suffix), ids, "placements.tsv")
  stopifnot(all(pilot$events[pilot$rate == 0] == 0L))
  mean_by_rate <- aggregate(mean_events ~ rate, pilot, mean)
  rates <- data.frame(target = targets, rate = NA_real_, pilot_slope = NA_real_)
  break_rate <- sqrt(min(mean_by_rate$rate[mean_by_rate$rate > 0]) * max(mean_by_rate$rate))
  for (i in seq_along(targets)) {
    chosen <- if (i == 1L) mean_by_rate$rate <= break_rate else mean_by_rate$rate >= break_rate
    local <- mean_by_rate[chosen, ]
    scale <- max(local$rate)
    response <- coef(lm(mean_events ~ 0 + I(rate / scale), data = local))[[1L]] / scale
    stopifnot(is.finite(response), response > 0)
    rates$pilot_slope[[i]] <- response
    rates$rate[[i]] <- rates$target[[i]] / response
  }
  native_write_tsv(mean_by_rate, x6_table("pilot_response"))
  rates$build <- build_label
  native_write_tsv(rates, x6_table("calibrated_rates"))
  print(rates)
} else if (action == "combine") {
  pilot <- read.delim(file.path(out, "calibrated_rates_refined.tsv"))
  development <- read.delim(file.path(out, "validation_summary_refined.tsv"))
  development <- development[development$timepoint == "pooled", ]
  stopifnot(identical(pilot$target, development$target), all(development$tissues == 8L))
  development_slope <- development$mean_events / development$rate
  slope <- (pilot$pilot_slope + development_slope) / 2
  rates <- data.frame(target = pilot$target, rate = pilot$target / slope,
                      pilot_slope = pilot$pilot_slope, development_slope, combined_slope = slope,
                      build = build_label)
  native_write_tsv(rates, file.path(out, "calibrated_rates_final.tsv"))
  print(rates)
} else {
  sample <- read_tissues(paste0("validation", suffix), ids, "placements.tsv")
  rates <- read.delim(x6_table("calibrated_rates"))
  sample$target <- rates$target[match(sample$rate, rates$rate)]
  stopifnot(!anyNA(sample$target))
  native_write_tsv(sample, x6_table("validation_placements"))
  pooled <- transform(sample, timepoint = "pooled")
  tissue_means <- aggregate(cbind(mean_events, fraction_zero) ~ tissue + target + rate + timepoint,
                            rbind(sample, pooled), mean)
  groups <- split(tissue_means, list(tissue_means$target, tissue_means$timepoint), drop = TRUE)
  summary <- do.call(rbind, lapply(groups, function(group) {
    n <- nrow(group)
    mean_events <- mean(group$mean_events)
    half_width <- qt(0.975, n - 1L) * sd(group$mean_events) / sqrt(n)
    data.frame(target = group$target[[1L]], rate = group$rate[[1L]], timepoint = group$timepoint[[1L]],
               tissues = n, mean_events, lower_95 = mean_events - half_width,
               upper_95 = mean_events + half_width, fraction_zero = mean(group$fraction_zero),
               relative_error = (mean_events - group$target[[1L]]) / group$target[[1L]])
  }))
  summary$build <- build_label
  native_write_tsv(summary, x6_table("validation_summary"))
  print(summary, row.names = FALSE)
}
