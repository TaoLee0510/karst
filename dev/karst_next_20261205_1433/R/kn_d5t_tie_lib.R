# kn_d5t_tie_lib.R -- the tie between the D8 tables and the ledger rows of tau and nu (step 2.6a of PLAN_Ver6 11.4, author
# D5-tab; log/D7.md F9: "the d8 stage refuses without a small file from the main session that names the ledger rows and the
# sha256 of the tsv"; design/D5_L2.md 7.4: the ledger rows of the frozen values are written before the first D8 fit).
#
# The tie file (written by the MAIN SESSION after the freeze and after it appended the ledger rows; never by a script):
#   <root>/design/D5_L2_ledger_tie.txt, text, line 1 "D5 L2 ledger tie", then key=value lines, each key once:
#     calibration_file=design/D5_L2_calibration.tsv
#     calibration_sha256=<sha256 of that file, 64 hex>
#     ledger_file=isolation/LEDGER.tsv                (fix round 1, A5: this value only)
#     tau_row=<the ledger row id of tau>              (text as it stands in the ledger line)
#     tau_value=<tau as the frozen file's `value` of section frozen, form S, item tau, character for character>
#     tau_line_sha256=<sha256 of the full ledger line of tau, without its line end>
#     nu_row=<the ledger row id of nu>
#     nu_value=<nu as the frozen file's `value` of section frozen, form T, item nu>
#     nu_line_sha256=<sha256 of the full ledger line of nu>
#     written_by=<who wrote it>                       (free text; recorded, not checked)
#     time=<when>                                     (free text; recorded, not checked)
#   <root> is the study folder (the test hook KN_D5T_ROOT names another; refused inside a Slurm job by the callers).
#
# What kd5t_tie_problems() checks (an empty result = the tie holds):
#   - the file exists, line 1 is the title, every key above is given exactly once and is not empty;
#   - calibration_file is design/D5_L2_calibration.tsv and its sha256 now is calibration_sha256;
#   - tau_value and nu_value are, character for character, the `value` of the two frozen rows of that file (so a tie written
#     for another freeze cannot pass);
#   - ledger_file is isolation/LEDGER.tsv (fix round 1, A5); exactly one of its lines has the sha256 tau_line_sha256, and in
#     that line field 1 (the ledger's `id`, isolation/LEDGER_FORMAT.md 3) is tau_row and field 3 (its `value`) is tau_value,
#     character for character; the same for nu. The ledger is read as text lines and compared through their sha256 only
#     (append-only: later rows do not break the tie). The ledger has no `split` column (LEDGER_FORMAT.md 3; 2.6b, A5).
# Pure except for the reads of the tie file, the frozen tsv and the ledger (text files of the study, no split column).
# Sourced by R/kn_d5_make_tables_Ver2.R (stage d8), R/kn_d5t_make_score_table.R and R/kn_d5t_tables.R (stages d8, de8).

KD5TIE <- list(
  version = "D5-tab tie Ver1",
  file = "design/D5_L2_ledger_tie.txt",
  title = "D5 L2 ledger tie",
  calibration_file = "design/D5_L2_calibration.tsv",
  ledger_file = "isolation/LEDGER.tsv",                                  # fix round 1, A5
  ledger_id_field = 1L, ledger_value_field = 3L,                         # LEDGER_FORMAT.md 3: id column 1, value column 3
  keys = c("calibration_file", "calibration_sha256", "ledger_file", "tau_row", "tau_value", "tau_line_sha256",
           "nu_row", "nu_value", "nu_line_sha256", "written_by", "time")
)

# The root whose design/ and log/ the D5-tab scripts read: the study, or KN_D5T_ROOT in the tests. Refused inside a Slurm job.
kd5t_root <- function(study = Sys.getenv("KN_STUDY")) {
  r <- Sys.getenv("KN_D5T_ROOT", "")
  if (!nzchar(r)) return(study)
  if (nzchar(Sys.getenv("SLURM_JOB_ID"))) stop("KN_D5T_ROOT is a test hook and is refused inside a Slurm job", call. = FALSE)
  r
}

