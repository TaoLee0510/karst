# Step 02: locked Salehi lineage and denominator inventory (before any fit).
#   Rscript scripts/s02_inventory.R          (HPC: reads the paper data)
# Follows the OLD run's p1_inventory.R for origins and future targets (so the
# 155 x descendants table can be compared row by row), and adds samples,
# trajectories (all 277), multi-time-point paths, hidden intermediate time
# points, eligibility and exclusions. Three separate objects:
#   inputs_two_point.rds  per trajectory: first and last column counts, times,
#                         the prediction days (future targets, hidden B days) -- no target counts
#   inputs_multi.rds      per trajectory with time points in between: every column, times, uids
#   targets.rds           canonical counts of every scorable uid (D and B), readable / unreadable cells
# Writes RUN_RESULTS/p1/inventory/.
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
out_dir <- file.path(run_results, "p1", "inventory")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
lineages <- readRDS(paths$salehi_lineages)
profile_file <- file.path(old_root, "code", "inputs", "realdata_A", "salehi.rds")
profile <- readRDS(profile_file)
stopifnot(nrow(profile) == 277L, sum(profile$descendants > 0) == 155L)
max_edges <- 4L

tp <- function(uid) as.numeric(sub("X", "", meta$timepoint[match(uid, meta$uid)]))
src_of <- function(uid) meta$PDX_id[match(uid, meta$uid)]
dpp_of <- function(uid) ifelse(src_of(uid) %in% c("SA906", "SA039"), 5, 15)
root_of <- function(u) { seen <- u; repeat { p <- meta$parent[match(u, meta$uid)]; if (is.na(p) || p %in% seen) return(u); seen <- c(seen, p); u <- p } }
ancestors_of <- function(u) { out <- integer(0); repeat { p <- meta$parent[match(u, meta$uid)]; if (is.na(p) || p %in% out) return(out); out <- c(out, p); u <- p } }
parse_ok <- function(lab) vapply(lab, function(l) !inherits(tryCatch(karst:::parse_karyotypes(l), error = function(e) e), "error"), logical(1))

## ---- counts of every uid, from every input column that holds it (as OLD) ----
files <- sub("\\.Rds$", "", list.files(paths$salehi_inputs, pattern = "\\.Rds$"))
stopifnot(length(files) == 277L, setequal(files, profile$id))
occ <- list()
for (f in files) {
  yi <- readRDS(file.path(paths$salehi_inputs, paste0(f, ".Rds")))
  ids <- lineages[[f]]$ids
  stopifnot(length(ids) == ncol(yi$x))
  ok <- parse_ok(rownames(yi$x))
  for (j in seq_along(ids)) {
    v <- yi$x[, j]; u <- as.character(ids[j])
    occ[[u]] <- c(occ[[u]], list(list(file = f, column = j, counts = canon_counts(v[ok], rownames(yi$x)[ok]),
                                      unreadable = sum(v[!ok]))))
  }
}
uid_status <- do.call(rbind, lapply(names(occ), function(u) {
  hs <- vapply(occ[[u]], function(o) counts_hash(o$counts), character(1))
  un <- vapply(occ[[u]], function(o) o$unreadable, numeric(1))
  data.frame(uid = as.numeric(u), n_occurrences = length(hs), n_distinct = length(unique(hs)),
             n_distinct_unreadable = length(unique(un)), n_readable = sum(occ[[u]][[1]]$counts), n_unreadable = un[1],
             status = if (length(unique(hs)) == 1L && length(unique(un)) == 1L) "ok" else "ambiguous",
             counts_hash = if (length(unique(hs)) == 1L) hs[1] else NA_character_, stringsAsFactors = FALSE)
}))

## ---- samples ----
samples <- data.frame(source = meta$PDX_id, lineage_root = vapply(meta$uid, root_of, numeric(1)), uid = meta$uid,
                      parent_uid = meta$parent, passage = tp(meta$uid), days_per_passage = dpp_of(meta$uid),
                      treatment_if_known = meta$on_treatment, datasetname = meta$datasetname, label = meta$label,
                      stringsAsFactors = FALSE)
