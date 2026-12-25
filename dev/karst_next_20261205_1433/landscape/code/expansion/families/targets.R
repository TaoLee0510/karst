# Reference strengths of Experiment A (PLAN_E.md, E1; approved plan section 3):
# the founder's fitness and the sd of its 44 one-step effects, medians over
# 200 GRF landscapes at each wavelength, recomputed with
# rv_family_targets(n = 200, wavelength = w, seed = 20261201) for
# w = 0.2, 0.4, 0.8, 1.6. Families A, E, D, P, T are built at the 0.8
# definition and scaled by one_step_sd(w) / one_step_sd(0.8)
# (rv_landscape_at_strength), the founder's fitness held at the 0.8 value.
#
#   Rscript Code/expansion/families/targets.R [OUT_DIR]
#
# OUT_DIR defaults to $BENCH_HOME/Results/expansion/families. Writes
#   family_targets_4w.tsv  one row per wavelength (numbers written so that
#                          reading them back gives the same doubles), the
#                          ratio to 0.8 and the historical rounded value of
#                          the plan
# Pure R (no compiled code); a few seconds.
args <- commandArgs(trailingOnly = TRUE)
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
bench <- Sys.getenv("BENCH_HOME", "")
if (!nzchar(bench)) bench <- normalizePath(file.path(dirname(normalizePath(script)), "..", "..", ".."))
out_dir <- if (length(args)) args[[1L]] else file.path(bench, "Results", "expansion", "families")
source(file.path(bench, "Code", "review", "sim", "landscape", "landscape.R"))
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write_tsv <- function(x, name) {
  num <- vapply(x, is.double, logical(1))
  # shortest of 15 or 17 significant digits that reads back as the same double
  x[num] <- lapply(x[num], function(v) {
    s <- sprintf("%.15g", v)
    exact <- as.numeric(s) == v
    s[!exact] <- sprintf("%.17g", v[!exact])
    s
  })
  tmp <- file.path(out_dir, paste0(name, ".tmp", Sys.getpid()))
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE)
  stopifnot(file.rename(tmp, file.path(out_dir, name)))
  invisible(NULL)
}

wavelengths <- c(0.2, 0.4, 0.8, 1.6)
historical <- c(0.1882, 0.1074, 0.0560, 0.0274)  # plan section 3, rounded to four decimals
targets <- do.call(rbind, lapply(wavelengths, function(w) rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))
targets$ratio_to_0.8 <- targets$one_step_sd / targets$one_step_sd[targets$wavelength == 0.8]
targets$historical_one_step_sd <- historical
targets$matches_historical <- abs(round(targets$one_step_sd, 4) - historical) < 1e-9
write_tsv(targets, "family_targets_4w.tsv")
print(targets, digits = 6)
