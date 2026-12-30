# Step `audit`: the daughter UID audit of the Fig. 2c two-time-point panel,
# rebuilt from this round's tables (no stored producer existed; the old chain
# started from fig2c_two_timepoints/daughter_angles.tsv).
#
#   Rscript audit/build_audit.R -          (through Code/rc/hpc/submit_rc_args.sh)
#
# 1. The Ver10 selection (R/selection.R) of the two "2 time points" fits,
#    ALFA-K dev2 and KARST: per trajectory the minobs with the best CV score
#    (xv > 0), per forecast origin the trajectory with the best CV score, rows
#    at the evaluation day (25 for p53 lines, 15 otherwise), metric
#    "euclidean", finite angle (the Fig. 2c values).
# 2. The score rows hold no daughter uid. The paper's scorer
#    (Code/rc/paper/R/metrics_salehi.R) scores, for every daughter uid in
#    lineages[[fi]]$dec1, the last two columns of the first input file whose
#    name holds the daughter's "<datasetname>_<timepoint>", restricted to the
#    fit's landscape list. For each selected row the daughter is identified by
#    recomputing, per daughter, the parent-to-daughter centroid distance on
#    that list (`base`), the daughter's entropy on it (`entropy_true`) and its
#    treatment (`test_treat`): exactly one daughter must match (1e-7), and no
#    daughter may match two rows. The scorer's file is checked to hold the
#    same parent and daughter counts as the daughter's two-passage edge.
# 3. One row per held-out daughter of either selection, with both methods'
#    windows, minobs, CV scores and plotted angles, and for ALFA-K-selected
#    daughters the columns its consumers need: KARST's angle at ALFA-K's
#    window and minobs, the full-population angle of ALFA-K's archived
#    forecast (mean of its five replicates at the evaluation day, full parent
#    to full daughter), and the shares of parent and daughter cells on
#    ALFA-K's karyotype list.
#
# Writes audit/daughter_angles.tsv and audit/excluded_rows.tsv (evaluation
# rows of the selection with a non-finite angle, left out of Fig. 2c as in
# Ver10).

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
source(file.path(chain_dir, "R", "selection.R"))
# the full lineage map (salehi_lineage_map) for the group label: Ver10's
# selection types only 12 lines (its day rule: no type = 15 days), so a
# selected trajectory of another line (e.g. SA609TIIDT) keeps Ver10's day rule
# and is grouped by the full map, as Ver10's Fig. 2c included it
source(file.path(F2C$code, "paper", "R", "metrics_salehi.R"))
full_group <- function(fi) {
  pdx <- vapply(strsplit(fi, "_", fixed = TRUE), function(p) paste(p[1:(length(p) - 6)], collapse = "_"), "")
  unname(salehi_lineage_map[sub("_[^_]+$", "", pdx)])
}
step <- "audit"
inputs <- f2c_need(c(file.path(F2C$tables, c("salehi_scores.Rds", "salehi_inputs.Rds")), F2C$lineages, F2C$meta))
outputs <- file.path(F2C$audit, c("daughter_angles.tsv", "excluded_rows.tsv"))
f2c_skip_if_done(step)

S <- f2c_salehi()
sc <- salehi_scores_labelled(F2C$tables, methods = c("karst", "alfak"))
sc <- sc[sc$fit %in% F2C_FITS & sc$design == "ends", ]

## 1. The Ver10 selection -------------------------------------------------------------
sel <- do.call(rbind, lapply(F2C_FITS, function(f) {
  s <- select_paper(sc[sc$fit == f, ])
  if (is.null(s)) stop("no ", f, " fit passes the selection (xv > 0)", call. = FALSE)
  e <- eval_rows(s)
  if (is.null(e) || !nrow(e)) stop("no ", f, " fit has an evaluation day", call. = FALSE)
  e
}))
sel <- sel[sel$eval_tp & sel$metric == "euclidean", ]
excluded <- sel[!is.finite(sel$angle), c("fit", "fi", "min_obs", "tt", "test_treat", "angle")]
sel <- sel[is.finite(sel$angle), ]
for (f in F2C_FITS) if (!any(sel$fit == f)) stop("no finite Fig. 2c angle for ", f, call. = FALSE)
sel$group <- full_group(sel$fi)
if (anyNA(sel$group)) stop("selected trajectories of a line the lineage map lacks: ",
                           paste(unique(sel$fi[is.na(sel$group)]), collapse = ", "), call. = FALSE)

