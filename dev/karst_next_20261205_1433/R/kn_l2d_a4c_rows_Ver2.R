# kn_l2d_a4c_rows.R -- the rows files of stage C's records for the scorer (line L2d, amendment 4, step 2.1 part b, L2D_A4_2.1b). A new file (no original).
# Why: the frozen scorer needs dataset_id, arm, method, variant, class for every planned record that is not completed. Stage C's classification files do not carry that: the forecast files
# (R/kn_l2d_cpl_fc_score_Ver4.R --classify: <table>__<tag>__fc_rows.tsv) have no method; the fit files (R/kn_run2_missing.R: <table>__<tag>__rows.tsv) have only row_id and group. Both list only rows that are
# not completed. So the planned rows of stage C are made here from the units table, and each of them must have a completed run record or a line in one of the files given; a row with neither is OPEN.
#   Rscript R/kn_l2d_a4c_rows_Ver2.R --l2d-root DIR --rows-tag rN [--fc-rows FILE ...] [--fit-rows FILE ...]   # L2D-A4c fix1
# FILE: the LAST classification file of each table of stage C (the caller names it; a file with a later time tag of the same table in its folder refuses). Outputs under <DIR>/a4_rows_<rN>/ only (never overwritten):
#   l2d_cpl_stagec__fc_rows.tsv and l2d_cpl_stagec__fit_rows.tsv (the scorer's --rows-file and --fit-rows-file), l2d_cpl_stagec__inputs.tsv (every input with sha256 and what became of its lines),
#   l2d_cpl_stagec__account.tsv (planned, completed, listed, open), l2d_cpl_stagec__open.tsv (ids of the open rows).
# Reads run records' status and the files' names; never a result's content. Exit 0 = every planned row is completed, or listed with a class that the scorer settles; 1 = a defect, open rows, or a listed row that is not   # L2D-A4c fix1
# final or of an unknown class (the files are written); 5 = a guard refusal.   # L2D-A4c fix1
# L2D-A4c fix1 (begin): Ver2 of R/kn_l2d_a4c_rows.R (which stays). Audit S2: the account splits listed rows into final (the scorer's KA4S$classes_final), input_missing, not final and unknown class; an input_missing
# row is settled only when it is a forecast whose fit is listed with a final class (the scorer's rule), else it is not final. l2d_cpl_stagec__not_final.tsv names the rows that stop. Audit S3 and remark 2: a tag that
# is not a time is refused while another classification file of the same table stands in the folder, and a tag with `_` or `-` is named as such.
# L2D-A4c fix1 (end)

