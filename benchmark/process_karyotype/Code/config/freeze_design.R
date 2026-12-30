args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) {
  stop("Usage: Rscript freeze_design.R PROJECT")
}

project <- normalizePath(args[[1L]], mustWork = TRUE)
source(file.path(project, "Code/config/experiment_design.R"))
source(file.path(project, "Code/config/primary_endpoints.R"))

output <- file.path(project, "Results/02_design")
if (file.exists(file.path(output, "DESIGN_SHA256"))) {
  stop("The design is already frozen")
}

p2_pins <- read.delim(file.path(project, "Data/software/fork/p2-pinned/sources.tsv"))
stopifnot(identical(p2_pins$base_commit, process_builds$revision[1:2]),
          all(p2_pins$working_tree_modified == "false"))
gates <- read.delim(file.path(project, "Results/01_engine_qualification/fork/p2_final_sacct.psv"),
                    sep = "|", check.names = FALSE)
planned_jobs <- paste0("227438", 16:34)
stopifnot(all(planned_jobs %in% gates$JobID),
          all(gates$State[match(planned_jobs, gates$JobID)] == "COMPLETED"),
          all(gates$ExitCode[match(planned_jobs, gates$JobID)] == "0:0"))

conditions <- process_conditions()
fit_rates <- process_fit_rates(conditions)
tissue <- process_tissues(conditions)

exploration <- tissue[tissue$split == "exploration", , drop = FALSE]
sealed <- tissue[tissue$split == "sealed", , drop = FALSE]
pilot <- exploration[exploration$replicate <= process_defaults$pilot_per_condition, , drop = FALSE]

stopifnot(nrow(conditions) == 17L, nrow(tissue) == 510L, nrow(exploration) == 255L,
          nrow(sealed) == 255L, nrow(pilot) == 34L, !anyDuplicated(tissue$tissue),
          !anyDuplicated(unlist(tissue[grep("_seed$", names(tissue))], use.names = FALSE)),
          length(intersect(exploration$tissue, sealed$tissue)) == 0L,
          all(table(exploration$condition) == 15L), all(table(sealed$condition) == 15L),
          all(table(pilot$condition) == 2L))
exploration_arms <- process_observation_arms(exploration)
pilot_arms <- process_observation_arms(pilot)
stopifnot(nrow(exploration_arms) == 615L, nrow(pilot_arms) == 82L,
          all(exploration_arms$tissue %in% exploration$tissue),
          all(pilot_arms$tissue %in% pilot$tissue), !anyDuplicated(exploration_arms$arm_id))
x6_rates <- fit_rates[fit_rates$experiment == "X6", , drop = FALSE]
x6_exploration_fits <- process_x6_fit_tasks(exploration, fit_rates)
x6_pilot_fits <- process_x6_fit_tasks(pilot, fit_rates)
stopifnot(all(is.finite(fit_rates$fit_beta) & fit_rates$fit_beta > 0 & fit_rates$fit_beta < 1),
          !anyDuplicated(fit_rates[c("condition", "rate_id")]),
          !anyDuplicated(fit_rates[c("condition", "fit_beta")]),
          nrow(x6_rates) == 18L,
          all(vapply(split(x6_rates$multiplier, x6_rates$condition),
                     identical, logical(1L), process_x6_fit$multipliers)),
          identical(x6_rates$fit_beta, x6_rates$baseline_beta * x6_rates$multiplier),
          nrow(x6_exploration_fits) == 810L, nrow(x6_pilot_fits) == 108L,
          !anyDuplicated(x6_exploration_fits$task_id), !anyDuplicated(x6_pilot_fits$task_id),
          all(x6_pilot_fits$task_id %in% x6_exploration_fits$task_id),
          all(table(x6_exploration_fits$tissue, x6_exploration_fits$method) == 9L))

hash_files <- function(paths) {
  sha256sum <- Sys.which("sha256sum")
  command <- if (nzchar(sha256sum)) sha256sum else Sys.which("shasum")
  prefix <- if (nzchar(sha256sum)) character() else c("-a", "256")
  if (!nzchar(command)) stop("A SHA-256 command is required")
  vapply(paths, function(path) {
    stopifnot(file.exists(path))
    line <- system2(command, c(prefix, shQuote(path)), stdout = TRUE)
    hash <- strsplit(line[[1L]], "[[:space:]]+")[[1L]][1L]
    stopifnot(grepl("^[[:xdigit:]]{64}$", hash))
    hash
  }, character(1L), USE.NAMES = FALSE)
}

round <- file.path(dirname(project), "review_2026_12")
method_paths <- c("lib/methods.R", "lib/scoring.R", "lib/profile.R", "lib/forecast_sim_task.R")
method_pins <- data.frame(file = method_paths, sha256 = hash_files(file.path(round, method_paths)),
                          stringsAsFactors = FALSE)

dir.create(output, recursive = TRUE, showWarnings = FALSE)
files <- list(conditions = conditions, exploration = exploration, sealed_schedule = sealed,
              pilot = pilot, exploration_arms = exploration_arms, pilot_arms = pilot_arms,
              fit_rates = fit_rates, x6_pilot_fits = x6_pilot_fits,
              x6_exploration_fits = x6_exploration_fits,
              primary_endpoints = process_primary_endpoints, builds = process_builds,
              method_sources = method_pins)
for (spec in names(files)) {
  write.table(files[[spec]], file.path(output, paste0(spec, ".tsv")),
              quote = FALSE, sep = "\t", row.names = FALSE, na = "")
}
dput(list(defaults = process_defaults, schedule = process_schedule, x6_fit = process_x6_fit),
     file = file.path(output, "settings.R"))

design_files <- c(paste0(names(files), ".tsv"), "settings.R")
writeLines(paste(hash_files(file.path(output, design_files)), design_files, sep = "  "),
           file.path(output, "DESIGN_SHA256"))
cat(nrow(conditions), "conditions;", nrow(exploration), "exploration tissues;",
    nrow(sealed), "sealed schedule entries;", nrow(pilot), "pilot tissues;",
    nrow(pilot_arms), "pilot observation arms;", nrow(x6_pilot_fits), "X6 pilot fits;",
    nrow(x6_exploration_fits), "X6 exploration fits\n")
