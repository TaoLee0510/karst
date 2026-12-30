# kn_ua_s4_gaps.R -- line UA, step 4.1b (UA_4.1): three statements of the first pages counted again from the stored records. Counts only: no score, distance or fitted value is printed. A new file.
#   Rscript R/kn_ua_s4_gaps.R      (one core; writes results_hpc/ua/ua_s4_20261229/gaps.tsv, never over an existing file)
#  1, 2: data sets from the stored unit tables of line L2d (development rows, through the split guard), frame of design/D_UA_STAGE2B_r3.md part 2; a forecast of default KARST exists when the stored
#        forecast record at the true rate is complete and at least one forecast day has status ok. 3: the scorer's map records of module M2 (rule four, study nodes, cell event, arm oracle).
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
out_dir <- file.path(KN_STUDY, "results_hpc", "ua", "ua_s4_20261229")
out_file <- file.path(out_dir, "gaps.tsv")
if (file.exists(out_file)) stop("refused: gaps.tsv exists")

# ---- statements 1 and 2 ----
u <- rbind(kua_unit_rows("own", KN_STUDY), kua_unit_rows("cpl", KN_STUDY))
stopifnot(!anyDuplicated(u$dataset_id))
u$ua_group <- kua_data_group(u)
sp <- kua_read_plain(file.path(KN_STUDY, "design", "tables", "ua_split_bases.tsv"))
u$half <- sp$ua_half[match(paste(u$ua_group, u$base_seed), paste(sp$group, sp$base_seed))]
u <- u[(u$ua_group %in% c("pool3", "stageC_old") & u$half %in% "heldout") | (u$ua_group == "bg-G" & u$rate_id == "lit3"), , drop = FALSE]
stopifnot(all(grepl(KUA$design_re, u$design_id)), !anyNA(u$half))
cat("data sets to look at:", nrow(u), "; rates of the coupled ones:", paste(sort(unique(u$rate_id[u$ua_group == "stageC_old"])), collapse = " "), "\n")

