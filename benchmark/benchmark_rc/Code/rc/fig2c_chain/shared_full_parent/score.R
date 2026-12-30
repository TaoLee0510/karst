# Step `sfp_score`: the five-seed ensembles of the three rate maps and the
# full-parent Fig. 2c angles. Ported from the old score.R (which ran on the
# Mac after copying reps/ and window_audits/). Changes: paths; replicates
# found through alfak_windows/tasks/sfp_sim.tsv instead of an index formula;
# the expected counts (35 windows, 44 daughters) replaced by consistency
# checks; also writes fr_salehi_tasks.tsv, the task table of C4's fr_salehi
# for this selection (window, map), to be used instead of
# Code/rc/patch/forecast_rate/tasks/salehi.tsv (whose 35 rows are the old
# windows).
#
#   Rscript shared_full_parent/score.R -
#
# Writes shared_full_parent/: forecasts.rds, window_audit.tsv, stock_check.tsv,
# seed_sensitivity.tsv, daughter_angles.tsv, summary.tsv, fr_salehi_tasks.tsv.

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
step <- "sfp_score"
prior <- F2C$nfp
inputs <- f2c_need(c(file.path(F2C$tasks, c("sfp_windows.tsv", "sfp_sim.tsv")), file.path(F2C$aw, "aligned_daughters.tsv"),
                     file.path(prior, c("archived_inputs.rds", "daughter_angles.tsv")),
                     file.path(F2C$sfp, "stock_check.rds"), F2C$lineages))
out <- F2C$sfp
outputs <- file.path(out, c("forecasts.rds", "window_audit.tsv", "stock_check.tsv", "seed_sensitivity.tsv",
                            "daughter_angles.tsv", "summary.tsv", "fr_salehi_tasks.tsv"))
f2c_skip_if_done(step)

S <- f2c_salehi()
lineages <- S$lin
windows <- f2c_read_tsv(inputs[1])
sims <- f2c_read_tsv(inputs[2])
manifest <- f2c_read_tsv(inputs[3])
policies <- c("alfak", "karst_native", "karst_export")
seeds <- F2C_ABM$seeds
stopifnot(nrow(windows) > 0, nrow(manifest) > 0, !anyDuplicated(manifest$daughter_uid),
          setequal(manifest$window, windows$window), identical(windows$index, seq_len(nrow(windows))),
          nrow(sims) == nrow(windows) * length(seeds), identical(sims$id, seq_len(nrow(sims))))
audits <- do.call(rbind, lapply(windows$index, function(i)
  readRDS(f2c_need(out, "window_audits", sprintf("window_%02d.rds", i)))))
stopifnot(identical(windows$window, audits$window), all(audits$max_rounding_error <= 1e-5))
rep_path <- function(window_index, seed) {
  id <- sims$id[sims$window_index == window_index & sims$seed == seed]
  if (length(id) != 1L) stop("no unique simulation task for window ", window_index, " seed ", seed, call. = FALSE)
  f2c_need(out, "reps", sprintf("rep_%03d.rds", id))
}
centre <- f2c_centre
norm <- f2c_norm
angle <- f2c_angle
stock <- readRDS(inputs[6])
check <- readRDS(rep_path(stock$i, stock$seed))
stopifnot(stock$window == check$window, stock$seed == check$seed)
stock_error <- vapply(policies, function(m) {
  p <- stock$freq[[m]]
  q <- check$endpoint[[m]]
  stopifnot(setequal(names(p), names(q)))
  max(abs(p - q[names(p)]))
}, numeric(1))
if (!all(stock_error < 1e-12)) stop("the compiled loader differs from the stock simulator: ",
                                    paste(names(stock_error), signif(stock_error, 3), collapse = ", "), call. = FALSE)
stock_tab <- data.frame(window = stock$window, seed = stock$seed, method = policies,
                        max_abs_frequency_error = unname(stock_error))
