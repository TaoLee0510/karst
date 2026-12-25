# P2 development aggregation (local; reads p2/dev/eval/*.rds, p2/dev/fit_status).
#   Rscript scripts/p2_dev_aggregate.R      (run in the run folder)
# Error: squared error of the relative prediction against the centred truth;
# averaged node -> dataset -> landscape -> lambda (equal weights), then the
# square root. alpha (0, 0.25, 0.5, 0.75, 1) is chosen on pseudo-D of the core
# datasets, leave one landscape out, ties (<= 1e-12) to the smaller alpha;
# the final alpha uses every landscape.
# Writes p2/dev/{node_groups,native_inventory,mask_folds,pseudo_nodes,lolo,
# native_rmse,direction,strata,stress,appendix,regression,timing}.tsv and
# p2/dev/verdict.json.
dir <- "p2/dev"
man <- utils::read.delim(file.path(dir, "dataset_manifest.tsv"), stringsAsFactors = FALSE)
ev <- lapply(list.files(file.path(dir, "eval"), pattern = "\\.rds$", full.names = TRUE), readRDS)
names(ev) <- vapply(ev, function(e) e$dataset_id, character(1))
lam <- function(w) as.numeric(sub("^w", "", w))
alphas <- c(0, 0.25, 0.5, 0.75, 1); cn <- sprintf("C%.2f", alphas)
ok <- ev[vapply(ev, function(e) identical(e$status, "ok"), logical(1))]

