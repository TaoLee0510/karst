# kn_e2_forecast.R -- the forecast plug-ins of stage 2 (kind "forecast"; step E2):
#   karst, alfak-dev, alfak-main   the map of the fit named by the task row, propagated by the common engine
#   ref_neutral                    every karyotype of the reference set at the start-weighted true fitness f0 (E1 3)
#   ref_true_landscape             the true fitness on the reference set; writes the target record (extra output fc_targets)
# "No change" has no run and no record (RECORD_SPEC 1): the score step makes it from the parent.
#
# The engine is the forecast task of the expansion (benchmark/benchmark_rc/Code/expansion/forecast/30_forecast_task.R, sha256
# 1f3fc9c30c19ffc4afe12076214fbde5ba84001c17c9351af03f1dfdba02bc01): alfakR::predict_evo, prediction_type "ABM", the paper
# benchmark's forecast_abm settings (population 2e5, maximum 2e7, step 0.1, culling survival 0.01, record interval 10), 5
# replicates, replicate i seeded by the key E1|forecast_abm|<data set id>|i (shared by every method, arm and variant). The
# beta given to the engine is the row's beta_forecast (E1 3: per arm). The engine is alfak-dev's (alfakR f93b2d2 in the image)
# for every method, also for the maps of alfak-main (as in the expansion): the forecast arrays run with the image's alfakR.
#
# Result of run(): map, x0, start_share, engine, replicates (per replicate, per horizon: the frequency vector on the map,
# positive entries only, or NULL when that replicate is extinct), q (per horizon: the normalised mean over the replicates,
# E1 10.2, or NULL), status (per horizon "ok" or the outcome text of E1 6), extra.
# Outcome texts (E1 6): "map empty or not finite", "no start cell on the map", "no positive population at h (every replicate
# extinct)", "start mean fitness not positive" (neutral). An error of the engine itself is not caught here: the runner records it.
# This file reads nothing itself; the data set and the population come through ctx (needs_truth plug-ins only).

# Common engine. `map`: data frame k, mean (+ any extra columns, kept in the record's map). Returns the plug-in result.
kn_e2_engine <- function(map, parent, beta, horizons, seeds, seed_keys, extra = list()) {
  hz <- as.character(horizons)
  base <- function(status, ...) {
    res <- list(map = map, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
                status = stats::setNames(rep(status, length(hz)), hz), extra = extra)
    given <- list(...)
    res[names(given)] <- given                      # (a name given twice would leave the first one in place)
    res
  }
  kn_e2_check_engine_build()                                   # E3 F5: the engine is alfak-dev's predict_evo (f93b2d2), as a defect
  if (!is.finite(beta) || beta <= 0) kn_e2_defect("the forecast needs a positive beta_forecast")
  if (is.null(map) || !nrow(map) || any(!is.finite(map$mean)) || anyDuplicated(map$k)) return(base("map empty or not finite"))
  x0 <- kn_e2_on(parent, as.character(map$k))
  start_share <- sum(x0) / sum(parent)
  if (sum(x0) <= 0) return(base("no start cell on the map", start_share = start_share))
  x0 <- x0 / sum(x0)
  fs <- KE2$abm
  test_pop <- suppressWarnings(as.numeric(Sys.getenv("KN_E2_TEST_ENGINE_POP", "")))   # tests only; the HPC wrapper runs with --cleanenv
  if (is.finite(test_pop) && test_pop > 0) { fs$abm_pop_size <- test_pop; fs$abm_max_pop <- 10 * test_pop }
  abm_seeds <- as.integer(seeds %% 2147483646L + 1L)                                  # [L2] abm_seeds
  mp <- data.frame(k = as.character(map$k), mean = as.numeric(map$mean), stringsAsFactors = FALSE)
  reps <- lapply(seq_along(abm_seeds), function(i) {
    z <- suppressMessages(alfakR::predict_evo(mp, beta, c(0, horizons), x0, prediction_type = "ABM",
                                              abm_pop_size = fs$abm_pop_size, abm_max_pop = fs$abm_max_pop, abm_delta_t = fs$abm_delta_t,
                                              abm_culling_survival = fs$abm_culling_survival, abm_record_interval = fs$abm_record_interval,
                                              abm_seed = abm_seeds[i]))
    t <- match(horizons, z$time)
    if (anyNA(t)) stop("forecast omitted a requested day")
    k <- match(mp$k, names(z))
    r <- matrix(0, nrow = length(horizons), ncol = nrow(mp), dimnames = list(hz, mp$k))
    r[, !is.na(k)] <- as.matrix(z[t, k[!is.na(k)], drop = FALSE])
    out <- stats::setNames(vector("list", length(hz)), hz)
    for (j in seq_along(hz)) {
      v <- r[j, ]; s <- sum(v)
      if (is.finite(s) && s > 0) { v <- v / s; out[[j]] <- v[v > 0] }               # extinct: the entry stays NULL
    }
    out
  })
  q <- stats::setNames(vector("list", length(hz)), hz)
  for (h in hz) q[h] <- list(kn_e2_replicate_mean(lapply(reps, function(r) r[[h]])))
  status <- vapply(hz, function(h) if (is.null(q[[h]])) sprintf("no positive population at %s (every replicate extinct)", h) else "ok", "")
  list(map = map, x0 = x0, start_share = start_share,
       engine = list(name = "alfakR::predict_evo ABM", beta = beta, settings = fs, replicates = length(abm_seeds), abm_seeds = abm_seeds,
                     replicate_seeds = seeds, replicate_seed_keys = seed_keys, test_override = is.finite(test_pop) && test_pop > 0,
                     build = kn_e2_build_info("alfakR")),
       replicates = reps, q = q, status = stats::setNames(status, hz), extra = extra)
}

