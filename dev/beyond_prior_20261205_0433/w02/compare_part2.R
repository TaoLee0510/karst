# W0.2, part 2: the seven refitted data sets in the formal tables (counts at the first time point, formal M1_all beside the pilot's "all pairs")
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433"
MAIN  <- "/Users/4482173/Documents/GitHub/karst/dev/driver_landscape_20261204_1610/results/step1/analysis/main"
rd <- function(...) read.delim(file.path(...), stringsAsFactors = FALSE)
rs <- rd(MAIN, "raw_step.tsv"); sr <- rd(STUDY, "pilot/out/stored_rows.tsv")
w <- reshape(sr[, c("id", "variant", "obs_t0_fav", "M1_all")], idvar = "id", timevar = "variant", direction = "wide")
x <- merge(w, rs[, c("dataset_id", "timing", "arm", "visibility_c1", "n_fav_t0", "n_ref_t0", "n_fav_t1", "n_ref_t1", "m1_all_karst_default", "m1_all_karst_known")], by.x = "id", by.y = "dataset_id")
x <- x[, c("id", "timing", "arm", "visibility_c1", "obs_t0_fav.stored_default", "n_fav_t0", "M1_all.stored_default", "m1_all_karst_default", "M1_all.stored_known", "m1_all_karst_known")]
names(x) <- c("id", "timing", "arm", "visibility_c1", "pilot_obs_t0_fav", "formal_n_fav_t0", "pilot_all_pairs_default", "formal_M1_all_default", "pilot_all_pairs_known", "formal_M1_all_known")
write.table(x, file.path(STUDY, "w02/refit_datasets_counts_and_m1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
options(width = 250); print(x, row.names = FALSE, digits = 4)
