# Part E, step E5: observation schedules (at most 10 points) and the
# forecast-design table (PLAN_E.md, E5). Trajectory-independent: the rows are
# the same for every simulated population. Per-population quantities (the
# passage distance between a start and a target, the drawn counts) are added
# by the forecast task (forecast/30_forecast_task.R). Not built here (pending):
# the passage-based day-120 bridge of the paper design (D4: ALFA-K minobs 5, 10
# and 20), which depends on each population's passage days.
#
#   Rscript expansion/schedules/10_forecast_design.R [--force]    (cwd ROUND_HOME)
#
# Reads  BENCH_HOME/Results/expansion/design/record_days.txt (every day used must be a record day)
# Writes BENCH_HOME/Results/expansion/schedules/ (staged, renamed into place after all checks):
#   arms.tsv          one row per training arm: family, series, cutoff, explicit training days
#                     and depths, input_id (the training input's identity)
#   targets.tsv       one row per arm x kind x target: start day, target day, elapsed days
#   fits.tsv          one row per distinct training input x method (reused by every arm and
#                     target with that input)
#   observations.tsv  the (day, depth) pairs to draw from every population
#   verification.tsv  the checks below
#   + .prov.tsv sidecars
#
# Series (10 visits each): young days 20, 40, ..., 200; old 820, 840, ..., 1000; long 100,
# 200, ..., 1000 (old vs long: a short and a long history at the same final date).
# Depth 1,000 cells per visit; fixed-budget arms draw fewer cells as nested subsamples of the
# 1,000-cell draws (schedules/20_observations.R). Every forecast starts from the 1,000-cell
# draw at its start visit, so the arms of a comparison share origin and persistence.
#
# Arm families:
#   rolling  every series: cutoff j = 2 .. n-1; "endpoint" trains on visits {1, j}, "full" on
#            1..j (at j = 2 the same input, fitted once); forecast targets: the later visits.
#   count    every series, cutoff = visit n: 2, 4, 8 and 10 visits, subsets
#            round(seq(1, n, length.out = m)) (endpoints fixed).
#   budget   as count with m = 4, 8, 10 and a fixed total of 2,000 cells (= the 2-visit arm's),
#            500, 250 or 200 per visit.
#   span     young, cutoff 200, 4 visits ending at 200, first visit 140, 80 or 20.
#   spacing  young, endpoints 20 and 200, 4 visits: uniform, early-dense, late-dense, gapped.
#   core     the six core designs of the review round (U2-U4) with their forecast days.
# Forecast targets of count, budget, span and spacing: the record days within 400 days after
# the cutoff (young: 220-600; old and long: 1,020-1,400), so the three series have matched
# horizons and no forecast runs longer than 400 days.
# Kinds of target (E8, reported separately):
#   forecast       start = the cutoff visit; targets as above
#   interpolation  two-visit arms: start = the first visit; targets = the visits of the same
#                  series strictly between the first visit and the cutoff (rolling endpoint
#                  arms and count m02: the series' visits; core n2g42: the n8g6 visits; core
#                  n2g336 has none)
#   retrospective  every arm: start = the first visit; targets = its other training visits
# Methods (dispatch rule, E6): two training visits: karst, alfak_dev, alfak_main; three or
# more: karst_anchored, karst_pairwise, karst_state_space, alfak_dev, alfak_main; ALFA-K at
# minobs 10 (D4).
#
# Verification (before any fit). The arm builder itself is run on synthetic series of 5, 10
# and 20 visits and on the three real series:
#   the (cutoff, target) pairs are exactly {(j, k): 2 <= j < k <= n} ((n-1)(n-2)/2 pairs;
#   n = 5: the six pairs listed in the plan); endpoint and full arms of a cutoff share first
#   day, cutoff and targets; full arms train on visits 1..j and endpoint arms on {1, j};
#   cutoffs n-2; KARST fits 1 + 4(n-3); fits per ALFA-K build 1 + 2(n-3); all fits.
#   Expected: n = 10: 8 / 36 / 29 / 15 / 59; n = 20: 18 / 171 / 69 / 35 / 139 (the approved plan).
args <- commandArgs(trailingOnly = TRUE)
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
final <- file.path(P$ex, "schedules")
if (length(list.files(file.path(P$ex, "observations"), recursive = TRUE)))
  stop("Observations exist: the forecast design is frozen.", call. = FALSE)