kn_e2_forecast_fit_plugin <- function(method) {
  list(name = method, kind = "forecast", needs_truth = FALSE, packages = "alfakR",
       variants = c("none", "R_fit", "R_forecast", "B7b"),   # maps of a fit: the arm, beta and fit id carry the difference (E1 9); L_in, L_out, S, H change the map and are not here
       code_files = c("R/kn_e2_plugins.R", "R/kn_e2_lib.R", "R/kn_e2_forecast.R", "R/kn_run2_truth_lib.R"),
       run = function(input, ctx) {
         f <- input$fits[[1L]]
         cols <- intersect(c("k", "mean", "in_domain"), names(f$map))
         kn_e2_engine(f$map[, cols, drop = FALSE], input$parent, input$beta_forecast, input$horizons, input$replicate_seeds, input$replicate_seed_keys,
                      extra = list(fit_minobs = f$minobs, fit_method = f$method, fit_variant = f$variant))
       })
}

# The reference set (E1 3): the karyotypes of the parent, the neighbour set and R_d (kn_e2_support), with the true fitness and
# the viability of the generator; and the target record (E1 10.1).
kn_e2_true_reference <- function(input, ctx) {
  kn_run2_assert_guard()
  full <- ctx$dataset_full(); pop <- ctx$read_population()
  row <- input$row; gen <- row$generator; landscape <- pop$landscape; style <- rv_grf_style(gen)
  parent <- input$parent
  sup <- kn_e2_support(parent, input$train$counts, row$dataset_id)
  U <- sup$U
  K <- kn_run2_stt_parse_karyotypes(U); storage.mode(K) <- "integer"
  fit <- as.numeric(rv_landscape_parts(landscape, K, style)$fitness)
  viable <- kn_run2_viable(K, landscape, gen)
  ref_set <- data.frame(karyotype = U, fitness = fit, viable = viable, stringsAsFactors = FALSE)
  list(full = full, pop = pop, U = U, ref_set = ref_set, shell_sizes = sup$shell_sizes, beta_own = as.numeric(pop$row$beta))
}

