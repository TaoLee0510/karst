# kn_e4_plugins.R -- the forecast plug-in of E4's attribution runs (step E4; E1 9). This is the file KN_RUN2_PLUGINS names for
# the attribution forecast arrays (run by R/kn_e4_task.R). It registers one plug-in, kind "forecast", method "karst", for the
# variants R_fit, R_forecast, B7b, L_in, L_out, S and H (carry row E2 7). E2's files are sourced, never edited.
#   R_fit, R_forecast, B7b   the map of the one fit named by the row, propagated at the row's beta_forecast: E2's own forecast
#                            plug-in (kn_e2_forecast_fit_plugin("karst")$run), unchanged
#   L_in, L_out              E1 9: the true fitness + c_T inside (outside) KARST's domain (fm_map_replace)
#   S                        E1 9: the fitted differences rescaled to the true slope (fm_map_size)
#   H                        E1 9 (v3/v4): KARST inside its domain, the comparator build's own landscape-table values + c_A outside
#                            (fm_map_hybrid); the row names two fits: KARST's and the build's (default arm)
# The truth (L_in, L_out, S) is the population's landscape, read only through the runner (ctx$read_population; needs_truth),
# evaluated as the true-landscape reference of E2 does (rv_landscape_parts, kn_run2_viable). The plug-in reads nothing itself.
# A variant that cannot be formed is a recorded outcome per horizon (E1 9: "no anchor"; "slope not defined").
.kn_e4_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kn_e4_r, "kn_run2_truth_lib.R"))
source(file.path(.kn_e4_r, "kn_e2_lib.R"))
source(file.path(.kn_e4_r, "kn_e2_forecast.R"))
source(file.path(.kn_e4_r, "kn_measures.R"))
source(file.path(.kn_e4_r, "kn_forecast_measures.R"))
if (Sys.getenv("KN_E4_NO_SIM") != "1") kn_e2_load_sim()          # before the runner's second guard installation (rule 1)

# The true fitness and viability of the map's karyotypes (as kn_e2_true_reference of R/kn_e2_forecast.R).
ke4p_truth_on <- function(ks, ctx, row) {
  kn_run2_assert_guard()
  pop <- ctx$read_population()
  K <- kn_run2_stt_parse_karyotypes(ks); storage.mode(K) <- "integer"
  data.frame(karyotype = ks, fitness = as.numeric(rv_landscape_parts(pop$landscape, K, rv_grf_style(row$generator))$fitness),
             viable = kn_run2_viable(K, pop$landscape, row$generator), stringsAsFactors = FALSE)
}
ke4p_outcome <- function(map, text, horizons, extra) {
  hz <- as.character(horizons)
  list(map = map, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
       status = stats::setNames(rep(text, length(hz)), hz), extra = extra)
}
ke4p_need <- function(cond, msg) if (!isTRUE(cond)) kn_e2_defect(paste("E4 plug-in:", msg))