## ---- native nodes ----
NODES <- do.call(rbind, lapply(ok, function(e) {
  n <- e$nodes; n$dataset_id <- e$dataset_id; n$landscape_id <- e$landscape_id; n$lambda <- lam(e$wavelength_class)
  n$role <- e$role; n$scenario <- e$scenario; n
}))
rownames(NODES) <- NULL
utils::write.table(NODES[, c("dataset_id", "landscape_id", "lambda", "role", "scenario", "karyotype", "category",
                             "count_t0", "count_t1", "total", "presence", "shell", "reason")],
                   file.path(dir, "node_groups.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
inv <- do.call(rbind, lapply(ev, function(e) {
  n <- if (identical(e$status, "ok")) e$nodes else NULL
  cnt <- function(cat) if (is.null(n)) NA_integer_ else sum(n$category == cat)
  frac <- function(cat, col) if (is.null(n)) NA_real_ else sum(n[[col]][n$category == cat]) / sum(n[[col]])
  data.frame(dataset_id = e$dataset_id, landscape_id = e$landscape_id, lambda = lam(e$wavelength_class), role = e$role,
             status = e$status, n_major = cnt("major"), n_domain_minor = cnt("domain_minor"), n_D = cnt("D"),
             n_observed_trend = cnt("observed_trend"),
             n_D_corrected = if (is.null(n)) NA else sum(n$category == "D" & n$reason %in% ""),
             D_cells_t0 = frac("D", "count_t0"), D_cells_t1 = frac("D", "count_t1"),
             major_cells_t0 = frac("major", "count_t0"), major_cells_t1 = frac("major", "count_t1"),
             minor_cells_t0 = frac("domain_minor", "count_t0"), minor_cells_t1 = frac("domain_minor", "count_t1"),
             n_D_edges = if (is.null(e$edges)) 0L else sum(e$edges$cat_from == "D" | e$edges$cat_to == "D"),
             n_D_edges_scorable = if (is.null(e$edges)) 0L else sum((e$edges$cat_from == "D" | e$edges$cat_to == "D") & e$edges$dt != 0),
             stringsAsFactors = FALSE)
}))
utils::write.table(inv, file.path(dir, "native_inventory.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- hierarchical RMSE ----
rmse_h <- function(df, col) {
  df <- df[is.finite(df[[col]]) & is.finite(df$truth), ]
  if (!nrow(df)) return(NA_real_)
  df$se <- (df[[col]] - df$truth)^2
  a <- stats::aggregate(se ~ dataset_id + landscape_id + lambda, df, mean)
  b <- stats::aggregate(se ~ landscape_id + lambda, a, mean)
  c <- stats::aggregate(se ~ lambda, b, mean)
  sqrt(mean(c$se))
}
pick_alpha <- function(df) {
  v <- vapply(cn, function(c) rmse_h(df, c), numeric(1))
  list(alpha = alphas[which(v <= min(v) + 1e-12)[1]], rmse = v)
}

## ---- masks and pseudo-D (core) ----
MASK <- do.call(rbind, lapply(ok, function(e) if (is.null(e$masks)) NULL else
  cbind(dataset_id = e$dataset_id, landscape_id = e$landscape_id, lambda = lam(e$wavelength_class), e$masks)))
utils::write.table(MASK, file.path(dir, "mask_folds.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
PS <- do.call(rbind, lapply(ok, function(e) if (is.null(e$pseudo)) NULL else
  cbind(dataset_id = e$dataset_id, landscape_id = e$landscape_id, lambda = lam(e$wavelength_class), e$pseudo,
        stringsAsFactors = FALSE)))
utils::write.table(PS, file.path(dir, "pseudo_nodes.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
valid_ps <- if (is.null(PS)) PS else PS[is.finite(PS$B) & is.finite(PS$truth), ]
n_land_valid <- if (is.null(valid_ps)) 0L else length(unique(valid_ps$landscape_id))
n_lambda_valid <- if (is.null(valid_ps)) 0L else length(unique(valid_ps$lambda))

lands <- sort(unique(man$landscape_id[man$role == "core"]))
lolo <- do.call(rbind, lapply(lands, function(l) {
  tr <- valid_ps[valid_ps$landscape_id != l, ]; ho <- valid_ps[valid_ps$landscape_id == l, ]
  pa <- if (nrow(tr)) pick_alpha(tr) else list(alpha = NA, rmse = rep(NA, length(cn)))
  data.frame(held_out = l, lambda = lam(man$wavelength_class[match(l, man$landscape_id)]), alpha = pa$alpha,
             n_pseudo_held_out = nrow(ho),
             rmse_B_held_out = if (nrow(ho)) rmse_h(ho, "B") else NA,
             rmse_C_held_out = if (nrow(ho) && is.finite(pa$alpha)) rmse_h(ho, sprintf("C%.2f", pa$alpha)) else NA)
}))
final <- pick_alpha(valid_ps)
a_col <- sprintf("C%.2f", final$alpha)
n_corrected <- if (final$alpha > 0) sum(valid_ps$reason == "" & abs(valid_ps[[a_col]] - valid_ps$B) > 0) else 0L
utils::write.table(lolo, file.path(dir, "lolo.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- native D: RMSE and direction (core) ----
CORE <- NODES[NODES$role == "core", ]
Dn <- CORE[CORE$category == "D", ]
meth <- c("B", cn, "T", "Freq")
rm_tab <- function(df) data.frame(method = meth, rmse = vapply(meth, function(m) rmse_h(df, m), numeric(1)))
native <- rm_tab(Dn)
by_lambda <- do.call(rbind, lapply(sort(unique(Dn$lambda)), function(l) cbind(lambda = l, rm_tab(Dn[Dn$lambda == l, ]))))
other <- data.frame(group = c("major", "domain_minor", "all_d0_B", sprintf("all_d0_%s", a_col)),
                    rmse = c(rmse_h(CORE[CORE$category == "major", ], "B"), rmse_h(CORE[CORE$category == "domain_minor", ], "B"),
                             rmse_h(CORE, "B"), rmse_h(CORE, a_col)))
utils::write.table(rbind(cbind(lambda = "all", native), by_lambda), file.path(dir, "native_rmse.tsv"), sep = "\t",
                   quote = FALSE, row.names = FALSE)
utils::write.table(other, file.path(dir, "native_other_groups.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
strata <- do.call(rbind, lapply(list(
  total_1 = Dn$total == 1, total_2_4 = Dn$total >= 2 & Dn$total <= 4, total_ge5 = Dn$total >= 5,
  t0_only = Dn$presence == "t0_only", t1_only = Dn$presence == "t1_only", both = Dn$presence == "both"), function(u)
    data.frame(n = sum(u), B = rmse_h(Dn[u, ], "B"), C = rmse_h(Dn[u, ], a_col), T = rmse_h(Dn[u, ], "T"),
               Freq = rmse_h(Dn[u, ], "Freq"))))
strata$stratum <- rownames(strata)
utils::write.table(strata, file.path(dir, "strata.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

dir_score <- function(e, m) { dp <- e[[paste0("dp_", m)]]; dp[abs(dp) < 1e-12] <- 0
  ifelse(dp == 0, 0.5, as.numeric(sign(dp) == sign(e$dt))) }
direction_h <- function(edges, m) {
  edges <- edges[edges$dt != 0, ]
  if (!nrow(edges)) return(NA_real_)
  edges$s <- dir_score(edges, m)
  a <- stats::aggregate(s ~ dataset_id + landscape_id + lambda, edges, mean)
  b <- stats::aggregate(s ~ landscape_id + lambda, a, mean)
  c <- stats::aggregate(s ~ lambda, b, mean)
  mean(c$s)
}
EDGES <- do.call(rbind, lapply(ok, function(e) if (is.null(e$edges) || e$role != "core") NULL else
  cbind(dataset_id = e$dataset_id, landscape_id = e$landscape_id, lambda = lam(e$wavelength_class), e$edges,
        stringsAsFactors = FALSE)))
eD <- EDGES[EDGES$cat_from == "D" | EDGES$cat_to == "D", ]
dir_tab <- do.call(rbind, lapply(list(any_D = eD, D_D = eD[eD$cat_from == "D" & eD$cat_to == "D", ],
                                      D_domain = eD[xor(eD$cat_from == "D", eD$cat_to == "D") &
                                                      (eD$cat_from %in% c("major", "domain_minor") | eD$cat_to %in% c("major", "domain_minor")), ],
                                      all_d0 = EDGES), function(ed)
  data.frame(n_edges = nrow(ed), n_true_ties = sum(ed$dt == 0),
             n_pred_ties_B = sum(abs(ed$dp_B) < 1e-12 & ed$dt != 0),
             B = direction_h(ed, "B"), C = direction_h(ed, a_col), T = direction_h(ed, "T"), Freq = direction_h(ed, "Freq"))))
dir_tab$set <- rownames(dir_tab)
utils::write.table(dir_tab, file.path(dir, "direction.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- stress (reported only) ----
ST <- NODES[NODES$role == "stress" & NODES$category == "D", ]
stress <- do.call(rbind, lapply(split(ST, ST$scenario), function(d) data.frame(scenario = d$scenario[1], n_D = nrow(d),
  B = rmse_h(d, "B"), C = rmse_h(d, a_col), T = rmse_h(d, "T"), Freq = rmse_h(d, "Freq"))))
utils::write.table(stress, file.path(dir, "stress.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- regression, appendix, timing ----
reg <- do.call(rbind, lapply(ok, function(e) data.frame(dataset_id = e$dataset_id, level_error = e$regression$level_error,
  manual_B_vs_predict = e$regression$manual_B_vs_predict, C0_vs_B_all = e$regression$C0_vs_B_all,
  pred_reference = e$regression$pred_reference, nodes_non_D_identical = isTRUE(e$regression$nodes_non_D_identical))))
utils::write.table(reg, file.path(dir, "regression.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
regression_pass <- all(reg$level_error <= 1e-10, na.rm = TRUE) && all(reg$manual_B_vs_predict <= 1e-12, na.rm = TRUE) &&
  all(reg$C0_vs_B_all <= 1e-12) && all(reg$nodes_non_D_identical)
app <- do.call(rbind, lapply(ok, function(e) {
  if (!is.null(e$appendix$error)) return(NULL)
  do.call(rbind, lapply(c("B", a_col), function(m) { x <- e$appendix[[m]]$metrics
    if (is.null(x)) return(NULL); x <- x[, intersect(c("stratum", "n_nodes", "rmse", "rmse_zero"), names(x))]
    cbind(dataset_id = e$dataset_id, role = e$role, method = m, x) }))
}))
if (!is.null(app)) utils::write.table(stats::aggregate(cbind(rmse, rmse_zero) ~ role + method + stratum, app, mean),
                                      file.path(dir, "appendix.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
fsd <- file.path(dir, "fit_status")
fst <- do.call(rbind, lapply(list.files(fsd, full.names = TRUE), function(f) { s <- readRDS(f)
  data.frame(dataset_id = s$dataset_id, status = s$status, seconds = s$seconds, peak_mb = s$peak_mb) }))
timing <- data.frame(measure = c("fit_seconds_median", "fit_seconds_max", "fit_peak_mb_max", "candidate_seconds_median",
                                 "candidate_seconds_max", "mask_seconds_median", "mask_seconds_max"),
                     value = c(stats::median(fst$seconds), max(fst$seconds), max(fst$peak_mb, na.rm = TRUE),
                               stats::median(vapply(ok, function(e) e$candidate_seconds, numeric(1))),
                               max(vapply(ok, function(e) e$candidate_seconds, numeric(1))),
                               stats::median(MASK$seconds, na.rm = TRUE), max(MASK$seconds, na.rm = TRUE)))
utils::write.table(timing, file.path(dir, "timing.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- verdict ----
n_native_D <- nrow(Dn)
feasible <- n_land_valid >= 6 && n_lambda_valid >= 3 && n_corrected >= 1
rB <- native$rmse[native$method == "B"]; rC <- native$rmse[native$method == a_col]
verdict <- if (!regression_pass) "数值回归未通过，停止" else
  if (n_native_D == 0) "不可判定：开发集原生 D 为零" else
  if (!(n_land_valid >= 6 && n_lambda_valid >= 3)) "不可判定：遮挡开发支持不足" else
  if (final$alpha == 0) "保留 B（最优 α=0）" else
  if (n_corrected < 1) "不可判定：无节点获得非零修正" else
  if (!(is.finite(rC) && rC < rB)) "遮挡选择未迁移（原生 D 上无 RMSE 改善），不进入确认" else "通过开发条件"
out <- list(verdict = verdict, final_alpha = final$alpha, pseudo_rmse_by_alpha = as.list(stats::setNames(final$rmse, cn)),
            n_landscapes_with_pseudo = n_land_valid, n_lambda_with_pseudo = n_lambda_valid,
            n_pseudo_nodes = nrow(valid_ps), n_corrected_pseudo = n_corrected,
            n_native_D_core = n_native_D, native_rmse = as.list(stats::setNames(native$rmse, native$method)),
            native_ratio_C_over_B = rC / rB, regression_pass = regression_pass,
            masks = as.list(table(MASK$status)), fits = as.list(table(fst$status)))
writeLines(jsonlite::toJSON(out, auto_unbox = TRUE, pretty = TRUE, digits = 8), file.path(dir, "verdict.json"))
cat("P2 dev verdict:", verdict, "\n"); str(out[-1])
print(lolo); print(native); print(dir_tab); print(strata)
