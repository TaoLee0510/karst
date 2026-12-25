# Scores of the failed own fits (PLAN.md Evaluation 2-3), with the round's own
# scoring (Code/rc/own/benchmark/sparse_two_timepoint score.R):
#   - near: the scoreboard's nodes, as run.R --stage=score;
#   - far:  the far sweep's scored nodes, as validation/sparse_joint/far_distance.R.
# O (fallback) must give the round's rows exactly (metrics_heldout.csv,
# sweeps/far/metrics_far_heldout.csv). Writes report/fix_scores.tsv,
# report/fix_paired.tsv, report/fix_round.tsv, and the round's metrics with A or
# B substituted (substituted/metrics_{near,far}_{A,B}.csv) for the summary step.
# Rscript R/score.R [results dir]   (on the HPC)
args <- commandArgs(TRUE)
results_dir <- if (length(args)) args[[1L]] else "results_own"
brc <- Sys.getenv("BRC")
round <- file.path(brc, "Results/rc/part2_own/round_6ae2a24")
data_dir <- file.path(brc, "Data/rc/own_benchmark")
here <- getwd()
setwd(file.path(brc, "Code/rc/own"))
for (part in c("landscape.R", "config.R", "generate.R", "score.R")) source(file.path("benchmark/sparse_two_timepoint", part))
setwd(here)
config <- stt_config(output_dir = round, data_dir = data_dir)
min_count <- config$scoring$reference_min_count

files <- list.files(results_dir, pattern = "\\.rds$", full.names = TRUE)
results <- lapply(files, readRDS)
errors <- vapply(results, function(r) !is.null(r$error), logical(1))
if (any(errors)) warning(sum(errors), " task results are errors; they are left out")
results <- results[!errors]
failed <- Filter(function(r) isTRUE(r$failed), results)
cat("results:", length(results), " failed:", length(failed), "\n")

near_round <- utils::read.csv(file.path(round, "metrics_heldout.csv"), stringsAsFactors = FALSE)
far_round <- utils::read.csv(file.path(round, "sweeps/far/metrics_far_heldout.csv"), stringsAsFactors = FALSE)
# the score columns: those after `stratum` in the round's file
metric_cols <- names(near_round)[seq(match("stratum", names(near_round)) + 1L, ncol(near_round))]
metric_cols <- intersect(metric_cols, names(far_round))

