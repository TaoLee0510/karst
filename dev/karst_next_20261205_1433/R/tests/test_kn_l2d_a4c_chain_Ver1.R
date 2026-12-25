# test_kn_l2d_a4c_chain_Ver1.R -- the whole chain of stage 2 of amendment 4 (line L2d) on a made-up mirror with both folders (stage C's and the new label), every script in a fresh
# `Rscript --vanilla` process as its job calls it: fit tables, fits, check 1, fit classification, forecast tables, check 2 and 3, one more run, timing forecasts and summary, probe, main forecasts,
# classification, per-forecast checks. Each check is also run with its inputs taken away or changed: it must stop. All data are synthetic.
#   Rscript --vanilla R/tests/test_kn_l2d_a4c_chain_Ver1.R
# Needs the Mac test libraries in the scratch folder (KN_A4C_TEST_SCRATCH, default results_local/l2d_a4c_dev). One heavy R process at a time (the caller holds results_local/l2d_mac_r_lock).
local({
  a <- commandArgs(FALSE); source(file.path(dirname(normalizePath(sub("^--file=", "", a[grep("^--file=", a)]))), "kn_l2d_a4c_test_mirror.R"), local = globalenv())
})
ms <- make_mirror("chain")
note("mirror: %s", ms)
w <- make_world(ms)
root <- file.path(ms, "results_hpc", "l2d", LAB); stagec <- file.path(ms, "results_hpc", "l2d", DATA_LAB); s3 <- file.path(ms, "results_hpc", "l2d", S3_LAB); run2 <- file.path(ms, "results", "run2")
TLAB <- "l2d_a4cpl_20990101"; troot <- file.path(ms, "results_hpc", "l2d", TLAB)       # a label folder used only to make the made-up STORED forecasts with the runner of this stage
rel <- function(p) sub(paste0("^", ms, "/"), "", p)
pin <- file.path(ms, "lib_alfak_dev_f93b2d2"); form <- file.path(ms, "lib_l2d_form3")
D <- w$ds_order; ok(length(D) == 12L && !anyDuplicated(D), "the made-up world has 12 data sets")
TIMING <- D[7:10]; MAIN <- setdiff(D, TIMING)
rec <- function(r, method, id, kind = "forecast") kn_run2_out_file(r, list(kind = kind, method = method, rate_id = "lit2", row_id = id))
fit_rec <- function(r, d, arm, v, method = "karst") rec(r, method, kn_run2_fit_id(d, method, arm, v), "fit")
fc_rec <- function(r, d, arm, v, method = "karst") rec(r, method, kn_run2_fc_id(d, method, arm, v))
gen_of <- stats::setNames(w$ds$generator, w$ds$dataset_id); pid_of <- stats::setNames(w$ds$population_id, w$ds$dataset_id)
nostart_map <- data.frame(k = c("5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5", "6.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5.5"), mean = c(0.2, 0.3), in_domain = TRUE, stringsAsFactors = FALSE)

# ---- 0. what stage C and package E have on disk -------------------------------------------------------------------------------------------------
# a U1 fit of the builder's data sets (27 karyotypes) takes minutes: the chain keeps the 7 most frequent karyotypes of each made-up data set (fits, forecasts and node files then follow these)
for (d in D) {
  f <- file.path(stagec, "datasets", gen_of[[d]], paste0(d, ".rds")); x <- readRDS(f)
  keep <- sort(order(rowSums(x$counts), decreasing = TRUE, method = "radix")[1:7]); x$counts <- x$counts[keep, , drop = FALSE]; x$depth <- colSums(x$counts)
  stopifnot(all(x$depth > 0)); saveRDS(x, f); mw_runrec(f, "ok")
}
for (d in D) for (fm in FORMS_STORED) copy_rec(fit_rec(stagec, d, "oracle", paste0("L2d-", fm)), fit_rec(stagec, d, "default", paste0("L2d-", fm)), function(r) { if (!is.null(r$map)) r$map$mean <- r$map$mean + 0.001; r })
# stage C's plug-in records extra$map_outside_Rd in every fit; the builder's made-up stored fits do not, so it is put on them (a fit without it is a stop: section 11)
for (d in D) for (a in c("oracle", "default")) for (fm in FORMS_STORED) invisible(edit_rec(fit_rec(stagec, d, a, paste0("L2d-", fm)), function(r) { r$extra$map_outside_Rd <- 0L; r }))
# The builder's data set D[1] has no map in any stored form and D[4] has a map without a start cell in every stored form: the forms of one data set share these, as real fits do
# (amendment 3.13). The new U1 fits of the two are made to match in section 4. A form or a default that differs from the others is a stop, run in section 11.
write_nodes <- function(nroot, d, dsfile) { k <- rownames(readRDS(dsfile)$counts); stopifnot(length(k) > 1L); write_tsv(data.frame(karyotype = k), file.path(nroot, "lit2", paste0(d, "__nodes.tsv"))) }
for (d in D) write_nodes(file.path(stagec, "truths", "truth"), d, file.path(stagec, "datasets", gen_of[[d]], paste0(d, ".rds")))
# package E's check data sets: two made-up data sets under their own ids, in results/
E_src <- D[c(7, 4)]; E <- paste0(E_src, "E")
for (i in 1:2) {
  g <- gen_of[[E_src[i]]]; x <- readRDS(file.path(stagec, "datasets", g, paste0(E_src[i], ".rds"))); x$dataset_id <- E[i]
  f <- file.path(ms, "results", "datasets", g, paste0(E[i], ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f); mw_runrec(f, "ok")
  p <- file.path(ms, "results", "populations", g, paste0(pid_of[[E_src[i]]], ".rds")); dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE); file.copy(file.path(stagec, "populations", g, basename(p)), p); mw_runrec(p, "ok")
  write_nodes(file.path(run2, "truths", "truth"), E[i], f)
}
dE <- w$ds[match(E_src, w$ds$dataset_id), ]; dE$dataset_id <- E; dE$beta_own <- as.numeric(w$pops$beta[match(dE$population_id, w$pops$population_id)])
rows_of <- function(kind, purpose, method, variant) do.call(rbind, lapply(c("default", "oracle"), function(a) kn_run2_rows(dE, kind, purpose, method, a, variant)))
cct <- rows_of("forecast", "L2d-cpl-fc", "karst", "none"); cct$task <- seq_len(nrow(cct))
write_tsv(cct, file.path(stagec, "tables", "tasks_l2d_cpl_fc_check.tsv"))
write_tsv(data.frame(role = "output", file = "tables/tasks_l2d_cpl_fc_check.tsv", sha256 = sha(file.path(stagec, "tables", "tasks_l2d_cpl_fc_check.tsv"))), file.path(stagec, "tables", "tasks_l2d_cpl_fc_manifest.tsv"))
s3t <- rows_of("fit", "L2d-s3", "karst", "L2d-U1"); s3t$task <- seq_len(nrow(s3t))
write_tsv(s3t, file.path(s3, "tables", "tasks_l2d_check.tsv"))
# a sealed row in stage C's data-set table: it must not reach any task table
dsf <- file.path(stagec, "tables", "l2d_cpl_datasets.tsv"); x <- read_tsv(dsf); y <- x[1L, ]; y$dataset_id <- "syn_sealed_row"; y$split <- "sealed"; write_tsv(rbind(x, y), dsf)
m <- read_tsv(file.path(stagec, "tables", "l2d_cpl_manifest.tsv")); m$sha256[m$table == "l2d_cpl_datasets.tsv"] <- sha(dsf); write_tsv(m, file.path(stagec, "tables", "l2d_cpl_manifest.tsv"))

