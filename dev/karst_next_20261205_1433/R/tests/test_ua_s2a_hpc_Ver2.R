# test_ua_s2a_hpc.R -- the checks of line UA, step 2A.2 part A, at full engine size on one own and one coupled pilot data set: checks (a) to (d) of the fit bundle, K0 on the ABM again bit for
# bit, DET for K0, and V1 in full. A new file. No score is made or printed. Run by hpc/ua_s2a_test_job_Ver2.sh on a compute node.
# Ver2 (finding S2 of log/UA_2A.3_audit_A.md): the test job runs under a label of its own, ua_s2a_<another date than the run's>: its K0 rows have other columns than the run's, so a run
# under the same label would stop on the records of the test. V1 is therefore run once more under the run's label (hpc/ua_s2a_submit_Ver2.sh job v1).
#
#   Rscript R/tests/test_ua_s2a_hpc_Ver2.R --lib own|cpl TABLE      prints "KARST_LIB <dir>": the library whose build is the one of the data set's stored fit record
#   Rscript R/tests/test_ua_s2a_hpc_Ver2.R --check own|cpl TABLE    R_LIBS = lib_alfak_dev_f93b2d2 and that library
#   Rscript R/tests/test_ua_s2a_hpc_Ver2.R --v1                     V1 on the toy maps (R_LIBS: lib_alfak_dev_f93b2d2 and a karst library)
#   TABLE: a task table with rows of kind "bundle" (the columns of R/kn_ua_fit.R). The data set of a group is the first by SHA-256 of "UA|test|<dataset_id>".
#   Environment: KN_UA_S2A_OUT = <study>/results_hpc/ua/ua_s2a_<date>; KN_UA_KARST_LIBS (for --lib): library folders, ':'-separated.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_ua_s1_io.R", "kn_ua_s2a_lib.R")) source(file.path(KN_STUDY, "R", f))
kua2_source(KN_STUDY, c("fit", "fc"))
for (f in c("kn_ua_f1c.R", "kn_ua_det.R", "kn_ua_fit.R", "kn_ua_propagate_Ver2.R", "kn_ua_det_checks_Ver2.R")) source(file.path(KN_STUDY, "R", f))
if (nzchar(Sys.getenv("KN_E2_TEST_ENGINE_POP"))) stop("KN_E2_TEST_ENGINE_POP is set: this test runs at full engine size", call. = FALSE)

args <- commandArgs(trailingOnly = TRUE)
mode <- if (length(args)) args[[1L]] else ""
usage <- "usage: test_ua_s2a_hpc_Ver2.R --lib own|cpl TABLE | --check own|cpl TABLE | --v1"
if (!(identical(args, "--v1") || (length(args) == 3L && mode %in% c("--lib", "--check") && args[[2L]] %in% c("own", "cpl")))) stop(usage, call. = FALSE)
if (mode != "--lib") for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
root <- kua2_out_root(KN_STUDY, Sys.getenv("KN_UA_S2A_OUT", ""))
kua2_guard_on(KN_STUDY)

pick <- function(table_file, group) {
  table_file <- kl2g_abs(table_file, KN_STUDY)
  kua2_need(c(`task table` = table_file))
  tab <- kl2g_read_table(table_file)
  z <- tab[tab$kind == "bundle" & (tab$ua_group == "stageC_old") == (group == "cpl"), , drop = FALSE]
  if (!nrow(z)) kua2_defect(paste("the table has no bundle row of group", group))
  h <- vapply(z$dataset_id, function(d) digest::digest(enc2utf8(paste0(KUA2$test_key, d)), algo = "sha256", serialize = FALSE), "")
  as.list(z[order(h, method = "radix")[1L], , drop = FALSE])
}

if (mode == "--v1") {
  ok <- kua2_v1_task(KN_STUDY, root)
  cat("V1 full:", if (isTRUE(ok)) "PASS" else "FAIL", "\n")
  quit(status = if (isTRUE(ok)) 0L else 1L)
}

