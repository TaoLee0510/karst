# test_kn_l2d_a4c_units.R -- part b of step 2.1 of line L2d, amendment 4 (L2D_A4_2.1b): the units table, the unit step, the rows files, the unit states, and the unchanged Ver3 scorer on what they write.
# SYNTHETIC data only. Every mode runs in a fresh `Rscript --vanilla` process past its first input.
#   Rscript R/tests/test_kn_l2d_a4c_units.R      (KN_L2D_A4C_SECTIONS=1,2,... runs some sections, section 2 is the mirror the later ones use; KN_L2D_A4C_SCRATCH names the scratch folder)
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
Sys.unsetenv(c("KN_CODE_HASH", "KN_SUPERSEDE", "KN_L2D_CPL_ROOT", "KN_L2D_A4_OUT", "KN_L2D_TEST", "KN_L2D_TEST_SMALL", "KN_MEM_TIER"))
SCR <- Sys.getenv("KN_L2D_A4C_SCRATCH", file.path(study, "results_local", "l2d_a4c_units_dev", "test"))
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_A4C_SECTIONS", "1,2,3,4,5,6,7"), ",", fixed = TRUE)[[1L]])
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
took <- function(what, t0) cat(sprintf("(%s: %.0f s)\n", what, as.numeric(difftime(Sys.time(), t0, units = "secs"))))

suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4_units_own_Ver2.R", "kn_l2d_a4_score_lib_Ver3.R")) source(file.path(study, "R", f))
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- .ksg_build
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)
source(file.path(here, "l2d_a4_fixtures_Ver3.R"))
source(file.path(here, "l2d_a4c_units_fixtures.R"))
load_env <- function(files, dir = study, parent = globalenv()) { e <- new.env(parent = parent); for (f in files) sys.source(file.path(dir, "R", f), envir = e); e }
cu <- load_env(c("kn_l2d_a4c_units_settings.R", "kn_l2d_a4c_units.R"))
cr <- load_env(c("kn_l2d_a4c_units_settings.R", "kn_l2d_a4c_units.R", "kn_l2d_a4c_rows.R"))
cs <- load_env("kn_l2d_a4_unit_states.R")
CODE_FILES <- unique(c(cu$ka4u_code_files("units"), cu$ka4u_code_files("rows"), "R/kn_l2d_a4_unit_states.R", "R/kn_l2d_a4_units_own_Ver2.R", "R/kn_l2d_a4_score_lib_Ver3.R", ka4u_code_files("score")))
OLD_BASES <- 500001:500015; NEW_BASES <- 510001:510010
MS <- file.path(SCR, "mirror")

# ============================================================ 1: the pure rules ===========================================================================================
if (1L %in% sections) {
cat("== 1. the units table and its counts; where each record lies ==\n")
full <- source_table(cframe(OLD_BASES, per = 12L))
u <- cu$kl2c_units_table(full)
ok(nrow(u) == 1980L && sum(u$twin == "yes") == 180L && length(unique(u$base_seed)) == 15L && sum(lengths(strsplit(u$arms, ";", fixed = TRUE))) == 3960L && !anyDuplicated(u$row_id), "1,980 data sets, 180 of the twin, 15 bases, 3,960 (data set, arm) rows")
ok(identical(u$level, sub("^.*__CPL-J3P4g-([^-_]+).*$", "\\1", u$dataset_id)) && identical(u$event == "yes", grepl("-chr-x2__", u$dataset_id, fixed = TRUE)) && all(u$arms == "default;oracle") && all(u$seeds == "old") &&
   identical(u$group, ifelse(u$twin == "yes", "cpl-hng", ifelse(u$event == "yes", "cpl-chr", "cpl"))), "level, event, twin and group are those of the condition id, row by row")
ok(identical(u[order(u$dataset_id), ], cu$kl2c_units_table(full[sample(nrow(full)), ])[order(u$dataset_id), ]), "rows are joined by id: a shuffled source table gives the same table")
refused <- function(x, pattern, msg) ok(grepl(pattern, err_msg(cu$kl2c_units_table(x))), msg)
refused(full[-1L, ], "data sets: 1979, the frame has 1980", "1,979 data sets: refused")
b <- full; k <- b$base_seed == "500015"; b$base_seed[k] <- "500014"
refused(b, "base seeds: 14, the frame has 15", "a base too few: refused")
tw <- full; i <- which(tw$level == "hng")[1L]; j <- which(tw$level == "str" & !tw$event)[1L]; extra <- tw[j, ]; extra$dataset_id <- paste0(extra$dataset_id, "__x")
refused(rbind(tw[-i, ], extra), "data sets of the hinge twin: 179, the frame has 180", "a twin row lost (the total kept): refused")
lv <- full; lv$condition_id[1L] <- "CPL-J3P4g-p0p50"; lv$dataset_id[1L] <- "x__CPL-J3P4g-p0p50__y"
refused(lv, "level id that is not known", "a level id that is not known: refused")
refused(transform(full, level = ifelse(seq_along(level) == 1L, "m0p50", level)), "level is not its condition id", "a source level that is not the condition id's: refused")
refused(rbind(full[-1L, ], full[2L, ]), "twice in the source table", "a data set twice: refused")
refused(transform(full, rate_id = ifelse(seq_along(rate_id) == 1L, "lit1", rate_id)), "another rate", "another rate: refused")
ok(identical(cu$kl2c_due("default", "old"), "T") && identical(cu$kl2c_due("oracle", "old"), c("K0", "U2", "U3", "U4a", "U4b", "T")) && !length(cu$kl2c_due("oracle", "new")) && !length(cu$kl2c_due("default", "new")), "the stored score due: oracle six, default T, new seeds none")
o <- cu$kl2c_where("oracle", "/new", "/c", "old"); d <- cu$kl2c_where("default", "/new", "/c", "old"); n <- cu$kl2c_where("oracle", "/new", "/c", "new")
at_c <- function(w, part) names(w[[part]])[vapply(w[[part]], identical, NA, "/c")]
ok(setequal(at_c(o, "recs"), c("U0r", "U2", "U3", "U4a", "U4b", "T")) && setequal(at_c(d, "recs"), "T") && setequal(at_c(o, "fits"), c("default", "U2", "U3", "U4a", "U4b")) && setequal(at_c(d, "fits"), at_c(o, "fits")) &&
   o$t == "/c" && !length(at_c(n, "recs")) && !length(at_c(n, "fits")) && n$t == "/new" && is.null(o$recs$K0), "where each record and fit lies, both arms; new seeds: everything under the new label")
}

