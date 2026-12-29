# test_l2d_gap_hpc_Ver2.R -- Ver2 of R/tests/test_l2d_gap_hpc.R (which stays): the tests that need the engine (alfakR of lib_alfak_dev_f93b2d2) and the stored records, split so that each part is one job.
# Changed against the first version: the builder and check-inputs are not run again (they passed in job 25934085 with unchanged code: the tables are given); one data set per job; the rows are chosen by
# R/tests/kn_l2d_gap_test_lib.R; the made-up case of the all-extinct forecast is one that does die out.
#   Rscript R/tests/test_l2d_gap_hpc_Ver2.R pick    --checks FILE [--done ID]                         prints three data sets for `dataset` (reads no record)
#   Rscript R/tests/test_l2d_gap_hpc_Ver2.R dataset --tables DIR --id ID                              test 1 at full engine size on one real data set (identity only; writes nothing)
#   Rscript R/tests/test_l2d_gap_hpc_Ver2.R rest    --tables DIR --checks FILE --work DIR             small engine tests, task and units scripts, state, pilot-check, scorer refusal
# Results of real data sets are compared for identity only: no score of them is printed. Exit 0 = every test passed.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_e2_lib.R", "kn_e2_forecast.R", "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R", "tests/kn_l2d_gap_test_lib.R")) source(file.path(KN_STUDY, "R", f))
args <- commandArgs(trailingOnly = TRUE)
mode <- if (length(args)) args[[1L]] else ""
if (!(mode %in% c("pick", "dataset", "rest"))) stop("usage: test_l2d_gap_hpc_Ver2.R pick|dataset|rest ...", call. = FALSE)
opt <- function(k, default = NULL) { i <- match(k, args); if (is.na(i)) { if (!is.null(default)) return(default); stop("missing option ", k, call. = FALSE) }; if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
if (mode != "pick") suppressPackageStartupMessages(loadNamespace("alfakR"))
kl2g_guard(KN_STUDY)
invisible(kn_split_guard_start())
N_FAIL <- 0L; N_PASS <- 0L
check <- function(name, expr) {
  r <- tryCatch(isTRUE(expr), error = function(e) conditionMessage(e))
  if (isTRUE(r)) { N_PASS <<- N_PASS + 1L; cat("PASS ", name, "\n", sep = "") } else { N_FAIL <<- N_FAIL + 1L; cat("FAIL ", name, if (is.character(r)) paste0(": ", r), "\n", sep = "") }
}
rscript <- function(script, args) {
  o <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(KN_STUDY, "R", script)), shQuote(args)), stdout = TRUE, stderr = TRUE))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), text = paste(o, collapse = "\n"))
}
same_fc <- function(x, y) identical(x$replicates, y$replicates) && identical(x$q, y$q) && identical(x$x0, y$x0) && identical(x$status, y$status)
same_map <- function(x, y) identical(as.character(x$k), as.character(y$k)) && identical(as.numeric(x$mean), as.numeric(y$mean))

finish <- function() { cat(sprintf("test_l2d_gap_hpc_Ver2 %s: %d passed, %d failed\n", mode, N_PASS, N_FAIL)); quit(status = if (N_FAIL) 1L else 0L) }
read_checks <- function() {
  x <- kl2g_read_table(kl2g_abs(opt("--checks"), KN_STUDY))
  x$n_parent_off_k <- as.integer(x$n_parent_off_k); x$n_parent <- as.integer(x$n_parent)
  x$hash <- kl2g_hash(x$dataset_id)
  x[order(x$hash, method = "radix"), ]
}

