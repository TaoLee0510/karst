# Non-regression look: controls (no driver) under initial-state variants, scored with the benchmark scorer.
study <- getwd(); Sys.setenv(DL_STUDY = study)
.libPaths(c("lib_known", .libPaths()))
suppressPackageStartupMessages(library(karst))
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R", "dl_score.R", "dl_karst_fit.R")) source(file.path("R", f))
args <- commandArgs(TRUE); id <- args[[1]]
d <- readRDS(file.path("results/step1/datasets", paste0(id, ".rds")))
counts <- d$counts; storage.mode(counts) <- "integer"
orig <- get("sparse_joint_initial_prior_matrix", asNamespace("karst"))
no_later <- function(y, initial_frequency, depth = colSums(y)) {
  y0 <- y[, 1L]; seen <- y0 > 0
  list(mean = ifelse(seen, log(pmax(y0, 1)), log(depth[[1L]]) + initial_frequency[[1L]]), sd = ifelse(seen, 10, initial_frequency[[2L]]))
}
variants <- list(
  default         = list(over = FALSE, a = list(initial_state = "balance")),
  default_nolater = list(over = TRUE,  a = list(initial_state = "balance")),
  histdt          = list(over = FALSE, a = list(initial_state = "balance", history = d$interval)),
  free            = list(over = FALSE, a = list(initial_state = "free")),
  free_nolater    = list(over = TRUE,  a = list(initial_state = "free"))
)
nodes <- dl_benchmark_nodes(d); out <- list()
for (v in names(variants)) {
  assignInNamespace("sparse_joint_initial_prior_matrix", if (variants[[v]]$over) no_later else orig, "karst")
  set.seed(1); t0 <- proc.time()[["elapsed"]]
  fit <- tryCatch(suppressWarnings(do.call(karst::fit_sparse_joint, c(list(counts, dt = d$interval, beta = d$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), variants[[v]]$a))), error = function(e) e)
  if (inherits(fit, "error")) { cat(v, "ERROR", conditionMessage(fit), "\n"); next }
  p <- predict(fit, d$nodes$karyotype)
  pred <- data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd, model_sd = p$relative_sd_model, shell = p$shell, stringsAsFactors = FALSE)
  m <- dl_m2_fit(d, list(available = TRUE, failed = FALSE, prediction = pred, method = "karst_default"))
  m <- m[m$subset == "all", c("stratum", "rmse_rel_zero", "spearman", "edge_sign_accuracy", "coverage95", "n_nodes")]
  m$variant <- v; m$history <- fit$diagnostics$history; m$conv <- fit$diagnostics$convergence; m$seconds <- round(proc.time()[["elapsed"]] - t0); m$id <- id
  out[[v]] <- m; print(m, row.names = FALSE, digits = 3)
}
write.table(do.call(rbind, out), file.path("/private/tmp/claude-107865/s/229659456413/scratchpad", paste0("mech3_", id, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
