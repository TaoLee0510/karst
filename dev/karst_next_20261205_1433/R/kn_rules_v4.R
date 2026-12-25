# kn_rules_v4.R -- the rules of design/DESIGN.md version 4.1 that read populations and data sets by rate (package C5b-V4, part 2).
# Truth only; no fit. Needs R/kn_tables_lib.R, R/kn_tables_v4.R and R/kn_pilot_lib.R (kn_by_file, kn_sim_timepoints_serial, kn_span_table) sourced first.
#
#   kn_q4_v4(pop)                    rule Q4 (DESIGN 9): ABM-Karst main populations each at their own level, at least 8 of 15; ABM-alfak at least 3 of 5;
#                                    pass count by level beside; the r1 controls apart. Replaces nothing: kn_q_rule_q4() in R/kn_qualify.R stays as it is
#                                    and stops (more than one population per base landscape) when main and r1 populations are given together.
#   kn_truth_invalid_cells(x)        consequence 4 of DESIGN 11: per condition x design x generator x measure, for the main populations pooled over the four
#                                    levels and for the r1 controls apart; the label, the number lost and the number present by level, "level lost".
#   kn_span_production(files, I, D, card_file)   the span check of DESIGN 8.2 on the development main populations of ABM-Karst (levels pooled as drawn; the cells are the data sets', keys obs / obs_sub),
#                                    each population at its own T0; the r1 controls apart; truth-invalid populations counted and left out, by level.

KN4 <- list(rate_main = paste0("lit", 1:4), rate_control = "r1",
            q4_min = c(abm_karst = 8L, abm_alfak = 3L), q4_n = c(abm_karst = 15L, abm_alfak = 5L),    # of 15 and of 5 development base landscapes
            lost_share = 0.20)                                                                          # DESIGN 11, consequence 4: more than 20% lost

kn_rate_set <- function(rate_id) ifelse(rate_id == KN4$rate_control, "r1 control", "main")

# ---- Q4 --------------------------------------------------------------------------------------------------------------------
# pop: one row per population with condition_id, generator, landscape_id, rate_id, informative (logical, rule of DESIGN 9 at the reference design T2-i2-d2).
# One row out per condition x generator x rate set. "decides" is TRUE for the ABM-Karst main rows only. A group that does not hold the expected number of
# base landscapes (15 or 5) is "not evaluable". by_level: "informative/present" per level (lit1..lit4) for the main set.
kn_q4_v4 <- function(pop) {
  pop$rate_set <- kn_rate_set(pop$rate_id)
  g <- split(pop, list(pop$condition_id, pop$generator, pop$rate_set), drop = TRUE)
  do.call(rbind, lapply(g, function(d) {
    if (anyDuplicated(d$landscape_id)) stop("more than one population per base landscape in a Q4 group (", d$condition_id[1L], ", ", d$generator[1L], ", ", d$rate_set[1L], ")", call. = FALSE)
    gen <- d$generator[1L]; n <- nrow(d); k <- sum(d$informative)
    ok_n <- n == KN4$q4_n[[gen]]
    lv <- vapply(KN4$rate_main, function(l) { z <- d$informative[d$rate_id == l]; if (d$rate_set[1L] == "main") sprintf("%d/%d", sum(z), length(z)) else NA_character_ }, "")
    data.frame(condition_id = d$condition_id[1L], generator = gen, rate_set = d$rate_set[1L], n_landscapes = n, n_informative = k, needed = KN4$q4_min[[gen]],
               label = if (!ok_n) "not evaluable" else if (k >= KN4$q4_min[[gen]]) "informative" else "selection-poor",
               decides = gen == "abm_karst" && d$rate_set[1L] == "main",
               lit1 = lv[1L], lit2 = lv[2L], lit3 = lv[3L], lit4 = lv[4L], stringsAsFactors = FALSE, row.names = NULL)
  }))
}