if (dir.exists(final) && length(list.files(final)) && !("--force" %in% args))
  stop("The forecast design exists; use --force to rewrite it.", call. = FALSE)
record_file <- file.path(P$design, "record_days.txt")
record_days <- as.numeric(readLines(record_file))

DEPTH <- 1000L
BUDGET <- 2L * DEPTH
H_POST <- 400
key <- function(days, depths) paste(paste(days, collapse = ";"), paste(depths, collapse = ";"), sep = "|")
methods_for <- function(n) if (n == 2L) c("karst", "alfak_dev", "alfak_main") else
  c("karst_anchored", "karst_pairwise", "karst_state_space", "alfak_dev", "alfak_main")

# --- the builder -------------------------------------------------------------------------
new_builder <- function(max_visits = 10L) {
  e <- new.env()
  e$arms <- list(); e$targets <- list()
  e$add_arm <- function(family, series, arm, days, depths, cutoff, forecast_days, interior = numeric(0)) {
    id <- sprintf("%s__%s__%s", family, series, arm)
    stopifnot(length(days) == length(depths), length(days) >= 2L, length(days) <= max_visits, max(days) == cutoff,
              !anyDuplicated(days), all(diff(days) > 0), all(forecast_days > cutoff),
              all(interior > days[1L] & interior < cutoff))
    e$arms[[length(e$arms) + 1L]] <- data.frame(
      arm_id = id, family = family, series = series, arm = arm, n_train = length(days), first_day = min(days),
      cutoff_day = cutoff, span_days = cutoff - min(days), days = paste(days, collapse = ";"),
      depths = paste(depths, collapse = ";"), total_cells = sum(depths), input_id = key(days, depths),
      stringsAsFactors = FALSE)
    tg <- function(kind, start, t) if (length(t)) data.frame(arm_id = id, kind = kind, start_day = start, target_day = t,
                                                             stringsAsFactors = FALSE)
    e$targets[[length(e$targets) + 1L]] <- rbind(
      tg("forecast", cutoff, forecast_days),
      tg("interpolation", days[1L], if (length(days) == 2L) interior else numeric(0)),
      tg("retrospective", days[1L], days[-1L]))
    invisible(id)
  }
  e
}
rolling <- function(b, series, days) {
  n <- length(days)
  for (j in 2:(n - 1L)) {
    later <- days[(j + 1L):n]
    b$add_arm("rolling", series, sprintf("c%02d_endpoint", j), days[c(1L, j)], rep(DEPTH, 2L), days[j], later,
              interior = days[seq_len(j)][-c(1L, j)])
    if (j > 2L) b$add_arm("rolling", series, sprintf("c%02d_full", j), days[1:j], rep(DEPTH, j), days[j], later)
  }
}
collect <- function(b) {
  arms <- do.call(rbind, b$arms); targets <- do.call(rbind, b$targets)
  targets$elapsed_days <- targets$target_day - targets$start_day
  list(arms = arms, targets = targets)
}

# --- the design ---------------------------------------------------------------------------
B <- new_builder()
series <- list(young = seq(20, 200, by = 20), old = seq(820, 1000, by = 20), long = seq(100, 1000, by = 100))
post <- function(cutoff) record_days[record_days > cutoff & record_days <= cutoff + H_POST]
for (s in names(series)) {
  d <- series[[s]]; n <- length(d)
  rolling(B, s, d)
  for (m in c(2L, 4L, 8L, 10L)) {
    sub <- d[unique(round(seq(1, n, length.out = m)))]
    stopifnot(length(sub) == m)
    B$add_arm("count", s, sprintf("m%02d", m), sub, rep(DEPTH, m), d[n], post(d[n]),
              interior = if (m == 2L) d[-c(1L, n)] else numeric(0))
    if (m > 2L) B$add_arm("budget", s, sprintf("m%02d_budget", m), sub, rep(as.integer(BUDGET / m), m), d[n], post(d[n]))
  }
}
for (first in c(140, 80, 20)) {
  d <- seq(first, 200, length.out = 4)
  stopifnot(all(d %% 20 == 0))
  B$add_arm("span", "young", sprintf("first%03d", first), d, rep(DEPTH, 4L), 200, post(200))
}
spacing <- list(uniform = c(20, 80, 140, 200), early = c(20, 40, 60, 200), late = c(20, 160, 180, 200),
                gapped = c(20, 40, 180, 200))
