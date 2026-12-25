# Test for R/kn_split_guard.R and R/kn_split_guard_check.R (package A4-G).
# Never reads a real population or data set: sealed probes are paths that are never opened (the guard stops first);
# development probes are temp files created here under a development id. The real design tables are read (they are
# the lookup), nothing else.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_split_guard_check.R"))

fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
cls <- function(expr) { e <- tryCatch({ expr; NULL }, error = function(e) e); if (is.null(e)) "none" else class(e)[1L] }
sealed_err <- function(expr) identical(cls(expr), "kn_sealed_split_read")

tmp <- file.path(tempdir(), "ksg"); dir.create(tmp)
wr <- function(name, df) { f <- file.path(tmp, name); write.table(df, f, sep = "\t", quote = FALSE, row.names = FALSE); f }

# ---- 1. fake tables: every rule on a small, known case ------------------------------------------------
td <- file.path(tmp, "tables"); dir.create(td)
pops <- data.frame(population_id = c("p_dev1", "p_dev2", "p_sea1", "p_na"), split = c("development", "development", "sealed", NA), stringsAsFactors = FALSE)
dsets <- data.frame(dataset_id = c("p_dev1__T2-a", "p_dev2__T2-a", "p_sea1__T2-a", "p_na__T2-a"), population_id = pops$population_id, split = pops$split, stringsAsFactors = FALSE)
bias <- data.frame(bias_dataset_id = c("p_dev1__T2-a__bias-s1", "p_sea1__T2-a__bias-s1"), fair_dataset_id = c("p_dev1__T2-a", "p_sea1__T2-a"),
                   population_id = c("p_dev1", "p_sea1"), split = c("development", "sealed"), stringsAsFactors = FALSE)
