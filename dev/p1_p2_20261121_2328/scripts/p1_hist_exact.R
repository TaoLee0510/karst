# P1 history check in the extend forecasts' own configuration: K and N at
# F 1, seeds 1-5, on the historical extend list (its order), ll_E as
# dev/realdata/extend/extend_forecast.R (eps 1e-2, mean of the replicates).
#   Rscript scripts/p1_hist_exact.R TASK_FILE ID     (column: instance_id)
# Output RUN_RESULTS/p1/hist_exact/<instance>.rds (rows: id, uid, method, ll_E, parts)
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$instance_id
out_file <- file.path(run_results, "p1", "hist_exact", paste0(id, ".rds"))
if (file.exists(out_file)) quit(save = "no")
dev_ro <- Sys.getenv("DEV_RESULTS_RO")
h <- readRDS(file.path(dev_ro, "realdata", "extend", "lists", "two_step", paste0(id, ".rds")))
hf <- readRDS(file.path(dev_ro, "realdata", "extend", "fitness", "karst", paste0(id, ".rds")))
E <- h$E; nE <- length(E)
ot <- utils::read.delim(file.path(run_results, "p1", "inventory", "origins_targets.tsv"), stringsAsFactors = FALSE)
ot <- ot[ot$instance_id == id & ot$window == "main" & ot$target_status == "ok", ]
tc <- readRDS(file.path(run_results, "p1", "inventory", "target_counts.rds"))
yi <- salehi_input(id, ends = TRUE, paths)
xin <- yi$x; rownames(xin) <- canon(rownames(xin))
x0 <- stats::setNames(numeric(nE), E); last <- xin[rownames(xin) %in% E, ncol(xin)]; x0[names(last)] <- last
x0 <- x0 / sum(x0)
po <- stats::setNames(numeric(length(hf$orig_k)), hf$orig_k)
lo <- xin[rownames(xin) %in% hf$orig_k, ncol(xin)]; po[names(lo)] <- lo
fitness <- list(karst = hf$E_mean, neutral_karst = rep(sum(po * hf$orig_mean) / sum(po), nE))
times <- seq(0, max(ot$horizon_days), by = 1)
steps <- alfakR:::abm_times_to_steps(times, 0.1)
record <- alfakR:::resolve_abm_record_interval(steps, max(steps), 10)
eps <- 1e-2
rows <- list()
for (m in names(fitness)) {
  reps <- lapply(1:5, function(rep) {
    init <- alfakR:::prepare_abm_initial_population(x0, 1e5)
    res <- alfakR:::run_karyotype_abm(initial_population_r = init, fitness_map_r = stats::setNames(as.list(fitness[[m]]), E),
                                      p_missegregation = 5e-5, dt = 0.1, n_steps = as.integer(max(steps)),
                                      max_population_size = 1e7, culling_survival_fraction = 0.01,
                                      record_interval = record, seed = as.integer(rep),
                                      grf_centroids = matrix(numeric(0), nrow = 0, ncol = 0), grf_lambda = NA_real_)
    lapply(ot$horizon_days, function(d) { v <- res[[as.character(steps[which.min(abs(times - d))])]]
      v2 <- as.numeric(v) / sum(v); names(v2) <- names(v); v2 })
  })
  for (i in seq_len(nrow(ot))) {
    y <- tc[[as.character(ot$target_uid[i])]]
    all_k <- unique(unlist(lapply(reps, function(r) names(r[[i]]))))
    f <- stats::setNames(numeric(length(all_k)), all_k)
    for (r in reps) { j <- match(names(r[[i]]), all_k); f[j] <- f[j] + r[[i]] }
    f <- f / sum(f)
    yE <- y[names(y) %in% E]; q <- f[names(yE)]; q[is.na(q)] <- 0
    contrib <- yE * log((1 - eps) * q + eps / nE); op <- names(yE) %in% hf$orig_k
    rows[[length(rows) + 1L]] <- data.frame(id = id, uid = ot$target_uid[i], method = m, ll_E = sum(contrib) / sum(yE),
                                            ll_E_orig_part = sum(contrib[op]) / sum(yE),
                                            ll_E_new_part = sum(contrib[!op]) / sum(yE), stringsAsFactors = FALSE)
  }
}
save_rds_atomic(do.call(rbind, rows), out_file)
cat(id, "done\n")
