# Part E, steps E7-E8: the forecasts from one start visit of one population, and their
# scores, for the arms of the given families (one array task).
#
#   Rscript expansion/forecast/30_forecast_task.R TRAJECTORY_ID START_DAY FAMILIES [ARM_IDS]
#     FAMILIES  semicolon-separated arm families of schedules/arms.tsv, e.g. "rolling"
#     ARM_IDS   optional, semicolon-separated: only these arms (pilots, tests); the output name
#               then ends in __arms_<first 8 hex of the list's sha256>
#                                                                       (cwd ROUND_HOME)
# Reads  BENCH_HOME/Results/expansion/schedules/{arms,targets,fits}.tsv
#        BENCH_HOME/Results/expansion/observations/<simulator>/<id>.rds   (drawn counts)
#        BENCH_HOME/Results/expansion/populations/<simulator>/truth/<id>.rds (truth, passages)
#        BENCH_HOME/Results/expansion/fits/<simulator>/<id>/<fit_id>/     (run.Rds, minobs_10/landscape.Rds)
# Writes BENCH_HOME/Results/expansion/scores/<simulator>/<id>/start_<day>__<families>.rds (+ .prov.tsv):
#   scores  one row per arm x kind x target x method (methods of the arm's input, and the
#           references): start and target day, elapsed days, passages between them, message,
#           start_share (share of the start's cells on the method's karyotypes), support size,
#           and against the true target population: log_score (mean log probability per cell,
#           forecast mixed with a uniform distribution over the common support, eps 0.01),
#           log_gain (minus persistence's), coverage (share of the target's cells on karyotypes
#           the forecast gives positive mass), w1, angle, overlap; against the drawn 1,000-cell
#           target sample: log_score_sample, log_gain_sample
#   fits    the status of every fit used
# Design (PLAN_E E7, E8; stage-1 audit of E5-E8):
#   - every arm at this start starts from the same 1,000-cell draw (shared origin and
#     persistence); kinds forecast / interpolation / retrospective come from targets.tsv
#   - one engine (D2 a): alfak-dev predict_evo, prediction_type "ABM", the paper benchmark's
#     forecast_abm settings, 5 replicates; replicate i's abm_seed is keyed by identity
#     (population, start, i) and shared by every method and reference at this start
#   - the common support of this start, independent of any fit: the start's karyotypes and
#     up to 2,000 one-step and 2,000 two-step neighbours (the own benchmark's scoring-node
#     rule, identity seed), plus every fitted map of every input at this start. The true-
#     landscape and neutral-spread references run on it; every arm's scores at a target use
#     it plus the target's true and drawn karyotypes (target-only states)
#   - a failed fit gives rows with its reason; a fit not run yet, a fit made for another input
#     or method, or a fit/observation made from other inputs (md5) stops the task
# Sealed trajectories are refused until the sealed split is opened.
args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% 3:4) stop("usage: 30_forecast_task.R TRAJECTORY_ID START_DAY FAMILIES [ARM_IDS]", call. = FALSE)
id <- args[[1L]]; start_day <- as.numeric(args[[2L]]); families <- strsplit(args[[3L]], ";", fixed = TRUE)[[1]]
arm_ids <- if (length(args) == 4L) strsplit(args[[4L]], ";", fixed = TRUE)[[1]] else NULL
stopifnot(Sys.getenv("ALFAK", "dev") == "dev", is.finite(start_day))
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
ex_require_rvsim()
source(file.path(P$home, "lib", "methods.R"))
source(file.path(P$home, "lib", "scoring.R"))
source(file.path(P$home, "sim", "sim_api.R"))
source(file.path(P$home, "lib", "sim_wasserstein.R"))
source(file.path(P$home, "wp2_realdata", "wp2_lib.R"))
wp2_source_paper()
rv_load_simulators()
fs <- bench_settings$forecast_abm
EPS <- 0.01
REPS <- 5L
DEPTH <- 1000L