kn_e2_target_record <- function(input, ref, ctx_note) {
  row <- input$row; full <- ref$full; pop <- ref$pop; U <- ref$U; P <- input$parent
  dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
  cutoff <- full$cutoff_day
  scored <- vapply(input$horizons, function(h) isTRUE(unname(full$scored_forecast[dkey(cutoff + h)])), NA)
  hz <- stats::setNames(lapply(input$horizons[scored], function(h) {
    day <- cutoff + h; key <- dkey(day)
    T_h <- pop$snapshots[[key]]; T_h <- if (is.null(T_h)) numeric(0) else T_h[T_h > 0]
    tg <- full$targets[[key]]
    Y <- if (is.null(tg)) NULL else tg[[length(tg)]]                                  # the deepest draw (D_3 = 640 cells)
    Y <- if (is.null(Y)) stats::setNames(numeric(0), character(0)) else Y[Y > 0]
    on <- T_h[names(T_h) %in% U]
    out <- list(target_day = day, scored_forecast = TRUE, draw = Y, truth_on_U = on,
                truth_out_cells = sum(T_h) - sum(on), truth_out_karyotypes = sum(!(names(T_h) %in% U)),
                S_size = length(union(U, c(names(T_h), names(Y)))), truth_cells = sum(T_h))
    if (sum(Y) != 640) kn_e2_defect(sprintf("a scored target day (%s) has no 640-cell draw", key))
    out
  }), as.character(input$horizons[scored]))
  c(list(dataset_id = row$dataset_id, parent = P, U = U, ref_set = ref$ref_set, f0 = NA_real_, horizons = hz),
    as.list(row[c("population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day")]),
    list(unscored_horizons = as.character(input$horizons[!scored]),
         U_scope = "counts only (parent, its neighbour set, R_d); the score step adds nothing: every map lies in R_d (the fit records check it)",
         shell_sizes = ref$shell_sizes, minobs = KE2$minobs, support_seed_key = paste0("E1|support|", row$dataset_id), beta_own = ref$beta_own,
         record_note = ctx_note))
}

kn_e2_forecast_ref_plugin <- function(method) {
  list(name = method, kind = "forecast", needs_truth = TRUE, packages = "alfakR", variants = "none",
       code_files = c("R/kn_e2_plugins.R", "R/kn_e2_lib.R", "R/kn_e2_forecast.R", "R/kn_run2_truth_lib.R",
                      "landscape/code/sim/sim_api.R", "landscape/code/sim/landscape/kn_landscape.R", "landscape/code/sim/landscape/landscape.R"),
       run = function(input, ctx) {
         ref <- kn_e2_true_reference(input, ctx)
         rs <- ref$ref_set; ok <- is.finite(rs$fitness) & rs$viable %in% TRUE
         P <- input$parent
         x <- kn_e2_on(P, rs$karyotype[ok])
         f0 <- if (sum(x) > 0) sum(x * rs$fitness[ok]) / sum(x) else NA_real_
         if (method == "ref_neutral") {
           if (!is.finite(f0) || f0 <= 0) {
             hz <- as.character(input$horizons)
             return(list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
                         status = stats::setNames(rep("start mean fitness not positive", length(hz)), hz), extra = list(f0 = f0)))
           }
           map <- data.frame(k = rs$karyotype[ok], mean = f0, stringsAsFactors = FALSE)
         } else {
           map <- data.frame(k = rs$karyotype[ok], mean = rs$fitness[ok], stringsAsFactors = FALSE)
         }
         res <- kn_e2_engine(map, P, input$beta_forecast, input$horizons, input$replicate_seeds, input$replicate_seed_keys,
                             extra = list(f0 = f0, n_reference_set = nrow(rs), n_map = nrow(map), beta_own = ref$beta_own))
         if (method == "ref_true_landscape") {
           tr <- kn_e2_target_record(input, ref, "written by the true-landscape reference row (E1 10.1)")
           tr$f0 <- if (is.finite(f0) && f0 > 0) f0 else if (is.finite(f0)) "start mean fitness not positive" else "no start cell on the reference set"
           res$extra_outputs <- list(fc_targets = tr)
         }
         res
       })
}
