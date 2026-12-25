# P1 step 1: inventory of origins and targets (before any fit or forecast).
#   Rscript scripts/p1_inventory.R
# Reads the Salehi inputs, lineages and metadata (bench_paths()) and the
# profile table inputs/realdata_A/salehi.rds (155 trajectories with
# descendants). Writes RUN_RESULTS/p1/inventory/:
#   trajectories.tsv      the 155 trajectories: source, first/last uid, input hash
#   uid_status.tsv        every uid: in how many input columns it occurs and whether they agree
#   origins_targets.tsv   one row per (trajectory, descendant within 4 parent edges)
#   instances.tsv         forecast instances: trajectories with the same first and
#                         last uid and the same counts merged
#   targets_main.tsv      the coverage denominator: distinct (source, target_uid)
#                         with 0 < days <= 60 and scorable counts
#   target_counts.rds     canonical counts of every scorable target uid
#   lineage_check.tsv     source of each uid against the source of its root
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
out_dir <- file.path(run_results, "p1", "inventory")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
lineages <- readRDS(paths$salehi_lineages)
profile <- readRDS(file.path(run_code, "inputs", "realdata_A", "salehi.rds"))
traj <- profile[profile$descendants > 0, ]
stopifnot(nrow(traj) == 155L)
max_edges <- 4L

tp <- function(uid) as.numeric(sub("X", "", meta$timepoint[match(uid, meta$uid)]))
src_of <- function(uid) meta$PDX_id[match(uid, meta$uid)]

## ---- lineage roots: does any uid descend from material of another source? ----
root_of <- function(u) { seen <- u; repeat { p <- meta$parent[match(u, meta$uid)]; if (is.na(p) || p %in% seen) return(u); seen <- c(seen, p); u <- p } }
lc <- data.frame(uid = meta$uid, source = meta$PDX_id, datasetname = meta$datasetname,
                 root = vapply(meta$uid, root_of, numeric(1)), stringsAsFactors = FALSE)
