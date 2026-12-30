# Data section: one table of every benchmark data set the report uses,
# computed from the frozen inputs.
#
# Comp report: copied from Ver11's code/data/02_overview.R. Change: no GBM row
# (the patient data are described in Part 1, code/part1/10_patient_data.R).
# The ABM sampling table comes from Ver11 (its code/paper/10_supp1_fig1ef.R,
# not part of this report); the Salehi and Kester tables from this report's
# code/data/01_sampling.R.
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))

rng <- function(x, f = function(v) format(round(v), big.mark = ",")) sprintf("%s–%s", f(min(x)), f(max(x)))
med <- function(x) format(round(stats::median(x)), big.mark = ",")

# Paper ABM simulations
abm_dir <- rc_path("data", "paper", "raw", "ABM")
abm_files <- list.files(abm_dir, full.names = TRUE)
abm_cells <- unique(unlist(lapply(abm_files[seq(1, length(abm_files), by = 50)], function(f) colSums(readRDS(f)$abm_output$x))))
vm_dir <- rc_path("data", "paper", "raw", "ABM_varyMisseg")
vm_files <- list.files(vm_dir)
vm_rates <- unique(sub("^w_[0-9p]+_m_([0-9e.-]+)_rep_.*$", "\\1", vm_files))
vm_rates <- vm_rates[order(as.numeric(vm_rates))]
# passage spacing before day 120 (the training windows)
abm_gap <- unlist(lapply(abm_files[seq(1, length(abm_files), by = 10)], function(f) { t <- as.numeric(colnames(readRDS(f)$abm_output$x)); diff(t[t < 120]) }))
smp <- utils::read.delim(v11_path("results", "data", "abm_sampling.tsv"))

# Salehi
sal <- utils::read.delim(comp_path("results", "data", "salehi_samples.tsv"))
n_traj <- length(list.files(rc_path("data", "paper", "processed", "salehi", "alfak_inputs")))

# Own benchmark (held-out split, core and stress designs)
idx <- read_rc_csv("data", "own_benchmark", "dataset_index_heldout.csv")
idx$interval <- as.numeric(sub("^.*_([0-9]+)d$", "\\1", idx$scenario))
core <- idx[idx$role == "core", ]

# Kester
ks <- utils::read.delim(comp_path("results", "data", "kester_samples.tsv"))

tab <- data.frame(
  `Data set` = c("alfak's ABM simulator", "alfak's ABM simulator, varied missegregation", "Salehi et al. (2021)", "Sparse ABM simulator (held-out evaluation set)",
                 "Kester et al. (2022) organoids"),
  `Units` = c(sprintf("%d simulations (%s per λ; λ 0.2, 0.4, 0.8, 1.6)", length(abm_files), paste(unique(table(smp$w)), collapse = "/")),
              sprintf("%d simulations (λ 0.8; rates %s)", length(vm_files), paste(vm_rates, collapse = ", ")),
              sprintf("%d samples, %d sub-lines, 6 models; %d trajectories", nrow(sal), length(unique(sal$datasetname)), n_traj),
              sprintf("%d landscapes (100 per λ; λ 0.2–1.6); %s datasets (%d core designs)", length(unique(idx$landscape_id)),
                      format(nrow(idx), big.mark = ","), length(unique(core$scenario))),
              sprintf("%d cultures, %d harvests", length(unique(ks$culture)), nrow(ks))),
  `Cells per time point` = c(format(abm_cells, big.mark = ","), "1,000",
                             sprintf("%s (median %s)", rng(sal$cells[!is.na(sal$cells)]), med(sal$cells[!is.na(sal$cells)])),
                             rng(c(core$depth_t0, core$depth_t1)), sprintf("%s (median %s)", rng(ks$cells_used), med(ks$cells_used))),
  `Time between samples` = c(sprintf("one passage: %s days (median %s); windows of 2, 4, 8 samples ending before day 120", rng(abm_gap, f1), f1(stats::median(abm_gap))), "as the main set of alfak's ABM simulator",
                             "one passage: 5 days (cell lines), 15 days (xenografts)",
                             sprintf("%s days (core designs)", rng(core$interval)), "one passage = 7 days (weekly splits)"),
  `Truth known` = c("yes (GRF landscape)", "yes", "no", "yes (GRF landscape)", "no"),
  `Used in` = c("3A", "3A (Supp. Fig. 3), 3B", "3A, 3B", "3B (rate sensitivity analysis), 3C", "3B (rate sensitivity analysis), 3C"),
  check.names = FALSE)
dir.create(file.path(comp_root, "tables", "data"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(tab, file.path(comp_root, "tables", "data", "data_overview.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ks_tab <- data.frame(Culture = ks$culture, Passage = ks$passage, `Published cells` = ks$published_cells,
                     `Cells in the KARST tables` = ks$cells_used, `Karyotypes` = ks$karyotypes_used, check.names = FALSE)
utils::write.table(ks_tab, file.path(comp_root, "tables", "data", "kester_samples.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
set_facts("data_overview", d_sal_traj = n_traj,
  d_own_datasets = format(nrow(idx), big.mark = ","), d_own_core = format(nrow(core), big.mark = ","),
  d_own_cells = rng(c(core$depth_t0, core$depth_t1)), d_own_days = rng(core$interval), d_vm_n = length(vm_files))
finish_script()