# ============================================================ 2: the mirror: units table and unit tasks ====================================================================
FR <- cframe(OLD_BASES)
pick <- function(level, event, base = 500001L) FR$d[FR$level == level & FR$event == event & FR$base == base]
S_FC <- pick("p0p00", "no"); S_FIT <- pick("p0p00", "yes"); S_NEW <- pick("m0p50", "no", 500002L); S_NOMAP <- pick("str", "no"); S_START <- pick("str", "yes"); S_ENG <- pick("m0p50", "no", 500003L)
SPECIAL <- stats::setNames(list(list(oracle = list(absent = "U3")), list(default = list(absent = "U2", nofit = "U2")), list(oracle = list(absent = "U1")),
                                list(oracle = list(nomap = "U2", nostart = "Ad")), list(default = list(nostart = "Am")), list(oracle = list(engine26 = "U1"))), c(S_FC, S_FIT, S_NEW, S_NOMAP, S_START, S_ENG))
SMALL <- c("KL2A4CU$n_datasets <- 165L", "KL2A4CU$n_twin <- 15L", "KL2A4CU$n_rows <- 330L", "KL2A4CU$n_per_cell <- 15L")
UT <- "results_hpc/l2d/%s/tables/tasks_l2d_a4c_units.tsv"
units_env <- function(ms) load_env(c("kn_l2d_a4c_units_settings.R", "kn_l2d_a4c_units.R"), dir = ms)
protocol <- function(ms, label, tag = "u1") { f <- file.path(l2d_of(ms, label), sprintf("protocol_sha256_a4u_%s.txt", tag)); p <- cu$ka4u_code_files("units"); writeLines(paste0(vapply(file.path(ms, p), sha_f, ""), "  ", p), f); f }
unit_env_vars <- function(ms, label) c(paste0("KN_L2D_A4_OUT=", l2d_of(ms, label)), "KN_L2D_A4_UNITS_TAG=u1", "KN_L2D_A4_PROTOCOL=protocol_sha256_a4u_u1.txt")
unit_file <- function(ms, label, d) ka4u_units_file(l2d_of(ms, label), "u1", "lit2", paste0(d, "__l2d_a4c_units"))
# all rows of a units table through the unit step's own row function in this process (the first ones were run as fresh processes and are then found complete)
run_all <- function(ms, label, cm, hash) {
  tab <- cm$ka4u_read_task_table(file.path(ms, sprintf(UT, label))); n <- length(cm$ka4u_code_files("units"))
  utils::capture.output(for (i in seq_len(nrow(tab))) cm$kl2c_run_row(tab[i, ], l2d_of(ms, label), l2d_of(ms, SC_LABEL), "u1", hash, n, "tasks_l2d_a4c_units.tsv", tab$task[i]))
}
if (2L %in% sections) {
cat("== 2. the mirror: make-tasks and the unit tasks in fresh processes; every record from its right place ==\n")
t0 <- Sys.time()
mk_mirror_c(MS, study, CODE_FILES)
write_source(l2d_of(MS, SC_LABEL), source_table(cframe(OLD_BASES, per = 12L)))
dir.create(l2d_of(MS, NEW_LABEL), recursive = TRUE, showWarnings = FALSE)
mt <- function(env = character(0)) fresh(MS, "kn_l2d_a4c_units.R", c("make-tasks", "--l2d-root", file.path("results_hpc", "l2d", NEW_LABEL)), env)
r <- mt(); ok(r$status == 0L && grepl("1980 data sets, 180 of the hinge twin, 15 base seeds, 3960", r$out), "make-tasks, fresh process, on a full source table: 1980, 180, 15, 3960"); if (r$status) cat(r$out, "\n")
tabf <- file.path(MS, sprintf(UT, NEW_LABEL)); mf <- file.path(dirname(tabf), "tasks_l2d_a4c_units_manifest.tsv")
x <- utils::read.delim(tabf, colClasses = "character"); m <- utils::read.delim(mf, colClasses = "character")
ok(nrow(x) == 1980L && all(c("dataset_id", "rate_id", "arms", "base_seed", "level", "event", "seeds", "row_id", "split") %in% names(x)) && m$file[m$role == "tasks"] == "1980" && m$sha256[m$role == "output"] == sha_f(tabf), "the units table holds contract point 3's columns; its manifest holds sha and task count")
r <- mt(); ok(r$status != 0L && grepl("exists already", r$out), "make-tasks again: refused, never overwritten")
unlink(c(tabf, mf))
r <- mt("KN_SUPERSEDE=1"); ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out) && !file.exists(tabf), "make-tasks with KN_SUPERSEDE: refused")
full <- source_table(cframe(OLD_BASES, per = 12L))
s1 <- full; s1$dataset_id[1L] <- "syn_sealed_dataset_id"; write_source(l2d_of(MS, SC_LABEL), s1)
r <- mt(); ok(r$status == 5L && !file.exists(tabf), "a sealed id in a row labelled development: the guard's refusal, exit 5"); if (r$status != 5L) cat(r$out, "\n")
s2 <- full; s2$split[1L] <- "sealed"; write_source(l2d_of(MS, SC_LABEL), s2)
r <- mt(); ok(r$status != 0L && grepl("data sets: 1979", r$out) && !file.exists(tabf), "a row labelled sealed is dropped by the guard and the count refuses it")
write_source(l2d_of(MS, SC_LABEL), full); wtab(transform(full, n_tp = 4L), file.path(l2d_of(MS, SC_LABEL), "tables", "tasks_l2d_cpl_fc_units.tsv"))
r <- mt(); ok(r$status != 0L && grepl("differs from its manifest", r$out) && !file.exists(tabf), "a source table that differs from stage C's manifest: refused")
# the small frame for the rest (the mirror's settings only): one data set per base and cell
write(SMALL, file.path(MS, "R", "kn_l2d_a4c_units_settings.R"), append = TRUE)
write_source(l2d_of(MS, SC_LABEL), source_table(FR))
r <- mt(); ok(r$status == 0L && grepl("165 data sets, 15 of the hinge twin", r$out), "make-tasks on the small frame"); if (r$status) cat(r$out, "\n")
cm <- units_env(MS)
REG <- lapply(seq_len(nrow(FR)), function(i) write_ds(FR[i, ], MS, cm$kl2c_where, NEW_LABEL, "old", SPECIAL[[FR$d[i]]] %||% list())); names(REG) <- FR$d
took("the made-up stage C and new label", t0); t0 <- Sys.time()
HASH <- cm$ka4u_code_hash(MS, "units")
h <- fresh(MS, "kn_l2d_a4c_units.R", "--code-hash"); ok(h$status == 0L && identical(trimws(h$out), HASH), "--code-hash in a fresh process")
prot <- protocol(MS, NEW_LABEL)
tab <- cm$ka4u_read_task_table(tabf)
task_of <- function(d) tab$task[tab$dataset_id == d]
one_task <- function(n, env = unit_env_vars(MS, NEW_LABEL)) fresh(MS, "kn_l2d_a4c_units.R", c(sprintf(UT, NEW_LABEL), n), env)
rs <- lapply(c(S_FC, S_FIT, S_NOMAP, S_START), function(d) one_task(task_of(d)))
ok(all(vapply(rs, function(z) z$status == 0L, NA)), "unit tasks in fresh processes (a missing record, a missing fit, no map, no start cell): exit 0"); for (z in rs) if (z$status) cat(z$out, "\n")
r <- one_task(task_of(S_FC)); ok(r$status == 0L && grepl("EXISTS, not rerun", r$out), "the same task again: the record verifies and is not rewritten")
r <- one_task(nrow(tab) + 1L); ok(r$status != 0L && grepl("not exactly one development row", r$out), "a task number outside the table: refused")
r <- one_task(1L, c(unit_env_vars(MS, NEW_LABEL), "KN_SUPERSEDE=1")); ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "a unit task with KN_SUPERSEDE: refused")
r <- one_task(1L, c(paste0("KN_L2D_A4_OUT=", l2d_of(MS, SC_LABEL)), "KN_L2D_A4_UNITS_TAG=u1", "KN_L2D_A4_PROTOCOL=protocol_sha256_a4u_u1.txt"))
ok(r$status != 0L && grepl("l2d_a4cpl_<date>", r$out) && !dir.exists(file.path(l2d_of(MS, SC_LABEL), "a4_units_u1")), "stage C's label as the write folder: refused, nothing written below it")
for (bad in c("l2d_a4own_20261224", "l2d_cpl_20261221")) { r <- one_task(1L, c(paste0("KN_L2D_A4_OUT=", l2d_of(MS, bad)), "KN_L2D_A4_UNITS_TAG=u1", "KN_L2D_A4_PROTOCOL=protocol_sha256_a4u_u1.txt")); ok(r$status != 0L && grepl("l2d_a4cpl_<date>", r$out), paste("the label", bad, "for the unit step: refused")) }
file.rename(prot, paste0(prot, ".bak")); r <- one_task(1L); ok(r$status != 0L && grepl("protocol hash file .* does not exist", r$out), "no protocol file: no task starts")
ln <- readLines(paste0(prot, ".bak")); writeLines(sub("^[0-9a-f]{4}", "0000", ln), prot); r <- one_task(1L); ok(r$status != 0L && grepl("differs from the protocol file", r$out), "a changed protocol file: refused")
file.rename(paste0(prot, ".bak"), prot)
took("fresh unit tasks", t0); t0 <- Sys.time()
run_all(MS, NEW_LABEL, cm, HASH)
took("all unit rows", t0)
U <- lapply(stats::setNames(nm = FR$d), function(d) readRDS(unit_file(MS, NEW_LABEL, d)))
ok(length(U) == 165L && all(vapply(U, function(z) identical(z$code_hash, HASH) && length(z$records) == 2L, NA)), "165 unit records, both arms")
# every record from the right place: the sha256 of every input is that of the file at its right place, and no decoy was read
keys <- unique(unlist(lapply(REG, names)))
for (k in keys) {
  good <- all(vapply(FR$d, function(d) { have <- unname(U[[d]]$inputs[k]); want <- unname(REG[[d]][k]); identical(have, want) }, NA))
  ok(good, paste("read from the right place, not the other folder:", k))
}
ok(all(vapply(U, function(z) all(vapply(z$records, function(q) all(q$checks$id_a[q$checks$done] %in% c(TRUE, NA)) && all(q$checks$map_outside_Rd %in% c(0L, NA)), NA)), NA)), "no decoy fit was read: (a) holds and map_outside_Rd is 0 everywhere")
ok(all(vapply(U, function(z) all(vapply(z$records, function(q) all(is.na(q$item_s$abs_diff) | q$item_s$abs_diff < 1e-9), NA)), NA)), "no decoy stored unit was read: every stored score agrees")
rec_of <- function(d, a) Filter(function(z) z$arm == a, U[[d]]$records)[[1L]]
q <- rec_of(FR$d[1L], "oracle"); qd <- rec_of(FR$d[1L], "default")
ok(identical(q$members$source_member[q$members$member == "K0"], rep("F-L2d-U0", 3L)) && all(q$checks$source_member[q$checks$member == "K0"] == "F-L2d-U0") && all(q$checks$done) && all(q$checks$reason == "") && all(q$members$truth_valid), "an all-complete data set: the default is F-L2d-U0, every check done without a reason")
ok(all(q$item_s$compared) && setequal(unique(q$item_s$member), c("K0", "U2", "U3", "U4a", "U4b", "T")) && identical(unique(qd$item_s$member), "T"), "item S: oracle arm six members, default arm T")
q <- rec_of(S_FIT, "default")
ok(!q$checks$done[q$checks$member == "U2"] && all(q$members$status[q$members$member == "U2"] == "missing"), "a missing record is a state of its member, not an error")
}

