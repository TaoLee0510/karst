# L1: reproduce the frozen Salehi rate-grid task roster at 0.5 and 0.25.
# A scheduler table stores the row ids of the frozen-format task table,
# keeping the minobs lists in the input table rather than in RV_ARGS.
root <- file.path(Sys.getenv("ROUND_HOME"), "tasks", "salehi_rate_low")
rc <- Sys.getenv("RC_HOME")
template <- file.path(rc, "Code", "paper", "tasks", "salehi_rate_grid", "x02", "tasks_salehi.tsv")
fits <- utils::read.delim(template, colClasses = c(minobs = "character"), stringsAsFactors = FALSE)
stopifnot(nrow(fits) == 1928L, all(fits$source == "salehi"), !anyDuplicated(fits$task),
          all(fits$method %in% c("karst", "alfak")))
traj <- list.files(file.path(rc, "data", "paper", "processed", "salehi", "alfak_inputs"), pattern = "[.]Rds$")
stopifnot(length(traj) == 277L)
for (denom in c(2L, 4L)) {
  label <- paste0("x1_", denom)
  dir <- file.path(root, label)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  fits$pm <- 5e-5 / denom
  fits$beta_multiple <- 1 / denom
  write <- function(x, name) utils::write.table(x, file.path(dir, paste0(name, ".tsv")), row.names = FALSE, quote = FALSE, sep = "\t")
  write(fits, "tasks_salehi")
  for (method in c("karst", "alfak")) {
    write(data.frame(stage = "fit", label = label, index = fits$task[fits$method == method]), paste0("fit_", method))
  }
  write(data.frame(stage = "score", label = label, index = seq_along(traj)), "score")
  write(data.frame(stage = "noise", label = label, index = seq_len(ceiling(length(traj) / 10L))), "noise")
  cat(label, "1928 fit tasks,", length(traj), "score tasks and", ceiling(length(traj) / 10L), "noise tasks\n")
}
