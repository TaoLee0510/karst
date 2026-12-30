# Step `alfak_windows_score`: KARST scored on the windows that ALFA-K dev2's
# selection chose (same training start and end), with KARST's own minobs
# (its CV at that window) and with ALFA-K's minobs. Ported from the old
# alfak_windows/score.R; paths from the environment, the expected counts (44
# daughters, 35 windows) replaced by consistency checks, since the windows are
# re-selected from this round's seeded fits.
#
#   Rscript alfak_windows/score.R -
#
# Writes alfak_windows/:
#   aligned_daughters.tsv, aligned_summary.tsv   as before
#   windows.tsv        the windows chosen: index, window, minobs_alfak, day
#                      (read by native_full_population, shared_full_parent and
#                      link_c7; C7 links A1's KARST fit of each window)
#   tasks/nfp_abm.tsv  native_full_population ABM array: id, window_index,
#                      window, policy, seed (window fastest, then policy
#                      domain/full, then seed 1-5, as the old index rule)
#   tasks/sfp_windows.tsv  shared_full_parent prepare array: one row per window
#   tasks/sfp_sim.tsv  shared_full_parent simulate array: id, window_index,
#                      window, seed (window fastest, then seed 1-5)

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
source(file.path(F2C$code, "paper", "R", "select.R"))
step <- "alfak_windows_score"
inputs <- f2c_need(c(file.path(F2C$tables, c("salehi_scores.Rds", "ksets.Rds")), file.path(F2C$audit, "daughter_angles.tsv"),
                     file.path(F2C$aw, "observed_support.rds"), F2C$lineages, F2C$meta))
outputs <- c(file.path(F2C$aw, c("aligned_daughters.tsv", "aligned_summary.tsv", "windows.tsv")),
             file.path(F2C$tasks, c("nfp_abm.tsv", "sfp_windows.tsv", "sfp_sim.tsv")))
f2c_skip_if_done(step)

S <- f2c_salehi()
lin <- S$lin
meta <- S$meta
sc <- readRDS(inputs[1])
sc <- subset(sc, design == "ends" & method %in% c("alfak", "karst") & metric == "euclidean")
pts <- f2c_read_tsv(inputs[3])
pts <- pts[!is.na(pts$window_ALFAK), ]
support <- readRDS(inputs[4])
sets <- readRDS(inputs[2])
sets <- subset(sets, source == "salehi" & design == "ends" & method == "karst")
if (!nrow(pts)) stop("no ALFA-K-selected daughter in the audit", call. = FALSE)
if (anyDuplicated(pts$daughter_uid)) stop("a daughter appears twice in the audit", call. = FALSE)
per_window <- unique(pts[c("window_ALFAK", "minobs_ALFAK", "forecast_day", "parent_uid")])
if (anyDuplicated(per_window$window_ALFAK))
  stop("a window has two minobs, days or parents in the audit", call. = FALSE)

# Choose KARST's threshold by training CV at the prespecified ALFA-K window.
# Do not use held-out angles or require a positive CV when scoring the full cohort.
kcv <- unique(sc[sc$method == "karst" & sc$fi %in% pts$window_ALFAK & is.finite(sc$xv), c("fi", "min_obs", "xv")])
best <- select_by_cv(kcv, "fi", "min_obs", "xv")
if (!setequal(best$fi, pts$window_ALFAK) || anyDuplicated(best$fi))
  stop("KARST has no finite CV score at some ALFA-K windows: ",
       paste(setdiff(pts$window_ALFAK, best$fi), collapse = ", "), call. = FALSE)