# ---- 1. the fit tables --------------------------------------------------------------------------------------------------------------------------
note("== 1. fit tables")
targs <- function(r = root, sc = stagec, s = s3) c("fit", "--l2d-root", rel(r), "--stagec-root", rel(sc), "--s3-root", rel(s))
for (lab in c("l2d_20261217b", DATA_LAB, "l2d_cplnew_20261223")) {
  r <- run_r(ms, "kn_l2d_a4c_tasks.R", targs(file.path(ms, "results_hpc", "l2d", lab)), SMALL)
  ok(r$status != 0L && grepl("is not a label folder of stage 2", r$out), paste("a label of another stage is refused:", lab))
}
r <- run_r(ms, "kn_l2d_a4c_tasks.R", targs(), c(SMALL, "KN_SUPERSEDE=1")); ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "KN_SUPERSEDE is refused (tables)")
r <- run_r(ms, "kn_l2d_a4c_tasks.R", targs()); ok(r$status != 0L && grepl("expected", r$out) && !dir.exists(file.path(root, "tables")), "without the test switches the made-up counts stop the table maker")
r <- run_r(ms, "kn_l2d_a4c_tasks.R", c(targs(), "--out", rel(file.path(stagec, "tables"))), SMALL); ok(r$status != 0L && grepl("refused: a write below", r$out) && !file.exists(file.path(stagec, "tables", "run2_tables_manifest.tsv")), "--out in stage C's folder is refused (fit tables)")
r <- run_r(ms, "kn_l2d_a4c_tasks.R", targs(), SMALL); ok(r$status == 0L, paste("the fit tables are made", if (r$status) show_tail(r)))
tab <- function(n) read_tsv(file.path(root, "tables", n))
ft <- function(k, m) tab(sprintf("tasks_l2d_a4c_fit_%s_%s.tsv", k, m))
cnt <- vapply(c("check", "timing", "main"), function(k) vapply(c("u1", "alfak_dev", "alfak_main"), function(mb) nrow(ft(k, mb)), 0L), integer(3))
ok(identical(unname(cnt[, "check"]), c(4L, 4L, 4L)) && identical(unname(cnt[, "timing"]), c(8L, 8L, 8L)) && identical(unname(cnt[, "main"]), c(16L, 16L, 16L)), paste("fit rows check 4/4/4, timing 8/8/8, main 16/16/16:", paste(cnt, collapse = " ")))
ok(setequal(ft("timing", "u1")$dataset_id, TIMING) && setequal(ft("main", "u1")$dataset_id, MAIN), "the timing batch is base 160003's str and str-chr data sets; all others are main")
ok(!any(vapply(c("check", "timing", "main"), function(k) any(ft(k, "u1")$dataset_id == "syn_sealed_row"), NA)), "the sealed row of stage C's table is in no fit table")
ok(setequal(ft("check", "u1")$row_id, s3t$row_id), "the check fits of U1 carry stage 3's ids")

# ---- 2. fits ------------------------------------------------------------------------------------------------------------------------------------
note("== 2. fits")
plug <- c(u1 = "R/kn_l2d_a4o_plugins_Ver2.R", alfak_dev = "R/kn_e2_plugins.R", alfak_main = "R/kn_e2_plugins.R")
meth <- c(u1 = "karst", alfak_dev = "alfak-dev", alfak_main = "alfak-main")
fit_env <- function(kind, method, plugins, out = if (kind == "check") file.path(root, "check") else root) c("KN_RUN2_KIND=fit", paste0("KN_RUN2_METHOD=", method), paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_OUT=", out),
  paste0("KN_RUN2_DATASETS=", if (kind == "check") file.path(ms, "results", "datasets") else file.path(stagec, "datasets")),
  paste0("KN_RUN2_NODES=", if (kind == "check") file.path(run2, "truths", "truth") else file.path(stagec, "truths", "truth")), "KN_RUN2_REQUIRE_NODES=1")
