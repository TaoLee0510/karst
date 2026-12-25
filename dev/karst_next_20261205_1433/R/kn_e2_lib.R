# kn_e2_lib.R -- shared pieces of the stage-2 method plug-ins (step E2). Pure functions; nothing here reads a data
# set, a population or a fit: the plug-ins get those through the runner (R/kn_run2_task.R) only.
#
# Needs, loaded by R/kn_e2_plugins.R before this file: R/kn_run2_lib.R (kn_run2_seed) and R/kn_run2_truth_lib.R
# (the copied one-step neighbour and scoring-node helpers kn_run2_stt_*).
#
# Copied pieces (originals not edited; sha256 of the originals on 2026-12-12; paths from the karst repository):
#   [L1] benchmark/benchmark_rc/Code/review/lib/methods.R e8b28448ae63624e5acab0e30e70743310203a33cc6cc7bda2f7d413753307ff
#        (rv_fit_method): the call forms of karst (fit_sparse_joint, as_alfak), alfak-dev and alfak-main, the prediction
#        rule at the nodes (table value, else kriging) -- see R/kn_e2_fit.R
#   [L2] benchmark/benchmark_rc/Code/expansion/forecast/30_forecast_task.R 1f3fc9c30c19ffc4afe12076214fbde5ba84001c17c9351af03f1dfdba02bc01
#        (predict_map, abm_seeds): the forecast engine call and the replicate seed formula -- see R/kn_e2_forecast.R
#   [L3] R/ALFA-K.R of the public repository https://github.com/Richard-Beck/alfakR at commit
#        4ad82b0c1a3a3d246222f4e910d79c51fededf61 (alfak-main), file sha256
#        09e262570f5dfa239d1a3f852a073a3321968b485a4e3b32861bf7d05f57b801 (git archive of that commit: tar sha256
#        9f147b9fc8fd271b0e3878a24972656937b3b3059aac0e3aad03ddccb4945298): the body of the internal fitKrig(), reused in
#        kn_e2_krig_main_predict() with the test set replaced by the requested karyotypes and only the mean kept (diff:
#        log/E2_work/fitKrig_diff.txt)
#   [L4] E1's fm_replicate_mean (R/kn_forecast_measures.R a8888dd0...): kn_e2_replicate_mean (equality tested)

KE2 <- list(
  version = "E2 Ver1",
  minobs = 10L,                         # the one minobs of every map and prediction (E1 1.1: "the one E2 fixes"; the expansion's value)
  n0 = 5e4, nb = 2e6,                   # the simulators' founders and cap (DESIGN 3.3; methods.R "other simulated designs")
  nboot_karst = 500L,                   # as the paper benchmark / review round: as_alfak(nboot = 500, correct_efflux = TRUE)
  nboot_alfak = 45L,                    # review round, "the simulators' other designs": alfak-dev 45; alfak-main's default 45
  d_cap = 2000L, cn_lo = 1L, cn_hi = 8L,  # E1 1.1 neighbour caps and copy-number range
  # the paper benchmark's forecast_abm (benchmark/benchmark_rc/Code/rc/dev_repo/benchmark/paper/R/config.R, bench_settings$forecast_abm)
  abm = list(abm_pop_size = 2e5, abm_max_pop = 2e7, abm_delta_t = 0.1, abm_culling_survival = 0.01, abm_record_interval = 10),
  eps = 0.01
)

# A defect of the plug-in or of the environment (wrong library, missing input): fails the task (exit 1), never a recorded outcome.
kn_e2_defect <- function(msg) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 1L)))

# Seeds. kn_run2_seed(key) is SHA-256 of "karst_next|<key>" (first 8 hex digits mod 2^31 - 1).
kn_e2_subseed <- function(seed_key, tag) kn_run2_seed(paste(seed_key, tag, sep = "|"))

# One-step neighbours (copy number >= 1, no upper bound) of the labels `ids`, not in `ids`: alfak_neighbours() of karst
# (R/alfak-compat.R) as a set. Uses the copied helper of the truth library.
kn_e2_neighbours <- function(ids) {
  if (!length(ids)) return(character(0))
  K <- kn_run2_stt_parse_karyotypes(ids)
  nb <- kn_run2_stt_one_step_neighbours(K, 1L, .Machine$integer.max)
  setdiff(kn_run2_stt_format_karyotypes(nb), ids)
}

# R_d of E1 1.1: F = karyotypes with a total count >= minobs over the training time points, N(F), N(N(F)).
kn_e2_Rd <- function(counts, minobs = KE2$minobs) {
  counts <- as.matrix(counts)
  fq <- rownames(counts)[rowSums(counts) >= minobs]
  if (!length(fq)) return(character(0))
  nn <- kn_e2_neighbours(fq)
  unique(c(fq, nn, kn_e2_neighbours(nn)))
}

# E1 1.1: U_d known from the counts alone = the parent, its neighbour set (2,000 one-step + 2,000 two-step, copy number 1 to 8,
# seed key E1|support|<data set id>) and R_d. `parent`: named counts at the cutoff (positive only).
kn_e2_support <- function(parent, counts, dataset_key) {
  P <- parent[parent > 0]
  nodes <- kn_run2_stt_scoring_nodes(cbind(P, P), KE2$cn_lo, KE2$cn_hi, KE2$d_cap, KE2$d_cap,
                                     seed = kn_run2_seed(paste0("E1|support|", dataset_key)))
  list(U = sort(unique(c(names(P), nodes$karyotype, kn_e2_Rd(counts)))), shell_sizes = attr(nodes, "shell_sizes"))
}