# ---- consequence 4 of DESIGN 11 -------------------------------------------------------------------------------------------
# x: one row per population x design x measure: condition_id, design_id, generator, rate_id, landscape_id, measure ("fit" for scored_fit, "forecast_h<i>" for scored_forecast of
# the i-th target day), scored (logical), and extinct (logical, optional, default FALSE: the data set is not scored because a used day has no cells; kn_dataset_flags() makes both
# columns from data-set results). A row exists for every landscape of the group (also when its population is truth-invalid or extinct).
# STOPS on an incomplete set (a condition x design x generator x measure x rate set without its 15 / 5 landscapes), so that no label is given by guess (audit C6-V4b F7).
# Per condition x design x generator x measure and rate set (main pooled over the four levels; r1 control apart):
#   n_present   base landscapes in the set       n_lost   of them not scored because the truth is invalid       n_extinct   not scored because a used day has no cells (counted apart,
#   never part of n_lost)      share_lost = n_lost / n_present
#   label "truth-invalid at this design" when n_lost > 20% of the expected number of landscapes (15 for ABM-Karst, 5 for ABM-alfak): at least 4 of 15, at least 2 of 5
# by_level (main set; the r1 control has one "level" r1): n_lost, n_extinct and n_present per level; "level_lost" when no present landscape of the level is scored (for either reason;
# the mark removes nothing). paired_excluded: the paired comparison of main and r1 leaves the cell out when either set has the label.
kn_truth_invalid_cells <- function(x) {
  if (!("extinct" %in% names(x))) x$extinct <- FALSE
  if (anyNA(x$scored) || anyNA(x$extinct) || any(x$scored & x$extinct)) stop("scored and extinct must be logical without NA, and a data set cannot be both", call. = FALSE)
  x$rate_set <- kn_rate_set(x$rate_id)
  key <- c("condition_id", "design_id", "generator", "measure")
  if (anyDuplicated(x[, c(key, "rate_set", "landscape_id")])) stop("more than one row per landscape in a count of consequence 4", call. = FALSE)
  one <- function(d, cols) { r <- d[1L, cols, drop = FALSE]; r$n_present <- nrow(d); r$n_extinct <- sum(d$extinct); r$n_lost <- sum(!d$scored & !d$extinct); r }
  cells <- do.call(rbind, lapply(split(x, x[c(key, "rate_set")], drop = TRUE), one, cols = c(key, "rate_set")))
  cells$expected <- unname(KN4$q4_n[cells$generator])
  bad <- cells$n_present != cells$expected
  if (any(bad)) stop("incomplete set(s): ", sum(bad), " group(s) do not hold the expected number of base landscapes (15 for ABM-Karst, 5 for ABM-alfak), e.g. ",
                     paste(utils::head(sprintf("%s %s %s %s [%s]: %d of %d", cells$condition_id[bad], cells$design_id[bad], cells$generator[bad], cells$measure[bad], cells$rate_set[bad], cells$n_present[bad], cells$expected[bad]), 3L), collapse = "; "),
               ". No label is given to an incomplete set.", call. = FALSE)
  cells$share_lost <- cells$n_lost / cells$n_present
  cells$label <- ifelse(cells$n_lost > KN4$lost_share * cells$expected, "truth-invalid at this design", "")
  rownames(cells) <- NULL
  lv <- do.call(rbind, lapply(split(x, x[c(key, "rate_set", "rate_id")], drop = TRUE), one, cols = c(key, "rate_set", "rate_id")))
  lv$level_lost <- lv$n_present > 0 & (lv$n_lost + lv$n_extinct) == lv$n_present
  rownames(lv) <- NULL
  m <- cells[cells$rate_set == "main", c(key, "label")]; r <- cells[cells$rate_set == "r1 control", c(key, "label")]
  pr <- merge(m, r, by = key, all = TRUE, suffixes = c("_main", "_r1"))
  pr$paired_excluded <- (pr$label_main %in% "truth-invalid at this design") | (pr$label_r1 %in% "truth-invalid at this design")
  list(cells = cells, by_level = lv, paired = pr)
}
# The rows of one data-set result (R/kn_dataset_task.R) for kn_truth_invalid_cells(): one for "fit" and one per target day ("forecast_h1", ...), each with scored and extinct.
# A data set is extinct when a day it uses has no cells and the truth is not invalid for it; it is truth-invalid when a day it uses is on or after the population's first
# truth-invalid day (truth-invalid wins when both hold: the break of the truth comes first).
kn_dataset_flags <- function(res) {
  st <- res$status; fi <- res$first_invalid_day; train <- res$days; target <- as.numeric(names(res$scored_forecast))
  ok_day <- function(d) all(st$status[st$day %in% d] == "ok")
  mk <- function(measure, used, scored) { inv <- !is.na(fi) && any(used >= fi); data.frame(measure = measure, scored = isTRUE(scored), extinct = !isTRUE(scored) && !inv && !ok_day(used), stringsAsFactors = FALSE) }
  rbind(mk("fit", train, res$scored_fit), do.call(rbind, lapply(seq_along(target), function(i) mk(paste0("forecast_h", i), c(train, target[i]), res$scored_forecast[[i]]))))
}

