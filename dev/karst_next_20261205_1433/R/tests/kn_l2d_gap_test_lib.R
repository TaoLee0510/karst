# kn_l2d_gap_test_lib.R -- the row selection of the L2d-GAP tests (pure; needs R/kn_l2d_gap_lib.R). A new file, made after test job 25934085 stopped: its selection returned NA for a set without an
# eligible data set, and a table indexed by NA gave every row, so a vector stood where one path belongs.

# The one row of a task table for a data set, as a list. Stops on NA, on no row and on more than one row.
kl2g_one_row <- function(tab, id) {
  if (length(id) != 1L || is.na(id) || !nzchar(id)) stop("one data set id expected, got: ", paste(format(id), collapse = ", "), call. = FALSE)
  r <- tab[!is.na(tab$dataset_id) & tab$dataset_id == id, , drop = FALSE]
  if (nrow(r) != 1L) stop(sprintf("%d rows for data set %s, not 1", nrow(r), id), call. = FALSE)
  as.list(r)
}

# Three more data sets for the full-size test, from a check-inputs table: the smallest T map (ties by the pilot's hash) of (a) the coupled sets with parent cells off K's map, (b) the coupled sets with
# every parent karyotype on K's map, (c) the own landscapes with parent cells off K's map. `done`: data sets already tested. A slot without a candidate is left out; NA is never returned.
kl2g_pick_datasets <- function(ci, done = character(0), min_parent = 5L) {
  z <- ci[(is.na(ci$problem) | !nzchar(ci$problem)) & !(ci$dataset_id %in% done), , drop = FALSE]
  for (cn in c("n_t_map", "n_parent", "n_parent_off_k")) z[[cn]] <- as.integer(z[[cn]])
  z <- z[!is.na(z$n_t_map) & !is.na(z$n_parent_off_k) & z$n_parent >= min_parent, , drop = FALSE]
  z <- z[order(z$n_t_map, kl2g_hash(z$dataset_id), method = "radix"), , drop = FALSE]
  first <- function(k) z$dataset_id[which(k)[1L]]
  out <- c(coupled_off_k = first(z$main_set != "own_pool3" & z$n_parent_off_k > 0L), coupled_all_on_k = first(z$main_set != "own_pool3" & z$n_parent_off_k == 0L),
           own_off_k = first(z$main_set == "own_pool3" & z$n_parent_off_k > 0L))
  out[!is.na(out)]
}
