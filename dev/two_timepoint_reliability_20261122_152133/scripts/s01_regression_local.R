# Step 01 (local part): recompute the OLD P1 benchmarks from OLD's per-pair
# records with OLD's own scorer (evaluated in memory with its writes masked),
# compare with OLD's TSV (1e-10) and JSON (1e-8), register the historical
# horizon and multi-time-point numbers, and merge the HPC endpoint regression
# (p1/regression/*.rds) into manifest/regression.tsv.
#   Rscript scripts/s01_regression_local.R     (run in the run folder)
run <- getwd()
old <- normalizePath(file.path(run, "..", "p1_p2_20261121_2328"))
repo <- normalizePath(file.path(run, "..", ".."))
rows <- list()
add <- function(item, input, version, expected, observed, tol, kind) {
  d <- if (is.numeric(expected) && is.numeric(observed)) abs(observed - expected) else NA_real_
  ok <- if (is.na(d)) identical(as.character(expected), as.character(observed)) else d <= tol
  rows[[length(rows) + 1L]] <<- data.frame(item = item, input = input, version = version, kind = kind,
    expected = if (is.numeric(expected)) as.character(signif(expected, 12)) else as.character(expected),
    observed = if (is.numeric(observed)) as.character(signif(observed, 12)) else as.character(observed),
    difference = d, tolerance = tol, conclusion = if (ok) "pass" else "FAIL", stringsAsFactors = FALSE)
}

## ---- OLD scorer, in memory ----
env <- new.env()
# The OLD script's file writes are replaced by no-ops in memory (its text is
# read, not changed on disk).
assign("write_noop", function(...) invisible(NULL), envir = env)
assign("dir.create", function(...) invisible(FALSE), envir = env)
src <- readLines(file.path(old, "scripts", "p1_evaluate.R"))
src <- gsub("utils::write.table(", "write_noop(", src, fixed = TRUE)
src <- gsub("writeLines(", "write_noop(", src, fixed = TRUE)
owd <- setwd(old)
sink("/dev/null"); for (e in parse(text = src)) eval(e, env); sink()
setwd(owd)
v <- jsonlite::fromJSON(file.path(old, "p1", "verdict.json"))
ss <- utils::read.delim(file.path(old, "p1", "source_scores.tsv"), stringsAsFactors = FALSE)
r <- env$res
inp <- "OLD p1/collect + p1/inventory"
add("fold mean W-N", inp, "OLD scorer", v$fold_mean$WN, r$WN$mean, 1e-8, "historical (JSON)")
add("fold mean W-K", inp, "OLD scorer", v$fold_mean$WK, r$WK$mean, 1e-8, "historical (JSON)")
add("fold mean W-P", inp, "OLD scorer", v$fold_mean$WP, r$WP$mean, 1e-8, "historical (JSON)")
add("seed block 1-5 W-N", inp, "OLD scorer", v$fold_mean$WN_b1, r$WN_b1$mean, 1e-8, "historical (JSON)")
add("seed block 6-10 W-N", inp, "OLD scorer", v$fold_mean$WN_b2, r$WN_b2$mean, 1e-8, "historical (JSON)")
add("common fallback W-N", inp, "OLD scorer", v$fallback$WN, env$fallback$WN$mean, 1e-8, "historical (JSON)")
add("final w", inp, "OLD scorer", v$final_w, env$final$w, 1e-12, "historical (JSON)")
add("final pi", inp, "OLD scorer", v$final_pi, env$final_pi, 1e-8, "historical (JSON)")
add("target coverage", inp, "OLD scorer", v$coverage, env$coverage, 1e-8, "historical (JSON)")
for (s in ss$source) for (m in c("WN", "WK", "WP", "WN_b1", "WN_b2", "fallback_WN")) {
  obs <- switch(m, fallback_WN = env$fallback$WN$by_source[[s]], r[[m]]$by_source[[s]])
  add(paste("source", s, m), inp, "OLD scorer", ss[[m]][ss$source == s], obs, 1e-10, "historical (TSV)")
}
add("N-P (fold mean, = W-P - (W-N))", inp, "OLD scorer", 0.749166, r$WP$mean - r$WN$mean, 5e-7, "historical (plan value)")
MP <- env$MP
MP$S_Wf <- vapply(MP$key, function(k) env$row_score(k, "W", env$final_pi, w = env$final$w), 0)
MP$S_Nf <- vapply(MP$key, function(k) env$row_score(k, "N", env$final_pi), 0)
MP$WNf <- MP$S_Wf - MP$S_Nf
add("final w on the data that chose it, W-N", inp, "OLD scorer", 0.015131, env$hmean(MP, "WNf")$overall, 5e-7,
    "historical (same data, not out of fold)")

## ---- historical horizon and multi-time-point numbers (registered, not recomputed) ----
h <- utils::read.csv(file.path(repo, "validation/sparse_joint/salehi_horizon/results/6ae2a24/report/gain_by_horizon.csv"))
h <- h[h$method == "karst", ]
for (i in seq_len(nrow(h)))
  add(paste0("1.1.3 two-point KARST - parent persistence, horizon ", h$subset[i], " (rows ", h$rows[i], ", trajectories ",
             h$trajectories[i], "; rows = trajectory x minobs x passage, common-support score)"),
      "validation/sparse_joint/salehi_horizon/results/6ae2a24/report/gain_by_horizon.csv", "6ae2a24",
      h$gain[i], h$gain[i], 0, "historical (registered)")