# ---- the cells of the span check: the cells of the data sets (DESIGN 8.2, audit C6-V4b F5) ----------------------------------------------------------
# The three depths of one population day as R/kn_dataset_task.R draws them: D_3 cells by rmultinom on the true frequencies (key obs|<population_id>|<day>|<D_3>),
# D_2 a subsample of those without replacement (key obs_sub|<population_id>|<day>|<D_2>), D_1 a subsample of D_2 (obs_sub ... <D_1>). So the span check sees the
# very cells that the data sets hold. (R/kn_pilot_lib.R draws with the key pilot_obs for the pilots; it is left as it is.)
kn_obs_depths <- function(pop, pid, day, D) {
  dk <- format(day, scientific = FALSE, trim = TRUE)
  kn_set_seed(sprintf("obs|%s|%s|%d", pid, dk, as.integer(D[3L])))
  x <- stats::rmultinom(1L, D[3L], pop / sum(pop))[, 1L]; names(x) <- names(pop); x <- x[x > 0]
  cur <- x[order(names(x))]; out <- vector("list", 3L); out[[3L]] <- cur
  for (b in 2:1) {
    kn_set_seed(sprintf("obs_sub|%s|%s|%d", pid, dk, as.integer(D[b])))
    cells <- sample(rep(names(cur), cur), D[b]); tb <- table(cells)
    cur <- stats::setNames(as.numeric(tb), names(tb))[order(names(tb))]; out[[b]] <- cur
  }
  out
}
# One population file: its time points at T0 and T0 + I_1..I_3, each at the three depths (12 rows), as kn_sim_timepoints_serial() gives them but with the data sets' cells.
kn_sim_timepoints_obs <- function(file, T0, I, D, exclude_invalid = TRUE) {
  x <- readRDS(file); pid <- x$row$population_id; out <- list(); n_missing <- 0L; left <- list()
  for (d in c(T0, T0 + I)) {
    if (exclude_invalid && !is.na(x$first_invalid_day) && x$first_invalid_day <= kt_end_day(T0, I)) { left[[length(left) + 1L]] <- data.frame(population_id = pid, T0 = T0, day = d); next }
    pop <- x$snapshots[[format(d, scientific = FALSE, trim = TRUE)]]
    if (is.null(pop) && !(d %in% x$missing_days)) stop("day ", d, " is not a record day of ", pid, " (nothing is interpolated)", call. = FALSE)
    if (is.null(pop) || !length(pop) || sum(pop) <= 0) { n_missing <- n_missing + 1L; next }
    dd <- kn_obs_depths(pop, pid, d, D)
    for (b in 3:1) out[[length(out) + 1L]] <- data.frame(population_id = pid, T0 = T0, day = d, role = if (d == T0) "first" else "second", depth = D[b],
                                                         as.list(kn_timepoint_stats(dd[[b]])), check.names = FALSE, stringsAsFactors = FALSE)
  }
  res <- if (length(out)) do.call(rbind, out) else data.frame()
  attr(res, "n_missing_timepoints") <- n_missing
  attr(res, "left_out") <- if (length(left)) do.call(rbind, left) else data.frame(population_id = character(0), T0 = integer(0), day = numeric(0))
  res
}

# ---- the span check on the production populations (DESIGN 8.2) --------------------------------------------------------------
# files: result files of ABM-Karst populations (development main populations and, apart, the r1 controls). Each population gives its time points at its own T0
# (T0, T0 + I_1, I_2, I_3 at the three depths); a population that is truth-invalid by END(T0) gives none and is counted. Returns
#   sim       the time points with population_id, rate_id, T0, day, role, depth and the statistics
#   left_out  per population: population_id, rate_id, T0, truth-invalid by END(T0)
#   pooled    the span table of the main populations (the levels as drawn, unweighted)      r1: the span table of the r1 controls
#   by_level  the span table of each level   by_T0 is not made here: kn_span_table(sim[sim$T0 == 30, ], card) is one line
kn_span_production <- function(files, I, D, card_file) {
  per_file <- kn_by_file(files, function(f) {
    x <- readRDS(f); t0 <- as.integer(x$row$t0)
    if (x$row$generator != "abm_karst") stop("the span check of DESIGN 8.2 is made on ABM-Karst populations only (", x$row$population_id, ")", call. = FALSE)
    if (is.na(t0)) stop("population ", x$row$population_id, " has no T0", call. = FALSE)
    s <- kn_sim_timepoints_obs(f, t0, I, D, exclude_invalid = TRUE)   # the data sets' cells (keys obs / obs_sub)
    list(sim = s, id = x$row$population_id, rate_id = x$row$rate_id, T0 = t0, invalid = !is.na(x$first_invalid_day) && x$first_invalid_day <= kt_end_day(t0, I),
         generator = x$row$generator)
  })
  sim <- do.call(rbind, Filter(NROW, lapply(per_file, `[[`, "sim")))
  if (is.null(sim)) sim <- data.frame()
  else sim$rate_id <- sub("^.*__", "", sim$population_id)
  lo <- do.call(rbind, lapply(per_file, function(z) data.frame(population_id = z$id, rate_id = z$rate_id, T0 = z$T0, truth_invalid_by_END = z$invalid, stringsAsFactors = FALSE)))
  main <- if (nrow(sim)) sim[sim$rate_id != KN4$rate_control, ] else sim
  span <- function(d) if (nrow(d)) kn_span_table(d, card_file) else NULL
  list(sim = sim, left_out = lo, pooled = span(main), r1 = span(if (nrow(sim)) sim[sim$rate_id == KN4$rate_control, ] else sim),
       by_level = stats::setNames(lapply(KN4$rate_main, function(l) span(if (nrow(sim)) sim[sim$rate_id == l, ] else sim)), KN4$rate_main))
}
