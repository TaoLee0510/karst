# M0 replay gate: one fit of a Salehi trajectory with the review round's fit
# dispatch (Code/review/lib/methods.R), seeded from a key that does not
# depend on the output folder, so that two runs into different folders (on
# different nodes) must agree.
#
#   Rscript Code/common/gate_fit.R METHOD TRAJECTORY DESIGN MINOBS OUT_ROOT
#     METHOD      karst | karst_pairwise | karst_state_space | alfak_dev | alfak_main
#     DESIGN      ends (first and last passage) | all (every passage)
#   Needs ROUND_HOME (Results/review) and RC_HOME (its .rc_view).
args <- commandArgs(trailingOnly = TRUE)
method <- args[[1L]]; traj <- args[[2L]]; design <- args[[3L]]; minobs <- as.numeric(args[[4L]]); out_root <- args[[5L]]
rc_task_init(paste("gate_fit", method, traj, design, minobs, sep = "|"))
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "lib", "methods.R"))
source(file.path(home, "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
yi <- wp2_input(traj, paths)
x <- as.matrix(yi$x)
if (design == "ends") x <- x[, c(1L, ncol(x)), drop = FALSE]
colnames(x) <- as.character(as.numeric(colnames(x)) * yi$dt)
settings <- list(n0 = wp2_n0, nb = wp2_nb, pm = wp2_pm, minobs = minobs, origin = "salehi", passage_days = yi$dt,
                 karst_args = list(min_cn = 0), dataset_id = paste0(traj, "__", design))
out_dir <- file.path(out_root, method, sprintf("%s__%s__m%s", traj, design, minobs))
unlink(out_dir, recursive = TRUE)
rv_fit_method(x, method, settings, out_dir)
run <- readRDS(file.path(out_dir, "run.Rds"))
cat(sprintf("%s %s %s: %s in %.0f s; seed %d; stages %s\n", traj, design, method, run$status, run$seconds,
            run$prov$task_seed, paste(names(run$prov$stages), run$prov$stages, sep = "=", collapse = " ")))
