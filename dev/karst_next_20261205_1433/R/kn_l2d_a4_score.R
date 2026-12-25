# kn_l2d_a4_score.R -- the scorer of line L2d, Amendment 4 (step 1.2 part b, L2D_A4_1.2b): from finished unit records to tables, words and sentences. Serves the own landscapes alone, the coupling study alone, or both.
# The setup block and the readers are MARKED COPIES of those of R/kn_l2d_s6_fc_score_Ver4.R (sha256 f793da0942b974cf84d78a1ceef818f5f39218d9f14935ec5a2750802746ee52), changed for amendment 4.
#   Rscript R/kn_l2d_a4_score.R --out DIR --units ROOT,TAG,TABLE [--units ...] --protocol FILE
#       [--truth-cells FILE]                                     package E's consequence-4 cells (needed for the own landscapes)
#       [--rows-file FILE ...]                                   classification of EVERY planned record that is not completed: dataset_id, arm, variant, class [, method]
#       [--stagec-table FILE | --without-stagec]                 the stored stage C level table (needed with the coupling study)
#       [--dagger FILE]                                          form, level, seeds (old|new): the cells whose fit may depend on the start (2.9)
#       [--open-checks FILE]                                     landscape_set, member (or all), reason: a check of section 5 that is open for a member
#   Rscript R/kn_l2d_a4_score.R --code-hash
# With KN_L2D_TEST=1 only: --n-boot N, --n-boot2 N, no --protocol, folders anywhere below the study. KN_SUPERSEDE is refused; nothing is overwritten.
# Exit codes: 0 done; 1 a defect or item S, item D or stage C's rows differ (no result table is written); 3 the stop of section 5 point 8 (tables are written); 5 a guard refused a read.

