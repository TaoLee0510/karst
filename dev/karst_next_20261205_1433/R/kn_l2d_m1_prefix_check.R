# kn_l2d_m1_prefix_check.R (new; brief L2D_M1.16p) -- independent check that the pilot's task rows are the first rows of the core's (line L2d, step M1.16).
# Usage: Rscript R/kn_l2d_m1_prefix_check.R PILOT_TABLES_DIR CORE_TABLES_DIR OUT_TSV
# The task tables hold a `split` column, so every one is read through kn_split_guard_start() (as R/kn_l2d_m1_tables_Ver2.R does); the manifests have no
# such column and are read plainly. No row is printed or written: the output TSV holds counts and PASS/FAIL per item only.
if (!nzchar(Sys.getenv("KN_STUDY"))) {
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(f), "..")))
}
KS <- Sys.getenv("KN_STUDY")
source(file.path(KS, "R", "kn_split_guard.R"))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3L) stop("usage: kn_l2d_m1_prefix_check.R PILOT_TABLES_DIR CORE_TABLES_DIR OUT_TSV", call. = FALSE)
pdir <- args[[1L]]; cdir <- args[[2L]]; out <- args[[3L]]
files <- c(populations = "l2d_m1_populations.tsv", record_days = "l2d_m1_record_days.tsv", datasets = "l2d_m1_datasets.tsv",
           fits = "l2d_m1_fits.tsv", forecasts = "l2d_m1_forecasts.tsv")
want_pilot <- c(populations = 45L, datasets = 405L, fits = 1215L, forecasts = 2565L)
want_core <- c(populations = 240L, record_days = 15L, datasets = 2160L, fits = 6480L, forecasts = 13680L)
res <- list()
add <- function(item, observed, expected, pass) res[[length(res) + 1L]] <<- data.frame(item = item, observed = as.character(observed), expected = as.character(expected), result = if (isTRUE(pass)) "PASS" else "FAIL", stringsAsFactors = FALSE)
P <- list(); C <- list()
for (k in names(files)) { P[[k]] <- kn_split_guard_start(file.path(pdir, files[[k]])); C[[k]] <- kn_split_guard_start(file.path(cdir, files[[k]])) }

# ---- 1. counts, columns, prefix -------------------------------------------------------------------------------------------------------------
for (k in names(files)) {
  np <- nrow(P[[k]]); nc <- nrow(C[[k]])
  if (k %in% names(want_pilot)) add(paste0(k, ": pilot rows"), np, want_pilot[[k]], np == want_pilot[[k]])
  else add(paste0(k, ": pilot rows (whatever the pilot has)"), np, "record only", TRUE)
  add(paste0(k, ": core rows"), nc, want_core[[k]], nc == want_core[[k]])
  same_cols <- identical(names(P[[k]]), names(C[[k]]))
  add(paste0(k, ": same columns, same order"), same_cols, TRUE, same_cols)
  if (same_cols && nc >= np) {
    pre <- C[[k]][seq_len(np), , drop = FALSE]; rownames(pre) <- NULL; pp <- P[[k]]; rownames(pp) <- NULL
    bad <- names(pp)[!vapply(names(pp), function(n) identical(as.character(pp[[n]]), as.character(pre[[n]])), TRUE)]
    add(paste0(k, ": pilot rows = first ", np, " core rows, every column (columns that differ)"), length(bad), 0L, length(bad) == 0L)
  } else add(paste0(k, ": pilot rows = first core rows"), "not comparable", "equal", FALSE)
}

