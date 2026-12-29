# kn_ua_m2_by_base.R LABEL -- line UA, module M2, by the main session, after the scoring: the readings of the map by base landscape (no rule; for one sentence of the report). From the second program's counts, which equal
# the map records in every row. Prints, by reading: the number of bases whose value falls, stays, rises; and for "large steps fitted too low" (E) the bases themselves.
Sys.setenv(KN_STUDY = normalizePath(getwd()))
S <- new.env(parent = globalenv()); sys.source("R/kn_ua_m2_second_Ver4.R", S)
study <- normalizePath(getwd()); root <- S$um_root(study, commandArgs(trailingOnly = TRUE)[1L]); S$um_setup(study)
C <- S$um_map_chunks(root); x <- C$counts; m <- C$meta[match(x$dataset_id, C$meta$dataset_id), ]
x$set <- m$set; x$base <- as.character(m$base); x$rate_id <- m$rate_id
cat("cells:", paste(unique(x$cell), collapse = ", "), "\n")
one <- function(cell, set, arm, num, den) {
  y <- x[x$cell == cell & x$set == set & x$arm == arm, ]; y$num <- rowSums(y[, num, drop = FALSE]); y$den <- y[[den]]
  a <- do.call(rbind, lapply(split(y, y$base), function(z) { k <- z$form == "U0" & z$den > 0; d <- sum(z$den[k]); data.frame(base = z$base[1L], rate = paste(unique(z$rate_id), collapse = "+"), n_ds = sum(k), pairs = d,
    default = 100 * sum(z$num[z$form == "U0"]) / d, new = 100 * sum(z$num[z$form == "U3"]) / d) }))
  a <- a[a$pairs >= 20 & a$n_ds >= 3, ]; a$diff <- a$new - a$default; a
}
args <- list(c("E", "own_pool3"), c("S", "own_pool3"), c("S", "cpl_old15"), c("W", "own_pool3"), c("W", "cpl_old15"))
cells <- commandArgs(trailingOnly = TRUE)[-1L]      # cell names of E, S, W
for (a in args) for (arm in c("oracle", "default")) {
  r <- switch(a[1L], E = one(cells[1L], a[2L], arm, "n_low", "n_low_den"), S = one(cells[2L], a[2L], arm, "n_sign", "n_sign_den"), W = one(cells[3L], a[2L], arm, c("n_low", "n_high"), "n_low_den"))
  cat(sprintf("%s %-10s %-8s bases %2d: falls %2d, same %2d, rises %2d; means %.2f -> %.2f\n", a[1L], a[2L], arm, nrow(r), sum(r$diff < 0), sum(r$diff == 0), sum(r$diff > 0), mean(r$default), mean(r$new)))
  if (a[1L] == "E") print(r, row.names = FALSE, digits = 4)
}
