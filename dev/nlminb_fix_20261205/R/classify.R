# Per-fit table of the own and paper runs (PLAN.md): which scale optimisations
# stopped with an error (the chosen history candidate, or only others), what A
# and B give, and whether they change the fit. Writes report/fits.tsv.
# Rscript R/classify.R
rows <- list()
eig_ok <- 2e-3
for (dir in c("results_own", "results_paper")) {
  for (f in list.files(dir, pattern = "\\.rds$", full.names = TRUE)) {
    r <- readRDS(f)
    if (!is.null(r$error)) {
      rows[[length(rows) + 1L]] <- data.frame(id = r$id, kind = r$kind, error = r$error, stringsAsFactors = FALSE)
      next
    }
    calls <- r$A$calls
    err <- vapply(calls, function(ch) !is.null(ch$nlminb_error), logical(1))
    x <- data.frame(id = r$id, kind = r$kind, error = NA_character_, method = r$row$method,
                    dataset = if (r$kind == "own") r$row$dataset_id else r$row$dataset, group = r$row$group,
                    candidates = length(calls), failed_candidates = sum(err), failed = isTRUE(r$failed),
                    check = r$check, seconds = r$seconds_total, stringsAsFactors = FALSE)
    if (isTRUE(r$failed)) {
      o <- r$O$diagnostics
      x$chosen_failed_O <- identical(o$optimisation$stage, "none")
      x$history_O <- o$history
      x$objective_O <- o$objective
      for (v in c("A", "B")) {
        d <- r[[v]]
        if (!is.null(d$error)) { x[[paste0("error_", v)]] <- d$error; next }
        dd <- d$diagnostics
        x[[paste0("history_", v)]] <- dd$history
        x[[paste0("objective_", v)]] <- dd$objective
        x[[paste0("convergence_", v)]] <- dd$convergence
        x[[paste0("stage_", v)]] <- dd$optimisation$stage
        x[[paste0("eigen_", v)]] <- if (is.null(dd$optimisation$min_eigen)) NA_real_ else dd$optimisation$min_eigen
        x[[paste0("healthy_", v)]] <- isTRUE(dd$optimisation$min_eigen >= eig_ok)
        pv <- d$predictions$near
        po <- r$O$predictions$near
        at <- match(po$karyotype, pv$karyotype)
        x[[paste0("max_change_", v)]] <- max(abs(pv$fitness[at] - po$fitness))
        x[[paste0("changed_", v)]] <- !isTRUE(d$same) && !identical(pv$fitness[at], po$fitness)
        x[[paste0("history_changed_", v)]] <- !isTRUE(all.equal(dd$history, o$history))
        x[[paste0("seconds_", v)]] <- d$seconds
      }
      x$seconds_O <- r$O$seconds
    }
    rows[[length(rows) + 1L]] <- x
  }
}
bind <- function(rows) {
  columns <- unique(unlist(lapply(rows, names)))
  do.call(rbind, lapply(rows, function(y) { for (n in setdiff(columns, names(y))) y[[n]] <- NA; y[columns] }))
}
fits <- bind(rows)
fits$scenario <- ifelse(fits$kind == "own", sub("^[^_]+_L[0-9]+_P[0-9]+_", "", fits$dataset), NA)
dir.create("report", showWarnings = FALSE)
utils::write.table(fits, "report/fits.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
options(width = 200)
cat("tasks:", nrow(fits), " errors:", sum(!is.na(fits$error)), "\n")
print(table(kind = fits$kind, check = fits$check))
f <- fits[fits$failed %in% TRUE, ]
cat("\nfailed fits by method, chosen candidate failed under O:\n")
print(table(method = f$method, chosen_failed = f$chosen_failed_O))
cat("\nchanged by A / B (predictions differ from O):\n")
print(table(method = f$method, chosen_failed = f$chosen_failed_O, changed_A = f$changed_A))
print(table(method = f$method, chosen_failed = f$chosen_failed_O, changed_B = f$changed_B))
cat("\nhealthy end point (smallest inner eigenvalue >= 2e-3), among failed fits whose chosen candidate failed:\n")
g <- f[f$chosen_failed_O %in% TRUE, ]
print(c(A = sum(g$healthy_A), B = sum(g$healthy_B), n = nrow(g)))
cat("... and among all fits that A / B change:\n")
print(c(A = sum(f$healthy_A[f$changed_A %in% TRUE]), nA = sum(f$changed_A %in% TRUE),
        B = sum(f$healthy_B[f$changed_B %in% TRUE]), nB = sum(f$changed_B %in% TRUE)))
cat("accepted (convergence 0): A", sum(f$convergence_A %in% 0), " B", sum(f$convergence_B %in% 0), " of", nrow(f), "\n")
cat("history changed: A", sum(f$history_changed_A %in% TRUE), " B", sum(f$history_changed_B %in% TRUE), "\n")
cat("largest change of a predicted relative fitness: A", max(f$max_change_A, na.rm = TRUE), " B", max(f$max_change_B, na.rm = TRUE), "\n")