lc$root_source <- src_of(lc$root)
lc$same_source <- lc$source == lc$root_source
utils::write.table(lc, file.path(out_dir, "lineage_check.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- counts of every uid, from every input column that holds it ----
files <- sub("\\.Rds$", "", list.files(paths$salehi_inputs, pattern = "\\.Rds$"))
occ <- list(); bad_labels <- list()
parse_ok <- function(lab) vapply(lab, function(l) !inherits(tryCatch(karst:::parse_karyotypes(l), error = function(e) e), "error"), logical(1))
for (f in files) {
  yi <- readRDS(file.path(paths$salehi_inputs, paste0(f, ".Rds")))
  ids <- lineages[[f]]$ids
  stopifnot(length(ids) == ncol(yi$x))
  ok <- parse_ok(rownames(yi$x))
  for (j in seq_along(ids)) {
    v <- yi$x[, j]
    u <- as.character(ids[j])
    occ[[u]] <- c(occ[[u]], list(list(file = f, column = j, counts = canon_counts(v[ok], rownames(yi$x)[ok]),
                                      uninterpretable = sum(v[!ok]))))
  }
}
uid_status <- do.call(rbind, lapply(names(occ), function(u) {
  hs <- vapply(occ[[u]], function(o) counts_hash(o$counts), character(1))
  un <- vapply(occ[[u]], function(o) o$uninterpretable, numeric(1))
  data.frame(uid = as.numeric(u), source = src_of(as.numeric(u)), n_occurrences = length(hs),
             n_distinct = length(unique(hs)), n_distinct_uninterpretable = length(unique(un)),
             cells = sum(occ[[u]][[1]]$counts), uninterpretable_cells = un[1],
             status = if (length(unique(hs)) == 1L && length(unique(un)) == 1L) "ok" else "ambiguous",
             target_hash = if (length(unique(hs)) == 1L) hs[1] else NA_character_, stringsAsFactors = FALSE)
}))
uid_status <- uid_status[order(uid_status$uid), ]
utils::write.table(uid_status, file.path(out_dir, "uid_status.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
target_counts <- lapply(stats::setNames(names(occ), names(occ)), function(u)
  if (uid_status$status[uid_status$uid == as.numeric(u)] == "ok") occ[[u]][[1]]$counts else NULL)
target_counts <- target_counts[!vapply(target_counts, is.null, logical(1))]
save_rds_atomic(target_counts, file.path(out_dir, "target_counts.rds"))

## ---- trajectories ----
tr <- do.call(rbind, lapply(seq_len(nrow(traj)), function(i) {
  id <- traj$id[i]
  yi <- salehi_input(id, ends = TRUE, paths)
  ids <- lineages[[id]]$ids
  times <- input_times(yi)
  x0 <- canon_counts(yi$x[, 1], rownames(yi$x)); x1 <- canon_counts(yi$x[, 2], rownames(yi$x))
  data.frame(id = id, source = traj$line[i], profile_source = traj$line[i], meta_source = src_of(utils::tail(ids, 1)),
             datasetname = traj$datasetname[i], first_uid = ids[1], last_uid = utils::tail(ids, 1),
             profile_first_uid = traj$first_uid[i], profile_last_uid = traj$last_uid[i],
             time_first = times[1], time_last = times[2], interval_days = diff(times),
             cells_first = sum(x0), cells_last = sum(x1),
             input_hash = obj_hash(c(paste(times, collapse = ","), "#", paste(names(x0), x0), "#", paste(names(x1), x1))),
             stringsAsFactors = FALSE)
}))
stopifnot(all(tr$first_uid == tr$profile_first_uid), all(tr$last_uid == tr$profile_last_uid),
          all(tr$profile_source == tr$meta_source))
# instance: same first and last uid and the same counts
tr$instance_key <- paste(tr$first_uid, tr$last_uid, tr$input_hash, sep = "|")
inst_ids <- tapply(tr$id, tr$instance_key, function(v) sort(v)[1])
tr$instance_id <- unname(inst_ids[tr$instance_key])
utils::write.table(tr, file.path(out_dir, "trajectories.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- descendants within 4 parent edges ----
ot <- do.call(rbind, lapply(seq_len(nrow(tr)), function(i) {
  parent <- tr$last_uid[i]
  days_per_p <- ifelse(src_of(parent) %in% c("SA906", "SA039"), 5, 15)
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
  data.frame(source = tr$source[i], traj_id = tr$id[i], instance_id = tr$instance_id[i],
             first_uid = tr$first_uid[i], last_uid = parent, target_uid = d$target_uid, depth = d$depth,
             horizon_days = d$horizon_days, days_per_passage = days_per_p,
             window = ifelse(d$horizon_days <= 0, "nonpositive", ifelse(d$horizon_days <= 60, "main", "long")),
             target_source = src_of(d$target_uid), input_hash = tr$input_hash[i],
             target_status = ifelse(is.na(st$status), "missing", st$status), target_hash = st$target_hash,
             target_cells = st$cells, target_uninterpretable_cells = st$uninterpretable_cells,
             stringsAsFactors = FALSE)
}))
utils::write.table(ot, file.path(out_dir, "origins_targets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- instances and their targets ----
it <- ot[!duplicated(paste(ot$instance_id, ot$target_uid)), ]
inst <- do.call(rbind, lapply(split(tr, tr$instance_id), function(g) {
  t <- it[it$instance_id == g$instance_id[1] & it$target_status == "ok", ]
  data.frame(instance_id = g$instance_id[1], source = g$source[1], first_uid = g$first_uid[1], last_uid = g$last_uid[1],
             input_hash = g$input_hash[1], members = paste(sort(g$id), collapse = ","), n_members = nrow(g),
             n_main_targets = sum(t$window == "main"), n_long_targets = sum(t$window == "long"),
             horizon_main = if (any(t$window == "main")) max(t$horizon_days[t$window == "main"]) else NA_real_,
             horizon_all = if (any(t$window %in% c("main", "long"))) max(t$horizon_days[t$window %in% c("main", "long")]) else NA_real_,
             stringsAsFactors = FALSE)
}))
utils::write.table(inst, file.path(out_dir, "instances.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
main <- it[it$window == "main" & it$target_status == "ok", ]
den <- unique(main[, c("source", "target_uid")])
den <- den[order(den$source, den$target_uid), ]
utils::write.table(den, file.path(out_dir, "targets_main.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

## ---- summary ----
cat("trajectories:", nrow(tr), " instances:", nrow(inst), "\n")
cat("lineage roots in another source:", sum(!lc$same_source), "\n")
cat("uids:", nrow(uid_status), " ambiguous:", sum(uid_status$status != "ok"), "\n")
cat("origin-target rows by window and status:\n"); print(table(ot$window, ot$target_status))
cat("instance-target rows by window (ok):\n"); print(table(it$window[it$target_status == "ok"]))
cat("main (source, target) denominator:", nrow(den), "\n"); print(table(den$source))
cat("instances with a main target by source:\n"); print(table(inst$source[inst$n_main_targets > 0]))
cat("long targets (instance-target, ok):", sum(it$window == "long" & it$target_status == "ok"), "\n")
cat("distinct (traj, target) main:", nrow(unique(ot[ot$window == "main", c("traj_id", "target_uid")])),
    " distinct main targets:", length(unique(ot$target_uid[ot$window == "main"])), "\n")
cat("uninterpretable target cells (main, ok):", sum(main$target_uninterpretable_cells), "\n")
