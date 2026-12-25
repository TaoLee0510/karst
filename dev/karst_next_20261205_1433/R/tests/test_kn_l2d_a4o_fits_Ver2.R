# L2D-A4o fix1: Ver2 of test_kn_l2d_a4o_fits.R (sha256 ae8d719f4deadb36d6bcab40d4c794781abcbdc3509f91b429a86b00ac4ce5b3), step L2D_A4_1.2a_fix; changes against it are marked `L2D-A4o fix1`.
# test_kn_l2d_a4o_fits_Ver2.R -- the fit side of stage 1 of amendment 4 (line L2d, step 1.2 part a) on a synthetic mirror of the study: task tables (tasks, alfak), the fits of U1, U3, U4a, U4b with the real   # L2D-A4o fix1
# plug-in and the runner R/kn_run2_task.R on made-up data, the carry-over check, the classification and the refusals. Every mode runs in a fresh `Rscript --vanilla` process, as its job calls it.
#   Rscript R/tests/test_kn_l2d_a4o_fits_Ver2.R        (needs the library of the build, see R/tests/kn_l2d_a4o_test_mirror.R; keeps its mirror for test_kn_l2d_a4o_fc.R)   # L2D-A4o fix1
a_ <- commandArgs(FALSE)
source(file.path(dirname(normalizePath(sub("^--file=", "", a_[grep("^--file=", a_)]))), "kn_l2d_a4o_test_mirror.R"))

ms <- make_mirror("t_fits")
make_design_and_data(ms, low = "syn_ds_e")
p <- make_tables(ms)
rel <- function(f) sub(paste0(ms, "/"), "", f, fixed = TRUE)
root <- rel(p$root); small <- c("KN_L2D_TEST=1", "KN_L2D_TEST_SMALL=1")
targs <- function(mode, r = root, extra = character()) c(mode, "--l2d-root", r, "--s1-dir", rel(p$s1), "--baseline", rel(p$baseline), extra)

cat("== 1. the fit task tables\n")
r <- run_r(ms, "kn_l2d_a4o_tasks.R", targs("tasks", extra = c("--s3-dir", rel(p$s3))))
ok(r$status == 1L && grepl("counts differ from stage 4", r$out), "tasks without the test switch: the made-up frame fails the counts of stage 4 and of the pilot (stop)")
r <- run_r(ms, "kn_l2d_a4o_tasks.R", targs("tasks", "results_hpc/l2d/l2d_s6_20261220", c("--s3-dir", rel(p$s3))), env = small)
ok(r$status == 1L && grepl("not a label folder of stage 1 of amendment 4", r$out), "tasks: a label of another stage is refused")
r <- run_r(ms, "kn_l2d_a4o_tasks.R", targs("tasks", extra = c("--s3-dir", rel(p$s3), "--supersede")), env = small)
ok(r$status == 1L && grepl("refused", r$out), "tasks: --supersede is refused")
r <- run_r(ms, "kn_l2d_a4o_tasks.R", targs("tasks", extra = c("--s3-dir", rel(p$s3))), env = c(small, "KN_SUPERSEDE=1"))
ok(r$status == 1L && grepl("KN_SUPERSEDE", r$out), "tasks: KN_SUPERSEDE is refused")
r <- run_r(ms, "kn_l2d_a4o_tasks.R", targs("tasks", extra = c("--s3-dir", rel(p$s3))), env = small)
first <- file.path(root, "tables", "tasks_l2d_a4o_first.tsv"); rest <- file.path(root, "tables", "tasks_l2d_a4o_rest.tsv")
ok(r$status == 0L && file.exists(file.path(ms, first)) && file.exists(file.path(ms, rest)), paste("tasks: both tables written", if (r$status) show_tail(r) else ""))
tf <- read_tsv(file.path(ms, first)); tr <- read_tsv(file.path(ms, rest)); tb <- rbind(tf, tr)
ok(nrow(tf) == 12L && nrow(tr) == 24L && !anyDuplicated(tb$row_id), "3 pilot rows x 4 forms first, the other 6 rows x 4 forms after; 9 planned rows (both once at r1), no dropped and no sealed data set")
ok(setequal(tb$variant, c("L2d-U1", "L2d-U3", "L2d-U4a", "L2d-U4b")) && all(tb$seed_key == sprintf("fit|%s|karst|default", tb$dataset_id)) && all(tb$arm[tb$rate_id == "r1"] == "both"), "variants, the stored default fit's seed key, arm both at r1")
ok(all(tb$base_seed[tb$dataset_id == "syn_ds_a"] == "100000"), "a base seed of 100000 stays the text 100000")
ok(all(abs(as.numeric(tb$beta_fit) - ifelse(tb$arm == "oracle", as.numeric(tb$beta_own), 5e-5)) < 1e-15), "beta_fit: the own rate in the oracle arm, 5e-5 otherwise")
man <- read_tsv(file.path(ms, root, "tables", "run2_tables_manifest.tsv"))
ok(all(c(basename(first), basename(rest)) %in% basename(man$file[man$role == "output"])) && all(vapply(which(man$role == "output"), function(i) identical(sha(file.path(ms, root, man$file[i])), man$sha256[i]), NA)), "the manifest holds the sha256 of both tables")
r <- run_r(ms, "kn_l2d_a4o_tasks.R", targs("tasks", extra = c("--s3-dir", rel(p$s3))), env = small)
ok(r$status == 1L && grepl("exists already", r$out), "tasks: an existing table is never overwritten")

