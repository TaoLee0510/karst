args <- commandArgs(trailingOnly = TRUE)
project <- args[[1L]]
mode <- match.arg(args[[2L]], c("border", "homogeneous"))
target <- as.integer(args[[3L]])
width <- as.integer(args[[4L]])
seed <- as.integer(args[[5L]])
stopifnot(target > 0L, target < width^2)
library(ProCESS)
stopifnot(packageVersion("ProCESS") == "1.1.6")

started <- proc.time()
sim <- TissueSimulation(width = width, height = width, seed = seed)
sim$border_growth_model <- mode == "border"
sim$death_activation_level <- 100
sim$add_mutant("Founder", growth_rates = 0.3, death_rates = 0.1)
sim$place_cell("Founder", width %/% 2L, width %/% 2L)
sim$run_up_to_size("Founder", target, TRUE)
used <- proc.time() - started
reached <- sum(sim$get_counts()$counts)
stopifnot(reached == target)
peak <- as.numeric(sub("^VmHWM:[[:space:]]*([0-9]+).*", "\\1",
                       grep("^VmHWM", readLines("/proc/self/status"), value = TRUE)))
result <- data.frame(mode, target, width, seed, reached, final_day = sim$get_clock(),
                     seconds = used[["elapsed"]], peak_RSS_KiB = peak)
write.table(result, file.path(project, "Results/01_engine_qualification/native",
                              sprintf("timing_%s_%d.tsv", mode, target)),
            sep = "\t", quote = FALSE, row.names = FALSE)
print(result)