row <- pick(args[[3L]], args[[2L]])
if (mode == "--lib") {
  FR <- kua2_read_fit(KN_STUDY, row$fit_root, row$rate_id, row$fit_id, row$dataset_id, row$fit_sha)
  want <- FR$rec$extra$build$build_id
  libs <- strsplit(Sys.getenv("KN_UA_KARST_LIBS", ""), ":", fixed = TRUE)[[1L]]
  image <- find.package("karst", quiet = TRUE)
  libs <- unique(c(libs[nzchar(libs)], if (length(image)) dirname(image)))
  have <- vapply(libs, kua2_build_id_at, "", pkg = "karst")
  hit <- libs[!is.na(have) & have == want]
  if (!length(hit)) kua2_defect(paste0("no library on KN_UA_KARST_LIBS or in the image has the build of the stored fit record of ", row$dataset_id, ": ", paste(libs, collapse = ", ")))
  cat("KARST_LIB", hit[[1L]], "\n")
  quit(status = 0L)
}

group <- args[[2L]]
fail <- character(0)
note <- function(name, ok) { cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, "\n", sep = ""); if (!isTRUE(ok)) fail <<- c(fail, name) }
cat("data set of group", group, ":", row$dataset_id, "\n")
t0 <- proc.time()[["elapsed"]]
kua2_fit_task(KN_STUDY, root, args[[3L]], as.integer(row$task))
b <- kua2_read_done(kua2_bundle_file(root, row$rate_id, row$dataset_id))$rec
if (is.null(b$nodes)) stop("the picked data set's K0 record has no map: the checks cannot be made on it: ", b$outcome, call. = FALSE)
for (i in seq_len(nrow(b$checks))) note(paste0(b$checks$check[i], " [", b$checks$value[i], "]"), b$checks$pass[i])
for (chk in c("a_map_bit_for_bit", "b_closed_formula", "c_library_build", "d_engine_build")) note(paste(chk, "was made"), chk %in% b$checks$check && b$checks$pass[b$checks$check == chk] %in% TRUE)
cat(sprintf("bundle: %d nodes, %d on R_d, %d floor hits, %.1f s\n", nrow(b$nodes), sum(b$nodes$on_rd), sum(b$nodes$floor_hit), proc.time()[["elapsed"]] - t0))

fcols <- row[setdiff(names(row), c("task", "row_id", "kind"))]
rows <- lapply(seq_along(c("abm5", "det")), function(i) {
  e <- c("abm5", "det")[i]
  c(list(task = i, row_id = kua2_fc_row_id(row$dataset_id, "K0", e), kind = "forecast", ua_arm = "K0", ua_engine = e), fcols)
})
tf <- file.path(root, "tables", sprintf("ua_s2a_test_%s.tsv", group))
kua2_assert_out(tf, root)
dir.create(dirname(tf), recursive = TRUE, showWarnings = FALSE)
kn_run2_write_tsv(do.call(rbind, lapply(rows, function(r) as.data.frame(r, stringsAsFactors = FALSE))), tf)
for (i in 1:2) kua2_fc_task(KN_STUDY, root, tf, i)
r <- kua2_read_done(kua2_fc_file(root, "K0", "abm5", row$rate_id, row$dataset_id))$rec
K <- kl2g_read_record(row$k_root, KN_STUDY, "karst", row$rate_id, row$k_id, row$dataset_id, row$k_sha)$rec
note("K0 on the ABM at full size: replicates bit for bit", !is.null(K$replicates) && identical(r$replicates, K$replicates))
note("K0 on the ABM at full size: x0, q, status bit for bit", identical(r$x0, K$x0) && identical(r$q, K$q) && identical(r$status, K$status))
note("K0 record was made with the full engine", isFALSE(r$engine$test_override))
d <- kua2_read_done(kua2_fc_file(root, "K0", "det", row$rate_id, row$dataset_id))$rec
note("DET for K0 ran on every day", all(d$status == "ok"))
cat(sprintf("ABM %.1f s, DET %.1f s (%d kernel entries, %d nodes), peak memory %.0f MB\n", r$seconds, d$seconds, d$extra$kernel_entries, nrow(d$map), max(r$peak_memory, d$peak_memory)))
cat(sprintf("%s: %d check(s) failed\n", group, length(fail)))
quit(status = if (length(fail)) 1L else 0L)
