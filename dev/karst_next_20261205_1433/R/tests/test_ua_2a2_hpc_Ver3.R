# test_ua_2a2_hpc_Ver3.R -- from R/tests/test_ua_2a2_hpc_Ver2.R (sha256 9955a34697e75773fb9ad71635220b1d74c4cec335e51b226c49d6b08e7d80b1), by step 2A.9f. Changed: it sources part B's _Ver2 library
# and tables file (the files in force); run by hpc/ua_2a2_test_job_Ver3.sh. Everything else is the original's; its header follows.
# test_ua_2a2_hpc_Ver2.R -- a copy of R/tests/test_ua_2a2_hpc.R (part A, sha256 0989360ff7564db0c2d7ede63e8fc54669d4b6f78abc8b4b6d3d72d61b06a18f) by step 2A.9 part B. Changed: default_record() takes the
# folder of the default-rate fit by the rule of the table step (kub22_fit_root of R/kn_ua_2a2_tables_Ver2.R: the K0 record's folder, else the folder of the coupled fits), and part B's library and tables
# file are sourced for it. The test job of this file (hpc/ua_2a2_test_job_Ver3.sh) runs only --lib cpl and --fit cpl. Everything else is the original's; its header follows.
#
# test_ua_2a2_hpc.R -- the checks of line UA, step 2A.9 part A, at full engine size on one own and one coupled pilot data set (brief UA_2A.9, part A): K0m and F1b-m made again on both engines bit
# for bit (spec 10.6 b), one shrunk forecast, one with draws, one bundle at the default rate. A new file. No score is made, read or printed. Run by hpc/ua_2a2_test_job.sh on a compute node.
#
#   Rscript R/tests/test_ua_2a2_hpc_Ver3.R --lib own|cpl      prints "FIT_LIB <dir>": the library whose build is the one of the data set's stored default-rate fit record
#   Rscript R/tests/test_ua_2a2_hpc_Ver3.R --fc own|cpl       the six forecasts.   R_LIBS = lib_alfak_dev_f93b2d2 and the propagator's karst library of 2A-1
#   Rscript R/tests/test_ua_2a2_hpc_Ver3.R --fit own|cpl      the default-rate bundle.  R_LIBS = lib_alfak_dev_f93b2d2 and FIT_LIB
#   Environment: KN_UA_S2A_IN = <study>/results_hpc/ua/ua_s2a_20261225 (read only), KN_UA_S2A2_OUT = <study>/results_hpc/ua/ua_s2a2_<date>, KN_UA_KARST_LIBS (for --lib): folders, ':'-separated.
#   The data set of a group is the first by SHA-256 of "UA|test|<dataset_id>" among the bundle rows of 2A-1 (own: pool3; cpl: stageC_old).

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_ua_s1_io.R", "kn_ua_s2a_lib.R", "kn_ua_2a2_lib.R")) source(file.path(KN_STUDY, "R", f))
kua22_source(KN_STUDY, "fc"); kua22_source(KN_STUDY, "fit")
# the rules that say where the stored records of both arms lie (step s0 of this line; not in the frozen list of 2A-1, so checked by its own sha256)
stopifnot(identical(digest::digest(file = file.path(KN_STUDY, "R", "kn_ua_lib_Ver2.R"), algo = "sha256"), "afca8908b17f31a6bae51fa7f6cf156ae6204f76b95d6827967574e214491b85"))
source(file.path(KN_STUDY, "R", "kn_ua_lib_Ver2.R"))
for (f in c("kn_ua_shrink.R", "kn_ua_2a2_propagate.R", "kn_ua_2a2_fit.R", "kn_ua_2a2_b_lib_Ver2.R", "kn_ua_2a2_tables_Ver2.R")) source(file.path(KN_STUDY, "R", f))
if (nzchar(Sys.getenv("KN_E2_TEST_ENGINE_POP"))) stop("KN_E2_TEST_ENGINE_POP is set: this test runs at full engine size", call. = FALSE)

args <- commandArgs(trailingOnly = TRUE)
if (!(length(args) == 2L && args[[1L]] %in% c("--lib", "--fc", "--fit") && args[[2L]] %in% c("own", "cpl"))) stop("usage: test_ua_2a2_hpc_Ver3.R --lib|--fc|--fit own|cpl", call. = FALSE)
mode <- args[[1L]]; group <- args[[2L]]
if (mode != "--lib") for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
out_root <- kua22_out_root(KN_STUDY, Sys.getenv("KN_UA_S2A2_OUT", ""))
in_root <- kua22_in_root(KN_STUDY, Sys.getenv("KN_UA_S2A_IN", ""))
kua22_guard_on(KN_STUDY)

