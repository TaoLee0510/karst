# kn_ua_m2_second_dry_Ver2.R -- line UA, module M2, by the main session: the second program's map counts against the map records, before any scoring. Prints numbers of rows and of rows that differ only.
#   Rscript R/kn_ua_m2_second_dry_Ver2.R LABEL
Sys.setenv(KN_STUDY = normalizePath(getwd()))
S <- new.env(parent = globalenv()); sys.source("R/kn_ua_m2_second_Ver4.R", S)
label <- commandArgs(trailingOnly = TRUE)[1L]; study <- normalizePath(getwd()); root <- S$um_root(study, label)
S$um_setup(study)
C <- S$um_map_chunks(root); R <- S$um_map_records(root)
their <- R$counts[R$counts$rule == "four" & R$counts$nodes == "study", , drop = FALSE]
one <- function(what, x) cat(sprintf("%-44s rows %6d  differ %d  largest %s\n", what, x$rows, x$differ, format(x$largest)))
one("counts", S$um_compare_counts(C$counts, their, c("dataset_id", "arm", "form", "cell"), S$UM$count_cols))
one("changes", S$um_compare_counts(C$changes, R$changes, c("dataset_id", "arm", "fault"), c("n_elig", "n_default", "n_new_form", "n_repaired", "n_new")))
i <- match(C$meta$dataset_id, R$meta$dataset_id)
cat("data sets", nrow(C$meta), "; missing in the records", sum(is.na(i)), "; status differs", sum(C$meta$status != R$meta$status[i], na.rm = TRUE), "; four fits differs", sum(C$meta$four != (R$meta$four[i] %in% TRUE), na.rm = TRUE), "\n")
s <- R$inputs[R$inputs$what %in% paste0("fit_", S$um_forms), , drop = FALSE]; j <- match(paste(C$shas$dataset_id, C$shas$what), paste(s$dataset_id, s$what))
cat("fit records compared by sha256", sum(!is.na(j)), "; differ", sum(C$shas$sha256[!is.na(j)] != s$sha256[j[!is.na(j)]]), "; not in the records", sum(is.na(j)), "\n")
if ("majors_differ" %in% names(C$left)) cat("data sets where the two rules for the frequent karyotypes differ", sum(C$left$majors_differ), "\n") else cat("columns of `left`:", names(C$left), "\n")