# ============================================================ 3: rows files and the scorer ================================================================================
TAGT <- "20261223T100000"
failed <- function(ms, label, name) file.path(l2d_of(ms, label), "failed", name)
fc_line <- function(d, arm, variant, class, group = "cpl") data.frame(task = 1L, row_id = kn_run2_fc_id(d, "karst", arm, variant), dataset_id = d, group = group, rate_id = "lit2", arm = arm, variant = variant, file_state = "absent", class = class, final = TRUE, stringsAsFactors = FALSE)
fit_line <- function(d, arm, variant, class) data.frame(task = 1L, row_id = kn_run2_fit_id(d, "karst", arm, variant), kind = "fit", file_state = "absent", class = class, final = TRUE, group = paste("fit", "karst", arm, "lit2", sep = "|"), stringsAsFactors = FALSE)
new_line <- function(d, arm, method, variant, class) data.frame(dataset_id = d, arm = arm, method = method, variant = variant, class = class, stringsAsFactors = FALSE)
ARM_O <- ka4u_arm_key("oracle", "lit2", "karst"); ARM_D <- ka4u_arm_key("default", "lit2", "karst")
ruling <- function(ms) wtab(data.frame(landscape_set = "cpl", level = LV_ALL[1:5], planned_bases = "15", reason = "made-up: the old seeds alone"), file.path(ms, "inputs", "ruling.tsv"))
# stage C's stored table, made with stage C's own functions from the unit records (as test_kn_l2d_a4_score_Ver3.R does)
stagec_table <- function(ms, records) {
  env <- new.env(); sys.source(file.path(study, "R", "kn_l2d_cpl_fc_lib_Ver3.R"), envir = env)
  Uc <- ka4s_unit_table(records); Uc <- Uc[Uc$arm == "oracle", ]
  one <- Uc[Uc$member == "K0", ]; one <- one[order(one$dataset_id, one$horizon), ]
  UF <- data.frame(dataset_id = one$dataset_id, base_key = one$base, truth_valid = one$truth_valid, level = one$level, event = one$event, seeds = one$seeds, stringsAsFactors = FALSE)
  M <- lapply(stats::setNames(nm = c("K0", "U2", "U3", "U4a", "U4b", "T")), function(m) { z <- Uc[Uc$member == m, ]; z <- z[order(z$dataset_id, z$horizon), ]; data.frame(status = z$status, log_score = z$log_score, ratio = z$ratio, w1_failed = z$w1_failed, stringsAsFactors = FALSE) })
  stored <- do.call(rbind, lapply(KA4S$levels, function(l) do.call(rbind, lapply(c("U2", "U3", "U4a", "U4b"), function(f) {
    keep <- UF$level == l & UF$seeds == "old" & UF$event == "no"
    st <- env$kl1f_cell_stat; if (is.null(st)) st <- kl1f_cell_stat
    cs_ <- st(UF, M, f, "K0", "log_score", keep, env$kl2f_boot_key(paste0(f, "-U0"), l, "oracle", "none", "all", "log_score"), "unused_wide_key")
    den <- keep & UF$truth_valid & M$K0$status == "ok"; cs_$n_fail_den <- sum(den); cs_$n_fail_num <- sum(den & M[[f]]$status != "ok")
    rw <- env$kl2f_row(cs_, list(class_table = TRUE, s6d_open = FALSE, n_not_complete = 0L), form = f)
    data.frame(form = f, set = l, n_base = cs_$n_base, fewer_than_10_bases = isTRUE(cs_$n_base < 10L && cs_$n_base >= 6L), D = cs_$D, D_low = cs_$D_low, D_high = cs_$D_high, gamma = cs_$gamma, gamma_low = cs_$gamma_low,
               gamma_high = cs_$gamma_high, margin = 0.1 * cs_$gamma, ratio = cs_$ratio, word = rw$word, row = rw$row, stringsAsFactors = FALSE)
  }))))
  kl1f_write_tsv(stored, file.path(ms, "inputs", "l2d_cpl_fc_levels.tsv"))
}
score <- function(ms, out, units, more = character(0), env = character(0)) {
  prot <- file.path(ms, "protocol_a4s.txt"); p <- ka4u_code_files("score")
  writeLines(paste0(vapply(file.path(ms, p), sha_f, ""), "  ", p), prot)
  fresh(ms, "kn_l2d_a4_score_Ver3.R", c("--out", out, "--protocol", "protocol_a4s.txt", units, more), env)
}
SOUT <- function(label, s) file.path("results_hpc", "l2d", label, "a4_score", s)      # where the score job writes (<label root>/a4_score/<score label>)
units_arg <- function(label) c("--units", sprintf(paste0("results_hpc/l2d/%s,u1,", UT), label, label))
if (3L %in% sections) {
cat("== 3. the rows files of stage C, then the unchanged Ver3 scorer ==\n")
t0 <- Sys.time()
fc_f <- failed(MS, SC_LABEL, paste0("tasks_l2d_cpl_fc_fc_main__", TAGT, "__fc_rows.tsv")); fit_f <- failed(MS, SC_LABEL, paste0("tasks_l2d_cpl_main__", TAGT, "__rows.tsv"))
wtab(rbind(fc_line(S_FC, ARM_O, "F-L2d-U3", "failed_oom_top"),
           fc_line(FR$d[5L], ARM_O, "F-L2d-U3", "failed_timeout"),                                                  # a completed record: left out
           fc_line(S_FC, ARM_D, "F-L2d-U3", "failed_timeout")), fc_f)                                               # not a planned row of stage C: left out
wtab(fit_line(S_FIT, ARM_D, "L2d-U2", "failed_oom_top"), fit_f)
rel <- function(f) sub(paste0(MS, "/"), "", f, fixed = TRUE)
rows_job <- function(tag, fc = rel(fc_f), fit = rel(fit_f), env = character(0)) fresh(MS, "kn_l2d_a4c_rows.R", c("--l2d-root", file.path("results_hpc", "l2d", NEW_LABEL), "--rows-tag", tag, as.vector(rbind(rep("--fc-rows", length(fc)), fc)), as.vector(rbind(rep("--fit-rows", length(fit)), fit))), env)
out_of <- function(tag, name) utils::read.delim(file.path(l2d_of(MS, NEW_LABEL), paste0("a4_rows_", tag), paste0("l2d_cpl_stagec__", name, ".tsv")), stringsAsFactors = FALSE)
r <- rows_job("r1"); ok(r$status == 0L, "the rows job, fresh process: every planned stage C row is completed or listed: exit 0"); if (r$status) cat(r$out, "\n")
a <- out_of("r1", "account")
ok(a$n_planned[a$kind == "forecast"] == 165L * 6L && a$n_planned[a$kind == "fit"] == 165L * 10L && a$n_listed[a$kind == "forecast"] == 1L && a$n_listed[a$kind == "fit"] == 1L && all(a$n_open == 0L) &&
   all(a$n_planned == a$n_completed + a$n_listed + a$n_open), "990 forecast and 1650 fit rows planned; every one accounted for")
x <- out_of("r1", "fc_rows"); y <- out_of("r1", "fit_rows")
ok(identical(x$dataset_id, S_FC) && x$method == "karst" && x$arm == ARM_O && x$variant == "F-L2d-U3" && x$class == "failed_oom_top" && identical(y$dataset_id, S_FIT) && y$arm == ARM_D && y$variant == "L2d-U2",
   "the two rows files carry dataset_id, arm, method, variant, class under the keys the scorer looks up")
i <- out_of("r1", "inputs"); ok(all(i$sha256[-1L] == vapply(c(fc_f, fit_f), sha_f, "")) && i$n_left_out_completed[2L] == 1L && i$n_left_out_not_planned[2L] == 1L && grepl(i$sha256[2L], r$out, fixed = TRUE), "each input with its sha256 (printed too) and what became of its lines")
r <- rows_job("r1"); ok(r$status != 0L && grepl("never overwritten", r$out), "the same rows tag again: refused")
r <- rows_job("r2", fit = character(0)); ok(r$status == 1L && grepl("OPEN 1", r$out) && nrow(out_of("r2", "open")) == 1L, "without the fit file the row stays open: counted as such, exit 1")
r <- rows_job("r3", fc = c(rel(fc_f), rel(fc_f))); ok(r$status != 0L && grepl("two files of the table", r$out), "two files of one table: refused")
later <- failed(MS, SC_LABEL, "tasks_l2d_cpl_fc_fc_main__20261224T100000__fc_rows.tsv"); file.copy(fc_f, later)
r <- rows_job("r4"); ok(r$status != 0L && grepl("is not the last file of its table", r$out), "an earlier file while a later one stands in the folder: refused"); unlink(later)
wrong <- failed(MS, SC_LABEL, "tasks_l2d_cpl_fc_probe__20261223T100000__fc_rows.tsv"); file.copy(fc_f, wrong)
r <- rows_job("r5", fc = rel(wrong)); ok(r$status != 0L && grepl("is not a classification file", r$out), "a probe table's file: refused"); unlink(wrong)
bad <- failed(MS, SC_LABEL, "tasks_l2d_cpl_fc_fc_first__20261223T100000__fc_rows.tsv"); z <- fc_line(S_FC, ARM_O, "F-L2d-U3", "failed_oom_top"); z$variant <- "F-L2d-U2"; wtab(z, bad)
r <- rows_job("r6", fc = rel(bad)); ok(r$status != 0L && grepl("does not describe the planned record", r$out), "a line that does not describe its row id: refused"); unlink(bad)
r <- rows_job("r7", env = "KN_SUPERSEDE=1"); ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "the rows job with KN_SUPERSEDE: refused")
took("rows jobs", t0); t0 <- Sys.time()
# part a's rows of the new label (made up in the columns the scorer reads)
new_rows <- rbind(new_line(S_NEW, ARM_O, "karst", "F-L2d-U1", "failed_timeout"), new_line(S_FIT, ARM_D, "karst", "F-L2d-U2", "input_missing"))
wtab(new_rows, file.path(MS, "inputs", "new_fc_rows.tsv"))
writeLines("form\tlevel\tseeds", file.path(MS, "inputs", "dagger_none.tsv")); ruling(MS)
U <- lapply(FR$d, function(d) readRDS(unit_file(MS, NEW_LABEL, d)))
stagec_table(MS, unlist(lapply(U, function(z) z$records), recursive = FALSE))
sc_rows <- sprintf("results_hpc/l2d/%s/a4_rows_r1/l2d_cpl_stagec__%s.tsv", NEW_LABEL, c("fc_rows", "fit_rows"))
MORE <- c("--stagec-table", "inputs/l2d_cpl_fc_levels.tsv", "--units-code-hash", HASH, "--dagger", "inputs/dagger_none.tsv", "--rows-file", "inputs/new_fc_rows.tsv", "--rows-file", sc_rows[1L], "--fit-rows-file", sc_rows[2L])
r <- score(MS, SOUT(NEW_LABEL, "s1"), units_arg(NEW_LABEL), c(MORE, "--plan-ruling", "inputs/ruling.tsv"))     # no test option: as the score job calls it
ok(r$status == 0L, "the unchanged Ver3 scorer on the coupling study alone, as its job calls it: exit 0"); if (r$status) cat(r$out, "\n")
took("scorer, coupling alone", t0); t0 <- Sys.time()
ck <- if (file.exists(file.path(MS, SOUT(NEW_LABEL, "s1"), "checks.txt"))) readLines(file.path(MS, SOUT(NEW_LABEL, "s1"), "checks.txt")) else ""
ok(any(grepl("item S \\(stored scores again\\): PASS", ck)) && file.exists(file.path(MS, SOUT(NEW_LABEL, "s1"), "a4_lines.tsv")), "item S passes on what the unit step wrote; the lines are written")
mi <- tryCatch(utils::read.delim(file.path(MS, SOUT(NEW_LABEL, "s1"), "a4_missing.tsv"), quote = ""), error = function(e) NULL)
cat("a4_missing.tsv columns:", paste(names(mi), collapse = ","), "\n")
for (g in grep("open|pending|not classified|item [SD]", ck, value = TRUE)) cat("  checks.txt:", g, "\n")
OWN_HASH <- ka4u_code_hash(MS, "units")
write_own(MS, OWN_LABEL, OWN_HASH)
own_units <- c("--units", sprintf("results_hpc/l2d/%s,u1,results_hpc/l2d/%s/tables/tasks_l2d_a4o_units.tsv", OWN_LABEL, OWN_LABEL))
r <- score(MS, SOUT(NEW_LABEL, "s2"), c(own_units, units_arg(NEW_LABEL)), c(MORE, "--plan-ruling", "inputs/ruling.tsv", "--truth-cells", "inputs/cells.tsv", "--n-boot2", "1000"), c("KN_L2D_TEST=1", "KN_L2D_TEST_SMALL=1"))
ok(r$status == 0L, "the scorer with a made-up stage 1 label beside the coupling study: exit 0"); if (r$status) cat(r$out, "\n")
took("scorer, with stage 1", t0)
}