ka4s_args <- function(argv) {
  one <- c("--out", "--truth-cells", "--protocol", "--dagger", "--stagec-table", "--open-checks", "--n-boot", "--n-boot2")
  many <- c("--units", "--rows-file")
  a <- list(units = character(0), `rows-file` = character(0), `without-stagec` = FALSE)
  i <- 1L
  while (i <= length(argv)) {
    k <- argv[i]
    if (k == "--without-stagec") { a[["without-stagec"]] <- TRUE; i <- i + 1L; next }
    if (!(k %in% c(one, many)) || i == length(argv)) ka4u_fail(paste("unknown or incomplete argument:", k))
    n <- sub("^--", "", k)
    if (k %in% many) a[[n]] <- c(a[[n]], argv[i + 1L]) else { if (!is.null(a[[n]])) ka4u_fail(paste("argument given twice:", k)); a[[n]] <- argv[i + 1L] }
    i <- i + 2L
  }
  if (is.null(a$out) || !length(a$units)) ka4u_fail("usage: kn_l2d_a4_score.R --out DIR --units ROOT,TAG,TABLE [...] --protocol FILE [--truth-cells FILE] [--rows-file FILE ...] [--stagec-table FILE | --without-stagec] [--dagger FILE] [--open-checks FILE]")
  if (!is.null(a[["stagec-table"]]) && a[["without-stagec"]]) ka4u_fail("--stagec-table and --without-stagec exclude each other")
  a
}
# A table read as text; through the guard when it has a `split` column.
ka4s_read_any <- function(f) {
  kn_run2_assert_guard()
  if (!file.exists(f)) ka4u_fail(paste("file missing:", f))
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
  if ("split" %in% hd) x <- ka4u_dev_rows(x)
  x
}
ka4s_read_rows <- function(files) {
  out <- lapply(files, function(f) {
    x <- ka4s_read_any(f)
    miss <- setdiff(c("dataset_id", "arm", "variant", "class"), names(x))
    if (length(miss)) ka4u_fail(sprintf("%s lacks: %s", basename(f), paste(miss, collapse = ", ")))
    if (!("method" %in% names(x))) x$method <- if (grepl("alfak_dev", basename(f))) "alfak-dev" else if (grepl("alfak_main", basename(f))) "alfak-main" else "karst"
    x[, c("dataset_id", "arm", "method", "variant", "class"), drop = FALSE]
  })
  if (!length(out)) return(NULL)
  x <- do.call(rbind, out)
  if (anyDuplicated(paste(x$dataset_id, x$arm, x$method, x$variant, sep = "\r"))) ka4u_fail("a planned record is classified twice in the rows files")
  x
}
# The unit records of one `--units ROOT,TAG,TABLE`: every row of the table must have a completed unit record.
ka4s_read_units <- function(spec, abs_of, base, test) {
  p <- strsplit(spec, ",", fixed = TRUE)[[1L]]
  if (length(p) != 3L) ka4u_fail(paste("--units takes ROOT,TAG,TABLE:", spec))
  root <- sub("/+$", "", abs_of(p[1L])); tag <- p[2L]; table_file <- abs_of(p[3L])
  if (!test && !startsWith(kl1f_norm(root), paste0(base, "/"))) ka4u_fail(paste("a units root lies outside <study>/results_hpc/l2d/:", root))
  if (!ka4u_tag_ok(tag)) ka4u_fail(paste("a units tag must be u followed by digits:", tag))
  tab <- ka4u_read_task_table(table_file)
  if (!nrow(tab) || !all(c("row_id", "rate_id") %in% names(tab))) ka4u_fail(paste("the units table is empty or lacks row_id and rate_id:", basename(table_file)))
  n <- nrow(tab)
  recs <- vector("list", n); sha <- rep(NA_character_, n); code <- rep(NA_character_, n); bad <- integer(0)
  for (i in seq_len(n)) {
    f <- ka4u_units_file(root, tag, tab$rate_id[i], tab$row_id[i])
    rf <- paste0(f, ".run.tsv")
    if (!file.exists(f) || !file.exists(rf)) { bad <- c(bad, i); next }
    run <- kn_run2_read_record(rf)
    sha[i] <- kn_run2_sha256(f)
    if (!identical(kn_run2_record_value(run, "status"), "ok") || !identical(kn_run2_record_value(run, "result_sha256"), sha[i])) { bad <- c(bad, i); next }
    r <- readRDS(f)
    if (!identical(r$format, KA4U$format) || !identical(r$unit_id, tab$row_id[i])) ka4u_defect(paste("a unit record is not the record of its row, or of another format:", basename(f)))
    recs[[i]] <- r$records; code[i] <- r$code_hash
  }
  if (length(bad)) ka4u_fail(sprintf("%d of %d unit records of %s are missing, not completed or differ from their run record (first task row %d): the unit step is not complete", length(bad), n, basename(table_file), bad[1L]))
  list(records = unlist(recs, recursive = FALSE), table_file = table_file, root = root, tag = tag, n = n, code = sort(unique(code), method = "radix"),
       list = data.frame(units = basename(root), tag = tag, row_id = tab$row_id, rate_id = tab$rate_id, sha256 = sha, stringsAsFactors = FALSE))
}

ka4s_check_lines <- function(U) {
  k <- !duplicated(paste(U$landscape_set, U$dataset_id, U$arm, U$member, sep = "\r"))
  x <- U[k, , drop = FALSE]
  count <- function(sel) { if (!any(sel)) return("0"); t1 <- table(paste(x$landscape_set[sel], x$member[sel])); paste(sprintf("%s: %d", names(t1), as.integer(t1)), collapse = "; ") }
  fitted <- x$member %in% c("K0", KA4S$forms, KA4S$builds)
  c(sprintf("forecast checks FC 6, (data set, arm) rows with a failed check: %s", count(x$usable %in% FALSE)),
    sprintf("map_outside_Rd above 0 (must be none): %s", count(!is.na(x$map_outside_Rd) & x$map_outside_Rd > 0L)),
    sprintf("map_outside_Rd not found in a fit with a map (check open): %s", count(fitted & x$has_map %in% TRUE & is.na(x$map_outside_Rd))),
    sprintf("planned records neither completed nor classified (check open): %s", count(x$pending %in% TRUE)))
}

