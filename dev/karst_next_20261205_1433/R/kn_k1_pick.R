# kn_k1_pick.R -- seeded, stratified pick of the trajectory ids for the K1 stored-trajectory compare (landscape/hpc/k1_replay_compare.R).
#   Rscript R/kn_k1_pick.R TABLE_COPY [FRACTION]
# TABLE_COPY: a copy, made by C7 or the steward under <KN_OUT>/replay/, of the review round's trajectories DESIGN table with the columns
# trajectory_id, simulator, family, set (no result, no outcome). The developer's guard refuses the original (a sealed folder), so
# the copy is the input. Per stratum simulator x family x set: max(1, ceiling(2%)) ids, seed kn_seed("k1_pick").
# Writes <KN_OUT>/replay/k1_ids.txt (one id per line) and k1_pick.tsv.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_pilot_lib.R"))
a <- commandArgs(TRUE); if (length(a) < 1L) stop("usage: kn_k1_pick.R TABLE_COPY [FRACTION]", call. = FALSE)
tab <- utils::read.delim(a[[1L]], stringsAsFactors = FALSE)
ids <- kn_k1_pick(tab, if (length(a) >= 2L) as.numeric(a[[2L]]) else 0.02)
dir.create(file.path(KN_OUT, "replay"), showWarnings = FALSE, recursive = TRUE)
writeLines(ids, file.path(KN_OUT, "replay", "k1_ids.txt"))
kt_write_tsv(tab[match(ids, tab$trajectory_id), c("trajectory_id", "simulator", "family", "set")], file.path(KN_OUT, "replay", "k1_pick.tsv"))
cat(sprintf("K1 pick: %d of %d trajectories\n", length(ids), nrow(tab)))
