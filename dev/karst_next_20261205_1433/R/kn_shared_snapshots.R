# kn_shared_snapshots.R -- the identity check of shared snapshots (DESIGN.md 8.3 point 2, 10).
#   Rscript R/kn_shared_snapshots.R STEM_A STEM_B
# For every population present under <KN_OUT>/STEM_A and STEM_B (for example pilot_populations and pilot_populations_ext, or a
# production folder and the folder of the rerun after a T0 change): the snapshots on the days both hold must be identical, and the
# thinning records up to the shorter run. Writes <KN_OUT>/identity/<A>__<B>.tsv and _verdict.txt (PASS / FAIL); exit 1 on FAIL.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_pilot_lib.R"))
a <- commandArgs(TRUE); if (length(a) != 2L) stop("usage: kn_shared_snapshots.R STEM_A STEM_B", call. = FALSE)
r <- kn_shared_snapshots(file.path(KN_OUT, a[[1L]]), file.path(KN_OUT, a[[2L]]))
dir.create(file.path(KN_OUT, "identity"), showWarnings = FALSE, recursive = TRUE)
base <- file.path(KN_OUT, "identity", paste0(a[[1L]], "__", a[[2L]]))
kt_write_tsv(r, paste0(base, ".tsv"))
ok <- all(r$snapshots_identical & r$passages_identical)
writeLines(if (ok) "PASS" else paste0("FAIL: ", paste(r$population_id[!(r$snapshots_identical & r$passages_identical)], collapse = ", ")), paste0(base, "_verdict.txt"))
cat(sprintf("shared snapshots: %d populations, %s\n", nrow(r), if (ok) "PASS" else "FAIL")); if (!ok) quit(status = 1L)
