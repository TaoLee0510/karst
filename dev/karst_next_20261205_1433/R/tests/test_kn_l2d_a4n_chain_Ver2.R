# test_kn_l2d_a4n_chain_Ver2.R -- (L2D-A4n fix1: Ver2 of test_kn_l2d_a4n_chain.R, with data sets that have a training day without cells, and the cases of the audit's findings) the whole chain of part b of step 3.1 (line L2d, Amendment 4) on a made-up mirror under the label of this step: tables, fits, classification, start check, T, reference check,
# N, forecasts, classification, per-forecast check, units, state count. Every script runs in a fresh `Rscript --vanilla` process as its job calls it. All data are synthetic. Each check is also run with
# its inputs taken away or changed: it must stop. Form fits are the made-up records of stage C's test builder (no lib_l2d_form3 here); alfak-dev fits are real (the installed alfakR); alfak-main records
# are made up from alfak-dev's (alfak-main cannot be fitted on the Mac). Every forecast is real.
#   Rscript --vanilla R/tests/test_kn_l2d_a4n_chain_Ver2.R [world tables fits fc checks units]    (default: all; a later section runs on the records that the earlier ones stored)
# KN_A4N_TEST_DEAD: the data-set numbers of the made-up world that die before their second training day (default 1,7: one of the first stage, one of the main stage; `none`: no such data set).   # L2D-A4n fix1
# Needs <scratch>/libs/lib_l2d_cpl_{code,rvsim} and the two code lists. One heavy R process at a time (the caller holds results_local/l2d_mac_r_lock).
local({
  a <- commandArgs(FALSE); source(file.path(dirname(normalizePath(sub("^--file=", "", a[grep("^--file=", a)]))), "kn_l2d_a4n_test_mirror_Ver2.R"), local = globalenv())
})
SECTIONS <- commandArgs(trailingOnly = TRUE); if (!length(SECTIONS)) SECTIONS <- c("world", "tables", "fits", "fc", "checks", "units")
ms <- if ("world" %in% SECTIONS) make_mirror() else normalizePath(mirror_dir())
load_world_code(ms)
root <- file.path(ms, "results_hpc", "l2d", LAB); rel <- function(p) sub(paste0("^", ms, "/"), "", p)
RL <- rel(root); TB <- file.path(root, "tables")
pin <- file.path(ms, "lib_alfak_dev_f93b2d2")
tab <- function(n) read_tsv(file.path(TB, n))
ft <- function(n) tab(sprintf("tasks_l2d_a4n_fit_%s.tsv", n)); ct <- function(n) tab(sprintf("tasks_l2d_a4n_fc_%s.tsv", n))
rec <- function(method, id, kind = "forecast") kn_run2_out_file(root, list(kind = kind, method = method, rate_id = "lit2", row_id = id))
fit_rec <- function(d, arm, v, method = "karst") rec(method, kn_run2_fit_id(d, method, arm, v), "fit")
fc_rec <- function(d, arm, v, method = "karst") rec(method, kn_run2_fc_id(d, method, arm, v))
FIT_TABLES <- c("first_forms", "first_u1", "first_alfak_dev", "first_alfak_main", "modes_forms", "main_forms", "main_u1", "main_alfak_dev", "main_alfak_main", "mainu4_forms")
FC_TABLES <- c("T", "N", "forms", "formsu4", "alfak_dev", "alfak_main")
sacct <- function(name, n, state = rep("COMPLETED", n), exit = rep("0:0", n)) {
  writeLines(sprintf("9001_%d|%s|16G|%s", seq_len(n), state, exit), file.path(ms, paste0(name, "_states.txt"))); writeLines("9001\t0\t1", file.path(ms, paste0(name, "_jobs.txt")))
  c("--states", paste0(name, "_states.txt"), "--jobs", paste0(name, "_jobs.txt"))
}
checks <- function(mode, extra = character()) { Sys.sleep(1.05); run_r(ms, "kn_l2d_a4n_checks_Ver2.R", c(mode, "--l2d-root", RL, extra), SMALL) }
classify <- function(kind, name, ...) {
  t <- if (kind == "fit") ft(name) else ct(name)
  checks(paste0(kind, "_classify"), c("--tasks", sprintf("%s/tables/tasks_l2d_a4n_%s_%s.tsv", RL, kind, name), sacct(paste0(kind, "_", name), nrow(t), ...)))
}
newest_end <- function(kind, name) { f <- sort(list.files(file.path(root, "failed"), pattern = sprintf("^tasks_l2d_a4n_%s_%s__[0-9]{8}T[0-9]{6}__%s_begin[.]txt$", kind, name, kind)), method = "radix")
  e <- file.path(root, "failed", sub("_begin[.]txt$", "_end.txt", f[length(f)])); if (file.exists(e)) readLines(e)[1L] else "unfinished" }
newest_dir <- function(base) { a <- sort(list.files(base), method = "radix"); file.path(base, a[length(a)]) }

# L2D-A4n fix1 (begin): the data sets without cells of the made-up world, read from the stored data sets
DEAD_SPEC <- Sys.getenv("KN_A4N_TEST_DEAD", "1,7")
DEAD_NO <- if (identical(DEAD_SPEC, "none")) integer(0) else as.integer(strsplit(DEAD_SPEC, ",", fixed = TRUE)[[1L]])
NO_CELLS <- "data set unusable: a training day has no cells"
dead_ids <- function() { d <- tab("l2d_a4n_datasets.tsv"); d$dataset_id[vapply(seq_len(nrow(d)), function(i) is.null(readRDS(file.path(root, "datasets", d$generator[i], paste0(d$dataset_id[i], ".rds")))$counts), NA)] }
has <- function(r, x) grepl(x, r$out, fixed = TRUE)
lines_of <- function(r, x) grep(x, strsplit(r$out, "\n", fixed = TRUE)[[1L]], value = TRUE, fixed = TRUE)
# L2D-A4n fix1 (end)