# ---- 2. the core's remaining rows are new (ids, seeds, seed keys) -------------------------------------------------------------------------------
np <- nrow(P$populations); rem <- C$populations[-seq_len(np), , drop = FALSE]; prem <- C$populations[seq_len(np), , drop = FALSE]
add("populations: duplicate ids in core", sum(duplicated(C$populations$population_id)), 0L, !anyDuplicated(C$populations$population_id))
add("populations: remaining ids equal to a pilot id", sum(rem$population_id %in% P$populations$population_id), 0L, !any(rem$population_id %in% P$populations$population_id))
key <- function(x) paste(x$base_seed, x$generator, x$rate_id, x$rule_id, sep = "|")
add("populations: duplicate (seed key, condition) in core", sum(duplicated(paste(key(C$populations), C$populations$condition_id))), 0L, !anyDuplicated(paste(key(C$populations), C$populations$condition_id)))
shared <- intersect(key(rem), key(P$populations))
sh_pairs_ok <- all(vapply(shared, function(s) all(rem$condition_id[key(rem) == s] != "G-w0p8") , TRUE))
add("populations: seed keys of remaining rows shared with a pilot row (only across conditions, as decision 8)", length(shared), "record only; none within the pilot's own condition", sh_pairs_ok)
add("populations: remaining rows sharing a pilot row's seed key, same condition", sum(key(rem) %in% key(P$populations) & rem$condition_id %in% unique(P$populations$condition_id)), 0L,
    sum(key(rem) %in% key(P$populations) & rem$condition_id %in% unique(P$populations$condition_id)) == 0L)
# seed one-to-one with key
ok11 <- all(tapply(C$populations$pop_seed, key(C$populations), function(v) length(unique(v))) == 1L) && length(unique(C$populations$pop_seed)) == length(unique(key(C$populations)))
add("populations: pop_seed one-to-one with the seed key", ok11, TRUE, ok11)
add("populations: remaining pop_seed values equal to a pilot's, outside shared keys", sum(rem$pop_seed %in% P$populations$pop_seed & !(key(rem) %in% key(P$populations))), 0L,
    sum(rem$pop_seed %in% P$populations$pop_seed & !(key(rem) %in% key(P$populations))) == 0L)
cond_a <- sort(unique(C$populations$condition_id))
add("populations: conditions in core", paste(cond_a, collapse = ","), "G-w0p8,MD-G0p8-chr-x1p3", identical(cond_a, c("G-w0p8", "MD-G0p8-chr-x1p3")))
ksh <- length(intersect(key(C$populations[C$populations$condition_id == "G-w0p8", ]), key(C$populations[C$populations$condition_id == "MD-G0p8-chr-x1p3", ])))
add("populations: seed keys shared by the two conditions", ksh, "expected: every key of one condition is in the other (120)", ksh == 120L && ksh == length(unique(key(C$populations))))
for (k in c("datasets")) {
  r <- C[[k]][-seq_len(nrow(P[[k]])), , drop = FALSE]
  add(paste0(k, ": duplicate ids in core"), sum(duplicated(C[[k]]$dataset_id)), 0L, !anyDuplicated(C[[k]]$dataset_id))
  add(paste0(k, ": remaining ids equal to a pilot id"), sum(r$dataset_id %in% P[[k]]$dataset_id), 0L, !any(r$dataset_id %in% P[[k]]$dataset_id))
}
for (k in c("fits", "forecasts")) {
  r <- C[[k]][-seq_len(nrow(P[[k]])), , drop = FALSE]
  add(paste0(k, ": duplicate row_id in core"), sum(duplicated(C[[k]]$row_id)), 0L, !anyDuplicated(C[[k]]$row_id))
  add(paste0(k, ": remaining row_id equal to a pilot row_id"), sum(r$row_id %in% P[[k]]$row_id), 0L, !any(r$row_id %in% P[[k]]$row_id))
  add(paste0(k, ": remaining seed_key equal to a pilot seed_key"), sum(r$seed_key %in% P[[k]]$seed_key), 0L, !any(r$seed_key %in% P[[k]]$seed_key))
}
# T5: no stored-population id reused as a core population (the design table's populations are the stored ones; read through the guard)
stored <- kn_split_guard_start(file.path(KS, "design", "tables", "populations.tsv"))
add("T5: core population ids equal to a stored population id", sum(C$populations$population_id %in% stored$population_id), 0L, !any(C$populations$population_id %in% stored$population_id))
add("T5: core pop_seed equal to a stored pop_seed of the same generator", sum(mapply(function(s, g) s %in% stored$pop_seed[stored$generator == g], C$populations$pop_seed, C$populations$generator)), 0L,
    !any(mapply(function(s, g) s %in% stored$pop_seed[stored$generator == g], C$populations$pop_seed, C$populations$generator)))

