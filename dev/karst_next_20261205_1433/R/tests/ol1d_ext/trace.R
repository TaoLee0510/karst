source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
stopifnot(task == "c2", kn_split_guard_active())
expected_pin <- switch(platform,
  Darwin = "dae5498b36cca6f8434ed6a222b76d20a597ea4159043c5834d35c83d514b37e",
  Linux = "8601093a7841bcf1dfe67d94de9500667df22014e296f6bb12f10136dca0e971")
stopifnot(identical(hash, expected_pin), !isTRUE(getOption("karst.convergence_restarts")))
source("R/tests/ol1d_ext/trace_calls.R")
source("R/tests/ol1d_ext/trace_geometry.R")
source("R/tests/ol1d_ext/trace_case.R")
stopifnot(kn_split_guard_active())
root <- file.path(out, "trace")
stopifnot(!file.exists(root), dir.create(root))
tr_book <- new.env(parent = emptyenv())
tr_book$holds <- character()
tr_gate <- function(dir, label, ok, detail = "") {
  file <- file.path(dir, "trace_checks.tsv")
  write.table(data.frame(check = label, ok = isTRUE(ok), detail = detail), file,
              append = file.exists(file), col.names = !file.exists(file), row.names = FALSE, sep = "\t")
  if (!isTRUE(ok)) tr_book$holds <- c(tr_book$holds, paste(basename(dir), label, detail))
}
pairs <- list()
for (role in c("validation", "warning")) {
  stopifnot(kn_split_guard_active())
  for (n in c(16L,24L)) {
    stopifnot(kn_split_guard_active())
    id <- paste(role, n, sep = "_")
    dir <- file.path(root, id)
    stopifnot(!file.exists(dir), dir.create(dir))
    ep <- tryCatch(tr_case(dir, role, n), error = function(e) {
      if (inherits(e, c("kn_sealed_split_read","kn_sealed_read","kn_outside_allowed_read"))) stop(e)
      tr_gate(dir, "case exception", FALSE, conditionMessage(e))
      if (length(tr_book$records)) tr_raw(lapply(tr_book$records, as.list),
                                         file.path(dir, "exception_records.rds"))
      NULL
    })
    if (!is.null(ep)) pairs[[id]] <- ep
  }
  # All pair distances are retained. The nearest coordinate match and the
  # registered 0.001 cutoff are separate from the optimizer value tolerance.
  a <- pairs[[paste0(role, "_16")]]
  b <- pairs[[paste0(role, "_24")]]
  if (!is.null(a) && !is.null(b)) {
    cross <- expand.grid(a = names(a$points), b = names(b$points), stringsAsFactors = FALSE)
    for (i in seq_len(nrow(cross))) {
      stopifnot(kn_split_guard_active())
      aa <- a$points[[cross$a[i]]]; bb <- b$points[[cross$b[i]]]
      cross$distance[i] <- max(abs(aa$u - bb$u))
      cross$scale_distance[i] <- max(abs(aa$z - bb$z))
      cross$delta_J[i] <- bb$geometry$J - aa$geometry$J
      cross$delta_L[i] <- bb$geometry$L - aa$geometry$L
    }
    cross$within_mode_threshold <- cross$distance < 1e-3
    cross$nearest <- ave(cross$distance,cross$a,FUN=min) == cross$distance
    write.table(cross, file.path(root, paste0(role,"_cross_order.tsv")), sep="\t", row.names=FALSE)
  }
}
writeLines(c("prospective_release=HOLD","scientific_verdict=HOLD (original C2 convergence code retained)",
             paste0("trace_check_exit=", if (length(tr_book$holds)) 42L else 0L),
             tr_book$holds), file.path(root,"status.txt"))
if (length(tr_book$holds)) {
  print(tr_book$holds)
  quit(save = "no", status = 42L)
}