# ============================================================ world ===================================================================================================
if ("world" %in% SECTIONS) {
  note("== world")
  dir.create(root, recursive = TRUE, showWarnings = FALSE)
  w <- mirror_world(ms, ms, bases = BASES, special = stats::setNames(rep(list("dead"), length(DEAD_NO)), as.character(DEAD_NO)), designs = function(bi, cid) if (bi == 2L) integer(0) else 2L, label = LAB, forms = c("U0", "U1", "U2", "U3", "U4a", "U4b"))
  d <- w$ds
  ok(nrow(d) == 8L && all(d$generator == "abm_karst"), "the made-up world has 8 data sets of KARST's simulator")
  d$stage <- ifelse(as.character(d$base_seed) == as.character(BASES[1L]), "first", "main")
  d$group <- ifelse(grepl("-chr-x2$", d$condition_id), "cpl-chr", "cpl")
  d$cpl_level_id <- sub("^CPL-J3P4g-([a-z0-9]+).*$", "\\1", d$condition_id)
  write_tsv(d, file.path(TB, "l2d_a4n_datasets.tsv")); write_tsv(w$pops, file.path(TB, "l2d_a4n_populations.tsv"))
  # the 7 most frequent karyotypes of each made-up data set (seconds per fit and forecast), and the node files where the truth task of the real chain puts them
  for (i in seq_len(nrow(d))) {
    f <- file.path(root, "datasets", d$generator[i], paste0(d$dataset_id[i], ".rds")); x <- readRDS(f)
    if (is.null(x$counts)) next                                                                        # L2D-A4n fix1: no cells on a training day: no node file (the truth task writes none)
    keep <- sort(order(rowSums(x$counts), decreasing = TRUE, method = "radix")[1:7]); x$counts <- x$counts[keep, , drop = FALSE]; x$depth <- colSums(x$counts)
    stopifnot(all(x$depth > 0)); saveRDS(x, f); mw_runrec(f, "ok")
    write_tsv(data.frame(karyotype = rownames(x$counts)), file.path(root, "truths", d$generator[i], paste0(d$dataset_id[i], "__nodes.tsv")))
  }
  # the form fits of the builder (oracle arm): the fields the checks read, and the default arm as a shifted copy
  DEAD <- dead_ids()                                                                                    # L2D-A4n fix1 (begin)
  ok(length(DEAD) == length(DEAD_NO), sprintf("%d data set(s) of the made-up world have a training day without cells: %s", length(DEAD), paste(DEAD, collapse = ", ")))
  if (length(DEAD)) {
    t1 <- lapply(DEAD, function(id) { i <- match(id, d$dataset_id); readRDS(file.path(root, "truths", d$generator[i], paste0(id, "__truth.rds"))) })
    ok(all(vapply(t1, function(z) identical(z$status, "error") && is.null(z$truth) && identical(z$message, NO_CELLS), NA)) && !any(file.exists(file.path(root, "truths", d$generator[match(DEAD, d$dataset_id)], paste0(DEAD, "__nodes.tsv")))),
       "their truth records are `error` without a truth object, and they have no node file (as part a leaves them)")
    for (id in DEAD) for (fm in c("U0", "U1", "U2", "U3", "U4a", "U4b")) { f <- fit_rec(id, "oracle", paste0("L2d-", fm)); unlink(c(f, paste0(f, ".run.tsv"))) }   # the builder's made-up maps go: the runner records the outcome
  }                                                                                                     # L2D-A4n fix1 (end)
  for (id in setdiff(d$dataset_id, DEAD)) for (fm in c("U0", "U1", "U2", "U3", "U4a", "U4b")) {
    f <- fit_rec(id, "oracle", paste0("L2d-", fm))
    edit_rec(f, function(r) { r$extra$map_outside_Rd <- 0L; r$extra$l2d$objective <- 100; r$extra$l2d$structure_ok <- TRUE; r$extra$l2d$scale_dosage <- 0.3; r$extra$l2d$scale_step <- 0.2; r })
    copy_rec(f, fit_rec(id, "default", paste0("L2d-", fm)), function(r) { r$map$mean <- r$map$mean + 0.001; r })
  }
}

# ============================================================ tables ==================================================================================================
if ("tables" %in% SECTIONS) {
  note("== tables")
  targ <- function(r = RL) c("tables", "--l2d-root", r)
  run_tab <- function(r = RL, env = SMALL) run_r(ms, "kn_l2d_a4n_fit_tables_Ver2.R", targ(r), env)
  for (l in c("l2d_20261217b", "l2d_s3_20261218", "l2d_cpl_20261220", "l2d_a4cpl_20261223")) { r <- run_tab(file.path("results_hpc", "l2d", l)); ok(r$status != 0L && grepl("is not a label folder|refused", r$out), paste("the label of another stage is refused:", l)) }
  r <- run_tab(env = c(SMALL, "KN_SUPERSEDE=1")); ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "KN_SUPERSEDE is refused")
  r <- run_tab(env = character(0)); ok(r$status != 0L && grepl("expected", r$out) && !file.exists(file.path(TB, "tasks_l2d_a4n_manifest.tsv")), "without the test switches the made-up counts stop the table maker")
  d1 <- tab("l2d_a4n_datasets.tsv")[1L, ]; dsf <- file.path(root, "datasets", d1$generator, paste0(d1$dataset_id, ".rds"))
  r <- without(dsf, run_tab()); ok(r$status != 0L && grepl("lack their dataset file", r$out), "a data set without its file: stop")
  DEAD <- dead_ids(); d <- tab("l2d_a4n_datasets.tsv")                                                  # L2D-A4n fix1 (begin; M1): the stops first, each on the records that the run below passes
  nf <- function(id) { i <- match(id, d$dataset_id); file.path(root, "truths", d$generator[i], paste0(id, "__nodes.tsv")) }
  tr <- function(id) { i <- match(id, d$dataset_id); file.path(root, "truths", d$generator[i], paste0(id, "__truth.rds")) }
  no_man <- function() !file.exists(file.path(TB, "tasks_l2d_a4n_manifest.tsv"))
  u1 <- setdiff(d$dataset_id, DEAD)[1L]
  r <- without(nf(u1), run_tab()); ok(r$status != 0L && has(r, "lack their nodes file") && no_man(), "the node file of a data set with cells away: stop, as before")
  if (length(DEAD)) {
    r <- with_rec(tr(DEAD[1L]), function(z) { z$status <- "ok"; z }, run_tab()); ok(r$status != 0L && has(r, "its truth record is not `error` without a truth object") && no_man(), "a data set without cells whose truth record is not `error`: stop")
    r <- with_rec(tr(DEAD[1L]), function(z) { z$truth <- list(nodes = 1); z }, run_tab()); ok(r$status != 0L && has(r, "its truth record is not `error` without a truth object") && no_man(), "a data set without cells with a truth object: stop")
    write_tsv(data.frame(karyotype = "x"), nf(DEAD[1L])); r <- run_tab(); unlink(nf(DEAD[1L])); ok(r$status != 0L && has(r, "has a node file all the same") && no_man(), "a data set without cells with a node file: stop")
  }                                                                                                     # L2D-A4n fix1 (end)
  r <- run_tab(); ok(r$status == 0L, paste("the tables are made", if (r$status) show_tail(r)))
  local({ t <- ft("modes_forms"); want <- vapply(c("U4a", "U4b"), function(f) { x <- as.integer(t$task[t$variant == sprintf("L2d-%s-m4", f)]); if (length(x)) as.character(min(x)) else "none" }, "")   # L2D-A4n fix1
    ok(has(r, sprintf("first task of an m4 start in tasks_l2d_a4n_fit_modes_forms.tsv: U4a %s, U4b %s", want[[1L]], want[[2L]])), "the job names the first m4 task of each form") })
  ok(has(r, sprintf("data sets without cells on a training day: %d of 8", length(DEAD))), paste("the job says how many data sets are without cells (0 included):", paste(lines_of(r, "without cells on a training day:"), collapse = " / ")))   # L2D-A4n fix1
  un <- tab("l2d_a4n_unusable.tsv"); ok(nrow(un) == length(DEAD) && setequal(un$dataset_id, DEAD) && all(c("cause", "population_id", "level", "stage") %in% names(un)) && all(un$cause == NO_CELLS), "the list of them: one line each with its cause (header only when none)")   # L2D-A4n fix1
  n <- vapply(FIT_TABLES, function(x) nrow(ft(x)), 0L); note("fit rows: %s", paste(FIT_TABLES, n, collapse = ", "))
  ok(identical(unname(n[-5L]), c(40L, 8L, 8L, 8L, 24L, 8L, 8L, 8L, 16L)), "first: 4 data sets x 2 arms x (5 forms, U1, two alfak); main: x (3 forms, U1, two alfak, U4 two forms)")
  m <- vapply(FC_TABLES, function(x) nrow(ct(x)), 0L); ok(identical(unname(m), c(8L, 16L, 64L, 32L, 16L, 16L)), paste("forecast rows T N forms formsu4 alfak:", paste(m, collapse = " ")))
  links <- Sys.glob(file.path(root, "truths", "truth", "lit2", "*")); is_link <- nzchar(Sys.readlink(links))   # L2D-A4n fix1 (begin)
  ok(length(links) == 24L && sum(is_link) == 24L - length(DEAD), sprintf("%d links to truth records and node files, %d empty node tables", sum(is_link), sum(!is_link)))
  if (length(DEAD)) ok(setequal(basename(links[!is_link]), paste0(DEAD, "__nodes.tsv")) && all(vapply(links[!is_link], function(f) identical(readLines(f), "karyotype"), NA)), "the empty node tables hold the header only, at the linked place")
  man <- tab("tasks_l2d_a4n_manifest.tsv"); ok(sum(man$role == "output" & grepl("__nodes[.]tsv$", man$file)) == length(DEAD) && any(grepl("l2d_a4n_unusable[.]tsv$", man$file)), "the manifest lists the list and the empty node tables")   # L2D-A4n fix1 (end)
  r <- run_tab(); ok(r$status != 0L && grepl("the tables of this label are complete", r$out), "a second run on complete tables: refused")
  # a run that died before its manifests: run again; a changed table is a stop, not overwritten
  mans <- file.path(TB, c("tasks_l2d_a4n_manifest.tsv", "tasks_l2d_a4n_fc_manifest.tsv")); before <- vapply(mans, sha, "")
  unlink(mans); r <- run_tab(); ok(r$status == 0L && identical(vapply(mans, sha, ""), before), paste("a run that died (no manifests) is run again and gives the same manifests", if (r$status) show_tail(r)))
  unlink(mans); f <- file.path(TB, "tasks_l2d_a4n_fit_main_u1.tsv"); x <- readLines(f); writeLines(x[-length(x)], f)
  r <- run_tab(); ok(r$status != 0L && grepl("differs from what this run would write", r$out) && !file.exists(mans[1L]), "a partial table left behind: stop, nothing overwritten")
  unlink(f); r <- run_tab(); ok(r$status == 0L && identical(vapply(mans, sha, ""), before), "after it is taken away the run completes")
}