if (mode == "pick") {
  ci <- read_checks()
  p <- kl2g_pick_datasets(ci, done = opt("--done", ""))
  for (n in names(p)) { z <- ci[ci$dataset_id == p[[n]], ]; cat(sprintf("PICK %s %s %s n_t_map %s n_k_map %s n_parent %d off_k %d\n", n, p[[n]], z$main_set, z$n_t_map, z$n_k_map, z$n_parent, z$n_parent_off_k)) }
  quit(status = 0L)
}
cat("## the engine\n")
cat(sprintf("alfakR: %s; build %s; node %s\n", find.package("alfakR"), kn_e2_build_id("alfakR"), Sys.info()[["nodename"]]))
check("the engine is the pinned one", identical(normalizePath(find.package("alfakR")), normalizePath(file.path(KN_STUDY, "lib_alfak_dev_f93b2d2", "alfakR"))))

tabs_rel <- sub("/+$", "", opt("--tables")); tabs <- kl2g_abs(tabs_rel, KN_STUDY)
units <- kl2g_read_table(file.path(tabs, "tasks_l2d_gap_units.tsv"))
if (mode == "dataset") {
  cat("## test 1 at full engine size on one real data set (identity only)\n")
  d <- opt("--id")
  t0 <- proc.time()[["elapsed"]]
  row <- kl2g_one_row(units, d)
  src <- kl2g_read_sources(row, c("K", "T", "N"), KN_STUDY)
  parent_d <- kl2g_parent(kl2g_read_counts(row$data_root, KN_STUDY, row$generator, d)$counts)
  keys_d <- kn_run2_fc_seed_keys(d); seeds_d <- kn_run2_seed(keys_d)
  K <- src$K$rec; T <- src$T$rec; N <- src$N$rec
  cat(sprintf("%s (%s): K map %d rows, T map %d, parent %d karyotypes; K beta identical to T %s, to N %s; nodes of the stored records %s\n", d, row$main_set, nrow(K$map), nrow(T$map), length(parent_d),
              identical(K$beta_forecast, T$beta_forecast), identical(K$beta_forecast, N$beta_forecast), paste(c(src$K$node, src$T$node, src$N$node), collapse = ", ")))
  Kt <- K; Kt$map <- T$map; Kt$x0 <- T$x0
  go <- function(m, k) if (m == "Kfill") kl2g_run_member(m, parent_d, k, beta_own = row$beta_own, horizons = KR2$horizons, seeds = seeds_d, seed_keys = keys_d, label = d) else
    kl2g_run_member(m, parent_d, k, T, N, row$beta_own, KR2$horizons, seeds_d, keys_d, label = d)
  r <- go("Tstart", Kt); check(paste(d, "Tstart = T bit for bit"), same_fc(r, T) && same_map(r$map, T$map))
  r <- go("Tmap", Kt); check(paste(d, "Tmap = T bit for bit"), same_fc(r, T) && same_map(r$map, T$map))
  r <- go("Nmap", Kt); check(paste(d, "Nmap = N bit for bit"), same_fc(r, N) && same_map(r$map, N$map))
  r <- go("Kfill", Kt); check(paste(d, "Kfill = T's run when K's map is T's map"), same_fc(r, T) && same_map(r$map, T$map))
  r <- go("Kfill", K)
  off <- setdiff(names(parent_d), K$map$k)
  if (!length(off)) check(paste(d, "Kfill = the stored K bit for bit (every parent karyotype on K's map)"), same_fc(r, K) && same_map(r$map, K$map)) else {
    n <- nrow(K$map)
    check(paste(d, sprintf("Kfill with %d parent karyotypes off K's map: K's map whole, then those at the fill value, whole parent in the start", length(off))),
          same_map(r$map[seq_len(n), ], K$map) && identical(r$map$k[-seq_len(n)], sort(off, method = "radix")) && all(r$map$mean[-seq_len(n)] == r$extra$fill) && identical(r$start_share, 1) &&
          max(abs(r$x0[names(parent_d)] - parent_d / sum(parent_d))) < 1e-12 && identical(names(r$status), as.character(KR2$horizons)) && all(r$status == "ok"))
  }
  cat(sprintf("%s done in %.0f s\n", d, proc.time()[["elapsed"]] - t0))
  finish()
}
work_rel <- sub("/+$", "", opt("--work"))
if (!grepl("^results_hpc/l2d/l2d_gap_[0-9]{8}/test/[A-Za-z0-9_.-]+$", work_rel)) stop("--work must be results_hpc/l2d/l2d_gap_<date>/test/<name>", call. = FALSE)
work <- file.path(KN_STUDY, work_rel)
if (dir.exists(work)) stop("the work folder exists already: ", work_rel, call. = FALSE)
dir.create(work, recursive = TRUE)
ci <- read_checks()
cat("## small engine on made-up karyotypes\n")
Sys.setenv(KN_E2_TEST_ENGINE_POP = "2000")
kt <- function(chr = NULL, cn = 2L) { v <- rep(2L, 22L); if (!is.null(chr)) v[chr] <- cn; paste(v, collapse = ".") }
k1 <- kt(); k2 <- kt(1L, 3L); k3 <- kt(2L, 1L); k4 <- kt(3L, 3L)
parent <- stats::setNames(c(60, 30, 10), c(k1, k2, k4))
ds <- "gaptest_small"; keys <- kn_run2_fc_seed_keys(ds); seeds <- kn_run2_seed(keys); beta <- 5e-5
mapf <- function(k, mean) data.frame(k = k, mean = mean, stringsAsFactors = FALSE)
rec_of <- function(map, p = parent) c(kn_e2_engine(map, p, beta, KR2$horizons, seeds, keys), list(beta_fit = beta, beta_forecast = beta, fit_ids = "none", seeds = seeds))
T <- rec_of(mapf(c(k1, k2, k3, k4), c(0.30, 0.35, 0.25, 0.40)))
N <- rec_of(mapf(c(k1, k2, k3, k4), rep(0.32, 4)))
run <- function(member, K, p = parent, t = T, n = N) if (member == "Kfill") kl2g_run_member(member, p, K, beta_own = beta, horizons = KR2$horizons, seeds = seeds, seed_keys = keys, label = ds) else
  kl2g_run_member(member, p, K, t, n, beta, KR2$horizons, seeds, keys, label = ds)
