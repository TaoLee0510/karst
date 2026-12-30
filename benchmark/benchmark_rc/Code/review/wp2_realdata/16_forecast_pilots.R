# Select at least 1% of each unrun forecast array for timing. Divide the
# ordered tasks into cost strata and keep the number of tasks represented
# by each timing row. The last stratum includes its highest-cost proxy.
source(file.path(Sys.getenv("ROUND_HOME"), "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
tr <- utils::read.delim(file.path(paths$scores, "inputs.tsv"))
fits <- utils::read.delim(file.path(paths$scores, "fits.tsv"))
between <- utils::read.delim(file.path(paths$scores, "between.tsv"))
days_to_mid <- tapply(between$days, between$traj, max)
key <- function(x) paste(x$traj, x$design, x$method, x$minobs, sep = "|")
for (method in wp2_methods$method) {
  file <- file.path(paths$tasks, paste0("forecast_", method, ".tsv"))
  tasks <- utils::read.delim(file)
  if (!nrow(tasks)) next
  f <- fits[match(key(tasks), key(fits)), ]
  pos <- match(tasks$traj, tr$traj)
  from_parent <- tr$max_days_desc[pos]
  from_first <- ifelse(tasks$design == "ends", as.numeric(days_to_mid[tasks$traj]), 0)
  from_parent[is.na(from_parent)] <- 0
  from_first[is.na(from_first)] <- 0
  stopifnot(all(f$status == "ok"), all(is.finite(f$n_k)), !anyNA(pos))
  proxy <- (1 + from_parent + from_first) * sqrt(pmax(1, f$n_k))
  order_by_cost <- order(proxy, tasks$traj, tasks$design, tasks$minobs)
  n <- nrow(tasks)
  n_pilot <- min(n, max(3L, ceiling(n * 0.01)))
  strata <- split(order_by_cost, ceiling(seq_len(n) * n_pilot / n))
  pick <- vapply(strata, function(x) x[ceiling(length(x) / 2)], integer(1))
  pick[n_pilot] <- utils::tail(order_by_cost, 1L)
  rows <- data.frame(index = pick - 1L, represented = lengths(strata), array_tasks = n,
                     horizon_parent = from_parent[pick], horizon_between = from_first[pick], n_k = f$n_k[pick])
  wp2_write_tsv(rows, file.path(paths$tasks, paste0("pilot_forecast_", method, ".tsv")))
  cat(method, n, "array tasks", n_pilot, "timing rows\n")
}