for (nm in names(spacing)) B$add_arm("spacing", "young", nm, spacing[[nm]], rep(DEPTH, 4L), 200, post(200))
for (s in c(60, 1440)) {
  n8 <- s + 6 * 0:7
  B$add_arm("core", sprintf("s%04d", s), "n2g42", s + c(0, 42), rep(DEPTH, 2L), s + 42, s + 42 + c(42, 126),
            interior = n8[-c(1L, 8L)])
  B$add_arm("core", sprintf("s%04d", s), "n8g6", n8, rep(DEPTH, 8L), s + 42, s + 42 + c(42, 126))
  B$add_arm("core", sprintf("s%04d", s), "n2g336", s + c(0, 336), rep(DEPTH, 2L), s + 336, s + 336 + c(42, 126))
}
D <- collect(B)
arms <- D$arms; targets <- D$targets
stopifnot(!anyDuplicated(arms$arm_id), !anyDuplicated(targets[, c("arm_id", "kind", "target_day")]))
used <- sort(unique(c(as.numeric(unlist(strsplit(arms$days, ";"))), targets$target_day)))
if (!all(used %in% record_days))
  stop("days not in the record days: ", paste(setdiff(used, record_days), collapse = ", "), call. = FALSE)

inputs <- unique(arms[, c("input_id", "n_train", "days", "depths")])
fits <- do.call(rbind, lapply(seq_len(nrow(inputs)), function(i) {
  m <- methods_for(inputs$n_train[i])
  data.frame(input_id = inputs$input_id[i], n_train = inputs$n_train[i], days = inputs$days[i],
             depths = inputs$depths[i], method = m, minobs = ifelse(grepl("^alfak", m), 10L, NA_integer_),
             stringsAsFactors = FALSE)
}))
fits$fit_id <- sprintf("F%05d", seq_len(nrow(fits)))
# every training visit at its depth; every training, start and target day at 1,000 cells
# (starts, the nested subsamples' parents, and the sampled view of the targets)
obs <- unique(rbind(
  do.call(rbind, lapply(seq_len(nrow(inputs)), function(i)
    data.frame(day = as.numeric(strsplit(inputs$days[i], ";")[[1]]), depth = as.integer(strsplit(inputs$depths[i], ";")[[1]])))),
  data.frame(day = unique(c(as.numeric(unlist(strsplit(arms$days, ";"))), targets$start_day, targets$target_day)),
             depth = DEPTH)))
obs <- obs[order(obs$day, obs$depth), ]
stopifnot(all(obs$depth <= DEPTH), all(obs$day[obs$depth < DEPTH] %in% obs$day[obs$depth == DEPTH]))

