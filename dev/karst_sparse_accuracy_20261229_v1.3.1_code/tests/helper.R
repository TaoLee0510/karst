# helper.R -- a tiny test ledger. Each test script: source boot.R, ua_acc_boot(...), t_start("T08"), t_ok(name, condition, note), t_end().
t_env <- new.env()
t_start <- function(id) { t_env$id <- id; t_env$rows <- list(); t_env$t0 <- proc.time()[["elapsed"]] }
t_ok <- function(test, pass, note = "") { t_env$rows[[length(t_env$rows) + 1L]] <- data.frame(test = test, pass = isTRUE(pass), note = as.character(note)[1L], stringsAsFactors = FALSE); invisible(pass) }
t_near <- function(test, a, b, tol = 1e-12) { d <- if (length(a) == length(b) && identical(is.na(unname(a)), is.na(unname(b)))) max(0, abs(unname(a) - unname(b)), na.rm = TRUE) else Inf; t_ok(test, d <= tol, sprintf("largest difference %.3g (limit %.0e)", d, tol)) }
t_stops <- function(test, expr) t_ok(test, inherits(tryCatch({ force(expr); 0 }, error = identity), "error"), "stops")
t_end <- function() {
  r <- do.call(rbind, t_env$rows); ua_acc_write_tsv(r, file.path(Sys.getenv("RUN"), "checks", paste0(t_env$id, ".tsv")), overwrite = TRUE)
  if (any(!r$pass)) { print(r[!r$pass, ], row.names = FALSE, right = FALSE); ua_acc_stop(sprintf("%s: %d of %d checks fail", t_env$id, sum(!r$pass), nrow(r))) }
  cat(sprintf("%s passed: %d checks in %.0f s\n", t_env$id, nrow(r), proc.time()[["elapsed"]] - t_env$t0))
}
t_keys <- function(n, seed, steps = 3L, n_chr = 22L) { set.seed(seed); m <- matrix(2L, n, n_chr); for (i in seq_len(n)) for (j in seq_len(sample.int(steps, 1L))) { c <- sample.int(n_chr, 1L); m[i, c] <- min(6L, max(1L, m[i, c] + sample(c(-1L, 1L), 1L))) }; unique(ua_acc_label(m)) }