# ============================================================ 4: ten new seeds added ======================================================================================
MS2 <- file.path(SCR, "mirror_new")
if (4L %in% sections) {
cat("== 4. ten new seeds: the same code with the settings of step 3.1; no stored score ==\n")
t0 <- Sys.time()
mk_mirror_c(MS2, study, CODE_FILES)
NEWSET <- c('KL2A4CU$seeds <- "new"', "KL2A4CU$n_datasets <- 100L", "KL2A4CU$n_twin <- 0L", "KL2A4CU$n_bases <- 10L", "KL2A4CU$n_rows <- 200L", "KL2A4CU$n_per_cell <- 10L", "KL2A4CU$n_bases_per_cell <- 10L")
FR2 <- cframe(NEW_BASES, twin = FALSE)
write_source(l2d_of(MS2, NEW2_LABEL), source_table(FR2))
write(NEWSET, file.path(MS2, "R", "kn_l2d_a4c_units_settings.R"), append = TRUE)
mt <- function() fresh(MS2, "kn_l2d_a4c_units.R", c("make-tasks", "--l2d-root", file.path("results_hpc", "l2d", NEW2_LABEL)))
r <- mt(); ok(r$status != 0L && grepl("seeds new is not allowed", r$out), "seeds = new while the settings allow the old seeds only: refused")
write('KL2A4CU$seeds_allowed <- c("old", "new")', file.path(MS2, "R", "kn_l2d_a4c_units_settings.R"), append = TRUE)
r <- mt(); ok(r$status == 0L && grepl("100 data sets, 0 of the hinge twin, 10 base seeds, 200", r$out), "the new-seed units table: 100 data sets, no twin, 10 bases"); if (r$status) cat(r$out, "\n")
cm2 <- units_env(MS2)
dir.create(l2d_of(MS2, SC_LABEL), recursive = TRUE, showWarnings = FALSE)
for (i in seq_len(nrow(FR2))) write_ds(FR2[i, ], MS2, cm2$kl2c_where, NEW2_LABEL, "new")
HASH2 <- cm2$ka4u_code_hash(MS2, "units"); protocol(MS2, NEW2_LABEL)
r <- fresh(MS2, "kn_l2d_a4c_units.R", c(sprintf(UT, NEW2_LABEL), 1L), unit_env_vars(MS2, NEW2_LABEL)); ok(r$status == 0L, "a new-seed unit task in a fresh process: exit 0"); if (r$status) cat(r$out, "\n")
run_all(MS2, NEW2_LABEL, cm2, HASH2)
U2 <- lapply(FR2$d, function(d) readRDS(unit_file(MS2, NEW2_LABEL, d)))
ok(all(vapply(U2, function(z) all(vapply(z$records, function(q) is.null(q$item_s) && !any(q$checks$stored_due) && all(q$checks$done), NA)), NA)), "a new-seed unit: every record done, no stored score demanded or compared")
ok(all(vapply(U2, function(z) !("stored_units_stagec" %in% names(z$inputs)), NA)), "no stored unit record is read for a new seed")
took("new seeds", t0)
if (3L %in% sections && 2L %in% sections) {
  t0 <- Sys.time()
  lab <- l2d_of(MS, NEW2_LABEL); dir.create(lab, recursive = TRUE, showWarnings = FALSE)
  stopifnot(all(file.copy(file.path(l2d_of(MS2, NEW2_LABEL), c("tables", "a4_units_u1")), lab, recursive = TRUE)))
  r <- score(MS, SOUT(NEW_LABEL, "s3"), c(units_arg(NEW_LABEL), units_arg(NEW2_LABEL)), c(MORE, "--units-code-hash", HASH2, "--n-boot2", "1000"), "KN_L2D_TEST=1")   # no plan ruling: 25 bases per level
  ok(r$status == 0L, "the scorer with the old and the ten new seeds (25 bases per level, no ruling): exit 0"); if (r$status) cat(r$out, "\n")
  ck <- if (file.exists(file.path(MS, SOUT(NEW_LABEL, "s3"), "checks.txt"))) readLines(file.path(MS, SOUT(NEW_LABEL, "s3"), "checks.txt")) else ""
  ok(any(grepl("old seeds 165 (of them the hinge twin 15), new seeds 100", ck, fixed = TRUE)) && any(grepl("item S \\(stored scores again\\): PASS", ck)), "the frame of both seed sets; item S passes")
  took("scorer with new seeds", t0)
}
}

