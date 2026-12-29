# Ver3 of R/kn_ua_split.R (step 0.3; versions 1 and 2 never run on real tables): the draw is joint per base seed, see R/kn_ua_split_lib_Ver3.R. Author: main session of line UA.
#   Rscript R/kn_ua_split_Ver3.R --inventory DIR --out DIR
# Refuses when the inventory's counts are not all equal, when the table read does not give them again, or when its files differ from its manifest; refuses to overwrite.
# Exit: 0 done; 1 a defect or a refusal (also a sealed id labelled development); 5 a read that the guard refuses.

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
  again <- kua_counts_table(d); again <- again[again$decides == "yes", ]
  if (!identical(as.character(again$found), counts$found[match(again$item, counts$item)])) kua_defect("refused: the table read does not give the inventory's counts")
  if (length(no <- setdiff(KUA2_COLUMNS, names(d)))) kua_defect(paste("the inventory's table lacks", paste(no, collapse = ", ")))
  d[, KUA2_COLUMNS, drop = FALSE]
}

kua_split_main <- function(inv, out, study) {
  have <- KUA2$files[file.exists(file.path(out, KUA2$files))]
  if (length(have)) kua_defect(paste("refused:", out, "already holds", paste(have, collapse = ", "), "(nothing is overwritten)"))
  d <- kua_read_inventory(inv)
  dr <- kua2_draw(d); bases <- dr$bases
  pilot <- kua_pilot(d, bases)
  kua2_check_slots(pilot)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  put <- function(x, name) kn_run2_write_tsv(x, file.path(out, name))
  put(bases, "ua_split_bases.tsv"); put(pilot, "ua_pilot_360.tsv")
  put(kua2_cross(d, bases, "pilot", pilot), "ua_cross_pilot.tsv"); put(kua2_cross(d, bases, "heldout"), "ua_cross_heldout.tsv"); put(kua2_cross_eligible(d, bases), "ua_cross_eligible.tsv")
  made <- setdiff(KUA2$files, "ua_tables_manifest.tsv")
  inp <- file.path(inv, c("ua_inventory_datasets.tsv", "ua_inventory_counts.tsv", "ua_inventory_manifest.tsv"))
  code <- file.path(study, "R", c("kn_ua_split_Ver3.R", "kn_ua_split_lib_Ver3.R", "kn_ua_lib_Ver2.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_boot_guard.R"))
  row <- function(role, f) data.frame(role = role, file = basename(f), sha256 = vapply(f, kn_run2_sha256, ""), stringsAsFactors = FALSE)
  put(rbind(row("output", file.path(out, made)), row("input", inp), row("code", code)), "ua_tables_manifest.tsv")
  cat("## attempt:", dr$attempt, "\n## bases by group and half\n"); print(table(group = bases$group, ua_half = bases$ua_half))
  cat("## slots by group: filled, empty\n"); print(table(group = pilot$ua_group, empty = is.na(pilot$dataset_id)))
  cat("## fallbacks\n"); print(table(group = pilot$ua_group, fallback = pilot$fallback))
  0L
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_ua_split_Ver3.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
    suppressPackageStartupMessages(library(digest))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_ua_lib_Ver2.R", "kn_ua_split_lib_Ver3.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kua_guard(KN_STUDY)
    invisible(kn_split_guard_start())
    st <- tryCatch({
      if (nzchar(Sys.getenv("KN_SUPERSEDE"))) kua_defect("KN_SUPERSEDE is set: a label is never overwritten")
      if (length(argv) != 4L || argv[1L] != "--inventory" || argv[3L] != "--out") kua_defect("usage: kn_ua_split_Ver3.R --inventory DIR --out DIR")
      kua_split_main(kua_abs(argv[2L], KN_STUDY), kua_abs(argv[4L], KN_STUDY), KN_STUDY)
    }, error = function(e) e)
    if (inherits(st, "error")) {
      code <- kua_exit_code(st)
      message("kn_ua_split_Ver3: ", if (code == 5L) "GUARD REFUSAL: " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
