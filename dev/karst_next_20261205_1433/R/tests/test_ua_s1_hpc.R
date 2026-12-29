# test_ua_s1_hpc.R -- line UA, step 1.2s part A: the three equalities of design/D_UA_STAGE1_r4.md 8.2 at full engine size, on one own and one coupled pilot data set (development data only, through
# the guard). A new file, run by hpc/ua_s1_test_job.sh. It writes nothing and prints no score and no value: PASS or FAIL, the data set ids and counts only.
#   Rscript R/tests/test_ua_s1_hpc.R --tables DIR          DIR: the built tables of the label (tasks_ua_s1_units.tsv and its manifest)
# The data sets: of each of pilot_own_pool3 and pilot_cpl_old15, the first by SHA-256 of `UA|test|<dataset_id>` whose map of K holds every starting karyotype.
# The equalities: (1) g0 set to f0: Ng0 is the stored N and Nmapg0 is the gap experiment's Nmap; (2) the remake of N is the stored N; (3) Kedge is the stored K. All bit for bit.
# Exit 0 = every test passed.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_ua_s1_lib.R", "kn_ua_s1_io.R")) source(file.path(KN_STUDY, "R", f))
deps <- unique(c(kus_deps("fc"), kus_deps("tables")))
kus_check_gap(KN_STUDY, deps, KUS$gap_list, KUS$gap_list_sha256)
for (f in setdiff(deps, c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_l1e_fc_lib.R"))) source(file.path(KN_STUDY, f))
suppressPackageStartupMessages(loadNamespace("alfakR"))
if (!identical(normalizePath(find.package("alfakR")), normalizePath(file.path(KN_STUDY, "lib_alfak_dev_f93b2d2", "alfakR"), mustWork = FALSE))) stop("the loaded alfakR is not the one of lib_alfak_dev_f93b2d2")
if (nzchar(Sys.getenv("KN_E2_TEST_ENGINE_POP"))) stop("KN_E2_TEST_ENGINE_POP is set: this test runs the full engine size")
args <- commandArgs(trailingOnly = TRUE)
i <- match("--tables", args)
if (is.na(i) || i == length(args)) stop("usage: test_ua_s1_hpc.R --tables DIR", call. = FALSE)
kl2g_guard(KN_STUDY)
invisible(kn_split_guard_start())                 # the split guard again, by name (idempotent): the last setup step
tables <- sub("/+$", "", kl2g_abs(args[[i + 1L]], KN_STUDY))

N_FAIL <- 0L; N_PASS <- 0L
check <- function(name, expr) {
  r <- tryCatch(isTRUE(expr), error = function(e) conditionMessage(e))
  if (isTRUE(r)) { N_PASS <<- N_PASS + 1L; cat("PASS ", name, "\n", sep = "") } else { N_FAIL <<- N_FAIL + 1L; cat("FAIL ", name, if (is.character(r)) paste0(": ", r), "\n", sep = "") }
}
same <- function(x, y) identical(x$x0, y$x0) && identical(x$start_share, y$start_share) && identical(x$replicates, y$replicates) && identical(x$q, y$q) && identical(x$status, y$status)

units <- kus_table_file(tables, "tasks_ua_s1_units.tsv")
build <- kn_e2_build_id("alfakR")
for (set in c("pilot_own_pool3", "pilot_cpl_old15")) {
  cand <- units[units$pilot_set == set, , drop = FALSE]
  cand <- cand[order(kus_hash(KUS$test_key, cand$dataset_id), method = "radix"), , drop = FALSE]
  row <- NULL
  for (j in seq_len(nrow(cand))) {
    r <- as.list(cand[j, ])
    K <- kl2g_read_sources(r, "K", KN_STUDY)$K$rec
    parent <- kl2g_parent(kl2g_read_counts(r$data_root, KN_STUDY, r$generator, r$dataset_id)$counts)
    if (!is.null(K$map) && length(parent) && kl2g_share_on(parent, K$map$k) == 1) { row <- r; break }
  }
  if (is.null(row)) { check(paste(set, ": a data set whose map of K holds every starting karyotype exists"), FALSE); next }
  cat(sprintf("## %s: %s\n", set, row$dataset_id))
  src <- kl2g_read_sources(row, c("K", "T", "N"), KN_STUDY)
  K <- src$K$rec; T <- src$T$rec; N <- src$N$rec
  ds <- kl2g_read_counts(row$data_root, KN_STUDY, row$generator, row$dataset_id)
  parent <- kl2g_parent(ds$counts)
  keys <- kn_run2_fc_seed_keys(row$dataset_id); seeds <- kn_run2_seed(keys)
  check(paste(set, ": the stored records are of this data set, rate, seeds, engine setting and build"), {
    all(vapply(src, function(z) identical(z$data_sha, ds$sha), NA)) && all(vapply(list(K, T, N), function(x) isTRUE(kus_check_source_engine(x, row$dataset_id, row$beta_own, build, set)), NA))
  })
  run <- function(member, level = NULL) kus_run_member(member, parent, K, N = if (member == "Kedge") NULL else N, counts = if (member == "Kedge") ds$counts else NULL, beta_own = row$beta_own,
                                                       horizons = KR2$horizons, seeds = seeds, seed_keys = keys, label = paste(set, member), level = level)
  full <- function(x) !is.null(x$engine) && identical(x$engine$test_override, FALSE)
  f0 <- kus_f0(N$map)
  a <- run("Ng0", f0)
  check(paste(set, ": g0 set to f0: Ng0 is the stored N, bit for bit, at full engine size"), full(a) && same(a, N))
  b <- run("Nmapg0", f0)
  Nm <- kl2g_run_member("Nmap", parent, K, T, N, row$beta_own, KR2$horizons, seeds, keys, label = paste(set, "Nmap"))
  check(paste(set, ": g0 set to f0: Nmapg0 is the gap experiment's Nmap, bit for bit"), full(b) && full(Nm) && identical(b$map, Nm$map) && same(b, Nm))
  r <- kl2g_run_remake(parent, N, KR2$horizons, seeds, keys)
  check(paste(set, ": the remake of N is the stored N, bit for bit"), full(r) && all(unlist(r$extra$remake)) && length(r$extra$remake) == 4L)
  e <- run("Kedge")
  check(paste(set, ": K's map holds the whole start: Kedge is the stored K, bit for bit"), full(e) && identical(e$map, K$map) && same(e, K))
}
cat(sprintf("test_ua_s1_hpc: %d passed, %d failed\n", N_PASS, N_FAIL))
quit(status = if (N_FAIL) 1L else 0L)