samples$day <- samples$passage * samples$days_per_passage
samples$root_source <- src_of(samples$lineage_root)
m <- match(samples$uid, uid_status$uid)
samples$counts_hash <- uid_status$counts_hash[m]; samples$n_readable <- uid_status$n_readable[m]
samples$n_unreadable <- uid_status$n_unreadable[m]; samples$n_occurrences <- uid_status$n_occurrences[m]
samples$count_status <- ifelse(is.na(m), "no_counts", uid_status$status[m])
utils::write.table(samples, file.path(out_dir, "samples.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(uid_status, file.path(out_dir, "uid_status.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
targets <- lapply(stats::setNames(names(occ), names(occ)), function(u) {
  s <- uid_status[uid_status$uid == as.numeric(u), ]
  if (s$status != "ok") return(NULL)
  list(counts = occ[[u]][[1]]$counts, n_readable = s$n_readable, n_unreadable = s$n_unreadable, counts_hash = s$counts_hash)
})
targets <- targets[!vapply(targets, is.null, logical(1))]
save_rds_atomic(targets, file.path(out_dir, "targets.rds"))

## ---- trajectories (all 277) ----
tr <- do.call(rbind, lapply(files, function(id) {
  yi <- salehi_input(id, ends = FALSE, paths); ye <- salehi_input(id, ends = TRUE, paths)
  ids <- lineages[[id]]$ids
  times <- input_times(yi); te <- input_times(ye)
  x0 <- canon_counts(ye$x[, 1], rownames(ye$x)); x1 <- canon_counts(ye$x[, 2], rownames(ye$x))
  # each later uid descends from the one before it
  chain_ok <- all(vapply(seq_len(length(ids) - 1L), function(j) ids[j] %in% ancestors_of(ids[j + 1L]), logical(1)))
  pr <- profile[profile$id == id, ]
  full <- vapply(seq_len(ncol(yi$x)), function(j) counts_hash(canon_counts(yi$x[, j], rownames(yi$x))), character(1))
  data.frame(traj_id = id, source = pr$line, meta_source = src_of(utils::tail(ids, 1)), datasetname = pr$datasetname,
             n_timepoints = length(ids), A_uid = ids[1], C_uid = utils::tail(ids, 1),
             B_uids = if (length(ids) > 2L) paste(ids[-c(1L, length(ids))], collapse = ",") else "",
             times = paste(times, collapse = ","), time_A = te[1], time_C = te[2], interval_days = diff(te),
             cells_A = sum(x0), cells_C = sum(x1), chain_ok = chain_ok, times_increasing = all(diff(times) > 0),
             passages_meta = paste(tp(ids), collapse = ","), dt_input = yi$dt,
             input_hash = obj_hash(c(paste(te, collapse = ","), "#", paste(names(x0), x0), "#", paste(names(x1), x1))),
             full_input_hash = obj_hash(c(paste(times, collapse = ","), "#", paste(ids, collapse = ","), "#", full)),
             has_descendants = pr$descendants > 0, stringsAsFactors = FALSE)
}))
stopifnot(all(tr$source == tr$meta_source))
tr$lineage_root <- samples$lineage_root[match(tr$A_uid, samples$uid)]
tr$instance_key <- paste(tr$A_uid, tr$C_uid, tr$input_hash, sep = "|")
inst_ids <- tapply(tr$traj_id, tr$instance_key, function(v) sort(v)[1])
tr$instance_id <- unname(inst_ids[tr$instance_key])
utils::write.table(tr, file.path(out_dir, "origins.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- future targets: descendants within 4 parent edges (OLD rules) ----
trd <- tr[tr$has_descendants, ]
ft <- do.call(rbind, lapply(seq_len(nrow(trd)), function(i) {
  parent <- trd$C_uid[i]; days_per_p <- dpp_of(parent)
  rows <- list(); frontier <- parent
  for (depth in seq_len(max_edges)) {
    frontier <- meta$uid[!is.na(meta$parent) & meta$parent %in% frontier]
    if (!length(frontier)) break
    rows[[depth]] <- data.frame(target_uid = frontier, depth = depth, stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(NULL)
  d <- do.call(rbind, rows)
  d$horizon_days <- (tp(d$target_uid) - tp(parent)) * days_per_p
  st <- uid_status[match(d$target_uid, uid_status$uid), ]
  data.frame(source = trd$source[i], traj_id = trd$traj_id[i], instance_id = trd$instance_id[i],
             first_uid = trd$A_uid[i], last_uid = parent, target_uid = d$target_uid, depth = d$depth,
             passage_C = tp(parent), passage_D = tp(d$target_uid), days_per_passage = days_per_p,
             horizon_days = d$horizon_days,
             window = ifelse(d$horizon_days <= 0, "nonpositive", ifelse(d$horizon_days <= 60, "main", "long")),
             target_source = src_of(d$target_uid), input_hash = trd$input_hash[i],
             target_status = ifelse(is.na(st$status), "missing", st$status), target_hash = st$counts_hash,
             target_cells = st$n_readable, target_uninterpretable_cells = st$n_unreadable, stringsAsFactors = FALSE)
}))
utils::write.table(ft, file.path(out_dir, "future_targets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- multi-time-point paths and hidden intermediate time points ----
trm <- tr[tr$n_timepoints > 2L, ]
main_ok <- ft[ft$window == "main" & ft$target_status == "ok", ]
trm$queue <- ifelse(trm$traj_id %in% main_ok$traj_id, "primary", ifelse(trm$has_descendants, "descendants_no_main_target", "supplementary"))
utils::write.table(trm, file.path(out_dir, "multitime_paths.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ht <- do.call(rbind, lapply(seq_len(nrow(trm)), function(i) {
  ids <- lineages[[trm$traj_id[i]]]$ids; times <- as.numeric(strsplit(trm$times[i], ",")[[1]])
  j <- seq(2L, length(ids) - 1L)
  st <- uid_status[match(ids[j], uid_status$uid), ]
  data.frame(source = trm$source[i], traj_id = trm$traj_id[i], instance_id = trm$instance_id[i], queue = trm$queue[i],
             A_uid = ids[1], C_uid = utils::tail(ids, 1), B_uid = ids[j], B_position = j, t_A = times[1], t_B = times[j],
             t_C = utils::tail(times, 1), days_from_A = times[j] - times[1],
             r = (times[j] - times[1]) / (utils::tail(times, 1) - times[1]),
             B_status = ifelse(is.na(st$status), "missing", st$status), B_hash = st$counts_hash,
             B_cells = st$n_readable, B_unreadable = st$n_unreadable, stringsAsFactors = FALSE)
}))
utils::write.table(ht, file.path(out_dir, "hidden_targets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- the three objects ----
inputs_two <- lapply(stats::setNames(tr$traj_id, tr$traj_id), function(id) {
  ye <- salehi_input(id, ends = TRUE, paths)
  f <- ft[ft$traj_id == id & ft$target_status == "ok" & ft$window %in% c("main", "long"), ]
  h <- ht[ht$traj_id == id & ht$B_status == "ok", ]
  list(traj_id = id, x = ye$x, times = input_times(ye), future_days = sort(unique(f$horizon_days)),
       hidden_days = sort(unique(h$days_from_A)))
})
save_rds_atomic(inputs_two, file.path(out_dir, "inputs_two_point.rds"))
inputs_multi <- lapply(stats::setNames(trm$traj_id, trm$traj_id), function(id) {
  yi <- salehi_input(id, ends = FALSE, paths)
  list(traj_id = id, x = yi$x, times = input_times(yi), uids = lineages[[id]]$ids)
})
save_rds_atomic(inputs_multi, file.path(out_dir, "inputs_multi.rds"))

## ---- eligibility and exclusions ----
mo <- ft[ft$window == "main", ]
den <- unique(mo[mo$target_status == "ok", c("source", "target_uid")])
pm <- main_ok[main_ok$traj_id %in% trm$traj_id, ]
el <- data.frame(item = c(
  "trajectories (input files)", "trajectories with descendants (profile)", "instances (distinct A, C, counts)",
  "trajectories with time points in between", "  of them with descendants", "  of them without descendants (supplementary interpolation)",
  "origin-target rows within 4 edges", "  main window (0, 60] days", "  main window, target counts missing",
  "  main window, target counts ambiguous", "  main window, scorable", "  long window (> 60 d), scorable", "  non-positive horizon",
  "main (source, target_uid) denominator", "instances with a scorable main target",
  "multi-time primary: instances", "multi-time primary: main rows", "multi-time primary: (source, target_uid)",
  "hidden B rows (all)", "hidden B rows scorable, primary queue", "hidden B rows scorable, supplementary queue",
  "hidden B distinct uids, primary", "hidden B distinct uids, supplementary",
  "trajectories failing the ancestral chain check", "trajectories with non-increasing times", "uids ambiguous across input files"),
  n = c(nrow(tr), sum(tr$has_descendants), length(unique(tr$instance_id)),
        nrow(trm), sum(trm$has_descendants), sum(!trm$has_descendants),
        nrow(ft), nrow(mo), sum(mo$target_status == "missing"), sum(mo$target_status == "ambiguous"),
        sum(mo$target_status == "ok"), sum(ft$window == "long" & ft$target_status == "ok"), sum(ft$window == "nonpositive"),
        nrow(den), length(unique(main_ok$instance_id)),
        length(unique(pm$instance_id)), nrow(pm), nrow(unique(pm[, c("source", "target_uid")])),
        nrow(ht), sum(ht$B_status == "ok" & ht$queue == "primary"), sum(ht$B_status == "ok" & ht$queue == "supplementary"),
        length(unique(ht$B_uid[ht$B_status == "ok" & ht$queue == "primary"])),
        length(unique(ht$B_uid[ht$B_status == "ok" & ht$queue == "supplementary"])),
        sum(!tr$chain_ok), sum(!tr$times_increasing), sum(uid_status$status != "ok")))
utils::write.table(el, file.path(out_dir, "eligibility.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ex <- rbind(
  data.frame(kind = "future_target", traj_id = ft$traj_id, uid = ft$target_uid,
             reason = ifelse(ft$window == "nonpositive", "non-positive horizon", paste("target counts", ft$target_status)))[
               ft$window == "nonpositive" | ft$target_status != "ok", ],
  data.frame(kind = "hidden_B", traj_id = ht$traj_id, uid = ht$B_uid, reason = paste("B counts", ht$B_status))[ht$B_status != "ok", ],
  data.frame(kind = "trajectory", traj_id = tr$traj_id, uid = tr$C_uid,
             reason = ifelse(!tr$chain_ok, "ancestral chain check failed", "times not increasing"))[!tr$chain_ok | !tr$times_increasing, ],
  data.frame(kind = "trajectory", traj_id = tr$traj_id, uid = tr$C_uid, reason = "no descendants (future)")[!tr$has_descendants, ])
utils::write.table(ex, file.path(out_dir, "exclusions.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- regression against the OLD inventory ----
old_ot <- utils::read.delim(file.path(old_results, "p1", "inventory", "origins_targets.tsv"), stringsAsFactors = FALSE)
key <- function(d) paste(d$traj_id, d$target_uid, d$horizon_days, d$window, d$target_status, d$target_hash)
reg <- c(old_rows = nrow(old_ot), new_rows = nrow(ft), same_rows = setequal(key(old_ot), key(ft)))
print(el); print(reg)
saveRDS(reg, file.path(out_dir, "regression_vs_old.rds"))