cat("== 2. the fits (real plug-in, runner R/kn_run2_task.R, library of the build)\n")
fenv <- fit_env(ms, p$root, "R/kn_l2d_a4o_plugins_Ver2.R")   # L2D-A4o fix1
r <- run_r(ms, "kn_run2_task.R", c(rest, "1"), fenv, form_lib(ms))
ok(r$status != 0L && grepl("gate_l2d_a4_own_fits.txt is not PASS", r$out), "a row of the second array without the carry-over gate is a defect")
ff <- run_table(ms, "kn_run2_task.R", first, fenv, form_lib(ms))
st <- vapply(ff, `[[`, 0L, "status")
ok(all(st == 0L), paste("the first array: 12 fit tasks exit 0", if (any(st != 0L)) show_tail(ff[[which(st != 0L)[1L]]]) else ""))
rec_of <- function(row, base = p$root) { f <- kn_run2_out_file(base, row); list(f = f, rec = if (file.exists(f)) readRDS(f) else NULL, run = if (file.exists(paste0(f, ".run.tsv"))) read_tsv(paste0(f, ".run.tsv")) else NULL) }
recs <- lapply(seq_len(nrow(tf)), function(i) rec_of(tf[i, ]))
ok(all(vapply(recs, function(z) identical(z$rec$status, "ok"), NA)), paste("every first-array record has status ok", paste(unique(vapply(recs, function(z) z$rec$message %||% "no record", "")), collapse = " / ")))
post <- vapply(recs, function(z) z$rec$extra$l2d$post_error %||% "no record", "")
ok(all(is.na(post)), paste("no post-fit error", paste(unique(post[!is.na(post)]), collapse = " / ")))
sok <- vapply(recs, function(z) isTRUE(z$rec$extra$l2d$structure_ok), NA)
ok(all(sok), paste("the structure check holds for every form (U1 included)", if (!all(sok)) paste(tf$variant[!sok], vapply(recs[!sok], function(z) paste(z$rec$extra$l2d$structure$item[!z$rec$extra$l2d$structure$pass], collapse = ","), ""), collapse = " ") else ""))
u1 <- recs[tf$variant == "L2d-U1"][[1L]]$rec
ok(identical(u1$extra$l2d$form, "U1") && identical(u1$extra$l2d$group, c(0L, rep(1L, 10L), 4L)) && identical(u1$extra$l2d$free_scale, c(TRUE, FALSE, FALSE, TRUE)) && identical(u1$extra$l2d$prior_mean, rep(log(0.01), 4L)) && is.na(u1$extra$l2d$share_preset),
   "U1: stage 3's settings (groups 0, 1 (2p times), 4; free TRUE FALSE FALSE TRUE; prior means log 0.01; no share)")
