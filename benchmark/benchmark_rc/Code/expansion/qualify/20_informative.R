# Part E, step E2b: informative-condition labels from the true population
# histories, by the rule frozen before any population was simulated
# (Code/expansion/config/informative_rule.md). Exploration replicates only;
# never fits, scores or real data. No condition is removed: a condition that
# fails the rule is labelled selection-poor.
#
#   Rscript expansion/qualify/20_informative.R      (cwd ROUND_HOME)
#
# Reads  BENCH_HOME/Results/expansion/design/{trajectories.tsv, conditions.tsv, record_days.txt}
#        BENCH_HOME/Results/expansion/populations/<simulator>/truth/<trajectory>.rds (explore split)
#        BENCH_HOME/Code/expansion/config/informative_rule.md (its sha256 goes into rule.tsv and the sidecars)
# Writes BENCH_HOME/Results/expansion/qualify/informative/
#          first_day.tsv   per exploration trajectory: the first record day on which a
#                          karyotype other than the diploid founder holds >= 1% of the
#                          cells (NA: never up to the end day), the share on that day,
#                          the number of record days read and of extinct days
#          labels.tsv      per condition x generator x design: the design's last
#                          training day, replicates read, replicates passing, the label
#                          (informative: >= 8 of 15 pass; else selection-poor)
#          rule.tsv        the rule file's sha256 and the designs with their last training days
# Stops if a condition x generator does not have exactly 15 exploration
# replicates, or a design's last training day is not a record day.
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
out_dir <- file.path(P$qualify, "informative")
rule_file <- file.path(P$config, "informative_rule.md")
traj_file <- file.path(P$design, "trajectories.tsv")
cond_file <- file.path(P$design, "conditions.tsv")
days_file <- file.path(P$design, "record_days.txt")
for (f in c(rule_file, traj_file, cond_file, days_file)) if (!file.exists(f)) stop("missing ", f, call. = FALSE)

# The rule's designs and last training days (informative_rule.md, section
# "Core designs and their last training days"; the 10-point series with their
# last day)
designs <- data.frame(
  design = c("C-s0060-n2g42", "C-s0060-n8g6", "C-s0060-n2g336", "C-s1440-n2g42", "C-s1440-n8g6", "C-s1440-n2g336",
             "series-young", "series-old", "series-long"),
  last_training_day = c(102, 102, 396, 1482, 1482, 1776, 200, 1000, 1000),
  stringsAsFactors = FALSE)
record_days <- as.numeric(readLines(days_file))
off <- designs$design[!designs$last_training_day %in% record_days]
if (length(off)) stop("last training day is not a record day for: ", paste(off, collapse = ", "), call. = FALSE)

FOUNDER <- paste(rep(2L, 22), collapse = ".")
THRESHOLD <- 0.01
PASS_MIN <- 8L
N_EXPLORE <- 15L

traj <- utils::read.delim(traj_file, stringsAsFactors = FALSE, colClasses = "character")
cond <- utils::read.delim(cond_file, stringsAsFactors = FALSE, colClasses = "character")
traj <- traj[traj$split == "explore", ]
files <- file.path(P$populations, traj$simulator, "truth", paste0(traj$trajectory_id, ".rds"))
missing <- traj$trajectory_id[!file.exists(files)]
if (length(missing)) stop(length(missing), " exploration populations missing, e.g. ", missing[1], call. = FALSE)

first_day <- do.call(rbind, lapply(seq_len(nrow(traj)), function(i) {
  truth <- readRDS(files[i])
  if (!identical(truth$trajectory_id, traj$trajectory_id[i])) stop("trajectory id mismatch in ", files[i], call. = FALSE)
  snaps <- truth$snapshots
  days <- sort(as.numeric(names(snaps)))
  hit <- NA_real_; share <- NA_real_; extinct <- 0L
  for (d in days) {
    pop <- snaps[[as.character(d)]]
    if (!length(pop) || sum(pop) <= 0) { extinct <- extinct + 1L; next }
    other <- pop[names(pop) != FOUNDER]
    s <- if (length(other)) max(other) / sum(pop) else 0
    if (is.na(hit) && s >= THRESHOLD) { hit <- d; share <- s }
  }
  data.frame(trajectory_id = traj$trajectory_id[i], simulator = traj$simulator[i], condition_id = traj$condition_id[i],
             landscape_id = traj$landscape_id[i], first_day_1pct = hit, share_on_first_day = share,
             record_days_read = length(days), extinct_days = extinct, stringsAsFactors = FALSE)
}))

groups <- split(first_day, list(first_day$condition_id, first_day$simulator), drop = TRUE)
labels <- do.call(rbind, lapply(groups, function(g) {
  if (nrow(g) != N_EXPLORE) stop(sprintf("%s %s: %d exploration replicates, expected %d", g$condition_id[1], g$simulator[1],
                                         nrow(g), N_EXPLORE), call. = FALSE)
  do.call(rbind, lapply(seq_len(nrow(designs)), function(j) {
    n_pass <- sum(!is.na(g$first_day_1pct) & g$first_day_1pct <= designs$last_training_day[j])
    data.frame(condition_id = g$condition_id[1], simulator = g$simulator[1], design = designs$design[j],
               last_training_day = designs$last_training_day[j], replicates = nrow(g), passing = n_pass,
               label = if (n_pass >= PASS_MIN) "informative" else "selection-poor", stringsAsFactors = FALSE)
  }))
}))
labels <- labels[order(match(labels$condition_id, cond$condition_id), labels$simulator,
                       match(labels$design, designs$design)), ]
if (length(setdiff(cond$condition_id, labels$condition_id))) stop("conditions without labels", call. = FALSE)

rule_sha <- unname(ex_sha256(rule_file))
rule <- rbind(data.frame(item = "rule_file", value = "Code/expansion/config/informative_rule.md"),
              data.frame(item = "rule_sha256", value = rule_sha),
              data.frame(item = "threshold", value = as.character(THRESHOLD)),
              data.frame(item = "pass_min_of_15", value = as.character(PASS_MIN)),
              data.frame(item = paste0("last_training_day:", designs$design), value = as.character(designs$last_training_day)))
inputs <- c(rule_file, traj_file, cond_file, days_file)
ex_prov(file.path(out_dir, "first_day.tsv"), c(inputs, files))
ex_write_tsv(first_day, file.path(out_dir, "first_day.tsv"))
ex_prov(file.path(out_dir, "labels.tsv"), c(inputs, files))
ex_write_tsv(labels, file.path(out_dir, "labels.tsv"))
ex_prov(file.path(out_dir, "rule.tsv"), inputs)
ex_write_tsv(rule, file.path(out_dir, "rule.tsv"))

wide <- stats::reshape(labels[, c("condition_id", "simulator", "design", "passing")], idvar = c("condition_id", "simulator"),
                       timevar = "design", direction = "wide")
names(wide) <- sub("^passing[.]", "", names(wide))
print(wide, row.names = FALSE)
cat(sprintf("informative rule %s: %d of %d condition x generator x design cells informative\n", substr(rule_sha, 1, 12),
            sum(labels$label == "informative"), nrow(labels)))