# ============================================================ 5: item S, one data set =====================================================================================
if (any(5:6 %in% sections)) {
  cm <- units_env(MS)
  tab <- cm$ka4u_read_task_table(file.path(MS, sprintf(UT, NEW_LABEL)))
  D0 <- FR$d[FR$level == "p0p25" & FR$event == "no" & FR$base == 500004L]
  ROW <- tab[tab$dataset_id == D0, ]
  NEWR <- l2d_of(MS, NEW_LABEL); SCR_ <- l2d_of(MS, SC_LABEL)
  read1 <- function() cm$ka4u_read_dataset(ROW, NEWR, SCR_)$records
  S <- function(recs = read1()) ka4s_item_checks(recs, ka4s_unit_table(recs))
  stored <- function() readRDS(stored_path(SCR_, D0))$records[[1L]]$members
  with_stored <- function(m, expr) with_file(stored_path(SCR_, D0), list(unit_id = paste0(D0, "__l2d_cpl_fc_units"), dataset_id = D0, rate_id = "lit2", records = list(list(arm = "oracle", members = m))), expr)
  edit <- function(member, delta) { m <- stored(); k <- which(m$member == member & is.finite(m$log_score))[1L]; m$log_score[k] <- m$log_score[k] + delta; m }
}
if (5L %in% sections) {
cat("== 5. item S: each case after the same records pass without the change ==\n")
base <- S(); ok(base$s_ok && sum(base$table$n_units_planned) == 21L && sum(base$table$n_units_compared) == 21L, "unchanged: PASS, 6 oracle members and T in the default arm, 3 horizons each")
ok(with_stored(edit("F-L2d-U3", 5e-13), S()$s_ok), "a stored score within the tolerance (5e-13 of 1e-12): PASS")
ok(!with_stored(edit("F-L2d-U3", 1e-3), S()$s_ok), "a stored score beyond the tolerance: FAIL")
x <- with_stored({ m <- stored(); m[m$member != "F-L2d-U3", ] }, S()); ok(!x$s_ok && any(grepl("cpl U3: fewer or more compared than planned", x$lines)), "the stored unit of U3 missing in the oracle arm: FAIL")
x <- with_stored({ m <- stored(); m[m$member != "default", ] }, S()); ok(!x$s_ok && any(grepl("cpl K0: fewer or more", x$lines)), "the stored unit of the default missing in the oracle arm: FAIL")
x <- with_file(stored_path(SCR_, D0), NULL, S()); ok(!x$s_ok, "the stored unit record away: FAIL, never a pass on nothing")
recs <- read1(); dflt <- recs[[which(vapply(recs, function(z) z$arm == "default", NA))]]
ok(identical(unique(dflt$item_s$member), "T") && base$s_ok, "no stored score in the default arm for the other members: passes")
x <- with_stored({ m <- stored(); m[m$member != "T", ] }, S()); ok(!x$s_ok && any(grepl("cpl T: fewer or more", x$lines)), "the stored unit of T missing (the default arm's T has nothing to be compared with): FAIL")
r2 <- read1(); k <- which(vapply(r2, function(z) z$arm == "default", NA)); r2[[k]]$item_s <- NULL
x <- S(r2); ok(!x$s_ok && any(grepl("cpl T: fewer or more", x$lines)), "the comparison of T missing in the default arm: FAIL")
other <- cm$ka4u_read_dataset(tab[tab$dataset_id == FR$d[1L], ], NEWR, SCR_)$records
both <- S(c(read1(), other)); ok(both$s_ok && sum(both$table$n_units_planned) == 42L, "unchanged, two data sets: PASS, 42 units")
x <- with_file(fc_path(SCR_, D0, "default", "T"), NULL, { recs <- read1(); list(one = S(recs), two = S(c(recs, other)), U = ka4s_unit_table(recs)) })
ok(x$two$s_ok && sum(x$two$table$n_units_planned) == 36L && all(x$U$cause[x$U$member == "T"] == "missing: not classified") && all(x$U$pending[x$U$member == "T"]),
   "the T RECORD of one data set away: the frozen scorer's item S does not demand it (6 units fewer planned); it is an open check of T")
ok(!x$one$s_ok && any(grepl("cpl T: none planned", x$one$lines)), "with no T record at all: T has none planned, a FAIL (no pass on nothing)")
}