score_one <- function(pt) {
  fi <- pt$window_ALFAK
  uid <- pt$daughter_uid
  ids <- lin[[fi]]$ids
  start <- meta[match(ids[1], meta$uid), ]
  if (utils::tail(ids, 1) != pt$parent_uid || !uid %in% lin[[fi]]$dec1)
    stop("daughter ", uid, " is not a daughter of the last passage of ", fi, call. = FALSE)
  edge <- S$edge_of(uid)
  counts <- S$counts(edge)
  stopifnot(identical(as.integer(S$edges[[edge]]$ids), as.integer(c(pt$parent_uid, uid))), ncol(counts) == 2L)
  lookup <- function(method, mo) {
    # For an identical window and threshold both methods have the same karyotype list.
    set_row <- sets[sets$dataset == fi & sets$minobs == as.character(mo), ]
    if (method == "alfak" && !(nrow(set_row) == 1L && isTRUE(set_row$same_k)))
      stop(fi, " minobs ", mo, ": ALFA-K and KARST lists differ or were not compared (ksets.Rds)", call. = FALSE)
    keep <- support[[paste(fi, mo, sep = "/")]]
    if (is.null(keep)) stop("no observed support for ", fi, "/", mo, call. = FALSE)
    x <- counts[rownames(counts) %in% keep, , drop = FALSE]
    stopifnot(all(colSums(x) > 0))
    coords <- do.call(rbind, lapply(strsplit(rownames(x), ".", fixed = TRUE), as.integer))
    freq <- sweep(x, 2, colSums(x), "/")
    change <- colSums(coords * (freq[, 2] - freq[, 1]))
    base <- sqrt(sum(change^2))
    p <- freq[freq[, 2] > 0, 2]
    entropy <- -sum(p * log(p))
    row <- sc[sc$method == method & sc$fi == fi & sc$min_obs == as.character(mo) &
                sc$tt == pt$forecast_day & is.finite(sc$angle), ]
    row <- row[abs(row$base - base) < 1e-7 & abs(row$entropy_true - entropy) < 1e-7, ]
    if (nrow(row) != 1L) stop(sprintf("%s %s minobs %s: %d score rows for daughter %s", fi, method, mo, nrow(row), uid),
                              call. = FALSE)
    stopifnot(as.character(row$test_treat) == meta$on_treatment[match(uid, meta$uid)])
    row
  }
  mo_a <- pt$minobs_ALFAK
  winner <- best[best$fi == fi, ]
  mo_k <- as.integer(winner$min_obs)
  ka <- lookup("karst", mo_a)
  ko <- if (mo_k == mo_a) ka else lookup("karst", mo_k)
  a <- lookup("alfak", mo_a)
  if (!(abs(a$angle - pt$plotted_angle_ALFAK) < 1e-7 && isTRUE(abs(ka$angle - pt$angle_KARST_on_ALFAK_selection) < 1e-7) &&
        abs(ko$xv - winner$xv) < 1e-10))
    stop("daughter ", uid, ": angles or CV differ from the audit", call. = FALSE)
  data.frame(parent_uid = pt$parent_uid, daughter_uid = uid, lineage = pt$group, window = fi,
             training_start = paste(start$datasetname, start$timepoint), training_end = pt$parent,
             daughter = pt$daughter, day = pt$forecast_day, minobs_alfak = mo_a, minobs_karst = mo_k,
             alfak_cv = a$xv, karst_cv_own = ko$xv, karst_cv_matched = ka$xv,
             alfak_angle = a$angle, karst_angle_own = ko$angle, karst_angle_matched = ka$angle,
             stringsAsFactors = FALSE)
}
result <- do.call(rbind, lapply(seq_len(nrow(pts)), function(i) score_one(pts[i, ])))
stopifnot(all(is.finite(as.matrix(result[c("alfak_angle", "karst_angle_own", "karst_angle_matched")]))))
result <- result[order(result$lineage, result$window, result$daughter_uid, method = "radix"), ]  # locale-independent
rownames(result) <- NULL

summarize <- function(x, policy, cohort, group) {
  k <- x[[paste0("karst_angle_", policy)]]
  a <- x$alfak_angle
  dif <- a - k
  data.frame(policy = policy, cohort = cohort, lineage = group, n = length(k), origins = length(unique(x$parent_uid)),
             median_karst = median(k), median_alfak = median(a), karst_below90 = sum(k < 90), alfak_below90 = sum(a < 90),
             karst_wins = sum(dif > 1e-8), alfak_wins = sum(dif < -1e-8), ties = sum(abs(dif) <= 1e-8),
             median_paired_alfak_minus_karst = median(dif),
             karst_median_of_lineage_medians = median(tapply(k, x$lineage, median)),
             alfak_median_of_lineage_medians = median(tapply(a, x$lineage, median)))
}
rows <- list()
for (policy in c("own", "matched")) {
  for (cohort in c("all_alfak_daughters", "also_karst_cv_positive")) {
    x <- if (cohort == "all_alfak_daughters") result else result[result[[paste0("karst_cv_", policy)]] > 0, ]
    if (!nrow(x)) next
    rows[[length(rows) + 1L]] <- summarize(x, policy, cohort, "All")
    rows <- c(rows, lapply(split(x, x$lineage), function(z) summarize(z, policy, cohort, z$lineage[1])))
  }
}
summary <- do.call(rbind, rows)

# The windows chosen and the array task tables of the later steps.
windows <- unique(result[c("window", "minobs_alfak", "day")])
if (anyDuplicated(windows$window)) stop("a window has two minobs or days", call. = FALSE)
windows <- data.frame(index = seq_len(nrow(windows)), windows, stringsAsFactors = FALSE)
rownames(windows) <- NULL
n <- nrow(windows)
grid_nfp <- expand.grid(window_index = seq_len(n), policy = c("domain", "full"), seed = F2C_ABM$seeds,
                        stringsAsFactors = FALSE)
nfp_tasks <- data.frame(id = seq_len(nrow(grid_nfp)), window_index = grid_nfp$window_index,
                        window = windows$window[grid_nfp$window_index], policy = grid_nfp$policy,
                        seed = grid_nfp$seed, stringsAsFactors = FALSE)
grid_sim <- expand.grid(window_index = seq_len(n), seed = F2C_ABM$seeds)
sim_tasks <- data.frame(id = seq_len(nrow(grid_sim)), window_index = grid_sim$window_index,
                        window = windows$window[grid_sim$window_index], seed = grid_sim$seed, stringsAsFactors = FALSE)

f2c_write_tsv(result, outputs[1])
f2c_write_tsv(summary, outputs[2])
f2c_write_tsv(windows, outputs[3])
f2c_write_tsv(nfp_tasks, outputs[4])
f2c_write_tsv(windows, outputs[5])
f2c_write_tsv(sim_tasks, outputs[6])
f2c_mark_done(step, inputs, outputs)
cat("daughters:", nrow(result), " windows:", n, " ABM tasks:", nrow(nfp_tasks), " simulations:", nrow(sim_tasks), "\n")
print(subset(summary, lineage == "All"), row.names = FALSE, digits = 4)
