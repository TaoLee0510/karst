# Step 10-11 (local): aggregate the P2 evaluation records once (after the
# predictions are locked) and give the H1 / H2 verdicts with p2_verdict()
# (scripts/p2_stat.R; bootstrap 2000, seed 51122), plus the per-lambda tables,
# B / C1 / T / Freq errors and directions, stress, the subset passing the scale
# check and the fallback counts.
#   Rscript scripts/p2c_aggregate.R [BASE] [N_PER_LAMBDA] [OUT_DIR]
# BASE: folder with eval/, key/, fit_status/ (default results/p2_confirm).
suppressPackageStartupMessages(library(jsonlite))
source("scripts/p2_stat.R")
args <- commandArgs(TRUE)
base <- if (length(args) >= 1) args[[1]] else "results/p2_confirm"
n <- if (length(args) >= 2) as.integer(args[[2]]) else jsonlite::fromJSON("inputs/p2c_config.json")$landscapes_per_lambda
outd <- if (length(args) >= 3) args[[3]] else "p2_confirm"
dir.create(outd, showWarnings = FALSE, recursive = TRUE)
key <- do.call(rbind, lapply(list.files(file.path(base, "key"), pattern = "\\.rds$", full.names = TRUE), readRDS))
man <- data.frame(dataset_id = key$dataset_id, landscape_id = key$landscape_id, wavelength_class = key$wavelength_class,
                  role = key$role, stringsAsFactors = FALSE)
ev <- lapply(list.files(file.path(base, "eval"), pattern = "\\.rds$", full.names = TRUE), readRDS)
names(ev) <- vapply(ev, function(e) e$dataset_id, character(1))
fs <- lapply(list.files(file.path(base, "fit_status"), pattern = "\\.rds$", full.names = TRUE), readRDS)
st <- data.frame(alias = vapply(fs, function(s) s$alias, ""), status = vapply(fs, function(s) s$status, ""),
                 convergence = vapply(fs, function(s) if (is.null(s$convergence) || is.na(s$convergence)) NA_integer_ else as.integer(s$convergence), 1L),
                 seconds = vapply(fs, function(s) s$seconds, 0), peak_mb = vapply(fs, function(s) if (is.na(s$peak_mb)) NA_real_ else s$peak_mb, 0),
                 fit_beta = vapply(fs, function(s) if (is.null(s$fit_beta) || is.na(s$fit_beta)) NA_real_ else s$fit_beta, 0))
st$dataset_id <- key$dataset_id[match(st$alias, key$alias)]; st$role <- key$role[match(st$alias, key$alias)]
conv <- stats::setNames(as.list(st$convergence), st$dataset_id)
LA <- p2_landscape_table(ev, man); LA$subset <- "all scorable"
LC <- p2_landscape_table(ev, man, conv, subset_conv0 = TRUE); LC$subset <- "passed the scale check (convergence 0)"
V <- p2_verdict(LA, n = n, B = 2000L, seed = 51122L)
VC <- p2_verdict(LC, n = n, B = 2000L, seed = 51122L)
tA <- attr(LA, "totals")
lm_ <- function(x, col) mean(tapply(x[[col]], x$lambda, mean, na.rm = TRUE), na.rm = TRUE)
meth <- data.frame(method = c("B", "C1", "T", "Freq"),
  rmse_5lambda = sqrt(c(lm_(LA, "mse_B"), lm_(LA, "mse_C"), lm_(LA, "mse_T"), lm_(LA, "mse_F"))),
  rmse_smooth = sqrt(vapply(c("mse_B", "mse_C", "mse_T", "mse_F"), function(v) lm_(LA[LA$lambda %in% c(1.2, 1.6), ], v), 0)),
  direction_5lambda = c(lm_(LA, "dir_B"), lm_(LA, "dir_C"), lm_(LA, "dir_T"), lm_(LA, "dir_F")))