lands <- data.frame(landscape_id = c("l_dev1", "l_sea1"), split = c("development", "sealed"), stringsAsFactors = FALSE)
for (nm in c("populations", "datasets", "datasets_bias", "landscapes")) write.table(get(c(populations = "pops", datasets = "dsets", datasets_bias = "bias", landscapes = "lands")[[nm]]),
                                                                       file.path(td, paste0(nm, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
n <- kn_split_guard_install(td)
ok(n > 10, sprintf("guard installed (%d wrapped bindings)", n))

# kn_dev_rows
task <- data.frame(dataset_id = c("p_dev1__T2-a", "p_sea1__T2-a", "p_dev2__T2-a", "p_na__T2-a"), split = c("development", "sealed", "development", NA), x = 1:4, stringsAsFactors = FALSE)
r <- kn_dev_rows(task)
ok(identical(r$dataset_id, c("p_dev1__T2-a", "p_dev2__T2-a")) && identical(r$x, c(1L, 3L)), "kn_dev_rows keeps development rows only (sealed and NA split dropped)")
ok(nrow(kn_dev_rows(task[task$split %in% "sealed", ])) == 0L, "kn_dev_rows of a sealed-only table is empty")
ok(grepl("no `split` column", tryCatch(kn_dev_rows(task[, c("dataset_id", "x")]), error = function(e) conditionMessage(e))), "kn_dev_rows refuses a table without a split column")
ok(inherits(try(kn_dev_rows(list(split = "development")), silent = TRUE), "try-error"), "kn_dev_rows refuses a non-data-frame")
lie <- data.frame(dataset_id = "p_sea1__T2-a", split = "development", stringsAsFactors = FALSE)
ok(grepl("contradicts", tryCatch(kn_dev_rows(lie), error = function(e) conditionMessage(e))), "kn_dev_rows refuses a row labelled development whose id the design tables list as sealed")

# kn_assert_dev_path
ok(sealed_err(kn_assert_dev_path("/x/populations/abm/p_sea1.rds")), "sealed population file refused")
ok(sealed_err(kn_assert_dev_path("/x/datasets/abm/p_sea1__T2-a.rds")), "sealed data set file refused")
ok(sealed_err(kn_assert_dev_path("/x/datasets/abm/p_sea1__T2-a.run.tsv")), "sealed data set .run.tsv refused")
ok(sealed_err(kn_assert_dev_path("/x/datasets/abm/p_sea1__T2-a__bias-s1.rds")), "sealed bias data set refused")
ok(sealed_err(kn_assert_dev_path("/x/datasets/abm/p_sea1__T2-new-design.rds")), "id not in the table but built on a sealed population id is refused")
ok(sealed_err(kn_assert_dev_path("/x/P_SEA1.RDS")), "case-insensitive match")
ok(sealed_err(kn_assert_dev_path("/x/p_sea1/anything.rds")), "a folder named by a sealed id is refused")
ok(sealed_err(kn_assert_dev_path("/x/p_na.rds")), "a row whose split is NA counts as not development")
ok(sealed_err(kn_assert_dev_path(c("/x/p_dev1.rds", "/x/p_sea1.rds"))), "one sealed path among several refuses the call")
ok(identical(cls(kn_assert_dev_path("/x/populations/abm/p_dev1.rds")), "none"), "development population passes")
ok(identical(cls(kn_assert_dev_path("/x/datasets/abm/p_dev2__T2-a.rds")), "none"), "development data set passes")
ok(identical(cls(kn_assert_dev_path("/x/datasets/abm/p_dev1__T2-a__bias-s1.rds.tmp12")), "none"), "development bias data set with a temp suffix passes")
ok(identical(cls(kn_assert_dev_path(c(NA, "", "/x/tasks_datasets.tsv", "https://example.org/p_sea1.rds"))), "none"), "NA, empty, a task table and a URL are ignored")
ok(identical(cls(kn_assert_dev_path("/x/p_dev1x.rds")), "none") && identical(cls(kn_assert_dev_path("/x/p_sea10.rds")), "none"),
   "a name that only starts like an id is not refused (exact stem match)")

# F3: a sealed id anywhere inside a component, bounded by separators (audit A5)
ok(all(vapply(c("fit_p_sea1.rds", "block_003__p_sea1.rds", "p_sea1_fit.rds", "003_p_sea1.rds.run.tsv", "copy_p_sea1.rds", "x-p_sea1.rds", "p_sea1.fit.rds",
                "p_sea1_T2-b.rds", "fit_p_sea1__T2-a__bias-s1.rds"), function(f) sealed_err(kn_assert_dev_path(file.path("/x", f))), NA)),
   "F3: sealed id with a prefix, suffix or block number in the file name refused")
ok(all(vapply(c("fit_p_dev1.rds", "block_003__p_dev1.rds", "p_dev1_fit.rds", "notp_sea1.rds", "p_sea1x_y.rds", "p_sea10.rds", "xp_sea1.rds", "p_sea.rds", "sea1.rds"),
              function(f) identical(cls(kn_assert_dev_path(file.path("/x", f))), "none"), NA)),
   "F3: the same forms of a development id, and names that only contain a sealed id unbounded, pass")
# F4: landscape ids
ok(sealed_err(kn_assert_dev_path("/x/landscapes/l_sea1__abm_karst.rds")) && sealed_err(kn_assert_dev_path("/x/l_sea1.rds")), "F4: sealed landscape id refused")
ok(identical(cls(kn_assert_dev_path("/x/landscapes/l_dev1__abm_karst.rds")), "none"), "F4: development landscape id passes")
ok(grepl("sealed id", tryCatch(kn_dev_rows(data.frame(landscape_id = "l_sea1", split = "development")), error = function(e) conditionMessage(e))), "F4: kn_dev_rows checks landscape_id too")

# run-time hook: readers
f_dev <- file.path(tmp, "p_dev1.rds"); saveRDS(list(a = 1), f_dev)
ok(identical(readRDS(f_dev)$a, 1), "readRDS of a development file works with the guard installed")
sealed_probe <- file.path(tmp, "p_sea1.rds")
saveRDS(list(a = 2), sealed_probe)                                  # exists on purpose: the guard must stop before it is opened
ok(sealed_err(readRDS(sealed_probe)), "readRDS of a sealed id refused")
ok(sealed_err(readLines(sealed_probe)), "readLines of a sealed id refused")
ok(sealed_err(file(sealed_probe, "rb")), "file() of a sealed id refused")
ok(sealed_err(gzfile(sealed_probe)), "gzfile() of a sealed id refused")
ok(sealed_err(read.delim(file.path(tmp, "p_sea1__T2-a.tsv"))), "read.delim of a sealed data set refused")
ok(sealed_err(utils::read.csv(file.path(tmp, "p_sea1__T2-a.csv"))), "read.csv via utils:: refused")
ok(sealed_err(load(sealed_probe)), "load of a sealed id refused")
ok(sealed_err(scan(sealed_probe, quiet = TRUE)), "scan of a sealed id refused")
ok(sealed_err(file.copy(sealed_probe, file.path(tmp, "copy.rds"))), "file.copy source refused")
ok(!file.exists(file.path(tmp, "copy.rds")), "refused file.copy copied nothing")
ok(sealed_err(tools::md5sum(sealed_probe)), "md5sum of a sealed id refused")
ok(identical(cls(readLines(file.path(tmp, "tables", "populations.tsv"), n = 1L)), "none"), "a design table (not an id file) is readable")
ok(identical(cls(readRDS(f_dev)), "none"), "development read still works after the refusals")
kn_split_guard_uninstall()
ok(!sealed_err(readRDS(sealed_probe)) && identical(readRDS(sealed_probe)$a, 2), "after uninstall the readers are the originals")
ok(identical(kn_split_guard_install(td) > 10, TRUE) && identical(kn_split_guard_install(td) > 10, TRUE), "install twice does not stack wrappers")
ok(sealed_err(readRDS(sealed_probe)), "still refused after the second install")
kn_split_guard_uninstall()
ok(identical(readRDS(sealed_probe)$a, 2), "single uninstall restores after a repeated install")

# start hook
tf <- wr("tasks.tsv", task)
st <- kn_split_guard_start(tf, tables_dir = td)
ok(identical(st$dataset_id, c("p_dev1__T2-a", "p_dev2__T2-a")), "kn_split_guard_start(table path) installs and returns development rows")
ok(sealed_err(readRDS(sealed_probe)), "kn_split_guard_start installed the readers")
kn_split_guard_uninstall()
ok(inherits(try(kn_split_guard_start(wr("nosplit.tsv", task[, c("dataset_id", "x")]), tables_dir = td), silent = TRUE), "try-error"), "kn_split_guard_start refuses a table without a split column")
kn_split_guard_uninstall()

# F1: kn_guard_install() after the split guard removes it; active() sees it; start() restores it
regf <- file.path(tmp, "SEALED_fake.tsv")
writeLines(c("root\tmachine\tdata_set\tkind\tseen_before\tsource_of_entry\tverified\texception",
             paste("/nonexistent_real_root_for_test", "mac", "fake", "counts", "x", "x", "no", "", sep = "\t")), regf)
source(file.path(study, "R", "kn_guard.R"))
kn_guard_install(regf, strict = FALSE)
kn_split_guard_install(td)
ok(kn_split_guard_active(), "F1: active() TRUE right after install (after kn_guard)")
kn_guard_install(regf, strict = FALSE)                               # what data.table/readr loading and kn_task_common.R ask for
ok(isTRUE(.ksg$installed), "F1: the flag still says installed after the second kn_guard_install()")
ok(!kn_split_guard_active(), "F1: active() is FALSE after kn_guard_install() removed the wrappers (flag alone would say TRUE)")
ok(identical(readRDS(sealed_probe)$a, 2), "F1: the sealed probe is readable in that state (this is the hole)")
msg <- character(0)
st <- withCallingHandlers(kn_split_guard_start(tables_dir = td), message = function(m) { msg <<- c(msg, conditionMessage(m)); invokeRestart("muffleMessage") })
ok(kn_split_guard_active() && length(msg) == 1L && grepl("re-installing", msg), "F1: start() re-installed the wrappers and said so")
ok(sealed_err(readRDS(sealed_probe)), "F1: the sealed probe is refused again")
ok(inherits(tryCatch(readLines(file.path("/nonexistent_real_root_for_test", "a.txt")), error = function(e) e), "kn_sealed_read"), "F1: kn_guard still acts after the re-install (both guards active)")
kn_guard_install(regf, strict = FALSE)
ok(!kn_split_guard_active(), "F1: removed again")
r <- kn_dev_rows(task)
ok(kn_split_guard_active() && identical(r$x, c(1L, 3L)), "F1: kn_dev_rows() re-installs too")
kn_guard_install(regf, strict = FALSE)
ok(!kn_split_guard_active() && sealed_err(kn_assert_dev_path("/x/p_sea1.rds")) && kn_split_guard_active(), "F1: kn_assert_dev_path() re-installs too")
ok(identical(kn_split_guard_install(td), length(.ksg$orig)) && kn_split_guard_active(), "F1: install while active is a no-op")
kn_split_guard_uninstall(); kn_guard_uninstall()
ok(!kn_split_guard_active() && identical(readRDS(sealed_probe)$a, 2), "F1: after both uninstalls: inactive, original readers")
ok(!kn_split_guard_active(), "F1: active() is FALSE when never installed")

# lookup tables without a split column are refused at install
td2 <- file.path(tmp, "tables2"); dir.create(td2)
for (nm in c("populations", "datasets", "datasets_bias", "landscapes")) file.copy(file.path(td, paste0(nm, ".tsv")), file.path(td2, paste0(nm, ".tsv")))
write.table(pops[, "population_id", drop = FALSE], file.path(td2, "populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ok(grepl("no `split` column", tryCatch(kn_split_guard_install(td2), error = function(e) conditionMessage(e))), "install refuses a design table without a split column")
ok(grepl("not found", tryCatch(kn_split_guard_install(file.path(tmp, "nowhere")), error = function(e) conditionMessage(e))), "install refuses a missing tables folder")
kn_split_guard_uninstall()

# ---- 2. the real design tables ----------------------------------------------------------------------------
real <- file.path(study, "design", "tables")
P <- read.delim(file.path(real, "populations.tsv"), stringsAsFactors = FALSE, colClasses = "character")
D <- read.delim(file.path(real, "datasets.tsv"), stringsAsFactors = FALSE, colClasses = "character")
B <- read.delim(file.path(real, "datasets_bias.tsv"), stringsAsFactors = FALSE, colClasses = "character")
kn_split_guard_install(real)
ok(sum(P$split == "development") == 1600L && sum(P$split != "development") == 1960L, "real populations: 1,600 development + 1,960 sealed")
sp <- P$population_id[P$split != "development"]; dp <- P$population_id[P$split == "development"]
sd <- D$dataset_id[D$split != "development"]; dd <- D$dataset_id[D$split == "development"]
sb <- B$bias_dataset_id[B$split != "development"]; db <- B$bias_dataset_id[B$split == "development"]
ok(all(vapply(sp, function(x) sealed_err(.ksg_assert(file.path("/x/pop", paste0(x, ".rds")))), NA)), "every sealed population id refused (1,960)")
ok(all(vapply(sd, function(x) sealed_err(.ksg_assert(file.path("/x/ds", paste0(x, ".rds")))), NA)), "every sealed data set id refused (21,560)")
ok(all(vapply(sb, function(x) sealed_err(.ksg_assert(file.path("/x/bias", paste0(x, ".rds")))), NA)), "every sealed bias data set id refused (15,680)")
ok(all(vapply(dp, function(x) identical(cls(.ksg_assert(file.path("/x/pop", paste0(x, ".rds")))), "none"), NA)), "every development population id passes (1,600)")
ok(all(vapply(dd, function(x) identical(cls(.ksg_assert(file.path("/x/ds", paste0(x, ".rds")))), "none"), NA)), "every development data set id passes (17,600)")
ok(all(vapply(db, function(x) identical(cls(.ksg_assert(file.path("/x/bias", paste0(x, ".rds")))), "none"), NA)), "every development bias data set id passes (12,800)")
fd <- file.path(tmp, paste0(dd[1L], ".rds")); saveRDS(1, fd)
ok(identical(readRDS(fd), 1), "readRDS of a real development data-set id (temp file) works")
ok(sealed_err(readRDS(file.path(tmp, paste0(sd[1L], ".rds")))), "readRDS of a real sealed data-set id refused (file does not exist; the guard stops first)")

L <- read.delim(file.path(real, "landscapes.tsv"), stringsAsFactors = FALSE, colClasses = "character")
ok(sum(L$split != "development") == 1125L && sum(L$split == "development") == 915L, "real landscapes: 915 development + 1,125 sealed")
ok(all(vapply(L$landscape_id[L$split != "development"], function(x) sealed_err(.ksg_assert(file.path("/x/ls", paste0(x, "__abm_karst.rds")))), NA)), "F4: every sealed landscape id refused (1,125)")
ok(all(vapply(L$landscape_id[L$split == "development"], function(x) identical(cls(.ksg_assert(file.path("/x/ls", paste0(x, "__abm_karst.rds")))), "none"), NA)), "F4: every development landscape id passes (915)")
# F3: forms with an id anywhere in the name, on every id of the four tables; the component rule is called directly (fast)
lk <- .ksg_lookup()
forms <- list(function(i) paste0(i, ".rds"), function(i) paste0("fit_", i, ".rds"), function(i) paste0("block_003__", i, ".rds.run.tsv"),
              function(i) paste0(i, "_fit.rds"), function(i) paste0("003_", i, "__x.rds.tmp12"))
sweep <- function(ids) vapply(forms, function(f) sum(vapply(ids, function(i) .ksg_sealed_component(f(i), lk), NA)), 0L)
sealed_ids <- c(sp, sd, sb, L$landscape_id[L$split != "development"])
dev_ids <- c(dp, dd, db, L$landscape_id[L$split == "development"])
r_s <- sweep(sealed_ids); r_d <- sweep(dev_ids)
cat(sprintf("  sealed ids %d refused per form: %s; development ids %d refused per form: %s\n", length(sealed_ids), paste(r_s, collapse = "/"), length(dev_ids), paste(r_d, collapse = "/")))
ok(all(r_s == length(sealed_ids)), sprintf("F3: all %d sealed ids (populations, data sets, bias data sets, landscapes) refused in 5 file-name forms", length(sealed_ids)))
ok(all(r_d == 0L), sprintf("F3: none of %d development ids (populations, data sets, bias data sets, landscapes) refused in the same 5 forms", length(dev_ids)))
ok(nrow(kn_dev_rows(D)) == 17600L && nrow(kn_dev_rows(P)) == 1600L && nrow(kn_dev_rows(B)) == 12800L, "kn_dev_rows on the three real tables: 17,600 / 1,600 / 12,800")
kn_split_guard_uninstall()

# ---- 3. static check ------------------------------------------------------------------------------------
sc <- file.path(tmp, "scripts"); dir.create(sc)
writeLines(c("pop <- readRDS(file.path(root, paste0(t$population_id, '.rds')))"), file.path(sc, "runner_unguarded.R"))
writeLines(c("source('R/kn_split_guard.R')", "tab <- kn_split_guard_start('tasks_datasets.tsv')", "x <- readRDS(pop_file)"), file.path(sc, "runner_guarded.R"))
writeLines(c("source('R/kn_split_guard.R')", "kn_split_guard_install()", "d <- read.delim('datasets.tsv')"), file.path(sc, "runner_guarded_install.R"))
writeLines(c("d <- read.delim('design/tables/datasets.tsv')"), file.path(sc, "runner_table_only.R"))
writeLines(c("tab <- kn_dev_rows(read.delim('populations.tsv'))"), file.path(sc, "runner_filter_only.R"))
writeLines(c("# reads populations.tsv with readRDS(pop_file) -- comment only", "x <- 1 + 1"), file.path(sc, "not_a_reader.R"))
writeLines(c("y <- 'a # not a comment: population_id'", "z <- readRDS('file.rds')  # population_id in a comment"), file.path(sc, "hash_in_string.R"))
writeLines(c("print(sessionInfo())"), file.path(sc, "unrelated.R"))
writeLines(c("# population_id readRDS(", "# kn_split_guard_start(", "x <- 1"), file.path(sc, "guard_in_comment_only.R"))
res <- kn_split_guard_static_check(sc)
un <- basename(res$unguarded)
ok(setequal(un, c("runner_unguarded.R", "runner_table_only.R", "runner_filter_only.R", "hash_in_string.R")),
   sprintf("static check flags the unguarded readers (%s)", paste(sort(un), collapse = ", ")))
ok(!any(c("runner_guarded.R", "runner_guarded_install.R", "not_a_reader.R", "unrelated.R", "guard_in_comment_only.R") %in% un), "static check passes guarded runners and ignores comment-only mentions")
ok(res$scanned == 9L && res$readers == 6L && res$guarded == 2L, sprintf("counts: scanned %d, readers %d, guarded %d", res$scanned, res$readers, res$guarded))
ex <- kn_split_guard_static_check(sc, exclude = file.path(sc, "runner_unguarded.R"))
ok(!("runner_unguarded.R" %in% basename(ex$unguarded)), "--exclude skips a file by path")
ok(length(kn_split_guard_static_check(file.path(sc, "runner_guarded.R"))$unguarded) == 0L, "a single guarded file passes")
ok(length(kn_split_guard_static_check(file.path(tmp, "nowhere"))$unguarded) == 0L, "a missing path scans nothing")
# command line: exit codes
chk <- file.path(study, "R", "kn_split_guard_check.R")
rs <- file.path(R.home("bin"), "Rscript")
st1 <- suppressWarnings(system2(rs, c(chk, file.path(sc, "runner_unguarded.R")), stdout = FALSE, stderr = FALSE))
st0 <- suppressWarnings(system2(rs, c(chk, file.path(sc, "runner_guarded.R")), stdout = FALSE, stderr = FALSE))
st2 <- suppressWarnings(system2(rs, c(chk), stdout = FALSE, stderr = FALSE))
ok(identical(st1, 1L) && identical(st0, 0L) && identical(st2, 2L), sprintf("command line exit codes: unguarded %s, guarded %s, no argument %s", st1, st0, st2))

cat(if (fails == 0L) "ALL PASS\n" else sprintf("%d FAILED\n", fails))
if (fails > 0L) quit(status = 1L)
