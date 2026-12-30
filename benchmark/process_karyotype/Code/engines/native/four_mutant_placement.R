outer_a_parent <- function(sim) {
  cells <- sim$get_cells()
  a <- cells[cells$mutant == "A", ]
  b <- cells[cells$mutant == "B", ]
  stopifnot(nrow(a) > 0L, nrow(b) > 0L)
  distance_squared <- (a$position_x - mean(b$position_x))^2 +
    (a$position_y - mean(b$position_y))^2
  a[which.max(distance_squared), , drop = FALSE]
}