# ============================================================ fits, classification, start check ==========================================================================
if ("fits" %in% SECTIONS) {
  note("== fits")
  fit_env <- function(method, plugins) c("KN_RUN2_KIND=fit", paste0("KN_RUN2_METHOD=", method), paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_OUT=", root), paste0("KN_RUN2_DATASETS=", file.path(root, "datasets")),
                                         paste0("KN_RUN2_NODES=", file.path(root, "truths", "truth")), "KN_RUN2_REQUIRE_NODES=1")
  DEAD <- dead_ids()                                                                                    # L2D-A4n fix1 (begin; M1): the fit tasks of the data sets without cells go through the runner itself, in every fit table
  plug <- c(forms = "R/kn_l2d_s6_plugins_Ver2.R", u1 = "R/kn_l2d_a4o_plugins_Ver2.R", alfak_dev = "R/kn_e2_plugins.R", alfak_main = "R/kn_e2_plugins.R")
  meth <- c(forms = "karst", u1 = "karst", alfak_dev = "alfak-dev", alfak_main = "alfak-main")
  run_dead <- function(nm) {
    t <- ft(nm); member <- if (nm == "modes_forms") "forms" else sub("^(first|main|mainu4)_", "", nm); ix <- as.integer(t$task[t$dataset_id %in% DEAD])
    res <- lapply(ix, function(i) run_r(ms, "kn_run2_task.R", c(sprintf("%s/tables/tasks_l2d_a4n_fit_%s.tsv", RL, nm), as.character(i)), fit_env(meth[[member]], plug[[member]]), if (meth[[member]] == "karst") standin_karst(ms) else character(0)))
    if (any(vapply(res, `[[`, 0L, "status") != 0L)) note("  %s", show_tail(res[[which(vapply(res, `[[`, 0L, "status") != 0L)[1L]]]))
    u <- t[t$dataset_id %in% DEAD, , drop = FALSE]
    good <- all(vapply(res, `[[`, 0L, "status") == 0L) && all(vapply(seq_len(nrow(u)), function(i) { f <- fit_rec(u$dataset_id[i], u$arm[i], u$variant[i], u$method[i]); file.exists(f) && { z <- readRDS(f); identical(z$status, "error") && identical(z$message, NO_CELLS) && is.null(z$map) } }, NA))
    c(n = length(ix), good = good)
  }
  if (length(DEAD)) {
    f1 <- ft("first_forms"); i1 <- which(f1$dataset_id %in% DEAD)[1L]
    g <- file.path(root, "truths", "truth", "lit2", paste0(f1$dataset_id[i1], "__nodes.tsv"))
    r <- without(g, run_r(ms, "kn_run2_task.R", c(sprintf("%s/tables/tasks_l2d_a4n_fit_first_forms.tsv", RL), f1$task[i1]), fit_env("karst", plug[["forms"]]), standin_karst(ms)))
    ok(r$status == 3L && has(r, "the node file of a two-time-point data set is missing"), "without the empty node table the runner stops the fit for a missing input (exit 3): that is why the table is written")
    n_dead <- vapply(FIT_TABLES, function(nm) { z <- run_dead(nm); ok(z[["good"]] == 1, sprintf("%s: %d fit task(s) of data sets without cells run by the runner: exit 0, status error, the recorded cause", nm, z[["n"]])); z[["n"]] }, 0)
    note("fit tasks of data sets without cells: %d", sum(n_dead))
  }                                                                                                     # L2D-A4n fix1 (end)
  for (nm in c("first_alfak_dev", "main_alfak_dev")) {
    t <- ft(nm)
    t <- t[!(t$dataset_id %in% DEAD), , drop = FALSE]                                                    # L2D-A4n fix1: the ones without cells are done above
    res <- lapply(as.integer(t$task), function(i) run_r(ms, "kn_run2_task.R", c(sprintf("%s/tables/tasks_l2d_a4n_fit_%s.tsv", RL, nm), as.character(i)), fit_env("alfak-dev", "R/kn_e2_plugins.R")))
    files <- vapply(seq_len(nrow(t)), function(i) fit_rec(t$dataset_id[i], t$arm[i], t$variant[i], "alfak-dev"), "")
    good <- all(vapply(res, `[[`, 0L, "status") == 0L) && all(file.exists(files)) && all(vapply(files, function(f) identical(readRDS(f)$status, "ok"), NA))
    ok(good, sprintf("%s: %d real alfak-dev fits on the tables of this step, all ok %s", nm, nrow(t), if (!good) show_tail(res[[1L]]) else ""))
    for (i in seq_len(nrow(t))) { d <- t$dataset_id[i]; a <- t$arm[i]; edit_rec(files[i], function(r) { r$extra$map_outside_Rd <- 0L; r })
      copy_rec(files[i], fit_rec(d, a, "default", "alfak-main"), function(x) { x$method <- "alfak-main"; x$row_id <- x$fit_id <- kn_run2_fit_id(d, "alfak-main", a, "default"); x }) }
  }
  # the extra starts: made up from the standard fit of the same form
  t <- ft("modes_forms")
  for (i in which(!(t$dataset_id %in% DEAD))) { form <- sub("-m[1-4]$", "", t$variant[i]); copy_rec(fit_rec(t$dataset_id[i], "oracle", form), fit_rec(t$dataset_id[i], "oracle", t$variant[i])) }
  note("extra starts: %d", nrow(t))
  for (nm in FIT_TABLES) { r <- classify("fit", nm); t <- ft(nm); n <- sum(t$dataset_id %in% DEAD)
    ok(r$status == 0L && newest_end("fit", nm) == "PASS" && has(r, sprintf("%d row(s) expected as their recorded outcome, %d found, 0 without a completed record; 0 row(s) that do not fit", n, n)), paste("fit classification passes:", nm, sprintf("(without cells: %d expected, %d found)", n, n), if (r$status) show_tail(r, 400L))) }
  if (length(DEAD)) {                                                                                   # L2D-A4n fix1 (begin; M1)
    nm <- "first_forms"; t <- ft(nm); i <- which(t$dataset_id %in% DEAD)[1L]; j <- which(!(t$dataset_id %in% DEAD))[1L]
    fd <- fit_rec(t$dataset_id[i], t$arm[i], t$variant[i]); fu <- fit_rec(t$dataset_id[j], t$arm[j], t$variant[j])
    r <- with_rec(fd, function(z) { z$status <- "ok"; z$message <- ""; z }, { set_run(fd, "status", "ok"); classify("fit", nm) })
    ok(r$status == 1L && newest_end("fit", nm) == "STOP" && has(r, "do not agree with the list of data sets without cells"), "a fit record `ok` on a data set without cells: STOP")
    r <- with_rec(fu, function(z) { z$status <- "error"; z$message <- NO_CELLS; z$map <- NULL; z }, { set_run(fu, "status", "error"); set_run(fu, "message", NO_CELLS); classify("fit", nm) })
    ok(r$status == 1L && newest_end("fit", nm) == "STOP" && has(r, "do not agree with the list of data sets without cells"), "that outcome on a data set that is not listed: STOP")
    r <- without(fd, classify("fit", nm, state = rep("OUT_OF_MEMORY", nrow(t)))); ok(r$status == 1L && newest_end("fit", nm) != "PASS" && has(r, "1 without a completed record"), "the record of a data set without cells away: counted as expected and not found, not a pass")
    r <- classify("fit", nm); ok(r$status == 0L && newest_end("fit", nm) == "PASS", "with everything back: PASS")
    sh <- read_tsv(sort(Sys.glob(file.path(TB, sprintf("l2d_a4n_fit_shares__tasks_l2d_a4n_fit_%s__*.tsv", nm))), method = "radix", decreasing = TRUE)[1L])
    ok(sum(as.integer(sh$n_unusable_expected)) == sum(t$dataset_id %in% DEAD) && identical(sh$n_unusable_expected, sh$n_unusable), "the share table says expected and found per member and arm")
  }                                                                                                     # L2D-A4n fix1 (end)
  nm <- "main_u1"; t <- ft(nm); j <- which(!(t$dataset_id %in% DEAD))[1L]; f1 <- fit_rec(t$dataset_id[j], t$arm[j], t$variant[j])
  r <- without(f1, classify("fit", nm, state = rep("OUT_OF_MEMORY", nrow(t)))); ok(r$status == 1L && newest_end("fit", nm) %in% c("PENDING", "STOP"), "one record away (out of memory): not a pass, and the newest attempt says so")
  r <- classify("fit", nm); ok(r$status == 0L && newest_end("fit", nm) == "PASS", "the same table classified again: the newest attempt passes")
  files <- vapply(seq_len(nrow(t)), function(i) fit_rec(t$dataset_id[i], t$arm[i], t$variant[i]), "")
  r <- without(files, classify("fit", nm)); ok(r$status == 1L, "all records of a table away: not a pass"); r <- classify("fit", nm)
  note("== start check")
  r <- checks("start_check"); d <- newest_dir(file.path(TB, "l2d_a4n_start_check")); txt <- readLines(file.path(d, "start_check.txt"))
  ok(r$status == 0L && grepl("^NOTICE", txt[length(txt)]) && any(grepl("2 event-free data sets", txt)), paste("start check: exit 0, a notice (2 readings of 18 on the made-up world)", if (r$status) show_tail(r)))
  cnt <- read_tsv(file.path(d, "start_counts.tsv")); t <- ft("modes_forms")                             # L2D-A4n fix1 (begin; remark 1 and M1)
  first_free <- { z <- tab("l2d_a4n_datasets.tsv"); z$dataset_id[z$stage == "first" & z$group == "cpl"] }; nd <- sum(first_free %in% DEAD)
  ok(nrow(cnt) == 4L && sum(as.integer(cnt$planned)) == sum(t$dataset_id %in% first_free) && sum(as.integer(cnt$n_datasets_unusable)) == 2L * nd, "start counts: one line per form and level, planned starts as in the table, the data sets without cells counted")
  ok(identical(as.integer(cnt$planned), as.integer(cnt$recorded)) && all(as.integer(cnt$compared) + as.integer(cnt$not_compared) == as.integer(cnt$planned)) && all(as.integer(cnt$lower) + as.integer(cnt$not_lower) == as.integer(cnt$compared)), "planned = recorded; compared + not compared = planned; lower + not lower = compared")
  ok(all(as.integer(cnt$final_or_error) == as.integer(cnt$final_or_error_unusable)) && all(as.integer(cnt$compared)[as.integer(cnt$n_datasets_unusable) > 0L] == 0L), "a start of a data set without cells is a recorded error and is not compared: never `not lower`")
  ok(any(grepl(sprintf("data sets without cells on a training day among the 2: %d", nd), txt, fixed = TRUE)), "the check says how many of its data sets are without cells")
  for (l in grep("extra starts planned", txt, value = TRUE)[-1L]) note("  %s", l)
  su <- setdiff(first_free, DEAD)
  zero <- vapply(su, function(id) fit_rec(id, "oracle", "L2d-U4a"), "")
  keep <- paste0(c(zero, paste0(zero, ".run.tsv")), ".keep"); stopifnot(all(file.copy(c(zero, paste0(zero, ".run.tsv")), keep, overwrite = TRUE)))
  for (f in zero) edit_rec(f, function(z) { z$extra$l2d$objective <- NA_real_; z })
  r <- checks("start_check"); stopifnot(all(file.copy(keep, c(zero, paste0(zero, ".run.tsv")), overwrite = TRUE))); unlink(keep)
  ok(r$status == 1L && has(r, "no extra start could be compared with the standard start"), "no standard start value on a data set with cells: the check compared nothing and fails")   # L2D-A4n fix1 (end)
  t <- ft("modes_forms"); files <- vapply(seq_len(nrow(t)), function(i) fit_rec(t$dataset_id[i], "oracle", t$variant[i]), "")
  r <- without(files, checks("start_check")); ok(r$status == 1L && grepl("missing or unclassified", r$out), "start check with every extra start away: exit 1")
  r <- checks("start_check"); ok(r$status == 0L, "and again with them: exit 0")
}

