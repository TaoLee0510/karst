# WP2, step 15: one forecast-and-score task = one fit (trajectory, design,
# method, minobs). Array task, ALFAK=dev (the forecaster is alfak-dev's).
#
#   Rscript wp2_realdata/15_forecast_score.R TRAJECTORY DESIGN METHOD MINOBS [PILOT_ROWS_DIR]
#
# Reads WP2_OUT/scores/wp2/{inputs,descendants,between}.tsv (step 10), the
# fit's support file WP2_OUT/scores/wp2/supports/<trajectory>__m<m>.rds
# (step 13), the fit (landscape.Rds, bootstrap_res.Rds, KARST's
# karst_fit.Rds; read only) and the Salehi inputs.
# Writes WP2_OUT/scores/wp2/rows/<trajectory>__<design>__<method>__m<m>.rds:
# list(task, status, t2, fc, t3, levels, seconds, peak_mb). Skips a task
# whose file exists.
#
# One forecaster for every method (PLAN.md, section 2): alfakR::predict_evo()
# of alfak-dev in ABM mode with the paper's Salehi settings
# (bench_settings$forecast_salehi: population 1e5, delta_t 0.1, culling
# survival 0.01, record interval 10 steps = 1 day; abm_max_pop = nb = 1e7;
# missegregation 5e-5), 5 replicates with seeds 1-5, averaged; only the
# landscape differs. Every forecast is paired with a "neutral spread"
# forecast: the same forecaster, start, karyotypes, seeds and rate, with every
# fitness equal to the start-weighted mean fitness of the fit's landscape
# (the population divides as fast as under the fit at the start; only
# missegregation moves it).
#
# Scores are on the common support of the trajectory and minobs (step 13:
# the union of the observed karyotypes and every fit's landscape). A forecast is zero outside its own
# landscape. For a scored passage with counts y on the support:
#   ll_<x>_e2, _e3   mean log-likelihood per cell of y under x, mixed with a
#                    uniform distribution over the support (weight 0.01,
#                    0.001); x = fc (the fit's forecast), ns (neutral spread),
#                    nc (no change: the start passage's frequencies)
#   w_<x>            Wasserstein distance from x to y
#   noise            Wasserstein distance between two random halves of y
#
# T2 (retrospective fit, every fit): the frequencies of the frequent
#   karyotypes at the fit's own time points (ends: first and last passage;
#   all: every passage), renormalised among the scored karyotypes, against
#   the observed ones. Sets: "own" (the fit's frequent karyotypes) and
#   "common" (step 13's t2 set of the design). Sources: "model" = KARST's
#   expected composition (karst_fit.Rds summary, expected_t<j>; none at a
#   time point the fit dropped), alfak's projection; "projection" = for every
#   method, alfak's projection as the paper's Supp. Fig. 2d-e code
#   (benchmark/paper/scripts/example_abm.R): each bootstrap replicate's
#   frequencies at time 0 and fitness, x0 exp(f t) at the passage's day,
#   renormalised, median over replicates, renormalised. Scores: log score per
#   cell (e2, e3), mean absolute error and total variation of the
#   frequencies; "no change" = the first fitted passage's frequencies.
# T4-T6 (forecasts from the trajectory's last passage, every fit): every
#   descendant passage with counts within four levels of the parent links
#   (step 10), scored at its day ahead. At depth 1 also the paper's metrics
#   at the paper's evaluation day (15; 25 in SA906 and SA039, as 03/04):
#   angle between the predicted and the observed change of the mean copy
#   numbers (Fig. 2c), Wasserstein distance of the forecast from the parent
#   (pred0, Fig. 2d's prediction) and from the daughter (pred), of the parent
#   from the daughter (base), win = pred < base (Fig. 2e-f). At a fork (two
#   or more daughters with counts), each daughter is also scored under each
#   of its sisters' frequencies (the data's own reference; mean over sisters).
# T3 (left-out passages in between; "ends" fits of trajectories of 3 or more
#   passages): forecasts from the first passage, scored at every passage in
#   between at its day; no change = the first passage's frequencies.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(4L, 5L))
traj <- args[[1L]]; design <- args[[2L]]; method <- args[[3L]]; minobs <- as.numeric(args[[4L]])
source(file.path(Sys.getenv("ROUND_HOME"), "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
rows_dir <- if (length(args) == 5L) args[[5L]] else file.path(paths$scores, "rows")
out_file <- file.path(rows_dir, sprintf("%s__%s__%s__m%s.rds", traj, design, method, minobs))
if (file.exists(out_file)) quit(save = "no")
wp2_source_paper(paths)
started <- proc.time()[["elapsed"]]
reps <- as.integer(Sys.getenv("WP2_REPS", "5"))  # 5; fewer only in local tests of the code
fs <- bench_settings$forecast_salehi
d <- wp2_read_data(paths)
tr <- utils::read.delim(file.path(paths$scores, "inputs.tsv"), stringsAsFactors = FALSE)
tr <- tr[tr$traj == traj, ]
if (nrow(tr) != 1L) stop("unknown trajectory ", traj)
loc <- wp2_fit_location(traj, design, method, minobs, tr$passages, paths)
task <- list(traj = traj, design = design, method = method, minobs = minobs, source = loc$source, dir = loc$dir,
             reps = reps, host = Sys.info()[["nodename"]], alfakR = tryCatch(find.package("alfakR"), error = function(e) NA))
seconds <- c(t2 = NA, forecast = NA, neutral = NA, score = NA, t3 = NA)
done <- function(status, ...) {
  res <- c(list(task = task, status = status), list(...))
  res$seconds <- c(seconds, total = proc.time()[["elapsed"]] - started)
  res$peak_mb <- wp2_peak_mb()
  wp2_save_atomic(res, out_file)
  cat(sprintf("%s %s %s m%s: %s in %.0f s, peak %.0f MB\n", traj, design, method, minobs, paste(status, collapse = "; "),
              res$seconds[["total"]], res$peak_mb))
  quit(save = "no")
}
st <- wp2_fit_status(loc)
if (st$status != "ok") done(paste("no fit:", st$status))
sup <- readRDS(file.path(paths$scores, "supports", sprintf("%s__m%s.rds", traj, minobs)))
ks <- sup$k
Ks <- wp2_s2m(ks)
yi <- wp2_input(traj, paths)
X <- as.matrix(yi$x)
storage.mode(X) <- "double"
day_abs <- as.numeric(colnames(X)) * yi$dt
n <- ncol(X)
train <- if (design == "ends") c(1L, n) else seq_len(n)
lscape <- readRDS(file.path(loc$dir, "landscape.Rds"))
k <- as.character(lscape$k)
fit_f <- stats::setNames(as.numeric(lscape$mean), k)
bres <- readRDS(file.path(loc$dir, "bootstrap_res.Rds"))
kfit <- if (startsWith(method, "karst")) readRDS(file.path(loc$dir, "karst_fit.Rds")) else NULL
status <- character(0)

## T2: retrospective fit -------------------------------------------------------------
t0 <- proc.time()[["elapsed"]]
projection <- function(s, days) {
  x0 <- bres$final_frequencies; ff <- bres$final_fitness
  idx <- match(s, colnames(x0))
  sapply(days, function(t) {
    l <- log(x0[, idx, drop = FALSE]) + ff[, idx, drop = FALSE] * t
    l <- l - apply(l, 1L, max)
    p <- exp(l)
    p <- p / rowSums(p)
    v <- apply(p, 2L, stats::median, na.rm = TRUE)
    v / sum(v)
  })
}
expected <- function(s) {
  S <- kfit$summary
  sapply(seq_along(train), function(q) {
    col <- paste0("expected_t", q - 1L)
    if (!col %in% names(S)) return(rep(NA_real_, length(s)))
    v <- S[[col]][match(s, S$karyotype)]
    v[is.finite(v) & v < 0] <- NA_real_
    if (!all(is.finite(v)) || sum(v) <= 0) return(rep(NA_real_, length(s)))
    v / sum(v)
  })
}
fq_own <- colnames(bres$final_frequencies)
domain <- if (is.null(kfit)) fq_own else as.character(kfit$summary$karyotype)
# (set, source) -> karyotypes; KARST's expected composition exists in its
# model domain only, so its own "model" set is its frequent karyotypes there
t2_sets <- list(c("own", "projection"), c("own", "model"), c("common", "projection"), c("common", "model"))
t2 <- list()
for (ss in t2_sets) {
  set <- ss[1L]; src <- ss[2L]
  s <- if (set == "own") fq_own else sup$t2[[design]]
  if (src == "model") s <- intersect(s, domain)
  if (length(s) < 2L || !all(s %in% fq_own)) next
  P <- if (src == "model" && !is.null(kfit)) matrix(expected(s), nrow = length(s)) else
    matrix(projection(s, day_abs[train]), nrow = length(s))
  Y <- matrix(0, length(s), length(train))
  hit <- match(s, rownames(X))
  Y[!is.na(hit), ] <- X[hit[!is.na(hit)], train, drop = FALSE]
  y1 <- Y[, 1L] / sum(Y[, 1L])
  for (q in seq_along(train)) {
    p <- P[, q]
    y <- Y[, q]
    if (sum(y) <= 0) next
    yf <- y / sum(y)
    role <- if (q == 1L) "first" else if (q == length(train)) "last" else "in between"
    t2[[length(t2) + 1L]] <- data.frame(
      set = set, source = src, column = train[q], role = role, day = day_abs[train[q]],
      days_from_first = day_abs[train[q]] - day_abs[1L], n_k = length(s), cells = sum(y), cells_all = sum(X[, train[q]]),
      dropped = all(is.na(p)),
      ll_e2 = wp2_loglik(y, p, 1e-2), ll_e3 = wp2_loglik(y, p, 1e-3), mae = mean(abs(p - yf)),
      tvd = 0.5 * sum(abs(p - yf)), ll_nc_e2 = wp2_loglik(y, y1, 1e-2), ll_nc_e3 = wp2_loglik(y, y1, 1e-3),
      mae_nc = mean(abs(y1 - yf)), tvd_nc = 0.5 * sum(abs(y1 - yf)), stringsAsFactors = FALSE)
  }
}
t2 <- if (length(t2)) do.call(rbind, t2) else NULL
seconds[["t2"]] <- proc.time()[["elapsed"]] - t0

## Forecasts ------------------------------------------------------------------------
# Average of `reps` ABM replicates at the days asked for, on the fit's
# karyotypes (rows: days).
forecast <- function(fitness, x0, days) {
  ls <- data.frame(k = k, mean = fitness, stringsAsFactors = FALSE)
  horizon <- max(days)
  out <- NULL
  for (rep in seq_len(reps)) {
    y <- suppressMessages(alfakR::predict_evo(lscape = ls, p = wp2_pm, times = seq(0, horizon, by = 1), x0 = x0,
                                              prediction_type = "ABM", abm_pop_size = fs$abm_pop_size,
                                              abm_delta_t = fs$abm_delta_t, abm_max_pop = wp2_nb,
                                              abm_record_interval = fs$abm_record_interval,
                                              abm_culling_survival = fs$abm_culling_survival, abm_seed = rep))
    idx <- vapply(days, function(dd) which.min(abs(y$time - dd)), integer(1))
    m <- as.matrix(y[idx, -1, drop = FALSE])
    m <- m[, match(k, colnames(m)), drop = FALSE]
    m[is.na(m)] <- 0
    out <- if (is.null(out)) m / reps else out + m / reps
  }
  rownames(out) <- days
  colnames(out) <- k
  out
}
# start on the fit's karyotypes, normalised; NULL when no cell is there
start_on_k <- function(v) {
  x0 <- stats::setNames(numeric(length(k)), k)
  hit <- intersect(names(v)[v > 0], k)
  x0[hit] <- v[hit]
  if (sum(x0) <= 0) NULL else x0 / sum(x0)
}
# forecast and neutral spread from a start, at the days; errors recorded
run_pair <- function(x0, days, part) {
  level <- sum(x0 * fit_f)
  res <- list(level = level, fc = NULL, ns = NULL, msg = character(0))
  if (!all(is.finite(fit_f))) { res$msg <- c(res$msg, paste(part, "landscape has non-finite fitness")); return(res) }
  t <- proc.time()[["elapsed"]]
  res$fc <- tryCatch(forecast(fit_f, x0, days), error = function(e) { res$msg <<- c(res$msg, paste(part, "forecast failed:", conditionMessage(e))); NULL })
  seconds[["forecast"]] <<- sum(seconds[["forecast"]], proc.time()[["elapsed"]] - t, na.rm = TRUE)
  t <- proc.time()[["elapsed"]]
  if (is.finite(level) && level > 0) {
    res$ns <- tryCatch(forecast(rep(level, length(k)), x0, days),
                       error = function(e) { res$msg <<- c(res$msg, paste(part, "neutral spread failed:", conditionMessage(e))); NULL })
  } else res$msg <- c(res$msg, paste(part, "neutral spread: start-weighted fitness not positive"))
  seconds[["neutral"]] <<- sum(seconds[["neutral"]], proc.time()[["elapsed"]] - t, na.rm = TRUE)
  res
}
on_s <- function(m, day) {
  if (is.null(m)) return(NULL)
  v <- m[as.character(day), ]
  if (!is.finite(sum(v)) || sum(v) <= 0) return(NULL)
  wp2_on(v / sum(v), ks)
}
wmemo <- new.env()
W <- function(key, a, b) {
  if (is.null(a) || is.null(b)) return(NA_real_)
  if (!exists(key, envir = wmemo, inherits = FALSE)) assign(key, wp2_wasserstein(Ks, a, b), envir = wmemo)
  get(key, envir = wmemo, inherits = FALSE)
}
LL <- function(y, q, eps) if (is.null(q)) NA_real_ else wp2_loglik(y, q, eps)
score_row <- function(y, ys, q_fc, q_ns, q_nc, key) {
  data.frame(cells = sum(y), coverage_s = sum(ys) / sum(y), coverage_k = sum(y[names(y) %in% k]) / sum(y),
             ll_fc_e2 = LL(ys, q_fc, 1e-2), ll_ns_e2 = LL(ys, q_ns, 1e-2), ll_nc_e2 = LL(ys, q_nc, 1e-2),
             ll_fc_e3 = LL(ys, q_fc, 1e-3), ll_ns_e3 = LL(ys, q_ns, 1e-3), ll_nc_e3 = LL(ys, q_nc, 1e-3),
             w_fc = W(paste("fc", key), q_fc, ys), w_ns = W(paste("ns", key), q_ns, ys),
             w_nc = W(paste("nc", key), q_nc, ys), noise = wp2_halves(Ks, ys))
}
fc_levels <- list()
start_coverage <- list()

# T4-T6: from the last passage
fc_rows <- NULL
desc <- utils::read.delim(file.path(paths$scores, "descendants.tsv"), stringsAsFactors = FALSE)
desc <- desc[desc$traj == traj & desc$cells > 0, ]
if (nrow(desc)) {
  pday <- wp2_paper_day(tr$pdx)
  start_coverage$parent <- sum(X[rownames(X) %in% k, n]) / sum(X[, n])
  x0 <- start_on_k(stats::setNames(X[, n], rownames(X)))
  if (is.null(x0)) {
    status <- c(status, "parent outside landscape")
  } else {
    days <- sort(unique(c(desc$days, pday)))
    pr <- run_pair(x0, days, "parent:")
    status <- c(status, pr$msg)
    fc_levels$parent <- pr$level
    t <- proc.time()[["elapsed"]]
    q_nc <- wp2_on(X[, n] / sum(X[, n]), ks)
    ycache <- lapply(desc$uid, function(u) wp2_counts_of(u, d))
    names(ycache) <- desc$uid
    d1 <- desc$uid[desc$depth == 1L]
    rows <- lapply(seq_len(nrow(desc)), function(i) {
      u <- desc$uid[i]; y <- ycache[[as.character(u)]]; ys <- wp2_on(y, ks)
      if (sum(ys) <= 0) return(NULL)
      dd <- desc$days[i]
      r <- cbind(desc[i, c("uid", "depth", "passages_ahead", "days", "treat_parent", "treat_desc")],
                 score_row(y, ys, on_s(pr$fc, dd), on_s(pr$ns, dd), q_nc, paste("d", dd, u)))
      # the paper's metrics at its evaluation day (depth 1)
      r$paper_day <- pday
      r[c("angle_fc", "angle_ns", "pred0_fc", "pred0_ns", "pred_fc", "pred_ns", "base")] <- NA_real_
      r[c("n_sisters", "ll_sis_e2", "ll_sis_e3", "w_sis", "closer_sis", "angle_sis")] <- NA_real_
      if (desc$depth[i] == 1L) {
        qf <- on_s(pr$fc, pday); qn <- on_s(pr$ns, pday)
        kb <- wp2_mean_cn(Ks, q_nc); kt <- wp2_mean_cn(Ks, ys)
        if (!is.null(qf)) r$angle_fc <- wp2_angle(kt - kb, wp2_mean_cn(Ks, qf) - kb)
        if (!is.null(qn)) r$angle_ns <- wp2_angle(kt - kb, wp2_mean_cn(Ks, qn) - kb)
        r$pred0_fc <- W(paste("fc0", pday), qf, q_nc); r$pred0_ns <- W(paste("ns0", pday), qn, q_nc)
        r$pred_fc <- W(paste("fc d", pday, u), qf, ys); r$pred_ns <- W(paste("ns d", pday, u), qn, ys)
        r$base <- r$w_nc
        sis <- setdiff(intersect(d1, as.numeric(names(ycache))), u)
        if (length(sis)) {
          v <- lapply(sis, function(s) {
            qs <- wp2_on(ycache[[as.character(s)]], ks)
            if (sum(qs) <= 0) return(NULL)
            qs <- qs / sum(qs)
            ws <- W(paste("sis", s, u), qs, ys)
            c(wp2_loglik(ys, qs, 1e-2), wp2_loglik(ys, qs, 1e-3), ws, ws < r$base,
              wp2_angle(kt - kb, wp2_mean_cn(Ks, qs) - kb))
          })
          v <- do.call(rbind, v[!vapply(v, is.null, logical(1))])
          if (!is.null(v)) {
            r$n_sisters <- nrow(v)
            r[c("ll_sis_e2", "ll_sis_e3", "w_sis", "closer_sis", "angle_sis")] <- as.list(colMeans(v))
          }
        }
      }
      r
    })
    fc_rows <- do.call(rbind, rows[!vapply(rows, is.null, logical(1))])
    seconds[["score"]] <- proc.time()[["elapsed"]] - t
  }
}

# T3: left-out passages in between, from the first passage ("ends" fits)
t3_rows <- NULL
if (design == "ends" && n >= 3L) {
  t <- proc.time()[["elapsed"]]
  start_coverage$first <- sum(X[rownames(X) %in% k, 1L]) / sum(X[, 1L])
  x0f <- start_on_k(stats::setNames(X[, 1L], rownames(X)))
  if (is.null(x0f)) {
    status <- c(status, "first passage outside landscape")
  } else {
    mid <- 2:(n - 1L)
    days <- day_abs[mid] - day_abs[1L]
    pr3 <- run_pair(x0f, sort(unique(days)), "first:")
    status <- c(status, pr3$msg)
    fc_levels$first <- pr3$level
    q_nc <- wp2_on(X[, 1L] / sum(X[, 1L]), ks)
    rows <- lapply(seq_along(mid), function(i) {
      y <- stats::setNames(X[, mid[i]], rownames(X)); y <- y[y > 0]; ys <- wp2_on(y, ks)
      if (sum(ys) <= 0) return(NULL)
      cbind(data.frame(column = mid[i], days = days[i]),
            score_row(y, ys, on_s(pr3$fc, days[i]), on_s(pr3$ns, days[i]), q_nc, paste("t3", mid[i])))
    })
    t3_rows <- do.call(rbind, rows[!vapply(rows, is.null, logical(1))])
  }
  seconds[["t3"]] <- proc.time()[["elapsed"]] - t
}
add_task <- function(x) if (is.null(x)) NULL else cbind(traj = traj, design = design, method = method, minobs = minobs, x,
                                                        stringsAsFactors = FALSE)
done(if (length(status)) status else "ok", t2 = add_task(t2), fc = add_task(fc_rows), t3 = add_task(t3_rows),
     levels = fc_levels, start_coverage = start_coverage, n_support = length(ks), n_k = length(k))