# The bundle rows of the run of 2A-1 (all pilot data sets), read through the guard.
tables <- list.files(file.path(in_root, "tables"), pattern = "^tasks_ua_s2a_bundle_lib[0-9]+\\.tsv$", full.names = TRUE)
if (!length(tables)) kua2_missing("the read root holds no bundle table of 2A-1")
tab <- do.call(rbind, lapply(tables, kl2g_read_table))
tab <- tab[tab$ua_group == c(own = "pool3", cpl = "stageC_old")[[group]], , drop = FALSE]
if (!nrow(tab)) kua2_defect(paste("no bundle row of group", group))
h <- vapply(tab$dataset_id, function(d) digest::digest(enc2utf8(paste0(KUA2$test_key, d)), algo = "sha256", serialize = FALSE), "")
row <- as.list(tab[order(h, method = "radix")[1L], , drop = FALSE])
d <- row$dataset_id

# The default-rate K0 record of the data set: the rule of s0, first checked to give the true-rate record that the row names.
which_ <- if (group == "cpl") "cpl" else "own"
replacement <- grepl("__F-L2d-U0$", row$k_id)
place <- function(arm) list(root = kua_fc_root(which_, "K0", arm, replacement), id = kua_fc_id(d, kua_place("K0", arm, row$rate_id, replacement)))
true_place <- place("oracle")
if (!identical(true_place$root, row$k_root) || !identical(true_place$id, row$k_id)) kua2_defect(sprintf("the rule of s0 does not give the row's own K0 record (%s %s, the row: %s %s)", true_place$root, true_place$id, row$k_root, row$k_id))
def <- place("default")

default_record <- function() {
  K <- kl2g_read_record(def$root, KN_STUDY, "karst", row$rate_id, def$id, d)
  ids <- K$rec$fit_ids
  if (!is.data.frame(ids) || nrow(ids) != 1L) kua2_defect("the default-rate K0 record does not name one fit")
  fit_root <- kub22_fit_root(KN_STUDY, def$root, row$rate_id, as.character(ids$fit_id), as.character(ids$sha256))
  if (is.na(fit_root)) kua2_missing(paste("the fit of the default-rate K0 record is in neither folder:", as.character(ids$fit_id)))
  list(k_root = def$root, k_id = def$id, k_sha = K$sha, fit_root = fit_root, fit_id = as.character(ids$fit_id), fit_sha = as.character(ids$sha256))
}

if (mode == "--lib") {
  x <- default_record()
  want <- kua2_read_fit(KN_STUDY, x$fit_root, row$rate_id, x$fit_id, d, x$fit_sha)$rec$extra$build$build_id
  libs <- strsplit(Sys.getenv("KN_UA_KARST_LIBS", ""), ":", fixed = TRUE)[[1L]]
  image <- find.package("karst", quiet = TRUE)
  libs <- unique(c(libs[nzchar(libs)], if (length(image)) dirname(image)))
  have <- vapply(libs, kua2_build_id_at, "", pkg = "karst")
  hit <- libs[!is.na(have) & have == want]
  if (!length(hit)) kua2_defect(paste0("no library on KN_UA_KARST_LIBS or in the image has the build of the stored default-rate fit of ", d, ": ", paste(libs, collapse = ", ")))
  a <- names(formals(get("fit_sparse_joint", envir = loadNamespace("karst", lib.loc = hit[[1L]]))))
  if (!all(c("balance_level", "initial_state") %in% a)) kua2_defect(paste("the library has no argument balance_level or initial_state:", hit[[1L]]))
  cat("FIT_LIB", hit[[1L]], "\n")
  quit(status = 0L)
}

fail <- character(0)
note <- function(name, ok) { cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, "\n", sep = ""); if (!isTRUE(ok)) fail <<- c(fail, name) }
cat("data set of group", group, ":", d, "rate", row$rate_id, "\n")
write_table <- function(rows, name) {
  f <- file.path(out_root, "tables", name)
  kua2_assert_out(f, out_root)
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  kn_run2_write_tsv(do.call(rbind, lapply(rows, function(r) as.data.frame(r, stringsAsFactors = FALSE))), f)
  f
}