ok(all(vapply(recs, function(z) identical(z$rec$seed, z$rec$extra$fit_seed) && identical(z$rec$seed_key, sprintf("fit|%s|karst|default", z$rec$dataset_id)), NA)), "seed and seed key are the stored default fit's")
ok(all(vapply(recs, function(z) !is.null(z$rec$map) && identical(z$rec$extra$map_outside_Rd, 0L) && !is.null(z$rec$prediction), NA)), "a map, map_outside_Rd 0 and a prediction on the node file")
build <- recs[[1L]]$rec$extra$l2d$build_sha256
ok(identical(build, build_of(form_lib(ms))), "the record's build hash is the library's")
write_fit_gate(ms, build)
rr <- run_table(ms, "kn_run2_task.R", rest, fenv, form_lib(ms))
st <- vapply(rr, `[[`, 0L, "status")
ok(all(st == 0L), paste("the second array with the gate: 24 fit tasks exit 0", if (any(st != 0L)) show_tail(rr[[which(st != 0L)[1L]]]) else ""))
recs_r <- lapply(seq_len(nrow(tr)), function(i) rec_of(tr[i, ]))
low <- tr$dataset_id == "syn_ds_e"
ok(all(vapply(recs_r, function(z) identical(z$rec$status, "ok"), NA)) && all(vapply(recs_r[low], function(z) is.null(z$rec$map) && identical(z$rec$map_status, "none"), NA)), "every record ok; the data set with no frequent karyotype has a recorded missing map")
sealed_tab <- file.path(root, "tables", "tasks_sealed_probe.tsv"); x <- tf[1L, ]; x$dataset_id <- "syn_ds_sealed"; x$row_id <- kn_run2_fit_id("syn_ds_sealed", "karst", x$arm, x$variant); kn_run2_write_tsv_plain(x, file.path(ms, sealed_tab))
r <- run_r(ms, "kn_run2_task.R", c(sealed_tab, "1"), fenv, form_lib(ms))
ok(r$status != 0L && grepl("sealed", r$out), "a row naming a sealed data set is refused")

