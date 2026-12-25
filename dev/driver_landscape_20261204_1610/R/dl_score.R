# Metric M2 of the driver-landscape study (PLAN_Ver2.md, section 7; brief W1.3):
# the benchmark's scores of one fit, on the benchmark's scored karyotypes,
# against nodes$truth_rate; the same scores within driver data sets for
# karyotypes in a favoured state and for the others; and the pairing of a
# driver data set with its control (`control_id`).
#
# Needs R/dl_landscape.R (it sources the benchmark's score.R:
# stt_score_predictions(), stt_reference_weights(), stt_rank_correlation(),
# stt_parse_karyotypes(), stt_format_karyotypes()).
#
# Fits are the normalised fit records of dl_analyse.R (dl_fit_record()):
# list(method, available, status, failed, prediction, ...). A failed or
# missing fit is not scored here (it is counted by dl_analyse.R).

# The M2 metrics, as the scorer names them, plus two ratios to "predict zero".
dl_m2_metrics <- c("rmse", "rmse_zero", "rmse_rel_zero", "spearman", "edge_rmse", "edge_rmse_zero",
                   "edge_rmse_rel_zero", "edge_sign_accuracy", "coverage95", "n_nodes", "n_edges")

# The rows of `dataset$nodes` that the benchmark scores (benchmark_set TRUE).
# The favoured-step partners appended by dl_nodes() are for M1 and M3 only.
dl_benchmark_nodes <- function(dataset) {
  nodes <- dataset$nodes
  out <- nodes[nodes$benchmark_set, , drop = FALSE]
  rownames(out) <- NULL
  out
}

# The scorer's one-step edges among `nodes`, built exactly as
# stt_score_predictions() builds them (a +1 move on each chromosome; parent
# one shell closer or equal). Columns: from, to (row indices into `nodes`),
# chromosome, distance (the larger distance of the two ends).
dl_scorer_edges <- function(nodes) {
  karyotypes <- stt_parse_karyotypes(nodes$karyotype)
  index_of <- stats::setNames(seq_len(nrow(nodes)), nodes$karyotype)
  rows <- lapply(seq_len(ncol(karyotypes)), function(chr) {
    moved <- karyotypes
    moved[, chr] <- moved[, chr] + 1
    child <- index_of[stt_format_karyotypes(moved)]
    keep <- which(!is.na(child))
    data.frame(from = keep, to = unname(child[keep]), chromosome = rep(chr, length(keep)))
  })
  edges <- do.call(rbind, rows)
  edges$distance <- pmax(nodes$distance[edges$from], nodes$distance[edges$to])
  rownames(edges) <- NULL
  edges
}

# The M2 metrics on one subset of a scored node table (`node_table` is
# stt_score_predictions()$nodes: truth_relative, pred_relative, pred_sd,
# available), with the formulas of score.R. `use`: logical over nodes;
# `edge_use`: logical over `edges` (dl_scorer_edges() of the same nodes).
# With use = distance == d and edge_use = edge distance == d this gives the
# scorer's own stratum values (checked in the unit tests).
dl_subset_metrics <- function(node_table, edges, use, edge_use) {
  truth <- node_table$truth_relative[use]
  pred <- node_table$pred_relative[use]
  sd_ok <- is.finite(node_table$pred_sd[use])
  sd <- node_table$pred_sd[use]
  edge_truth <- node_table$truth_relative[edges$to] - node_table$truth_relative[edges$from]
  edge_pred <- node_table$pred_relative[edges$to] - node_table$pred_relative[edges$from]
  rmse <- if (length(truth)) sqrt(mean((pred - truth)^2)) else NA_real_
  rmse_zero <- if (length(truth)) sqrt(mean(truth^2)) else NA_real_
  edge_rmse <- if (any(edge_use)) sqrt(mean((edge_pred[edge_use] - edge_truth[edge_use])^2)) else NA_real_
  edge_rmse_zero <- if (any(edge_use)) sqrt(mean(edge_truth[edge_use]^2)) else NA_real_
  informative <- edge_use & edge_truth != 0
  z <- stats::qnorm(0.975)
  data.frame(
    rmse = rmse, rmse_zero = rmse_zero, rmse_rel_zero = dl_ratio(rmse, rmse_zero),
    spearman = if (length(truth)) stt_rank_correlation(pred, truth) else NA_real_,
    edge_rmse = edge_rmse, edge_rmse_zero = edge_rmse_zero, edge_rmse_rel_zero = dl_ratio(edge_rmse, edge_rmse_zero),
    edge_sign_accuracy = if (any(edge_use)) mean(sign(edge_pred[informative]) == sign(edge_truth[informative])) else NA_real_,
    coverage95 = if (any(sd_ok)) mean(truth[sd_ok] >= pred[sd_ok] - z * sd[sd_ok] & truth[sd_ok] <= pred[sd_ok] + z * sd[sd_ok]) else NA_real_,
    n_nodes = sum(use), n_edges = sum(edge_use))
}

