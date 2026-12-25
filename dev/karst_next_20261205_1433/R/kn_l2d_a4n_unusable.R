# kn_l2d_a4n_unusable.R -- the data sets with a training day without cells (line L2d, Amendment 4, step 3.1, part b; fix round 1, audit finding M1). A new file (no original). Definitions only.
# The list is written by the tables job (R/kn_l2d_a4n_fit_tables_Ver2.R), 0 rows included; every later check reads it and says how many records it expected to be such an outcome and how many it found.
# The outcome itself is the runner's: status `error`, message KL2A4C$n_unusable ("data set unusable: a training day has no cells"), for fits and forecasts alike.
KL2A4N_DEAD <- list(table = "l2d_a4n_unusable.tsv")                                                                                                                     # L2D-A4n fix1
kn_a4n_unusable_file <- function(root) file.path(root, "tables", KL2A4N_DEAD$table)                                                                                     # L2D-A4n fix1
# the ids of the list; a missing list stops (it is not the same as a list without rows)
kn_a4n_unusable_ids <- function(root) {                                                                                                                                 # L2D-A4n fix1
  f <- kn_a4n_unusable_file(root)
  kn_a4c_chk(file.exists(f), sprintf("the list of data sets without cells on a training day is missing (the tables job writes it): %s", f))
  u <- kn_a4c_read_plain(f)
  kn_a4c_chk("dataset_id" %in% names(u) && !anyDuplicated(u$dataset_id), "the list of unusable data sets is not one line per data set")
  as.character(u$dataset_id)
}