sch <- file.path(P$ex, "schedules")
sch_files <- file.path(sch, c("arms.tsv", "targets.tsv", "fits.tsv"))
read <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, colClasses = c(days = "character", depths = "character"))
arms <- read(sch_files[1]); fits <- read(sch_files[3])
targets <- utils::read.delim(sch_files[2], stringsAsFactors = FALSE)
if (!all(families %in% arms$family)) stop("unknown arm family: ", paste(setdiff(families, arms$family), collapse = ", "))
arms <- arms[arms$family %in% families, ]
if (!is.null(arm_ids)) {
  if (!all(arm_ids %in% arms$arm_id)) stop("unknown arm: ", paste(setdiff(arm_ids, arms$arm_id), collapse = ", "))
  arms <- arms[arms$arm_id %in% arm_ids, ]
}
J <- targets[targets$arm_id %in% arms$arm_id & targets$start_day == start_day, ]
if (!nrow(J)) stop("no target of these arms starts on day ", start_day, call. = FALSE)
J$input_id <- arms$input_id[match(J$arm_id, arms$arm_id)]

obs_file <- list.files(file.path(P$ex, "observations"), pattern = paste0("^", id, "[.]rds$"), recursive = TRUE,
                       full.names = TRUE)
if (length(obs_file) != 1L) stop("observations of ", id, " not found", call. = FALSE)
obs <- readRDS(obs_file)
if (obs$split == "sealed" && Sys.getenv("EX_SEALED_OPEN") != "1") stop("sealed trajectory: the sealed split is not open")
truth_file <- file.path(P$populations, obs$simulator, "truth", paste0(id, ".rds"))
if (!identical(unname(tools::md5sum(truth_file)), obs$truth_md5)) stop("observations were drawn from another truth file")
obs_md5 <- unname(tools::md5sum(obs_file))
suffix <- if (is.null(arm_ids)) "" else paste0("__arms_", substr(rc_sha256(paste(sort(arm_ids), collapse = ";")), 1, 8))
out <- file.path(P$ex, "scores", obs$simulator, id,
                 sprintf("start_%s__%s%s.rds", format(start_day, scientific = FALSE, trim = TRUE),
                         paste(families, collapse = "_"), suffix))
if (file.exists(out) && file.exists(paste0(out, ".prov.tsv"))) { cat("exists:", out, "\n"); quit(status = 0L) }
truth <- readRDS(truth_file)
land <- truth$landscape
style <- rv_grf_style(obs$simulator)
key_of <- function(day, depth) sprintf("%s|%d", format(day, scientific = FALSE, trim = TRUE), depth)
started <- proc.time()[["elapsed"]]

# --- the fits of the inputs at this start ---------------------------------------------------
fit_rows <- fits[fits$input_id %in% unique(J$input_id), ]
fit_dir <- function(fid) file.path(P$ex, "fits", obs$simulator, id, fid)
fit_status <- do.call(rbind, lapply(seq_len(nrow(fit_rows)), function(i) {
  run_file <- file.path(fit_dir(fit_rows$fit_id[i]), "run.Rds")
  if (!file.exists(run_file)) stop("fit not run yet: ", fit_dir(fit_rows$fit_id[i]), call. = FALSE)
  r <- readRDS(run_file)
  x <- r$settings$expansion
  if (is.null(x) || !identical(x$input_id, fit_rows$input_id[i]) || !identical(x$method_label, fit_rows$method[i]))
    stop("fit ", fit_rows$fit_id[i], " was made for another input or method", call. = FALSE)
  if (!identical(x$observations_md5, obs_md5)) stop("fit ", fit_rows$fit_id[i], " was made from other observations", call. = FALSE)
  data.frame(fit_id = fit_rows$fit_id[i], input_id = fit_rows$input_id[i], method = fit_rows$method[i],
             status = r$status, message = if (is.null(r$message) || is.na(r$message)) "" else r$message,
             stringsAsFactors = FALSE)
}))
map_of <- function(fid) {
  st <- fit_status[fit_status$fit_id == fid, ]
  file <- file.path(fit_dir(fid), "minobs_10", "landscape.Rds")
  if (!identical(st$status, "ok")) return(paste("fit failed:", st$message))
  if (!file.exists(file)) return("fit has no minobs_10 landscape")
  m <- readRDS(file)[c("k", "mean")]
  if (!nrow(m) || any(!is.finite(m$mean)) || anyDuplicated(m$k)) return("landscape empty or not finite")
  m
}
maps <- stats::setNames(lapply(fit_rows$fit_id, map_of), fit_rows$fit_id)

