args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L || !args[[2L]] %in% c("observations", "scores")) {
  stop("Usage: Rscript collect_x6_pilot.R PROJECT observations|scores")
}
project <- args[[1L]]
stage <- args[[2L]]
design <- file.path(project, "Results/02_design")
score_root <- file.path(project, "Results/07_scores/X6")
summary <- file.path(score_root, "pilot")
dir.create(summary, recursive = TRUE, showWarnings = FALSE)
source(file.path(project, "Code/config/experiment_design.R"))

write_summary <- function(rows, name) {
  path <- file.path(summary, name)
  tmp <- paste0(path, ".", Sys.getpid(), ".part")
  write.table(rows, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "")
  stopifnot(file.rename(tmp, path))
}

pilot <- read.delim(file.path(design, "pilot.tsv"))
pilot <- pilot[pilot$experiment == "X6", , drop = FALSE]
stopifnot(nrow(pilot) == 4L, all(pilot$split == "exploration"),
          all(table(pilot$condition) == 2L), !anyDuplicated(pilot$tissue))

read_observation <- function(index) {
  tissue <- pilot[index, ]
  id <- tissue$tissue
  d <- readRDS(file.path(project, "Results/04_observation/X6", paste0(id, ".rds")))
  timing <- read.delim(file.path(project, "Results/03_tissue_simulation/X6", id, "timing.tsv"))
  counts <- d$counts
  days <- as.numeric(colnames(counts))
  labels <- rownames(counts)
  stopifnot(identical(d$dataset_id, id), identical(d$set, tissue$split),
            identical(d$design, tissue$condition), identical(d$tissue_seed, tissue$tissue_seed),
            identical(d$passenger_seed, tissue$passenger_seed),
            abs(d$cna_rate / tissue$cna_rate - 1) < 1e-12,
            d$causal_effect == 0, ncol(counts) == 2L, all(colSums(counts) == 1000L),
            all(counts >= 0), all(counts == round(counts)),
            !anyDuplicated(labels), all(grepl("^([0-9]+[.]){21}[0-9]+$", labels)),
            length(days) == 2L, all(is.finite(days)), days[[1L]] == 0, days[[2L]] > 0,
            identical(d$growth$target, process_schedule$x6_observed_sizes),
            all(rowSums(d$growth[c("A", "B", "C")]) == d$growth$target),
            isTRUE(all.equal(unname(days), d$growth$day - d$growth$day[[1L]])),
            nrow(timing) == 1L, timing$tissue == id, timing$sampled_cells == sum(counts),
            timing$karyotypes == nrow(counts), timing$growth_seconds > 0,
            timing$placement_seconds >= 0, timing$peak_mib > 0)
  cbind(tissue[c("condition", "replicate", "cna_rate")], timing,
        data.frame(first_day = d$growth$day[[1L]], second_day = d$growth$day[[2L]]))
}

observations <- do.call(rbind, lapply(seq_len(nrow(pilot)), read_observation))
write_summary(observations, "observations.tsv")
cat(nrow(observations), "observations validated\n")
if (stage == "observations") quit(status = 0L)

tasks <- read.delim(file.path(design, "x6_pilot_fits.tsv"))
rates <- split(tasks$multiplier, list(tasks$tissue, tasks$method), drop = TRUE)
stopifnot(setequal(tasks$tissue, pilot$tissue), all(tasks$split == "exploration"),
          setequal(tasks$method, c("karst", "alfak_dev", "alfak_main")),
          length(rates) == 12L, nrow(tasks) == 108L, !anyDuplicated(tasks$task_id),
          all(vapply(rates, function(x) identical(sort(x), process_x6_fit$multipliers), logical(1))),
          isTRUE(all.equal(tasks$fit_beta, tasks$baseline_beta * tasks$multiplier)))

read_score <- function(index) {
  task <- tasks[index, ]
  id <- task$task_id
  score <- read.delim(file.path(score_root, paste0(id, ".tsv")))
  fit <- readRDS(file.path(project, "Results/05_fits/X6", id, "run.Rds"))
  flavor <- if (task$method == "alfak_main") "main" else "dev"
  stopifnot(nrow(score) == 1L, all(score[names(task)] == task),
            identical(fit$status, "ok"), identical(fit$method, task$method),
            identical(fit$build$alfak_flavour, flavor), identical(fit$settings$pm, task$fit_beta),
            score$n_edges >= score$n_eval, score$n_eval >= score$n_false, score$n_false >= 0,
            score$fit_seconds > 0, score$score_seconds >= 0, score$fit_peak_mib > 0,
            score$n_draws == if (task$method == "karst") 500L else 45L)
  if (score$n_eval > 0) {
    stopifnot(isTRUE(all.equal(score$false_positive_fraction, score$n_false / score$n_eval)))
  } else {
    stopifnot(is.na(score$false_positive_fraction))
  }
  score
}

scores <- do.call(rbind, lapply(seq_len(nrow(tasks)), read_score))
write_summary(scores, "scores.tsv")
cat(nrow(scores), "pilot fits and scores validated\n")
