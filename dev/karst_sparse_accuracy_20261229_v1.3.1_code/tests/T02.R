# T02 (guards): the five refusals of plan 1.4, the write guard, and no package or helper loaded after the split guard. Usage: Rscript --vanilla tests/T02.R  (environment of scripts/acc_env.sh)
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({
  ua_acc_boot(packages = "digest", old = c("R/kn_run2_lib.R", "R/kn_run2_truth_lib.R", "R/kn_e2_lib.R"))
  res <- ua_acc_guard_selftest()
  add <- function(test, answer, pass) res[nrow(res) + 1L, ] <<- list(test, answer, pass)
  w <- function(p) tryCatch({ ua_acc_write_path(p); "passed" }, error = function(e) class(e)[1L])
  run <- Sys.getenv("RUN")
  add("write_inside_run", w(file.path(run, "checks", "x.tsv")), w(file.path(run, "checks", "x.tsv")) == "passed")
  for (p in list(c("write_in_code", file.path(Sys.getenv("CODE"), "x.tsv")), c("write_in_old_study", file.path(Sys.getenv("OLD"), "x.tsv")), c("write_in_other_run", file.path(Sys.getenv("RESULTS"), "acc131_zz", "x.tsv")),
                 c("write_by_dots", paste0(run, "/../x.tsv")), c("write_by_missing_dots", paste0(run, "/no_such/../../x.tsv")))) add(p[[1L]], w(p[[2L]]), w(p[[2L]]) == "ua_acc_write_refused")
  link <- file.path(run, "tmp", "t02_link"); if (!file.exists(link)) file.symlink(Sys.getenv("CODE"), link)
  add("write_through_link", w(file.path(link, "x.tsv")), w(file.path(link, "x.tsv")) == "ua_acc_write_refused")
  ua_acc_narrow_writes("checks"); add("write_outside_the_workers_part", w(file.path(run, "fits", "x.rds")), w(file.path(run, "fits", "x.rds")) == "ua_acc_write_refused")
  add("unregistered_old_file", tryCatch({ ua_acc_source_old("R/kn_split_guard_check.R"); "passed" }, error = function(e) class(e)[1L]), inherits(tryCatch(ua_acc_source_old("R/kn_split_guard_check.R"), error = identity), "ua_acc_error"))
  ua_acc_run_other <- tryCatch({ ua_acc_set_run(Sys.getenv("CODE"), dirname(Sys.getenv("CODE")), Sys.getenv("CODE"), Sys.getenv("OLD"), Sys.getenv("BASE")); "passed" }, error = function(e) class(e)[1L])
  add("run_folder_is_a_source_folder", ua_acc_run_other, ua_acc_run_other == "ua_acc_write_refused")
  add("split_guard_still_active", as.character(kn_split_guard_active()), kn_split_guard_active())
  # the ten code files allowed for the register only (config/SEALED_census.tsv): refused in every other process. On RED there is no repository, so nothing to refuse.
  if (nzchar(Sys.getenv("ROOT"))) { ten <- sub("\t.*", "", utils::tail(readLines(file.path(Sys.getenv("CODE"), "config", "SEALED_census.tsv")), 10L)); a <- vapply(ten, function(f) tryCatch({ kn_guard_check(f); "passed" }, error = function(e) class(e)[1L]), "")
    add("ten_register_files_refused_here", paste(sum(a == "kn_sealed_read"), "of 10"), all(a == "kn_sealed_read")) }
  # seeds: reproducible, spread, and not those of KARST-next for the same key
  s <- ua_acc_seed(paste0("k", 1:2000)); add("seeds", paste(length(unique(s)), "of 2000 differ"), length(unique(s)) == 2000L && all(s >= 0) && identical(s[1:3], ua_acc_seed(paste0("k", 1:3))) && ua_acc_seed("k1") != kn_run2_seed("k1"))
  # tables keep full precision and refuse a second write
  f <- file.path(run, "checks", sprintf("t02_table_%d.tsv", Sys.getpid())); x <- data.frame(a = c(pi, NA, 10^seq(-40, 12, length.out = 998) / 3), b = c("x", NA, rep("1.1.2", 998)), stringsAsFactors = FALSE)
  ua_acc_write_tsv(x, f); y <- ua_acc_read_tsv(f); rel <- max(abs(y$a[-2L] / x$a[-2L] - 1))
  # R reads decimal text to within a unit or two in the last place where long double is double (Apple silicon); exact values are kept in .rds records
  add("table_round_trip", format(rel, digits = 3), rel <= 1e-15 && is.na(y$a[2L]) && identical(x$b, y$b))
  add("no_second_write", class(tryCatch(ua_acc_write_tsv(x, f), error = identity))[1L], inherits(tryCatch(ua_acc_write_tsv(x, f), error = identity), "ua_acc_error"))
  print(res, right = FALSE, row.names = FALSE)
  ua_acc_write_tsv(res, file.path(run, "checks", "T02_guards.tsv"), overwrite = TRUE)
  if (!all(res$pass)) ua_acc_stop(paste("T02 fails:", paste(res$test[!res$pass], collapse = ", ")))
  cat("T02 passed:", nrow(res), "checks\n")
})
