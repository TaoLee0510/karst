# Steps 03-04 acceptance (HPC, one job after the forecasts): an index of every
# two-point fit (reused from OLD or refitted here) and of every forecast file.
#   Rscript scripts/s04_index.R
# Writes RUN_RESULTS/p1/fits_index.tsv and RUN_RESULTS/p1/forecasts/index.tsv
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
sha <- function(f) if (file.exists(f)) unname(system2("sha256sum", f, stdout = TRUE)) |> sub(pattern = " .*", replacement = "") else NA_character_
inv <- file.path(run_results, "p1", "inventory")
tr <- utils::read.delim(file.path(inv, "origins.tsv"), stringsAsFactors = FALSE)
mp <- utils::read.delim(file.path(inv, "multitime_paths.tsv"), stringsAsFactors = FALSE)
ids <- sort(unique(c(tr$traj_id[tr$has_descendants], mp$traj_id)))
fi <- do.call(rbind, lapply(ids, function(id) {
  new <- file.path(run_results, "p1", "fits", id); old <- file.path(old_results, "p1", "fits", id)
  d <- if (file.exists(file.path(new, "status.rds"))) new else old
  st <- readRDS(file.path(d, "status.rds")); fz <- file.path(d, "fitness_K.rds")
  f <- if (file.exists(fz)) readRDS(fz) else NULL
  interior <- if (is.null(f)) NA else all(vapply(c(0.10, 0.25, 0.50), function(s) { v <- f$N_const + s * (f$mean - f$N_const)
    all(v >= pmin(f$mean, f$N_const) - 1e-15 & v <= pmax(f$mean, f$N_const) + 1e-15) }, logical(1)))
  data.frame(traj_id = id, source = tr$source[tr$traj_id == id], origin = if (d == new) "refit_current" else "reused_verified",
             fit_dir = d, status = st$status, convergence = if (!is.null(st$diagnostics$convergence)) st$diagnostics$convergence else NA,
             message = if (!is.null(st$message)) substr(st$message, 1, 160) else NA, n_E = if (is.null(f)) NA else length(f$E),
             N_const = if (is.null(f)) NA else f$N_const, check_original = if (is.null(f)) NA else f$check_original,
             S_interior_between = interior, fitness_sha256 = sha(fz), fit_sha256 = sha(file.path(d, "karst_fit.rds")),
             stringsAsFactors = FALSE)
}))
utils::write.table(fi, file.path(run_results, "p1", "fits_index.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
rows <- list()
add_dir <- function(d, arm, method, origin) {
  if (!dir.exists(d)) return()
  for (id in list.files(d)) for (f in list.files(file.path(d, id), full.names = TRUE)) {
    r <- readRDS(f)
    rows[[length(rows) + 1L]] <<- data.frame(arm = arm, method = method, traj_id = id, seed = as.integer(sub("seed_(\\d+)\\.rds", "\\1", basename(f))),
      origin = origin, file = f, status = r$status, days = if (is.null(r$days)) NA else paste(r$days, collapse = ","),
      valid = if (is.null(r$valid)) NA else paste(r$valid, collapse = ","), n_E = if (is.null(r$n_E)) NA else r$n_E,
      seconds = if (is.null(r$seconds)) NA else r$seconds, host = r$host, peak_mb = r$peak_mb,
      pop_size = 1e5, max_pop = 1e7, delta_t = 0.1, p = 5e-5, stringsAsFactors = FALSE)
  }
}
for (m in c("K", "N")) add_dir(file.path(old_results, "p1", "forecasts", paste0(m, "_F1")), "future", m, "reused_verified (OLD)")
for (m in c("S0.10", "S0.25", "S0.50")) add_dir(file.path(run_results, "p1", "forecasts", "future", m), "future", m, "this run")
for (m in list.files(file.path(run_results, "p1", "forecasts", "interp"))) add_dir(file.path(run_results, "p1", "forecasts", "interp", m), "interp", m, "this run")
for (a in c("multi_anchored", "multi_pairwise", "multi_state_space")) add_dir(file.path(run_results, "p1", "forecasts", a, "K"), a, "K", "this run")
idx <- do.call(rbind, rows)
utils::write.table(idx, file.path(run_results, "p1", "forecasts", "index.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(table(fi$origin, fi$status)); print(table(idx$arm, idx$status))
