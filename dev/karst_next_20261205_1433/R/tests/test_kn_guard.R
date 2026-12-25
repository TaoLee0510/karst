# Test for R/kn_guard.R. Never reads a real file: probes are paths under each sealed root that
# are never opened (the guard stops first), plus temp files created here.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
source(file.path(study, "R", "kn_guard.R"))

fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
is_sealed_err <- function(expr) inherits(tryCatch({expr; NULL}, error = function(e) e), "kn_sealed_read")
is_out_err <- function(expr) inherits(tryCatch({expr; NULL}, error = function(e) e), "kn_outside_allowed_read")

# ---- 1. every root of the real register is refused, for every wrapped reader ----------------
reg_file <- file.path(study, "isolation", "SEALED.tsv")
reg <- read.delim(reg_file, stringsAsFactors = FALSE, quote = "", comment.char = "")
ok(nrow(reg) > 0 && all(c("root","machine","data_set","kind","seen_before","source_of_entry","verified","exception") %in% names(reg)), "register has the seven columns")
ok(all(reg$verified %in% c("yes","no")), "verified column is yes/no")
ok(all(reg$kind %in% c("cell-level","counts","fits on real data","derived results","allowed_simulation")), "register kinds are in the allowed set")
ok(all(reg$machine %in% c("mac","hpc","workstation")), "register machines are in the allowed set")
n <- kn_guard_install(reg_file, strict = FALSE)
ok(n > 10, sprintf("guard installed (%d wrapped bindings)", n))
exc <- reg$root[reg$kind == "allowed_simulation"]
ok(length(exc) > 0 && all(nzchar(reg$exception[reg$kind == "allowed_simulation"])), "exception rows carry a reason")
bad <- character(0)
for (root in reg$root[reg$kind != "allowed_simulation"]) {
  probe <- file.path(root, "__kn_probe_never_opened__.txt")
  res <- c(
    is_sealed_err(readRDS(probe)), is_sealed_err(read.table(probe)), is_sealed_err(read.csv(probe)),
    is_sealed_err(read.delim(probe)), is_sealed_err(readLines(probe)), is_sealed_err(file(probe, "r")),
    is_sealed_err(scan(probe, quiet = TRUE)), is_sealed_err(load(probe)), is_sealed_err(utils::read.csv2(probe)),
    is_sealed_err(source(probe)), is_sealed_err(gzfile(probe)))
  # a path to the root itself (a directory read)
  res <- c(res, is_sealed_err(readLines(root)))
  if (!all(res)) bad <- c(bad, root)
}
ok(length(bad) == 0, sprintf("all %d sealed roots refused by every reader", sum(reg$kind != "allowed_simulation")))
if (length(bad)) cat("  not refused: ", paste(bad, collapse = ", "), "\n")

# ---- 1a. carve-outs: exceptions are not refused, everything around them is --------------
n <- kn_guard_install(reg_file)
for (e in exc) ok(!is_sealed_err(suppressWarnings(readLines(file.path(e, "__probe__")))) && !is_out_err(suppressWarnings(readLines(file.path(e, "__probe__")))), paste("exception readable:", sub(".*benchmark_rc/", "", e)))
for (a in c("Results/review/data/sim/abm_karst/datasets/U0/x.rds", "Results/review/data/sim/design/designs.tsv", "Results/review/data/real/x",
            "Results/review/data/sim/abm_karst/truthX/x.rds", "Results/expansion/populations/replay/x.rds", "Data/software/extra/x", "Data/real/x", "Data/rc/x",
            "Results/review/fits/x", "Results/review/data/sim/design/family_targets.tsv", "Results/expansion/design/landscapes_built.tsv"))
  ok(is_sealed_err(readLines(file.path("/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc", a))), paste("around the exceptions still sealed:", a))
ok(!is_sealed_err(suppressWarnings(system("echo /share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/Data/software/SHA256SUMS", intern = TRUE))), "command naming an exception passes")
ok(is_sealed_err(system("echo /share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/Data/software/extra/x", intern = TRUE)), "command naming a neighbour of an exception refused")

