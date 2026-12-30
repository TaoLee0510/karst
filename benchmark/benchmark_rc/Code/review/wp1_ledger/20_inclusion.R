# WP1, part B: inclusion accounting (review points 1.3 and 1.13). Which
# observations entered each stored fit, per fit and per time point.
#
#   Rscript wp1_ledger/20_inclusion.R PART [OUT]
#     PART  paper_abm | paper_misseg | salehi | own
#     OUT   output folder (default: the round's ledger/)
#   writes OUT/inclusion_<PART>.tsv (gzipped when over 50 MB) and
#   OUT/inclusion_<PART>_checks.tsv (each stored record against the recomputation)
#
# Nothing is refitted. Reads, read only:
#   - the fits of round 6ae2a24 in the rc freeze (RC_FROZEN/part1_paper/
#     round_6ae2a24/fits/<source>/<input>/<design>/<method>/minobs_<m>/: run.Rds,
#     KARST's karst_fit.Rds, alfak's landscape.Rds) and the own benchmark's
#     fit records (RC_FROZEN/part2_own/round_6ae2a24/fits/<dataset>__<method>.rds);
#   - the inputs they were made from (RC_DATA/paper, RC_DATA/own_benchmark),
#     cut to each design by the round's own code (RC_HOME/Code/paper/R);
#   - the paper's published alfak fits (RC_DATA/reference/paper/processed).
#
# Methods (names of the round's folders; "alfak" there is alfak-dev):
#   karst              KARST 1.1.4 rc, anchored (default); the fits of round
#                      6ae2a24 equal 1.1.4 rc defaults
#   karst_pairwise     KARST, series = "pairwise"   (designs with > 2 time points)
#   karst_state_space  KARST, series = "state_space" (designs with > 2 time points)
#   alfak_dev          alfakR f93b2d2 (the round's "alfak"; the own benchmark's alfak)
#   alfak_main         alfakR 4ad82b0, the paper's published fits (its all-time-point
#                      design: ABM windows of 2, 4, 8 time points; Salehi trajectories)
#
# Rules (doc/karst_workflow.md; validation/sparse_joint/series_methods/README.md),
# applied with karst's own internal functions and fit_sparse_joint()'s defaults:
#   KARST majors: >= 1% of the cells at either time point that defines them and
#     >= 3 cells over those time points (the share is raised if the domain would
#     exceed max_states); domain ("states") = majors + every one-step neighbour.
#   Two time points: both define the majors; every cell on a domain state enters.
#   anchored, > 2 time points: majors from the first and the last time point; the
#     ends enter with every cell in the domain; a time point in between enters for
#     the majors only, weighted 1 / max(1, dispersion) (diagnostics$intermediate_weight);
#     a time point in between with no cell on a major is dropped
#     (diagnostics$dropped_samples), and the rest is fitted.
#   pairwise: each pair of consecutive time points has its own majors and domain; a
#     time point's cells enter in each pair it belongs to (a time point in between in
#     two: end of one pair, start of the next), on that pair's domain states.
#   state space: the states are the union of the pairs' domains; each time point's
#     cells on any of them enter once.
#   pairwise and state space leave out a time point until every pair has a cell in
#     its own domain at both its time points (sparse_joint_pair_left_out()); with
#     two time points left, the two-time-point fit.
#   A failed KARST fit (e.g. karst_domain_coverage_error) has its domain columns
#   computed by the same rule (what the fit's check saw) and no cells_used.
# alfak: frequent = total over all time points of the input >= minobs (alfak-dev,
#   get_frequent_karyotypes()) or > minobs (alfak-main 4ad82b0,
#   solve_fitness_bootstrap()). Their counts at every time point enter the fit.
#   One-step neighbours of the frequent karyotypes (not frequent themselves, no
#   copy number below 1: gen_all_neighbours()) enter through their counts at every
#   time point (zero if unobserved). Every other karyotype enters only by kriging.
#
# One row per fit and time point. Columns:
#   dataset, input, design, method, minobs   the fit (KARST: one fit for all minobs;
#                        a row per minobs folder, for joining the score tables)
#   status               the fit's run status (ok, failed; alfak_main: ok when its
#                        landscape exists, "no output" otherwise; own: the record's)
#   condition_class      KARST's error class of a failed fit
#   n_tp, n_tp_fitted    time points given, time points fitted (after dropping)
#   tp, tp_label, time, position   time point index, column name, time in days
#                        (column name x dt), first / between / last
#   dropped              KARST left this time point out
#   cells                cells of the time point
#   cells_major          KARST: cells on the fit's majors (pairwise / state space:
#                        the union of the pairs' majors)
#   cells_domain         KARST: cells on the fit's states (majors + neighbours; for
#                        pairwise and state space the union of the pair domains)
#   cells_outside        cells - cells_domain (KARST); cells on neither frequent
#                        karyotypes nor their neighbours (alfak)
#   cells_used           cells whose counts enter the fit at this time point
#                        (unweighted). KARST anchored in between: on majors only;
#                        pairwise: on the domain of the pairs it belongs to;
#                        dropped: 0. alfak: frequent + neighbours.
#   weight               weight of the time point's counted cells: anchored in
#                        between = intermediate_weight, dropped 0, otherwise 1
#   uses                 number of likelihood terms the time point's counts enter
#                        (pairwise in between 2; dropped 0; otherwise 1)
#   share_domain, share_used, share_frequent, share_frequent_nn   shares of `cells`
#   n_states, n_majors, n_dropped, dropped_tp   KARST fit size and dropped time points
#   intermediate_weight, intermediate_dispersion, convergence, optimisation,
#   history, history_class   KARST's record (history_class: "dt" or the fixed
#                        candidate chosen; for > 2 time points a fixed time or "other")
#   cells_frequent, cells_frequent_nn, n_frequent, n_frequent_nn,
#   n_frequent_nn_observed   alfak: cells on frequent karyotypes and on their
#                        one-step neighbours; numbers of each (neighbours: all
#                        generated, and those observed in the input)
#   check                "ok", or the stored-record checks that failed (see
#                        *_checks.tsv), or "no record"
args <- commandArgs(trailingOnly = TRUE)
part <- args[[1L]]
stopifnot(part %in% c("paper_abm", "paper_misseg", "salehi", "own"))
home <- Sys.getenv("ROUND_HOME", getwd())
out_dir <- if (length(args) >= 2L) args[[2L]] else file.path(home, "ledger")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
rc_home <- Sys.getenv("RC_HOME")
rc_data <- Sys.getenv("RC_DATA", file.path(rc_home, "data"))
rc_frozen <- Sys.getenv("RC_FROZEN", file.path(rc_home, "results_rc"))
fits_root <- file.path(rc_frozen, "part1_paper", "round_6ae2a24", "fits")
ref_root <- file.path(rc_data, "reference", "paper", "processed")
code <- file.path(rc_home, "Code", "paper", "R")
for (f in c("config.R", "abm.R", "salehi.R", "fit.R", "coverage.R")) source(file.path(code, f))
suppressPackageStartupMessages(library(karst))
cat("karst", as.character(utils::packageVersion("karst")), "from", find.package("karst"), "\n")
fsj <- formals(karst::fit_sparse_joint)
rule <- list(mf = eval(fsj$major_frequency), mc = eval(fsj$major_count), ms = eval(fsj$max_states),
             min_cn = eval(fsj$min_cn))
