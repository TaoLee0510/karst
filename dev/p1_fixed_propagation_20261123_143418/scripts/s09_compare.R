# Step 09 (local, after s07_analysis.R and the RED recheck job): final checks.
#   Rscript scripts/s09_compare.R SMAX      -> qa/final_checks.tsv
# 1. the separate scorer's rows of ORIGIN_A (results/qa/recheck.rds) against scores/paired_rows.tsv
# 2. reruns identical to the locked files, the bottleneck survival check, frozen inputs vs OLD
# 3. attribution identities (qa/analysis_checks.tsv from s07)
# 4. hashes: input copies, frozen code and scoring lists (with the change log), lock files present
# 5. read-only roots: no file under the OLD/TTR/FD run folders newer than the start of this run;
#    worktree status now vs at the start
args <- commandArgs(TRUE); SMAX <- as.integer(args[[1]])
chk <- list(); add <- function(item, value, pass) chk[[length(chk) + 1L]] <<- data.frame(item = item, value = as.character(value), pass = pass)
rc <- readRDS("results/qa/recheck.rds")
if (rc$seeds != SMAX) stop("recheck ran with ", rc$seeds, " seeds, analysis with ", SMAX)
P <- utils::read.delim("scores/paired_rows.tsv", stringsAsFactors = FALSE)
s <- rc$scores_A; m <- P[match(s$key, P$key), ]
cols <- c("L_K_AB", "L_N_AB", "L_K_DA", "L_N_DA", "L_P")
d <- max(abs(as.matrix(s[, cols]) - as.matrix(m[, cols])))
add(sprintf("1. separate scorer vs paired_rows, %s, %d rows x %s", rc$origin_A, nrow(s), paste(cols, collapse = ",")), signif(d, 3), d <= 1e-9)
add("1. that origin's rows", paste(s$key, collapse = " "), TRUE)
rr <- rc$reruns
for (i in seq_len(nrow(rr))) add(sprintf("%s. rerun %s %s %s (seeds %s) identical to locked", rr$part[i], rr$origin[i], rr$method[i], rr$arm[i], rr$seeds[i]),
                                 rr$identical_to_locked[i], isTRUE(rr$identical_to_locked[i]))
nat <- rr[!is.na(rr$native_alfakR_seeds_1_3), ]
for (i in seq_len(nrow(nat))) add(sprintf("1. %s %s AB seeds 1-3 equal to the image's alfakR::run_karyotype_abm", nat$origin[i], nat$method[i]),
                                  nat$native_alfakR_seeds_1_3[i], isTRUE(nat$native_alfakR_seeds_1_3[i]))