cat("== 3. the carry-over check\n")
s3 <- file.path(ms, "results_hpc", "l2d", "l2d_s3_20261218"); s6 <- file.path(ms, "results_hpc", "l2d", "l2d_s6_20261220")
stored_base <- function(v) if (v == "L2d-U1") s3 else s6
for (i in seq_len(nrow(tf))) { a <- kn_run2_out_file(p$root, tf[i, ]); b <- kn_run2_out_file(stored_base(tf$variant[i]), tf[i, ]); dir.create(dirname(b), recursive = TRUE, showWarnings = FALSE); file.copy(c(a, paste0(a, ".run.tsv")), c(b, paste0(b, ".run.tsv")), overwrite = TRUE) }
# change one stored record (its file, its run record's sha256 and node), run, restore
set_run <- function(f, item, value) { x <- read_tsv(paste0(f, ".run.tsv")); x$value[x$item == item] <- value; kn_run2_write_tsv_plain(x, paste0(f, ".run.tsv")) }
with_stored <- function(i, fn = identity, node = NULL, code) {
  f <- kn_run2_out_file(stored_base(tf$variant[i]), tf[i, ]); keep <- paste0(c(f, paste0(f, ".run.tsv")), ".keep")
  file.copy(c(f, paste0(f, ".run.tsv")), keep, overwrite = TRUE); on.exit({ file.copy(keep, c(f, paste0(f, ".run.tsv")), overwrite = TRUE); unlink(keep) })
  saveRDS(fn(readRDS(f)), f); set_run(f, "result_sha256", sha(f)); if (!is.null(node)) set_run(f, "node", node)
  code
}
here_node <- recs[[1L]]$run$value[recs[[1L]]$run$item == "node"]
kinds <- file.path(root, "tables", "kinds.tsv")
kn_run2_write_tsv_plain(data.frame(node = c(here_node, "nodeSame", "nodeOther", "nodeUnknown"), kind = c("K1", "K1", "K2", "unknown")), file.path(ms, kinds))
cargs <- function(mode, extra = character()) c(mode, "--l2d-root", root, "--s3-root", rel(s3), "--s6-root", rel(s6), extra)
carry <- function() run_r(ms, "kn_l2d_a4o_checks_Ver2.R", cargs("carryover", c("--node-kinds", kinds)), env = small, libs = form_lib(ms))   # L2D-A4o fix1
r <- run_r(ms, "kn_l2d_a4o_checks_Ver2.R", cargs("nodes"), env = small)   # L2D-A4o fix1
nf <- file.path(ms, root, "tables", "l2d_a4o_carry_nodes.tsv")
ok(r$status == 0L && file.exists(nf) && nrow(read_tsv(nf)) == 24L, paste("nodes: the node of every new and stored fit of the first array", if (r$status) show_tail(r) else ""))
r <- carry(); ct <- file.path(ms, root, "tables", "l2d_a4o_carryover.tsv")
ok(r$status == 0L && grepl("12 of 12 fits pass", r$out) && file.exists(ct), paste("carry-over: equal records pass", if (r$status) show_tail(r) else ""))
iu3 <- which(tf$variant == "L2d-U3")[1L]; iu1 <- which(tf$variant == "L2d-U1")[1L]
bump <- function(x) { x$map$mean[1L] <- x$map$mean[1L] + 1e-9; x }
r <- with_stored(iu3, bump, "nodeOther", carry())
ok(r$status == 0L && grepl("1 fit\\(s\\) pass within 1e-8 on another kind of node", r$out), paste("a map that differs by 1e-9 on another known kind passes", if (r$status) show_tail(r) else ""))
r <- with_stored(iu3, bump, "nodeSame", carry())
ok(r$status == 1L && grepl("STOP S-A4-2", r$out) && grepl("map", r$out), "the same difference on the same kind of node fails")
r <- with_stored(iu3, bump, "nodeUnknown", carry())
ok(r$status == 1L && grepl("STOP S-A4-2", r$out), "the same difference on an unknown kind fails")
r <- with_stored(iu3, function(x) { x$map$mean[1L] <- x$map$mean[1L] + 1e-7; x }, "nodeOther", carry())
ok(r$status == 1L, "a difference above 1e-8 fails on another kind too")
other_build <- paste(rep("0", 64L), collapse = "")
r <- with_stored(iu1, function(x) { x$extra$l2d$build_sha256 <- other_build; x$extra$build_sha256 <- other_build; x }, NULL, carry())
ok(r$status == 0L && grepl("12 of 12 fits pass", r$out), "a build hash that differs for U1 is left out (U1 moves to lib_l2d_form3)")
r <- with_stored(iu3, function(x) { x$extra$l2d$build_sha256 <- other_build; x }, NULL, carry())
ok(r$status == 1L && grepl("l2d_build_sha256", r$out), "a build hash that differs for U3 fails")
r <- with_stored(iu3, function(x) { x$seed <- x$seed + 1L; x }, NULL, carry())
ok(r$status == 1L && grepl("seed", r$out), "a seed that differs fails")
r <- with_stored(iu3, function(x) { x$prediction <- x$prediction[-1L, ]; x }, "nodeOther", carry())
ok(r$status == 1L, "a prediction with other rows fails on another kind too")
f1 <- kn_run2_out_file(s3, tf[iu1, ]); invisible(file.rename(f1, paste0(f1, ".gone")))
r <- carry(); ok(r$status == 1L && grepl("stored record missing", r$out), "a missing stored record fails"); invisible(file.rename(paste0(f1, ".gone"), f1))
r <- run_r(ms, "kn_l2d_a4o_checks_Ver2.R", cargs("carryover", c("--node-kinds", kinds, "--supersede")))   # L2D-A4o fix1
ok(r$status == 1L && grepl("refused", r$out), "carry-over: --supersede is refused")
r <- run_r(ms, "kn_l2d_a4o_checks_Ver2.R", c("nodes", "--l2d-root", root, "--s3-root", rel(s6), "--s6-root", rel(s6)))   # L2D-A4o fix1
ok(r$status == 1L && grepl("l2d_s3_20261218", r$out), "another folder in place of stage 3's is refused")