Kall <- rec_of(T$map)
check("small: Tstart = T", same_fc(run("Tstart", Kall), T))
check("small: Tmap = T", same_fc(run("Tmap", Kall), T))
check("small: Nmap = N", same_fc(run("Nmap", Kall), N))
check("small: Kfill = K (every parent karyotype on K's map)", same_fc(run("Kfill", Kall), Kall))
recorded <- function(r) identical(names(r$status), as.character(KR2$horizons)) && all(!is.na(r$status) & nzchar(r$status))
borders <- list(one_karyotype = rec_of(mapf(k1, 0.3)), parent_only_no_neighbour = rec_of(mapf(c(k1, k2, k4), c(0.3, 0.3, 0.3))), equal_values = rec_of(mapf(c(k1, k3), c(0.3, 0.3))),
                no_start_cell = rec_of(mapf(k3, 0.3)))
for (n in names(borders)) for (m in KL2G$members) {
  r <- tryCatch(run(m, borders[[n]]), error = function(e) e)
  check(sprintf("small %s, %s: a recorded result (%s)", n, m, if (inherits(r, "error")) conditionMessage(r) else paste(unique(r$status), collapse = "; ")), !inherits(r, "error") && recorded(r))
}
flat <- tryCatch(run("Kfill", rec_of(mapf(c(k1, k2, k4), rep(-1e3, 3)))), error = function(e) e)
check("small, every fitness negative: the engine lets no cell divide or die, so the forecast is the start", !inherits(flat, "error") && all(flat$status == "ok") && max(abs(flat$q[["70"]][names(parent)] - parent / sum(parent))) < 1e-2)
# a case that does die out: one karyotype, every cell divides at every step (fitness 1000) and every chromosome copy missegregates (beta 1), so no daughter is on the map
p1 <- stats::setNames(100, k1); dmap <- mapf(k1, 1000)
Kdead <- list(map = dmap, x0 = stats::setNames(1, k1), beta_fit = 1, beta_forecast = 1, fit_ids = "none", seeds = seeds, status = stats::setNames(rep("ok", 3), as.character(KR2$horizons)))
dead <- function(horizons) kl2g_run_member("Kfill", p1, Kdead, beta_own = 1, horizons = horizons, seeds = seeds, seed_keys = keys, label = "gaptest_dead")
direct <- tryCatch({ kn_e2_engine(dmap, p1, 1, KR2$horizons, seeds, keys); "" }, error = function(e) conditionMessage(e))
r <- dead(KR2$horizons)
check(sprintf("small all extinct, the run's days: recorded with the engine's own text (%s)", paste(unique(r$status), collapse = "; ")),
      nzchar(direct) && identical(names(r$status), as.character(KR2$horizons)) && all(r$status == paste("engine error caught and recorded:", direct)) && is.null(r$q))