# ============================================================ forecasts ===================================================================================================
fc_env <- function(method) c("KN_RUN2_KIND=forecast", paste0("KN_RUN2_METHOD=", method), "KN_RUN2_PLUGINS=R/kn_l2d_a4n_fc_plugins.R", paste0("KN_L2D_A4N_OUT=", root),
  if (method %in% c("ref_neutral", "ref_true_landscape")) c(paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim"))))
method_of <- c(T = "ref_true_landscape", N = "ref_neutral", forms = "karst", formsu4 = "karst", alfak_dev = "alfak-dev", alfak_main = "alfak-main")
run_fc <- function(name, tasks = NULL, env = fc_env(method_of[[name]]), libs = pin) {
  t <- ct(name); if (is.null(tasks)) tasks <- as.integer(t$task)
  lapply(tasks, function(i) run_r(ms, "kn_l2d_a4n_fc_task.R", c(sprintf("%s/tables/tasks_l2d_a4n_fc_%s.tsv", RL, name), as.character(i)), env, libs))
}
if ("fc" %in% SECTIONS) {
  note("== forecasts")
  # L2D-A4n fix1: the made-up data sets without cells have the form part a's tasks give them (log/L2D_A4_3.2a_recheck.md section 4)
  local({ d <- tab("l2d_a4n_datasets.tsv"); for (id in dead_ids()) { g <- d$generator[match(id, d$dataset_id)]; x <- readRDS(file.path(root, "datasets", g, paste0(id, ".rds"))); z <- readRDS(file.path(root, "truths", g, paste0(id, "__truth.rds")))
    ok(is.null(x$counts) && identical(x$scored_fit, FALSE) && length(x$scored_forecast) == 3L && !any(x$scored_forecast) && identical(z$status, "error") && identical(z$message, NO_CELLS) && "truth" %in% names(z) && is.null(z$truth) && !file.exists(file.path(root, "truths", g, paste0(id, "__nodes.tsv"))),
       paste("form of a data set without cells: counts NULL, not scored in any way, truth `error` with a NULL truth, no node file:", id)) } })
  r <- run_fc("forms", 1L, env = c(fc_env("karst"), "KN_SUPERSEDE=1"))[[1L]]; ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "KN_SUPERSEDE is refused (forecast task)")
  r <- run_fc("forms", 1L, env = sub(LAB, "l2d_cpl_20261220", fc_env("karst")))[[1L]]; ok(r$status != 0L && grepl("l2d_a4new", r$out), "another stage's label as the write folder is refused")
  r <- run_fc("forms", 1L, libs = c(pin, file.path(ms, "lib_l2d_form3")))[[1L]]; ok(r$status != 0L && grepl("stage library", r$out), "a stage library on the path of a forecast is refused")
  r <- classify("fc", "T", state = rep("PENDING", nrow(ct("T")))); ok(r$status == 1L && newest_end("fc", "T") == "PENDING", "T before its forecasts: classified as pending, not a pass")
  for (name in c("T", "N", "forms", "formsu4", "alfak_dev", "alfak_main")) {
    res <- run_fc(name); st <- vapply(res, `[[`, 0L, "status"); ok(length(st) > 0L && all(st == 0L), sprintf("%s: %d forecast(s) exit 0 %s", name, length(st), if (any(st != 0L)) show_tail(res[[which(st != 0L)[1L]]]) else ""))
    t <- ct(name); files <- vapply(seq_len(nrow(t)), function(i) rec(t$method[i], t$row_id[i]), ""); ok(all(file.exists(files)), paste(name, ": every record is there"))
    status <- vapply(files[file.exists(files)], function(f) as.character(readRDS(f)$status %||% readRDS(f)$run_status)[1L], "")
    note("%s statuses: %s", name, paste(names(table(status)), table(status), collapse = ", "))
  }
  tg <- ct("T"); DEAD <- dead_ids(); tfs <- file.path(root, "forecasts", "ref_true_landscape", "lit2", paste0(tg$dataset_id, "__fc_targets.rds"))   # L2D-A4n fix1 (begin; M1)
  ok(identical(file.exists(tfs), !(tg$dataset_id %in% DEAD)), "a target record for every data set with cells, none for a data set without")
  if (length(DEAD)) for (name in c("T", "N", "forms", "formsu4", "alfak_dev", "alfak_main")) {
    t <- ct(name); u <- t[t$dataset_id %in% DEAD, , drop = FALSE]
    good <- all(vapply(seq_len(nrow(u)), function(i) { z <- readRDS(rec(u$method[i], u$row_id[i])); identical(unique(as.character(unname(z$status))), NO_CELLS) && is.null(z$engine) && is.null(z$map) }, NA))
    ok(nrow(u) > 0L && good, sprintf("%s: %d forecast(s) of data sets without cells: the recorded cause at every horizon, no engine, no map", name, nrow(u)))
  }                                                                                                     # L2D-A4n fix1 (end)
}

# ============================================================ classification, per-forecast check, reference check =========================================================
if ("checks" %in% SECTIONS) {
  note("== fc classification")
  DEAD <- dead_ids()                                                                                    # L2D-A4n fix1 (begin)
  for (name in c("T", "N", "forms", "formsu4", "alfak_dev", "alfak_main")) { r <- classify("fc", name); t <- ct(name); n <- sum(t$dataset_id %in% DEAD)
    ok(r$status == 0L && newest_end("fc", name) == "PASS" && has(r, sprintf("%d row(s) expected as their recorded outcome, %d found, 0 without a completed record; 0 row(s) that do not fit", n, n)), paste("fc classification passes:", name, sprintf("(without cells: %d expected, %d found)", n, n), if (r$status) show_tail(r, 500L)))
    ea <- lines_of(r, "recorded engine errors"); ok(length(ea) == length(unique(paste(t$method, t$variant, t$arm))) && all(grepl("recorded engine errors 0 of", ea, fixed = TRUE)), sprintf("%s: the recorded engine errors are printed for every member and arm (%d lines, all 0)", name, length(ea)))
  }
  t <- ct("forms"); i <- which(t$variant == "F-L2d-U0" & !(t$dataset_id %in% DEAD))[1L]; f0 <- rec(t$method[i], t$row_id[i])
  r <- with_rec(f0, function(z) { z$status[] <- "engine error caught and recorded: made up"; z$run_status <- "error"; z$engine <- NULL; z }, { set_run(f0, "status", "error"); set_run(f0, "message", "engine error caught and recorded: made up"); classify("fc", "forms") })
  l <- lines_of(r, "recorded engine errors 1 of")
  ok(length(l) == 1L && grepl("F-L2d-U0", l, fixed = TRUE) && grepl(t$arm[i], l, fixed = TRUE), paste("an engine error of the default (U0) is printed plainly, with its arm:", paste(l, collapse = " ")))
  ok(r$status == 0L && newest_end("fc", "forms") == "PASS", "and is no new stop")
  if (length(DEAD)) {
    j <- which(t$dataset_id %in% DEAD)[1L]; fd <- rec(t$method[j], t$row_id[j])
    r <- with_rec(fd, identity, { set_run(fd, "message", "something else"); classify("fc", "forms") })
    ok(r$status == 1L && newest_end("fc", "forms") == "STOP" && has(r, "do not agree with the list"), "a forecast of a data set without cells that says something else: STOP")
  }
  r <- classify("fc", "forms"); ok(r$status == 0L && newest_end("fc", "forms") == "PASS", "with everything back: PASS")   # L2D-A4n fix1 (end)
  t <- ct("forms"); files <- vapply(seq_len(nrow(t)), function(i) rec(t$method[i], t$row_id[i]), "")
  r <- without(files, classify("fc", "forms", state = rep("FAILED", nrow(t)), exit = rep("1:0", nrow(t)))); ok(r$status == 1L && newest_end("fc", "forms") == "STOP", "all forms records away after crashes: STOP")
  r <- without(files[1L], classify("fc", "forms", state = rep("TIMEOUT", nrow(t)))); ok(r$status == 1L && newest_end("fc", "forms") != "PASS", "one record away: not a pass")
  # fix A1: a forecast that stopped for a missing input, whose fit is a final failure in a classification but has a completed record NOW, is not an outcome
  i <- which(t$variant == "F-L2d-U2" & t$arm == "oracle" & !(t$dataset_id %in% DEAD))[1L]; fid <- t$fit_ids[i]   # L2D-A4n fix1
  fakefit <- file.path(root, "failed", "tasks_l2d_a4n_fit_main_forms__20990101T000000__fit_rows.tsv")
  write_tsv(data.frame(row_id = fid, class = "failed_oom_top"), fakefit)
  r <- without(files[i], classify("fc", "forms", state = ifelse(seq_len(nrow(t)) == i, "FAILED", "COMPLETED"), exit = ifelse(seq_len(nrow(t)) == i, "3:0", "0:0")))
  rows <- read_tsv(sort(Sys.glob(file.path(root, "failed", "tasks_l2d_a4n_fc_forms__*__fc_rows.tsv")), method = "radix", decreasing = TRUE)[1L])
  ok(rows$fit_final[i] == "FALSE" && r$status == 1L, "A1: the fit has a completed record now: the forecast is not counted as an outcome through its fit")
  r <- without(c(files[i], rec("karst", fid, "fit")), classify("fc", "forms", state = ifelse(seq_len(nrow(t)) == i, "FAILED", "COMPLETED"), exit = ifelse(seq_len(nrow(t)) == i, "3:0", "0:0")))
  rows <- read_tsv(sort(Sys.glob(file.path(root, "failed", "tasks_l2d_a4n_fc_forms__*__fc_rows.tsv")), method = "radix", decreasing = TRUE)[1L])
  ok(rows$fit_final[i] == "TRUE", "the same fit without a completed record: an outcome through its fit")
  unlink(fakefit); r <- classify("fc", "forms"); ok(r$status == 0L, "classified again with everything in place: PASS")

  note("== per-forecast check")
  verdict <- function() { d <- newest_dir(file.path(TB, "l2d_a4n_fc_perfc")); f <- file.path(d, "verdict.txt"); if (file.exists(f)) readLines(f)[1L] else "unfinished" }
  perfc <- function() checks("perfc")
  r <- perfc(); ok(r$status == 0L && verdict() == "PASS", paste("per-forecast and neutral checks pass", if (r$status) show_tail(r, 1500L)))
  cnt <- read_tsv(file.path(newest_dir(file.path(TB, "l2d_a4n_fc_perfc")), "counts.tsv")); ok(nrow(cnt) == 16L && all(as.integer(cnt$n_expected) == 8L), "16 members x arms, 8 expected each")
  print(cnt[, c("member", "arm", "n_expected", "a_evaluated", "b_evaluated", "c_evaluated", "bT_evaluated", "n_self", "n_short", "n_unusable_expected", "n_unusable")], row.names = FALSE)
  ok(all(as.integer(cnt$n_unusable_expected) == length(DEAD)) && identical(cnt$n_unusable, cnt$n_unusable_expected), sprintf("per-forecast check: every member and arm: %d data set(s) without cells expected and %d found", length(DEAD), length(DEAD)))   # L2D-A4n fix1
  if (length(DEAD)) {                                                                                   # L2D-A4n fix1 (begin)
    ok(all(vapply(c("default", "oracle"), function(a) has(r, sprintf("neutral check, arm %s: data sets without cells on a training day: %d expected, %d found", a, length(DEAD), length(DEAD))), NA)), paste("neutral check: the data sets without cells, expected and found per arm:", paste(lines_of(r, "without cells"), collapse = " / ")))
    nr <- read_tsv(file.path(newest_dir(file.path(TB, "l2d_a4n_fc_perfc")), "ncheck.tsv")); ok(all(nr$outcome[nr$dataset_id %in% DEAD] == NO_CELLS), "their neutral rows are the recorded outcome")
    uf <- file.path(TB, "l2d_a4n_unusable.tsv"); keep <- readLines(uf); extra <- setdiff(tab("l2d_a4n_datasets.tsv")$dataset_id, DEAD)[1L]
    writeLines(c(keep, sub(DEAD[1L], extra, keep[grep(DEAD[1L], keep, fixed = TRUE)[1L]], fixed = TRUE)), uf); r <- perfc(); writeLines(keep, uf)
    ok(r$status == 1L && verdict() == "FAIL", "the list names a data set that has cells: the per-forecast check fails")
    r <- perfc(); ok(r$status == 0L && verdict() == "PASS", "with the list as written: PASS")
  }                                                                                                     # L2D-A4n fix1 (end)
  all_fc <- unlist(lapply(c("forms", "formsu4", "alfak_dev", "alfak_main"), function(n) { x <- ct(n); vapply(seq_len(nrow(x)), function(i) rec(x$method[i], x$row_id[i]), "") }))
  r <- without(all_fc, perfc()); ok(r$status == 1L && verdict() == "FAIL", "all forecasts away: the check stops")
  x <- ct("alfak_main"); r <- without(vapply(seq_len(nrow(x)), function(i) rec(x$method[i], x$row_id[i]), ""), perfc()); ok(r$status == 1L, "one member away (alfak-main): stops")
  f <- all_fc[grepl("__oracle__", basename(all_fc), fixed = TRUE)]; stopifnot(length(f) > 0L); r <- without(f, perfc()); ok(r$status == 1L, "one arm away (oracle): stops")
  x <- ct("N"); nf <- vapply(seq_len(nrow(x)), function(i) rec(x$method[i], x$row_id[i]), "")
  r <- without(nf, perfc()); ok(r$status == 1L && grepl("PENDING: 16 neutral", r$out), "every N away: pending, not a pass")
  r <- without(nf[x$arm == "default"], perfc()); ok(r$status == 1L && grepl("neutral check compared no forecast in arm.s.: default", r$out), "one arm of N away: stops")
  tg <- ct("T"); iu <- which(!(tg$dataset_id %in% DEAD))[1L]; t1 <- rec("ref_true_landscape", tg$row_id[iu])   # L2D-A4n fix1
  r <- without(t1, perfc()); ok(r$status == 1L && grepl("pending", r$out) && grepl("T has no completed record", r$out), "one T away: its N forecasts are pending and not an outcome; stop")
  r <- with_rec(rec("ref_neutral", x$row_id[which(!(x$dataset_id %in% DEAD))[1L]]), function(z) { z$map$mean <- z$map$mean + 0.01; z }, perfc()); ok(r$status == 1L && grepl("neutral forecast.s. fail the check", r$out), "a changed neutral map: stops")
  r <- perfc(); ok(r$status == 0L && verdict() == "PASS", "everything back: the newest attempt passes")

  note("== reference check")
  rc <- function(...) { Sys.sleep(1.05); run_r(ms, "kn_l2d_a4n_refcheck_Ver2.R", c("--l2d-root", RL, ...), SMALL) }
  rcv <- function() { d <- newest_dir(file.path(TB, "l2d_a4n_refcheck", "collect")); f <- if (length(d)) file.path(d, "verdict.txt") else ""; if (file.exists(f)) readLines(f)[1L] else "unfinished" }
  r <- rc("--collect"); ok(r$status != 0L && grepl("reading 1 of the reference check is missing", r$out), "collect before any reading: stops")
  r <- rc(); ok(r$status == 0L, paste("reading 1", if (r$status) show_tail(r)))
  r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS", paste("collect passes", if (r$status) show_tail(r)))
  ok(has(r, sprintf("data sets without cells on a training day: %d expected, %d read as not usable; populations without a usable data set: %d expected, %d read", length(DEAD), length(DEAD), length(DEAD), length(DEAD))), paste("collect says the data sets and populations without cells, expected and read:", paste(lines_of(r, "without cells"), collapse = " / ")))   # L2D-A4n fix1
  if (length(DEAD)) {                                                                                   # L2D-A4n fix1 (begin; M1)
    td <- rec("ref_true_landscape", tg$row_id[match(DEAD[1L], tg$dataset_id)])
    r <- without(td, rc()); ok(r$status == 1L && has(r, "a data set without cells does not fit"), "T of a data set without cells away: the reference check stops")
    r <- with_rec(td, function(z) { z$status[] <- "something else"; z }, rc()); ok(r$status == 1L && has(r, "a data set without cells does not fit"), "T of a data set without cells that says something else: stops")
    uf <- file.path(TB, "l2d_a4n_unusable.tsv"); keep <- readLines(uf); writeLines(keep[!grepl(DEAD[1L], keep, fixed = TRUE)], uf); r <- rc(); writeLines(keep, uf)
    ok(r$status == 1L && has(r, "a data set without cells does not fit"), "a data set without cells that the list does not name: stops")
    writeLines(c(keep, sub(DEAD[1L], tg$dataset_id[iu], keep[grep(DEAD[1L], keep, fixed = TRUE)[1L]], fixed = TRUE)), uf); r <- rc(); writeLines(keep, uf)
    ok(r$status == 1L && has(r, "listed as without cells on a training day, but the data set has counts"), "a listed data set that has counts: stops")
    r <- rc(); ok(r$status == 0L, "reading 1 again: no stop"); r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS", "and collect passes")
  }                                                                                                     # L2D-A4n fix1 (end)
  tf <- file.path(root, "forecasts", "ref_true_landscape", "lit2", paste0(tg$dataset_id[iu], "__fc_targets.rds"))
  keep <- paste0(tf, ".keep")
  change <- function(fn) { stopifnot(file.copy(tf, keep, overwrite = TRUE)); saveRDS(fn(readRDS(keep)), tf) }
  back <- function() { stopifnot(file.copy(keep, tf, overwrite = TRUE)); unlink(keep) }
  r <- without(vapply(tg$row_id, function(i) rec("ref_true_landscape", i), ""), rc()); ok(r$status == 1L && grepl("STOP S-A4-2", r$out), paste("all T records away: the reference check stops", if (r$status != 1L) show_tail(r)))
  r <- without(t1, rc()); ok(r$status == 1L && grepl("STOP S-A4-2", r$out), "one T record away (C4): stops")
  r <- rc("--collect"); ok(r$status == 1L && rcv() == "FAIL", "and collect on that reading stops: the older pass does not count")
  change(function(z) { z$ref_set$fitness <- z$ref_set$fitness + 1e-6; z }); r <- rc(); back()
  ok(r$status == 0L && has(r, "1 C1 row(s) need the kinds"), "a changed reference fitness (C1): not passed (the node kinds of that one row are asked for)")   # L2D-A4n fix1: the count, not the words of the summary line
  r <- rc("--collect"); ok(r$status == 1L && rcv() == "FAIL", "collect with a C1 row not passed: stops")
  change(function(z) { z$parent[1L] <- z$parent[1L] + 1; z }); r <- rc(); back()
  ok(r$status == 1L && grepl("STOP S-A4-2", r$out), paste("a changed target record (C3): stops", if (r$status != 1L) show_tail(r)))
  r <- rc(); ok(r$status == 0L, "reading 1 again with the records as they are"); r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS", "collect passes again: the newest attempt counts")
  d <- newest_dir(file.path(TB, "l2d_a4n_refcheck", "read")); unlink(file.path(d, "finished.txt"))
  r <- rc("--collect"); ok(r$status != 0L && grepl("did not finish", r$out), "an unfinished newest reading: collect stops instead of taking the older one")
  r <- rc(); r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS", "a further attempt completes it")
  # L2D-A4n fix1 (begin; M2): the count of reruns and the word STOP over the chain in force. In this block only, the mirror's COPIES of both versions of the check take a bound of 25 per cent (2 of 8; the study's is 2 per cent).
  note("== reruns of the node rule over the chain")
  set_pct <- function(pct) for (f in file.path(ms, "R", c("kn_l2d_a4n_refcheck_Ver2.R", "kn_l2d_a4n_refcheck.R"))) { z <- readLines(f); k <- grep("^KL2A4N_RC <- list", z); stopifnot(length(k) == 1L); z[k] <- sub("node_rerun_pct = [0-9]+L", sprintf("node_rerun_pct = %dL", pct), z[k]); writeLines(z, f) }
  writeLines(c("node\tkind", paste0(Sys.info()[["nodename"]], "\tkindB"), "mirrorA\tkindA"), file.path(ms, "kinds.txt"))
  uu <- tg$dataset_id[!(tg$dataset_id %in% DEAD)][1:3]
  tfu <- file.path(root, "forecasts", "ref_true_landscape", "lit2", paste0(uu, "__fc_targets.rds"))
  stopifnot(all(file.copy(tfu, paste0(tfu, ".orig"), overwrite = TRUE)))
  differ <- function(k) for (i in seq_along(tfu)) { z <- readRDS(paste0(tfu[i], ".orig")); if (i %in% k) z$ref_set$fitness <- z$ref_set$fitness + 1e-6; saveRDS(z, tfu[i]) }
  writeLines(uu, file.path(ms, "rows3.txt"))
  kinds_reading <- function(k) { differ(k); rc("--tag", "kinds", "--rows-file", "rows3.txt", "--node-kinds", "kinds.txt") }
  old_collect <- function() { Sys.sleep(1.05); run_r(ms, "kn_l2d_a4n_refcheck.R", c("--l2d-root", RL, "--collect"), SMALL) }
  set_pct(25L)
  # (1) --node-kinds on reading 1: the open rows of reading 1 are reruns although a later reading passes them
  differ(1L); r <- rc("--node-kinds", "kinds.txt"); ok(r$status == 0L && has(r, "1 need the evaluation"), paste("reading 1 with --node-kinds: one row open", if (r$status) show_tail(r)))
  r <- kinds_reading(integer(0)); ok(r$status == 0L, "the kinds reading passes the row")
  r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS" && has(r, "reruns of the node rule 1"), "collect: PASS with 1 rerun counted (the row was open in reading 1)")
  r <- old_collect(); ok(has(r, "reruns of the node rule 0"), "the first version counts 0 reruns on the same records")
  # (2) a repeated, smaller kinds reading does not lower the count: at the bound
  differ(1:3); r <- rc(); ok(r$status == 0L && has(r, "3 C1 row(s) need the kinds"), "reading 1 (a new chain) with three differences: kinds are asked for")
  r <- kinds_reading(1:2); ok(r$status == 0L && has(r, "2 need the evaluation"), "a kinds reading: two rows open (at the bound)")
  r <- kinds_reading(integer(0)); ok(r$status == 0L && has(r, "0 need the evaluation"), "the same kinds reading repeated: nothing open")
  r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS" && has(r, "reruns of the node rule 2"), "collect: PASS at the bound, both rows still counted")
  r <- old_collect(); ok(r$status == 0L && has(r, "reruns of the node rule 0"), "the first version counts 0 reruns on the same records")
  # (3) one above the bound, over readings
  r <- kinds_reading(3L); ok(r$status == 0L && has(r, "1 need the evaluation"), "one more kinds reading opens a third data set")
  r <- kinds_reading(integer(0)); ok(r$status == 0L, "and a further one passes it")
  r <- rc("--collect"); ok(r$status == 1L && rcv() == "FAIL" && has(r, "3 reruns, the bound of the node rule is 2"), "collect: FAIL one above the bound")
  r <- old_collect(); ok(r$status == 0L && has(r, "reruns of the node rule 0"), "the first version passes the same records with 0 reruns")
  # (4) a reading of the chain that ended with STOP makes collect fail, whatever comes after it
  differ(integer(0)); r <- rc(); ok(r$status == 0L, "reading 1 (a new chain): no stop"); r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS", "collect passes on it")
  ta <- rec("ref_true_landscape", tg$row_id[match(uu[1L], tg$dataset_id)])
  r <- without(ta, kinds_reading(integer(0))); ok(r$status == 1L && has(r, "STOP S-A4-2"), "a kinds reading with a T away: STOP")
  r <- kinds_reading(integer(0)); ok(r$status == 0L, "the next kinds reading passes")
  r <- rc("--collect"); ok(r$status == 1L && rcv() == "FAIL" && has(r, "ended with STOP"), "collect: FAIL, the STOP of the chain is not hidden")
  r <- old_collect(); ok(r$status == 0L, "the first version passes the same records (it hides the STOP)")
  r <- rc(); ok(r$status == 0L, "reading 1 again starts a new chain"); r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS" && has(r, "reruns of the node rule 0"), "collect passes on the new chain: the old chain does not count")
  stopifnot(all(file.copy(paste0(tfu, ".orig"), tfu, overwrite = TRUE))); unlink(paste0(tfu, ".orig"))
  set_pct(2L)
  # L2D-A4n fix1 (end)
  # the evaluation of the node rule: repeatable, one folder per attempt
  writeLines(tg$dataset_id[!(tg$dataset_id %in% DEAD)][1:2], file.path(ms, "rows.txt"))
  ev <- function() { Sys.sleep(1.05); run_r(ms, "kn_l2d_a4n_refcheck_Ver2.R", c("--l2d-root", RL, "--eval-only", "--rows-file", "rows.txt"), c(SMALL, paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim")))) }
  r1 <- ev(); r2 <- ev(); ok(r1$status == 0L && r2$status == 0L && length(list.files(file.path(root, "fc_check", "c1_eval"))) == 2L, paste("the evaluation twice: two attempt folders", if (r1$status) show_tail(r1)))
}

# ============================================================ units and state count ======================================================================================
if ("units" %in% SECTIONS) {
  note("== units")
  fs <- file.path(ms, "R", "kn_l2d_a4n_units_settings.R")
  write(c("KL2A4CU$levels <- c('str', 'm0p50')", "KL2A4CU$n_datasets <- 8L", "KL2A4CU$n_bases <- 2L", "KL2A4CU$n_rows <- 16L", "KL2A4CU$n_per_cell <- 2L", "KL2A4CU$n_bases_per_cell <- 2L"), fs, append = TRUE)
  mt <- function(env = character(0)) run_r(ms, "kn_l2d_a4n_units.R", c("make-tasks", "--l2d-root", RL), env)
  r <- mt("KN_SUPERSEDE=1"); ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "units table with KN_SUPERSEDE: refused")
  r <- run_r(ms, "kn_l2d_a4n_units.R", c("make-tasks", "--l2d-root", "results_hpc/l2d/l2d_a4cpl_20261223")); ok(r$status != 0L && grepl("must lie below", r$out), "units table under stage 2's label: refused")
  r <- mt(); ok(r$status == 0L && grepl("8 data sets, 0 of the hinge twin, 2 base seeds, 16", r$out), paste("the units table: 8 data sets, 2 bases, 16 (data set, arm) rows", if (r$status) show_tail(r)))
  r <- mt(); ok(r$status != 0L && grepl("exist already", r$out), "made once")
  uf <- file.path(TB, "tasks_l2d_a4n_units.tsv"); h <- sha(uf); unlink(file.path(TB, "tasks_l2d_a4n_units_manifest.tsv"))
  r <- mt(); ok(r$status == 0L && sha(uf) == h, "a run that died before the manifest is run again")
  code <- run_r(ms, "kn_l2d_a4n_units.R", "--code-hash"); HASH <- trimws(code$out); ok(code$status == 0L && grepl("^[0-9a-f]{64}$", HASH), paste("units code hash", HASH))
  e <- new.env(); for (f in c("kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4c_units_Ver2.R")) sys.source(file.path(ms, "R", f), envir = e); sys.source(file.path(ms, "R", "kn_l2d_a4n_units.R"), envir = e, keep.source = FALSE)
  files <- e$ka4u_code_files("units")
  writeLines(paste0(vapply(file.path(ms, files), sha, ""), "  ", files), file.path(root, "protocol_sha256_a4u_u1.txt"))
  ut <- tab("tasks_l2d_a4n_units.tsv")
  env <- c(paste0("KN_L2D_A4_OUT=", root), "KN_L2D_A4_UNITS_TAG=u1", "KN_L2D_A4_PROTOCOL=protocol_sha256_a4u_u1.txt")
  res <- lapply(as.integer(ut$task), function(i) run_r(ms, "kn_l2d_a4n_units.R", c(sprintf("%s/tables/tasks_l2d_a4n_units.tsv", RL), as.character(i)), env))
  st <- vapply(res, `[[`, 0L, "status"); ok(length(st) == 8L && all(st == 0L), paste("8 unit tasks exit 0", if (any(st != 0L)) show_tail(res[[which(st != 0L)[1L]]])))
  U <- lapply(list.files(file.path(root, "a4_units_u1", "lit2"), pattern = "[.]rds$", full.names = TRUE), readRDS)
  DEAD <- dead_ids()                                                                                    # L2D-A4n fix1
  note("fields of a unit record: %s", paste(names(U[[1L]]), collapse = ", "))
  uid <- vapply(U, function(z) as.character(z$dataset_id)[1L], ""); dz <- U[uid %in% DEAD]
  if (length(dz)) { note("unit record of a data set without cells:"); utils::str(dz[[1L]]$records[[1L]], max.level = 2L, list.len = 40L) }
  ok(length(U) == 8L && all(vapply(U, function(z) length(z$records) == 2L && all(vapply(z$records, function(q) all(q$checks$done) && is.null(q$item_s), NA)), NA)), "8 unit records, both arms, every member done, item S not asked")
  r <- run_r(ms, "kn_l2d_a4n_states.R", c("--l2d-root", RL, "--units-tag", "u1", "--table", sprintf("%s/tables/tasks_l2d_a4n_units.tsv", RL), "--states-tag", "s1"))
  ok(r$status == 0L, paste("the state count", if (r$status) show_tail(r)))
  if (length(DEAD)) {                                                                                   # L2D-A4n fix1 (begin; M1): a recorded outcome with a cause in the unit records and in the state count
    ds_of <- vapply(U, function(z) as.character(z$dataset_id)[1L], ""); recs <- function(k) unlist(lapply(U[k], `[[`, "records"), recursive = FALSE)
    d_ <- recs(ds_of %in% DEAD); l_ <- recs(!(ds_of %in% DEAD))
    ok(length(d_) == 2L * length(DEAD) && all(vapply(d_, function(q) nrow(q$members) > 0L && all(grepl("^no target record: data set unusable", q$members$status)) && !any(q$members$truth_valid %in% TRUE), NA)) && all(vapply(l_, function(q) any(q$members$truth_valid %in% TRUE), NA)),
       sprintf("the %d unit record(s) of data sets without cells: no horizon is valid and every one names the cause; the others have valid horizons", length(d_)))
    st <- readLines(file.path(root, "unit_states", "states_s1.txt")); w <- as.vector(outer(c("default", "oracle"), c("K0", "U1", "U2", "U3", "U4a", "U4b", "Am", "Ad", "N", "T"), function(a, m) sprintf("recorded outcome cannot_carry: arm %s member %s: %d record(s)", a, m, length(DEAD))))
    ok(all(w %in% st), "the state count names them: cannot_carry, per arm and member, as many as expected")
  }                                                                                                     # L2D-A4n fix1 (end)
}
done_tests()