score_rows <- list()
for (r in failed) {
  id <- r$row$dataset_id
  method <- r$row$method
  dataset <- readRDS(stt_dataset_path(config, id))
  sets <- list(near = list(nodes = readRDS(file.path(data_dir, "nodes", paste0(id, ".rds"))), round = near_round))
  far_file <- file.path(data_dir, "far", "nodes", paste0(id, ".rds"))
  if (!is.null(r$A$predictions$far) && file.exists(far_file)) {
    far_nodes <- readRDS(far_file)
    sets$far <- list(nodes = far_nodes[far_nodes$scored, ], round = far_round)
  }
  for (set in names(sets)) {
    nodes <- sets[[set]]$nodes
    truth <- stt_true_growth_rate(nodes$karyotype, dataset$truth)
    for (variant in c("O", "A", "B")) {
      v <- r[[variant]]
      if (is.null(v) || !is.null(v$error) || is.null(v$predictions[[set]])) next
      m <- stt_score_predictions(nodes, truth, v$predictions[[set]], min_count)$metrics
      score_rows[[length(score_rows) + 1L]] <- cbind(
        data.frame(dataset_id = id, method = method, set = set, variant = variant,
                   stringsAsFactors = FALSE), m)
    }
  }
}
scores <- do.call(rbind, score_rows)
scores$scenario <- sub("^[^_]+_L[0-9]+_P[0-9]+_", "", scores$dataset_id)
dir.create("report", showWarnings = FALSE)
utils::write.table(scores, "report/fix_scores.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

# O against the round's rows.
check_o <- do.call(rbind, lapply(split(scores[scores$variant == "O", ], ~ dataset_id + method + set + stratum, drop = TRUE), function(s) {
  ref <- if (s$set == "near") near_round else far_round
  x <- ref[ref$dataset_id == s$dataset_id & ref$method == s$method & ref$stratum == s$stratum, metric_cols]
  if (nrow(x) != 1L) return(data.frame(dataset_id = s$dataset_id, set = s$set, stratum = s$stratum, max_diff = Inf))
  a <- unlist(s[metric_cols])
  b <- unlist(x[metric_cols])
  d <- abs(a - b)
  d[is.na(a) & is.na(b)] <- 0
  data.frame(dataset_id = s$dataset_id, method = s$method, set = s$set, stratum = s$stratum, max_diff = max(d))
}))
utils::write.table(check_o, "report/fix_check_fallback_scores.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("O against the round's rows: largest difference", max(check_o$max_diff), "over", nrow(check_o), "rows\n")
if (!all(check_o$max_diff <= 1e-10)) warning("O does not reproduce the round's scores everywhere")

# Paired differences against O, per method, set and stratum (higher is better
# for spearman, skill, auc_beneficial, edge_sign_accuracy, coverage95 nearer 0.95).
paired_cols <- c("rmse", "skill", "spearman", "auc_beneficial", "edge_sign_accuracy", "coverage95", "interval_score95")
paired <- do.call(rbind, lapply(c("A", "B"), function(variant) {
  a <- scores[scores$variant == variant, ]
  o <- scores[scores$variant == "O", ]
  m <- merge(a, o, by = c("dataset_id", "method", "set", "stratum"), suffixes = c("", "_O"))
  do.call(rbind, lapply(split(m, ~ method + set + stratum, drop = TRUE), function(g) {
    out <- data.frame(variant = variant, method = g$method[1], set = g$set[1], stratum = g$stratum[1], fits = nrow(g))
    for (cl in paired_cols) {
      d <- g[[cl]] - g[[paste0(cl, "_O")]]
      out[[paste0(cl, "_mean_diff")]] <- mean(d, na.rm = TRUE)
      out[[paste0(cl, "_up")]] <- sum(d > 1e-12, na.rm = TRUE)
      out[[paste0(cl, "_down")]] <- sum(d < -1e-12, na.rm = TRUE)
    }
    out$rmse_ratio_mean <- mean(g$rmse / g$rmse_O, na.rm = TRUE)
    out
  }))
}))
utils::write.table(paired, "report/fix_paired.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

# The round's metrics with A or B in place of O, and per-method pooled error
# ratios (mean RMSE / mean RMSE of the null predictor over the core designs
# and held-out landscapes, as own_benchmark_summary.R pools them) before and after.
dir.create("substituted", showWarnings = FALSE)
substitute <- function(ref, set, variant) {
  new <- scores[scores$variant == variant & scores$set == set, ]
  key_ref <- paste(ref$dataset_id, ref$method, ref$stratum)
  key_new <- paste(new$dataset_id, new$method, new$stratum)
  at <- match(key_new, key_ref)
  stopifnot(!anyNA(at))
  for (cl in metric_cols) ref[[cl]][at] <- new[[cl]]
  ref
}
pool <- function(near, far, label) {
  cols <- c("rmse", "rmse_zero", "spearman", "coverage95", "edge_sign_accuracy")
  m <- rbind(near[near$stratum %in% c("d0", "d1", "d2"), c("dataset_id", "method", "wavelength_class", "landscape_id",
                                                             "scenario", "role", "scoreboard", "stratum", cols)],
             far[far$stratum %in% c("d3", "d4"), c("dataset_id", "method", "wavelength_class", "landscape_id",
                                                     "scenario", "role", "scoreboard", "stratum", cols)])
  m <- m[m$role == "core" & m$scoreboard & m$method %in% c("karst_sparse_joint", "karst_sparse_joint_balance"), ]
  mean_na <- function(v) if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE)
  cell <- stats::aggregate(m[cols], m[c("method", "wavelength_class", "landscape_id", "scenario", "stratum")], mean_na)
  land <- stats::aggregate(cell[cols], cell[c("method", "wavelength_class", "landscape_id", "stratum")], mean_na)
  wl <- stats::aggregate(land[cols], land[c("method", "wavelength_class", "stratum")], mean_na)
  wl$ratio <- wl$rmse / wl$rmse_zero
  cbind(version = label, wl)
}
far_meta <- unique(near_round[c("dataset_id", "wavelength_class", "landscape_id", "scenario", "role", "scoreboard")])
if (!all(c("wavelength_class", "role") %in% names(far_round))) far_round <- merge(far_round, far_meta, by = "dataset_id")
round_tab <- list(pool(near_round, far_round, "O"))
for (variant in c("A", "B")) {
  near_v <- substitute(near_round, "near", variant)
  far_v <- if (any(scores$set == "far" & scores$variant == variant)) substitute(far_round, "far", variant) else far_round
  utils::write.csv(near_v[names(near_round)], file.path("substituted", paste0("metrics_near_", variant, ".csv")), row.names = FALSE)
  utils::write.csv(far_v, file.path("substituted", paste0("metrics_far_", variant, ".csv")), row.names = FALSE)
  round_tab[[length(round_tab) + 1L]] <- pool(near_v, far_v, variant)
}
round_tab <- do.call(rbind, round_tab)
utils::write.table(round_tab, "report/fix_round.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
options(width = 200)
print(paired[, c("variant", "method", "set", "stratum", "fits", "rmse_mean_diff", "rmse_up", "rmse_down",
                 "spearman_mean_diff", "spearman_up", "spearman_down")], digits = 3, row.names = FALSE)
wide <- stats::reshape(round_tab[c("version", "method", "wavelength_class", "stratum", "ratio")],
                       idvar = c("method", "wavelength_class", "stratum"), timevar = "version", direction = "wide")
wide$max_change <- pmax(abs(wide$ratio.A - wide$ratio.O), abs(wide$ratio.B - wide$ratio.O))
cat("largest change of a pooled error ratio (method x wavelength x stratum):", max(wide$max_change, na.rm = TRUE), "\n")