# ---- 3. composition of the core (note 1.2 and 9, core decisions) ---------------------------------------------------------------------------------
cp <- C$populations
tb <- table(cp$condition_id, cp$generator, cp$rate_id, cp$rule_id)
exp_n <- function(g) if (g == "abm_karst") 15L else 5L
cells <- as.data.frame(tb, stringsAsFactors = FALSE); names(cells) <- c("condition", "generator", "rate", "rule", "n")
cells$exp <- vapply(cells$generator, exp_n, 1L)
add("core populations: every (condition, generator, rate, rule) cell holds 15 (ABM-Karst) or 5 (ABM-alfak) rows; cells wrong", sum(cells$n != cells$exp), 0L, all(cells$n == cells$exp))
add("core populations: cells (2 conditions x 2 generators x 2 rates x 3 rules)", nrow(cells), 24L, nrow(cells) == 24L)
add("core populations: generators", paste(sort(unique(cp$generator)), collapse = ","), "abm_alfak,abm_karst", identical(sort(unique(cp$generator)), c("abm_alfak", "abm_karst")))
add("core populations: rates", paste(sort(unique(cp$rate_id)), collapse = ","), "lit2,r1", identical(sort(unique(cp$rate_id)), c("lit2", "r1")))
add("core populations: rules", paste(sort(unique(cp$rule_id)), collapse = ","), "wlen,wlin3,wuni", identical(sort(unique(cp$rule_id)), c("wlen", "wlin3", "wuni")))
ba <- sort(unique(cp$base_seed[cp$generator == "abm_alfak"])); bk <- sort(unique(cp$base_seed[cp$generator == "abm_karst"]))
add("core ABM-alfak base seeds", paste(ba, collapse = ","), "165201..165205", identical(as.integer(ba), 165201:165205))
add("core ABM-Karst base seeds", paste(range(bk), collapse = "-"), "165201..165215 (15)", identical(as.integer(bk), 165201:165215))
add("core populations by condition (G-w0p8, MD-G0p8-chr-x1p3)", paste(table(cp$condition_id), collapse = ","), "120,120", all(table(cp$condition_id) == 120L))
add("core populations by generator (abm_alfak, abm_karst)", paste(table(cp$generator), collapse = ","), "60,180", identical(as.integer(table(cp$generator)), c(60L, 180L)))
add("core populations by rate (lit2, r1)", paste(table(cp$rate_id), collapse = ","), "120,120", all(table(cp$rate_id) == 120L))
add("core populations by rule", paste(table(cp$rule_id), collapse = ","), "80,80,80", all(table(cp$rule_id) == 80L))
add("pilot rows are ABM-Karst, lit2, G-w0p8", paste(unique(P$populations$generator), unique(P$populations$rate_id), unique(P$populations$condition_id)), "abm_karst lit2 G-w0p8",
    identical(unique(P$populations$generator), "abm_karst") && identical(unique(P$populations$rate_id), "lit2") && identical(unique(P$populations$condition_id), "G-w0p8"))