per_l <- do.call(rbind, lapply(sort(unique(LA$lambda)), function(l) { x <- LA[LA$lambda == l, ]
  data.frame(lambda = l, landscapes = nrow(x), with_D = sum(x$n_D > 0), with_edges = sum(x$n_edges > 0), native_D = sum(x$n_D),
             edges = sum(x$n_edges), core_scorable = sum(x$core_ok), core = sum(x$n_core),
             rmse_B = sqrt(mean(x$mse_B, na.rm = TRUE)), rmse_C1 = sqrt(mean(x$mse_C, na.rm = TRUE)), rmse_T = sqrt(mean(x$mse_T, na.rm = TRUE)),
             rmse_Freq = sqrt(mean(x$mse_F, na.rm = TRUE)), dir_B = mean(x$dir_B, na.rm = TRUE), dir_C1 = mean(x$dir_C, na.rm = TRUE),
             dir_T = mean(x$dir_T, na.rm = TRUE), dir_Freq = mean(x$dir_F, na.rm = TRUE),
             T_minus_B = mean(x$dir_T - x$dir_B, na.rm = TRUE), C1_over_B = sqrt(mean(x$mse_C, na.rm = TRUE) / mean(x$mse_B, na.rm = TRUE)),
             fallback_D = sum(x$fallback_D)) }))
# stress datasets, per scenario and lambda
okev <- ev[vapply(ev, function(e) identical(e$status, "ok") && identical(e$role, "stress"), logical(1))]
sD <- do.call(rbind, lapply(okev, function(e) { d <- e$nodes[e$nodes$category == "D", ]
  if (!nrow(d)) return(NULL)
  data.frame(scenario = e$scenario, lambda = p2_lambda(e$wavelength_class), landscape_id = e$landscape_id,
             se_B = (d$B - d$truth)^2, se_C = (d$C1.00 - d$truth)^2) }))
stress <- if (is.null(sD)) NULL else stats::aggregate(cbind(se_B, se_C) ~ scenario + lambda, stats::aggregate(cbind(se_B, se_C) ~ scenario + lambda + landscape_id, sD, mean), mean)
if (!is.null(stress)) stress$C1_over_B <- sqrt(stress$se_C / stress$se_B)
fb <- table(tA$D$reason[!(tA$D$reason %in% c("", NA))])
verdict <- list(n_per_lambda = n, landscapes = nrow(LA), expected_landscapes = 5L * n,
  core = tA$core, expected_core = 40L * n, stress = sum(man$role == "stress"), expected_stress = 10L * n,
  core_scorable = tA$core_ok, core_convergence0 = sum(st$convergence[st$role == "core"] == 0L, na.rm = TRUE),
  native_D = tA$native_D, edges = tA$edges, true_ties = tA$true_ties,
  fit_beta_all_5e5 = all(st$fit_beta[st$status == "ok"] == 5e-5),
  H1 = V[grepl("^H1|core_rate|gate", names(V))], H2 = V[grepl("^H2|core_rate|gate", names(V))],
  H1_verdict = if (!V$H1_evaluable) "技术不可评估" else if (V$H1_pass) "独立 GRF 确认通过" else "独立 GRF 确认未通过",
  H2_verdict = if (!V$H2_evaluable) "技术不可评估" else if (V$H2_pass) "独立 GRF 确认通过" else "独立 GRF 确认未通过",
  subset_conv0 = VC[c("H1", "H1_lower", "H1_upper", "H1_pass", "H2", "H2_lower", "H2_upper", "H2_pass")],
  methods = meth, fallback_reasons = as.list(fb), bootstrap = list(replicates = 2000, seed = 51122, unit = "landscape within lambda"))
writeLines(jsonlite::toJSON(verdict, auto_unbox = TRUE, pretty = TRUE, digits = NA), file.path(outd, "verdict.json"))
utils::write.table(rbind(LA, LC), file.path(outd, "landscapes.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(per_l, file.path(outd, "per_lambda.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(meth, file.path(outd, "methods.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
if (!is.null(stress)) utils::write.table(stress, file.path(outd, "stress.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(st, file.path(outd, "fit_status.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("H1", V$H1, "[", V$H1_lower, ",", V$H1_upper, "]", verdict$H1_verdict, "\nH2", V$H2, "[", V$H2_lower, ",", V$H2_upper, "]", verdict$H2_verdict, "\n")
print(per_l[, c("lambda", "landscapes", "with_D", "with_edges", "native_D", "edges", "T_minus_B", "C1_over_B")], row.names = FALSE)