sv <- rc$survival
if (!is.null(sv$item)) {
  add(sprintf("2. bottleneck %s FB seed 1 K, step %d, r %.4g: logged total before = dump total", sv$origin[1], sv$step[1], sv$r[1]),
      paste(sv$logged_total_before[1], sv$cells_before[1]), sv$logged_total_before[1] == sv$cells_before[1])
  for (i in seq_len(nrow(sv))) add(sprintf("2. %s: theory mean %.2f, sim mean %.2f (sd %.2f), logged %g", sv$item[i], sv$theory_mean[i], sv$sim_mean[i], sv$sim_sd[i], sv$logged[i]),
      sprintf("inside [%.1f, %.1f]", sv$sim_q001[i], sv$sim_q999[i]), isTRUE(sv$logged_inside[i]) && abs(sv$sim_mean[i] - sv$theory_mean[i]) <= 4 * sv$sim_sd[i] / sqrt(2000) + 1e-3)
}
fo <- rc$frozen_vs_old
add("4. frozen E/K/N of the 41 origins re-hashed from the OLD fitness files", sprintf("%d of %d match", sum(fo$E & fo$K & fo$N), nrow(fo)), all(fo$E & fo$K & fo$N))
ac <- tryCatch(utils::read.delim("qa/analysis_checks.tsv", stringsAsFactors = FALSE), error = function(e) NULL)
if (!is.null(ac)) for (i in seq_len(nrow(ac))) add(paste("3.", ac$check[i], "|", ac$item[i]), ac$value[i], as.logical(ac$pass[i]))
sh <- function(f) unname(tools::md5sum(f))
sha <- function(f) sub(" .*$", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
ic <- readLines("manifest/inputs_copied_sha256.txt"); ic <- ic[nzchar(ic)]
okc <- vapply(ic, function(l) { h <- sub(" .*$", "", l); f <- sub("^[^ ]+ +", "", l); file.exists(f) && identical(sha(f), h) }, TRUE)
add("4. input copies and their read-only sources re-hashed (manifest/inputs_copied_sha256.txt)", sprintf("%d of %d", sum(okc), length(okc)), all(okc))
ch <- utils::read.delim("manifest/changes.tsv", stringsAsFactors = FALSE, colClasses = "character")
for (lst in c("manifest/frozen_code_sha256.txt", "manifest/frozen_scoring_sha256.txt")) {
  l <- grep("^[0-9a-f]{64}  ", readLines(lst), value = TRUE); h <- sub("  .*$", "", l); f <- sub("^[0-9a-f]{64}  ", "", l)
  cur <- vapply(f, sha, ""); same <- cur == h
  # a file that differs from the list must be the result of a logged change (its current hash is the change's new hash)
  logged <- vapply(seq_along(f), function(i) same[i] || cur[i] %in% ch[[5]][ch[[3]] == f[i]], TRUE)
  add(sprintf("4. %s: files equal to the list / explained by manifest/changes.tsv", lst), sprintf("%d equal, %d by a logged change, of %d", sum(same), sum(logged & !same), length(f)), all(logged))
}
rcode <- tryCatch(readLines("qa/red_code_sha256.txt"), error = function(e) character(0))
if (length(rcode)) { h <- sub("  .*$", "", rcode); f <- sub("^[0-9a-f]{64}  ", "", rcode); okf <- file.exists(f) & vapply(seq_along(f), function(i) file.exists(f[i]) && identical(sha(f[i]), h[i]), TRUE)
  add("4. RED code folder equal to this run's scripts/hpc/tasks/config/protocol", sprintf("%d of %d equal%s", sum(okf), length(f), if (any(!okf)) paste0("; differ: ", paste(f[!okf], collapse = " ")) else ""), all(okf))
} else add("4. RED code folder hashes", "missing", FALSE)
lk <- list.files("results/locks", pattern = "^lock_.*\\.sha256$")
add("4. prediction locks present (verified on RED: qa/lock_verify.txt)", paste(lk, collapse = " "), length(lk) >= 1)
lv <- tryCatch(readLines("qa/lock_verify.txt"), error = function(e) "missing")
add("4. RED sha256sum -c of every lock", paste(grep("sha256:", lv, value = TRUE), collapse = " | "), any(grepl("^(ALL OK|FAILED 0 of)", lv)))
add("4. prediction files made read-only (chmod a-w; the SMB-backed share ignores chmod)", paste(grep("writable", lv, value = TRUE), collapse = " "), NA)
start <- as.POSIXct("2026-11-23 14:34:18")
for (r in c("../p1_p2_20261121_2328", "../two_timepoint_reliability_20261122_152133", "../forecast_diag_20261123_101435")) {
  f <- list.files(r, recursive = TRUE, full.names = TRUE, all.files = TRUE); f <- f[file.exists(f)]
  nw <- f[file.mtime(f) > start]
  add(sprintf("5. local %s: files modified after the start of this run", basename(r)), if (length(nw)) paste(utils::head(nw, 5), collapse = " ") else "none", !length(nw))
}
rv <- tryCatch(readLines("qa/red_readonly_check.txt"), error = function(e) "missing")
add("5. RED read-only roots: files modified after the start of this run", paste(rv, collapse = " | "), any(grepl("^none", rv)) && !any(grepl("missing", rv)))
st0 <- readLines("manifest/worktree_status_start.txt"); st1 <- system2("git", c("-C", "../..", "status", "--porcelain"), stdout = TRUE)
st1 <- st1[!grepl("dev/p1_fixed_propagation_20261123_143418", st1)]
add("5. worktree entries outside this run that changed since the start (git status --porcelain)",
    { d1 <- setdiff(st1, st0); d0 <- setdiff(st0, st1); if (length(d1) + length(d0)) paste(c(paste("+", d1), paste("-", d0)), collapse = " ; ") else "none" }, TRUE)
out <- do.call(rbind, chk)
utils::write.table(out, "qa/final_checks.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(out, right = FALSE); cat("all pass:", all(out$pass %in% c(TRUE, NA)), "\n")