# ============================================================ 6: states and causes, one data set ==========================================================================
if (6L %in% sections) {
cat("== 6. missing map, no start cell, engine error, missing record: per member and arm ==\n")
MEMBERS <- c(U2 = "U2", U1 = "U1", Am = "Am", Ad = "Ad", N = "N", T = "T", K0 = "U0r")
states <- function(recs) cs$kl2as_states(lapply(recs, function(z) { z$row_id <- ROW$row_id; z }))
flag <- function(s, a, m) { z <- s[s$arm == a & s$member == m, ]; names(z)[grep("^cause_", names(z))][unlist(z[grep("^cause_", names(z))])] }
base <- states(read1())
ok(all(base$done) && !any(unlist(base[grep("^cause_", names(base))])) && !any(ka4s_unit_table(read1())$pending), "unchanged: every member done, no cause, nothing pending")
tg <- mk_target(D0)
rec_path <- function(a, slot) { at <- cm$kl2c_where(a, NEWR, SCR_, "old"); fc_path(if (slot == "T") at$recs$T else at$recs[[slot]], D0, a, slot) }
fit_file <- function(a, slot) { at <- cm$kl2c_where(a, NEWR, SCR_, "old"); fit_path(at$fits[[ka4u_fit_slot(slot)]], D0, a, ka4u_fit_slot(slot)) }
with_kind <- function(a, slot, kind, expr) {
  old <- readRDS(rec_path(a, slot)); fid <- old$fit_ids
  fid_ <- if (nrow(fid)) fid$fit_id else ""; sha_ <- if (nrow(fid)) fid$sha256 else ""
  if (kind == "nomap") {
    ff <- fit_file(a, slot)
    with_file(ff, list(map = NULL, extra = list()), with_file(rec_path(a, slot), one_run(D0, tg, a, slot, 0.5, fid_, sha_f(ff), "nomap"), expr, d = D0))
  } else with_file(rec_path(a, slot), one_run(D0, tg, a, slot, 0.5, fid_, sha_, kind), expr, d = D0)
}
for (m in names(MEMBERS)) for (a in c("oracle", "default")) {
  slot <- MEMBERS[[m]]; what <- paste(m, "arm", a)
  if (!(m %in% c("N", "T"))) {
    x <- with_kind(a, slot, "nomap", list(s = states(read1()), U = ka4s_unit_table(read1())))
    ok("cause_no_usable_map" %in% flag(x$s, a, m) && !any(x$U$pending[x$U$member == m & x$U$arm == a]), paste(what, "no usable map: a named outcome, not an open check"))
  }
  x <- with_kind(a, slot, "nostart", states(read1())); ok("cause_no_start_cell" %in% flag(x, a, m), paste(what, "no start cell: a named outcome"))
  x <- with_kind(a, slot, "engine26", states(read1())); ok("cause_engine_error" %in% flag(x, a, m), paste(what, "engine error: named"))
  # the record away: not yet classified (pending); input_missing with the fit's final class (settled, N and T have no fit and stay open)
  mr <- ka4s_member_record(m, if (m == "K0") "F-L2d-U0" else m); ak <- ka4u_arm_key(a, "lit2", mr[["method"]])
  rows <- data.frame(dataset_id = D0, arm = ak, method = mr[["method"]], variant = mr[["variant"]], class = "input_missing", stringsAsFactors = FALSE)
  v <- ka4s_fit_variant(m); fr <- if (is.null(v)) NULL else data.frame(dataset_id = D0, arm = ak, method = mr[["method"]], variant = v, class = "failed_oom_top", stringsAsFactors = FALSE)
  x <- with_file(rec_path(a, slot), NULL, { recs <- read1(); list(s = states(recs), U0 = ka4s_unit_table(recs), U1 = ka4s_unit_table(recs, rows = rows), U2 = ka4s_unit_table(recs, rows = rows, fit_rows = fr)) })
  at <- function(U) U[U$member == m & U$arm == a, ]
  ok(!x$s$done[x$s$arm == a & x$s$member == m] && all(at(x$U0)$cause == "missing: not classified") && all(at(x$U0)$pending), paste(what, "record away, not yet classified: open"))
  ok(all(at(x$U1)$pending), paste(what, "input_missing alone: stays open"))
  if (!is.null(v)) ok(all(at(x$U2)$cause == "missing: failed_oom_top") && !any(at(x$U2)$pending), paste(what, "input_missing with the fit's final class: settled as that failure"))
}
x <- with_file(rec_path("default", "U0r"), NULL, read1()); q <- x[[which(vapply(x, function(z) z$arm == "default", NA))]]
ok(!q$checks$done[q$checks$member == "K0"] && q$checks$source_member[q$checks$member == "K0"] == "F-L2d-U0" && all(q$members$source_member[q$members$member == "K0"] == "F-L2d-U0") &&
   all(q$checks$done[q$checks$member %in% c("U1", "U2", "U3")]), "F-L2d-U0 missing in one arm: the default is missing with its source still named; the forms stay")
# a data set whose run cannot carry a forecast, and one whose true-landscape run has not completed
pl <- ka4u_places("oracle", "lit2")$N
x <- with_file(rec_path("oracle", "N"), mk_run_empty(D0, pl[["method"]], pl[["variant"]], pl[["arm"]], BETA_OWN, "", "", "start mean fitness not positive"), states(read1()), d = D0)
ok("cause_cannot_carry" %in% flag(x, "oracle", "N"), "a data set that cannot carry a forecast: counted under its own cause for N too")
x <- with_file(target_path(SCR_, D0), NULL, with_file(rec_path("default", "T"), NULL, { recs <- read1(); list(s = states(recs), U = ka4s_unit_table(recs)) }))
ok(all(x$s$cause_no_target[x$s$done]) && !any(x$s$cause_other), "no target record (the true-landscape run not completed): a state with its cause, never an error of the task")
x <- with_file(dataset_path(SCR_, ROW$generator, D0), NULL, err_msg(read1()))
ok(grepl("data set is missing", x), "the data set file away: the task stops (an input of the step, not a member's record)")
}