fit_root_of <- function(kind) if (kind == "check") file.path(root, "check") else root
run_fits <- function(kind, mb) {
  t <- ft(kind, mb)
  res <- lapply(as.integer(t$task), function(i) run_r(ms, "kn_run2_task.R", c(sprintf("results_hpc/l2d/%s/tables/tasks_l2d_a4c_fit_%s_%s.tsv", LAB, kind, mb), as.character(i)),
                                                      fit_env(kind, meth[[mb]], plug[[mb]]), if (mb == "u1") form else character()))
  st <- vapply(res, `[[`, 0L, "status")
  files <- vapply(seq_len(nrow(t)), function(i) fit_rec(fit_root_of(kind), t$dataset_id[i], t$arm[i], t$variant[i], meth[[mb]]), "")
  good <- all(st == 0L) && all(file.exists(files)) && all(vapply(files, function(f) identical(readRDS(f)$status, "ok"), NA))
  ok(good, sprintf("the %s %s fits: %d rows, all ok %s", kind, mb, nrow(t), if (!good) show_tail(res[[max(1L, which(st != 0L)[1L], na.rm = TRUE)]]) else ""))
}
# a wrong alfak build is refused: alfak-main on the installed (dev) alfakR
t <- ft("check", "alfak_main")
r <- run_r(ms, "kn_run2_task.R", c(sprintf("results_hpc/l2d/%s/tables/tasks_l2d_a4c_fit_check_alfak_main.tsv", LAB), "1"), fit_env("check", "alfak-main", plug[["alfak_main"]]))
f1 <- fit_rec(file.path(root, "check"), t$dataset_id[1L], t$arm[1L], t$variant[1L], "alfak-main")
ok(r$status != 0L || !identical(readRDS(f1)$status, "ok"), paste("an alfak-main row on another alfakR build is refused:", show_tail(r, 250L)))
unlink(file.path(root, "check", "fits", "alfak-main"), recursive = TRUE)
# alfak-main cannot be fitted on the Mac: its records are MADE UP from alfak-dev's of the same data set and arm
fake_main <- function(kind) {
  t <- ft(kind, "alfak_main")
  for (i in seq_len(nrow(t))) copy_rec(fit_rec(fit_root_of(kind), t$dataset_id[i], t$arm[i], "default", "alfak-dev"), fit_rec(fit_root_of(kind), t$dataset_id[i], t$arm[i], "default", "alfak-main"),
                                       function(x) { x$method <- "alfak-main"; x$row_id <- x$fit_id <- t$row_id[i]; x })
}
for (mb in c("u1", "alfak_dev")) run_fits("check", mb)
fake_main("check")
# one real fit of each form of stage C's plug-in (step 3.1 uses it): its own gate through the test variables only
build <- local({ rel_ <- sort(c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"), method = "radix")
  digest::digest(paste(paste0(vapply(file.path(form, "karst", rel_), sha, ""), "  ", rel_, "\n"), collapse = ""), algo = "sha256", serialize = FALSE) })
writeLines(c("PASS", paste0("build_sha256=", build), paste0("label=", DATA_LAB)), file.path(ms, "log", "test_gate_s6.txt"))
once <- do.call(rbind, lapply(paste0("L2d-", FORMS_STORED), function(v) kn_run2_rows(dE[1L, ], "fit", "L2d-cpl-fit", "karst", "default", v))); once$task <- seq_len(nrow(once)); once$seed_key <- sprintf("fit|%s|karst|default", once$dataset_id)    # route 1 of the plug-in note: the default fit's key
write_tsv(once, file.path(ms, "s6once", "tasks.tsv"))
for (i in seq_len(nrow(once))) {
  r <- run_r(ms, "kn_run2_task.R", c("s6once/tasks.tsv", as.character(i)), c(fit_env("check", "karst", "R/kn_l2d_s6_plugins_Ver2.R", out = file.path(ms, "s6once")), "KN_L2D_TEST=1", paste0("KN_L2D_TEST_GATE=", file.path(ms, "log", "test_gate_s6.txt"))), form)
  f <- fit_rec(file.path(ms, "s6once"), once$dataset_id[i], once$arm[i], once$variant[i])
  ok(r$status == 0L && file.exists(f) && identical(readRDS(f)$status, "ok"), paste("one fit of", once$variant[i], "by stage C's plug-in", if (r$status) show_tail(r, 300L)))
}

# ---- 3. check 1 ---------------------------------------------------------------------------------------------------------------------------------
note("== 3. check 1")
chk_rows <- do.call(rbind, lapply(c("u1", "alfak_dev", "alfak_main"), function(mb) ft("check", mb)))
stored_of <- function(i) fit_rec(if (chk_rows$method[i] == "karst") s3 else run2, chk_rows$dataset_id[i], chk_rows$arm[i], chk_rows$variant[i], chk_rows$method[i])
new_of <- function(i) fit_rec(file.path(root, "check"), chk_rows$dataset_id[i], chk_rows$arm[i], chk_rows$variant[i], chk_rows$method[i])
for (i in seq_len(nrow(chk_rows))) { copy_rec(new_of(i), stored_of(i)); set_run(stored_of(i), "node", "nodeB") }
here_node <- unname(Sys.info()[["nodename"]])
write_tsv(data.frame(node = c(here_node, "nodeA2", "nodeB"), kind = c("kindA", "kindA", "kindB")), file.path(ms, "kinds.tsv"))
chk <- function(mode, extra = character()) run_r(ms, "kn_l2d_a4c_checks.R", c(mode, "--l2d-root", rel(root), "--s3-root", rel(s3), "--run2-root", "results/run2", extra), SMALL, form)
r <- chk("nodes"); nl <- tab("l2d_a4c_check_fit_nodes.tsv"); ok(r$status == 0L && nrow(nl) == 2L * nrow(chk_rows), sprintf("the node list holds %d records %s", nrow(nl), if (r$status) show_tail(r)))
ck <- function() { Sys.sleep(1.1); chk("checkfit", c("--node-kinds", "kinds.tsv")) }
passed <- function() file.exists(file.path(root, "tables", "l2d_a4c_check_fits.tsv"))
must_stop <- function(r, what) ok(r$status != 0L && !passed() && grepl("STOP S-A4-2", r$out), paste("check 1 stops:", what, if (r$status == 0L) show_tail(r, 300L)))
all_new <- vapply(seq_len(nrow(chk_rows)), new_of, ""); all_old <- vapply(seq_len(nrow(chk_rows)), stored_of, "")
must_stop(without(all_new, ck()), "all new records away")
must_stop(without(all_old, ck()), "all stored records away")
must_stop(without(all_old[chk_rows$method == "alfak-main"], ck()), "one member's stored records away (alfak-main)")
must_stop(without(all_old[chk_rows$arm == "oracle"], ck()), "one arm's stored records away (oracle)")
ia <- which(chk_rows$method == "alfak-dev")[1L]; iu <- which(chk_rows$method == "karst")[1L]
bump <- function(x, by = 1e-9) { cn <- names(x$map)[vapply(x$map, is.double, NA)][1L]; stopifnot(!is.na(cn)); x$map[[cn]][1L] <- x$map[[cn]][1L] + by; x }
must_stop(with_rec(stored_of(ia), bump, "nodeA2", ck()), "1e-9 in an alfak map between nodes of the same kind")
must_stop(with_rec(stored_of(iu), bump, "nodeA2", ck()), "1e-9 in a U1 map between nodes of the same kind")
must_stop(with_rec(stored_of(ia), bump, "nodeC", ck()), "1e-9 against a node of unknown kind")
must_stop(with_rec(stored_of(ia), function(x) { x$seed <- x$seed + 1L; x }, NULL, ck()), "a differing seed (other kind of node)")
with_many <- function(files, fn, code) { keep <- c(files, paste0(files, ".run.tsv")); bak <- paste0(keep, ".many"); stopifnot(all(file.copy(keep, bak))); on.exit({ file.copy(bak, keep, overwrite = TRUE); unlink(bak) }); for (f in files) edit_rec(f, fn); code }
cell <- which(chk_rows$method == "alfak-main" & chk_rows$arm == "default")
r <- with_many(c(all_new[cell], all_old[cell]), function(x) { x$status <- "error"; x$message <- "made up"; x[c("map", "prediction")] <- list(NULL); x }, ck())
ok(r$status != 0L && !passed() && grepl("compared no map for: alfak_main default", r$out), paste("check 1 stops: every fit of one member and arm failed alike on both sides (no map compared)", show_tail(r, 250L)[r$status == 0L]))
invisible(edit_rec(stored_of(ia), bump))                                  # kept: 1e-9 against a node of another known kind passes
r <- ck(); cc <- if (passed()) tab("l2d_a4c_check_fits_counts.tsv") else NULL
ok(r$status == 0L && passed() && nrow(cc) == 6L && all(cc$n_compared == cc$n_expected & cc$n_pass == cc$n_expected & as.integer(cc$n_expected) == 2L),
   paste("check 1 passes with 1e-9 on a node of another known kind: 6 members x arms, 2 of 2 each", if (r$status) show_tail(r)))

# ---- 4. timing and main fits, classification ------------------------------------------------------------------------------------------------------
note("== 4. timing and main fits")
for (kind in c("timing", "main")) { for (mb in c("u1", "alfak_dev")) run_fits(kind, mb); fake_main(kind) }
for (a in c("oracle", "default")) {
  edit_rec(fit_rec(root, D[2], a, "default", "alfak-dev"), function(r) { r["map"] <- list(NULL); r$no_map_reason <- "no frequent karyotype"; r })
  edit_rec(fit_rec(root, D[2], a, "default", "alfak-main"), function(r) { r$map <- utils::head(r$map, 2L); r$map$k <- nostart_map$k; r })
  edit_rec(fit_rec(root, D[1L], a, "L2d-U1"), function(r) { r["map"] <- list(NULL); r$no_map_reason <- "no frequent karyotype"; r })
  edit_rec(fit_rec(root, D[4L], a, "L2d-U1"), function(r) { r$map <- nostart_map; r })
}
sacct <- function(name, n, state = rep("COMPLETED", n), exit = rep("0:0", n), mem = "16G") {
  writeLines(sprintf("9001_%d|%s|%s|%s", seq_len(n), state, mem, exit), file.path(ms, paste0(name, "_states.txt"))); writeLines("9001\t0\t1", file.path(ms, paste0(name, "_jobs.txt")))
  c("--states", paste0(name, "_states.txt"), "--jobs", paste0(name, "_jobs.txt"))
}
cls_fit <- function(kind, mb, ...) { Sys.sleep(1.1); t <- ft(kind, mb); run_r(ms, "kn_l2d_a4c_checks.R", c("classify", "--l2d-root", rel(root), "--tasks", sprintf("results_hpc/l2d/%s/tables/tasks_l2d_a4c_fit_%s_%s.tsv", LAB, kind, mb), sacct(paste0("fit_", kind, mb), nrow(t), ...)), SMALL, form) }
r <- cls_fit("main", "u1"); ok(r$status == 0L && grepl("16 planned, 16 ok|8 planned, 8 ok", r$out), paste("classification of the main U1 fits: all ok", if (r$status) show_tail(r)))
mu <- ft("main", "u1"); j <- which(mu$dataset_id == D[1L] & mu$arm == "oracle")
crash <- rep("COMPLETED", nrow(mu)); crash[j] <- "FAILED"; ex <- rep("0:0", nrow(mu)); ex[j] <- "1:0"
r <- without(fit_rec(root, D[1L], "oracle", "L2d-U1"), cls_fit("main", "u1", state = crash, exit = ex))
ok(r$status != 0L && grepl("STOP S-A4-6", r$out) && grepl("exit code 1: 1", r$out), paste("N2, fits: failed_crash with exit code 1 stops", if (r$status == 0L) show_tail(r)))
# a record keeps its element when it is emptied (`x["map"] <- list(NULL)`): `x$map <- NULL` would drop it, and `x$map` would then give `map_status`
r <- cls_fit("main", "u1"); ok(r$status == 0L, paste("the fits are classified again, all ok: the made-up crash is not kept", if (r$status) show_tail(r)))

# ---- 5. forecast tables -----------------------------------------------------------------------------------------------------------------------------
# the made-up STORED fits of stage C are put on the karyotypes of the new fits (the data sets were cut after the builder made them), as real fits of one data set share them
for (d in D) for (a in c("oracle", "default")) {
  u <- readRDS(fit_rec(root, d, a, "L2d-U1"))$map
  for (fm in FORMS_STORED) invisible(edit_rec(fit_rec(stagec, d, a, paste0("L2d-", fm)), function(r) { if (!is.null(r$map) && !identical(r$map$k, nostart_map$k)) { r$map <- u; r$map$mean <- u$mean + 0.001 * match(fm, FORMS_STORED) }; r }))
}
note("== 5. forecast tables")
mk <- function(mode, extra = character(), libs = character(), r = root) run_r(ms, "kn_l2d_a4c_fc_make_tasks.R", c(mode, "--l2d-root", rel(r), extra), SMALL, libs)
r <- mk("fc", c("--stagec-root", rel(stagec), "--out", rel(file.path(stagec, "tables")))); ok(r$status != 0L && grepl("refused: a write below", r$out), "--out in stage C's folder is refused (forecast tables)")
r <- mk("fc", c("--stagec-root", rel(stagec))); ok(r$status == 0L, paste("the forecast tables are made", if (r$status) show_tail(r)))
fct <- function(n) tab(sprintf("tasks_l2d_a4c_fc_%s.tsv", n))
want <- c(check_alfak_dev = 4L, check_alfak_main = 4L, check_neutral = 4L, timing_u1 = 8L, timing_alfak_dev = 8L, timing_alfak_main = 8L, timing_neutral = 8L, main_forms = 76L, main_alfak_dev = 16L, main_alfak_main = 16L, main_neutral = 16L)
got <- vapply(names(want), function(n) nrow(fct(n)), 0L)
ok(identical(got, want), paste("forecast rows per table:", paste(names(got), got, collapse = ", ")))
mf <- fct("main_forms")
ok(all(mf$fit_from[mf$variant == "F-L2d-U1"] == "label") && all(mf$fit_from[mf$variant != "F-L2d-U1"] == "stagec") && all(mf$arm[mf$variant != "F-L2d-U1"] == "default") &&
     setequal(mf$dataset_id[mf$variant == "F-L2d-U0"], D) && setequal(mf$dataset_id[mf$variant == "F-L2d-U1"], MAIN), "main forms: stored forms from stage C in the default arm on all 12; U1 from the new label on the 8 main data sets")

# ---- 6. the made-up stored forecasts: T everywhere and stage C's oracle forecasts of the default form ----------------------------------------------
note("== 6. stored forecasts (made with this stage's runner)")
fc_env <- function(method, out = root) c("KN_RUN2_KIND=forecast", paste0("KN_RUN2_METHOD=", method), "KN_RUN2_PLUGINS=R/kn_l2d_a4c_fc_plugins.R", paste0("KN_L2D_A4C_OUT=", out), paste0("KN_L2D_A4C_STAGEC=", stagec), paste0("KN_RUN2_OUT=", run2),
  paste0("KN_RUN2_DATASETS=", file.path(ms, "results", "datasets")), paste0("KN_RUN2_POPULATIONS=", file.path(ms, "results", "populations")),
  if (method %in% c("ref_neutral", "ref_true_landscape")) c(paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim"))))
fc_run <- function(table, task, method, out = root, env = fc_env(method, out), libs = pin) run_r(ms, "kn_l2d_a4c_fc_task.R", c(table, as.character(task)), env, libs)
run_tab <- function(relt, method, out = root, extra = character(), tasks = NULL, what = basename(relt)) {
  t <- read_tsv(file.path(ms, relt)); if (is.null(tasks)) tasks <- as.integer(t$task)
  res <- lapply(tasks, function(i) fc_run(relt, i, method, out, c(fc_env(method, out), extra)))
  st <- vapply(res, `[[`, 0L, "status")
  ok(all(st == 0L) && length(st) > 0L, sprintf("%s: %d task(s) exit 0 %s", what, length(st), if (any(st != 0L)) show_tail(res[[which(st != 0L)[1L]]]) else ""))
  invisible(res)
}
dA <- w$ds; dA$beta_own <- as.numeric(w$pops$beta[match(dA$population_id, w$pops$population_id)])
stored_rows <- function(ds, method, variant, arm, from, sub, dfrom) {
  x <- kn_run2_rows(ds, "forecast", KL2F$purpose, method, arm, variant, fit_variant = if (variant == "none") "none" else sub("^F-", "", variant))
  x$fit_variant <- if (variant == "none") "none" else sub("^F-", "", variant); x$group <- ds$group; x$fit_from <- from; x$write_sub <- sub; x$data_from <- dfrom
  x$task <- seq_len(nrow(x)); x
}
dE$group <- w$ds$group[match(E_src, w$ds$dataset_id)]
write_tsv(stored_rows(dA, "ref_true_landscape", "none", "default", "none", "main", "stagec"), file.path(ms, "stored", "T_c.tsv"))
write_tsv(stored_rows(dE, "ref_true_landscape", "none", "default", "none", "check", "stage2"), file.path(ms, "stored", "T_e.tsv"))
write_tsv(stored_rows(dA, "karst", "F-L2d-U0", "oracle", "stagec", "main", "stagec"), file.path(ms, "stored", "U0.tsv"))
r <- fc_run("stored/T_c.tsv", 1L, "ref_true_landscape", troot, fc_env("ref_true_landscape", troot))
ok(r$status != 0L && grepl("true-landscape forecast is not made in this stage", r$out), "T is refused while the settings say make_T = FALSE")
run_tab("stored/T_c.tsv", "ref_true_landscape", troot, SMALL, what = "T on stage C's data sets")
run_tab("stored/T_e.tsv", "ref_true_landscape", troot, SMALL, what = "T on the check data sets")
run_tab("stored/U0.tsv", "karst", troot, what = "stage C's oracle forecasts of the default form")
move <- function(from, to) { dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE); stopifnot(dir.exists(from), file.rename(from, to)) }
move(file.path(troot, "forecasts", "ref_true_landscape"), file.path(stagec, "forecasts", "ref_true_landscape"))
move(file.path(troot, "check", "forecasts", "ref_true_landscape"), file.path(run2, "forecasts", "ref_true_landscape"))
move(file.path(troot, "forecasts", "karst"), file.path(stagec, "forecasts", "karst"))

# ---- 7. check 2 and check 3 of the check rows -------------------------------------------------------------------------------------------------------
note("== 7. check 2")
tb <- function(n) sprintf("results_hpc/l2d/%s/tables/tasks_l2d_a4c_fc_%s.tsv", LAB, n)
# the refusals of a forecast task, before anything is written
one <- tb("check_alfak_dev")
for (bad in list(c("the label folder is stage C's", stagec), c("the write folder lies below stage C's folder", file.path(stagec, LAB)))) {
  r <- fc_run(one, 1L, "alfak-dev", bad[2L]); ok(r$status != 0L && !dir.exists(file.path(bad[2L], "check")), paste("refused:", bad[1L]))
}
r <- fc_run(one, 1L, "alfak-dev", env = c(fc_env("alfak-dev"), "KN_SUPERSEDE=1")); ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "KN_SUPERSEDE is refused (forecast task)")
r <- fc_run(one, 1L, "alfak-dev", libs = c(pin, form)); ok(r$status != 0L && grepl("stage library", r$out), "a stage library on the path of a forecast task is refused")
members <- c(check_alfak_dev = "alfak-dev", check_alfak_main = "alfak-main", check_neutral = "ref_neutral")
for (n in names(members)) run_tab(tb(n), members[[n]])
cr <- do.call(rbind, lapply(names(members), function(n) fct(n)))
cnew <- function(i) fc_rec(file.path(root, "check"), cr$dataset_id[i], cr$arm[i], "none", cr$method[i])
cold <- function(i) fc_rec(run2, cr$dataset_id[i], cr$arm[i], "none", cr$method[i])
for (i in seq_len(nrow(cr))) { copy_rec(cnew(i), cold(i)); set_run(cold(i), "node", "nodeB") }
ch <- function(mode, extra = character()) run_r(ms, "kn_l2d_a4c_fc_checks.R", c(mode, "--l2d-root", rel(root), "--run2-root", "results/run2", extra), SMALL, form)
r <- ch("nodes"); ok(r$status == 0L, paste("the node list of the check forecasts", if (r$status) show_tail(r)))
c2 <- function() { Sys.sleep(1.1); ch("checkfc", c("--node-kinds", "kinds.tsv")) }
passed2 <- function() file.exists(file.path(root, "tables", "l2d_a4c_check_fc.tsv"))
stop2 <- function(r, what) ok(r$status != 0L && !passed2() && grepl("STOP S-A4-2", r$out), paste("check 2/3 stops:", what, if (!grepl("STOP S-A4-2", r$out)) show_tail(r, 400L)))
all_new <- vapply(seq_len(nrow(cr)), cnew, ""); all_old <- vapply(seq_len(nrow(cr)), cold, "")
stop2(without(all_new, c2()), "all new records away")
stop2(without(all_old, c2()), "all stored records away")
stop2(without(all_old[cr$method == "ref_neutral"], c2()), "one member's stored records away (neutral)")
stop2(without(all_old[cr$arm == "oracle"], c2()), "one arm's stored records away (oracle)")
cell2 <- which(cr$method == "alfak-main" & cr$arm == "default")
r <- with_many(c(all_new[cell2], all_old[cell2]), function(x) { x["map"] <- list(NULL); x }, c2())
ok(r$status != 0L && !passed2() && grepl("compared no forecast map for: alfak-main default", r$out), "check 2 stops: no forecast of one member and arm holds a map on either side")
ino <- which(cr$method == "ref_neutral" & cr$arm == "oracle")[1L]; ind <- which(cr$method == "ref_neutral" & cr$arm == "default")[1L]; iad <- which(cr$method == "alfak-dev")[1L]
off <- function(rel_by) function(x) { x$extra$f0 <- x$extra$f0 * (1 + rel_by); x$map$mean <- x$map$mean * (1 + rel_by); x }
reps <- function(x) { stopifnot(!is.null(x$replicates)); n <- which(vapply(x$replicates, is.numeric, NA)); if (is.data.frame(x$replicates) && length(n)) x$replicates[[n[length(n)]]][1L] <- x$replicates[[n[length(n)]]][1L] + 1 else x$replicates <- list(x$replicates, "changed"); x }
stop2(with_rec(cnew(ino), off(1e-10), NULL, c2()), "N's f0 off by 1e-10 relative")
stop2(with_rec(cnew(ino), reps, "nodeB", c2()), "an N forecast that differs while f0 is within the bound (same kind of node, other replicates)")
stop2(with_rec(cnew(ind), function(x) { x$beta_forecast <- x$extra$beta_own; x }, NULL, c2()), "a default-arm N forecast made with the oracle's rate")
stop2(with_rec(cnew(ino), function(x) { x$status[] <- "engine error caught and recorded: made up"; x }, NULL, c2()), "a recorded engine error of N")
# one more run: a new record that differs, on a node of another kind than the stored one
invisible(edit_rec(cnew(ino), off(1e-13)))                               # kept: N's f0 off by 1e-13 relative passes
keep_new <- paste0(cnew(iad), ".orig"); file.copy(cnew(iad), keep_new); file.copy(paste0(cnew(iad), ".run.tsv"), paste0(keep_new, ".run.tsv"))
invisible(edit_rec(cnew(iad), reps))
rf <- file.path(root, "tables", "l2d_a4c_check_fc_rerun_rows.tsv"); ok(!file.exists(rf), "no case before this one has asked for one more run")
r <- c2()
ok(r$status != 0L && grepl("PENDING: 1 row", r$out) && file.exists(rf) && !passed2() && nrow(read_tsv(rf)) == 1L && identical(read_tsv(rf)$row_id, cr$row_id[iad]), paste("a difference between two kinds of node is pending: one row is listed for one more run", if (!file.exists(rf)) show_tail(r)))
r <- mk("rerun"); rt <- file.path(root, "tables", "tasks_l2d_a4c_fc_rerun_check_alfak_dev.tsv")
ok(r$status == 0L && file.exists(rt) && nrow(read_tsv(rt)) == 1L, paste("the rerun table holds that row", if (r$status) show_tail(r)))
run_tab(rel(rt), "alfak-dev")
set_run(fc_rec(file.path(root, "check", "rerun"), cr$dataset_id[iad], cr$arm[iad], "none", "alfak-dev"), "node", "nodeB")    # as the constraint would have placed it
r <- c2(); cc <- if (passed2()) tab("l2d_a4c_check_fc_counts.tsv") else NULL
ok(r$status == 0L && passed2() && nrow(cc) == 6L && all(as.integer(cc$n_expected) == 2L & cc$n_compared == cc$n_expected & cc$n_pass == cc$n_expected),
   paste("check 2 passes after the one more run: 6 members x arms, 2 of 2 each", if (r$status) show_tail(r)))

# ---- 8. timing forecasts and the timing summary ------------------------------------------------------------------------------------------------------
note("== 8. timing forecasts")
tm <- c(timing_u1 = "karst", timing_alfak_dev = "alfak-dev", timing_alfak_main = "alfak-main", timing_neutral = "ref_neutral")
for (n in names(tm)) run_tab(tb(n), tm[[n]])
u1t <- fct("timing_u1")
x <- readRDS(fc_rec(root, u1t$dataset_id[1L], u1t$arm[1L], "F-L2d-U1"))
ok(identical(x$fit_ids$sha256, sha(fit_rec(root, u1t$dataset_id[1L], u1t$arm[1L], "L2d-U1"))), "a U1 forecast read the fit of the new label")
ti <- function() run_r(ms, "kn_l2d_a4c_fc_checks.R", c("timing", "--l2d-root", rel(root)), SMALL, form)
r <- without(fc_rec(root, u1t$dataset_id[1L], u1t$arm[1L], "F-L2d-U1"), ti())
ok(r$status != 0L && grepl("INCOMPLETE", r$out) && !file.exists(file.path(root, "tables", "l2d_a4c_timing.tsv")), "a timing summary with a row missing says INCOMPLETE and is not the summary")
r <- ti(); x <- if (file.exists(file.path(root, "tables", "l2d_a4c_timing.tsv"))) tab("l2d_a4c_timing.tsv") else NULL
ok(r$status == 0L && nrow(x) == 14L && all(x$n_done == x$n_expected) && all(as.numeric(x$n_expected) == 4), paste("the timing summary: 7 tables x 2 arms, 4 of 4 rows each", if (r$status) show_tail(r)))

# ---- 9. the probe --------------------------------------------------------------------------------------------------------------------------------------
note("== 9. probe")
r <- mk("probe", c("--stagec-root", rel(stagec)), form); ok(r$status == 0L, paste("the probe table is made", if (r$status) show_tail(r)))
pt <- fct("probe")
ok(nrow(pt) > 0L && all(pt$arm[pt$variant != "F-L2d-U1"] == "default") && any(pt$variant == "F-L2d-U1"), sprintf("the probe holds %d rows: stored forms in the default arm and U1", nrow(pt)))
run_tab(tb("probe"), "karst", what = "the probe forecasts (rows that exist are not run again)")
pr <- function() { Sys.sleep(1.1); run_r(ms, "kn_l2d_a4c_fc_checks.R", c("probe", "--l2d-root", rel(root), "--stagec-root", rel(stagec), sacct("probe", nrow(pt))), SMALL, form) }
passed_p <- function() file.exists(file.path(root, "tables", "l2d_a4c_fc_probe.tsv"))
stop_p <- function(r, what) ok(r$status != 0L && !passed_p() && grepl("do not pass", r$out), paste("the probe does not pass:", what, if (!grepl("do not pass", r$out)) show_tail(r, 400L)))
pfile <- vapply(seq_len(nrow(pt)), function(i) fc_rec(root, pt$dataset_id[i], pt$arm[i], pt$variant[i]), "")
stop_p(without(pfile, pr()), "all forecast records away")
k <- which(pt$variant == "F-L2d-U3")[1L]
stop_p(with_rec(fit_rec(stagec, pt$dataset_id[k], "default", "L2d-U3"), function(x) { x$map$mean <- x$map$mean + 1e-6; x }, NULL, pr()), "a fit record that is not the one the forecast used")
x <- readRDS(fc_rec(root, pt$dataset_id[k], "default", "F-L2d-U3"))
ok(identical(x$fit_ids$sha256, sha(fit_rec(stagec, pt$dataset_id[k], "default", "L2d-U3"))), "a default-arm form forecast read stage C's fit")
r <- pr(); ok(r$status == 0L && passed_p(), paste("the probe passes", if (r$status) show_tail(r)))

# ---- 10. main forecasts, classification, the per-forecast checks -------------------------------------------------------------------------------------
note("== 10. main forecasts")
tt <- fct("main_forms"); tt$fit_ids[1L] <- sub("__L2d-[A-Za-z0-9]+$", "__default", tt$fit_ids[1L]); write_tsv(tt, file.path(ms, "stored", "bad_fit_id.tsv"))
r <- fc_run("stored/bad_fit_id.tsv", 1L, "karst"); ok(r$status != 0L && grepl("does not end in", r$out), "a row whose fit id ends otherwise is refused")
mm <- c(main_forms = "karst", main_alfak_dev = "alfak-dev", main_alfak_main = "alfak-main", main_neutral = "ref_neutral")
for (n in names(mm)) run_tab(tb(n), mm[[n]])
cls_fc <- function(n, state = NULL, exit = NULL, mem = "16G") {
  Sys.sleep(1.1); nt <- nrow(fct(n)); if (is.null(state)) state <- rep("COMPLETED", nt); if (is.null(exit)) exit <- rep("0:0", nt)
  run_r(ms, "kn_l2d_a4c_fc_checks.R", c("classify", "--l2d-root", rel(root), "--tasks", tb(n), "--stagec-root", rel(stagec), sacct(paste0("fc_", n), nt, state, exit, mem)), SMALL, form)
}
last_of <- function(tag, sub) { d <- file.path(root, "failed"); f <- sort(dir(d)[startsWith(dir(d), paste0("tasks_l2d_a4c_", tag, "__")) & endsWith(dir(d), sub)]); read_tsv(file.path(d, f[length(f)])) }
r <- cls_fc("main_forms"); ok(r$status == 0L && !grepl("STOP|PENDING", r$out), paste("classification of the main form forecasts: no stop, nothing pending", if (r$status) show_tail(r)))
mf <- fct("main_forms")
k <- which(mf$dataset_id == D[1L] & mf$arm == "oracle" & mf$variant == "F-L2d-U1"); st <- rep("COMPLETED", nrow(mf)); st[k] <- "FAILED"; ex <- rep("0:0", nrow(mf)); ex[k] <- "1:0"
r <- without(fc_rec(root, D[1L], "oracle", "F-L2d-U1"), cls_fc("main_forms", st, ex))
ok(r$status != 0L && grepl("STOP S-A4-6", r$out), "N2, forecasts: failed_crash with exit code 1 stops")
# N1: a fit that failed for good: its forecast is an outcome; before the fit's classification says so it is pending
st[k] <- "FAILED"; ex[k] <- "3:0"
gone <- c(fit_rec(root, D[1L], "oracle", "L2d-U1"), fc_rec(root, D[1L], "oracle", "F-L2d-U1"))
r <- without(gone, cls_fc("main_forms", st, ex)); y <- last_of("fc_main_forms", "__fc_rows.tsv")
ok(r$status != 0L && y$class[y$row_id == mf$row_id[k]] == "input_missing" && grepl("PENDING", r$out), paste("a missing new fit without a final fit classification stays pending; class", y$class[y$row_id == mf$row_id[k]], "state", y$file_state[y$row_id == mf$row_id[k]]))
oom <- rep("COMPLETED", nrow(mu)); oom[j] <- "OUT_OF_MEMORY"
r <- without(fit_rec(root, D[1L], "oracle", "L2d-U1"), cls_fit("main", "u1", state = oom, mem = "1000G"))
r <- without(gone, cls_fc("main_forms", st, ex)); y <- last_of("fc_main_forms", "__fc_rows.tsv")
ok(r$status == 0L && y$class[y$row_id == mf$row_id[k]] == "input_missing_fit_final" && !grepl("PENDING", r$out), paste("N1: once the fit's failure is final the forecast is an outcome", if (r$status) show_tail(r, 400L)))
# a missing STORED fit of stage C is never an outcome
r <- without(c(fit_rec(stagec, D[3L], "default", "L2d-U2"), fc_rec(root, D[3L], "default", "F-L2d-U2")), cls_fc("main_forms", { s <- rep("COMPLETED", nrow(mf)); s[mf$dataset_id == D[3L] & mf$variant == "F-L2d-U2"] <- "FAILED"; s },
                                                                                                           { s <- rep("0:0", nrow(mf)); s[mf$dataset_id == D[3L] & mf$variant == "F-L2d-U2"] <- "3:0"; s }))
ok(r$status != 0L && grepl("PENDING", r$out), "a missing stored fit of stage C stays pending")
for (n in names(mm)[-1L]) { r <- cls_fc(n); ok(r$status == 0L, paste("classification of", n, if (r$status) show_tail(r))) }
unlink(dir(file.path(root, "failed"), full.names = TRUE)[grepl("__fc_rows|__fit_rows", dir(file.path(root, "failed")))])   # the made-up failures of the tests above

note("== 11. per-forecast checks")
# a recorded engine error of one form forecast: an outcome, not a gap
invisible(edit_rec(fc_rec(root, D[6L], "default", "F-L2d-U3"), function(x) { x$status[] <- "engine error caught and recorded: made up"; x[c("engine", "replicates", "q")] <- list(NULL); x }))
set_run(fc_rec(root, D[6L], "default", "F-L2d-U3"), "message", "engine error caught and recorded: made up")
pf <- function(scope) { Sys.sleep(1.1); run_r(ms, "kn_l2d_a4c_fc_checks.R", c("perfc", "--l2d-root", rel(root), "--stagec-root", rel(stagec), "--scope", scope), SMALL, form) }
passed_f <- function(scope) file.exists(file.path(root, "tables", sprintf("l2d_a4c_fc_perfc_%s.tsv", scope)))
stopf <- function(r, pattern, what, scope = "all") ok(r$status != 0L && !passed_f(scope) && grepl(pattern, r$out), paste("check 3/4 stops:", what, if (!grepl(pattern, r$out)) show_tail(r, 500L)))
r <- pf("timing"); ok(r$status == 0L && passed_f("timing"), paste("the per-forecast checks of the timing scope pass", if (r$status) show_tail(r)))
all_rows <- do.call(rbind, lapply(c(names(tm), names(mm)), function(n) fct(n)))
files <- vapply(seq_len(nrow(all_rows)), function(i) fc_rec(root, all_rows$dataset_id[i], all_rows$arm[i], all_rows$variant[i], all_rows$method[i]), "")
stopf(pf_r <- without(files, pf("all")), "STOP", "all new forecast records away")
stopf(without(files[all_rows$method == "alfak-dev"], pf("all")), "not checked and no final failure|nothing was compared", "one member's records away (alfak-dev)")
stopf(without(files[all_rows$arm == "oracle"], pf("all")), "not checked and no final failure|nothing was compared", "one arm's records away (oracle)")
stopf(without(vapply(D, function(d) fc_rec(stagec, d, "oracle", "F-L2d-U0"), ""), pf("all")), "not checked and no final failure|nothing was compared", "stage C's stored default forecasts away")
stopf(without(vapply(D, function(d) fc_rec(stagec, d, "both", "none", "ref_true_landscape"), ""), pf("all")), "STOP", "the stored T records away")
m1 <- D[3L]
stopf(with_rec(fit_rec(root, m1, "oracle", "L2d-U1"), function(x) { x$extra$map_outside_Rd <- 2L; x }, NULL, pf("all")), "STOP S-A4-6", "a map with a karyotype outside R_d")
stopf(with_rec(fc_rec(root, m1, "oracle", "none", "ref_neutral"), off(1e-10), NULL, pf("all")), "STOP S-A4-2", "N's f0 off by 1e-10")
stopf(with_rec(fc_rec(root, m1, "default", "none", "ref_neutral"), function(x) { x$beta_forecast <- x$extra$beta_own; x }, NULL, pf("all")), "STOP S-A4-2", "a default-arm N forecast with the oracle's rate")
stopf(with_rec(fc_rec(root, m1, "default", "F-L2d-U2"), function(x) { x$engine$abm_seeds <- x$engine$abm_seeds + 1L; x }, NULL, pf("all")), "STOP S-A4-2", "a form forecast with other engine seeds than the default form's")
stopf(with_rec(fit_rec(stagec, m1, "default", "L2d-U2"), function(x) { x$extra$map_outside_Rd <- NULL; x }, NULL, pf("all")), "STOP S-A4-6", "a stored fit with a map and no map_outside_Rd")
lack <- function(why) function(x) { x[c("engine", "replicates", "q")] <- list(NULL); x$status[] <- why; x }
stopf(with_rec(fc_rec(root, m1, "default", "F-L2d-U2"), function(x) { x <- lack("fit has no map: no frequent karyotype")(x); x["map"] <- list(NULL); x }, NULL, pf("all")), "STOP S-A4-6", "one form without a map while the default form has one")
stopf(with_rec(fc_rec(root, m1, "default", "F-L2d-U0"), lack("no start cell on the map"), NULL, pf("all")), "STOP S-A4-6", "the default form without a start cell while the other forms have one")
r <- pf("all"); x <- if (passed_f("all")) tab("l2d_a4c_fc_perfc_counts_all.tsv") else NULL
ok(r$status == 0L && passed_f("all"), paste("the per-forecast checks of all scopes pass", if (r$status) show_tail(r)))
if (!is.null(x)) {
  ok(nrow(x) == 11L && all(as.integer(x$a_evaluated) > 0L) && all(x$empty == "FALSE") && all(as.integer(x$n_short) == 0L), "11 members x arms (7 of the forms, 4 of alfak), each with something compared, none short")
  print(x, row.names = FALSE)
  y <- tab("l2d_a4c_fc_perfc_all.tsv"); y <- y[y$state == "checked", ]
  kind <- function(d, m) unique(y$one_sided[y$dataset_id %in% d & y$method == m]); n_of <- function(d, m) sum(y$dataset_id %in% d & y$method == m)
  ok(n_of(D[2L], "alfak-dev") == 2L && n_of(D[2L], "alfak-main") == 2L && identical(kind(D[2L], "alfak-dev"), "recorded_outcome") && identical(kind(D[2L], "alfak-main"), "recorded_outcome"), "a missing map (alfak-dev) and no start cell (alfak-main) are recorded outcomes of the build")
  ok(n_of(D[c(1L, 4L)], "karst") > 0L && identical(kind(D[c(1L, 4L)], "karst"), "no_engine_both"), "a missing map and no start cell shared by the forms and the default pass")
  ok(n_of(D[c(1L, 4L)], "alfak-dev") > 0L && identical(kind(D[c(1L, 4L)], "alfak-dev"), "recorded_outcome"), "a default without a map or start cell beside an alfak forecast is a recorded outcome")
  ok(identical(y$one_sided[y$dataset_id == D[6L] & y$variant == "F-L2d-U3" & y$arm == "default"], "engine_error"), "the recorded engine error of one form is an outcome")
}
done_tests()
