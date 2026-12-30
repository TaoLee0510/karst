# Step `sfp_prepare` (array, one task per window): the shared karyotype list
# E of a window, the full-parent initial allocation and the three rate maps
# (ALFA-K, KARST native, KARST on the export scale). Ported from the old
# prepare.R; the task row comes from alfak_windows/tasks/sfp_windows.tsv; the
# extended-list helper is Code/rc/paper/R/align.R (byte-identical to the old
# folder's align.R); hashes by rc_sha256 (Code/common/repro.R).
#
#   Rscript shared_full_parent/prepare.R TASK_FILE ID RC_OUT
#     (Code/rc/hpc/submit_rc.sh; RC_OUT = shared_full_parent/maps)
#
# Reads A1's round (fits/salehi/<window>/ends/{alfak,karst}/minobs_<m>/) and
# A4's version B (align_karst/fits/salehi/<window>/ends/{alfak,karst}/
# minobs_<m>/landscape.Rds). Writes maps/map_<index>.rds (uncompressed) and
# window_audits/window_<index>.rds; a rerun keeps a window whose two files
# exist. Deterministic (largest-remainder allocation, no random draws).

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
source(file.path(F2C$code, "paper", "R", "align.R"), local = TRUE)
library(karst)
w <- f2c_task_row(commandArgs(TRUE), file.path(F2C$sfp, "maps"))
i <- w$index
map_path <- file.path(F2C$sfp, "maps", sprintf("map_%02d.rds", i))
audit_path <- file.path(F2C$sfp, "window_audits", sprintf("window_%02d.rds", i))
same <- function(x) identical(x$window, w$window) && identical(as.integer(x$minobs), as.integer(w$minobs_alfak))
if (f2c_array_done(map_path, same) && f2c_array_done(audit_path, same)) quit(save = "no")

base <- file.path(F2C$fits, w$window, "ends")
tag <- paste0("minobs_", w$minobs_alfak)
aligned <- file.path(F2C$align_fits, w$window, "ends")
raw_a <- readRDS(f2c_need(base, "alfak", tag, "landscape.Rds"))
raw_k <- readRDS(f2c_need(base, "karst", tag, "landscape.Rds"))
fit <- readRDS(f2c_need(base, "karst", tag, "karst_fit.Rds"))
a <- readRDS(f2c_need(aligned, "alfak", tag, "landscape.Rds"))
k_archive <- readRDS(f2c_need(aligned, "karst", tag, "landscape.Rds"))
keys <- a$k
stopifnot(inherits(fit, "karst_sparse_joint_fit"), !anyDuplicated(keys), identical(keys, k_archive$k),
          identical(a$dist, k_archive$dist), setequal(raw_a$k, raw_k$k), fit$data$beta == F2C_ABM$pm)
yi <- readRDS(f2c_need(F2C$inputs, paste0(w$window, ".Rds")))
counts <- yi$x[, c(1L, ncol(yi$x)), drop = FALSE]
counts <- counts[rowSums(counts) > 0, , drop = FALSE]
stopifnot(setequal(rownames(counts), rownames(fit$data$counts)),
          all(counts[rownames(fit$data$counts), ] == fit$data$counts))
# The deterministic, training-only E construction (align_list(), R/align.R).
expected <- align_list(counts)
stopifnot(identical(keys, expected$E), identical(a$dist, expected$dist))
idx_a <- match(raw_a$k, keys)
idx_k <- match(raw_k$k, keys)
stopifnot(!anyNA(idx_a), all(a$source[idx_a] == "landscape"),
          all(a$source[-idx_a] == "kriging"), all(is.finite(a$mean)), all(a$mean[idx_a] == raw_a$mean))
parent_counts <- counts[counts[, 2] > 0, 2]
stopifnot(all(names(parent_counts) %in% keys))
x0 <- setNames(numeric(length(keys)), keys)
x0[names(parent_counts)] <- parent_counts / sum(parent_counts)
allocated <- unlist(alfakR:::prepare_abm_initial_population(x0, F2C_ABM$pop_size), use.names = TRUE)
stopifnot(setequal(names(allocated), names(parent_counts)), sum(allocated) == F2C_ABM$pop_size)
# Obtain native rates directly, and the relative fitness needed for the export-scale control.
fit_scale <- rel <- divisor <- numeric(length(keys))
for (j in split(seq_along(keys), ceiling(seq_along(keys) / 15000L))) {
  p <- predict(fit, keys[j])
  dv <- 2 * karst:::sparse_joint_self_probability(karst:::parse_karyotypes(keys[j]), fit$data$beta) - 1
  stopifnot(all(dv > 0), identical(p$karyotype, keys[j]))
  fit_scale[j] <- p$fitness_mean / dv
  rel[j] <- p$relative_fitness
  divisor[j] <- dv
}
levels <- raw_k$mean * divisor[idx_k] - rel[idx_k]
level <- median(levels)
export_rate <- (rel + level) / divisor
stopifnot(all(is.finite(fit_scale)), all(fit_scale > 0), all(is.finite(export_rate)),
          max(abs(levels - level)) < 1e-7, max(abs(export_rate[idx_k] - raw_k$mean)) < 1e-7)
on <- match(fit$summary$karyotype, keys)
present <- !is.na(on)
stopifnot(any(present), max(abs(log(fit_scale[on[present]]) - fit$summary$log_birth_mean[present])) < 1e-10)
# Preserve exactly the saved numbers on the original support.
export_rate[idx_k] <- raw_k$mean
z <- list(window = w$window, day = w$day, minobs = w$minobs_alfak, keys = keys,
          allocated = allocated, parent_counts = parent_counts, alfak = a$mean,
          karst_native = fit_scale, karst_export = export_rate)
audit <- data.frame(window = w$window, day = w$day, minobs = w$minobs_alfak, keys = length(keys),
                    both_training_observed = nrow(counts), parent_types = length(parent_counts),
                    parent_cells = sum(parent_counts),
                    alfak_export_types = length(idx_a), alfak_extrapolated = sum(a$source == "kriging"),
                    parent_share_alfak_extrapolated = sum(x0[a$source == "kriging"]),
                    max_rounding_error = max(abs(allocated / F2C_ABM$pop_size - x0[names(allocated)])),
                    seed_population_hash = f2c_hash(paste(names(allocated), allocated)),
                    key_hash = f2c_hash(keys), export_level = level,
                    expr_export_check = max(abs(levels - level)),
                    archived_export_scale_difference = max(abs(k_archive$mean - export_rate)),
                    max_karst_rate = max(fit_scale), max_alfak_rate = max(a$mean),
                    fit_verdict = fit$diagnostics$optimisation$status, stringsAsFactors = FALSE)
f2c_save_rds(z, map_path, compress = FALSE)
f2c_save_rds(audit, audit_path)
