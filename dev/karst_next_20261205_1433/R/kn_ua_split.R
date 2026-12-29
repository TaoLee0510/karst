# kn_ua_split.R -- line UA, step 0.3 (brief UA_0.2 part 2): the pilot and held-out base landscapes and the 360 pilot data sets. A new file. All draws by SHA-256; no random numbers.
#   Rscript R/kn_ua_split.R --inventory DIR --out DIR
# Refuses when the inventory's counts are not all equal or its files differ from its manifest; refuses to overwrite. Exit: 0 done; 1 a defect, a refusal, or a margin miss (tables written); 5 guard refusal.

# The inventory's per data set table with its types.
kua_read_inventory <- function(dir) {
  mf <- file.path(dir, "ua_inventory_manifest.tsv")
  if (!file.exists(mf)) kua_defect("the inventory is not complete (no manifest)")
  m <- kua_read_plain(mf)
  for (n in c("ua_inventory_counts.tsv", "ua_inventory_datasets.tsv")) {
    k <- which(m$role == "output" & m$file == n)
    if (length(k) != 1L || !identical(kn_run2_sha256(file.path(dir, n)), m$sha256[k])) kua_defect(paste(n, "differs from the inventory's manifest"))
  }
  counts <- kua_read_plain(file.path(dir, "ua_inventory_counts.tsv"))
  if (!kua_counts_ok(counts)) kua_defect("refused: the inventory's counts are not all equal")
  d <- kua_read_table(file.path(dir, "ua_inventory_datasets.tsv"))
  for (cn in grep("(_done|_day|^has_)", names(d), value = TRUE)) d[[cn]] <- as.logical(d[[cn]])
  for (cn in grep("_runs$", names(d), value = TRUE)) d[[cn]] <- as.integer(d[[cn]])
  d
}

kua_split_main <- function(inv, out, study) {
  have <- KUA$split_files[file.exists(file.path(out, KUA$split_files))]
  if (length(have)) kua_defect(paste("refused:", out, "already holds", paste(have, collapse = ", "), "(nothing is overwritten)"))
  d <- kua_read_inventory(inv)
  bases <- kua_split_bases(d)
  pilot <- kua_pilot(d, bases)
  cp <- kua_cross(d, bases, "pilot", pilot); ch <- kua_cross(d, bases, "heldout")
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  put <- function(x, name) kn_run2_write_tsv(x, file.path(out, name))
  put(bases, "ua_split_bases.tsv"); put(pilot, "ua_pilot_360.tsv"); put(cp, "ua_cross_pilot.tsv"); put(ch, "ua_cross_heldout.tsv")
  made <- setdiff(KUA$split_files, "ua_tables_manifest.tsv")
  inp <- file.path(inv, c("ua_inventory_datasets.tsv", "ua_inventory_counts.tsv", "ua_inventory_manifest.tsv"))
  put(rbind(data.frame(role = "output", file = made, sha256 = vapply(file.path(out, made), kn_run2_sha256, ""), stringsAsFactors = FALSE),
            data.frame(role = "input", file = basename(inp), sha256 = vapply(inp, kn_run2_sha256, ""), stringsAsFactors = FALSE)), "ua_tables_manifest.tsv")
  cat("## bases by group and half\n"); print(table(group = bases$group, ua_half = bases$ua_half))
  cat("## slots by group: filled, empty\n"); print(table(group = pilot$ua_group, empty = is.na(pilot$dataset_id)))
  cat("## fallbacks\n"); print(table(group = pilot$ua_group, fallback = pilot$fallback))
  nb <- sum(bases$seed_in_both_halves_across_groups == "yes")
  if (nb) cat(sprintf("NOTE: %d base rows carry a base_seed that is pilot in one group and held out in another (column seed_in_both_halves_across_groups)\n", nb))
  nm <- sum(cp$miss == "yes") + sum(ch$miss == "yes")
  if (nm) { cat(sprintf("MARGIN MISS: %d margin cell(s) empty in a half but not in the group (reported, not adjusted)\n", nm)); return(1L) }
  0L
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_ua_split.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
    suppressPackageStartupMessages(library(digest))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_ua_lib.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kua_guard(KN_STUDY)
    invisible(kn_split_guard_start())
    st <- tryCatch({
      if (nzchar(Sys.getenv("KN_SUPERSEDE"))) kua_defect("KN_SUPERSEDE is set: a label is never overwritten")
      if (length(argv) != 4L || argv[1L] != "--inventory" || argv[3L] != "--out") kua_defect("usage: kn_ua_split.R --inventory DIR --out DIR")
      kua_split_main(kua_abs(argv[2L], KN_STUDY), kua_abs(argv[4L], KN_STUDY), KN_STUDY)
    }, error = function(e) e)
    if (inherits(st, "error")) {
      code <- kua_exit_code(st)
      message("kn_ua_split: ", if (code == 5L) "GUARD REFUSAL: " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