started <- Sys.time()

## KARST ----------------------------------------------------------------------

# Per time point of `x` (rows karyotypes, columns time points, as fit_karst()
# passes it to fit_sparse_joint()): cells, on majors, in the domain, used, and
# which time points are left out; attributes: states, majors, kept, coverage
# (as the fit's diagnostics$domain_coverage).
karst_inclusion <- function(x, method, min_cn, max_cn = NULL) {
  x <- as.matrix(x)
  storage.mode(x) <- "double"
  k <- ncol(x)
  x <- x[rowSums(x) > 0, , drop = FALSE]
  if (is.null(max_cn)) max_cn <- max(karst:::parse_karyotypes(rownames(x))) + 1L
  dom_args <- list(rule$mf, rule$mc, rule$ms, as.integer(min_cn), as.integer(max_cn))
  series <- c(karst = "anchored", karst_pairwise = "pairwise", karst_state_space = "state_space")[[method]]
  left_out <- integer()
  if (k > 2L && series != "anchored") {
    left_out <- do.call(karst:::sparse_joint_pair_left_out, c(list(x), dom_args))$left_out
  } else if (k > 2L) {
    d <- do.call(karst:::sparse_joint_domain, c(list(x), dom_args, list(major_columns = c(1L, k))))
    left_out <- karst:::sparse_joint_uncounted_samples(
      karst:::sparse_joint_domain_coverage(x, d, rule$mf, rule$mc), "majors")
  }
  kept <- setdiff(seq_len(k), left_out)
  nk <- length(kept)
  xk <- x[, kept, drop = FALSE]
  xk <- xk[rowSums(xk) > 0, , drop = FALSE]
  used <- matrix(FALSE, nrow(x), k)
  uses <- integer(k)
  if (nk > 2L && series != "anchored") {
    pd <- do.call(karst:::sparse_joint_pair_domains, c(list(xk), dom_args))
    states <- pd$labels
    majors <- states[seq_len(pd$n_major)]
    coverage <- do.call(karst:::sparse_joint_pair_coverage, c(list(xk), dom_args))
    for (j in seq_len(nk)) {
      adj <- intersect(c(j - 1L, j), seq_len(nk - 1L))
      lik <- if (series == "pairwise") states[rowSums(pd$member[, adj, drop = FALSE]) > 0] else states
      used[, kept[j]] <- rownames(x) %in% lik
      uses[kept[j]] <- if (series == "pairwise") length(adj) else 1L
    }
  } else {
    d <- do.call(karst:::sparse_joint_domain,
                 c(list(xk), dom_args, list(major_columns = if (nk > 2L) c(1L, nk) else NULL)))
    states <- d$labels
    majors <- states[seq_len(d$n_major)]
    coverage <- karst:::sparse_joint_domain_coverage(xk, d, rule$mf, rule$mc)
    for (j in seq_len(nk)) {
      between <- nk > 2L && j > 1L && j < nk
      used[, kept[j]] <- rownames(x) %in% (if (between) majors else states)
      uses[kept[j]] <- 1L
    }
  }
  on_major <- rownames(x) %in% majors
  in_domain <- rownames(x) %in% states
  out <- data.frame(tp = seq_len(k), cells = colSums(x), cells_major = colSums(x[on_major, , drop = FALSE]),
                    cells_domain = colSums(x[in_domain, , drop = FALSE]), cells_used = colSums(x * used),
                    dropped = seq_len(k) %in% left_out, uses = uses)
  attr(out, "states") <- states
  attr(out, "majors") <- majors
  attr(out, "left_out") <- left_out
  attr(out, "coverage") <- coverage
  attr(out, "max_cn") <- as.integer(max_cn)
  attr(out, "outside_karyotypes") <- sum(!in_domain)
  out
}

