# test_ua_s1_hpc_Ver2.R -- (second version, by the main session, 2026-12-25: of the 168 coupled pilot data sets none has a map of K that holds every starting karyotype, so version 1 could not run on the coupled set) line UA, step 1.2s part A: the three equalities of design/D_UA_STAGE1_r4.md 8.2 at full engine size, on one own and one coupled pilot data set (development data only, through
# the guard). A new file, run by hpc/ua_s1_test_job_Ver3.sh. It writes nothing and prints no score and no value: PASS or FAIL, the data set ids and counts only.
#   Rscript R/tests/test_ua_s1_hpc_Ver2.R --tables DIR --set pilot_own_pool3|pilot_cpl_old15          DIR: the built tables of the label (tasks_ua_s1_units.tsv and its manifest)
# The data sets, in the order of SHA-256 of `UA|test|<dataset_id>`: for equalities 1 and 2 the first of the pilot set with a stored map of K on which a starting karyotype lies; for equality 3 the first
# of the pilot set whose map of K holds every starting karyotype, and if there is none, the first such data set of the same main set on the same (pilot) bases. If there is none either, equality 3 is
# reported as not testable on this set (it is no failure of the code: the member never meets such a start there).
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
i2 <- match("--set", args)
if (is.na(i) || i == length(args) || is.na(i2) || i2 == length(args) || !(args[[i2 + 1L]] %in% c("pilot_own_pool3", "pilot_cpl_old15"))) stop("usage: test_ua_s1_hpc_Ver2.R --tables DIR --set pilot_own_pool3|pilot_cpl_old15", call. = FALSE)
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
set <- args[[i2 + 1L]]
by_hash <- function(d) d[order(kus_hash(KUS$test_key, d$dataset_id), method = "radix"), , drop = FALSE]
share_of <- function(r) {                          # share of the start on K's map; NA without a map
  K <- kl2g_read_sources(r, "K", KN_STUDY)$K$rec
  parent <- kl2g_parent(kl2g_read_counts(r$data_root, KN_STUDY, r$generator, r$dataset_id)$counts)
  if (is.null(K$map) || !length(parent)) NA_real_ else kl2g_share_on(parent, K$map$k)
}
first_where <- function(d, ok) { for (j in seq_len(nrow(d))) { r <- as.list(d[j, ]); if (isTRUE(ok(share_of(r)))) return(r) }; NULL }
load_row <- function(row) {
  src <- kl2g_read_sources(row, c("K", "T", "N"), KN_STUDY); ds <- kl2g_read_counts(row$data_root, KN_STUDY, row$generator, row$dataset_id)
  keys <- kn_run2_fc_seed_keys(row$dataset_id)
  check(paste(set, ": the stored records are of this data set, rate, seeds, engine setting and build"), {
    all(vapply(src, function(z) identical(z$data_sha, ds$sha), NA)) && all(vapply(lapply(src, `[[`, "rec"), function(x) isTRUE(kus_check_source_engine(x, row$dataset_id, row$beta_own, build, set)), NA))
  })
  list(row = row, K = src$K$rec, T = src$T$rec, N = src$N$rec, ds = ds, parent = kl2g_parent(ds$counts), keys = keys, seeds = kn_run2_seed(keys))
}
run <- function(z, member, level = NULL) kus_run_member(member, z$parent, z$K, N = if (member == "Kedge") NULL else z$N, counts = if (member == "Kedge") z$ds$counts else NULL, beta_own = z$row$beta_own,
                                                        horizons = KR2$horizons, seeds = z$seeds, seed_keys = z$keys, label = paste(set, member), level = level)
full <- function(x) !is.null(x$engine) && identical(x$engine$test_override, FALSE)

pil <- units[units$pilot_set == set, , drop = FALSE]
row1 <- first_where(by_hash(pil), function(s) is.finite(s) && s > 0)
if (is.null(row1)) check(paste(set, ": a pilot data set with a starting karyotype on K's map exists"), FALSE) else {
  z <- load_row(row1); cat(sprintf("## %s, equalities 1 and 2: %s\n", set, row1$dataset_id))
  f0 <- kus_f0(z$N$map)
  a <- run(z, "Ng0", f0)
  check(paste(set, ": g0 set to f0: Ng0 is the stored N, bit for bit, at full engine size"), full(a) && same(a, z$N))
  b <- run(z, "Nmapg0", f0)
  Nm <- kl2g_run_member("Nmap", z$parent, z$K, z$T, z$N, row1$beta_own, KR2$horizons, z$seeds, z$keys, label = paste(set, "Nmap"))
  check(paste(set, ": g0 set to f0: Nmapg0 is the gap experiment's Nmap, bit for bit"), full(b) && full(Nm) && identical(b$map, Nm$map) && same(b, Nm))
  r <- kl2g_run_remake(z$parent, z$N, KR2$horizons, z$seeds, z$keys)
  check(paste(set, ": the remake of N is the stored N, bit for bit"), full(r) && all(unlist(r$extra$remake)) && length(r$extra$remake) == 4L)
}
row3 <- first_where(by_hash(pil), function(s) is.finite(s) && s == 1); from <- "pilot data set"
if (is.null(row3)) {
  more <- units[units$main_set %in% unique(pil$main_set) & units$base_seed %in% unique(pil$base_seed) & !(units$dataset_id %in% pil$dataset_id), , drop = FALSE]
  cat(sprintf("## %s: no pilot data set of %d has every starting karyotype on K's map; looking at %d further ones on the same bases\n", set, nrow(pil), nrow(more)))
  row3 <- first_where(by_hash(more), function(s) is.finite(s) && s == 1); from <- "further data set on a pilot base"
}
if (is.null(row3)) cat(sprintf("NOT TESTABLE %s : equality 3, no data set with the whole start on K's map\n", set)) else {
  z <- load_row(row3); cat(sprintf("## %s, equality 3 (%s): %s\n", set, from, row3$dataset_id))
  e <- run(z, "Kedge")
  check(paste(set, ": K's map holds the whole start: Kedge is the stored K, bit for bit"), full(e) && identical(e$map, z$K$map) && same(e, z$K))
}
cat(sprintf("test_ua_s1_hpc_Ver2: %d passed, %d failed\n", N_PASS, N_FAIL))
quit(status = if (N_FAIL) 1L else 0L)
