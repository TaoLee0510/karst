# kn_check_matched_scale.R -- the matched-strength scale c recomputed on the platform of record (the image on the HPC) and compared, as
# hexadecimal text, with design/tables/matched_scale.tsv (made on the Mac). DEFINITION 4 asks for the platform of record; C7 runs this
# in the pilot step. Writes <KN_OUT>/pilot/matched_scale_check.tsv and matched_scale_verdict.txt (PASS / FAIL); hpc/submit.sh refuses the
# production population array unless the verdict is PASS. A FAIL means the tables must be rebuilt with the recomputed c (the new hex
# is in the check table), and every population of MG-J3-P4-g-match would be a different landscape: report to the main session.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))
ms <- utils::read.delim(file.path(KN_STUDY, "design", "tables", "matched_scale.tsv"), stringsAsFactors = FALSE, colClasses = "character")
spec <- kn_spec_mixture(J = 3L, gate = "softmax", patch = 4, boundary = "gradual", amplitudes = TRUE, eta = 0.5, scale = 1)
m <- kn_matched_scale(spec)
now <- c(c_hex = sprintf("%a", m$c), sigma_tilde_hex = sprintf("%a", m$sigma_tilde), sigma_ref_hex = sprintf("%a", m$sigma_ref))
same <- vapply(names(now), function(k) identical(now[[k]], ms[[k]][1L]), TRUE)
dir.create(file.path(KN_OUT, "pilot"), recursive = TRUE, showWarnings = FALSE)
kt_write_tsv(data.frame(item = names(now), stored = unlist(ms[1L, names(now)]), recomputed = unname(now), equal = unname(same)), file.path(KN_OUT, "pilot", "matched_scale_check.tsv"))
writeLines(if (all(same)) "PASS" else "FAIL", file.path(KN_OUT, "pilot", "matched_scale_verdict.txt"))
cat("matched scale on this platform:", if (all(same)) "PASS (hex equal)" else "FAIL", "\n"); if (!all(same)) quit(status = 1L)
