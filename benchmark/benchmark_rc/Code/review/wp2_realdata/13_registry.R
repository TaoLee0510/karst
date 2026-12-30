# WP2, step 13: every fit WP2 scores, its status, and the common karyotype
# supports of the scores. Runs once, after the alfak-main fits (step 12) and
# before any forecast or score (step 15). One job (reads ~5,000 landscapes).
#
#   Rscript wp2_realdata/13_registry.R [TRAJECTORY ...]
#
# Without arguments every analysable trajectory; with arguments only those
# (tests). Reads WP2_OUT/scores/wp2/inputs.tsv (step 10) and, read only, the
# fit folders (wp2_lib.R: round 6ae2a24 of the rc freeze for KARST, KARST
# pairwise, KARST state space and alfak-dev; the paper's published fits and
# this round's new fits for alfak-main).
#
# Writes WP2_OUT/scores/wp2/:
#   fits.tsv   one row per trajectory x design x method x minobs that WP2
#              attempts: where the fit is, its source, status ("ok", "failed",
#              "missing" = never run), message, CV score (diagnostic only),
#              landscape size, frequent karyotypes, and for KARST the
#              karyotypes of its model domain and the time points it dropped
#   supports/<trajectory>__m<minobs>.rds   list(k, t2, fits):
#     k   the common support of every forecast score of this trajectory and
#         minobs: the union of observed and fitted karyotypes (both designs,
#         every method). Forecasts are zero outside their
#         own landscape; counts, the uniform floor of the log score and the
#         "no change" baseline are the same for every fit.
#     t2  per design, the common frequent karyotypes of T2: the karyotypes
#         frequent in every fit of the design that ran (alfak-dev and KARST:
#         at least minobs cells over the fitted time points; alfak-main: more
#         than minobs), and, for KARST's fits, inside the model domain (where
#         KARST has an expected count).
#   no_change.tsv   log scores from observed starting frequencies on the common
#                   support, including trajectories with no successful fits.
#
# Attempted fits: designs "ends" (analysable trajectories by the "ends" rule)
# and "all" (trajectories of 3 or more passages analysable by the "all"
# rule); methods KARST and alfak-dev on both designs, KARST pairwise and
# state space on "all", alfak-main on both (wp2_lib.R wp2_fit_location()).
source(file.path(Sys.getenv("ROUND_HOME"), "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
args <- commandArgs(trailingOnly = TRUE)
tr <- utils::read.delim(file.path(paths$scores, "inputs.tsv"), stringsAsFactors = FALSE)
tr <- tr[tr$analysable_ends %in% TRUE | tr$analysable_all %in% TRUE, ]
if (length(args)) {
  if (!all(args %in% tr$traj)) stop("not analysable or unknown: ", paste(setdiff(args, tr$traj), collapse = ", "))
  tr <- tr[tr$traj %in% args, ]
}
sup_dir <- file.path(paths$scores, "supports")
dir.create(sup_dir, recursive = TRUE, showWarnings = FALSE)
started <- proc.time()[["elapsed"]]
rows <- list()
baselines <- list()
d <- wp2_read_data(paths)
desc <- utils::read.delim(file.path(paths$scores, "descendants.tsv"), stringsAsFactors = FALSE)
for (i in seq_len(nrow(tr))) {
  id <- tr$traj[i]
  x <- as.matrix(wp2_input(id, paths)$x)
  last <- ncol(x)
  children <- desc[desc$traj == id & desc$cells > 0, ]
  mid <- if (last > 2L) seq.int(2L, last - 1L) else integer()
  observed <- lapply(seq_len(last), function(j) stats::setNames(x[x[, j] > 0, j], rownames(x)[x[, j] > 0]))
  child_counts <- lapply(children$uid, wp2_counts_of, d = d)
  targets <- c(observed[mid], child_counts)
  target_units <- c(paste0("c", mid, recycle0 = TRUE), paste0("u", children$uid, recycle0 = TRUE))
  observed_support <- unique(unlist(lapply(c(observed, child_counts), names), use.names = FALSE))
  designs <- c(if (tr$analysable_ends[i] %in% TRUE) "ends", if (tr$passages[i] >= 3L && tr$analysable_all[i] %in% TRUE) "all")
  for (m in wp2_minobs) {
    k_union <- observed_support
    fq_sets <- list()
    fit_rows <- list()
    for (design in designs) {
      fq_sets[[design]] <- list()
      for (j in seq_len(nrow(wp2_methods))) {
        method <- wp2_methods$method[j]
        if (!design %in% strsplit(wp2_methods$designs[j], ";")[[1L]]) next
        loc <- wp2_fit_location(id, design, method, m, tr$passages[i], paths)
        st <- wp2_fit_status(loc)
        r <- data.frame(traj = id, design = design, method = method, minobs = m, source = loc$source, dir = loc$dir,
                        status = st$status, message = gsub("[\t\n\r]+", " ", st$message), xv = NA_real_,
                        n_k = NA_integer_, n_fq = NA_integer_, n_domain = NA_integer_, dropped = NA_character_,
                        stringsAsFactors = FALSE)
        if (st$status == "ok") {
          ls <- readRDS(file.path(loc$dir, "landscape.Rds"))
          k <- as.character(ls$k)
          fq <- k[as.logical(ls$fq)]
          r$n_k <- length(k); r$n_fq <- length(fq); r$xv <- wp2_xval_score(loc$dir)
          if (startsWith(method, "karst")) {
            fit <- readRDS(file.path(loc$dir, "karst_fit.Rds"))
            dom <- as.character(fit$summary$karyotype)
            r$n_domain <- length(dom)
            dr <- fit$diagnostics$dropped_samples
            r$dropped <- if (is.null(dr) || !NROW(dr)) "" else paste(dr$timepoint, collapse = ",")
            fq <- intersect(fq, dom)
          }
          k_union <- union(k_union, k)
          fq_sets[[design]][[method]] <- fq
        }
        fit_rows[[length(fit_rows) + 1L]] <- r
      }
    }
    fr <- do.call(rbind, fit_rows)
    rows[[length(rows) + 1L]] <- fr
    t2 <- lapply(fq_sets, function(s) if (length(s)) sort(Reduce(intersect, s)) else character(0))
    k_union <- sort(k_union)
    if (length(targets)) {
      starts <- list(wp2_on(observed[[1L]], k_union), wp2_on(observed[[last]], k_union))
      ls <- vapply(seq_along(targets), function(j) {
        y <- wp2_on(targets[[j]], k_union)
        q <- starts[[if (j <= length(mid)) 1L else 2L]]
        c(wp2_loglik(y, q, 1e-2), wp2_loglik(y, q, 1e-3))
      }, numeric(2))
      baselines[[length(baselines) + 1L]] <- data.frame(traj = id, minobs = m, unit = target_units,
                                                        ll_e2 = ls[1L, ], ll_e3 = ls[2L, ])
    }
    wp2_save_atomic(list(traj = id, minobs = m, k = k_union, t2 = t2,
                         fits = fr[c("design", "method", "status", "n_k", "n_fq")]),
                    file.path(sup_dir, sprintf("%s__m%s.rds", id, m)))
  }
}
fits <- do.call(rbind, rows)
fits_file <- if (length(args)) "fits_subset.tsv" else "fits.tsv"
wp2_write_tsv(fits, file.path(paths$scores, fits_file))
wp2_write_tsv(do.call(rbind, baselines), file.path(paths$scores, if (length(args)) "no_change_subset.tsv" else "no_change.tsv"))
cat(sprintf("%d trajectories, %d fits attempted in %.0f s\n", nrow(tr), nrow(fits), proc.time()[["elapsed"]] - started))
print(stats::aggregate(n ~ method + design + status, data = transform(fits, n = 1), FUN = sum))