ensemble <- list()
audits$max_daily_alfak_replay_error <- NA_real_
for (i in seq_len(nrow(windows))) {
  w <- windows[i, ]
  reps <- lapply(seeds, function(seed) {
    r <- readRDS(rep_path(w$index, seed))
    stopifnot(r$window == w$window, r$day == w$day, r$seed == seed,
              r$alfak_max_daily_replay_error < 1e-12, setequal(names(r$endpoint), policies))
    r
  })
  audits$max_daily_alfak_replay_error[i] <- max(vapply(reps, `[[`, numeric(1), "alfak_max_daily_replay_error"))
  ensemble[[w$window]] <- lapply(setNames(policies, policies), function(m) {
    ps <- lapply(reps, function(r) r$endpoint[[m]])
    stopifnot(all(vapply(ps, function(p) all(p > 0) && abs(sum(p) - 1) < 1e-10, logical(1))))
    labs <- unique(unlist(lapply(ps, names), use.names = FALSE))
    p <- setNames(numeric(length(labs)), labs)
    for (v in ps) p[names(v)] <- p[names(v)] + v / length(ps)
    c_by_seed <- vapply(ps, centre, numeric(22))
    stopifnot(abs(sum(p) - 1) < 1e-10, max(abs(centre(p) - rowMeans(c_by_seed))) < 1e-10)
    list(mean_freq = p, centroid = centre(p), per_seed = c_by_seed)
  })
}
arch <- readRDS(inputs[4])
previous <- f2c_read_tsv(inputs[5])
scores <- lapply(seq_len(nrow(manifest)), function(i) {
  r <- manifest[i, ]
  edge <- S$edge_of(r$daughter_uid)
  w <- windows[match(r$window, windows$window), ]
  a <- audits[match(r$window, audits$window), ]
  stopifnot(!is.na(edge), identical(as.integer(S$edges[[edge]]$ids), as.integer(c(r$parent_uid, r$daughter_uid))),
            utils::tail(lineages[[r$window]]$ids, 1) == r$parent_uid,
            r$daughter_uid %in% lineages[[r$window]]$dec1, r$day == w$day, r$minobs_alfak == w$minobs_alfak)
  obs <- S$counts(edge)
  parent <- obs[obs[, 1] > 0, 1]
  training <- arch[[r$window]]$karst$data$counts[, 2]
  training <- training[training > 0]
  stopifnot(setequal(names(parent), names(training)), all(parent[names(training)] == training),
            sum(parent) == a$parent_cells, length(parent) == a$parent_types)
  p <- centre(parent)
  observed <- centre(obs[, 2]) - p
  preds <- ensemble[[r$window]]
  ans <- r[c("parent_uid", "daughter_uid", "lineage", "window", "training_start", "training_end", "daughter", "day",
             "minobs_alfak")]
  ans$n_parent <- sum(parent)
  ans$n_daughter <- sum(obs[, 2])
  ans$common_states <- a$keys
  ans$fit_verdict <- a$fit_verdict
  ans$parent_share_alfak_extrapolated <- a$parent_share_alfak_extrapolated
  ans$observed_change_length <- norm(observed)
  for (m in policies) {
    v <- preds[[m]]$centroid - p
    ans[[paste0(m, "_angle")]] <- angle(v, observed)
    ans[[paste0(m, "_change_length")]] <- norm(v)
  }
  old <- previous[match(r$daughter_uid, previous$daughter_uid), ]
  stopifnot(old$window == r$window, abs(old$observed_length - norm(observed)) < 1e-8)
  ans$previous_alfak_list_start_angle <- old$alfak
  ans$previous_karst_export_list_start_angle <- old$karst_export_full_score
  ans$previous_karst_native_full_start_smaller_map_angle <- old$karst_abm_full
  sensitivity <- data.frame(daughter_uid = r$daughter_uid, dropped_seed = seeds)
  for (m in policies) {
    seed_centers <- preds[[m]]$per_seed
    sensitivity[[m]] <- vapply(seq_along(seeds), function(drop)
      angle(rowMeans(seed_centers[, -drop, drop = FALSE]) - p, observed), numeric(1))
  }
  list(row = ans, sensitivity = sensitivity)
})
x <- do.call(rbind, lapply(scores, `[[`, "row"))
loo <- do.call(rbind, lapply(scores, `[[`, "sensitivity"))
seed_summary <- do.call(rbind, lapply(split(loo, loo$dropped_seed), function(s)
  data.frame(dropped_seed = s$dropped_seed[1], n = nrow(s), karst_native_wins = sum(s$karst_native < s$alfak - 1e-8),
             karst_export_wins = sum(s$karst_export < s$alfak - 1e-8), median_karst_native = median(s$karst_native),
             median_karst_export = median(s$karst_export), median_alfak = median(s$alfak))))
for (m in policies[-1]) {
  gap <- x$alfak_angle - x[[paste0(m, "_angle")]]
  x[[paste0("alfak_minus_", m)]] <- gap
  x[[paste0(m, "_vs_alfak_winner")]] <- ifelse(abs(gap) <= 1e-8, "Tie", ifelse(gap > 0, "KARST", "ALFA-K"))
}
groups <- c(list(All = x, SA609 = x[x$lineage == "SA609", ], Other = x[x$lineage != "SA609", ],
                 Converged = x[x$fit_verdict == "converged", ]),
            split(x[x$lineage != "SA609", ], x$lineage[x$lineage != "SA609"]))
groups <- groups[vapply(groups, nrow, integer(1)) > 0]
summ <- do.call(rbind, lapply(policies[-1], function(m) do.call(rbind, lapply(names(groups), function(g) {
  z <- groups[[g]]
  k <- z[[paste0(m, "_angle")]]
  a <- z$alfak_angle
  gap <- a - k
  data.frame(karst_scale = m, group = g, daughters = nrow(z), parents = length(unique(z$parent_uid)),
             median_karst = median(k), median_alfak = median(a), karst_lt90 = sum(k < 90), alfak_lt90 = sum(a < 90),
             karst_wins = sum(gap > 1e-8), alfak_wins = sum(gap < -1e-8), ties = sum(abs(gap) <= 1e-8),
             median_paired_alfak_minus_karst = median(gap))
}))))
fr_tasks <- data.frame(window = windows$window, map = file.path(out, "maps", sprintf("map_%02d.rds", windows$index)),
                       stringsAsFactors = FALSE)
stopifnot(all(file.exists(fr_tasks$map)))

f2c_save_rds(ensemble, outputs[1])
f2c_write_tsv(audits, outputs[2])
f2c_write_tsv(stock_tab, outputs[3])
f2c_write_tsv(seed_summary, outputs[4])
f2c_write_tsv(x, outputs[5])
f2c_write_tsv(summ, outputs[6])
f2c_write_tsv(fr_tasks, outputs[7])
f2c_mark_done(step, inputs, outputs)
print(subset(summ, group %in% c("All", "SA609", "Other", "Converged")), row.names = FALSE, digits = 4)