one <- function(row) {
  d <- row$dataset_id; rate <- row$rate_id
  ur <- kua_unit_record(KN_STUDY, row)
  if (nzchar(ur$problem)) return(data.frame(state = paste("no unit record:", ur$problem), unit_ok = NA))
  a <- intersect(strsplit(row$arms, ";", fixed = TRUE)[[1L]], c("oracle", "both"))
  stopifnot(length(a) == 1L)
  k <- ur$arms[[a]]; k <- k[k$member == "K0", , drop = FALSE]
  replacement <- row$which != "own" || identical(paste(unique(as.character(k$source_member)), collapse = " | "), "F-L2d-U0")
  p <- kua_place("K0", a, rate, replacement)
  f <- kn_run2_out_file(kua_abs(kua_fc_root(row$which, "K0", a, replacement), KN_STUDY), list(kind = "forecast", method = p$method, rate_id = rate, row_id = kua_fc_id(d, p)))
  st <- kua_record_state(f, NA_character_)
  unit_ok <- any(k$status == "ok")
  if (!st$done) return(data.frame(state = paste("no forecast record:", st$reason), unit_ok = unit_ok))
  rec <- kua_read_rds(f)
  stopifnot(identical(as.character(rec$dataset_id), d))
  data.frame(state = if (any(rec$status == "ok")) "forecast" else "record without a day ok", unit_ok = unit_ok)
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

res <- list()
add <- function(statement, stated, found) res[[length(res) + 1L]] <<- data.frame(statement = statement, stated = as.character(stated), found = as.character(found),
                                                                             equal = if (identical(as.character(stated), as.character(found))) "yes" else "no")
own <- u[u$ua_group == "pool3", ]; cpl <- u[u$ua_group == "stageC_old", ]
add("1: own held-out data sets without a default KARST forecast", 119, sum(!own$has))
add("1: own held-out data sets", 754, nrow(own))
add("1: coupled held-out data sets without a default KARST forecast", 237, sum(!cpl$has))
add("1: coupled held-out data sets", 1080, nrow(cpl))
g <- u[u$ua_group == "bg-G", ]
bb <- do.call(rbind, lapply(split(g, paste(g$half, g$base_seed)), function(z) data.frame(half = z$half[1L], base = z$base_seed[1L], data_sets = nrow(z), with_forecast = sum(z$has))))
cat("\n## control background A (bg-G), rate lit3, by base\n"); print(bb, row.names = FALSE)
add("2: pilot bases of control A at lit3", 2, sum(bb$half == "pilot"))
add("2: pilot bases of control A at lit3 with a forecast", 2, sum(bb$half == "pilot" & bb$with_forecast > 0))
add("2: new (held-out) bases of control A at lit3", 2, sum(bb$half == "heldout"))
add("2: new (held-out) bases of control A at lit3 with a forecast", 0, sum(bb$half == "heldout" & bb$with_forecast > 0))

# ---- statement 3 ----
root <- file.path(KN_STUDY, "results_hpc", "ua", "ua_s3m2_20261229")
man_file <- file.path(root, "score_m2", "m2_manifest.tsv")
stopifnot(startsWith(kn_run2_sha256(man_file), "b4e6a39d"))
man <- kua_read_plain(man_file)
man <- man[man$role == "map_record" & startsWith(man$file, "map_units_u1/own/"), , drop = FALSE]
files <- list.files(file.path(root, "map_units_u1", "own"), pattern = "^task_[0-9]+\\.rds$")
stopifnot(nrow(man) > 0L, setequal(basename(man$file), files))
meta <- list(); cnt <- list()
for (i in seq_len(nrow(man))) {
  f <- file.path(root, man$file[i])
  stopifnot(identical(kn_run2_sha256(f), man$sha256[i]))
  x <- kua_read_rds(f)
  meta[[i]] <- x$meta[, c("dataset_id", "set", "base", "rate_id", "four")]
  y <- x$counts
  if (!is.null(y)) cnt[[i]] <- y[y$rule == "four" & y$nodes == "study" & y$cell == "event" & y$arm == "oracle" & y$form %in% c("U0", "U3"), c("dataset_id", "form", "n_low_den", "n_low")]
}
meta <- do.call(rbind, meta); cnt <- do.call(rbind, cnt)
stopifnot(!anyDuplicated(meta$dataset_id), !anyDuplicated(cnt[, c("dataset_id", "form")]))
cnt <- cnt[cnt$dataset_id %in% meta$dataset_id[meta$set == "own_pool3"], , drop = FALSE]
cnt$base <- as.character(meta$base[match(cnt$dataset_id, meta$dataset_id)])
by_form <- function(z, form) { y <- z[z$form == form & z$n_low_den > 0, ]; list(pairs = sum(y$n_low_den), low = sum(y$n_low), sets = nrow(y)) }
b <- do.call(rbind, lapply(split(cnt, cnt$base), function(z) {
  a <- by_form(z, "U0"); n <- by_form(z, "U3")
  data.frame(base = z$base[1L], rate = meta$rate_id[match(z$dataset_id[1L], meta$dataset_id)], sets_U0 = a$sets, sets_U3 = n$sets, pairs_U0 = a$pairs, pairs_U3 = n$pairs, low_U0 = a$low, low_U3 = n$low)
}))
b <- b[b$pairs_U0 >= 20 & b$sets_U0 >= 3 & b$pairs_U3 >= 20 & b$sets_U3 >= 3, , drop = FALSE]
b$diff <- b$low_U3 / b$pairs_U3 - b$low_U0 / b$pairs_U0
cat("\n## E, own landscapes, true rate: pairs by base that counts\n"); print(b, row.names = FALSE)
falls <- b$diff < -1e-12; rises <- b$diff > 1e-12
add("3: base landscapes that count", 11, nrow(b))
add("3: bases where E falls", 4, sum(falls))
add("3: bases where E rises", 0, sum(rises))
add("3: bases where E does not change", 7, sum(!falls & !rises))
add("3: falling bases whose fall is a single case", 1, sum(falls & b$low_U0 - b$low_U3 == 1 & b$pairs_U0 == b$pairs_U3))

res <- do.call(rbind, res)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
kn_run2_write_tsv(res, out_file)
cat("\n"); print(res, row.names = FALSE)
cat("written:", out_file, kn_run2_sha256(out_file), "\n")