# The planned stage C records of the data sets in the units table: T (both arms' record) and the oracle forecasts of the stored forms; the stored fits of both arms.
kl2c_planned <- function(u) {
  s <- KL2A4CU
  one <- function(d, rate, kind, method, arm, variant, fit_variant = variant) {
    id <- if (kind == "fit") kn_run2_fit_id(d, method, arm, variant) else kn_run2_fc_id(d, method, arm, variant)
    data.frame(row_id = id, kind = kind, dataset_id = d, rate_id = rate, method = method, arm = arm, variant = fit_variant, stringsAsFactors = FALSE)
  }
  d <- u$dataset_id; rate <- s$rate_id
  oracle <- ka4u_arm_key("oracle", rate, "karst")
  fc <- c(list(one(d, rate, "forecast", "ref_true_landscape", "both", "none")),
          lapply(s$stored_forms, function(f) one(d, rate, "forecast", "karst", oracle, paste0("F-L2d-", f))))
  fit <- unlist(lapply(s$arms, function(a) lapply(s$stored_forms, function(f) {
    v <- paste0("L2d-", f)
    x <- one(d, rate, "fit", "karst", ka4u_arm_key(a, rate, "karst"), v)
    x$variant <- if (v == s$default_fit_variant) "default" else v      # the scorer looks the default's fit up as `default`
    x
  })), recursive = FALSE)
  do.call(rbind, c(fc, fit))
}
# The checks of the given files of one kind ("forecast" or "fit"): name, table stem, one file per stem, the last time tag, columns. list of data frames with attributes file, sha.
kl2c_read_rows_files <- function(files, kind) {
  stems <- if (kind == "forecast") KL2A4CU$stagec_fc_stems else KL2A4CU$stagec_fit_stems
  end <- if (kind == "forecast") "__fc_rows\\.tsv$" else "__rows\\.tsv$"
  need <- if (kind == "forecast") c("task", "row_id", "dataset_id", "group", "rate_id", "arm", "variant", "file_state", "class", "final") else c("task", "row_id", "kind", "file_state", "class", "final", "group")
  seen <- character(0)
  lapply(files, function(f) {
    m <- regmatches(basename(f), regexec(paste0("^(.+?)__(.+)", end), basename(f), perl = TRUE))[[1L]]   # L2D-A4c fix1
    if (length(m) != 3L || !(m[2L] %in% stems)) ka4u_fail(sprintf("refused: %s is not a classification file of a %s table of stage C (%s)", basename(f), kind, paste(stems, collapse = ", ")))
    if (!grepl("^[A-Za-z0-9.]+$", m[3L]))   # L2D-A4c fix1 (begin; audit remark 2)
      ka4u_fail(sprintf("refused: the tag `%s` of %s has `_`, `-` or another character that a classification tag does not take here (letters, digits and dots only)", m[3L], basename(f)))   # L2D-A4c fix1 (end)
    if (m[2L] %in% seen) ka4u_fail(sprintf("refused: two files of the table %s; give the last one only", m[2L]))
    seen <<- c(seen, m[2L])
    if (!file.exists(f)) ka4u_fail(paste("the file does not exist:", f))
    if (grepl("^[0-9]{8}T[0-9]{6}$", m[3L])) {
      others <- list.files(dirname(f), pattern = paste0("^", m[2L], "__[0-9]{8}T[0-9]{6}", end))
      tags <- sub(paste0("^", m[2L], "__([0-9]{8}T[0-9]{6}).*$"), "\\1", others)
      if (any(tags > m[3L])) ka4u_fail(sprintf("refused: %s is not the last file of its table: %s is later", basename(f), others[which.max(match(tags, sort(tags, method = "radix")))]))
    } else {   # L2D-A4c fix1 (begin; audit S3): a tag that is not a time cannot be ordered: no other classification file of the table may stand beside it
      others <- setdiff(list.files(dirname(f), pattern = paste0("^", m[2L], "__.+", end)), basename(f))
      if (length(others)) ka4u_fail(sprintf("refused: the tag of %s is not a time, and another file of its table stands in the folder (%s): which one is the last cannot be read", basename(f), paste(sort(others, method = "radix"), collapse = ", ")))
    }          # L2D-A4c fix1 (end)
    x <- ka4u_read_plain(f)
    miss <- setdiff(need, names(x)); if (length(miss)) ka4u_fail(sprintf("%s lacks the column(s) %s", basename(f), paste(miss, collapse = ", ")))
    if (anyDuplicated(x$row_id)) ka4u_fail(sprintf("a row is listed twice in %s", basename(f)))
    if (anyNA(x$class) || any(!nzchar(x$class))) ka4u_fail(sprintf("a line without a class in %s", basename(f)))
    list(file = f, sha = kn_run2_sha256(f), x = x)
  })
}
# The lines of the files against the planned rows. `planned`: rows of one kind with column `done`. Returns list(lines = the planned rows that get a line (with class), count = per file).
kl2c_match <- function(planned, files, kind) {
  got <- rep(NA_character_, nrow(planned)); count <- NULL
  for (z in files) {
    x <- z$x
    k <- match(x$row_id, planned$row_id)
    hit <- !is.na(k)
    if (any(hit)) {
      p <- planned[k[hit], ]; y <- x[hit, ]
      if (kind == "forecast") {
        if (!all(y$dataset_id == p$dataset_id & y$arm == p$arm & y$variant == p$variant & y$rate_id == p$rate_id)) ka4u_defect(sprintf("a line of %s does not describe the planned record of its row id", basename(z$file)))
      } else if (!all(y$kind == "fit" & y$group == paste("fit", p$method, p$arm, p$rate_id, sep = "|"))) ka4u_defect(sprintf("a line of %s does not describe the planned fit of its row id", basename(z$file)))
      if (any(!is.na(got[k[hit]]))) ka4u_fail(sprintf("a planned row is in two files (%s and another)", basename(z$file)))
      got[k[hit]] <- y$class
    }
    done <- planned$done[k[hit]]
    count <- rbind(count, data.frame(file = z$file, sha256 = z$sha, n_lines = nrow(x), n_written = sum(!done), n_left_out_completed = sum(done), n_left_out_not_planned = sum(!hit), stringsAsFactors = FALSE))
  }
  planned$class <- got
  list(planned = planned, count = count)
}
# L2D-A4c fix1 (begin; audit S2): what became of every listed planned row. `p`: the planned rows of both kinds with `done` and `class`. Returns per row: "done", "open", "final", "input_missing" (settled), "not_final",
# "unknown". The final classes are the scorer's. `input_missing` is settled only for a forecast whose fit (the scorer's fit variant of the form) is listed with a final class; else the scorer holds it pending.
kl2c_not_final_classes <- c("active", "oom", "cancelled", "not_submitted", "ok", "partial", "error")   # the classifiers' other classes
kl2c_status <- function(p) {
  out <- ifelse(p$done, "done", ifelse(is.na(p$class), "open",
         ifelse(p$class %in% KA4S$classes_final, "final", ifelse(p$class == "input_missing", "input_missing", ifelse(p$class %in% kl2c_not_final_classes, "not_final", "unknown")))))
  fits <- p[p$kind == "fit" & out == "final", , drop = FALSE]
  fit_key <- .ka4s_class_key(fits$dataset_id, fits$arm, fits$method, fits$variant)
  for (i in which(out == "input_missing")) {
    member <- if (p$variant[i] == KA4U$replacement) "K0" else sub("^F-L2d-", "", p$variant[i])
    v <- if (p$kind[i] == "forecast" && p$method[i] == "karst") ka4s_fit_variant(member) else NULL
    if (is.null(v) || !(.ka4s_class_key(p$dataset_id[i], p$arm[i], p$method[i], v) %in% fit_key)) out[i] <- "not_final"
  }
  out
}
# L2D-A4c fix1 (end)
kl2c_rows_main <- function(argv = commandArgs(trailingOnly = TRUE)) {
  study <- Sys.getenv("KN_STUDY")
  if (nzchar(Sys.getenv("KN_SUPERSEDE")) || any(argv %in% c("--supersede", "--force"))) ka4u_fail("refused: KN_SUPERSEDE / --supersede is not an option here: nothing is overwritten")
  a <- list(fc = character(0), fit = character(0), root = NULL, tag = NULL)
  key <- c("--l2d-root" = "root", "--rows-tag" = "tag", "--fc-rows" = "fc", "--fit-rows" = "fit")
  if (length(argv) %% 2L) ka4u_fail("usage: kn_l2d_a4c_rows_Ver2.R --l2d-root DIR --rows-tag rN [--fc-rows FILE ...] [--fit-rows FILE ...]")   # L2D-A4c fix1
  for (i in seq(1L, max(length(argv) - 1L, 1L), 2L)) {
    if (!(argv[i] %in% names(key)) || is.na(argv[i + 1L])) ka4u_fail(paste("unknown or incomplete argument:", argv[i]))
    k <- key[[argv[i]]]
    if (k %in% c("fc", "fit")) a[[k]] <- c(a[[k]], argv[i + 1L]) else a[[k]] <- argv[i + 1L]
  }
  if (is.null(a$root) || is.null(a$tag) || !grepl("^r[0-9]+$", a$tag)) ka4u_fail("usage: --l2d-root DIR --rows-tag rN (r followed by digits)")
  if (KL2A4CU$seeds != "old") ka4u_fail("refused: new seeds have no record of stage C")
  abs_of <- function(p) if (grepl("^/", p)) p else file.path(study, p)
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  kn_split_guard_start()                                                     # the LAST setup step
  if (!isTRUE(kn_split_guard_active())) ka4u_fail("the split guard is not active after the setup")
  at <- kl2c_roots(study, abs_of(a$root))
  out <- file.path(at$root, paste0("a4_rows_", a$tag))
  if (dir.exists(out)) ka4u_fail(paste("refused: the folder exists (never overwritten):", out))
  ut <- file.path(at$root, "tables", KL2A4CU$units_table); um <- file.path(at$root, "tables", KL2A4CU$units_manifest)
  if (!file.exists(ut) || !file.exists(um)) ka4u_fail("the units table or its manifest is missing: run make-units-tasks first")
  m <- ka4u_read_plain(um)
  if (!identical(kn_run2_sha256(ut), m$sha256[m$role == "output"])) ka4u_fail("the units table differs from its manifest")
  u <- ka4u_read_task_table(ut)
  planned <- kl2c_planned(u)
  kn_run2_assert_guard()
  planned$done <- vapply(seq_len(nrow(planned)), function(i)
    kn_run2_row_state(kn_run2_out_file(at$stagec, list(kind = planned$kind[i], method = planned$method[i], rate_id = planned$rate_id[i], row_id = planned$row_id[i]))) %in% c("ok", "partial", "error"), NA)
  fc <- kl2c_match(planned[planned$kind == "forecast", ], kl2c_read_rows_files(vapply(a$fc, abs_of, ""), "forecast"), "forecast")
  fit <- kl2c_match(planned[planned$kind == "fit", ], kl2c_read_rows_files(vapply(a$fit, abs_of, ""), "fit"), "fit")
  rows_of <- function(p) { x <- p[!p$done & !is.na(p$class), c("dataset_id", "arm", "method", "variant", "class")]; rownames(x) <- NULL; x }
  all_rows <- rbind(fc$planned, fit$planned); all_rows$status <- kl2c_status(all_rows)   # L2D-A4c fix1 (begin; audit S2)
  account <- do.call(rbind, lapply(c(forecast = "forecast", fit = "fit"), function(k) {
    s <- all_rows$status[all_rows$kind == k]
    data.frame(n_planned = length(s), n_completed = sum(s == "done"), n_listed = sum(!(s %in% c("done", "open"))), n_listed_final = sum(s == "final"), n_listed_input_missing = sum(s == "input_missing"),
               n_listed_not_final = sum(s == "not_final"), n_listed_unknown = sum(s == "unknown"), n_open = sum(s == "open"))
  }))   # L2D-A4c fix1 (end)
  account <- cbind(kind = c("forecast", "fit"), account)
  open <- rbind(fc$planned, fit$planned); open <- open[!open$done & is.na(open$class), c("kind", "row_id")]
  inputs <- rbind(data.frame(file = ut, sha256 = kn_run2_sha256(ut), n_lines = nrow(u), n_written = NA, n_left_out_completed = NA, n_left_out_not_planned = NA), fc$count, fit$count)
  bad <- all_rows[all_rows$status %in% c("not_final", "unknown"), c("kind", "row_id", "class", "status"), drop = FALSE]; rownames(bad) <- NULL   # L2D-A4c fix1
  dir.create(out, recursive = TRUE)
  put <- function(x, name) { f <- file.path(out, paste0("l2d_cpl_stagec__", name, ".tsv")); kn_run2_write_tsv(x, f); cat(sprintf("written %s sha256 %s (%d rows)\n", f, kn_run2_sha256(f), nrow(x))) }
  put(rows_of(fc$planned), "fc_rows"); put(rows_of(fit$planned), "fit_rows"); put(inputs, "inputs"); put(account, "account"); put(open, "open"); put(bad, "not_final")   # L2D-A4c fix1
  for (i in seq_len(nrow(inputs))) cat(sprintf("input %s sha256 %s: %d line(s)%s\n", inputs$file[i], inputs$sha256[i], inputs$n_lines[i], if (is.na(inputs$n_written[i])) "" else
    sprintf(", %d written, %d left out (record completed), %d left out (not a planned row)", inputs$n_written[i], inputs$n_left_out_completed[i], inputs$n_left_out_not_planned[i])))
  for (i in seq_len(nrow(account))) cat(sprintf("planned stage C %s rows: %d; completed %d; listed with a class %d (final %d, input_missing %d, not final %d, unknown class %d); OPEN %d\n", account$kind[i], account$n_planned[i],   # L2D-A4c fix1
    account$n_completed[i], account$n_listed[i], account$n_listed_final[i], account$n_listed_input_missing[i], account$n_listed_not_final[i], account$n_listed_unknown[i], account$n_open[i]))   # L2D-A4c fix1
  if (nrow(bad)) cat(sprintf("NOT COMPLETE: %d listed stage C rows are not final or of an unknown class (l2d_cpl_stagec__not_final.tsv): the scorer holds them open\n", nrow(bad)))   # L2D-A4c fix1
  if (nrow(open)) cat(sprintf("NOT COMPLETE: %d planned stage C rows have neither a completed record nor a line in a given file\n", nrow(open)))   # L2D-A4c fix1
  if (nrow(open) || nrow(bad)) return(1L)   # L2D-A4c fix1
  0L
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4c_rows_Ver2.R")) {   # L2D-A4c fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4c_units_settings_Ver2.R", "kn_l2d_a4c_units_Ver2.R", "kn_l2d_a4_score_lib_Ver3.R"))   # L2D-A4c fix1
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    st <- tryCatch(kl2c_rows_main(), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_a4c_rows: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