# --- verification: the builder itself ---------------------------------------------------
check_rolling <- function(days, label) {
  # the design itself is limited to 10 visits; the synthetic 20-visit series only checks the counting
  b <- new_builder(max_visits = length(days)); rolling(b, "x", days); r <- collect(b)
  a <- r$arms; t <- r$targets[r$targets$kind == "forecast", ]
  n <- length(days)
  j_of <- function(arm) as.integer(sub("^c(\\d+)_.*", "\\1", arm))
  pairs <- unique(data.frame(j = j_of(a$arm[match(t$arm_id, a$arm_id)]), k = match(t$target_day, days)))
  want <- do.call(rbind, lapply(2:(n - 1L), function(j) data.frame(j = j, k = (j + 1L):n)))
  same_pairs <- nrow(pairs) == nrow(want) && nrow(merge(pairs, want)) == nrow(want)
  shared <- all(vapply(unique(j_of(a$arm[endsWith(a$arm, "_full")])), function(j) {
    e <- a[j_of(a$arm) == j & endsWith(a$arm, "_endpoint"), ]; f <- a[j_of(a$arm) == j & endsWith(a$arm, "_full"), ]
    e$first_day == f$first_day && e$cutoff_day == f$cutoff_day &&
      setequal(t$target_day[t$arm_id == e$arm_id], t$target_day[t$arm_id == f$arm_id])
  }, logical(1)))
  visits_ok <- all(vapply(seq_len(nrow(a)), function(i) {
    d <- as.numeric(strsplit(a$days[i], ";")[[1]]); j <- j_of(a$arm[i])
    if (endsWith(a$arm[i], "_full")) identical(d, as.numeric(days[1:j])) else identical(d, as.numeric(days[c(1L, j)]))
  }, logical(1)))
  inp <- unique(a[, c("input_id", "n_train")])
  karst <- sum(ifelse(inp$n_train == 2L, 1L, 3L))
  got <- c(cutoffs = length(unique(a$cutoff_day)), pairs = nrow(pairs), karst = karst, alfak_per_build = nrow(inp),
           all = karst + 2L * nrow(inp), pairs_exact = as.integer(same_pairs), endpoint_full_shared = as.integer(shared),
           visits_exact = as.integer(visits_ok))
  exp <- c(cutoffs = n - 2, pairs = (n - 1) * (n - 2) / 2, karst = 1 + 4 * (n - 3), alfak_per_build = 1 + 2 * (n - 3),
           all = 1 + 4 * (n - 3) + 2 * (1 + 2 * (n - 3)), pairs_exact = 1, endpoint_full_shared = 1, visits_exact = 1)
  data.frame(series = label, item = names(got), got = unname(got), expected = unname(exp[names(got)]))
}
ver <- rbind(check_rolling(1:5, "synthetic_5"), check_rolling(1:10, "synthetic_10"), check_rolling(1:20, "synthetic_20"),
             do.call(rbind, lapply(names(series), function(s) check_rolling(series[[s]], s))))
ver$ok <- ver$got == ver$expected
plan <- c(synthetic_10 = "8/36/29/15/59", synthetic_20 = "18/171/69/35/139")
for (s in names(plan)) stopifnot(paste(ver$got[ver$series == s][1:5], collapse = "/") == plan[[s]])
five <- ver[ver$series == "synthetic_5", ]
stopifnot(five$got[five$item == "pairs"] == 6)
# the design's own rolling arms are the builder's (same rows as a fresh run of rolling())
for (s in names(series)) {
  b <- new_builder(); rolling(b, s, series[[s]]); r <- collect(b)
  mine <- arms[arms$family == "rolling" & arms$series == s, c("arm_id", "days", "depths")]
  rownames(mine) <- NULL
  stopifnot(identical(r$arms[, c("arm_id", "days", "depths")], mine))
}
if (!all(ver$ok)) { print(ver); stop("the rolling design's checks failed", call. = FALSE) }

out <- paste0(final, ".staging", Sys.getpid())
unlink(out, recursive = TRUE)
dir.create(out, recursive = TRUE)
for (x in list(list(arms, "arms.tsv"), list(targets, "targets.tsv"), list(fits, "fits.tsv"),
               list(obs, "observations.tsv"), list(ver, "verification.tsv"))) {
  ex_prov(file.path(out, x[[2]]), record_file)
  ex_write_tsv(x[[1]], file.path(out, x[[2]]))
}
if (dir.exists(final)) unlink(final, recursive = TRUE)
if (!file.rename(out, final)) stop("could not move ", out, " to ", final, call. = FALSE)
print(ver[ver$series %in% c("synthetic_5", "synthetic_10", "synthetic_20", "young"), ], row.names = FALSE)
cat(sprintf("arms %d (%s); targets %d (%s); inputs %d; fits per population %d (KARST %d, ALFA-K %d per build); observations %d; forecast starts %d\n",
            nrow(arms), paste(names(table(arms$family)), table(arms$family), collapse = ", "), nrow(targets),
            paste(names(table(targets$kind)), table(targets$kind), collapse = ", "), nrow(inputs), nrow(fits),
            sum(grepl("^karst", fits$method)), sum(fits$method == "alfak_dev"), nrow(obs), length(unique(targets$start_day))))