first_or_na <- function(x, na = NA_real_) if (is.null(x) || !length(x)) na else x[[1L]]

# The stored record of a KARST fit: the run.Rds of each minobs folder and the
# fit object (karst_fit.Rds, the same in every minobs folder; NULL for a
# failed fit), against the recomputation `inc`.
karst_checks <- function(inc, fit, run) {
  if (is.null(fit)) return(c(check = "no record"))
  s <- fit$summary
  dropped_rec <- if (is.null(run$dropped_samples)) integer() else as.integer(run$dropped_samples$sample)
  cov_rec <- run$domain_coverage
  cov_new <- attr(inc, "coverage")
  res <- c(states = setequal(attr(inc, "states"), s$karyotype),
           majors = setequal(attr(inc, "majors"), s$karyotype[s$major]),
           n_states = identical(as.integer(fit$diagnostics$n_states), length(attr(inc, "states"))),
           dropped = identical(sort(dropped_rec), sort(as.integer(attr(inc, "left_out")))),
           coverage = !is.null(cov_rec) && nrow(cov_rec) == nrow(cov_new) &&
             isTRUE(all(cov_rec$cells_in_domain == cov_new$cells_in_domain)) &&
             isTRUE(all(cov_rec$cells == cov_new$cells)),
           max_cn = identical(as.integer(fit$settings$max_cn), attr(inc, "max_cn")))
  c(check = if (all(res)) "ok" else paste(names(res)[!res], collapse = ";"))
}