r <- dead(0.1)
check(sprintf("small all extinct at a recorded step: %s", paste(r$status, collapse = "; ")),
      identical(unname(r$status), "no positive population at 0.1 (every replicate extinct)") && is.null(r$q[["0.1"]]) && length(r$replicates) == length(seeds) && all(vapply(r$replicates, function(z) is.null(z[["0.1"]]), TRUE)))
Sys.unsetenv("KN_E2_TEST_ENGINE_POP")

cat("## the task script: trap, rerun, remake, a data set with parent cells off K's map\n")
root_rel <- file.path(work_rel, basename(dirname(dirname(work_rel)))); root <- file.path(KN_STUDY, root_rel)
Sys.setenv(KN_L2D_GAP_OUT = root)
A <- ci$dataset_id[ci$main_set == "own_pool3" & ci$n_parent_off_k %in% 0L][1L]     # as the first version: the first own data set in hash order with every parent karyotype on K's map
off <- ci[ci$n_parent_off_k > 0 & ci$n_parent_off_k < ci$n_parent, ]
B <- if (nrow(off)) off$dataset_id[1L] else NA_character_
check("the data sets of the script tests exist", !is.na(A) && !is.na(B))
row_of <- function(d, member, trap = FALSE) {
  z <- kl2g_read_table(file.path(tabs, sprintf("tasks_l2d_gap_fc_%s.tsv", "Kfill")))
  z <- as.data.frame(kl2g_one_row(z, d), stringsAsFactors = FALSE)
  z$member <- member; z$row_id <- kl2g_row_id(d, member)
  if (trap) { z$t_root <- file.path(work_rel, "trap"); z$n_root <- file.path(work_rel, "trap") }
  z
}
tt <- rbind(row_of(A, "Kfill", TRUE), row_of(A, "Tstart", TRUE), row_of(A, "Kre"), row_of(A, "Nre"))
if (!is.na(B)) tt <- rbind(tt, row_of(B, "Tstart"), row_of(B, "Tmap"), row_of(B, "Nmap"), row_of(B, "Kfill"))
tt$task <- seq_len(nrow(tt))
tf_rel <- file.path(work_rel, "tasks_test.tsv"); kn_run2_write_tsv(tt, file.path(KN_STUDY, tf_rel))
rec_file <- function(k) kn_run2_out_file(root, list(kind = "forecast", method = tt$member[k], rate_id = tt$rate_id[k], row_id = tt$row_id[k]))
x <- rscript("kn_l2d_gap_task.R", c(tf_rel, "1")); cat(x$text, "\n")
check("Kfill runs with T and N planted as missing (it opens neither)", x$status == 0L && file.exists(rec_file(1L)))
r <- readRDS(rec_file(1L))
check("its record: truth_read FALSE, T and N not opened, K opened", isFALSE(r$truth_read) && identical(r$sources$opened, c(TRUE, FALSE, FALSE)) && isFALSE(r$engine$test_override))
sha <- kn_run2_sha256(rec_file(1L))
x <- rscript("kn_l2d_gap_task.R", c(tf_rel, "1"))
check("a rerun says EXISTS and does not overwrite", x$status == 0L && grepl("EXISTS", x$text) && identical(kn_run2_sha256(rec_file(1L)), sha))
x <- rscript("kn_l2d_gap_task.R", c(tf_rel, "2"))
check("Tstart fails on the same trap (exit 3) and leaves no record", x$status == 3L && !file.exists(rec_file(2L)))
for (k in 3:4) {
  x <- rscript("kn_l2d_gap_task.R", c(tf_rel, as.character(k))); cat(x$text, "\n")
  r <- if (file.exists(rec_file(k))) readRDS(rec_file(k)) else NULL
  check(sprintf("remake %s through the task script: replicates, q, x0, status identical to the stored record", tt$member[k]), x$status == 0L && all(unlist(r$extra$remake)) && length(r$extra$remake) == 4L)
}
if (!is.na(B)) for (k in 5:8) {
  x <- rscript("kn_l2d_gap_task.R", c(tf_rel, as.character(k))); cat(x$text, "\n")
  r <- if (file.exists(rec_file(k))) readRDS(rec_file(k)) else NULL
  check(sprintf("real data set with parent cells off K's map: %s completes with all horizons recorded", tt$member[k]), x$status == 0L && !is.null(r) && identical(names(r$status), as.character(KR2$horizons)))
  if (!is.null(r)) cat(sprintf("  parent off K %d of %d (share %.4g); K karyotypes not in T %s; fill %.6g; start_share %.6g; status %s; %.0f s\n", r$extra$n_parent_off_k, r$extra$n_parent, r$extra$share_parent_off_k,
                              r$extra$n_k_not_in_t, r$extra$fill, r$start_share, paste(unique(r$status), collapse = "; "), r$seconds))
}