cat("== 4. the classification of a fit table\n")
jobs <- file.path(root, "tables", "jobs.txt"); states <- file.path(root, "tables", "states.txt")
write_slurm <- function(n, state = rep("COMPLETED", n), exit = rep("0:0", n)) { writeLines(sprintf("500_%d|%s|16G|%s", seq_len(n), state, exit), file.path(ms, states)); writeLines("500\t0\t1", file.path(ms, jobs)) }
classify <- function(tab) { Sys.sleep(1.1); run_r(ms, "kn_l2d_a4o_checks_Ver2.R", c("classify", "--l2d-root", root, "--tasks", tab, "--states", states, "--jobs", jobs), libs = form_lib(ms)) }   # L2D-A4o fix1
write_slurm(nrow(tf))
r <- classify(first)
ok(r$status == 0L && length(list.files(file.path(ms, root, "tables"), "^l2d_a4o_fit_shares__")) == 1L, paste("classify: every row completed", if (r$status) show_tail(r) else ""))
f <- kn_run2_out_file(p$root, tf[iu3, ]); keep <- paste0(f, ".run.tsv.keep"); invisible(file.copy(paste0(f, ".run.tsv"), keep))
set_run(f, "status", "error"); r <- classify(first)
ok(r$status == 0L && grepl("1 recorded outcomes", r$out), "classify: a recorded error is an outcome, not a failure")
invisible({ file.copy(keep, paste0(f, ".run.tsv"), overwrite = TRUE); file.rename(f, paste0(f, ".gone")); file.rename(paste0(f, ".run.tsv"), paste0(f, ".run.gone")) })
i <- as.integer(tf$task[iu3]); s <- rep("COMPLETED", nrow(tf)); e <- rep("0:0", nrow(tf)); s[i] <- "FAILED"; e[i] <- "1:0"; write_slurm(nrow(tf), s, e)
r <- classify(first)
ok(r$status == 1L && grepl("STOP S-A4-6", r$out) && grepl("L2d-U3", r$out), "classify: more than 5% final failures of one member stops")
s[i] <- "OUT_OF_MEMORY"; e[i] <- "0:125"; write_slurm(nrow(tf), s, e); r <- classify(first)
ok(r$status == 1L && grepl("PENDING", r$out) && !grepl("STOP S-A4-6", r$out), "classify: an out-of-memory row below the top tier is pending, not a failure")
invisible({ file.rename(paste0(f, ".gone"), f); file.rename(paste0(f, ".run.gone"), paste0(f, ".run.tsv")) }); write_slurm(nrow(tf))
orig <- readRDS(f); x <- orig; x$extra$map_outside_Rd <- 1L; saveRDS(x, f); r <- classify(first)
ok(r$status == 1L && grepl("STOP S-A4-6", r$out), "classify: a karyotype outside R_d stops"); saveRDS(orig, f); set_run(f, "result_sha256", sha(f))
ok(length(list.files(file.path(ms, root, "tables"), "^l2d_a4o_fit_shares__")) >= 4L, "every classification keeps its own files")