# ---- 1b. allowed code, libraries and image of the rc clones are not sealed ------------------
n <- kn_guard_install(reg_file, allowed = c("/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/Code", "/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env", "/Users/4482173/Documents/GitHub/karst/benchmark/benchmark_rc/Code"))
ok(formals(kn_guard_install)$strict, "strict is TRUE by default")
for (a in c("/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/Code/env/lib/karst_50e5889/x",
            "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/Code/env/lib/alfak_main_4ad82b0/x",
            "/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif",
            "/Users/4482173/Documents/GitHub/karst/benchmark/benchmark_rc/Code/common/x.R"))
  ok(!is_sealed_err(suppressWarnings(readLines(a))), paste("not sealed:", sub(".*/karst/", "", a)))
for (a in c("/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/Results/x",
            "/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/data/x",
            "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/Data/x",
            "/Users/4482173/Documents/GitHub/karst/benchmark/benchmark_rc/Data/x"))
  ok(is_sealed_err(readLines(a)), paste("sealed:", sub(".*/karst/", "", a)))

# ---- 2. symlinks and spelling variants against a temporary register -------------------------
tmp <- normalizePath(tempfile("kn_test_"), mustWork = FALSE); dir.create(tmp)
tmp <- normalizePath(tmp)
sealed_dir <- file.path(tmp, "sealed_GBM"); dir.create(sealed_dir)
empty <- file.path(sealed_dir, "empty.txt"); file.create(empty)
open_dir <- file.path(tmp, "open"); dir.create(open_dir)
writeLines("a b\n1 2", file.path(open_dir, "fine.txt"))
invisible(file.symlink(empty, file.path(open_dir, "link_to_sealed.txt")))
file.symlink(empty, file.path(tmp, "SA609_named_link"))          # link named like a sealed data set
invisible(file.symlink(sealed_dir, file.path(open_dir, "dirlink")))
tmpreg <- file.path(tmp, "reg.tsv")
writeLines(c("root\tmachine\tdata_set\tkind\tseen_before\tsource_of_entry",
             paste(sealed_dir, "mac", "test", "counts", "none", "test", sep = "\t")), tmpreg)
kn_guard_install(tmpreg, allowed = open_dir, strict = FALSE)
ok(is_sealed_err(readLines(empty)), "direct read of file under temp sealed root refused")
ok(is_sealed_err(readLines(file.path(open_dir, "link_to_sealed.txt"))), "symlink to sealed file refused")
ok(is_sealed_err(readLines(file.path(tmp, "SA609_named_link"))), "symlink named like a data set refused")
ok(is_sealed_err(readLines(file.path(open_dir, "dirlink", "empty.txt"))), "path through a directory symlink refused")
ok(is_sealed_err(readRDS(file.path(open_dir, "..", "sealed_GBM", "x.rds"))), "path with .. refused (file not existing)")
ok(is_sealed_err(read.csv(file.path(sealed_dir, "sub", "deeper", "none.csv"))), "non-existing deep path refused before open")
ok(!is_sealed_err(readLines(file.path(tmp, "sealed_GBM_other_not_under"))), "sibling with common prefix is not refused (error is file-not-found only)")
# allowed reads pass
x <- tryCatch(read.table(file.path(open_dir, "fine.txt"), header = TRUE), error = function(e) e)
ok(is.data.frame(x) && nrow(x) == 1, "read.table under allowed root passes")
ok(identical(readLines(file.path(open_dir, "fine.txt"))[1], "a b"), "readLines under allowed root passes")
f_rds <- file.path(open_dir, "x.rds"); saveRDS(1:3, f_rds)
ok(identical(readRDS(f_rds), 1:3), "readRDS under allowed root passes")
# a connection object is not a path and is not blocked
con <- file(file.path(open_dir, "fine.txt")); ok(length(readLines(con)) == 2, "connection objects pass"); close(con)
# strict mode
kn_guard_install(tmpreg, allowed = open_dir, strict = TRUE)
ok(is_out_err(readLines(file.path(path.expand("~"), "kn_never_opened.txt"))), "strict: path outside allowed roots refused")
ok(identical(readLines(file.path(open_dir, "fine.txt"))[1], "a b"), "strict: allowed root passes")
ok(is_sealed_err(readLines(empty)), "strict: sealed still refused with sealed class")