karst_rows <- function(x, times, method, dirs, min_cn) {
  inc <- karst_inclusion(x, method, min_cn)
  fit <- NULL
  for (d in dirs) {
    p <- file.path(d, "karst_fit.Rds")
    if (file.exists(p)) { fit <- readRDS(p); break }
  }
  k <- ncol(x)
  n_fitted <- k - length(attr(inc, "left_out"))
  rows <- lapply(names(dirs), function(m) {
    rp <- file.path(dirs[[m]], "run.Rds")
    run <- if (file.exists(rp)) readRDS(rp) else list(status = "missing")
    # The fit itself ran: a failed fit records its error's class (R/fit.R);
    # a minobs whose conversion to alfak's files failed has none.
    fit_ran <- !identical(run$status, "missing") && is.null(run$condition_class)
    w <- first_or_na(run$intermediate_weight)
    weight <- ifelse(inc$dropped, 0, ifelse(seq_len(k) > 1L & seq_len(k) < k & !is.na(w) & k > 2L &
                                               method == "karst", w, 1))
    hp <- run$history_profile
    cand <- if (is.null(hp)) NA_integer_ else nrow(hp)
    hist <- first_or_na(run$history)
    hclass <- if (is.na(hist)) NA_character_ else if (n_fitted == 2L) karst_chosen_history(hist, cand) else
      karst_history_class(hist)
    r <- data.frame(minobs = m, status = run$status, condition_class = first_or_na(run$condition_class, NA_character_),
                    n_tp = k, n_tp_fitted = n_fitted, inc, cells_outside = inc$cells - inc$cells_domain,
                    weight = weight,
                    n_states = if (is.null(fit)) length(attr(inc, "states")) else fit$diagnostics$n_states,
                    n_majors = if (is.null(fit)) length(attr(inc, "majors")) else fit$diagnostics$n_major,
                    n_dropped = length(attr(inc, "left_out")),
                    dropped_tp = paste(colnames(x)[attr(inc, "left_out")], collapse = ","),
                    intermediate_weight = w, intermediate_dispersion = first_or_na(run$intermediate_dispersion),
                    convergence = first_or_na(run$convergence),
                    optimisation = first_or_na(run$optimisation$status, NA_character_),
                    history = hist, history_class = hclass, check = karst_checks(inc, fit, run)[["check"]],
                    stringsAsFactors = FALSE)
    if (!fit_ran) r$cells_used <- r$uses <- r$weight <- NA
    r
  })
  do.call(rbind, rows)
}

## alfak ----------------------------------------------------------------------

# One-step neighbours of the frequent karyotypes as alfak's
# gen_all_neighbours() makes them: +-1 on each chromosome, no copy number
# below 1, not frequent themselves (same in f93b2d2 and 4ad82b0).
alfak_neighbours <- function(fq) {
  if (!length(fq)) return(character())
  m <- do.call(rbind, lapply(strsplit(fq, ".", fixed = TRUE), as.integer))
  moved <- do.call(rbind, lapply(seq_len(ncol(m)), function(j) {
    up <- m
    up[, j] <- up[, j] + 1L
    dn <- m
    dn[, j] <- dn[, j] - 1L
    rbind(up, dn)
  }))
  moved <- moved[rowSums(moved < 1L) == 0L, , drop = FALSE]
  setdiff(unique(apply(moved, 1L, paste, collapse = ".")), fq)
}

alfak_rows <- function(x, minobs, build, status, landscape = NULL, record_frequent = NULL) {
  x <- as.matrix(x)
  storage.mode(x) <- "double"
  total <- rowSums(x)
  fq <- rownames(x)[if (build == "main") total > minobs else total >= minobs]
  nn <- alfak_neighbours(fq)
  is_fq <- rownames(x) %in% fq
  is_nn <- rownames(x) %in% nn
  res <- c()
  if (!is.null(landscape)) {
    res <- c(landscape_frequent = setequal(landscape$k[landscape$fq], fq),
             landscape_neighbours = setequal(landscape$k[landscape$nn], nn))
  }
  if (!is.null(record_frequent)) res <- c(res, record_frequent = identical(as.integer(record_frequent), length(fq)))
  check <- if (!length(res)) "no record" else if (all(res)) "ok" else paste(names(res)[!res], collapse = ";")
  cells <- colSums(x)
  data.frame(minobs = as.character(minobs), status = status, condition_class = NA_character_,
             n_tp = ncol(x), n_tp_fitted = ncol(x), tp = seq_len(ncol(x)), cells = cells,
             cells_frequent = colSums(x[is_fq, , drop = FALSE]), cells_frequent_nn = colSums(x[is_nn, , drop = FALSE]),
             n_frequent = length(fq), n_frequent_nn = length(nn), n_frequent_nn_observed = sum(is_nn & total > 0),
             dropped = FALSE, weight = 1, uses = 1L, check = check, stringsAsFactors = FALSE)
}

