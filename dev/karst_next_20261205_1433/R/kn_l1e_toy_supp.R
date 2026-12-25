# kn_l1e_toy_supp.R -- supplementary synthetic study at n = 10 and 20 (ledger row 516), protocol L1E_TOY_SUPP_v1.
# Spec: design/D1e_FORM_supp.md (sha256 5083cf24...). Sources R/kn_l1e_toy.R unchanged, overrides only the named constants and
# l1e_design_list(), and adds its own entry point, hash writer and guard. No numerical step is written here.
# Output folder: results_local/l1e_toy_supp/ (nothing is written outside it). Information table: v1's file, read where it is.
#
#   Rscript R/kn_l1e_toy_supp.R --hash | --pilot | --part 1|2 | --summarise   [--study=DIR]
# v1's results_local/l1e_toy/ is never written.

## Source v1 into the same (global) environment as the overrides. R/ folder: a global L1E_SUPP_R_DIR, else the folder of the file
## being sourced, else of the script, else ./R.
.l1e_supp_rdir <- local({
  if (exists("L1E_SUPP_R_DIR", envir = globalenv())) return(get("L1E_SUPP_R_DIR", envir = globalenv()))
  of <- NULL
  for (fr in sys.frames()) if (!is.null(fr$ofile) && grepl("kn_l1e_toy_supp\\.R$", fr$ofile)) of <- fr$ofile
  if (!is.null(of)) return(dirname(normalizePath(of)))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1L && basename(f) == "kn_l1e_toy_supp.R") return(dirname(normalizePath(f)))
  file.path(getwd(), "R")
})
source(file.path(.l1e_supp_rdir, "kn_l1e_toy.R"), local = globalenv())

## ---- overrides named by the spec (section 4) ----------------------------------------------------------------
assign("L1E_ID", "L1E_TOY_SUPP_v1", envir = globalenv())
assign("L1E_NS", c(10L, 20L), envir = globalenv())
assign("L1E_CPU_STOP", 840, envir = globalenv())
assign("l1e_design_list", function() list(c(0.01, 10L), c(0.01, 20L)), envir = globalenv())

## ---- fixed values of the supplement ------------------------------------------------------------------------
L1E_SUPP_ID         <- "L1E_TOY_SUPP_v1"
L1E_SUPP_LEDGER_ROW <- "516"
L1E_SUPP_PREFIX     <- "SUPPLEMENTARY (L1E_TOY_SUPP_v1; the verdict of L1E_TOY_v1 is unchanged): "
L1E_SUPP_V1_CODE_SHA <- "1a361cb79d2e5b552639f6c8a01113aa82ae60389d8970cd96fcb90ad10c3c98"   # R/kn_l1e_toy.R
L1E_SUPP_INFO_SHA    <- "5c7406e365881cfecd02ac85fb719197711284cd9f851e940327204703161236"   # v1's information table (row 503)
L1E_SUPP_FILES <- c(spec_sha256 = "design/D1e_FORM_supp.md", note_sha256 = "design/D1e_FORM.md", note_part_a_sha256 = "design/D1e_FORM_r3.md",
                    code_toy_sha256 = "R/kn_l1e_toy.R", code_supp_sha256 = "R/kn_l1e_toy_supp.R",
                    code_test_supp_sha256 = "R/tests/test_kn_l1e_toy_supp.R", code_test_h_density_sha256 = "R/tests/test_l1e_h_density.R",
                    v1_protocol_hash_sha256 = "results_local/l1e_toy/protocol_hash.txt")

l1e_supp_dirs <- function(study) list(dir = file.path(study, "results_local", "l1e_toy_supp"),
                                      info = file.path(study, "results_local", "l1e_toy", "input", "information_classes.tsv"))
