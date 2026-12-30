# kn_ua_s4_why14.R -- line UA, step 4.1b, by the main session: why the forecast record and the stored score unit of default KARST disagree in 14 coupled held-out data sets.
# Cut from R/kn_ua_s4_gaps.R (0953b8aa); four parts by array index; states and counts only.
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
})
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_ua_lib_Ver2.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
kua_guard(KN_STUDY)
invisible(kn_split_guard_start())
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten")
# ---- statements 1 and 2 ----
u <- rbind(kua_unit_rows("own", KN_STUDY), kua_unit_rows("cpl", KN_STUDY))
stopifnot(!anyDuplicated(u$dataset_id))
u$ua_group <- kua_data_group(u)
sp <- kua_read_plain(file.path(KN_STUDY, "design", "tables", "ua_split_bases.tsv"))
u$half <- sp$ua_half[match(paste(u$ua_group, u$base_seed), paste(sp$group, sp$base_seed))]
u <- u[u$ua_group == "stageC_old" & u$half %in% "heldout", , drop = FALSE]
part <- as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID")); u <- u[seq_len(nrow(u)) %% 4L == part - 1L, , drop = FALSE]
stopifnot(all(grepl(KUA$design_re, u$design_id)), !anyNA(u$half))
cat("data sets to look at:", nrow(u), "; rates of the coupled ones:", paste(sort(unique(u$rate_id[u$ua_group == "stageC_old"])), collapse = " "), "\n")

one <- function(row) {
  d <- row$dataset_id; rate <- row$rate_id
  ur <- kua_unit_record(KN_STUDY, row)
  if (nzchar(ur$problem)) return(data.frame(state = paste("no unit record:", ur$problem), unit_ok = NA, us = "", days = ""))
  a <- intersect(strsplit(row$arms, ";", fixed = TRUE)[[1L]], c("oracle", "both"))
  stopifnot(length(a) == 1L)
  k <- ur$arms[[a]]; k <- k[k$member == "K0", , drop = FALSE]
  replacement <- row$which != "own" || identical(paste(unique(as.character(k$source_member)), collapse = " | "), "F-L2d-U0")
  p <- kua_place("K0", a, rate, replacement)
  f <- kn_run2_out_file(kua_abs(kua_fc_root(row$which, "K0", a, replacement), KN_STUDY), list(kind = "forecast", method = p$method, rate_id = rate, row_id = kua_fc_id(d, p)))
  st <- kua_record_state(f, NA_character_)
  unit_ok <- any(k$status == "ok"); us <- paste(sort(unique(as.character(k$status))), collapse = "+")
  if (!st$done) return(data.frame(state = paste("no forecast record:", st$reason), unit_ok = unit_ok, us = us, days = ""))
  rec <- kua_read_rds(f)
  stopifnot(identical(as.character(rec$dataset_id), d))
  data.frame(state = if (any(rec$status == "ok")) "forecast" else "record without a day ok", unit_ok = unit_ok, us = us, days = paste(as.character(rec$status), collapse = ","))
}
r <- vector("list", nrow(u))
for (i in seq_len(nrow(u))) {
  r[[i]] <- one(as.list(u[i, ]))
  if (i %% 250L == 0L) cat("data set", i, "of", nrow(u), format(Sys.time(), "%H:%M:%S"), "\n")
}
u <- cbind(u, do.call(rbind, r))
u$has <- u$state == "forecast"
cat("\n## states by group\n"); print(table(u$ua_group, u$state))
cat("\n## data sets where the stored score unit and the forecast record disagree:", sum(u$unit_ok %in% TRUE != u$has), "\n")


cat("PART", part, "\n"); x <- as.data.frame(table(record = u$state, unit_ok = u$unit_ok, unit_status = u$us), stringsAsFactors = FALSE); x <- x[x$Freq > 0, ]
for (i in seq_len(nrow(x))) cat("ROW\t", x$record[i], "\t", x$unit_ok[i], "\t", x$unit_status[i], "\t", x$Freq[i], "\n", sep = "")
w <- u$has & !(u$unit_ok %in% TRUE); for (i in which(w)) cat("SET\t", u$dataset_id[i], "\t", u$days[i], "\t", u$us[i], "\n", sep = "")