## Assembly -------------------------------------------------------------------

columns <- c("dataset", "input", "design", "method", "minobs", "status", "condition_class", "n_tp", "n_tp_fitted",
             "tp", "tp_label", "time", "position", "dropped", "cells", "cells_major", "cells_domain", "cells_outside",
             "cells_used", "weight", "uses", "share_domain", "share_used", "n_states", "n_majors", "n_dropped",
             "dropped_tp", "intermediate_weight", "intermediate_dispersion", "convergence", "optimisation", "history",
             "history_class", "cells_frequent", "cells_frequent_nn", "share_frequent", "share_frequent_nn",
             "n_frequent", "n_frequent_nn", "n_frequent_nn_observed", "check")

finish <- function(rows, dataset, input, design, method, x, times) {
  rows$dataset <- dataset
  rows$input <- input
  rows$design <- design
  rows$method <- method
  # benchmark_rc (Tao, 2026-12-03): alfak-main's ABM and varyMisseg rows come
  # from the ALFA-K paper's published fits and are a labelled reference; its
  # Salehi rows come from WP2's seeded fits
  rows$source <- if (method == "alfak_main" && part != "salehi") "paper_published_reference" else "benchmark_rc"
  k <- ncol(x)
  rows$tp_label <- colnames(x)[rows$tp]
  rows$time <- times[rows$tp]
  rows$position <- ifelse(rows$tp == 1L, "first", ifelse(rows$tp == k, "last", "between"))
  alfak <- !is.null(rows$cells_frequent)
  if (alfak) {
    rows$cells_used <- rows$cells_frequent + rows$cells_frequent_nn
    rows$cells_outside <- rows$cells - rows$cells_used
  }
  for (v in setdiff(columns, names(rows))) rows[[v]] <- NA
  rows$share_domain <- round(rows$cells_domain / rows$cells, 5)
  rows$share_used <- round(rows$cells_used / rows$cells, 5)
  rows$share_frequent <- round(rows$cells_frequent / rows$cells, 5)
  rows$share_frequent_nn <- round(rows$cells_frequent_nn / rows$cells, 5)
  rows[columns]
}

list_dirs <- function(path) basename(list.dirs(path, recursive = FALSE, full.names = TRUE))
minobs_dirs <- function(path) {
  d <- list.dirs(path, recursive = FALSE, full.names = TRUE)
  d <- d[grepl("^minobs_", basename(d))]
  stats::setNames(d, sub("^minobs_", "", basename(d)))[order(as.numeric(sub("^minobs_", "", basename(d))))]
}

# One input of the paper benchmark: every design and method folder of it,
# plus alfak-main's published fits. `get_input(design)` gives the input of a
# design (alfakR::alfak()'s yi), `main_dirs` alfak-main's folders by design.
paper_input <- function(dataset, input, fit_dir, get_input, min_cn, main_dirs) {
  out <- list()
  for (design in list_dirs(fit_dir)) {
    yi <- get_input(design)
    x <- as.matrix(yi$x)
    times <- input_times(yi)
    for (method in list_dirs(file.path(fit_dir, design))) {
      if (!method %in% c("karst", "karst_pairwise", "karst_state_space", "alfak")) {
        message("skipped method folder ", file.path(input, design, method))
        next
      }
      dirs <- minobs_dirs(file.path(fit_dir, design, method))
      if (!length(dirs)) next
      rows <- if (is_karst_method(method)) {
        tryCatch(karst_rows(x, times, method, dirs, min_cn),
                 error = function(e) { message(input, " ", design, " ", method, ": ", conditionMessage(e)); NULL })
      } else {
        do.call(rbind, lapply(names(dirs), function(m) {
          rp <- file.path(dirs[[m]], "run.Rds")
          run <- if (file.exists(rp)) readRDS(rp) else list(status = "missing")
          lp <- file.path(dirs[[m]], "landscape.Rds")
          alfak_rows(x, as.numeric(m), "dev", run$status, if (file.exists(lp)) readRDS(lp) else NULL)
        }))
      }
      if (is.null(rows)) next
      out[[length(out) + 1L]] <- finish(rows, dataset, input, design,
                                        if (method == "alfak") "alfak_dev" else method, x, times)
    }
  }
  for (design in names(main_dirs)) {
    yi <- get_input(design)
    x <- as.matrix(yi$x)
    dirs <- main_dirs[[design]]
    rows <- do.call(rbind, lapply(names(dirs), function(m) {
      lp <- file.path(dirs[[m]], "landscape.Rds")
      have <- file.exists(lp)
      alfak_rows(x, as.numeric(m), "main", if (have) "ok" else "no output", if (have) readRDS(lp) else NULL)
    }))
    out[[length(out) + 1L]] <- finish(rows, dataset, input, design, "alfak_main", x, input_times(yi))
  }
  do.call(rbind, out)
}