cat("== 5. the missing alfak rows of step 1.1 (a second mirror with tables only)\n")
ms0 <- ms
big <- data.frame(dataset_id = sprintf("syn_big_%02d", 1:12), group = rep(c("iso", "chr"), 6L), rate_id = rep(c("lit1", "lit2", "lit3", "r1"), 3L), base_seed = as.character(1:12), stringsAsFactors = FALSE)
ms <- make_mirror("t_alfak"); make_design_and_data(ms, frame = big[1:2, ]); unlink(file.path(ms, "design"), recursive = TRUE); make_design_and_data_ids <- NULL
d <- file.path(ms, "design", "tables"); dir.create(d, recursive = TRUE)
for (z in list(c("populations.tsv", "population_id"), c("datasets.tsv", "dataset_id"), c("datasets_bias.tsv", "bias_dataset_id"), c("landscapes.tsv", "landscape_id")))
  writeLines(c(paste0(z[2L], "\tsplit"), paste0(if (z[2L] == "dataset_id") big$dataset_id else paste0("syn_x_", z[2L]), "\tdevelopment"), paste0(if (z[2L] == "dataset_id") "syn_ds_sealed" else paste0("syn_s_", z[2L]), "\tsealed")), file.path(d, z[1L]))
p2 <- make_tables(ms, frame = big, pilot = c("syn_big_01 oracle", "syn_big_01 default"))
rel2 <- function(f) sub(paste0(ms, "/"), "", f, fixed = TRUE)
root2 <- rel2(p2$root); hdr <- "dataset_id\tgroup\trate_id\tarm\tmethod\tneed_fit\tneed_forecast"
alfak <- function(lines, r = root2) { writeLines(c(hdr, lines), p2$missing); run_r(ms, "kn_l2d_a4o_tasks.R", c("alfak", "--l2d-root", r, "--s1-dir", rel2(p2$s1), "--baseline", rel2(p2$baseline), "--missing", rel2(p2$missing)), env = small) }
ml <- function(i, arm, m, nf = "TRUE", nfc = "TRUE") sprintf("%s\t%s\t%s\t%s\t%s\t%s\t%s", big$dataset_id[i], big$group[i], big$rate_id[i], arm, m, nf, nfc)
r <- alfak(character(0))
ok(r$status == 0L && grepl("list of missing alfak rows is empty", r$out) && !length(list.files(file.path(ms, root2, "tables"), "alfak")), paste("an empty list passes cleanly: no table, said in the output", if (r$status) show_tail(r) else ""))
# 21 planned rows (9 lit data sets x 2 arms + 3 at r1): the limit is 2 rows of one build
r <- alfak(c(ml(1, "oracle", "alfak-dev"), ml(1, "default", "alfak-dev"), ml(2, "oracle", "alfak-dev")))
ok(r$status == 1L && grepl("S-A4-2", r$out) && grepl("more than 10%", r$out) && !length(list.files(file.path(ms, root2, "tables"), "alfak")), "more than 10% of a build's rows missing: refused, nothing made")
r <- alfak(c(ml(1, "oracle", "alfak-dev"), ml(4, "both", "alfak-dev"), ml(2, "default", "alfak-main"), ml(3, "default", "alfak-main", "FALSE", "TRUE")))
td <- file.path(ms, root2, "tables", "tasks_l2d_a4o_alfak_dev.tsv"); tm <- file.path(ms, root2, "tables", "tasks_l2d_a4o_alfak_main.tsv")
ok(r$status == 0L && file.exists(td) && file.exists(tm), paste("a few rows of both builds: two tables", if (r$status) show_tail(r) else ""))
a <- read_tsv(td); b <- read_tsv(tm)
ok(nrow(a) == 2L && nrow(b) == 1L && all(a$method == "alfak-dev") && all(b$method == "alfak-main") && setequal(a$arm, c("oracle", "both")) && all(c(a$variant, b$variant) == "default") && all(c(a$seed_key, b$seed_key) == sprintf("fit|%s|%s|default", c(a$dataset_id, b$dataset_id), c(a$method, b$method))),
   "a row with need_fit FALSE gets no fit; ids, arms, variant default and package E's seed keys")
ok(file.exists(file.path(ms, root2, "tables", "run2_alfak_manifest.tsv")), "the alfak manifest")
r <- alfak("syn_nobody\tiso\tlit1\toracle\talfak-dev\tTRUE\tTRUE", "results_hpc/l2d/l2d_a4own_20261224")
ok(r$status == 1L && grepl("not planned rows", r$out), "a listed row that is not a planned row is refused")
ms <- ms0
done_tests()
