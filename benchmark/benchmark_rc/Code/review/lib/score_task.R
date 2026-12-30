# Score one simulated dataset against its recorded truth, for every fit on
# its planned roster. Failed fits receive the no-information answer in the
# common view. Missing records are counted separately. Sealed rows are refused.
# Rscript lib/score_task.R DATASET_FILE FIT_ROSTER [PILOT_SCORE_ROOT]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(2L, 3L))
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "lib", "methods.R"))
source(file.path(home, "lib", "scoring.R"))
source(file.path(home, "lib", "retrospective_sim.R"))
source(file.path(home, "sim", "sim_api.R"))
if (!nzchar(Sys.getenv("RVSIM_LIB"))) stop("score tasks require the prebuilt rvsim library")
rv_load_simulators()
rc <- Sys.getenv("RC_HOME")
paper <- new.env()
sys.source(file.path(rc, "Code", "paper", "R", "metrics_abm.R"), envir = paper)
stt <- rv_stt_env()

d <- readRDS(args[[1L]])
stopifnot(!is.null(d$split), d$split != "sealed")
out <- if (length(args) == 3L) args[[3L]] else file.path(home, "scores", "sim", "landscapes")
out <- file.path(out, d$set, paste0(d$dataset_id, ".rds"))
if (file.exists(out)) quit(save = "no")
started <- proc.time()[["elapsed"]]
roster <- utils::read.delim(args[[2L]], stringsAsFactors = FALSE)
roster <- roster[roster$dataset_id == d$dataset_id, ]
stopifnot(nrow(roster) > 0L, !anyDuplicated(roster[c("method", "beta")]))
landscape <- readRDS(file.path(home, "data", "sim", "design", "landscapes", paste0(d$landscape_id, ".rds")))
style <- rv_grf_style(d$simulator)
meta <- data.frame(dataset_id = d$dataset_id, pair_id = d$pair_id, simulator = d$simulator, set = d$set, design = d$design,
                   landscape_id = d$landscape_id, rate_condition = d$rate_condition, true_beta = d$beta)

common <- list()
paper_view <- list()
status <- list()
retro_fits <- list()
retro_meta <- list()
for (i in seq_len(nrow(roster))) {
  task <- roster[i, ]
  root <- file.path(task$out_root, task$set, sprintf("%s__b%s", task$method, format(task$beta, scientific = TRUE)), d$dataset_id)
  run_path <- file.path(root, "run.Rds")
  run <- if (file.exists(run_path)) readRDS(run_path) else list(status = "missing", message = NA_character_)
  pred_file <- file.path(root, "predictions.rds")
  pred <- if (identical(run$status, "ok") && file.exists(pred_file)) readRDS(pred_file) else NULL
  notes <- if (is.null(run$message)) NA_character_ else gsub("[\t\r\n]", " ", run$message)
  info <- cbind(meta, method = task$method, fit_beta = task$beta, fit_status = run$status)
  status[[i]] <- cbind(info, fit_message = notes, common_predictions = !is.null(pred))
  for (truth in c("positive", "clip")) {
    measures <- rv_score_common(d, landscape, pred, stt = stt, truth = truth)
    common[[length(common) + 1L]] <- cbind(info, truth = truth, measures)
  }
  minobs <- as.integer(strsplit(as.character(task$minobs), ";", fixed = TRUE)[[1L]])
  for (m in minobs) {
    dir <- file.path(root, paste0("minobs_", m))
    ls <- file.path(dir, "landscape.Rds")
    complete <- identical(run$status, "ok") && file.exists(ls)
    if (!complete) {
      paper_view[[length(paper_view) + 1L]] <- cbind(info, minobs = m, landscape_available = FALSE, n_k = NA_integer_)
      next
    }
    fit <- readRDS(ls)
    xy <- file.path(dir, "xval.Rds")
    cv <- if (file.exists(xy)) readRDS(xy) else NA_real_
    if (is.list(cv) && (is.null(cv$R2R) || length(cv$R2R) != 1L)) cv <- NA_real_
    f <- rv_fitness(landscape, as.character(fit$k), style)
    keep <- is.finite(f) & is.finite(fit$mean) & !is.na(fit$fq) & !is.na(fit$nn)
    score <- suppressWarnings(paper$landscape_scores(fit[keep, , drop = FALSE], f[keep], cv))
    paper_view[[length(paper_view) + 1L]] <- cbind(info, minobs = m, landscape_available = TRUE, n_k = sum(keep), score)
    boot <- file.path(dir, "bootstrap_res.Rds")
    if (m == 10L && d$set %in% c("U0", "U1", "U2") && file.exists(boot)) {
      model <- if (startsWith(task$method, "karst")) readRDS(file.path(root, "karst_fit.Rds")) else NULL
      retro_fits[[length(retro_fits) + 1L]] <- list(model = model, bootstrap = readRDS(boot))
      retro_meta[[length(retro_meta) + 1L]] <- cbind(info, minobs = m)
    }
  }
}
bind <- function(x) as.data.frame(data.table::rbindlist(x, fill = TRUE))
retro <- rv_retro_sim(d, retro_fits, bind(retro_meta))
elapsed <- proc.time()[["elapsed"]] - started
rv_save_atomic(list(common = bind(common), paper = bind(paper_view), fits = bind(status), retrospective = retro, seconds = elapsed,
                    peak_mb = rv_peak_mb()), out)
cat(sprintf("Scored %s, %d fit records in %.2f s (peak %.1f MB)\n", d$dataset_id, length(status), elapsed, rv_peak_mb()))