# [L4] mean over all replicates of the normalised replicate vectors (an extinct one, NULL, adds 0), then normalised.
kn_e2_on <- function(v, ks) { out <- stats::setNames(numeric(length(ks)), ks); if (length(v)) { hit <- intersect(names(v), ks); out[hit] <- v[hit] }; out }
kn_e2_replicate_mean <- function(replicates) {
  live <- Filter(function(r) !is.null(r) && sum(r) > 0, replicates)
  if (!length(live)) return(NULL)
  ks <- sort(unique(unlist(lapply(live, names))))
  m <- Reduce(`+`, lapply(live, function(r) kn_e2_on(r / sum(r), ks))) / length(replicates)
  m <- m[m > 0]
  m / sum(m)
}

# [L3] Kriging at karyotypes `kmat` (numeric matrix, one row per karyotype) for an alfak-main fit, which keeps no kriging object:
# the body of alfakR 4ad82b0's internal fitKrig() with the test set replaced by `kmat`. `fq_boot` is the fit's bootstrap_res.Rds.
# The bootstrap resampling and the Krig call are the build's own; the prediction is the mean over the `nboot` bootstrap fits.
kn_e2_krig_main_predict <- function(fq_boot, kmat, nboot, seed) {
  s2v <- function(s) as.numeric(unlist(strsplit(s, split = "[.]")))
  fboot <- cbind(fq_boot$final_fitness, fq_boot$nn_fitness)
  combined <- c(colnames(fq_boot$final_fitness), colnames(fq_boot$nn_fitness))
  if (!length(combined) || ncol(fboot) == 0L) return(rep(NA_real_, nrow(kmat)))
  ktrain <- do.call(rbind, lapply(combined, s2v))
  set.seed(seed)
  preds <- lapply(seq_len(nboot), function(b) {
    idx <- cbind(sample(1:nrow(fboot), ncol(fboot), replace = TRUE), 1:ncol(fboot))
    boot_f <- fboot[idx, drop = FALSE]
    if (ncol(fboot) == 1 && nrow(fboot) > 0) boot_f <- as.vector(boot_f[, 1]) else boot_f <- as.vector(boot_f)
    if (nrow(ktrain) < 2 || length(boot_f) < 2 || length(unique(boot_f)) < 2 || nrow(ktrain) != length(boot_f)) {
      warning("fitKrig: Insufficient or incompatible data for Kriging in bootstrap iteration. Returning NAs.")
      return(rep(NA_real_, nrow(kmat)))
    }
    fit_boot <- fields::Krig(ktrain, boot_f, cov.function = "stationary.cov", cov.args = list(Covariance = "Matern", smoothness = 1.5))
    as.numeric(stats::predict(fit_boot, kmat))
  })
  apply(do.call(cbind, preds), 1, mean, na.rm = TRUE)
}

# Reads the files an alfak build wrote into `dir` (the plug-in's own temporary folder, made by the runner).
# dev builds also write landscape_data.Rds (the kriging objects); main builds the bootstrap_res.Rds that kn_e2_krig_main_predict needs.
kn_e2_read_alfak <- function(dir, build) {
  list(landscape = readRDS(file.path(dir, "landscape.Rds")),
       krig = if (build == "alfak-dev" && file.exists(file.path(dir, "landscape_data.Rds"))) readRDS(file.path(dir, "landscape_data.Rds"))$mean else NULL,
       fq_boot = if (build == "alfak-main") readRDS(file.path(dir, "bootstrap_res.Rds")) else NULL)
}

# sha256 of a package's DESCRIPTION and R/<pkg>.rdb: which build is loaded (also the runner's default library hash)
kn_e2_build_id <- function(pkg) {
  d <- system.file("DESCRIPTION", package = pkg)
  if (!nzchar(d)) return(NA_character_)
  f <- c(d, system.file("R", paste0(pkg, ".rdb"), package = pkg)); f <- f[nzchar(f)]
  paste(vapply(f, function(x) digest::digest(file = x, algo = "sha256"), ""), collapse = ";")
}
kn_e2_build_info <- function(pkg) {
  d <- tryCatch(utils::packageDescription(pkg), error = function(e) NULL)
  list(package = pkg, version = if (is.null(d)) NA_character_ else d$Version,
       remote_sha = if (is.null(d) || is.null(d$RemoteSha)) NA_character_ else d$RemoteSha, build_id = kn_e2_build_id(pkg))
}

# The simulator code and library, loaded the way R/kn_task_common.R loads them (needed by the true-landscape references only).
# Called while the plug-in file is sourced, i.e. before the runner's second guard installation (rule 1).
kn_e2_load_sim <- function() {
  if (exists("rv_landscape_parts", mode = "function") && exists("rv_landscape_parts_cpp", mode = "function")) return(invisible(TRUE))
  code <- file.path(Sys.getenv("KN_STUDY"), "landscape", "code")
  Sys.setenv(ROUND_HOME = code)
  source(file.path(code, "sim", "sim_api.R"))
  source(file.path(code, "sim", "landscape", "kn_landscape.R"))
  rv_load_simulators()
  invisible(TRUE)
}

# E3 F5: the forecast engine must be alfak-dev's alfakR (f93b2d2): its alfak() has correct_efflux and landscape_data_output
# (alfak-main 4ad82b0 has neither). The fit plug-in tests the same signature. A wrong build is a defect (exit 1).
kn_e2_check_engine_build <- function() {
  fm <- names(formals(alfakR::alfak))
  if (!all(c("correct_efflux", "landscape_data_output") %in% fm))
    kn_e2_defect("the forecast engine must be alfak-dev's alfakR (f93b2d2); the loaded alfakR is the alfak-main build (put the image's alfakR first in R_LIBS)")
  invisible(TRUE)
}
