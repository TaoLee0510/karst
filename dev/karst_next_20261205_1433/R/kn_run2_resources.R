# kn_run2_resources.R -- starting memory tier, time limit and CPU-hours per group, from a pilot's run records (step RUN-2;
# PLAN_Ver5 11.3 P-fit, 12).
#
#   Rscript R/kn_run2_resources.R TABLE [--by kind,method,arm,rate_id] [--policy max|scaled] [--label NAME]
#
# The pilot rows are rows of the production table that already have a completed run record (they are kept and skipped
# later). Per group of --by (default kind, method, arm, rate_id; method and kind must be in it: one array = one method):
#   mem   the smallest tier holding 2 x the largest pilot peak (at least 4G); an OOM rerun climbs from there
#   time  12:00:00 (policy max, the stage-1 rule: a limit costs nothing, a task killed early is lost) or 3 x the longest
#         pilot row rounded up to the hour (policy scaled); verdict over_12h when 3 x the longest is above 12 h
#   cpu_hours  rows of the group in the whole table x the mean pilot seconds / 3600
# A group without a pilot row gets verdict no_pilot and no numbers (nothing is estimated without a timing).
# Writes <KN_RUN2_OUT>/resources/<table stem>__<label or time>/: groups.tsv and one <group>.env per group, which
# hpc/run2_submit.sh reads (KN_KIND, KN_METHOD, KN_TABLE, KN_GROUP, KN_TASKS, KN_N_TASKS, KN_MEM, KN_TIME, KN_CPU_HOURS,
# KN_VERDICT, KN_BASIS). Reads run records only (never a result's content).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k, d) if (k %in% a) a[match(k, a) + 1L] else d
by <- strsplit(opt("--by", "kind,method,arm,rate_id"), ",", fixed = TRUE)[[1L]]
policy <- opt("--policy", "max"); label <- opt("--label", format(Sys.time(), "%Y%m%dT%H%M%S"))
if (!all(c("kind", "method") %in% by)) stop("--by must hold kind and method (one array = one method)", call. = FALSE)
if (!length(a) || startsWith(a[[1L]], "--")) stop("usage: kn_run2_resources.R TABLE [--by ...] [--policy max|scaled] [--label NAME]", call. = FALSE)
table_rel <- a[[1L]]
table_file <- if (grepl("^/", table_rel)) table_rel else file.path(KN_STUDY, table_rel)
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # last setup step (rule 1)
out_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
kn_run2_assert_guard()                                                             # rule 2, before the read loop
recs <- list()
for (i in seq_len(nrow(tab))) {
  f <- kn_run2_out_file(out_root, tab[i, ])
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) next
  r <- kn_run2_read_record(paste0(f, ".run.tsv"))
  recs[[length(recs) + 1L]] <- cbind(tab[i, by, drop = FALSE], data.frame(task = tab$task[i], seconds = as.numeric(kn_run2_record_value(r, "seconds")),
                                     peak_memory_mb = as.numeric(kn_run2_record_value(r, "peak_memory_mb")), status = kn_run2_record_value(r, "status"), stringsAsFactors = FALSE))
}
rec <- if (length(recs)) do.call(rbind, recs) else cbind(tab[0, by, drop = FALSE], data.frame(task = integer(0), seconds = numeric(0), peak_memory_mb = numeric(0), status = character(0)))
g <- kn_run2_resources(rec, tab, by = by, policy = policy)
odir <- file.path(out_root, "resources", paste0(sub("[.]tsv$", "", basename(table_file)), "__", label))
kn_run2_write_tsv(g, file.path(odir, "groups.tsv"))
for (i in seq_len(nrow(g))) {
  tagv <- gsub("[^A-Za-z0-9.-]+", "_", paste(g[i, by], collapse = "__"))
  env <- c(KN_KIND = g$kind[i], KN_METHOD = g$method[i], KN_TABLE = table_rel, KN_GROUP = g$group[i], KN_TASKS = g$tasks[i],
           KN_N_TASKS = g$n_rows[i], KN_MEM = g$mem[i], KN_TIME = g$time[i], KN_CPU_HOURS = sprintf("%.1f", g$cpu_hours[i]),
           KN_VERDICT = g$verdict[i], KN_BASIS = sprintf("%d pilot rows (%s errors), max peak %.0f MB, median %.0f s, max %.0f s; policy %s",
                                                          g$n_pilot[i], g$n_pilot_error[i], g$max_peak_mb[i], g$median_s[i], g$max_s[i], policy))
  writeLines(paste0(names(env), "=", env), file.path(odir, paste0(tagv, ".env")))
}
print(g[, setdiff(names(g), "tasks")], row.names = FALSE)
cat(sprintf("CPU-hours of the groups with a pilot: %.1f; groups without a pilot: %d\nwritten: %s\n", sum(g$cpu_hours, na.rm = TRUE), sum(g$verdict == "no_pilot"), odir))
