# WP2, step 10: the Salehi trajectories, what each target can score on them,
# and the non-overlapping subset. No fit is read; decided before any score.
#
#   Rscript wp2_realdata/10_inputs.R
#
# Reads (read only): the Salehi inputs, lineages and metadata of the rc
# freeze (RC_DATA/paper), the frozen coverage table of round 6ae2a24
# (results_rc/part1_paper/round_6ae2a24/tables/salehi_inputs.Rds) for the
# check below, and the frozen paper-benchmark code (RC_HOME/Code/paper/R).
# Needs karst 1.1.4 rc on the library path (the coverage rule uses its
# internal functions and the defaults of fit_sparse_joint()).
#
# Writes WP2_OUT/scores/wp2/:
#   inputs.tsv        one row per trajectory: sub-line (data set), PDX model,
#                     lineage type, passages, days per passage, sampling days,
#                     whether KARST can analyse each design (R/coverage.R,
#                     with min_cn = 0 as the paper benchmark), the passages in
#                     between (T3), the descendants with counts (T4-T6), forks
#                     (T6) and the non-overlapping subset of each target
#   descendants.tsv   one row per trajectory and descendant passage of its last
#                     passage within four levels of the parent links: depth,
#                     passages and days ahead, cells, treatment
#   passages.tsv      one row per trajectory and passage (input column): uid,
#                     passage number, day, cells
#   between.tsv       one row per trajectory and passage in between its first
#                     and last (T3): days from the first passage, cells
#   coverage_check.tsv  the coverage rule recomputed here against the frozen
#                     table (must agree on every trajectory and design)
#
# Exclusion (as the paper benchmark, R/coverage.R): an input with a time point
# that has no cell inside KARST's model domain cannot be fitted by KARST and
# is left out for every method, per design on the time points it fits.
#
# Non-overlapping subset (PLAN.md, WP2 rules), per target: among the
# analysable trajectories that have a row of the target, one per sub-line,
# the one with the most passages, ties by the earliest first passage, then by
# id (wp2_nonoverlap()). Targets: T2 any analysable trajectory; T3 three or
# more passages; T4 a daughter passage with counts; T6 a fork with at least
# two daughters with counts; T5 a descendant two to four parent links away.
source(file.path(Sys.getenv("ROUND_HOME"), "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
wp2_source_paper(paths)
suppressPackageStartupMessages(library(karst))
d <- wp2_read_data(paths)
meta <- d$meta
out <- paths$scores
dir.create(out, recursive = TRUE, showWarnings = FALSE)

tr <- wp2_parse_traj(sort(sub("\\.Rds$", "", d$inputs)))
tr$pdx <- NA_character_; tr$type <- wp2_lineage_type(tr$sample)
tr$days_per_passage <- NA_real_; tr$first_day <- NA_real_; tr$last_day <- NA_real_
tr$first_uid <- NA_integer_; tr$parent_uid <- NA_integer_
cov_rows <- list(); desc_rows <- list(); between_rows <- list(); passage_rows <- list()
cache <- new.env()
cells_of <- function(uid) {
  key <- as.character(uid)
  if (!exists(key, envir = cache, inherits = FALSE)) assign(key, wp2_counts_of(uid, d), envir = cache)
  get(key, envir = cache, inherits = FALSE)
}
for (i in seq_len(nrow(tr))) {
  id <- tr$traj[i]
  yi <- wp2_input(id, paths)
  li <- d$lineages[[id]]
  if (is.null(li)) stop("no lineage record for ", id)
  if (length(li$ids) != ncol(yi$x)) stop("passages of ", id, " differ between lineages.Rds and the input")
  pdx <- meta$PDX_id[match(li$ids[1L], meta$uid)]
  if (!isTRUE(all.equal(yi$dt, wp2_days_per_passage(pdx)))) stop("days per passage of ", id, " differ from the PDX rule")
  if (!identical(as.numeric(colnames(yi$x)), wp2_tp(li$ids, meta))) stop("time points of ", id, " differ from metadata")
  p <- as.numeric(colnames(yi$x))
  tr$pdx[i] <- pdx
  tr$days_per_passage[i] <- yi$dt
  tr$first_day[i] <- p[1L] * yi$dt
  tr$last_day[i] <- p[length(p)] * yi$dt
  tr$first_uid[i] <- li$ids[1L]
  tr$parent_uid[i] <- utils::tail(li$ids, 1L)
  passage_rows[[i]] <- data.frame(traj = id, column = seq_along(p), uid = li$ids, passage = p, day = p * yi$dt,
                                  cells = colSums(yi$x), stringsAsFactors = FALSE)
  # coverage rule of the paper benchmark, per design (2-passage: the same)
  for (design in c("ends", "all")) {
    y <- salehi_input(id, ends = design == "ends", list(salehi_inputs = paths$salehi_inputs))
    cov_rows[[length(cov_rows) + 1L]] <- cbind(traj = id, design = design,
                                               karst_input_coverage(y, wp2_pm, min_cn = 0), stringsAsFactors = FALSE)
  }
  # passages in between (T3)
  if (ncol(yi$x) > 2L) {
    j <- 2:(ncol(yi$x) - 1L)
    between_rows[[length(between_rows) + 1L]] <- data.frame(
      traj = id, column = j, uid = li$ids[j], passage = p[j], days = (p[j] - p[1L]) * yi$dt,
      cells = colSums(yi$x)[j], treat_first = meta$on_treatment[match(li$ids[1L], meta$uid)],
      treat = meta$on_treatment[match(li$ids[j], meta$uid)], stringsAsFactors = FALSE)
  }
  # descendants of the last passage (T4-T6)
  ds <- wp2_descendants(tr$parent_uid[i], meta)
  if (nrow(ds)) {
    ds$cells <- vapply(ds$uid, function(u) { v <- cells_of(u); if (is.null(v)) 0 else sum(v) }, numeric(1))
    ds$traj <- id
    ds$treat_parent <- meta$on_treatment[match(tr$parent_uid[i], meta$uid)]
    ds$treat_desc <- meta$on_treatment[match(ds$uid, meta$uid)]
    ds$desc_sample <- meta$datasetname[match(ds$uid, meta$uid)]
    desc_rows[[length(desc_rows) + 1L]] <- ds[c("traj", "uid", "depth", "passages_ahead", "days", "cells",
                                                 "treat_parent", "treat_desc", "desc_sample")]
  }
}
cov <- do.call(rbind, cov_rows)
desc <- do.call(rbind, desc_rows)
between <- do.call(rbind, between_rows)

# Check against the frozen coverage table of round 6ae2a24.
frozen <- readRDS(file.path(paths$round_tables, "salehi_inputs.Rds"))
key <- function(a, b) paste(a, b)
m <- match(key(cov$traj, cov$design), key(frozen$fi, frozen$design))
check <- data.frame(traj = cov$traj, design = cov$design, analysable = cov$analysable,
                    analysable_frozen = frozen$analysable[m], coverage = cov$coverage,
                    coverage_frozen = frozen$coverage[m], stringsAsFactors = FALSE)
check$agree <- !is.na(m) & check$analysable == check$analysable_frozen &
  abs(check$coverage - check$coverage_frozen) < 1e-12
wp2_write_tsv(check, file.path(out, "coverage_check.tsv"))
cat(sprintf("coverage rule: %d of %d trajectory-design rows agree with the frozen table\n", sum(check$agree),
            nrow(check)))
if (anyNA(check$agree) || !all(check$agree)) stop("the coverage rule differs from the frozen table; see coverage_check.tsv")

ce <- cov[cov$design == "ends", ]; ca <- cov[cov$design == "all", ]
tr$analysable_ends <- ce$analysable[match(tr$traj, ce$traj)]
tr$analysable_all <- ca$analysable[match(tr$traj, ca$traj)]
tr$coverage_ends <- ce$coverage[match(tr$traj, ce$traj)]
tr$coverage_all <- ca$coverage[match(tr$traj, ca$traj)]
tr$mid_left_out_all <- ca$mid_left_out[match(tr$traj, ca$traj)]
tr$n_between <- pmax(tr$passages - 2L, 0L)
dc <- desc[desc$cells > 0, ]
tr$n_desc <- as.integer(table(factor(desc$traj, tr$traj)))
tr$n_desc_counts <- as.integer(table(factor(dc$traj, tr$traj)))
tr$n_dec1_counts <- as.integer(table(factor(dc$traj[dc$depth == 1L], tr$traj)))
tr$max_days_desc <- vapply(tr$traj, function(t) { v <- dc$days[dc$traj == t]; if (length(v)) max(v) else NA_real_ },
                           numeric(1))
tr$fork <- tr$n_dec1_counts >= 2L
ok <- tr$analysable_ends %in% TRUE
tr$sub_T2 <- tr$traj %in% wp2_nonoverlap(tr, ok)
tr$sub_T3 <- tr$traj %in% wp2_nonoverlap(tr, ok & tr$passages >= 3L)
tr$sub_T4 <- tr$traj %in% wp2_nonoverlap(tr, ok & tr$n_dec1_counts >= 1L)
tr$sub_T5 <- tr$traj %in% wp2_nonoverlap(tr, ok & tr$n_desc_counts > tr$n_dec1_counts)
tr$sub_T6 <- tr$traj %in% wp2_nonoverlap(tr, ok & tr$fork)
wp2_write_tsv(tr, file.path(out, "inputs.tsv"))
wp2_write_tsv(desc, file.path(out, "descendants.tsv"))
wp2_write_tsv(between, file.path(out, "between.tsv"))
wp2_write_tsv(do.call(rbind, passage_rows), file.path(out, "passages.tsv"))

an <- tr[ok, ]
cat(sprintf("trajectories %d; analysable %d (all time points: %d of %d with 3+ passages)\n", nrow(tr), nrow(an),
            sum(tr$analysable_all & tr$passages >= 3L), sum(tr$passages >= 3L)))
cat(sprintf("analysable: with passages in between %d; with a daughter passage %d; with a descendant %d; forks %d\n",
            sum(an$passages >= 3L), sum(an$n_dec1_counts > 0), sum(an$n_desc_counts > an$n_dec1_counts), sum(an$fork)))
cat(sprintf("non-overlapping subset: T2 %d, T3 %d, T4 %d, T5 %d, T6 %d trajectories (sub-lines: %d)\n",
            sum(tr$sub_T2), sum(tr$sub_T3), sum(tr$sub_T4), sum(tr$sub_T5), sum(tr$sub_T6), length(unique(an$sample))))
