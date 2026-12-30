# Perturb the same captured cells at each fixed copy-number calling-error rate.
# Rscript wp4_robustness/21_calling_error.R SIMULATOR [PILOT_DATASETS]
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(1L, 2L), args[1L] %in% c("abm_karst", "abm_alfak"))
sim <- args[1L]
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "lib", "profile.R"))

designs <- c("D-s0060-N2", "D-s0480-N2", "D-s1440-N2")
rates <- c(0, 0.001, 0.005, 0.01)
depths <- c(200L, 1000L)
roster <- fread(file.path(home, "data/sim/design/datasets.tsv"))
roster <- roster[simulator == sim & set == "U1" & split == "explore" & design %in% designs]
stopifnot(nrow(roster) == 90L, uniqueN(roster$landscape_id) == 30L, !anyDuplicated(roster$dataset_id),
          all(table(roster$landscape_id, roster$design) == 1L))
setorder(roster, landscape_id, design)
pilot <- length(args) == 2L
if (pilot) {
  n <- as.integer(args[2L])
  stopifnot(length(n) == 1L, !is.na(n), n >= 1L, n <= nrow(roster))
  roster <- head(roster, n)
}

rows <- vector("list", nrow(roster) * length(rates) * length(depths))
row <- 0L
for (i in seq_len(nrow(roster))) {
  key <- roster[i]
  file <- file.path(home, "data", "sim", sim, "datasets", "U1", paste0(key$dataset_id, ".rds"))
  dataset <- readRDS(file)
  stopifnot(identical(dataset$dataset_id, key$dataset_id), identical(dataset$split, "explore"),
            identical(dataset$design, key$design), ncol(dataset$counts) == 2L)
  counts <- as.matrix(dataset$counts)
  counts <- counts[rowSums(counts) > 0, , drop = FALSE]
  error_seed <- as.integer((as.double(dataset$seed) + 175001) %% .Machine$integer.max)
  for (depth in depths) {
    clean <- rv_subsample(counts, depth, dataset$seed)
    short <- attr(clean, "depth_short")
    for (rate in rates) {
      observed <- if (rate == 0) clean else rv_add_calling_error(clean, rate, seed = error_seed)
      stopifnot(all(colSums(observed) == colSums(clean)), identical(colnames(observed), colnames(clean)))
      profile <- rv_profile(observed)
      profile$depth <- depth
      profile$depth_short <- short
      row <- row + 1L
      rows[[row]] <- cbind(key[, .(dataset_id, pair_id, landscape_id, design, simulator)],
                           error_rate = rate, count_seed = dataset$seed, error_seed = error_seed, profile)
    }
  }
}
result <- rbindlist(rows)
stopifnot(nrow(result) == length(rows), !anyDuplicated(result[, .(dataset_id, depth, error_rate)]))
folder <- if (pilot) "work/wp4_calling_error" else "scores/wp4/calling_error"
out <- file.path(home, folder, paste0("profiles_", sim, ".tsv"))
dir.create(dirname(out), showWarnings = FALSE, recursive = TRUE)
tmp <- paste0(out, ".", Sys.getpid(), ".tmp")
fwrite(result, tmp, sep = "\t", na = "NA")
stopifnot(file.rename(tmp, out))
cat(sim, nrow(roster), "datasets,", nrow(result), "matched profile records\n")
