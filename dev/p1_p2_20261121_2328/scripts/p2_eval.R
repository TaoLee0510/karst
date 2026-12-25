# P2: evaluation of one dataset (a separate process from the fits; reads truth).
#   Rscript scripts/p2_eval.R TASK_FILE ID
# Task columns: dataset_id, split, input_file, role, landscape_id,
#   wavelength_class, nodes_file ("" = compute with stt_scoring_nodes()),
#   truth_file ("" = the input file's $truth).
# Native nodes: every karyotype with a cell at either time point, in groups
#   major / domain_minor / D (outside the domain, in fit$dropped, observed
#   level present) / observed_trend (outside the domain, predicted by trend).
# Predictions (relative to the fit's major reference, per day): B = predict(),
#   C_alpha (alpha grid) and T replace D only, Freq replaces D only.
# Truth: stt_true_growth_rate() on the dataset's truth, centred on the fit's
#   majors weighted by their cells at both ends.
# Edges: one copy more of one chromosome between two native nodes.
# Masks (development core): pseudo-D of each block (masked, outside the new
#   domain), predicted from the masked fit's level, beta and reference.
# Output RUN_RESULTS/p2/<split>/eval/<dataset_id>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
source(file.path(run_code, "scripts", "p2_lib.R"))
load_stt_helpers()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
base <- file.path(run_results, "p2", task$split)
out_file <- file.path(base, "eval", paste0(task$dataset_id, ".rds"))
if (file.exists(out_file)) quit(save = "no")
path_of <- function(p) if (startsWith(p, "/")) p else file.path(run_code, p)
has <- function(x) length(x) == 1L && !is.na(x) && nzchar(x)
dataset <- readRDS(path_of(task$input_file))
truth <- if (has(task$truth_file)) readRDS(path_of(task$truth_file)) else dataset$truth
counts <- dataset$counts; rownames(counts) <- canon(rownames(counts))
counts <- rowsum(counts, rownames(counts))
info <- list(dataset_id = task$dataset_id, split = task$split, role = task$role, landscape_id = task$landscape_id,
             wavelength_class = task$wavelength_class, scenario = dataset$scenario)
fit_file <- file.path(base, "fits", paste0(task$dataset_id, ".rds"))
fs <- tryCatch(readRDS(file.path(base, "fit_status", paste0(task$dataset_id, ".rds"))), error = function(e) NULL)
if (!file.exists(fit_file)) {
  save_rds_atomic(c(info, list(status = "no_fit", fit_status = fs)), out_file); quit(save = "no")
}
fit <- readRDS(fit_file)
alphas <- p2_alphas
cnames <- sprintf("C%.2f", alphas)
t_c0 <- proc.time()[["elapsed"]]

## ---- native nodes ----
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
  nodes$Freq[iD] <- freq[D]
  nodes$reason[iD] <- cand$reason; nodes$u[iD] <- cand$u
}
cand_seconds <- proc.time()[["elapsed"]] - t_c0

## ---- regression ----
reg <- list(
  level_error = p2_level_error(fit),
  manual_B_vs_predict = if (length(D)) max(abs(cand$B - pr$relative_fitness[iD])) else NA_real_,
  C0_vs_B_all = max(abs(nodes[[cnames[1]]] - nodes$B)),
  pred_reference = pred_ref,
  n_R = if (length(D)) cand$n_R[1] else length(p2_R(fit))
)

## ---- edges between native nodes ----
cnm <- p2_parse(seen); idx <- stats::setNames(seq_along(seen), seen)
edges <- do.call(rbind, lapply(seq_len(ncol(cnm)), function(chr) {
  moved <- cnm; moved[, chr] <- moved[, chr] + 1L
  child <- idx[karst:::format_karyotypes(moved)]; keep <- which(!is.na(child))
  if (!length(keep)) return(NULL)
  cbind(from = keep, to = unname(child[keep]))
}))
edge_tab <- if (is.null(edges)) NULL else {
  e <- data.frame(from = seen[edges[, 1]], to = seen[edges[, 2]], cat_from = category[edges[, 1]],
                  cat_to = category[edges[, 2]], dt = nodes$truth[edges[, 2]] - nodes$truth[edges[, 1]],
                  stringsAsFactors = FALSE)
  for (cn in c("B", cnames, "T", "Freq")) e[[paste0("dp_", cn)]] <- nodes[[cn]][edges[, 2]] - nodes[[cn]][edges[, 1]]
  e
}

