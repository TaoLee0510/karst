native_x6_forest <- function(tissue, seed, timepoints, tissue_dir) {
  sim <- TissueSimulation(width = 1000L, height = 1000L, seed = seed)
  sim$border_growth_model <- TRUE
  sim$death_activation_level <- 100
  sim$add_mutant("A", growth_rates = 0.3, death_rates = 0.1)
  sim$place_cell("A", 500L, 500L)
  sim$run_up_to_size("A", 10000L, TRUE)
  sim$add_mutant("B", growth_rates = 0.3 * 1.5, death_rates = 0.1)
  sim$mutate_progeny(sim$choose_cell_in("A"), "B")
  sim$run_until(sim$var("A") + sim$var("B") >= 50000, TRUE)
  sim$add_mutant("C", growth_rates = 0.3 * 1.5 * 1.3, death_rates = 0.1)
  parent_b <- tryCatch(sim$choose_cell_in("B"), error = function(error) {
    if (!grepl("No border cells available", conditionMessage(error), fixed = TRUE)) {
      stop(error)
    }
    cells <- sim$get_cells()
    available <- which(cells$mutant == "B")
    if (!length(available)) stop("No B cell is present at the 50,000-cell trigger.")
    set.seed(seed + 57000L)
    chosen <- cells[available[sample.int(length(available), 1L)], , drop = FALSE]
    native_write_tsv(chosen, file.path(tissue_dir, "interior_C_parent.tsv"))
    chosen
  })
  sim$mutate_progeny(parent_b, "C")
  total <- sim$var("A") + sim$var("B") + sim$var("C")
  targets <- c(100000L, 300000L)
  summary <- vector("list", length(targets))
  for (i in seq_along(targets)) {
    sim$run_until(total >= targets[[i]], TRUE)
    counts <- sim$get_counts()
    composition <- setNames(counts$counts, counts$mutant)
    stopifnot(sum(counts$counts) == targets[[i]])
    summary[[i]] <- data.frame(tissue, seed, timepoint = timepoints[[i]], target = targets[[i]],
                               day = sim$get_clock(), A = composition[["A"]],
                               B = composition[["B"]], C = composition[["C"]])
    sim$sample_cells(timepoints[[i]], 1000L)
  }
  list(forest = sim$get_sample_forest(), growth = do.call(rbind, summary))
}
