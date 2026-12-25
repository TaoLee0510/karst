# kn_trj_fc_plugins.R -- the forecast plug-ins of line TRJ (PLAN_TRJ step 2.3; design/DT_TRJ.md revision 1, 4.4 and 5). This is the file KN_RUN2_PLUGINS
# names for every TRJ FORECAST array (fit arrays name R/kn_trj_plugins.R). It sources R/kn_trj_plugins.R of step 2.2 (unchanged) and adds:
#   ref_true_landscape   p <- kn_e2_forecast_ref_plugin("ref_true_landscape"); run0 <- p$run;
#                        p$run <- function(input, ctx) { res <- run0(input, ctx); res$extra_outputs <- list(trj_targets = ktrj_target_record(
#                                   res$extra_outputs$fc_targets, input, ctx)); res }                                                       (N 4.4)
#                        variants TRJ-A, TRJ-BC, TRJ-A-repro. Package E's reference set, f0, map and engine call are package E's code. Package E's own
#                        target record (fc_targets) is not written: its header is reused and its entries are compared (R/kn_trj_target.R).
#                        The runner writes the extra output as <data set id>__trj_targets.rds beside the forecast record (N 2.5); for item R's row
#                        TRJ-A-repro as <dsA>__trj_targets_repro.rds (the two rows of dsA would otherwise write one file).
#   karst, alfak-dev, alfak-main, ref_neutral   step 2.2's forecast plug-ins, re-registered with their code files extended by this file's sources (so
#                        their method hash covers R/kn_trj_plugins.R and R/kn_trj_target.R); their run() is not touched.
# What step 2.2's forecast plug-ins do (checked for N 4.4 and N 10; see log/TRJ_2_3.md): run() is package E's (kn_e2_forecast_fit_plugin, kn_e2_forecast_ref_plugin):
# it calls kn_e2_engine with input$horizons, which R/kn_trj_task.R takes from the row's `horizons` column after checking it against the variant's horizons
# (TRJ-A 26..156, TRJ-B/-pairwise/-state_space/-C/-BC 26..104, TRJ-A-repro 11, 26, 70), and with the replicate seeds kn_run2_fc_seed_keys(<base data set id>)
# = E1|forecast_abm|<base data set id>|i, i = 1..5 (abm_seed = seed %% 2147483646 + 1 inside the engine). So every run on one base data set shares its seeds.
# The simulators are loaded here (before the runner's second guard installation, rule 1) for the true-landscape reference; step 2.2's file loads them for
# ref_neutral. The plug-ins read nothing themselves: the data sets and the population come through the runner's guarded ctx.

.ktrj_fr <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.ktrj_fr, "kn_trj_plugins.R"))                                     # step 2.2: fit plug-ins, method and ref_neutral forecast plug-ins
if (!exists("km_seed", mode = "function") || !exists("km_landscape_means", mode = "function")) source(file.path(.ktrj_fr, "kn_measures.R"))
if (!exists("fm_cn", mode = "function")) source(file.path(.ktrj_fr, "kn_forecast_measures.R"))   # fm_cn, fm_centroid (the target entry)
source(file.path(.ktrj_fr, "kn_trj_target.R"))
if (Sys.getenv("KN_RUN2_KIND") == "forecast" && Sys.getenv("KN_RUN2_METHOD") == "ref_true_landscape") kn_e2_load_sim()   # also defines kn_set_seed (the writer's)

KTRJF <- list(
  ref_variants = c("TRJ-A", "TRJ-BC", "TRJ-A-repro"),
  code_files = c("R/kn_trj_plugins.R", "R/kn_trj_target.R", "R/kn_measures.R", "R/kn_forecast_measures.R")
)

ktrj_true_landscape_plugin <- function() {
  p <- kn_e2_forecast_ref_plugin("ref_true_landscape")
  p$variants <- KTRJF$ref_variants
  p$code_files <- unique(c(p$code_files, KTRJP$fc_code_files, KTRJF$code_files))
  run0 <- p$run
  p$run <- function(input, ctx) {
    res <- run0(input, ctx)
    # item R's row TRJ-A-repro and the row TRJ-A both run on dsA and write beside each other: the repro record gets its own suffix, else the two
    # would share <dsA>__trj_targets.rds (deviation of step 2.3; N 2.5 names only the main record)
    nm <- if (identical(as.character(input$row$variant), "TRJ-A-repro")) "trj_targets_repro" else "trj_targets"
    # (fix round after audit 2.6, finding 4; N 5.3 "else a defect") every error of the target code that the runner would not treat as fatal (a plain R error,
    # a ktrj_defect of ktrj_regen_draw) becomes a kn_e2_defect, so it stops the row (exit 1) and is never recorded as an engine outcome. Fatal errors
    # (kn_run2_fatal_error: defects, guard refusals, running out of memory) keep their class. Errors of run0 (package E's run, O16 included) are not touched.
    tr <- tryCatch(ktrj_target_record(res$extra_outputs$fc_targets, input, ctx),
                   error = function(e) if (kn_run2_fatal_error(e)) stop(e) else kn_e2_defect(paste("trajectory target record:", conditionMessage(e))))
    res$extra_outputs <- stats::setNames(list(tr), nm)
    res
  }
  p
}

for (m in c(KR2$fit_methods, "ref_neutral")) {
  p <- kn_run2_plugin("forecast", m)
  p$code_files <- unique(c(p$code_files, KTRJF$code_files))
  kn_run2_register(p)
}
kn_run2_register(ktrj_true_landscape_plugin())
