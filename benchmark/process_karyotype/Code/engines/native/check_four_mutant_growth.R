args <- commandArgs(trailingOnly = TRUE)
project <- args[[1L]]
placement <- if (length(args) >= 2L) match.arg(args[[2L]], c("published", "outer_A")) else "published"
followup_days <- if (length(args) >= 3L) as.integer(args[[3L]]) else 800L
stopifnot(followup_days >= 25L, followup_days %% 25L == 0L)
library(ProCESS)
source(file.path(project, "Code/engines/native/passenger_cn.R"))
native_assert_library()
stopifnot(Sys.getenv("PROCESS_BUILD") == "native")

# Replay the opening of the pinned four-mutant vignette through the birth of C.
set.seed(0)
sim <- TissueSimulation(width = 600, height = 600)
sim$history_delta <- 10
sim$death_activation_level <- 50
sim$add_mutant(name = "A", growth_rates = 0.12, death_rates = 0.05)
sim$place_cell("A", 300, 300)
sim$run_up_to_size("A", 10, TRUE)
sim$add_mutant(name = "B", growth_rates = 0.145, death_rates = 0.06)
sim$mutate_progeny(sim$choose_cell_in("A"), "B")
sim$run_up_to_size("B", 30, TRUE)
sim$add_mutant(name = "C", growth_rates = 0.15, death_rates = 0.06)
if (placement == "published") {
  sim$mutate_progeny(sim$choose_cell_in("A"), "C")
} else {
  source(file.path(project, "Code/engines/native/four_mutant_placement.R"))
  parent <- outer_a_parent(sim)
  sim$mutate_progeny(parent$position_x, parent$position_y, "C")
  cat("C_PARENT\t", parent$position_x, "\t", parent$position_y, "\n", sep = "")
}

started <- proc.time()[["elapsed"]]
target <- 25000L
trace <- function() {
  counts <- sim$get_counts()
  sizes <- setNames(counts$counts, counts$mutant)
  writeLines(paste(c(format(sim$get_clock(), digits = 12L), sizes[c("A", "B", "C")],
                     format(proc.time()[["elapsed"]] - started, digits = 8L)), collapse = "\t"))
  flush.console()
  sizes[["C"]]
}
cat("day\tA\tB\tC\twall_seconds_after_C_introduction\n")
current <- trace()
first_day <- sim$get_clock()
for (cutoff in first_day + seq(25, followup_days, by = 25)) {
  if (current == 0L || current == target) break
  sim$run_until((sim$var("C") >= target) | (sim$var("C") == 0) | (sim$var("Time") >= cutoff), TRUE)
  current <- trace()
}
cat("DIAGNOSTIC\t", if (current == 0L) "C_EXTINCT" else if (current == target) "C_TARGET" else "C_BELOW_TARGET",
    "\n", sep = "")
