# P2 freeze before the confirmation data exist: alpha, rules, seeds and the
# SHA-256 of every script and snapshot file the confirmation uses.
#   Rscript scripts/p2_freeze.R      (run in the run folder)
v <- jsonlite::fromJSON("p2/dev/verdict.json")
stopifnot(identical(v$verdict, "通过开发条件"))
files <- c("scripts/common.R", "scripts/p2_lib.R", "scripts/p2_fit.R", "scripts/p2_eval.R", "scripts/p2_confirm_generate.R",
           "scripts/p2_confirm_manifest.R", "scripts/p2_confirm_aggregate.R", "scripts/make_tasks_p2_confirm.R",
           "scripts/p2_seed_check.R", "tasks/p2_confirm_generate.tsv", "hpc/env.sh", "hpc/submit.sh", "hpc/array_task.sh",
           file.path("snapshot", "benchmark", "sparse_two_timepoint", c("config.R", "landscape.R", "generate.R", "score.R",
                                                                        "methods.R", "abm.cpp")),
           file.path("snapshot", "pkg", "R", "sparse-joint.R"))
sha <- vapply(files, function(f) sub(" .*$", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE)), character(1))
freeze <- list(
  frozen_at = format(Sys.time(), tz = "America/New_York", usetz = TRUE),
  alpha = v$final_alpha, alpha_grid = c(0, 0.25, 0.5, 0.75, 1),
  development = v[c("pseudo_rmse_by_alpha", "n_landscapes_with_pseudo", "n_lambda_with_pseudo", "n_pseudo_nodes",
                    "n_corrected_pseudo", "n_native_D_core", "native_rmse", "native_ratio_C_over_B")],
  candidate = "g_k = l0 + alpha (u_k - mean(u_R)); u = design columns of groups 1, 2 times trend$coefficients; rho = (2P_kk - 1) exp(g) - trend$reference$fitness",
  D = "observed (cells at either end), outside the domain, in fit$dropped, trend$observed_level present; from the unmasked full input",
  fallback = c("R_lt_5", "uR_no_variation", "u_outside_R (u_k outside [min u_R, max u_R])", "shell_gt_4", "nonfinite", "no_common_level"),
  truth = "stt_true_growth_rate(labels, dataset$truth) centred on the fit's majors weighted by their cells at both ends",
  primary = "RMSE on native D, node -> core dataset -> landscape -> lambda, sqrt; C_alpha / B",
  pass_line = c("core fit rate >= 0.95", "each lambda >= 10/20 landscapes with D and >= 5/20 with scorable edges",
                "RMSE ratio <= 0.95 and landscape-bootstrap 95% upper < 1", "direction difference > 0 and lower bound > 0",
                "numeric regression passes"),
  bootstrap = list(replicates = 2000, seed = 51122, unit = "landscape within lambda"),
  seeds = list(first = 276001, last = 276100, lambda_order = c(0.2, 0.4, 0.8, 1.2, 1.6), per_lambda = 20,
               dataset_seed = "landscape_seed %% 100000 * 1000 + 20 * patient + scenario number",
               scenarios = c(1:8, 11, 14), collision_check = "p2/freeze/seed_check.tsv"),
  platform = "HPC SIF cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2, lib karst_p1p2 (run build); generator checked bit-exact on macOS against the dev inputs (dev_L01); on HPC seeds and centroids identical, ABM draws differ (platform RNG)",
  sha256 = as.list(sha))
writeLines(jsonlite::toJSON(freeze, auto_unbox = TRUE, pretty = TRUE, digits = 10), "p2/freeze/freeze.json")
Sys.chmod(c("p2/freeze/freeze.json", "p2/freeze/seed_check.tsv", files[startsWith(files, "scripts/") | startsWith(files, "tasks/")]),
          mode = "0444")
cat("frozen alpha", v$final_alpha, "\n"); print(sha)
