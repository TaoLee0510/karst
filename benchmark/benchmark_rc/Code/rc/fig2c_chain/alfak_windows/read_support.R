# Step `support` (was read_support_red.R, run on RED with its output streamed
# to the Mac): the observed support of each ALFA-K-selected window on KARST's
# exported karyotype list, per minobs.
#
#   Rscript alfak_windows/read_support.R -
#
# For each window of the audit's ALFA-K selection and each minobs 5, 10, 20
# whose KARST fit ran ("ok"): the karyotypes observed in any daughter edge of
# the window's last passage, intersected with that minobs's landscape list.
# Writes alfak_windows/observed_support.rds, a list named "<window>/<minobs>"
# (the format the scoring steps read). A KARST fit folder without run.Rds
# stops the step; a fit that ran and failed has no entry (recorded in
# alfak_windows/support_fits.tsv).

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
step <- "support"
inputs <- f2c_need(c(file.path(F2C$audit, "daughter_angles.tsv"), F2C$lineages))
outputs <- file.path(F2C$aw, c("observed_support.rds", "support_fits.tsv"))
f2c_skip_if_done(step)

S <- f2c_salehi()
pts <- f2c_read_tsv(inputs[1])
windows <- sort(unique(pts$window_ALFAK[!is.na(pts$window_ALFAK)]), method = "radix")  # locale-independent
if (!length(windows)) stop("the audit has no ALFA-K-selected daughter", call. = FALSE)

get_obs <- function(uid) {
  e <- S$edge_of(uid)
  if (is.na(e)) return(character())
  x <- S$counts(e)
  rownames(x)[rowSums(x) > 0]
}
res <- list()
fits <- list()
for (fi in windows) {
  if (is.null(S$lin[[fi]])) stop("window not in lineages.Rds: ", fi, call. = FALSE)
  seen <- unique(unlist(lapply(S$lin[[fi]]$dec1, get_obs), use.names = FALSE))
  for (mo in c(5L, 10L, 20L)) {
    d <- file.path(F2C$fits, fi, "ends", "karst", paste0("minobs_", mo))
    run <- readRDS(f2c_need(d, "run.Rds"))
    ok <- identical(run$status, "ok")
    fits[[length(fits) + 1L]] <- data.frame(window = fi, minobs = mo, status = as.character(run$status),
                                            stringsAsFactors = FALSE)
    if (ok) res[[paste(fi, mo, sep = "/")]] <- intersect(seen, as.character(readRDS(f2c_need(d, "landscape.Rds"))$k))
  }
}
for (fi in windows) {
  m <- unique(pts$minobs_ALFAK[pts$window_ALFAK %in% fi])
  if (length(m) != 1L || is.null(res[[paste(fi, m, sep = "/")]]))
    stop("no KARST list at ALFA-K's minobs for ", fi, call. = FALSE)
}
f2c_save_rds(res, outputs[1])
f2c_write_tsv(do.call(rbind, fits), outputs[2])
f2c_mark_done(step, inputs, outputs)
cat("windows:", length(windows), " lists:", length(res), "\n")
