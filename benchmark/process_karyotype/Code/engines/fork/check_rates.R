args <- commandArgs(trailingOnly = TRUE)
project <- args[[1L]]
stage <- match.arg(args[[2L]], c("v4", "v7_speed", "v7_memory"))
build_id <- args[[3L]]
library(ProCESS)
stopifnot(Sys.getenv("PROCESS_BUILD") == "karyotype",
          identical(normalizePath(find.package("ProCESS")),
                    normalizePath(file.path(Sys.getenv("PROCESS_LIBRARY"), "ProCESS"))))
output <- file.path(project, "Results/01_engine_qualification/fork", build_id)
dir.create(output, recursive = TRUE, showWarnings = FALSE)

diploid <- rep(2L, 22L)
run_configuration <- function(width, seed, mode, landscape, death, selection) {
  sim <- TissueSimulation(width = width, height = width, seed = seed)
  sim$death_activation_level <- 100L
  sim$border_growth_model <- mode == "border"
  sim$enable_karyotypes(22L, 0, NULL, 8L, landscape, 0.3, death, selection)
  sim
}

write_result <- function(result, name) {
  write.table(result, file.path(output, paste0(name, ".tsv")), quote = FALSE,
              sep = "\t", row.names = FALSE)
  print(result)
}

if (stage == "v4") {
  favored <- diploid
  favored[[1L]] <- 3L
  labels <- c(paste(diploid, collapse = ","), paste(favored, collapse = ","))
  neighborhood <- c(1, -3, rep(-1, 42L))
  selection <- log(1.1) * sd(neighborhood)
  landscape <- list(family = 1L, optimum = favored, weight = rep(1, 22L), scale = 1)
  rows <- lapply(c("homogeneous", "border"), function(mode) {
    do.call(rbind, lapply(seq_len(20L), function(replicate_id) {
      seed <- 972400L + replicate_id + 100L * (mode == "border")
      sim <- run_configuration(500L, seed, mode, landscape, 0.1, selection)
      set.seed(seed + 1000L)
      positions <- sample.int(400L * 400L, 1200L, replace = FALSE) - 1L
      for (index in seq_along(positions)) {
        copies <- if (index %% 2L == 1L) diploid else favored
        sim$place_karyotype_cell(copies, 50L + positions[[index]] %% 400L,
                                 50L + positions[[index]] %/% 400L, "founder", "")
      }
      initial <- sim$get_karyotype_counts()
      b <- setNames(initial$birth_rate, initial$karyotype)[labels]
      stopifnot(abs(b[[2L]] / b[[1L]] - 1.1) < 1e-12)
      points <- lapply(seq(0, 16, by = 2), function(day) {
        if (day > 0) sim$run_up_to_time(day, TRUE)
        counts <- sim$get_karyotype_counts()
        n <- setNames(counts$counts, counts$karyotype)[labels]
        stopifnot(all(is.finite(n) & n > 0))
        data.frame(day = sim$get_clock(), log_ratio = log(n[[2L]] / n[[1L]]))
      })
      model <- lm(log_ratio ~ day, data = do.call(rbind, points))
      data.frame(mode, replicate_id, seed, slope = unname(coef(model)[["day"]]),
                 expected = b[[2L]] - b[[1L]])
    }))
  })
  all <- do.call(rbind, rows)
  summary <- do.call(rbind, lapply(split(all, all$mode), function(group) {
    estimate <- mean(group$slope)
    se <- sd(group$slope) / sqrt(nrow(group))
    expected <- unique(group$expected)
    data.frame(mode = group$mode[[1L]], replicates = nrow(group), estimate, se, expected,
               realized_intrinsic_ratio = estimate / expected,
               pass = group$mode[[1L]] == "border" || abs(estimate - expected) <= 2 * se)
  }))
  write_result(all, "v4_replicates")
  write_result(summary, "v4")
  stopifnot(all(summary$pass))
} else if (stage == "v7_speed") {
  set.seed(97271L)
  founders <- 6000L
  positions <- sample.int(800L * 800L, founders, replace = FALSE) - 1L
  family <- list(family = 4L)
  rows <- lapply(c("border", "homogeneous"), function(mode) {
    do.call(rbind, lapply(c(1L, 10L, 100L, 1000L, 5000L), function(species_count) {
      sim <- run_configuration(1000L, 97271L, mode, family, 0, 0)
      catalog <- lapply(seq_len(species_count) - 1L, function(index) {
        copies <- diploid
        for (chromosome in seq_len(9L)) {
          copies[[chromosome]] <- (index %% 3L) + 1L
          index <- index %/% 3L
        }
        copies
      })
      for (index in seq_along(positions)) {
        copies <- catalog[[(index - 1L) %% species_count + 1L]]
        sim$place_karyotype_cell(copies, 100L + positions[[index]] %% 800L,
                                 100L + positions[[index]] %/% 800L, "founder", "")
      }
      stopifnot(nrow(sim$get_karyotype_counts()) == species_count)
      started <- proc.time()[["elapsed"]]
      sim$run_karyotypes_to_size(founders + 6000L, Inf)
      elapsed <- proc.time()[["elapsed"]] - started
      result <- sim$get_species_event_counts(FALSE)
      events <- sum(result$divisions)
      stopifnot(elapsed > 0, events >= 6000, nrow(sim$get_karyotype_counts()) == species_count)
      data.frame(mode, species = species_count, events, elapsed, events_per_second = events / elapsed)
    }))
  })
  speed <- do.call(rbind, rows)
  speed$slowdown <- unlist(lapply(rows, function(mode) mode$events_per_second[[1L]] / mode$events_per_second))
  write_result(speed, "v7_active_species")
} else {
  mode <- match.arg(args[[4L]], c("border", "homogeneous"))
  width <- 1400L
  target <- 1000000L
  started <- proc.time()[["elapsed"]]
  sim <- run_configuration(width, 95110L, mode, list(family = 4L), 0.1, 0)
  sim$place_karyotype_cell(diploid, width %/% 2L, width %/% 2L, "founder", "")
  sim$run_karyotypes_to_size(target, Inf)
  elapsed <- proc.time()[["elapsed"]] - started
  observed <- sum(sim$get_karyotype_counts()$counts)
  peak <- as.integer(sub("^VmHWM:\\s+([0-9]+).*", "\\1",
                         grep("^VmHWM:", readLines("/proc/self/status"), value = TRUE)))
  stopifnot(observed == target, !is.na(peak))
  write_result(data.frame(mode, target, width, observed, elapsed, peak_RSS_KiB = peak),
               paste0("v7_memory_", mode))
}
