# W3.1, exploratory, no fit: what the stored step-1 fits (HPC, read only) say about the P0 forms.
#
#   Rscript step3/design/probes/code/p0_offline.R
#
# Reads   results/step1/fits/tbd_base/{A0,A1}/*.rds, results/step1/fits/tbo/A0/*.rds (extracts only),
#         results/step1/analysis/all/datasets.tsv, the driver study's data set files (driver chromosome).
# Writes  step3/design/probes/out/p0_fits.tsv          one row per data set and fit (A0, A1)
#         step3/design/probes/out/p0_chromosomes.tsv   one row per data set, fit and chromosome
# Nothing is written outside step3/design/probes/out.
study <- normalizePath(".")
stopifnot(file.exists(file.path(study, "PLAN_Ver4.md")))
out_dir <- file.path(study, "step3", "design", "probes", "out")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
ds <- utils::read.delim(file.path(study, "results/step1/analysis/all/datasets.tsv"), stringsAsFactors = FALSE)
ds <- ds[ds$set %in% c("TB-D", "TB-O"), ]
const <- (log(0.01))^2 / (2 * 1.5^2)   # 4.712798: the constant of a "driver known" objective

# Gaussian approximation of the gain in log marginal likelihood when one coefficient's prior N(0, s0^2)
# is replaced by N(0, s1^2), from its posterior mean m and sd s under the prior s0 (scales held fixed).
approx_gain <- function(m, s, s0, s1 = 1) {
  p_like <- 1 / s^2 - 1 / s0^2
  ok <- is.finite(p_like) & p_like > 1e-8
  v <- ifelse(ok, 1 / p_like, NA_real_)
  ml <- ifelse(ok, m / (s^2 * p_like), NA_real_)
  g <- stats::dnorm(ml, 0, sqrt(v + s1^2), log = TRUE) - stats::dnorm(ml, 0, sqrt(v + s0^2), log = TRUE)
  list(gain = ifelse(ok, g, 0), z2 = ifelse(ok, ml^2 / v, 0), v = v, ml = ml)
}

one <- function(file, dataset_id, label) {
  x <- readRDS(file)
  if (!identical(x$status, "ok") || is.null(x$extract)) return(NULL)
  e <- x$extract
  co <- e$coefficients
  dos <- co[co$term == "dosage", ]
  cur <- co[co$term == "curvature", ]
  stopifnot(nrow(dos) == 22L, nrow(cur) == 22L, all(dos$chromosome == 1:22), all(cur$chromosome == 1:22))
  sc <- e$scales
  a_d <- approx_gain(dos$estimate, dos$se, sc[["dosage"]])
  a_c <- approx_gain(cur$estimate, cur$se, sc[["curvature"]])
  hp <- e$history_profile
  fit <- data.frame(dataset_id = dataset_id, label = label, convergence = e$convergence, history = e$history,
                    objective = e$objective, posterior_objective = e$posterior_objective,
                    sigma_dosage = sc[["dosage"]], sigma_curvature = sc[["curvature"]], sigma_residual = sc[["residual"]],
                    n_states = e$n_states, n_major = e$n_major, seconds = e$fit_seconds,
                    n_histories = if (is.data.frame(hp)) nrow(hp) else 1L, stringsAsFactors = FALSE)
  chr <- data.frame(dataset_id = dataset_id, label = label, chromosome = 1:22,
                    dosage = dos$estimate, dosage_se = dos$se, dosage_group = dos$group,
                    curvature = cur$estimate, curvature_se = cur$se,
                    gain_dosage = a_d$gain, gain_curvature = a_c$gain, z2_dosage = a_d$z2, z2_curvature = a_c$z2,
                    stringsAsFactors = FALSE)
  list(fit = fit, chr = chr)
}

fits <- list(); chrs <- list()
for (i in seq_len(nrow(ds))) {
  id <- ds$dataset_id[[i]]
  if (ds$set[[i]] == "TB-D") {
    files <- c(A0 = file.path(study, "results/step1/fits/tbd_base/A0", paste0(id, ".rds")),
               A1 = file.path(study, "results/step1/fits/tbd_base/A1", paste0(id, ".rds")))
  } else {
    files <- c(A0 = file.path(study, "results/step1/fits/tbo/A0", paste0(id, ".rds")))
  }
  for (label in names(files)) {
    if (!file.exists(files[[label]])) next
    r <- one(files[[label]], id, label)
    if (is.null(r)) next
    fits[[length(fits) + 1L]] <- r$fit
    chrs[[length(chrs) + 1L]] <- r$chr
  }
}
fits <- do.call(rbind, fits); chrs <- do.call(rbind, chrs)

# the driver of each TB-D driver data set (chromosome, direction, reference, effect)
drivers <- do.call(rbind, lapply(ds$dataset_id[ds$set == "TB-D" & ds$role == "driver"], function(id) {
  d <- readRDS(file.path(drv, "results/step1/datasets", paste0(id, ".rds")))
  data.frame(dataset_id = id, driver_chr = d$driver$chr[[1L]], driver_dir = d$driver$dir[[1L]],
             driver_ref = d$driver$ref[[1L]], driver_m = d$driver$m[[1L]], n_drivers = length(d$driver$chr),
             stringsAsFactors = FALSE)
}))
keep <- c("dataset_id", "set", "landscape_id", "timing", "arm", "effect", "role", "timepoint_label", "depth_label",
          "interval", "scenario", "scenario_class", "test", "major_unseen_t0", "absent_t1_class")
fits <- merge(fits, ds[keep], by = "dataset_id", all.x = TRUE)
fits <- merge(fits, drivers, by = "dataset_id", all.x = TRUE)
chrs <- merge(chrs, drivers[c("dataset_id", "driver_chr", "driver_dir")], by = "dataset_id", all.x = TRUE)
chrs$is_driver <- !is.na(chrs$driver_chr) & chrs$chromosome == chrs$driver_chr
chrs$gain <- chrs$gain_dosage + chrs$gain_curvature
utils::write.table(fits, file.path(out_dir, "p0_fits.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(chrs, file.path(out_dir, "p0_chromosomes.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("fits:", nrow(fits), " chromosome rows:", nrow(chrs), " constant:", format(const, digits = 8), "\n")