ka4s_main <- function(argv = commandArgs(trailingOnly = TRUE)) {
  study <- Sys.getenv("KN_STUDY")
  if (identical(argv, "--code-hash")) { cat(ka4u_code_hash(study, "score"), "\n", sep = ""); return(invisible(0L)) }
  if (nzchar(Sys.getenv("KN_SUPERSEDE")) || any(argv %in% c("--supersede", "--force"))) ka4u_fail("refused: KN_SUPERSEDE / --supersede is not an option here: nothing is overwritten")
  a <- ka4s_args(argv)
  test <- identical(Sys.getenv("KN_L2D_TEST"), "1")
  if (!test && (!is.null(a[["n-boot"]]) || !is.null(a[["n-boot2"]]))) ka4u_fail("refused: --n-boot and --n-boot2 are for tests only")
  if (!test && is.null(a$protocol)) ka4u_fail("--protocol is required: no score starts without the protocol file")
  n_boot <- if (is.null(a[["n-boot"]])) KA4S$n_boot else as.integer(a[["n-boot"]])
  n_boot2 <- if (is.null(a[["n-boot2"]])) KA4S$n_boot2 else as.integer(a[["n-boot2"]])
  abs_of <- function(p) if (grepl("^/", p)) p else file.path(study, p)
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  kn_split_guard_start()                                                     # the LAST setup step
  if (!isTRUE(kn_split_guard_active())) ka4u_fail("the split guard is not active after the setup")
  n_prot <- 0L
  if (!is.null(a$protocol)) n_prot <- ka4u_protocol_check(abs_of(a$protocol), study, "score")
  code_hash <- ka4u_code_hash(study, "score")
  want <- Sys.getenv("KN_CODE_HASH", "")
  if (nzchar(want) && !identical(want, code_hash)) ka4u_fail(sprintf("the job's code hash %s differs from the submission's %s", code_hash, want))
  base <- file.path(kl1f_norm(study), "results_hpc", "l2d")
  out <- sub("/+$", "", abs_of(a$out))
  if (!test && !startsWith(kl1f_norm(out), paste0(base, "/"))) ka4u_fail("--out must lie below <study>/results_hpc/l2d/")
  if (dir.exists(out) && length(dir(out, pattern = "^(a4_|checks\\.txt)"))) ka4u_fail(paste("refused: the output folder holds results already (never overwritten):", out))

  specs <- lapply(a$units, ka4s_read_units, abs_of = abs_of, base = base, test = test)
  recs <- unlist(lapply(specs, function(s) s$records), recursive = FALSE)
  rel <- function(f) { r <- kl1f_norm(f); s <- paste0(kl1f_norm(study), "/"); if (startsWith(r, s)) substring(r, nchar(s) + 1L) else r }
  manifest <- list()
  input <- function(role, file, sha = kn_run2_sha256(file)) manifest[[length(manifest) + 1L]] <<- data.frame(role = role, file = file, sha256 = sha, stringsAsFactors = FALSE)
  for (s in specs) {
    input("units table", rel(s$table_file), kn_run2_sha256(s$table_file))
    input(sprintf("unit records (%d; sha256 of their sha256 list)", s$n), paste(rel(s$root), paste0("a4_units_", s$tag), sep = "/"), kn_run2_sha_text(s$list$sha256))
  }
  opt <- function(name, role) { if (is.null(a[[name]])) return(NULL); f <- abs_of(a[[name]]); x <- ka4s_read_any(f); input(role, rel(f), kn_run2_sha256(f)); x }
  cells <- opt("truth-cells", "truth cells")
  dagger <- opt("dagger", "dagger marks")
  openf <- opt("open-checks", "open checks")
  stored_c <- opt("stagec-table", "stored stage C table")
  rows <- ka4s_read_rows(vapply(a[["rows-file"]], abs_of, ""))
  for (f in a[["rows-file"]]) input("rows file", rel(abs_of(f)), kn_run2_sha256(abs_of(f)))
  if (!is.null(a$protocol)) input("protocol", rel(abs_of(a$protocol)), kn_run2_sha256(abs_of(a$protocol)))
  if (!is.null(dagger)) { miss <- setdiff(c("form", "level", "seeds"), names(dagger)); if (length(miss) || !all(dagger$form %in% KA4S$forms) || !all(dagger$level %in% KA4S$levels) || !all(dagger$seeds %in% c("old", "new"))) ka4u_fail("the dagger table needs form (U1..U4b), level and seeds (old or new)") }

  U <- ka4s_unit_table(recs, cells, rows)
  W <- ka4s_wide(U)
  if (!is.null(openf) && nrow(openf)) {
    miss <- setdiff(c("landscape_set", "member", "reason"), names(openf)); if (length(miss)) ka4u_fail(paste("the open-checks table lacks:", paste(miss, collapse = ", ")))
    for (i in seq_len(nrow(openf))) {
      m <- if (openf$member[i] == "all") KA4S$members else openf$member[i]
      if (!all(m %in% KA4S$members) || !(openf$landscape_set[i] %in% c("own", "cpl"))) ka4u_fail("an open check names an unknown member or landscape set")
      W$BAD[W$UF$landscape_set == openf$landscape_set[i], m] <- TRUE
    }
  }
  items <- ka4s_item_checks(recs)
  old_cpl <- any(W$UF$landscape_set == "cpl" & W$UF$seeds == "old")
  stagec <- NULL; stagec_rows <- NULL
  if (old_cpl && is.null(stored_c) && !a[["without-stagec"]]) ka4u_fail("the coupling study's old seeds are here: give --stagec-table, or --without-stagec")
  if (!is.null(stored_c)) {
    if (!old_cpl) ka4u_fail("--stagec-table is given but no unit of the old seeds of the coupling study is")
    stagec_rows <- ka4s_stagec(W)
    stagec <- ka4s_stagec_compare(stagec_rows, stored_c)
  }
  checks <- c(sprintf("L2d amendment 4 score | %s | code hash %s | protocol files checked %d", KA4S$version, code_hash, n_prot),
              vapply(specs, function(s) sprintf("unit records: %d of %d from %s/a4_units_%s; unit code hash(es) %s", s$n, s$n, basename(s$root), s$tag, paste(s$code, collapse = ", ")), ""),
              sprintf("unit table: %d rows, %d data sets, %d (data set, arm) rows", nrow(U), length(unique(paste(U$landscape_set, U$dataset_id))), length(unique(paste(U$landscape_set, U$dataset_id, U$arm)))),
              items$lines, ka4s_check_lines(U),
              if (is.null(stagec)) sprintf("stage C rows again (3.15): not run%s", if (old_cpl) " (--without-stagec)" else " (no coupling study units)") else
                sprintf("stage C rows again (3.15): %s; %d rows, %d differing fields", if (stagec$ok) "PASS" else "FAIL", stagec$n_rows, nrow(stagec$table)),
              if (!is.null(openf) && nrow(openf)) sprintf("open check given: %s %s: %s", openf$landscape_set, openf$member, openf$reason))
  emit <- function(tables) {
    ids <- unique(U$dataset_id)
    kl1f_check_mirror(tables, ids)
    for (nm in names(tables)) { f <- file.path(out, paste0(nm, ".tsv")); kl1f_write_tsv(tables[[nm]], f) }
  }
  finish <- function(tables, code) {
    dir.create(out, recursive = TRUE, showWarnings = FALSE)
    emit(tables)
    writeLines(checks, file.path(out, "checks.txt"))
    made <- sort(dir(out), method = "radix")
    m <- rbind(do.call(rbind, manifest), data.frame(role = "code hash", file = "score", sha256 = code_hash, stringsAsFactors = FALSE),
               data.frame(role = "output", file = made, sha256 = vapply(file.path(out, made), kn_run2_sha256, ""), stringsAsFactors = FALSE))
    emit(list(a4_manifest = m))
    cat(paste(checks, collapse = "\n"), "\n", sep = "")
    cat(sprintf("written to %s\n", out))
    invisible(code)
  }
  base_tables <- c(list(a4_items = if (is.null(items$table)) data.frame(member = character(0)) else items$table),
                   if (!is.null(stagec)) list(a4_stagec_rows = stagec_rows, a4_stagec_again = stagec$table))
  if (!items$s_ok || !items$d_ok || (!is.null(stagec) && !stagec$ok)) {
    checks <- c(checks, "STOP: a stored number did not come out again (item S, item D or stage C's rows): no number is told; no result table is written")
    if (!is.null(stagec) && !stagec$ok) base_tables$a4_stagec_rows <- NULL
    return(finish(base_tables, 1L))
  }

  builds <- ka4s_builds(W)
  res <- ka4s_tables(W, builds, dagger, n_boot, n_boot2)
  if (is.null(res$cells)) ka4u_fail("no cell has any unit")
  lines <- ka4s_lines(res$cells, res$place)
  ov <- ka4s_overall_tables(res$cells)
  first <- ka4s_first_lines(res$cells)
  missing_t <- ka4s_missing(W)
  if (is.null(missing_t)) missing_t <- data.frame(landscape_set = character(0))
  nomap <- ka4s_alfak_nomap(W)
  fs <- ka4s_failshare(W)
  bb <- stats::aggregate(cbind(n_bases = rep(1L, nrow(builds$choice))) ~ group + arm + build, data = builds$choice, FUN = sum)
  main <- res$cells[res$cells$main_cell & res$cells$reading == "main" & res$cells$question == "A", c("cell", "list", "n_valid_units", "n_units", "n_base"), drop = FALSE]
  checks <- c(checks, sprintf("unit lists (question A, main cells): %s", paste(sprintf("%s %s %d of %d units, %d bases", main$cell, main$list, main$n_units, main$n_valid_units, main$n_base), collapse = "; ")),
              sprintf("main words with a second look: %d; depending on the draw: %d", sum(!is.na(res$cells$word_200k)), sum(res$cells$depends_on_draw %in% TRUE)),
              sprintf("resamples %d and %d", n_boot, n_boot2))
  stop_fs <- any(fs$stop_S_A4_6)
  checks <- c(checks, if (stop_fs) sprintf("STOP S-A4-6: more than 5%% final failures or recorded errors: %s", paste(sprintf("%s %s", fs$landscape_set, fs$member)[fs$stop_S_A4_6], collapse = ", ")) else "stop S-A4-6 (5% failures): not reached")
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  kl1f_write_tsv(U, file.path(out, "a4_unit_table.tsv.gz"), gz = TRUE)                                   # holds data set ids: never mirrored
  kl1f_write_tsv(do.call(rbind, lapply(specs, function(s) s$list)), file.path(out, "a4_unit_records.tsv.gz"), gz = TRUE)
  tables <- c(base_tables, list(a4_cells = res$cells, a4_lines = lines, a4_overall = ov$overall, a4_single = ov$single, a4_firstlines = first, a4_place = res$place,
                                a4_pairs = if (is.null(res$pairs)) data.frame(pair = character(0)) else res$pairs,
                                a4_builds = builds$table, a4_build_bases = bb, a4_units_per_base = if (is.null(res$units_per_base)) data.frame(cell = character(0)) else res$units_per_base,
                                a4_missing = missing_t, a4_alfak_nomap = nomap, a4_failshare = fs))
  if (is.null(tables$a4_lines)) tables$a4_lines <- data.frame(cell = character(0))
  finish(tables, if (stop_fs) 3L else 0L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4_score.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib.R", "kn_l2d_a4_units_own.R", "kn_l2d_a4_score_lib.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    st <- tryCatch(ka4s_main(), error = function(e) e)                                 # (3) the split guard starts inside, as the last setup step
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_a4_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