add("record_days: core rows equal the pilot's (no extra rows)", identical(nrow(C$record_days), nrow(P$record_days)), TRUE, identical(nrow(C$record_days), nrow(P$record_days)))
# datasets, fits, forecasts per population / data set
ds <- C$datasets; fi <- C$fits; fo <- C$forecasts
add("datasets per population (all 9)", paste(range(table(ds$population_id)), collapse = "-"), "9-9", all(table(ds$population_id) == 9L) && length(unique(ds$population_id)) == 240L)
add("datasets: population_id not in populations", sum(!(ds$population_id %in% cp$population_id)), 0L, all(ds$population_id %in% cp$population_id))
add("fits per data set (all 3)", paste(range(table(fi$dataset_id)), collapse = "-"), "3-3", all(table(fi$dataset_id) == 3L) && length(unique(fi$dataset_id)) == 2160L)
add("fits and forecasts: dataset_id not in datasets", sum(!(fi$dataset_id %in% ds$dataset_id)) + sum(!(fo$dataset_id %in% ds$dataset_id)), 0L, all(fi$dataset_id %in% ds$dataset_id) && all(fo$dataset_id %in% ds$dataset_id))
rule_of <- setNames(ds$rule_id, ds$dataset_id)
nfc <- table(fo$dataset_id)
expfc <- ifelse(rule_of[names(nfc)] == "wuni", 5L, 7L)
add("forecasts per data set (5 if wuni, else 7)", sum(as.integer(nfc) != expfc), 0L, all(as.integer(nfc) == expfc))
fk <- table(fo$forecast_kind)
add("forecast kinds (crossing, own, ref_neutral, ref_true_landscape)", paste(names(fk), fk, collapse = " "), "crossing 2880, own 6480, ref_neutral 2160, ref_true_landscape 2160",
    identical(as.integer(fk[c("crossing", "own", "ref_neutral", "ref_true_landscape")]), c(2880L, 6480L, 2160L, 2160L)))
for (tn in c("datasets", "fits", "forecasts")) {
  x <- C[[tn]]; cnt <- table(x$condition_id, x$generator, x$rate_id)
  add(paste0("core ", tn, " by condition x generator x rate: cells (all 8 present)"), length(cnt[cnt > 0]), 8L, sum(cnt > 0) == 8L)
}
add("core datasets by generator (abm_alfak, abm_karst)", paste(table(ds$generator), collapse = ","), "540,1620", identical(as.integer(table(ds$generator)), c(540L, 1620L)))

# ---- 4. manifests (plain tables, no split column) -------------------------------------------------------------------------------------------------
mp <- utils::read.delim(file.path(pdir, "l2d_m1_manifest.tsv"), stringsAsFactors = FALSE); mc <- utils::read.delim(file.path(cdir, "l2d_m1_manifest.tsv"), stringsAsFactors = FALSE)
add("manifest: same columns", identical(names(mp), names(mc)), TRUE, identical(names(mp), names(mc)))
for (cn in intersect(c("builder_sha256", "weights_sha256", "lengths_sha256", "note_sha256"), names(mp)))
  add(paste0("manifest: ", cn, " equal in both (all lines)"), identical(mp[[cn]], mc[[cn]]), TRUE, identical(mp[[cn]], mc[[cn]]))
add("manifest: stage_upto pilot / core", paste(unique(mp$stage_upto), unique(mc$stage_upto)), "pilot core", identical(unique(mp$stage_upto), "pilot") && identical(unique(mc$stage_upto), "core"))
mm <- merge(mp[, c("table", "rows")], mc[, c("table", "rows")], by = "table", suffixes = c("_pilot", "_core"))
add("manifest: row counts equal the tables' (pilot, core)", all(mp$rows == vapply(P[gsub("l2d_m1_|\\.tsv", "", mp$table)], nrow, 1L)) && all(mc$rows == vapply(C[gsub("l2d_m1_|\\.tsv", "", mc$table)], nrow, 1L)), TRUE,
    all(mp$rows == vapply(P[gsub("l2d_m1_|\\.tsv", "", mp$table)], nrow, 1L)) && all(mc$rows == vapply(C[gsub("l2d_m1_|\\.tsv", "", mc$table)], nrow, 1L)))
add("manifest: record_days sha256 equal in both", identical(mp$sha256[mp$table == "l2d_m1_record_days.tsv"], mc$sha256[mc$table == "l2d_m1_record_days.tsv"]), TRUE,
    identical(mp$sha256[mp$table == "l2d_m1_record_days.tsv"], mc$sha256[mc$table == "l2d_m1_record_days.tsv"]))

r <- do.call(rbind, res)
write.table(r, out, sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("prefix check: %d items, %d PASS, %d FAIL; verdict %s\n", nrow(r), sum(r$result == "PASS"), sum(r$result == "FAIL"), if (all(r$result == "PASS")) "PASS" else "FAIL"))