.kd5t_sha_file <- function(f) digest::digest(file = f, algo = "sha256")
.kd5t_sha_text <- function(x) vapply(x, function(s) digest::digest(enc2utf8(s), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)

# The tie file as list(title, kv = named character, dup = keys given more than once).
kd5t_tie_read <- function(file) {
  lines <- readLines(file, warn = FALSE)
  kv <- lines[-1L][grepl("=", lines[-1L], fixed = TRUE)]
  keys <- sub("=.*$", "", kv); vals <- sub("^[^=]*=", "", kv)
  list(title = if (length(lines)) lines[[1L]] else NA_character_, kv = stats::setNames(vals, keys), dup = unique(keys[duplicated(keys)]))
}
.kd5t_one <- function(t, k) if (sum(names(t$kv) == k) == 1L) unname(t$kv[names(t$kv) == k]) else NA_character_

# The two frozen values as they stand in the tsv (character), and the file's sha256.
kd5t_frozen_values <- function(cal_file) {
  x <- utils::read.delim(cal_file, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
  one <- function(form, item) { v <- x$value[x$section == "frozen" & x$form == form & x$item == item]; if (length(v) == 1L) v else NA_character_ }
  list(tau = one("S", "tau"), nu = one("T", "nu"), sha256 = .kd5t_sha_file(cal_file))
}

# Every reason the tie does not hold (character(0): it holds). `root`: the folder of design/ and the ledger.
kd5t_tie_problems <- function(root, tie_file = file.path(root, KD5TIE$file)) {
  if (!file.exists(tie_file)) return(sprintf("no ledger tie %s (the main session writes it after the freeze and the ledger rows of tau and nu; log/D7.md F9)", tie_file))
  t <- kd5t_tie_read(tie_file)
  out <- character(0)
  if (!identical(t$title, KD5TIE$title)) out <- c(out, sprintf("line 1 of the tie is not \"%s\"", KD5TIE$title))
  if (length(t$dup)) out <- c(out, paste("keys given more than once:", paste(t$dup, collapse = ", ")))
  v <- vapply(KD5TIE$keys, function(k) .kd5t_one(t, k), "")
  miss <- KD5TIE$keys[is.na(v) | !nzchar(v)]
  if (length(miss)) return(c(out, paste("the tie lacks (or leaves empty):", paste(miss, collapse = ", "))))
  if (!identical(v[["calibration_file"]], KD5TIE$calibration_file)) out <- c(out, sprintf("calibration_file is not %s", KD5TIE$calibration_file))
  cal <- file.path(root, KD5TIE$calibration_file)
  if (!file.exists(cal)) return(c(out, sprintf("no frozen calibration %s", cal)))
  fz <- kd5t_frozen_values(cal)
  if (!identical(fz$sha256, v[["calibration_sha256"]])) out <- c(out, sprintf("the frozen calibration's sha256 is %s, the tie names %s", fz$sha256, v[["calibration_sha256"]]))
  if (!identical(fz$tau, v[["tau_value"]])) out <- c(out, sprintf("tau_value %s is not the frozen tau %s", v[["tau_value"]], fz$tau))
  if (!identical(fz$nu, v[["nu_value"]])) out <- c(out, sprintf("nu_value %s is not the frozen nu %s", v[["nu_value"]], fz$nu))
  lf <- v[["ledger_file"]]
  if (!identical(lf, KD5TIE$ledger_file)) return(c(out, sprintf("ledger_file must be %s (A5)", KD5TIE$ledger_file)))
  lp <- file.path(root, lf)
  if (!file.exists(lp)) return(c(out, sprintf("no ledger file %s", lp)))
  lines <- readLines(lp, warn = FALSE)
  sha <- .kd5t_sha_text(lines)
  for (p in c("tau", "nu")) {
    i <- which(sha == v[[paste0(p, "_line_sha256")]])
    if (length(i) != 1L) { out <- c(out, sprintf("%d ledger line(s) have the sha256 %s_line_sha256 names (exactly one needed)", length(i), p)); next }
    f <- strsplit(lines[[i]], "\t", fixed = TRUE)[[1L]]
    fld <- function(k) if (length(f) >= k) f[[k]] else NA_character_
    if (!identical(fld(KD5TIE$ledger_id_field), v[[paste0(p, "_row")]])) out <- c(out, sprintf("field %d (id) of the ledger line of %s is not %s", KD5TIE$ledger_id_field, p, v[[paste0(p, "_row")]]))
    if (!identical(fld(KD5TIE$ledger_value_field), v[[paste0(p, "_value")]])) out <- c(out, sprintf("field %d (value) of the ledger line of %s is not %s", KD5TIE$ledger_value_field, p, v[[paste0(p, "_value")]]))
  }
  out
}

# The tie's values and its sha256 when it holds; stops (with every reason) when it does not.
kd5t_tie_check <- function(root, tie_file = file.path(root, KD5TIE$file)) {
  p <- kd5t_tie_problems(root, tie_file)
  if (length(p)) stop(paste(c("the ledger tie does not hold (log/D7.md F9):", paste0("  - ", p)), collapse = "\n"), call. = FALSE)
  t <- kd5t_tie_read(tie_file)
  list(file = tie_file, sha256 = .kd5t_sha_file(tie_file), kv = t$kv)
}

# The d8 task tables were made by the tie-checking maker under this tie (rows of d5_tables_manifest_d8.tsv): the manifest
# names R/kn_d5_make_tables_Ver2.R, the tie file with the sha256 given, the frozen calibration with the sha256 given, and the
# tables `tables` (named vector basename -> sha256 now) as outputs with those sha256. Returns the reasons it does not.
kd5t_d8_manifest_problems <- function(mf, tie_sha, cal_sha, tables) {
  out <- character(0)
  if (!all(c("role", "file", "sha256") %in% names(mf))) return("the d8 manifest lacks the columns role, file, sha256")
  inn <- mf[mf$role == "input", , drop = FALSE]; outp <- mf[mf$role == "output", , drop = FALSE]
  if (!any(basename(inn$file) == "kn_d5_make_tables_Ver2.R")) out <- c(out, "the d8 tables were not made by R/kn_d5_make_tables_Ver2.R (the maker that checks the ledger tie)")
  ts <- inn$sha256[basename(inn$file) == basename(KD5TIE$file)]
  if (length(ts) != 1L || !identical(ts, tie_sha)) out <- c(out, "the d8 manifest does not name the current ledger tie (sha256)")
  cs <- inn$sha256[basename(inn$file) == basename(KD5TIE$calibration_file)]
  if (length(cs) != 1L || !identical(cs, cal_sha)) out <- c(out, "the d8 manifest does not name the frozen calibration (sha256)")
  for (b in names(tables)) {
    s <- outp$sha256[basename(outp$file) == b]
    if (length(s) != 1L || !identical(s, tables[[b]])) out <- c(out, sprintf("%s is not the d8 manifest's output (sha256)", b))
  }
  out
}
