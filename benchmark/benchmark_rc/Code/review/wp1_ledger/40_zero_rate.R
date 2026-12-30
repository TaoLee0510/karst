# Zero-count evidence under the preset U3 rates, for fitted major-neighbour
# pairs whose true growth fitness can be calculated. Reads stored fits only.
# Rscript wp1_ledger/40_zero_rate.R FIT_ROSTER OUTPUT_TSV [LIMIT_FOR_TIMING]
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(2L, 3L))
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "sim", "sim_api.R"))
source(file.path(home, "lib", "methods.R"))
stopifnot(nzchar(Sys.getenv("RVSIM_LIB")))
rv_load_simulators()
r <- fread(args[[1L]])[set == "U3" & method == "karst"]
if (length(args) == 3L) r <- r[seq_len(min(.N, as.integer(args[[3L]])))]
stopifnot(nrow(r) > 0L)
labels <- function(cn) do.call(paste, c(as.data.frame(cn), sep = "."))
started <- proc.time()[["elapsed"]]
results <- rbindlist(lapply(seq_len(nrow(r)), function(i) {
  t <- r[i]
  d <- readRDS(file.path(home, t$file))
  dir <- file.path(t$out_root, t$set, sprintf("karst__b%s", format(t$beta, scientific = TRUE)), t$dataset_id)
  state <- if (file.exists(file.path(dir, "run.Rds"))) readRDS(file.path(dir, "run.Rds"))$status else "missing"
  land <- readRDS(file.path(home, "data", "sim", "design", "landscapes", paste0(d$landscape_id, ".rds")))
  meta <- data.table(dataset_id = d$dataset_id, landscape_id = d$landscape_id, simulator = d$simulator,
                     family = land$family, design = d$design, fit_status = state,
                     fit_beta = t$beta, true_beta = d$beta, rate_condition = d$rate_condition,
                     turnover_per_30d = d$dynamics$turnover_per_30d)
  if (state != "ok") return(meta)
  f <- readRDS(file.path(dir, "karst_fit.Rds"))
  dom <- as.character(f$summary$karyotype)
  major <- as.character(f$summary$karyotype[f$summary$major])
  style <- rv_grf_style(d$simulator)
  comp <- rbindlist(lapply(major, function(k) {
    x <- rv_parse_karyotypes(k)
    near <- rv_one_step(x[1L, ])
    use <- rowSums(near < 1L) == 0L & rv_viable(land, near)
    if (d$simulator == "abm_karst") use <- use & rowSums(near > 8L) == 0L
    near <- near[use, , drop = FALSE]
    if (!nrow(near) || !rv_viable(land, x)) return(NULL)
    lab <- labels(near)
    change <- rv_fitness(land, near, style) - rv_fitness(land, x, style)
    data.table(observed = lab %in% rownames(d$counts), domain = lab %in% dom, true_deficit = change < 0)
  }))
  if (!nrow(comp)) return(meta)
  group <- comp[, .(events = .N, deficits = sum(true_deficit)), by = .(observed, domain)]
  cbind(meta[rep(1L, nrow(group))], group)
}), fill = TRUE)
dir.create(dirname(args[[2L]]), recursive = TRUE, showWarnings = FALSE)
fwrite(results, args[[2L]], sep = "\t", na = "NA")
cat(nrow(r), "U3 fits read in", round(proc.time()[["elapsed"]] - started, 2), "s; peak", rv_peak_mb(), "MB\n")