# --- start, common support, references --------------------------------------------------------
positive <- function(x) x[x > 0]
start <- obs$counts[[key_of(start_day, DEPTH)]]
passages_between <- function(a, b) sum(truth$passages$day > a & truth$passages$day <= b)
save_result <- function(scores) {
  scores <- as.data.frame(scores)
  if (nrow(scores)) {
    scores$elapsed_days <- scores$target_day - scores$start_day
    scores$passages_elapsed <- mapply(passages_between, scores$start_day, scores$target_day)
    scores <- cbind(trajectory_id = id, simulator = obs$simulator, condition_id = obs$condition_id, scores)
  }
  res <- list(scores = scores, fits = fit_status, families = families, start_day = start_day, eps = EPS,
              reps = REPS, forecast_abm = fs, seconds = proc.time()[["elapsed"]] - started, peak_mb = rv_peak_mb())
  ex_prov(out, c(sch_files, obs_file, truth_file))
  rv_save_atomic(res, out)
  cat(sprintf("%s start %s %s: %d score rows, %d fits (%d failed), %.0f s\n", id, start_day,
              paste(families, collapse = ";"), nrow(scores), nrow(fit_status), sum(fit_status$status != "ok"), res$seconds))
}
if (is.null(start) || !length(positive(start))) {
  save_result(data.frame(J[, c("arm_id", "kind", "start_day", "target_day")], method = "all",
                         message = "no observed start (extinct)", stringsAsFactors = FALSE))
  quit(status = 0L)
}
start <- positive(start)
nodes <- rv_stt_env()$stt_scoring_nodes(cbind(start, start), min_cn = 1L, max_cn = 8L, d1_cap = 2000L, d2_cap = 2000L,
                                        seed = rc_seed_of(paste("expansion_support", id, start_day, sep = "|")))
fitted_k <- unlist(lapply(maps[vapply(maps, is.data.frame, logical(1))], `[[`, "k"), use.names = FALSE)
support <- sort(unique(c(names(start), as.character(nodes$karyotype), as.character(fitted_k))))
truth_map <- data.frame(k = support, mean = rv_fitness(land, support, style))
truth_map <- truth_map[is.finite(truth_map$mean) & rv_viable(land, truth_map$k), ]
x <- wp2_on(start, truth_map$k)
f0 <- sum(x * truth_map$mean) / sum(x)
references <- list(true_landscape = truth_map,
                   neutral_spread = if (is.finite(f0) && f0 > 0) transform(truth_map, mean = f0) else
                     "the start's mean true fitness is not positive")

abm_seeds <- vapply(seq_len(REPS), function(i)
  as.integer(rc_seed_of(paste("expansion_forecast_abm", id, start_day, i, sep = "|")) %% 2147483646L + 1L), integer(1))
predict_map <- function(map, days) {
  x0 <- wp2_on(start, as.character(map$k))
  if (sum(x0) <= 0) stop("start unavailable on landscape")
  x0 <- x0 / sum(x0)
  reps <- lapply(seq_len(REPS), function(i) {
    z <- suppressMessages(alfakR::predict_evo(map, 5e-5, c(0, days), x0, prediction_type = "ABM",
                                               abm_pop_size = fs$abm_pop_size, abm_max_pop = fs$abm_max_pop,
                                               abm_delta_t = fs$abm_delta_t, abm_culling_survival = fs$abm_culling_survival,
                                               abm_record_interval = fs$abm_record_interval, abm_seed = abm_seeds[i]))
    t <- match(days, z$time)
    if (anyNA(t)) stop("forecast omitted a requested day")
    k <- match(map$k, names(z))
    r <- matrix(0, nrow = length(days), ncol = nrow(map), dimnames = list(NULL, map$k))
    r[, !is.na(k)] <- as.matrix(z[t, k[!is.na(k)], drop = FALSE])
    r
  })
  row <- Reduce(`+`, reps) / length(reps)
  norm <- rowSums(row)
  row / ifelse(norm > 0, norm, NA_real_)
}
run_forecast <- function(map, days) {
  if (is.character(map)) return(list(fit = simpleError(map), share = NA_real_, days = days))
  list(fit = tryCatch(predict_map(map, round(days - start_day, 6)), error = identity),
       share = sum(start[names(start) %in% map$k]) / sum(start), days = days)
}

