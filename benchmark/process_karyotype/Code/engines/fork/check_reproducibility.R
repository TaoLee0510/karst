args <- commandArgs(trailingOnly = TRUE)
project <- args[[1L]]
stage <- match.arg(args[[2L]], c("native", "v1", "v6"))
build_id <- args[[3L]]
library(ProCESS)

expected_library <- Sys.getenv("PROCESS_LIBRARY")
stopifnot(nzchar(expected_library),
          identical(normalizePath(find.package("ProCESS")),
                    normalizePath(file.path(expected_library, "ProCESS"))))
output <- file.path(project, "Results/01_engine_qualification/fork", build_id)
dir.create(output, recursive = TRUE, showWarnings = FALSE)

diploid <- rep(2L, 22L)
label <- paste0("founder|", paste(diploid, collapse = ","))
new_sim <- function(seed, beta = NULL, mode = "border") {
  sim <- TissueSimulation(width = 180L, height = 180L, seed = seed)
  sim$history_delta <- 3
  sim$death_activation_level <- 100L
  sim$border_growth_model <- mode == "border"
  if (is.null(beta)) {
    sim$add_mutant(label, 0.3, 0.1)
    sim$place_cell(label, 90L, 90L)
  } else {
    sim$enable_karyotypes(22L, beta, NULL, 8L, list(family = 4L), 0.3, 0.1, 0)
    sim$place_karyotype_cell(diploid, 90L, 90L, "founder", "")
  }
  sim
}

collect <- function(sim) {
  list(time = sim$get_clock(), history = sim$get_count_history(), cells = sim$get_cells())
}

with_v1_inputs <- function(beta) {
  results <- list()
  for (mode in c("border", "homogeneous")) {
    sim <- new_sim(seed = 97201L, beta = beta, mode = mode)
    if (!is.null(beta)) {
      set_sampler <- tryCatch(sim$set_karyotype_event_tree, error = function(error) NULL)
      if (is.function(set_sampler)) set_sampler(FALSE)
    }
    for (target in c(200L, 500L, 1500L)) {
      sim$run_up_to_size(label, target, TRUE)
      results[[paste(mode, target, sep = "_")]] <- collect(sim)
    }
  }
  results
}

if (stage == "native") {
  stopifnot(Sys.getenv("PROCESS_BUILD") == "native")
  saveRDS(with_v1_inputs(NULL), file.path(output, "v1_native.rds"))
  quit(status = 0L)
}
stopifnot(Sys.getenv("PROCESS_BUILD") == "karyotype")

if (stage == "v1") {
  reference <- readRDS(file.path(output, "v1_native.rds"))
  scenarios <- list(extension_off = with_v1_inputs(NULL), beta_zero = with_v1_inputs(0))
  result <- do.call(rbind, lapply(names(scenarios), function(scenario) {
    current <- scenarios[[scenario]]
    do.call(rbind, lapply(names(reference), function(key) {
      truth <- reference[[key]]
      observed <- current[[key]]
      data.frame(scenario, checkpoint = key, cells = nrow(observed$cells),
                 history_rows = nrow(observed$history),
                 exact_clock = identical(truth$time, observed$time),
                 exact_history = identical(truth$history, observed$history),
                 exact_cells = identical(truth$cells, observed$cells))
    }))
  }))
  write.table(result, file.path(output, "v1.tsv"), quote = FALSE, sep = "\t", row.names = FALSE)
  print(result)
  stopifnot(all(result$exact_clock & result$exact_history & result$exact_cells))
}

if (stage == "v6") {
  sim <- new_sim(seed = 97261L, beta = 0.001)
  sim$run_karyotypes_to_size(1500L, Inf)
  stopifnot(sum(sim$get_karyotype_counts()$counts) == 1500)
  checkpoint <- file.path(output, paste0("v6_checkpoint_", Sys.getenv("NATIVE_JOB_ID")))
  sim$checkpoint_karyotypes(checkpoint)
  message("V6 checkpoint saved at 1500 cells")
  restored <- recover_simulation(checkpoint)
  message("V6 checkpoint loaded")
  history_matches_live <- function(history, live) {
    latest <- history[history$time == max(history$time), , drop = FALSE]
    labels <- paste0(live$driver, "|", live$karyotype, live$epigenetic_state)
    indices <- match(labels, latest$mutant)
    !anyNA(indices) && !anyDuplicated(latest$mutant) &&
      sum(latest$count) == sum(live$counts) && all(latest$count[indices] == live$counts)
  }
  compare <- function(when) {
    left <- collect(sim)
    right <- collect(restored)
    left_counts <- sim$get_karyotype_counts()
    right_counts <- restored$get_karyotype_counts()
    data.frame(when, time = left$time, cells = nrow(left$cells),
               species = nrow(left_counts),
               exact_clock = identical(left$time, right$time),
               exact_history = identical(left$history, right$history),
               exact_cells = identical(left$cells, right$cells),
               exact_registry = identical(left_counts, right_counts),
               exact_counters = identical(sim$get_species_event_counts(FALSE),
                                          restored$get_species_event_counts(FALSE)),
               history_matches_live = history_matches_live(left$history, left_counts) &&
                 history_matches_live(right$history, right_counts))
  }
  result <- compare("restored")
  print(result)
  first <- sim$sample_karyotypes("biopsy", NULL, NULL, 200L)
  second <- restored$sample_karyotypes("biopsy", NULL, NULL, 200L)
  stopifnot(nrow(first) == 200L, length(unique(first$cell_id)) == 200L,
            nrow(second) == 200L, length(unique(second$cell_id)) == 200L,
            sum(sim$get_karyotype_counts()$counts) == 1300,
            sum(restored$get_karyotype_counts()$counts) == 1300)
  result <- rbind(result, compare("after_biopsy"))
  message("V6 matched-size biopsies collected on both branches")
  sim$run_karyotypes_to_size(3000L, Inf)
  restored$run_karyotypes_to_size(3000L, Inf)
  stopifnot(sum(sim$get_karyotype_counts()$counts) == 3000,
            sum(restored$get_karyotype_counts()$counts) == 3000)
  result <- rbind(result, compare("continued"))
  result$exact_sample <- identical(first, second)
  write.table(result, file.path(output, "v6.tsv"), quote = FALSE, sep = "\t", row.names = FALSE)
  print(result)
  stopifnot(all(as.matrix(result[, startsWith(names(result), "exact_")])),
            all(result$history_matches_live))

  death_test <- new_sim(seed = 97262L, beta = 0, mode = "homogeneous")
  death_test$run_karyotypes_to_size(1500L, Inf)
  before <- death_test$get_species_event_counts(FALSE)
  count <- sum(death_test$get_karyotype_counts()$counts)
  stopifnot(count == 1500L)
  death_test$sample_karyotypes("death_counter_check", NULL, NULL, 100L)
  after <- death_test$get_species_event_counts(FALSE)
  balance <- data.frame(founders = 1L, divisions = sum(before$divisions),
                        deaths = sum(before$deaths), live_before_biopsy = count,
                        deaths_after_biopsy = sum(after$deaths),
                        live_after_biopsy = sum(death_test$get_karyotype_counts()$counts))
  write.table(balance, file.path(output, "death_counter.tsv"), quote = FALSE, sep = "\t",
              row.names = FALSE)
  print(balance)
  stopifnot(balance$deaths > 0, with(balance, founders + divisions - deaths == live_before_biopsy),
            balance$deaths == balance$deaths_after_biopsy, balance$live_after_biopsy == 1400L)
}
