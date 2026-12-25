# Run times for sizing (brief W0.2): one founder run to day 200 and one to day
# 1440, with and without the daily trace, on landscapes drv_L01 (w0.4),
# drv_L07 (w1.2) and drv_L13 (w0.2). Output: checks/out/timing.txt.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(DL_STUDY = study)
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R")) source(file.path(study, "R", f))
cfg <- dl_config(); dl_load_abm(cfg)
rows <- list()
for (id in c("drv_L01", "drv_L07", "drv_L13")) {
  L <- dl_landscape_row(id); cen <- dl_centroids(L)
  for (days in c(200, 1440)) for (trace in c(0, days)) {
    t <- system.time(r <- dl_run(dl_founder(cfg), cen, L$wavelength, NULL, days, trace, dl_seed(dl_key_founder(id)), cfg))
    rows[[length(rows) + 1L]] <- data.frame(landscape = id, days = days, trace = trace > 0,
      seconds = round(t[["elapsed"]], 2), final_cells = sum(r$populations[[1L]]), final_clones = length(r$populations[[1L]]))
  }
}
out <- do.call(rbind, rows)
writeLines(c(sprintf("Founder runs, %s (machine shared with other jobs)", format(Sys.time(), "%Y-%m-%d %H:%M")),
             capture.output(print(out, row.names = FALSE))), file.path(study, "checks", "out", "timing.txt"))
print(out)