pv <- utils::read.csv(file.path(repo, "validation/sparse_joint/salehi_horizon/results/6ae2a24/report_all/paired_all_vs_ends.csv"))
pa <- utils::read.csv(file.path(repo, "validation/sparse_joint/salehi_horizon/results/6ae2a24/report_all/paired_all.csv"))
for (cmp in c("all:anchored - ends:anchored", "all:state_space - ends:anchored")) {
  x <- pv[pv$horizon == "all" & pv$comparison == cmp, ]
  add(paste0(cmp, " (rows ", x$rows, ", lineage interval [", round(x$low_lineage, 6), ", ", round(x$high_lineage, 6), "])"),
      "report_all/paired_all_vs_ends.csv", "6ae2a24", x$difference, x$difference, 0, "historical (registered)")
}
for (cmp in c("all:state_space - all:anchored", "all:pairwise - all:anchored")) {
  x <- pa[pa$horizon == "all" & pa$comparison == cmp, ]
  add(paste0(cmp, " (rows ", x$rows, ")"), "report_all/paired_all.csv", "6ae2a24", x$difference, x$difference, 0,
      "historical (registered)")
}

## ---- HPC endpoint regression ----
for (f in list.files(file.path(run, "p1", "regression"), pattern = "\\.rds$", full.names = TRUE)) {
  g <- readRDS(f); id <- g$id; ver <- "this run, HPC, lib karst_ttr"
  add("fit stage vs OLD (fit_failed or fit ok)", id, ver, if (g$old_status == "fit_failed") "fit_failed" else "ok",
      sub(":.*", "", sub("fit_ok", "ok", g$fit_status)), 0, "current baseline")
  if (!is.null(g$export_status)) add("export status", id, ver, if (g$old_status == "export_failed") "export failed" else "ok",
                                     if (identical(g$export_status, "ok")) "ok" else "export failed", 0, "current baseline")
  if (!is.null(g$vs_old_fit$max_diff_relative)) {
    add("fit relative fitness, max |new - OLD|", id, ver, 0, g$vs_old_fit$max_diff_relative, 0, "current baseline")
    add("fit domain identical to OLD", id, ver, TRUE, g$vs_old_fit$same_domain, 0, "current baseline")
  }
  if (!is.null(g$landscape_max_diff)) add("minobs-10 landscape mean, max |new - OLD|", id, ver, 0, g$landscape_max_diff, 1e-10, "current baseline")
  if (!is.null(g$E_identical)) add("E identical (labels and order) to OLD", id, ver, TRUE, g$E_identical, 0, "current baseline")
  if (!is.null(g$K_max_diff)) add("K on E, max |new - OLD|", id, ver, 0, g$K_max_diff, 1e-10, "current baseline")
  if (!is.null(g$N_const_diff)) add("N constant, |new - OLD|", id, ver, 0, g$N_const_diff, 1e-10, "current baseline")
  if (!is.null(g$S_ends_exact)) add("S(0) = N and S(1) = K exactly", id, ver, TRUE, g$S_ends_exact, 0, "current baseline")
  if (!is.null(g$S_interior_between)) add("S(0.1, 0.25, 0.5) between N and K", id, ver, TRUE, g$S_interior_between, 0, "current baseline")
  for (m in c("K", "N")) if (!is.null(g[[paste0("abm_", m, "_max_diff")]]))
    add(paste("ABM", m, "seed 1, max |new - OLD| over target days"), id, ver, 0, g[[paste0("abm_", m, "_max_diff")]], 1e-10, "current baseline")
  if (!is.null(g$two_point_series_vs_anchored)) for (s in names(g$two_point_series_vs_anchored)) {
    c2 <- g$two_point_series_vs_anchored[[s]]
    add(paste("two time points:", s, "vs anchored, max |relative fitness diff|"), id, ver, 0, c2$max_diff_relative, 1e-10, "current baseline")
    add(paste("two time points:", s, "vs anchored, reference fitness diff"), id, ver, 0, c2$max_diff_reference, 1e-10, "current baseline")
    add(paste("two time points:", s, "vs anchored, same domain and majors"), id, ver, TRUE, isTRUE(c2$same_domain) && isTRUE(c2$same_majors), 0, "current baseline")
  }
  if (!is.null(g$multi)) for (s in names(g$multi)) {
    mm <- g$multi[[s]]
    add(paste0("all time points: ", s, " reaches its branch (effective series; times fitted; export)"), id, ver,
        "fit_ok", mm$status, 0, "current baseline")
    rows[[length(rows)]]$observed <- paste0(mm$status, "; effective=", mm$effective, "; fitted times=",
                                           paste(mm$times_fitted, collapse = ","), " of ", paste(mm$times_input, collapse = ","),
                                           "; dropped=", NROW(mm$dropped), "; export=", mm$export, "; convergence=", mm$convergence)
  }
}
out <- do.call(rbind, rows)
utils::write.table(out, file.path(run, "manifest", "regression.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("rows:", nrow(out), " FAIL:", sum(out$conclusion == "FAIL"), "\n")
print(out[out$conclusion == "FAIL", c("item", "input", "expected", "observed", "difference")])
