# Compare two output trees of the same tasks (replay gate): every .Rds/.rds,
# .tsv and .csv file present in either tree is read and compared with
# rc_compare() (discrete fields equal; numbers within abs 1e-10 or rel 1e-8;
# provenance fields such as times, nodes and the task info `prov` skipped).
#
#   Rscript Code/common/gate_compare.R ROOT_A ROOT_B OUT_TSV [b_only [MIN_DIRS]]
#
# With b_only, ROOT_B is a replay of some tasks and ROOT_A the production
# tree: every folder of ROOT_B that holds a run.Rds (a fit folder) must hold
# the same files as the same folder of ROOT_A (a replay that stopped early
# leaves files missing), and ROOT_B must hold exactly MIN_DIRS such folders
# (brc_paper.sh passes the number of minobs folders the replayed tasks make).
# Writes one row per file (equal / differs / missing) and, for files with
# differences, the first 20 differing paths. Exits 1 if a root is missing,
# nothing was compared, or any file differs or is missing.
args <- commandArgs(trailingOnly = TRUE)
a <- args[[1L]]; b <- args[[2L]]; out <- args[[3L]]
b_only <- length(args) >= 4L && identical(args[[4L]], "b_only")
# b_files: a replay whose outputs are single files (own benchmark fits
# <dataset>__<method>.rds): every file of ROOT_B against the same file of
# ROOT_A, and exactly MIN_DIRS of them (the tasks replayed)
b_files <- length(args) >= 4L && identical(args[[4L]], "b_files")
min_dirs <- if (length(args) >= 5L) as.integer(args[[5L]]) else 1L
for (r in c(a, b)) if (!dir.exists(r)) stop("root does not exist: ", r, call. = FALSE)
pattern <- "\\.([Rr]ds|tsv|csv)$"
# The seed records added after a fit (karst_rng.Rds, alfak_rng.Rds;
# DECISIONS.md 2026-12-04 12:52) are not outputs of the fit task: a replay
# makes none, so they are left out of both trees.
list_tree <- function(root) {
  f <- list.files(root, pattern = pattern, recursive = TRUE)
  f[!grepl("\\.prov\\.rds$", f) & !basename(f) %in% c("karst_rng.Rds", "alfak_rng.Rds")]
}
fa <- list_tree(a); fb <- list_tree(b)
if (b_files) {
  if (length(args) >= 5L && length(fb) != min_dirs)
    stop(sprintf("replay root holds %d files, the replayed tasks make %d: %s", length(fb), min_dirs, b), call. = FALSE)
  files <- sort(fb)
} else if (b_only) {
  dirs <- unique(dirname(fb[basename(fb) == "run.Rds"]))
  # MIN_DIRS from brc_paper.sh is the number of minobs folders the replayed
  # tasks make (each task's minobs list), so a replay killed part-way fails
  if (length(args) >= 5L && length(dirs) != min_dirs)
    stop(sprintf("replay root holds %d fit folders, the replayed tasks make %d: %s", length(dirs), min_dirs, b), call. = FALSE)
  if (length(dirs) < 1L) stop("replay root holds no fit folder: ", b, call. = FALSE)
  # every file production has in a replayed fit folder is expected in the replay
  keep <- Reduce(`|`, lapply(dirs, function(d) startsWith(fa, paste0(d, "/"))), logical(length(fa)))
  in_dirs <- fa[keep]
  files <- sort(union(fb, in_dirs))
} else {
  files <- sort(union(fa, fb))
}
if (!length(files)) stop("no files to compare under ", a, " and ", b, call. = FALSE)
read_any <- function(p) {
  if (grepl("\\.[Rr]ds$", p)) return(readRDS(p))
  sep <- if (grepl("\\.tsv$", p)) "\t" else ","
  utils::read.table(p, sep = sep, header = TRUE, quote = "\"", comment.char = "", check.names = FALSE,
                    stringsAsFactors = FALSE, na.strings = c("NA", ""))
}
rows <- lapply(files, function(f) {
  if (!f %in% fa || !f %in% fb) return(data.frame(file = f, result = "missing", n_diff = NA, detail = if (f %in% fa) "only in A" else "only in B"))
  d <- rc_compare(read_any(file.path(a, f)), read_any(file.path(b, f)))
  if (!nrow(d)) return(data.frame(file = f, result = "equal", n_diff = 0L, detail = ""))
  data.frame(file = f, result = "differs", n_diff = nrow(d),
             detail = paste(head(paste0(d$path, " [", d$problem, ": ", d$detail, "]"), 20L), collapse = " | "))
})
res <- do.call(rbind, rows)
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, out, sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("%d files: %d equal, %d differ, %d missing -> %s\n", nrow(res), sum(res$result == "equal"),
            sum(res$result == "differs"), sum(res$result == "missing"), out))
if (any(res$result != "equal")) { print(res[res$result != "equal", ], row.names = FALSE); quit(status = 1L) }