## v1's information table, checked by sha256; otherwise nothing runs
l1e_supp_info <- function(study) {
  ip <- l1e_supp_dirs(study)$info
  if (!file.exists(ip)) stop("supplement: information table not found: nothing runs", call. = FALSE)
  if (!identical(l1e_file_sha(ip), L1E_SUPP_INFO_SHA)) stop("supplement: information table sha256 differs from the one of ledger row 503: nothing runs", call. = FALSE)
  l1e_read_info(ip)
}
## hash fields of the files in use
l1e_supp_now <- function(study) {
  v <- vapply(L1E_SUPP_FILES, function(f) { p <- file.path(study, f); if (file.exists(p)) l1e_file_sha(p) else "MISSING" }, "")
  c(protocol_id = L1E_SUPP_ID, v, info_table = l1e_file_sha(l1e_supp_dirs(study)$info), ledger_row = L1E_SUPP_LEDGER_ROW)
}
## --hash: the only writer of protocol_hash.txt
l1e_supp_write_hash <- function(study) {
  d <- l1e_supp_dirs(study)
  now <- l1e_supp_now(study)
  if (!identical(unname(now["code_toy_sha256"]), L1E_SUPP_V1_CODE_SHA)) stop("hash: R/kn_l1e_toy.R is not the v1 code (1a361cb7...)", call. = FALSE)
  if (!identical(unname(now["info_table"]), L1E_SUPP_INFO_SHA)) stop("hash: the information table is not the one of ledger row 503", call. = FALSE)
  if (any(now == "MISSING")) stop("hash: files missing: ", paste(names(now)[now == "MISSING"], collapse = ", "), call. = FALSE)
  if (!dir.exists(d$dir)) dir.create(d$dir, recursive = TRUE)
  writeLines(paste(names(now), now, sep = "\t"), file.path(d$dir, "protocol_hash.txt"))
  now
}
l1e_supp_read_hash <- function(dir) {
  hp <- file.path(dir, "protocol_hash.txt"); if (!file.exists(hp)) return(NULL)
  h <- read.delim(hp, header = FALSE, stringsAsFactors = FALSE, col.names = c("k", "v"), quote = ""); setNames(h$v, h$k)
}
## compares the recorded hash with the files in use; returns the failed field or NULL
l1e_supp_hash_mismatch <- function(study, dir) {
  rec <- l1e_supp_read_hash(dir); if (is.null(rec)) return("protocol_hash.txt does not exist")
  now <- l1e_supp_now(study)
  for (nm in names(now)) if (!identical(unname(rec[nm]), unname(now[nm]))) return(sprintf("%s recorded %s, files in use give %s", nm, rec[nm], now[nm]))
  if (!identical(unname(now["code_toy_sha256"]), L1E_SUPP_V1_CODE_SHA)) return("R/kn_l1e_toy.R is not the v1 code")
  NULL
}
## --part guard: the hash matches, the pilot projection exists and every ok is TRUE
l1e_supp_part_guard <- function(study, dir) {
  fail <- function(why) stop("run not started; tell the main session. Guard failed: ", why, call. = FALSE)
  mm <- l1e_supp_hash_mismatch(study, dir); if (!is.null(mm)) fail(mm)
  pp <- file.path(dir, "toy_pilot_projection.tsv")
  if (!file.exists(pp)) fail("toy_pilot_projection.tsv does not exist (no pilot run)")
  pj <- read.delim(pp, stringsAsFactors = FALSE)
  if (!nrow(pj) || !all(as.logical(pj$ok) %in% TRUE)) fail("the pilot projection has fewer complete replicate indices than the minimum at some design point")
  invisible(TRUE)
}
l1e_supp_pilot_guard <- function(study, dir) {
  mm <- l1e_supp_hash_mismatch(study, dir)
  if (!is.null(mm)) stop("pilot not started; tell the main session. Guard failed: ", mm, call. = FALSE)
  invisible(TRUE)
}
## rule table with a VERDICT row; every verdict line carries the prefix
l1e_supp_rule_table <- function(ru, verdict) {
  tb <- ru$table; tb$verdict <- NA_character_
  tb[nrow(tb) + 1L, ] <- NA
  tb$form[nrow(tb)] <- "VERDICT"; tb$verdict[nrow(tb)] <- paste0(L1E_SUPP_PREFIX, verdict)
  tb
}
## the verdict line of one rule result, with the completeness and non-finite notes
l1e_supp_verdict <- function(ru, S) {
  bad <- l1e_incomplete_points(S)
  v <- if (length(bad)) sprintf("supplement incomplete (fewer complete replicate indices than the minimum at %s); no supplementary outcome is stated", paste(bad, collapse = "; ")) else ru$verdict
  nf <- l1e_nonfinite_note(S)
  if (nzchar(nf)) v <- paste(v, nf)
  v
}
l1e_supp_summarise <- function(dir, info, B = 2000L) {
  r <- l1e_summarise(dir, info, B = B)
  S <- r$summary
  write.table(S, file.path(dir, "toy_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  if (nrow(r$skipped)) write.table(r$skipped, file.path(dir, "toy_skipped_cells.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  tabs <- list(toy_rule.tsv = l1e_rule(S), toy_rule_n10.tsv = l1e_rule(S, ns = 10L), toy_rule_n20.tsv = l1e_rule(S, ns = 20L))
  out <- list()
  for (nm in names(tabs)) {
    tb <- l1e_supp_rule_table(tabs[[nm]], l1e_supp_verdict(tabs[[nm]], S))
    write.table(tb, file.path(dir, nm), sep = "\t", quote = FALSE, row.names = FALSE)
    out[[nm]] <- tail(tb$verdict, 1)
  }
  out
}

l1e_supp_main <- function(args = commandArgs(TRUE)) {
  a <- l1e_parse_args(args)
  study <- if (!is.null(a$study)) a$study else getwd()
  d <- l1e_supp_dirs(study)
  info <- l1e_supp_info(study)                       # nothing runs on another table
  if (!is.null(a$hash)) { print(l1e_supp_write_hash(study)); return(invisible()) }
  mode <- if (!is.null(a$summarise)) "summarise" else if (!is.null(a$pilot)) "pilot" else if (!is.null(a$part)) paste0("part", a$part) else
    stop("one of --part 1|2, --pilot, --summarise, --hash is required")
  if (mode == "pilot") l1e_supp_pilot_guard(study, d$dir)
  if (mode %in% c("part1", "part2")) l1e_supp_part_guard(study, d$dir)
  if (mode == "summarise" && !is.null(l1e_supp_read_hash(d$dir))) { mm <- l1e_supp_hash_mismatch(study, d$dir); if (!is.null(mm)) stop("summarise: ", mm, call. = FALSE) }
  if (!dir.exists(d$dir)) dir.create(d$dir, recursive = TRUE)
  sess <- file.path(d$dir, "toy_session.txt")
  cat(sprintf("== %s | %s | mode %s\n", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), L1E_SUPP_ID, mode), file = sess, append = TRUE)
  cat(capture.output(print(sessionInfo())), sep = "\n", file = sess, append = TRUE)
  t0 <- l1e_cpu()
  if (mode == "summarise") {
    v <- l1e_supp_summarise(d$dir, info); for (nm in names(v)) cat(nm, ":", v[[nm]], "\n")
  } else if (mode == "pilot") {
    l1e_run_part(d$dir, info, part = 0L, pilot = TRUE)
    pj <- l1e_project(d$dir)
    write.table(pj, file.path(d$dir, "toy_pilot_projection.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    print(pj)
  } else {
    p <- as.integer(a$part); if (!p %in% 1:2) stop("--part must be 1 or 2")
    l1e_run_part(d$dir, info, part = p, pilot = FALSE)
  }
  cat(sprintf("   CPU %.1f s\n", l1e_cpu() - t0), file = sess, append = TRUE)
  invisible()
}
if (!interactive()) {
  .l1e_supp_file <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(.l1e_supp_file) == 1L && basename(.l1e_supp_file) == "kn_l1e_toy_supp.R") l1e_supp_main()
}