kn_e4_forecast_plugin <- function() {
  e2 <- kn_e2_forecast_fit_plugin("karst")
  list(name = "karst", kind = "forecast", needs_truth = TRUE, packages = "alfakR",
       variants = c("R_fit", "R_forecast", "B7b", "L_in", "L_out", "S", "H"),
       code_files = c("R/kn_e4_plugins.R", "R/kn_e2_lib.R", "R/kn_e2_forecast.R", "R/kn_run2_truth_lib.R", "R/kn_measures.R",
                      "R/kn_forecast_measures.R", "landscape/code/sim/sim_api.R", "landscape/code/sim/landscape/kn_landscape.R",
                      "landscape/code/sim/landscape/landscape.R"),
       run = function(input, ctx) {
         row <- input$row; v <- row$variant; fits <- input$fits
         meth <- vapply(fits, function(f) as.character(f$method), "")
         if (v %in% c("R_fit", "R_forecast", "B7b")) {
           ke4p_need(length(fits) == 1L && meth == "karst", "a rate or B7b row names one KARST fit")
           f <- fits[[1L]]
           if (v == "R_fit") ke4p_need(f$arm == "oracle" && f$variant == "default" && abs(f$beta_given - row$beta_own) <= 1e-12 * row$beta_own &&
                                         abs(row$beta_forecast - KR2$beta_default) < 1e-15, "R_fit: oracle-arm fit, forecast at 5e-5")
           if (v == "R_forecast") ke4p_need(f$arm == "default" && f$variant == "default" && abs(row$beta_forecast - row$beta_own) <= 1e-12 * row$beta_own,
                                            "R_forecast: default-arm fit, forecast at the own rate")
           if (v == "B7b") ke4p_need(f$variant == "B7b" && f$arm %in% c("default", "both"), "B7b: the default-arm B7b fit")
           return(e2$run(input, ctx))
         }
         k <- which(meth == "karst")
         ke4p_need(length(k) == 1L, "one KARST fit")
         fk <- fits[[k]]
         ke4p_need(fk$variant == "default" && fk$arm %in% c("default", "both"), "the KARST fit of an item is the default-arm default fit")
         map <- fk$map[, intersect(c("k", "mean", "in_domain"), names(fk$map)), drop = FALSE]
         ke4p_need(is.logical(map$in_domain), "the KARST map has in_domain")
         x0 <- fm_x0(input$parent, map$k)
         run_engine <- function(m, extra) kn_e2_engine(m, input$parent, input$beta_forecast, input$horizons, input$replicate_seeds,
                                                       input$replicate_seed_keys, extra = c(list(fit_variant = fk$variant), extra))
         if (is.null(x0)) return(run_engine(map, list(outcome = "no start cell on the map")))          # the engine records it
         if (v %in% c("L_in", "L_out", "S")) {
           ke4p_need(length(fits) == 1L, "L_in, L_out and S name one fit")
           tr <- ke4p_truth_on(as.character(map$k), ctx, row)
           if (v == "S") {
             r <- fm_map_size(map, tr, x0)
             ex <- list(b = r$b, b_raw = r$b_raw, mu = r$mu, n_b = r$n_b, b_domain = r$b_domain, outcome = r$outcome)
           } else {
             r <- fm_map_replace(map, tr, x0, if (v == "L_in") "inside" else "outside")
             ex <- list(c_T = r$c_T, n_replaced = r$n_replaced, n_removed = r$n_removed, outcome = r$outcome)
           }
           if (!identical(r$outcome, "ok")) return(ke4p_outcome(NULL, r$outcome, input$horizons, ex))
           return(run_engine(r$map, ex))
         }
         # H
         a <- which(meth %in% KE4P_BUILDS)
         ke4p_need(length(fits) == 2L && length(a) == 1L, "H names the KARST fit and one alfak build's fit")
         fa <- fits[[a]]
         ke4p_need(fa$variant == "default" && fa$arm %in% c("default", "both"), "H: the build's default-arm fit")
         ke4p_need(is.data.frame(fa$map) && "source" %in% names(fa$map), "H: the build's map has a source column (RECORD_SPEC 4)")   # F16
         ke4p_need(identical(row$row_id, paste(row$dataset_id, "fc", "karst", row$arm, paste0("H.", fa$method), sep = "__")), "H: the row's tag names the build of its fit")
         r <- fm_map_hybrid(map, fa$map, x0)
         ex <- list(c_A = r$c_A, anchored = r$anchored, n_from_alfak = r$n_from_alfak, n_karst_kept_outside = r$n_karst_kept_outside,
                    n_alfak_not_table = r$n_alfak_not_table, n_alfak_only_not_added = r$n_alfak_only_not_added, h_build = fa$method,
                    outcome = "ok")
         run_engine(r$map, ex)
       })
}
KE4P_BUILDS <- c("alfak-dev", "alfak-main")

kn_run2_register(kn_e4_forecast_plugin())