# --- forecasts: the references once, each fit once (all its target days) ------------------
all_days <- sort(unique(J$target_day))
ref_pred <- lapply(references, run_forecast, days = all_days)
fit_pred <- lapply(fit_rows$fit_id, function(fid)
  run_forecast(maps[[fid]], sort(unique(J$target_day[J$input_id == fit_rows$input_id[fit_rows$fit_id == fid]]))))
names(fit_pred) <- fit_rows$fit_id

# --- scores ------------------------------------------------------------------------------------
metrics <- function(y, q, cn, q0) {
  if (is.null(q)) return(c(log_score = NA_real_, coverage = NA_real_, w1 = NA_real_, angle = NA_real_, overlap = NA_real_))
  y <- y / sum(y)
  c(log_score = wp2_loglik(y, q, EPS), coverage = sum(y[q > 0]),
    w1 = tryCatch(rv_sim_w1(cn, y, q), error = function(e) NA_real_),
    angle = wp2_angle(wp2_mean_cn(cn, y) - wp2_mean_cn(cn, q0), wp2_mean_cn(cn, q) - wp2_mean_cn(cn, q0)),
    overlap = sum(pmin(y, q)))
}
pick <- function(p, day, ks) {
  if (inherits(p$fit, "error")) return(list(q = NULL, message = conditionMessage(p$fit)))
  i <- match(day, p$days)
  if (anyNA(p$fit[i, ])) return(list(q = NULL, message = "no positive population"))
  list(q = wp2_on(p$fit[i, ], ks), message = "ok")
}
rows <- list()
for (day in all_days) {
  actual_pop <- truth$snapshots[[as.character(day)]]
  Jd <- J[J$target_day == day, ]
  if (is.null(actual_pop) || !length(positive(actual_pop))) {
    rows[[length(rows) + 1L]] <- data.frame(Jd[, c("arm_id", "kind", "start_day", "target_day")], method = "all",
                                            message = "no true population at the target (extinct)")
    next
  }
  sample_t <- obs$counts[[key_of(day, DEPTH)]]
  ks <- sort(unique(c(support, names(positive(actual_pop)), names(sample_t))))
  cn <- wp2_s2m(ks)
  q0 <- wp2_on(start / sum(start), ks)
  actual <- wp2_on(actual_pop, ks)
  drawn <- if (is.null(sample_t)) NULL else wp2_on(sample_t, ks)
  base <- metrics(actual, q0, cn, q0)
  base_s <- if (is.null(drawn)) NA_real_ else wp2_loglik(drawn, q0, EPS)
  one <- function(name, q, message, share) {
    v <- metrics(actual, q, cn, q0)
    ls <- if (is.null(q) || is.null(drawn)) NA_real_ else wp2_loglik(drawn, q, EPS)
    data.frame(method = name, message = message, start_share = share, support_size = length(ks),
               log_score = v[["log_score"]], log_gain = v[["log_score"]] - base[["log_score"]], coverage = v[["coverage"]],
               w1 = v[["w1"]], angle = v[["angle"]], overlap = v[["overlap"]], log_score_sample = ls,
               log_gain_sample = ls - base_s, stringsAsFactors = FALSE)
  }
  ref_rows <- do.call(rbind, c(list(one("no_change", q0, "ok", 1)), lapply(names(ref_pred), function(m) {
    s <- pick(ref_pred[[m]], day, ks); one(m, s$q, s$message, ref_pred[[m]]$share)
  })))
  for (j in seq_len(nrow(Jd))) {
    fids <- fit_rows$fit_id[fit_rows$input_id == Jd$input_id[j]]
    meth_rows <- do.call(rbind, lapply(fids, function(fid) {
      s <- pick(fit_pred[[fid]], day, ks)
      one(fit_rows$method[fit_rows$fit_id == fid], s$q, s$message, fit_pred[[fid]]$share)
    }))
    rows[[length(rows) + 1L]] <- cbind(Jd[j, c("arm_id", "kind", "start_day", "target_day")],
                                       rbind(ref_rows, meth_rows), row.names = NULL)
  }
}
save_result(data.table::rbindlist(rows, fill = TRUE))