## ---- masks (development core) ----
masks <- NULL; pseudo <- NULL
mdir <- file.path(base, "masks", task$dataset_id)
if (dir.exists(mdir)) {
  files <- sort(list.files(mdir, pattern = "^block_[0-9]+\\.rds$", full.names = TRUE))
  mrows <- list(); prow <- list()
  for (f in files) {
    m <- readRDS(f)
    mrows[[length(mrows) + 1L]] <- data.frame(block = m$block, major = m$major, status = m$status,
                                              n_masked = length(m$masked),
                                              n_still_in_domain = if (identical(m$status, "ok")) length(m$still_in_domain) else NA,
                                              n_pseudo_D = if (identical(m$status, "ok")) length(m$pseudo_D) else NA,
                                              seconds = if (is.null(m$seconds)) NA else m$seconds,
                                              stringsAsFactors = FALSE)
    if (identical(m$status, "ok") && length(m$pseudo_D)) {
      mf <- m$fit
      pc <- p2_candidates(mf, m$pseudo_D, alphas)
      ref <- p2_pred_reference(mf)
      p <- data.frame(block = m$block, karyotype = m$pseudo_D, truth = p2_truth_relative(m$pseudo_D, truth, mf),
                      B = pc$B - ref, stringsAsFactors = FALSE)
      for (cn in c(cnames, "T")) p[[cn]] <- pc[[cn]] - ref
      p$reason <- pc$reason; p$u <- pc$u; p$shell <- pc$shell; p$n_R <- pc$n_R
      p$count_t0 <- counts[m$pseudo_D, 1]; p$count_t1 <- counts[m$pseudo_D, 2]
      p$native_category <- category[match(m$pseudo_D, seen)]
      prow[[length(prow) + 1L]] <- p
    }
  }
  masks <- do.call(rbind, mrows)
  pseudo <- if (length(prow)) do.call(rbind, prow) else NULL
  if (!is.null(pseudo)) stopifnot(!anyDuplicated(pseudo$karyotype))
}

## ---- appendix: the benchmark's own scorer on its node set ----
nf <- if (has(task$nodes_file)) readRDS(path_of(task$nodes_file)) else
  stt_scoring_nodes(dataset$counts, 1L, 8L, 2000L, 2000L, dataset$seed)
appendix <- tryCatch({
  pn <- stats::predict(fit, nf$karyotype)
  tn <- stt_true_growth_rate(nf$karyotype, truth)
  isD <- pn$karyotype %in% D
  reg$nodes_non_D_identical <- TRUE   # candidates replace D rows only (below)
  lapply(stats::setNames(c("B", cnames), c("B", cnames)), function(cn) {
    p <- pn$relative_fitness
    if (cn != "B" && any(isD)) p[isD] <- cand[[cn]][match(pn$karyotype[isD], D)]
    reg$nodes_non_D_identical <<- reg$nodes_non_D_identical &&
      identical(is.na(p[!isD]), is.na(pn$relative_fitness[!isD])) &&
      isTRUE(all(p[!isD] == pn$relative_fitness[!isD], na.rm = TRUE))
    s <- stt_score_predictions(nf, tn, data.frame(karyotype = pn$karyotype, fitness = p))
    s[setdiff(names(s), "nodes")]
  })
}, error = function(e) list(error = conditionMessage(e)))

save_rds_atomic(c(info, list(status = "ok", fit_status = fs, n_major = sum(fit$summary$major),
                             level = lv, nodes = nodes, edges = edge_tab, masks = masks, pseudo = pseudo,
                             regression = reg, appendix = appendix, candidate_seconds = cand_seconds,
                             peak_mb = peak_rss_mb())), out_file)
cat(task$dataset_id, "D", length(D), "edges", if (is.null(edge_tab)) 0 else nrow(edge_tab),
    "pseudo", if (is.null(pseudo)) 0 else nrow(pseudo), "\n")
