# Step 10.6 (RED): evaluation of the datasets of one P2 landscape (scorer side;
# reads the key, the dataset with its truth and the blind fit). Adapted from OLD
# p2_eval.R (definitions unchanged; the development masks are not part of the
# confirmation and are left out):
#   native nodes: karyotypes with a cell at either time point, categories major /
#     domain_minor / D (outside the domain, in fit$dropped, observed level present) /
#     observed_trend; B = predict() relative to the fit's major reference; C_alpha and
#     T (p2_candidates()) and Freq replace D only; truth stt_true_growth_rate() centred
#     on the fit's majors weighted by their cells at both ends;
#   edges: one copy more of one chromosome between two native nodes.
#   Rscript scripts/p2c_eval.R TASK_FILE ID        (task column: landscape_id)
# Output RUN_RESULTS/<P2_BASE>/eval/<dataset_id>.rds (one per dataset)
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
source(file.path(run_code, "scripts", "p2_lib.R"))
load_stt_helpers()
base <- file.path(run_results, Sys.getenv("P2_BASE", "p2_confirm"))
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
key <- readRDS(file.path(base, "key", paste0(task$landscape_id, ".rds")))
alphas <- p2_alphas; cnames <- sprintf("C%.2f", alphas)
for (i in seq_len(nrow(key))) {
  k <- key[i, ]
  out_file <- file.path(base, "eval", paste0(k$dataset_id, ".rds"))
  if (file.exists(out_file)) next
  dataset <- readRDS(file.path(base, "gen", "datasets", paste0(k$dataset_id, ".rds")))
  truth <- dataset$truth
  counts <- dataset$counts; rownames(counts) <- canon(rownames(counts)); counts <- rowsum(counts, rownames(counts))
  info <- list(dataset_id = k$dataset_id, alias = k$alias, split = "confirm", role = k$role, landscape_id = k$landscape_id,
               wavelength_class = k$wavelength_class, scenario = dataset$scenario)
  fit_file <- file.path(base, "fits", paste0(k$alias, ".rds"))
  fs <- tryCatch(readRDS(file.path(base, "fit_status", paste0(k$alias, ".rds"))), error = function(e) NULL)
  if (!file.exists(fit_file)) { run_save_rds(c(info, list(status = "no_fit", fit_status = fs)), out_file); next }
  fit <- readRDS(fit_file)
  seen <- rownames(counts)[rowSums(counts) > 0]
  pr <- stats::predict(fit, seen)
  stopifnot(identical(pr$karyotype, seen))
  lv <- fit$trend$observed_level
  category <- ifelse(pr$in_domain, ifelse(seen %in% fit$summary$karyotype[fit$summary$major], "major", "domain_minor"),
                     ifelse(seen %in% fit$dropped & !is.null(lv), "D", "observed_trend"))
  y0 <- counts[seen, 1]; y1 <- counts[seen, 2]
  pred_ref <- p2_pred_reference(fit)
  nodes <- data.frame(karyotype = seen, category = category, count_t0 = y0, count_t1 = y1, total = y0 + y1,
                      presence = ifelse(y0 > 0 & y1 > 0, "both", ifelse(y0 > 0, "t0_only", "t1_only")),
                      shell = pr$shell, truth = p2_truth_relative(seen, truth, fit),
                      B = pr$relative_fitness - pred_ref, stringsAsFactors = FALSE)
  D <- seen[category == "D"]
  cand <- p2_candidates(fit, D, alphas)
  freq <- p2_freq_rate(counts, dataset$interval, names(p2_major_weights(fit)))
  for (cn in c(cnames, "T", "Freq")) nodes[[cn]] <- nodes$B
  nodes$reason <- NA_character_; nodes$u <- NA_real_
  iD <- match(D, seen)
  if (length(D)) {
    for (cn in c(cnames, "T")) nodes[[cn]][iD] <- cand[[cn]] - pred_ref
    nodes$Freq[iD] <- freq[D]; nodes$reason[iD] <- cand$reason; nodes$u[iD] <- cand$u
  }
  reg <- list(level_error = p2_level_error(fit),
              manual_B_vs_predict = if (length(D)) max(abs(cand$B - pr$relative_fitness[iD])) else NA_real_,
              C0_vs_B_all = max(abs(nodes[[cnames[1]]] - nodes$B)), pred_reference = pred_ref,
              n_R = if (length(D)) cand$n_R[1] else length(p2_R(fit)), fit_beta = fit$data$beta, truth_beta = dataset$beta)
  cnm <- p2_parse(seen); idx <- stats::setNames(seq_along(seen), seen)
  edges <- do.call(rbind, lapply(seq_len(ncol(cnm)), function(chr) {
    moved <- cnm; moved[, chr] <- moved[, chr] + 1L
    child <- idx[karst:::format_karyotypes(moved)]; keep <- which(!is.na(child))
    if (!length(keep)) return(NULL)
    cbind(from = keep, to = unname(child[keep]))
  }))
  edge_tab <- if (is.null(edges)) NULL else {
    e <- data.frame(from = seen[edges[, 1]], to = seen[edges[, 2]], cat_from = category[edges[, 1]], cat_to = category[edges[, 2]],
                    dt = nodes$truth[edges[, 2]] - nodes$truth[edges[, 1]], stringsAsFactors = FALSE)
    for (cn in c("B", cnames, "T", "Freq")) e[[paste0("dp_", cn)]] <- nodes[[cn]][edges[, 2]] - nodes[[cn]][edges[, 1]]
    e
  }
  run_save_rds(c(info, list(status = "ok", fit_status = fs, n_major = sum(fit$summary$major), level = lv, nodes = nodes,
                            edges = edge_tab, regression = reg, peak_mb = peak_rss_mb())), out_file)
  cat(k$dataset_id, "D", length(D), "edges", if (is.null(edge_tab)) 0 else nrow(edge_tab), "\n")
}
