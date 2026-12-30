# Step `nfp_abm` (array): one ABM forecast of KARST's native landscape for one
# window, map policy and seed, with alfakR dev2 f93b2d2's predict_evo() (the
# image's build, as Ver10). Ported from the old abm_one.R; the task row comes
# from alfak_windows/tasks/nfp_abm.tsv instead of an index formula over 35
# windows.
#
#   Rscript native_full_population/abm_one.R TASK_FILE ID RC_OUT
#     (Code/rc/hpc/submit_rc.sh; RC_OUT = native_full_population/abm_reps)
#
# Policies: "domain" = the fitted domain only (parent renormalised on it);
# "full" = the fitted domain, every observed parent karyotype and their viable
# one-copy neighbours (names(native$full)). Off-map offspring are discarded by
# the stock ABM. Writes abm_reps/rep_<id>.rds; a rerun keeps an existing one.

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
library(karst)
out_dir <- file.path(F2C$nfp, "abm_reps")
task <- f2c_task_row(commandArgs(TRUE), out_dir)
path <- file.path(out_dir, sprintf("rep_%03d.rds", task$id))
same <- function(x) identical(x$window, task$window) && identical(x$policy, task$policy) &&
  identical(as.integer(x$seed), as.integer(task$seed))
if (f2c_array_done(path, same)) quit(save = "no")
if (!file.exists(f2c_marker("nfp_forecast"))) stop("step nfp_forecast is not complete", call. = FALSE)

window <- task$window
policy <- task$policy
seed <- as.integer(task$seed)
stopifnot(policy %in% c("domain", "full"), seed %in% F2C_ABM$seeds)
windows <- f2c_read_tsv(file.path(F2C$aw, "windows.tsv"))
i <- match(window, windows$window)
if (is.na(i) || i != task$window_index) stop("task window not at its index in windows.tsv", call. = FALSE)
fit <- readRDS(f2c_need(F2C$nfp, "archived_inputs.rds"))[[window]]$karst
native <- readRDS(f2c_need(F2C$nfp, "native_forecasts.rds"))[[window]]
if (is.null(fit) || is.null(native)) stop("no archived fit or native forecast for ", window, call. = FALSE)
# The finite map is built exclusively from training and the observed parent.
keys <- fit$summary$karyotype
if (policy == "full") keys <- union(keys, names(native$full))
x0 <- setNames(numeric(length(keys)), keys)
keep <- intersect(names(native$parent), keys)
x0[keep] <- native$parent[keep]
if (policy == "full") stopifnot(sum(x0) == sum(native$parent))
x0 <- x0 / sum(x0)
divisor <- 2 * karst:::sparse_joint_self_probability(karst:::parse_karyotypes(keys), fit$data$beta) - 1
birth <- stats::predict(fit, keys)$fitness_mean / divisor
stopifnot(all(is.finite(birth)), all(birth > 0),
          max(abs(log(birth[seq_len(nrow(fit$summary))]) - fit$summary$log_birth_mean)) < 1e-10)
# The ABM draws from its own generator, seeded by abm_seed (1-5 as the
# original); the R stream is fixed too, for completeness.
rc_set_seed(sprintf("simulate/seed_%d", seed))
forecast <- alfakR::predict_evo(data.frame(k = keys, mean = birth), p = fit$data$beta, times = seq(0, windows$day[i]),
                                x0 = x0, prediction_type = "ABM", abm_pop_size = F2C_ABM$pop_size,
                                abm_max_pop = F2C_ABM$max_pop, abm_delta_t = F2C_ABM$delta_t,
                                abm_culling_survival = F2C_ABM$culling, abm_record_interval = F2C_ABM$record_interval,
                                abm_seed = seed)
p <- setNames(as.numeric(forecast[nrow(forecast), -1]), names(forecast)[-1])
stopifnot(forecast$time[nrow(forecast)] == windows$day[i], all(is.finite(p)), all(p >= 0), abs(sum(p) - 1) < 1e-8)
row <- list(window = window, policy = policy, seed = seed, freq = p[p > 0], n_keys = length(keys), max_rate = max(birth))
f2c_save_rds(row, path)