if (mode == "--fc") {
  B <- kua2_read_done(kua2_bundle_file(in_root, row$rate_id, d))
  base <- row[setdiff(names(row), c("task", "row_id", "kind", "fit_root", "fit_id", "fit_sha"))]
  plan <- list(c("K0m", "abm5"), c("K0m", "det"), c("F1b-m", "abm5"), c("F1b-m", "det"), c("F1b-m-z", "abm5"), c("F1b-m-zp", "det"))
  rows <- lapply(seq_along(plan), function(i) {
    arm <- plan[[i]][1L]; engine <- plan[[i]][2L]
    o_sha <- if (kua22_is_remake(arm, engine, "true")) kua2_read_done(kua2_fc_file(in_root, arm, engine, row$rate_id, d))$sha else NA_character_
    c(list(task = i, row_id = kua22_fc_row_id(d, arm, engine), kind = "forecast", ua_arm = arm, ua_engine = engine, ua_fit = "true"), base,
      list(bundle_sha = B$sha, draws_sha = as.character(B$rec$draws_sha256), o_sha = o_sha))
  })
  tf <- write_table(rows, sprintf("ua_s2a2_test_fc_%s.tsv", group))
  for (i in seq_along(plan)) {
    arm <- plan[[i]][1L]; engine <- plan[[i]][2L]
    ok <- tryCatch({ kua22_fc_task(KN_STUDY, in_root, out_root, tf, i); TRUE }, error = function(e) { cat("  error:", conditionMessage(e), "\n"); FALSE })
    note(paste(arm, engine, "ran"), ok)
    if (!ok) next
    r <- kua2_read_done(kua22_fc_file(out_root, arm, engine, row$rate_id, d))$rec
    note(paste(arm, engine, "has a forecast on every day"), all(r$status == "ok"))
    if (kua22_is_remake(arm, engine, "true")) note(paste(arm, engine, "made again bit for bit (10.6 b)"), length(r$extra$remake) > 0 && all(unlist(r$extra$remake)))
    if (engine != "det") note(paste(arm, engine, "was made with the full engine"), isFALSE(r$engine$test_override))
    if (arm == "F1b-m-zp") note("the draw record keeps the share at 0 or less and the effective rates", length(r$replicates) == 20L && is.finite(r$extra$draws$share_le0) && nrow(r$extra$effective) == nrow(r$map))
    cat(sprintf("  %s %s: %.1f s, %d nodes, peak memory %.0f MB\n", arm, engine, r$seconds, nrow(r$map), r$peak_memory))
  }
}

if (mode == "--fit") {
  base <- row[setdiff(names(row), c("task", "row_id", "kind", "k_root", "k_id", "k_sha", "fit_root", "fit_id", "fit_sha"))]
  x <- default_record()
  tf <- write_table(list(c(list(task = 1L, row_id = kua22_bundle_row_id(d, "default"), kind = "bundle", ua_fit = "default"), base, x)), sprintf("ua_s2a2_test_bundle_%s.tsv", group))
  t0 <- proc.time()[["elapsed"]]
  ok <- tryCatch({ kua22_fit_task(KN_STUDY, out_root, tf, 1L); TRUE }, error = function(e) { cat("  error:", conditionMessage(e), "\n"); FALSE })
  note("default-rate bundle ran", ok)
  if (ok) {
    b <- kua2_read_done(kua22_bundle_file(in_root, out_root, "default", row$rate_id, d))$rec
    if (is.null(b$nodes)) note(paste("the default-rate K0 record has a map:", b$outcome), FALSE) else {
      for (i in seq_len(nrow(b$checks))) note(paste0(b$checks$check[i], " [", b$checks$value[i], "]"), b$checks$pass[i])
      note("the checks are those of the default settings", setequal(b$checks$check, kua22_checks_of("default")))
      cat(sprintf("  bundle: %d nodes, %d on R_d, fit %s, %.1f s, peak memory %.0f MB\n", nrow(b$nodes), sum(b$nodes$on_rd), b$fit_source, proc.time()[["elapsed"]] - t0, b$peak_memory))
    }
  }
}
cat(sprintf("%s %s: %d check(s) failed\n", group, mode, length(fail)))
quit(status = if (length(fail)) 1L else 0L)