# ---- 3. holes found by A5 (A2-3), strict mode as default ----------------------------------
ok(is_sealed_err(readLines(url(paste0("file://", empty)))), "url('file://') of a sealed file refused")
ok(is_sealed_err(readRDS(gzcon(url(paste0("file://", empty))))), "gzcon(url('file://')) refused")
ok(is_sealed_err(file.copy(empty, file.path(tempdir(), "copy.txt"))), "file.copy source in sealed root refused")
ok(!file.exists(file.path(tempdir(), "copy.txt")), "  and no copy was made")
ok(is_sealed_err(file.rename(empty, file.path(tempdir(), "moved.txt"))), "file.rename source refused")
ok(is_sealed_err(file.link(empty, file.path(tempdir(), "hl.txt"))), "file.link source refused")
ok(is_sealed_err(file.append(file.path(open_dir, "fine.txt"), empty)), "file.append source refused")
ok(is_sealed_err(pipe(paste("cat", empty))), "pipe() of a command naming a sealed file refused")
ok(is_sealed_err(system(paste("cat", empty), intern = TRUE)), "system() naming a sealed file refused")
ok(is_sealed_err(system2("cat", empty, stdout = TRUE)), "system2() naming a sealed file refused")
ok(is_sealed_err(system(paste("cd", sealed_dir, "&& cat empty.txt"), intern = TRUE)), "system() naming the sealed root refused")
ok(!is_sealed_err(system("echo hello", intern = TRUE)), "harmless system() passes")
ok(is_sealed_err(tools::md5sum(empty)), "tools::md5sum of a sealed file refused")
ok(is_sealed_err(utils::untar(empty, list = TRUE)), "untar of a sealed file refused")
ok(is_sealed_err(utils::unzip(empty, list = TRUE)), "unzip of a sealed file refused")
ok(is_sealed_err(unz(empty, "x")), "unz of a sealed file refused")
if (requireNamespace("data.table", quietly = TRUE)) {
  kn_guard_install(tmpreg, allowed = open_dir)
  ok(is_sealed_err(data.table::fread(cmd = paste("cat", empty))), "fread(cmd =) naming a sealed file refused")
  ok(is_sealed_err(data.table::fread(empty)), "fread(path) refused")
} else cat("SKIP data.table not installed\n")
kn_guard_install(tmpreg, allowed = open_dir)
alias <- paste0("/System/Volumes/Data", empty)
if (file.exists(alias)) ok(is_sealed_err(readLines(alias)), "/System/Volumes/Data alias of a sealed file refused (temp)") else cat("SKIP no firmlink here\n")
kn_guard_install(reg_file)
ok(is_sealed_err(readLines("/System/Volumes/Data/Users/4482173/Documents/GitHub/ALFA-K/data/__probe__")), "firmlink alias of a real sealed root refused")
ok(is_sealed_err(readLines(file.path(path.expand("~"), "Documents", "GitHub", "ALFA-K", "data", "__probe__"))), "~ spelling of a real sealed root refused")
ok(is_out_err(readLines(file.path(path.expand("~"), "kn_never_opened.txt"))), "default strict: outside allowed refused")
ok(is_out_err(file.copy(file.path(path.expand("~"), "kn_never_opened.txt"), file.path(tempdir(), "c2"))), "strict: file.copy from outside refused")
kn_guard_uninstall()
ok(length(readLines(file.path(open_dir, "fine.txt"))) == 2, "after uninstall reads pass again")
ok(inherits(tryCatch(readLines(empty), error = function(e) e), "error") == FALSE, "after uninstall the (empty) sealed temp file reads")
# idempotent install
kn_guard_install(tmpreg); kn_guard_install(tmpreg); kn_guard_uninstall()
ok(is.function(base::readLines) && length(readLines(empty)) == 0, "double install then uninstall restores base")
unlink(tmp, recursive = TRUE)
cat(if (fails == 0) "ALL PASS\n" else sprintf("%d FAILED\n", fails))
quit(status = if (fails == 0) 0 else 1)
