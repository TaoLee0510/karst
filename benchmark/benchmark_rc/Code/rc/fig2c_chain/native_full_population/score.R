# Step `nfp_score`: full-population angles of KARST's native forecasts, ABM
# forecasts and archived export against ALFA-K's archived forecast. Ported
# from the old score.R. Changes: paths; the expected counts (44 daughters, 35
# windows) replaced by consistency checks; the ABM forecasts are required
# (the old script scored without them when abm_forecasts.rds was absent).
#
#   Rscript native_full_population/score.R -
#
# Writes native_full_population/daughter_angles.tsv and summary.tsv.

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
library(karst)
step <- "nfp_score"
inputs <- f2c_need(c(file.path(F2C$aw, c("aligned_daughters.tsv", "observed_support.rds")),
                     file.path(F2C$audit, "daughter_angles.tsv"),
                     file.path(F2C$nfp, c("archived_inputs.rds", "native_forecasts.rds", "abm_forecasts.rds")),
                     F2C$lineages))
outputs <- file.path(F2C$nfp, c("daughter_angles.tsv", "summary.tsv"))
f2c_skip_if_done(step)

S <- f2c_salehi()
lin <- S$lin
pts <- f2c_read_tsv(inputs[1])
support <- readRDS(inputs[2])
legacy <- f2c_read_tsv(inputs[3])
archive <- readRDS(inputs[4])
forecasts <- readRDS(inputs[5])
simulations <- readRDS(inputs[6])
stopifnot(nrow(pts) > 0, !anyDuplicated(pts$daughter_uid))
stopifnot(setequal(names(forecasts), pts$window), setequal(names(archive), pts$window),
          setequal(names(simulations), pts$window))
centre <- f2c_centre
norm <- f2c_norm
angle <- f2c_angle
positive <- function(x) x[x > 0]
same_counts <- function(a, b) {
  a <- positive(a)
  b <- positive(b)
  setequal(names(a), names(b)) && all(a == b[names(a)])
}
rows <- lapply(seq_len(nrow(pts)), function(i) {
  r <- pts[i, ]
  edge <- S$edge_of(r$daughter_uid)
  stopifnot(!is.na(edge), identical(as.integer(S$edges[[edge]]$ids), as.integer(c(r$parent_uid, r$daughter_uid))),
            r$daughter_uid %in% lin[[r$window]]$dec1, utils::tail(lin[[r$window]]$ids, 1) == r$parent_uid)
  obs <- S$counts(edge)
  tr <- S$counts(r$window)
  save <- archive[[r$window]]
  k <- forecasts[[r$window]]
  stopifnot(same_counts(k$parent, obs[, 1]), same_counts(tr[, 1], save$karst$data$counts[, 1]),
            same_counts(tr[, ncol(tr)], k$parent))
  p <- centre(obs[, 1])
  observed <- centre(obs[, 2]) - p
  a <- centre(save$alfak) - p
  native <- centre(k$full) - p
  restrict <- centre(k$domain_only) - p
  exported <- centre(save$karst_export) - p
  domain <- save$karst$summary$karyotype
  prev <- legacy[match(r$daughter_uid, legacy$daughter_uid), ]
  if (!(identical(prev$window_ALFAK, r$window) && abs(angle(a, observed) - prev$full_population_angle_ALFAK) < 1e-7))
    stop("daughter ", r$daughter_uid, ": ALFA-K's full-population angle differs from the audit", call. = FALSE)
  list_mask <- rownames(obs) %in% support[[paste(r$window, r$minobs_alfak, sep = "/")]]
  domain_mask <- rownames(obs) %in% domain
  list_parent <- centre(obs[list_mask, 1])
  list_observed <- centre(obs[list_mask, 2]) - list_parent
  stopifnot(abs(angle(centre(save$alfak) - list_parent, list_observed) - r$alfak_angle) < 1e-7,
            abs(angle(centre(save$karst_export) - list_parent, list_observed) - r$karst_angle_matched) < 1e-7)
  mask_only <- function(mask) {
    delta <- centre(obs[mask, 1]) - p
    if (norm(delta) < 1e-12) return(NA_real_)
    angle(delta, observed)
  }
  stopifnot(abs(sum(obs[list_mask, 1]) / sum(obs[, 1]) - prev$parent_fraction_in_list_ALFAK) < 1e-10)
  row <- data.frame(r[c("parent_uid", "daughter_uid", "lineage", "window", "training_start", "training_end", "daughter",
                        "day", "minobs_alfak")],
    train_interval_days = k$train_interval_days, fit_verdict = save$karst$diagnostics$optimisation$status,
    n_parent = sum(obs[, 1]), n_daughter = sum(obs[, 2]),
    parent_share_fitted = k$n_covered_parent / sum(obs[, 1]),
    daughter_share_fitted = sum(obs[rownames(obs) %in% domain, 2]) / sum(obs[, 2]),
    parent_share_alfak_list = prev$parent_fraction_in_list_ALFAK, daughter_share_alfak_list = prev$daughter_fraction_in_list_ALFAK,
    alfak = angle(a, observed), karst_native_full = angle(native, observed), karst_native_domain = angle(restrict, observed),
    karst_export_full_score = angle(exported, observed), alfak_list_score = r$alfak_angle,
    karst_export_list_score = r$karst_angle_matched,
    observed_length = norm(observed), karst_native_length = norm(native), alfak_length = norm(a),
    native_forecast_fraction_outside_domain = sum(k$full[!names(k$full) %in% domain]),
    alfak_parent_projection_only = mask_only(list_mask), karst_parent_projection_only = mask_only(domain_mask),
    native_domain_kernel_check = k$kernel_max_abs_error, stringsAsFactors = FALSE)
  batch <- simulations[[r$window]]
  row$karst_abm_full <- angle(centre(batch$full) - p, observed)
  row$karst_abm_domain <- angle(centre(batch$domain) - p, observed)
  row
})
result <- do.call(rbind, rows)
stopifnot(all(nzchar(result$fit_verdict)))
strategies <- c(karst_abm_full = "alfak", karst_abm_domain = "alfak", karst_native_full = "alfak",
                karst_native_domain = "alfak", karst_export_full_score = "alfak",
                karst_export_list_score = "alfak_list_score")
stats <- function(z, strategy, group) {
  k <- z[[strategy]]
  a <- z[[strategies[[strategy]]]]
  stopifnot(all(is.finite(c(k, a))))
  data.frame(strategy = strategy, group = group, n = length(k), windows = length(unique(z$window)),
             karst_median = median(k), alfak_median = median(a), karst_lt90 = sum(k < 90), alfak_lt90 = sum(a < 90),
             karst_wins = sum(a - k > 1e-8), alfak_wins = sum(k - a > 1e-8), ties = sum(abs(k - a) <= 1e-8),
             median_paired_alfak_minus_karst = median(a - k))
}
groups <- c(list(All = result, Other = result[result$lineage != "SA609", ],
                 Excluding_nonconverged = result[result$fit_verdict != "not converged", ]), split(result, result$lineage))
groups <- groups[vapply(groups, nrow, integer(1)) > 0]
stats_tab <- do.call(rbind, lapply(names(strategies), function(s)
  do.call(rbind, lapply(names(groups), function(g) stats(groups[[g]], s, g)))))
f2c_write_tsv(result, outputs[1])
f2c_write_tsv(stats_tab, outputs[2])
f2c_mark_done(step, inputs, outputs)
print(subset(stats_tab, group %in% c("All", "SA609", "Other")), row.names = FALSE, digits = 4)