# alfak-main's folders of an ABM simulation: minobs_<m>_ntp_<w>, where window
# w is fitted with all its time points (w2_ends, w4_all, w8_all here).
abm_main_dirs <- function(path) {
  if (!dir.exists(path)) return(list())
  d <- list.dirs(path, recursive = FALSE, full.names = TRUE)
  d <- d[grepl("^minobs_[0-9]+_ntp_[0-9]+$", basename(d))]
  m <- sub("^minobs_([0-9]+)_ntp_.*$", "\\1", basename(d))
  w <- as.integer(sub("^.*_ntp_([0-9]+)$", "\\1", basename(d)))
  design <- ifelse(w == 2L, "w2_ends", sprintf("w%d_all", w))
  lapply(split(stats::setNames(d, m), design), function(v) v[order(as.numeric(names(v)))])
}

# INCL_LIMIT=n (a test run): only the first n inputs.
head_n <- function(v) {
  n <- suppressWarnings(as.integer(Sys.getenv("INCL_LIMIT", "")))
  if (is.na(n)) v else utils::head(v, n)
}

rows <- list()
if (part %in% c("paper_abm", "paper_misseg")) {
  source_name <- if (part == "paper_abm") "abm" else "misseg"
  raw <- file.path(rc_data, "paper", "raw", if (part == "paper_abm") "ABM" else "ABM_varyMisseg")
  ref <- file.path(ref_root, if (part == "paper_abm") "ABM" else "ABM_vary_misseg")
  sims <- head_n(list_dirs(file.path(fits_root, source_name)))
  for (i in seq_along(sims)) {
    sim <- read_abm_sim(sims[i], raw)
    get_input <- function(design) abm_input(sim, abm_designs[abm_designs$design == design, ])
    rows[[i]] <- paper_input(part, sims[i], file.path(fits_root, source_name, sims[i]), get_input, rule$min_cn,
                             abm_main_dirs(file.path(ref, sims[i])))
    if (i %% 25 == 0) cat(i, "/", length(sims), "simulations,", format(Sys.time() - started), "\n")
  }
} else if (part == "salehi") {
  paths <- list(salehi_inputs = file.path(rc_data, "paper", "processed", "salehi", "alfak_inputs"))
  wp2_fits <- Sys.getenv("WP2_FITS", file.path(home, "fits", "salehi"))  # as wp2_realdata/wp2_lib.R wp2_paths()
  trajs <- head_n(list_dirs(file.path(fits_root, "salehi")))
  for (i in seq_along(trajs)) {
    get_input <- function(design) salehi_input(trajs[i], ends = design == "ends", paths)
    # benchmark_rc (Tao, 2026-12-03): alfak-main's Salehi rows come from WP2's
    # seeded fits (both designs; "all" for 3 or more passages), not from the
    # paper's published fits; a WP2 fit that has not run stops the step
    passages <- ncol(get_input("all")$x)
    designs <- c("ends", if (passages >= 3L) "all")
    main <- stats::setNames(lapply(designs, function(d) {
      run_dirs <- file.path(wp2_fits, "alfak_main__b5e-05", sprintf("%s__%s__m%s", trajs[i], d, c(5, 10, 20)))
      not_run <- run_dirs[!file.exists(file.path(run_dirs, "run.Rds"))]
      if (length(not_run)) stop("WP2 alfak-main fit has not run: ", not_run[1L], call. = FALSE)
      stats::setNames(file.path(run_dirs, paste0("minobs_", c(5, 10, 20))), c("5", "10", "20"))
    }), designs)
    rows[[i]] <- paper_input("salehi", trajs[i], file.path(fits_root, "salehi", trajs[i]), get_input,
                             bench_settings$salehi$karst_args$min_cn, main)
    if (i %% 25 == 0) cat(i, "/", length(trajs), "trajectories,", format(Sys.time() - started), "\n")
  }
} else if (part == "own") {
  # KARST's own simulator benchmark, round 6ae2a24, held-out main table: two
  # time points per dataset. KARST = karst_sparse_joint_balance (the default;
  # min_cn 1, max_cn 8 as the round's config.R); karst_sparse_joint
  # (initial_state "free") has the same domain and is not listed. alfak =
  # alfak-dev (nn_prior "empirical"), minobs 5, 10, 20 on the core designs.
  own_fits <- file.path(rc_frozen, "part2_own", "round_6ae2a24", "fits")
  index <- utils::read.csv(file.path(rc_data, "own_benchmark", "dataset_index_heldout.csv"), stringsAsFactors = FALSE)
  index <- index[head_n(seq_len(nrow(index))), ]
  parse_detail <- function(s, key) {
    v <- regmatches(s, regexpr(paste0(key, "=[0-9]+"), s))
    if (length(v)) as.integer(sub(".*=", "", v)) else NA_integer_
  }
  for (i in seq_len(nrow(index))) {
    id <- index$dataset_id[i]
    d <- readRDS(file.path(rc_data, "own_benchmark", "datasets", paste0(id, ".rds")))
    x <- d$counts
    if (is.null(colnames(x))) colnames(x) <- c("t0", "t1")
    times <- c(d$t0, d$t0 + d$interval)
    out <- list()
    fp <- file.path(own_fits, paste0(id, "__karst_sparse_joint_balance.rds"))
    if (file.exists(fp)) {
      rec <- readRDS(fp)
      inc <- karst_inclusion(x, "karst", 1L, 8L)
      det <- rec$detail
      res <- c(n_states = identical(parse_detail(det, "states"), length(attr(inc, "states"))),
               n_majors = identical(parse_detail(det, "major"), length(attr(inc, "majors"))),
               outside_karyotypes = identical(parse_detail(det, "dropped"), attr(inc, "outside_karyotypes")))
      chk <- if (!identical(rec$status, "ok")) "no record" else if (all(res)) "ok" else
        paste(names(res)[!res], collapse = ";")
      r <- data.frame(minobs = NA_character_, status = rec$status, condition_class = NA_character_, n_tp = 2L,
                      n_tp_fitted = 2L, inc, cells_outside = inc$cells - inc$cells_domain,
                      weight = if (identical(rec$status, "ok")) 1 else NA_real_,
                      n_states = length(attr(inc, "states")), n_majors = length(attr(inc, "majors")), n_dropped = 0L,
                      dropped_tp = "", check = chk, stringsAsFactors = FALSE)
      if (!identical(rec$status, "ok")) r$cells_used <- r$uses <- NA
      out[[length(out) + 1L]] <- finish(r, "own", id, index$scenario[i], "karst", x, times)
    }
    for (m in c(5, 10, 20)) {
      fp <- file.path(own_fits, sprintf("%s__alfak_minobs%d.rds", id, m))
      if (!file.exists(fp)) next
      rec <- readRDS(fp)
      r <- alfak_rows(x, m, "dev", rec$status,
                      record_frequent = if (identical(rec$status, "ok")) parse_detail(rec$detail, "frequent") else NULL)
      out[[length(out) + 1L]] <- finish(r, "own", id, index$scenario[i], "alfak_dev", x, times)
    }
    rows[[i]] <- do.call(rbind, out)
    if (i %% 500 == 0) cat(i, "/", nrow(index), "datasets,", format(Sys.time() - started), "\n")
  }
}
tab <- do.call(rbind, rows)
if (is.null(tab)) stop("No fit found for ", part)
rownames(tab) <- NULL

path <- file.path(out_dir, paste0("inclusion_", part, ".tsv"))
utils::write.table(tab, path, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
if (file.size(path) > 50 * 1024^2) {
  con <- gzfile(paste0(path, ".gz"), "w")
  utils::write.table(tab, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  close(con)
  file.remove(path)
  path <- paste0(path, ".gz")
}
# Checks of the stored records, one row per fit (method, status, check).
fits <- tab[!duplicated(tab[c("input", "design", "method", "minobs")]), ]
checks <- stats::aggregate(list(fits = fits$input), fits[c("method", "status", "check")], length)
utils::write.table(checks, file.path(out_dir, paste0("inclusion_", part, "_checks.tsv")), sep = "\t", quote = FALSE,
                   row.names = FALSE)
print(checks, row.names = FALSE)
cat(nrow(tab), "rows,", nrow(fits), "fits ->", path, "in", format(Sys.time() - started), "\n")