## 2. Daughter of each score row --------------------------------------------------------
checked <- new.env()
scorer_check <- function(dj, e) {
  key <- as.character(dj)
  if (!is.null(checked[[key]])) return(invisible())
  m <- match(dj, S$meta$uid)
  fj <- paste(S$meta$datasetname[m], S$meta$timepoint[m], sep = "_")
  hit <- S$files[grepl(fj, S$files)]
  if (!length(hit)) stop("the paper scorer finds no input file for daughter uid ", dj, call. = FALSE)
  a <- readRDS(f2c_need(F2C$inputs, hit[1]))$x
  a <- a[, (ncol(a) - 1L):ncol(a), drop = FALSE]
  a <- a[rowSums(a) > 0, , drop = FALSE]
  b <- S$counts(e)
  b <- b[rowSums(b) > 0, , drop = FALSE]
  if (!(ncol(b) == 2L && setequal(rownames(a), rownames(b)) && all(a[rownames(b), ] == b)))
    stop("the paper scorer's file ", hit[1], " does not hold the counts of edge ", e, " (daughter uid ", dj, ")",
         call. = FALSE)
  checked[[key]] <- TRUE
}
sig_cache <- new.env()
daughter_signature <- function(fi, method, min_obs) {
  key <- paste(fi, method, min_obs)
  if (!is.null(sig_cache[[key]])) return(sig_cache[[key]])
  if (is.null(S$lin[[fi]])) stop("trajectory not in lineages.Rds: ", fi, call. = FALSE)
  k <- as.character(readRDS(f2c_need(F2C$fits, fi, "ends", method, paste0("minobs_", min_obs), "landscape.Rds"))$k)
  rows <- lapply(S$lin[[fi]]$dec1, function(dj) {
    e <- S$edge_of(dj)
    if (is.na(e)) return(NULL)  # no input file: the scorer gives this daughter no row
    scorer_check(dj, e)
    x <- S$counts(e)
    x <- x[rownames(x) %in% k, , drop = FALSE]
    if (!nrow(x) || any(colSums(x) <= 0)) return(NULL)  # no cell on the list: no row either
    coords <- karst:::parse_karyotypes(rownames(x))
    freq <- sweep(x, 2, colSums(x), "/")
    change <- colSums(coords * (freq[, 2] - freq[, 1]))
    p <- freq[freq[, 2] > 0, 2]
    data.frame(daughter_uid = as.integer(dj), edge = e, base = sqrt(sum(change^2)), entropy = -sum(p * log(p)),
               treat = as.character(S$meta$on_treatment[match(dj, S$meta$uid)]), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  if (is.null(out)) stop("no scorable daughter of ", fi, " (", method, ", minobs ", min_obs, ")", call. = FALSE)
  sig_cache[[key]] <- out
  out
}
# Rows of one fit folder at one day -> the matching daughters (same order).
identify <- function(g, method) {
  sig <- daughter_signature(g$fi[1], method, g$min_obs[1])
  j <- vapply(seq_len(nrow(g)), function(i) {
    hit <- which(abs(sig$base - g$base[i]) < 1e-7 & abs(sig$entropy - g$entropy_true[i]) < 1e-7 &
                   sig$treat == as.character(g$test_treat[i]))
    if (length(hit) != 1L) stop(sprintf("%s %s minobs %s day %s: a score row matches %d daughters", g$fi[1], method,
                                        g$min_obs[1], g$tt[i], length(hit)), call. = FALSE)
    hit
  }, integer(1))
  if (anyDuplicated(j)) stop(g$fi[1], " ", method, " minobs ", g$min_obs[1], ": two score rows match one daughter",
                             call. = FALSE)
  sig[j, , drop = FALSE]
}
origin_of <- function(fi) sub("_l_\\d+_d1_\\d+_d2_\\d+$", "", fi)

picked <- lapply(names(F2C_FITS), function(m) {
  x <- sel[sel$fit == F2C_FITS[[m]], ]
  parts <- lapply(split(x, paste(x$fi, x$min_obs, x$tt, sep = "|")), function(g) {
    d <- identify(g, m)
    data.frame(daughter_uid = d$daughter_uid, edge = d$edge, window = g$fi, minobs = as.integer(g$min_obs),
               cv = g$xv, angle = g$angle, observed_change_on_list = g$base, forecast_day = as.integer(g$tt),
               group = g$group, origin = origin_of(g$fi), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, parts)
  if (anyDuplicated(out$daughter_uid)) stop(m, ": a daughter is selected twice", call. = FALSE)
  if (anyDuplicated(unique(out[c("origin", "window")])$origin)) stop(m, ": two windows for one origin", call. = FALSE)
  out
})
names(picked) <- names(F2C_FITS)

## 3. One row per held-out daughter ------------------------------------------------------
uids <- sort(unique(c(picked$alfak$daughter_uid, picked$karst$daughter_uid)))
A <- picked$alfak[match(uids, picked$alfak$daughter_uid), ]
K <- picked$karst[match(uids, picked$karst$daughter_uid), ]
shared <- function(col) {
  a <- A[[col]]
  k <- K[[col]]
  both <- !is.na(a) & !is.na(k)
  if (any(a[both] != k[both])) stop(col, " differs between the ALFA-K and KARST selections", call. = FALSE)
  ifelse(is.na(a), k, a)
}
window_any <- ifelse(is.na(A$window), K$window, A$window)
parent_uid <- vapply(window_any, function(w) as.integer(utils::tail(S$lin[[w]]$ids, 1)), integer(1))
edge <- shared("edge")
for (i in seq_along(uids)) {
  if (!identical(as.integer(S$edges[[edge[i]]]$ids), c(parent_uid[i], uids[i])))
    stop("edge ", edge[i], " is not parent ", parent_uid[i], " -> daughter ", uids[i], call. = FALSE)
  for (w in stats::na.omit(c(A$window[i], K$window[i])))
    if (!uids[i] %in% S$lin[[w]]$dec1 || utils::tail(S$lin[[w]]$ids, 1) != parent_uid[i])
      stop("daughter ", uids[i], " is not a daughter of the last passage of ", w, call. = FALSE)
}
audit <- data.frame(parent_uid = parent_uid, daughter_uid = uids, parent = S$label(parent_uid), daughter = S$label(uids),
                    group = shared("group"), origin = shared("origin"), forecast_day = shared("forecast_day"),
                    edge = edge,
                    selection = ifelse(!is.na(A$window) & !is.na(K$window), "both",
                                       ifelse(is.na(K$window), "ALFA-K only", "KARST only")),
                    window_KARST = K$window, minobs_KARST = K$minobs, cv_KARST = K$cv,
                    plotted_angle_KARST = K$angle, observed_change_on_list_KARST = K$observed_change_on_list,
                    window_ALFAK = A$window, minobs_ALFAK = A$minobs, cv_ALFAK = A$cv,
                    plotted_angle_ALFAK = A$angle, observed_change_on_list_ALFAK = A$observed_change_on_list,
                    stringsAsFactors = FALSE)
rownames(audit) <- NULL

karst_rows <- sc[sc$fit == F2C_FITS[["karst"]] & sc$metric == "euclidean" & is.finite(sc$angle), ]
extras <- do.call(rbind, lapply(seq_len(nrow(audit)), function(i) {
  r <- audit[i, ]
  none <- data.frame(angle_KARST_on_ALFAK_selection = NA_real_, cv_KARST_on_ALFAK_selection = NA_real_,
                     full_population_angle_ALFAK = NA_real_, parent_fraction_in_list_ALFAK = NA_real_,
                     daughter_fraction_in_list_ALFAK = NA_real_)
  if (is.na(r$window_ALFAK)) return(none)
  # KARST's score at ALFA-K's window, minobs and day (NA when KARST has none;
  # alfak_windows/score.R then stops)
  g <- karst_rows[karst_rows$fi == r$window_ALFAK & karst_rows$min_obs == as.character(r$minobs_ALFAK) &
                    karst_rows$tt == r$forecast_day, ]
  if (nrow(g)) {
    d <- identify(g, "karst")
    j <- match(r$daughter_uid, d$daughter_uid)
    if (!is.na(j)) {
      none$angle_KARST_on_ALFAK_selection <- g$angle[j]
      none$cv_KARST_on_ALFAK_selection <- g$xv[j]
    }
  }
  # ALFA-K's archived forecast scored against the full parent and daughter
  dir <- file.path(F2C$fits, r$window_ALFAK, "ends", "alfak", paste0("minobs_", r$minobs_ALFAK))
  obs <- S$counts(r$edge)
  p <- f2c_centre(obs[, 1])
  observed <- f2c_centre(obs[, 2]) - p
  a <- f2c_centre(f2c_endpoint(dir, r$forecast_day)) - p
  k <- as.character(readRDS(f2c_need(dir, "landscape.Rds"))$k)
  on_list <- rownames(obs) %in% k
  none$full_population_angle_ALFAK <- f2c_angle(a, observed)
  none$parent_fraction_in_list_ALFAK <- sum(obs[on_list, 1]) / sum(obs[, 1])
  none$daughter_fraction_in_list_ALFAK <- sum(obs[on_list, 2]) / sum(obs[, 2])
  none
}))
audit <- cbind(audit, extras)
audit <- audit[order(audit$group, audit$origin, audit$daughter_uid, method = "radix"), ]  # locale-independent
f2c_write_tsv(audit, outputs[1])
f2c_write_tsv(excluded, outputs[2])
f2c_mark_done(step, inputs, outputs)

cat("held-out daughters:", nrow(audit), "\n")
print(table(selection = audit$selection, group = audit$group))
cat("ALFA-K windows:", length(unique(stats::na.omit(audit$window_ALFAK))),
    " KARST windows:", length(unique(stats::na.omit(audit$window_KARST))),
    " evaluation rows left out (non-finite angle):", nrow(excluded), "\n")