# ============================================================ 7: the unit states job ======================================================================================
if (7L %in% sections) {
cat("== 7. the unit states: stops, and no value in any output ==\n")
t0 <- Sys.time()
states_job <- function(label, stag, table = sprintf(UT, label), tag = "u1", env = character(0))
  fresh(MS, "kn_l2d_a4_unit_states.R", c("--l2d-root", file.path("results_hpc", "l2d", label), "--units-tag", tag, "--table", table, "--states-tag", stag), env)
states_text <- function(label, stag) paste(unlist(lapply(c(".txt", ".tsv"), function(e) { f <- file.path(l2d_of(MS, label), "unit_states", paste0("states_", stag, e)); if (file.exists(f)) readLines(f) else character(0) })), collapse = "\n")
states_tab <- function(label, stag) utils::read.delim(file.path(l2d_of(MS, label), "unit_states", paste0("states_", stag, ".tsv")))
r <- states_job(NEW_LABEL, "s1"); ok(r$status == 0L, "the states job on the whole made-up coupling label (missing records and outcomes in it): exit 0"); if (r$status) cat(r$out, "\n")
x <- states_tab(NEW_LABEL, "s1")
tot <- function(m, col, a = c("default", "oracle")) sum(x[[col]][x$member == m & x$arm %in% a])
ok(tot("U2", "planned") == 330L && tot("U2", "done") == 329L && tot("U3", "done") == 329L && tot("U1", "done") == 329L && tot("U2", "cause_no_usable_map", "oracle") == 1L && tot("Ad", "cause_no_start_cell", "oracle") == 1L &&
   tot("Am", "cause_no_start_cell", "default") == 1L && tot("U1", "cause_engine_error", "oracle") == 1L && sum(x$s_demanded_not_compared) == 0L && sum(x$s_differing) == 0L && sum(x$a_false, x$b_false, x$c_false) == 0L,
   "planned, done, each named cause by build and arm, item S counts")
ok(tot("K0", "s_demanded", "default") == 0L && tot("T", "s_demanded", "default") == 165L * 3L && tot("K0", "s_demanded", "oracle") == 165L * 3L, "item S demanded as the scorer demands it (comparisons: data set x horizon)")
r <- states_job(NEW_LABEL, "s1"); ok(r$status != 0L && grepl("never overwritten", r$out), "the same states tag again: refused")
# stage 1's label
if (!dir.exists(l2d_of(MS, OWN_LABEL))) write_own(MS, OWN_LABEL, "own-hash")
r <- states_job(OWN_LABEL, "s1", sprintf("results_hpc/l2d/%s/tables/tasks_l2d_a4o_units.tsv", OWN_LABEL))
ok(r$status == 0L && file.exists(file.path(l2d_of(MS, OWN_LABEL), "unit_states", "states_s1.tsv")), "the states job on a made-up stage 1 label: exit 0, written to its unit_states/ only"); if (r$status) cat(r$out, "\n")
r <- states_job(SC_LABEL, "s1", sprintf("results_hpc/l2d/%s/tables/tasks_l2d_cpl_fc_units.tsv", SC_LABEL)); ok(r$status != 0L && !dir.exists(file.path(l2d_of(MS, SC_LABEL), "unit_states")), "stage C's label: refused, nothing written below it")
# small labels of four units, each case a copy
tab <- utils::read.delim(file.path(MS, sprintf(UT, NEW_LABEL)), colClasses = "character")
four <- tab[match(c(FR$d[FR$level == "p0p25" & FR$base == 500005L], FR$d[FR$level == "str" & FR$base == 500005L]), tab$dataset_id), ]
n_case <- 0L
case <- function(change = function(recs, i) recs, table = four, drop = integer(0), not_ok = integer(0)) {
  n_case <<- n_case + 1L
  label <- sprintf("l2d_a4cpl_2027%04d", n_case); root <- l2d_of(MS, label)
  wtab(table, file.path(MS, sprintf(UT, label)))
  for (i in seq_len(nrow(table))) {
    if (i %in% drop) next
    u <- readRDS(unit_file(MS, NEW_LABEL, table$dataset_id[i])); u$records <- change(u$records, i)
    f <- unit_file(MS, label, table$dataset_id[i]); wrec(f, u)
    if (i %in% not_ok) { rr <- readLines(paste0(f, ".run.tsv")); writeLines(sub("^status\tok$", "status\terror", rr), paste0(f, ".run.tsv")) }
  }
  r <- states_job(label, "s1")
  r$text <- paste(r$out, states_text(label, "s1"), sep = "\n")
  r
}
every <- function(f) function(recs, i) lapply(recs, f)
first_only <- function(f) function(recs, i) if (i == 1L) { recs[[1L]] <- f(recs[[1L]]); recs } else recs
# the values: every measure and every difference made easy to find
magic <- function(q) { for (v in intersect(KE4$unit_values, names(q$members))) q$members[[v]] <- MAGIC; if (!is.null(q$item_s)) q$item_s$ours <- MAGIC; q }
clean <- function(r) !grepl("123456|987654", r$text)
r <- case(every(magic)); ok(r$status == 0L && clean(r), "four good units: exit 0, no value in any output")
r <- case(function(recs, i) lapply(recs, function(q) { q <- magic(q); if (i == 1L) q$checks$id_a[q$checks$member == "U3"] <- FALSE; q }))
ok(r$status == 1L && grepl("member U3 field id_a state false", r$text) && clean(r), "one check false: exit 1, ids, member, field and state only")
for (fld in c("id_b", "id_c")) { r <- case(first_only(function(q) { q <- magic(q); q$checks[[fld]][q$checks$member == "U1"] <- FALSE; q })); ok(r$status == 1L && grepl(paste("field", fld, "state false"), r$text) && clean(r), paste(fld, "false: exit 1")) }
r <- case(first_only(function(q) { q <- magic(q); q$checks$map_outside_Rd[q$checks$member == "Am"] <- 3L; q })); ok(r$status == 1L && grepl("map_outside_Rd state above_0", r$text) && clean(r), "map_outside_Rd above 0: exit 1")
r <- case(first_only(function(q) { q$item_d <- list(n_compared = 2L, n_equal = 1L); q })); ok(r$status == 1L && grepl("unequal 1", r$text), "item D unequal: exit 1")
r <- case(drop = 2L); ok(r$status == 1L && grepl("no record: 1", r$text), "one unit of the table without a record: exit 1")
r <- case(not_ok = 2L); ok(r$status == 1L && grepl("run record not ok: 1", r$text), "a run record that is not ok: exit 1")
r <- case(every(function(q) { q <- magic(q); q$checks$done[q$checks$member == "N"] <- FALSE; q })); ok(r$status == 1L && grepl("nothing evaluated: arm oracle member N", r$text) && clean(r), "a member with nothing evaluated: exit 1")
r <- case(first_only(function(q) { q <- magic(q); if (q$arm == "default") q$item_s <- q$item_s[0L, ] else q$item_s <- q$item_s[q$item_s$member != "U2", ]; q }))
ok(r$status == 1L && grepl("a demanded comparison was not made", r$text) && clean(r), "a demanded comparison not made: exit 1")
r <- case(first_only(function(q) { q <- magic(q); q$item_s$abs_diff <- 987654.321; q })); ok(r$status == 1L && grepl("item S fails", r$text) && clean(r), "a stored score that differs: exit 1, the difference not printed")
r <- case(first_only(function(q) { q$members <- "123456.789012"; q })); ok(r$status != 0L && clean(r) && grepl("an error of class", r$text), "an unexpected error prints its class and the step, not its text")
r <- case(every(function(q) { q$checks$done <- FALSE; q$item_s <- NULL; q })); ok(r$status == 1L, "every record away (nothing done): a stop, not a pass on nothing")
r <- case(every(function(q) { q$checks$id_a <- NA; q$checks$id_b <- NA; q$checks$id_c <- NA; q$checks$map_outside_Rd <- NA_integer_; q })); ok(r$status == 1L && grepl("nothing evaluated", r$text), "no check evaluated: a stop")
r <- case(every(function(q) { if (!is.null(q$item_s)) { q$item_s$compared <- FALSE }; q })); ok(r$status == 1L && grepl("demanded comparison", r$text), "no stored unit read at all: a stop")
r <- case(function(recs, i) recs[1L]); ok(r$status == 1L && grepl("unreadable or not the record", r$text), "one arm away: a stop")
r <- case(table = four[0L, ]); ok(r$status != 0L && grepl("the units table is empty", r$text), "an empty units table: a stop")
took("states", t0)
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