# a / b, NA when b is not a positive number.
dl_ratio <- function(a, b) ifelse(is.finite(a) & is.finite(b) & b > 0, a / b, NA_real_)

# Is each karyotype in a favoured state of at least one driver of `driver`?
dl_in_favoured_state <- function(labels, driver) {
  if (is.null(driver) || !length(driver$chr)) return(rep(FALSE, length(labels)))
  rowSums(dl_favoured(labels, driver)) > 0
}

# M2 of one fit on one data set. Returns one row per subset x stratum:
#   subset   "all" (every data set), "favoured" and "other" (driver data sets
#            only: karyotypes in a favoured state of a driver of the data set,
#            and the rest; an edge belongs to a subset when both ends do)
#   stratum  d0, d1, d2
# and the columns of dl_m2_metrics. Coverage is KARST's only (plan section 7):
# it is set to NA for other methods. NULL for a fit that is missing or failed.
dl_m2_fit <- function(dataset, fit) {
  if (!isTRUE(fit$available) || isTRUE(fit$failed)) return(NULL)
  nodes <- dl_benchmark_nodes(dataset)
  scored <- stt_score_predictions(nodes, nodes$truth_rate, fit$prediction)
  table <- scored$nodes
  edges <- dl_scorer_edges(nodes)
  subsets <- list(all = rep(TRUE, nrow(nodes)))
  if (identical(dataset$role, "driver")) {
    favoured <- dl_in_favoured_state(nodes$karyotype, dataset$driver)
    subsets$favoured <- favoured
    subsets$other <- !favoured
  }
  rows <- list()
  for (subset in names(subsets)) {
    in_subset <- subsets[[subset]]
    for (d in 0:2) {
      use <- nodes$distance == d & in_subset
      edge_use <- edges$distance == d & in_subset[edges$from] & in_subset[edges$to]
      m <- dl_subset_metrics(table, edges, use, edge_use)
      rows[[length(rows) + 1L]] <- cbind(data.frame(subset = subset, stratum = paste0("d", d),
                                                    stringsAsFactors = FALSE), m)
    }
  }
  out <- do.call(rbind, rows)
  if (!grepl("^karst", fit$method)) out$coverage95 <- NA_real_
  out$reference_available <- scored$reference_available
  out$method <- fit$method
  out$dataset_id <- dataset$dataset_id
  out[c("dataset_id", "method", "subset", "stratum", setdiff(names(out), c("dataset_id", "method", "subset", "stratum")))]
}

# Paired M2: each driver data set's value minus its control's
# (`control_id`), for the same method, subset "all" and stratum. `m2` is the
# rbind of dl_m2_fit() over data sets; `info` has dataset_id, role and
# control_id. Rows of a driver data set without a scored control (or a
# control without the method) are dropped. Returns one row per driver data
# set x method x stratum x metric with value_driver, value_control, difference.
dl_m2_paired <- function(m2, info) {
  if (is.null(m2) || !nrow(m2)) return(NULL)
  all_rows <- m2[m2$subset == "all", , drop = FALSE]
  metrics <- setdiff(dl_m2_metrics, c("n_nodes", "n_edges"))
  long <- do.call(rbind, lapply(metrics, function(metric) {
    data.frame(dataset_id = all_rows$dataset_id, method = all_rows$method, stratum = all_rows$stratum,
               metric = metric, value = all_rows[[metric]], stringsAsFactors = FALSE)
  }))
  drivers <- info[info$role == "driver", c("dataset_id", "control_id")]
  arm <- merge(long, drivers, by = "dataset_id")
  control <- long
  names(control)[names(control) == "dataset_id"] <- "control_id"
  names(control)[names(control) == "value"] <- "value_control"
  out <- merge(arm, control, by = c("control_id", "method", "stratum", "metric"))
  names(out)[names(out) == "value"] <- "value_driver"
  out$difference <- out$value_driver - out$value_control
  out <- out[order(out$dataset_id, out$method, out$stratum, out$metric), c("dataset_id", "control_id", "method", "stratum",
                                                                          "metric", "value_driver", "value_control", "difference")]
  rownames(out) <- NULL
  out
}