cat("## the units script (identity only: Kfill of this data set equals K)\n")
ut <- as.data.frame(kl2g_one_row(units, A), stringsAsFactors = FALSE); ut$task <- 1L
uf_rel <- file.path(work_rel, "tasks_test_units.tsv"); kn_run2_write_tsv(ut, file.path(KN_STUDY, uf_rel))
Sys.setenv(KN_L2D_GAP_TAG = "u1")
x <- rscript("kn_l2d_gap_units.R", c(uf_rel, "1")); cat(x$text, "\n")
uo <- file.path(root, "units_u1", ut$rate_id, paste0(ut$row_id, ".rds"))
check("the units script ran", x$status == 0L && file.exists(uo))
if (file.exists(uo)) {
  u <- readRDS(uo)
  part <- function(m) { z <- u$members[u$members$member == m, setdiff(names(u$members), c("member", "start_share")), drop = FALSE]; rownames(z) <- NULL; z }
  check("K, T, N measured again equal the stored unit record (1e-12)", all(u$max_diff_stored <= 1e-12))
  check("Kfill measured through the new-member path equals K in every column", isTRUE(all.equal(part("Kfill"), part("K"), tolerance = 1e-12)))
  check("state: K, T, N, Kfill completed; the others missing", identical(u$state$member[u$state$completed], c("K", "T", "N", "Kfill")) && all(u$members$status[u$members$member %in% c("Tstart", "Tmap", "Nmap")] == "missing"))
  check("every member has one row per horizon", all(table(u$members$member) == 3L))
}

cat("## state, pilot-check and the scorer's refusal on this test root\n")
x <- rscript("kn_l2d_gap_tables.R", c("state", "--tables", tabs_rel, "--root", root_rel)); cat(x$text, "\n")
check("state runs", x$status == 0L)
x <- rscript("kn_l2d_gap_tables.R", c("pilot-check", "--tables", tabs_rel, "--root", root_rel, "--out", file.path(work_rel, "pilot_check.tsv"))); cat(x$text, "\n")
check("pilot-check runs", x$status == 0L)
x <- rscript("kn_l2d_gap_score.R", c("--root", root_rel, "--tag", "u1", "--tables", tabs_rel)); cat(x$text, "\n")
check("the scorer refuses on an incomplete label and writes nothing", x$status != 0L && grepl("unit record missing", x$text) && !length(list.files(root, pattern = "^score_")))

finish()
