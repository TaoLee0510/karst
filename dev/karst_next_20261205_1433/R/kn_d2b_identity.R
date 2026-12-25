# kn_d2b_identity.R -- the R part of the identity check of O-L1b on the HPC image (step 1.3 writes it, step 1.7 runs it
# through hpc/d2b_identity.sh; design/D1b_OL1B.md 5.1 items (a) to (e); PLAN_Ver6 13, stop rule "bit identity").
#
#   Rscript R/kn_d2b_identity.R sample OUTDIR [--d4 FILE] [--baseline FILE] [--old ROOT]
#       draws the sample (rule below) from the stage-2 task tables and writes OUTDIR/tasks_d2b_id_{b,c,d,e}.tsv and
#       OUTDIR/sample_rule.tsv. Rows of b, c and d are the stage-2 rows as they are (only `task` renumbered).
#   Rscript R/kn_d2b_identity.R compare TABLE NEWROOT [--old ROOT] [--expect-library-e2 HASH] --out FILE.tsv
#       for every row of TABLE: the stage-2 record (under --old ROOT) against the record the runner wrote again under
#       NEWROOT, on the fields of KD2B_ID$fields_*; prints SAME / DIFF lines and "D2B IDENTITY PASS" or "... FAIL".
#       Default rows (item d; fix round 1, F1): the new record's library_hash must be HASH (the E2 library hash of
#       lib_d2_oracle: the rerun really loaded the oracle build) and the stage-2 record's the stage-2 gate's
#       reference_library_hash_e2 (the library the default fits loaded); without --expect-library-e2 a default row fails.
#   Rscript R/kn_d2b_identity.R direct TABLE --out FILE.tsv
#       item (e): per cell, the first candidate data set on which O-L1b acts; there the O-L1b fit of the plug-in against a
#       direct karst::fit_sparse_joint(..., residual_wide = L, residual_wide_sd = 1) call (and O-L1b+B7b against D2's
#       fit call with L and D2's B7b frame), fit object and map bit for bit
#
# Sample rule (written before any run; design/D1b_OL1B.md 5.1 leaves the sizes to step 1.3):
#   cells   (b) O-L1 rows of tasks_run2_fit_d4.tsv: group (km_group_of) x generator x rate (r1, lit1, lit2, lit3);
#               every non-empty cell, one row each (at most 9 groups x 2 x 4 = 72; N-flat has no O-L1 row)
#           (c) B7b rows of tasks_run2_fit_d4.tsv in chr, ctx, iso: group x generator x rate; one row each (at most 24)
#           (d) karst default rows of tasks_run2_fit_baseline.tsv in the oracle arm ("oracle", or "both" at r1), two time
#               points, chr, ctx, iso, rates r1, lit1, lit2, lit3: group x rate (any generator); one row each (at most 12)
#           (e) O-L1 rows of tasks_run2_fit_d4.tsv in chr, ctx, iso: group x generator (6 cells); up to 20 candidates per
#               cell, written as O-L1b rows; `direct` takes the first candidate on which O-L1b acts (else the first). Fix
#               round 1, F8: `direct` passes only if O-L1b acts in at least one cell of each of chr, ctx and iso
#   order   the rows of a cell sorted by row_id (radix), then permuted by sample.int(n) after
#           set.seed(kn_run2_seed("d2b_identity|<item>|<cell>")) with RNGkind Mersenne-Twister / Inversion / Rejection;
#           kn_run2_seed = first 8 hex digits of SHA-256 of "karst_next|<key>" mod 2^31 - 1 (RECORD_SPEC 1)
#   take    (b, c, d) the first row in that order whose stage-2 record is complete (<row id>.rds and its .run.tsv),
#           whose run record reads status ok, and whose record holds a map and a prediction (fix round 1, F4: compare
#           requires them; a fit without a map, RECORD_SPEC 10, is not drawn); a cell without one is listed in sample_rule.tsv as "none" (a failure of
#           the check: the cell's fits are reused by stage 2b and must exist). (e) the first 20 rows in that order.
# Compared ("bit for bit" of note 5.1 on what a stage-2 record holds: the fit object is not kept in the records, so its
# mode is compared through the recorded quantities of the mode, prediction on the node table, scales, history, major gap
# and convergence; the map in full): KD2B_ID$fields_common, plus fields_oracle (b, c) or fields_default (d).
# Item (a) here: every stage-2 oracle record of the sample and every new one names the build hash of the gate (PASS).
#
# Version 2 (fix round 1 after the audit of step 1.4, log/D2b_A.md): F1 library hashes of item (d), F4 required fields,
# F6 guard check in ok_record, F8 acting in every group. Version 1: log/D2b_work/before_fix1/R/ (sha256 aa01aa18...).
# Rules (PLAN_Ver6 section 5): kn_boot_guard.R first, then packages and sources, then kn_guard_install again, then
# kn_split_guard_start(<the table>) LAST; kn_split_guard_active() before each read loop; every file read is a design or
# task table, or a file whose name begins with its row id (records, data sets, populations). No other process reads.

KD2B_ID <- list(
  version = "D2b identity Ver2",
  rates = c("r1", "lit1", "lit2", "lit3"),
  groups_l1b = c("chr", "ctx", "iso"),
  n_candidates = 20L,
  fields_common = c("status", "message", "convergence", "minobs", "domain", "map", "map_status", "no_map_reason", "prediction", "prediction_on",
                    "seed", "seed_key", "beta_given", "variant", "arm"),
  # extra$... of an oracle record (RECORD_SPEC 4 and 11)
  fields_oracle = c("build_sha256", "patch_sha256", "frame_sha256", "oracle", "oracle_arguments", "oracle_frame_sha256", "rebuild_gradient",
                    "scales", "history", "option_diagnostics", "as_alfak_seed", "fit_seed", "rng", "n_map", "n_domain", "convergence_raw", "map_outside_Rd"),
  # extra$... of a default record (E2)
  fields_default = c("as_alfak_seed", "fit_seed", "rng", "n_map", "n_domain", "convergence_raw", "map_outside_Rd", "series", "no_map"),
  # fix round 1, F4: present and not NULL in both records of every compared row; oracle rows also these fields of extra
  required_common = c("map", "prediction", "domain", "convergence"),
  required_oracle = c("oracle", "scales", "rebuild_gradient")
)

# The sample of one item from development rows `x` (already through the guard), cells given by the columns `by`.
# `has_record(row)`: TRUE when the stage-2 record of the row is complete with status ok (NULL: no such condition).
# Returns the rows taken (with columns item, cell, rank, n_cell) and the rule's table (one row per cell).
kn_d2b_id_draw <- function(x, item, by, has_record = NULL, n_take = 1L) {
  stopifnot(is.data.frame(x), all(by %in% names(x)))
  old <- if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) get(".Random.seed", envir = globalenv()) else NULL
  kind <- RNGkind()
  on.exit({ suppressWarnings(RNGkind(kind[1L], kind[2L], kind[3L])); if (is.null(old)) { if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv()) } else assign(".Random.seed", old, envir = globalenv()) })
  suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))
  cell <- do.call(paste, c(unname(as.list(x[by])), sep = "|"))
  taken <- list(); rule <- list()
  for (cl in sort(unique(cell), method = "radix")) {
    y <- x[cell == cl, , drop = FALSE]
    y <- y[order(y$row_id, method = "radix"), , drop = FALSE]
    key <- paste("d2b_identity", item, cl, sep = "|")
    seed <- kn_run2_seed(key)
    set.seed(seed)
    perm <- sample.int(nrow(y))
    got <- integer(0)
    for (r in perm) {
      if (length(got) >= n_take) break
      if (is.null(has_record) || isTRUE(has_record(y[r, , drop = FALSE]))) got <- c(got, r)
    }
    rule[[length(rule) + 1L]] <- data.frame(item = item, cell = cl, seed_key = key, seed = seed, n_cell = nrow(y), n_taken = length(got),
                                            row_id = if (length(got)) paste(y$row_id[got], collapse = ";") else "none", stringsAsFactors = FALSE)
    if (length(got)) {
      z <- y[got, , drop = FALSE]
      z$item <- item; z$cell <- cl; z$rank <- seq_along(got); z$n_cell <- nrow(y)
      taken[[length(taken) + 1L]] <- z
    }
  }
  list(rows = if (length(taken)) do.call(rbind, taken) else NULL, rule = do.call(rbind, rule))
}

# The O-L1b rows (variant v) of the data sets of stage-2 rows `x` (same identity, arm, beta; new row id and seed key).
kn_d2b_id_as_variant <- function(x, v) {
  x$variant <- v
  x$row_id <- kn_run2_fit_id(x$dataset_id, x$method, x$arm, v)
  x$seed_key <- kn_run2_fit_seed_key(x$dataset_id, x$method, v)
  x$purpose <- "D2b-identity"
  x
}

# A stage-2 task table cut to the sample: stage-2 columns unchanged, `task` 1..n in the order given.
kn_d2b_id_table <- function(rows, keep = c(.kn_run2_cols, "item", "cell", "rank", "n_cell")) {
  if (is.null(rows) || !nrow(rows)) return(NULL)
  rows <- rows[, intersect(keep, names(rows)), drop = FALSE]
  rows$task <- seq_len(nrow(rows)); rownames(rows) <- NULL
  if (anyDuplicated(rows$row_id)) stop("the sample repeats a row id", call. = FALSE)
  rows
}

# Field-by-field comparison of two records (lists) on `fields`; `extra_fields` are taken from $extra. Returns a data frame
# (field, same, note). A field missing from both records is "absent in both" (same TRUE); missing from one is a difference.
# `required` (fix round 1, F4): names of `fields` / `extra_fields` that must be present and not NULL in both records; for
# them "absent in both" (or NULL in both) is a difference, so no compared row can pass on nothing.
kn_d2b_id_compare_records <- function(old, new, fields, extra_fields = character(0), required = character(0)) {
  one <- function(a, b, nm, where) {
    if (nm %in% required && (is.null(a[[nm, exact = TRUE]]) || is.null(b[[nm, exact = TRUE]])))
      return(data.frame(field = paste0(where, nm), same = FALSE, note = "required, absent or NULL in a record", stringsAsFactors = FALSE))
    ina <- nm %in% names(a); inb <- nm %in% names(b)
    if (!ina && !inb) return(data.frame(field = paste0(where, nm), same = TRUE, note = "absent in both", stringsAsFactors = FALSE))
    if (ina != inb) return(data.frame(field = paste0(where, nm), same = FALSE, note = if (ina) "missing in the new record" else "missing in the stage-2 record", stringsAsFactors = FALSE))
    s <- identical(a[[nm]], b[[nm]])
    note <- ""
    if (!s && is.list(a[[nm]]) && is.list(b[[nm]])) {
      k <- union(names(a[[nm]]), names(b[[nm]]))
      note <- paste0("differs in: ", paste(utils::head(k[!vapply(k, function(z) identical(a[[nm]][[z]], b[[nm]][[z]]), NA)], 6L), collapse = ","))
    }
    data.frame(field = paste0(where, nm), same = s, note = note, stringsAsFactors = FALSE)
  }
  rows <- c(lapply(fields, function(f) one(old, new, f, "")),
            lapply(extra_fields, function(f) one(if (is.null(old$extra)) list() else old$extra, if (is.null(new$extra)) list() else new$extra, f, "extra$")))
  do.call(rbind, rows)
}

# The input and ctx the runner gives a fit plug-in (R/kn_run2_task.R main(): train, beta, seed, seed_key; ctx with the
# full data set and the population), for `direct`. `ds`: the data set object; `pop_file`: the population's file.
kn_d2b_id_input <- function(row, ds) {
  train <- list(dataset_id = ds$dataset_id, counts = ds$counts, days = ds$days, days_rel = ds$days_rel, depth = ds$depth,
                cutoff_day = ds$cutoff_day, t0 = ds$t0)
  list(row = row, train = train, beta = row$beta_fit, seed = kn_run2_seed(row$seed_key), seed_key = row$seed_key)
}
# The population is read once per ctx (kept in the closure).
kn_d2b_id_ctx <- function(ds, pop_file) {
  pop <- NULL
  list(tmp = tempfile("kn_d2b_id_"), memory_tier = "", log = function(msg) message(msg),
       dataset_full = function() ds,
       read_population = function() {
         if (is.null(pop)) {
           kn_run2_assert_guard()
           if (!file.exists(pop_file)) stop("the population is missing: ", pop_file, call. = FALSE)
           pop <<- readRDS(pop_file)
         }
         pop
       })
}

# Item (e) on one data set: the plug-in's O-L1b fit against a direct call with its list L, and O-L1b+B7b against D2's fit
# call with L and D2's own B7b frame. Returns a data frame of checks (check, same, note).
kn_d2b_id_direct_one <- function(row, ds, ctx) {
  strip <- function(f) { f$diagnostics$seconds <- NULL; f }
  in1 <- kn_d2b_id_input(kn_d2b_id_as_variant(row, "O-L1b"), ds)
  in2 <- kn_d2b_id_input(kn_d2b_id_as_variant(row, "O-L1b+B7b"), ds)
  r1 <- suppressWarnings(kn_d2b_run(in1, ctx))
  r2 <- suppressWarnings(kn_d2b_run(in2, ctx))
  out <- list()
  add <- function(check, same, note = "") out[[length(out) + 1L]] <<- data.frame(check = check, same = isTRUE(same), note = note, stringsAsFactors = FALSE)
  add("plug-in fits ok", identical(r1$status, "ok") && identical(r2$status, "ok"), paste(r1$status, r2$status))
  if (!identical(r1$status, "ok") || !identical(r2$status, "ok")) return(do.call(rbind, out))
  L <- r1$extra$oracle$`O-L1b`$wide
  acts <- isTRUE(r1$extra$oracle$`O-L1b`$acts)
  add("O-L1b and O-L1b+B7b: same list, same frame hash, same acts", identical(L, r2$extra$oracle$`O-L1b`$wide) &&
        identical(r1$extra$oracle_frame_sha256[["O-L1b"]], r2$extra$oracle_frame_sha256[["O-L1b"]]) && identical(acts, isTRUE(r2$extra$oracle$`O-L1b`$acts)),
      sprintf("n_wide %d, acts %s", length(L), acts))
  # direct call of the template: fit_sparse_joint with residual_wide = L, residual_wide_sd = 1, then as_alfak as E2
  ct <- kn_e2_counts_times(in1$train)
  set.seed(in1$seed)
  a <- list(ct$counts, dt = diff(ct$times), beta = in1$beta)
  if (length(L)) { a$residual_wide <- L; a$residual_wide_sd <- 1 }
  fd <- suppressWarnings(do.call(karst::fit_sparse_joint, a))
  add("(e) O-L1b fit object = direct fit_sparse_joint(residual_wide = L, residual_wide_sd = 1)", identical(strip(r1$state$fit), strip(fd)))
  ad <- tryCatch(karst::as_alfak(fd, minobs = KE2$minobs, nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, correct_efflux = TRUE, first_time = ct$times[1L],
                                 xval = FALSE, seed = kn_e2_subseed(in1$seed_key, "as_alfak")), error = function(e) e)
  if (inherits(ad, "error")) add("(e) O-L1b map = direct as_alfak", is.null(r1$map), conditionMessage(ad))
  else add("(e) O-L1b map = direct as_alfak", !is.null(r1$map) && identical(r1$map$k, as.character(ad$landscape$k)) && identical(r1$map$mean, as.numeric(ad$landscape$mean)))
  # O-L1b+B7b: D2's own fit call with L and D2's B7b frame (kn_d2_oracle "B7b")
  pop <- ctx$read_population(); beta_own <- as.numeric(pop$row$beta)
  truth <- kn_run2_truth_object(ds, pop, row)
  first_day <- format(ds$days[1L], scientific = FALSE, trim = TRUE)
  b7 <- kn_d2_oracle("B7b", ct$counts, diff(ct$times), in2$beta, truth, pop$landscape, row$generator, beta_own, pop$snapshots[[first_day]])
  a2 <- c(if (length(L)) list(residual_wide = L, residual_wide_sd = 1), list(initial_prior_override = b7$args$initial_prior_override))
  d2 <- suppressWarnings(kn_d2_run_karst(in2, a2, ctx))
  add("(e) O-L1b+B7b fit object = D2's fit call with L and D2's B7b frame", identical(strip(r2$state$fit), strip(d2$state$fit)))
  add("(e) O-L1b+B7b map = D2's fit call with L and D2's B7b frame", identical(r2$map, d2$map))
  add("O-L1b+B7b frame hash = D2's B7b frame hash", identical(r2$extra$frame_sha256, unname(b7$frame_sha256[["B7b"]])))
  do.call(rbind, out)
}

kn_d2b_id_args <- function(argv, name, default = NULL) {
  j <- match(name, argv)
  if (is.na(j)) return(list(value = default, argv = argv))
  list(value = argv[[j + 1L]], argv = argv[-c(j, j + 1L)])
}

kn_d2b_identity_main <- function(argv) {
  usage <- "usage: kn_d2b_identity.R sample OUTDIR [--d4 F] [--baseline F] [--old ROOT] | compare TABLE NEWROOT [--old ROOT] [--expect-library-e2 H] --out F | direct TABLE --out F"
  if (!length(argv) || !(argv[[1L]] %in% c("sample", "compare", "direct"))) stop(usage, call. = FALSE)
  mode <- argv[[1L]]
  a <- kn_d2b_id_args(argv, "--old", file.path(KN_OUT, "run2")); old_root <- a$value; argv <- a$argv
  a <- kn_d2b_id_args(argv, "--out"); out_file <- a$value; argv <- a$argv
  a <- kn_d2b_id_args(argv, "--expect-library-e2", NA_character_); expect_e2 <- a$value; argv <- a$argv
  a <- kn_d2b_id_args(argv, "--d4", file.path(old_root, "tables", "tasks_run2_fit_d4.tsv")); d4_file <- a$value; argv <- a$argv
  a <- kn_d2b_id_args(argv, "--baseline", file.path(old_root, "tables", "tasks_run2_fit_baseline.tsv")); base_file <- a$value; argv <- a$argv
  if (mode == "direct") {                                                     # packages and sources before the guards (rule 1)
    source(file.path(KN_STUDY, "R", "kn_d2b_plugins.R"))
    for (p in c("karst", "TMB")) suppressPackageStartupMessages(loadNamespace(p))
  }
  kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  if (mode == "sample") {
    if (length(argv) != 2L) stop(usage, call. = FALSE)
    out_dir <- argv[[2L]]
    d4 <- kn_split_guard_start(d4_file); kn_run2_assert_guard()                 # LAST setup step (rule 1)
    base <- kn_dev_rows(utils::read.delim(base_file, stringsAsFactors = FALSE, quote = "", comment.char = ""))
    kn_run2_assert_guard()
    ok_record <- function(r) {
      kn_run2_assert_guard()                                                    # rule 2, before each read (fix round 1, F6)
      f <- kn_run2_out_file(old_root, r)
      if (!file.exists(f) || !file.exists(paste0(f, ".run.tsv"))) return(FALSE)
      rr <- utils::read.delim(paste0(f, ".run.tsv"), stringsAsFactors = FALSE, colClasses = "character")
      if (!identical(rr$value[rr$item == "status"], "ok")) return(FALSE)
      rec <- readRDS(f)
      identical(rec$status, "ok") && !is.null(rec$map) && !is.null(rec$prediction)
    }
    d4$group <- km_group_of(d4$condition_id); base$group <- km_group_of(base$condition_id)
    two <- function(x) x[x$n_tp == 2L & x$rate_id %in% KD2B_ID$rates, , drop = FALSE]
    b <- kn_d2b_id_draw(two(d4[d4$variant == "O-L1" & !is.na(d4$group), ]), "b", c("group", "generator", "rate_id"), ok_record)
    c_ <- kn_d2b_id_draw(two(d4[d4$variant == "B7b" & d4$group %in% KD2B_ID$groups_l1b, ]), "c", c("group", "generator", "rate_id"), ok_record)
    d <- kn_d2b_id_draw(two(base[base$method == "karst" & base$variant == "default" & base$arm %in% c("oracle", "both") & base$group %in% KD2B_ID$groups_l1b, ]),
                        "d", c("group", "rate_id"), ok_record)
    e <- kn_d2b_id_draw(two(d4[d4$variant == "O-L1" & d4$group %in% KD2B_ID$groups_l1b, ]), "e", c("group", "generator"), NULL, n_take = KD2B_ID$n_candidates)
    dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
    for (it in list(list("b", b), list("c", c_), list("d", d))) {
      t <- kn_d2b_id_table(it[[2]]$rows)
      if (!is.null(t)) kn_run2_write_tsv(t, file.path(out_dir, sprintf("tasks_d2b_id_%s.tsv", it[[1]])))
    }
    te <- kn_d2b_id_table(if (is.null(e$rows)) NULL else kn_d2b_id_as_variant(e$rows, "O-L1b"))
    if (!is.null(te)) kn_run2_write_tsv(te, file.path(out_dir, "tasks_d2b_id_e.tsv"))
    rule <- rbind(b$rule, c_$rule, d$rule, e$rule)
    rule$version <- KD2B_ID$version
    kn_run2_write_tsv(rule, file.path(out_dir, "sample_rule.tsv"))
    n_none <- sum(rule$row_id == "none" & rule$item != "e")
    cat(sprintf("sample: b %d, c %d, d %d rows; e %d cells (%d candidates); cells without a complete stage-2 record: %d\n",
                if (is.null(b$rows)) 0L else nrow(b$rows), if (is.null(c_$rows)) 0L else nrow(c_$rows), if (is.null(d$rows)) 0L else nrow(d$rows),
                nrow(e$rule), if (is.null(e$rows)) 0L else nrow(e$rows), n_none))
    return(invisible(if (n_none == 0L) 0L else 1L))
  }
  if (mode == "compare") {
    if (length(argv) != 3L || is.null(out_file)) stop(usage, call. = FALSE)
    tab <- kn_split_guard_start(argv[[2L]]); kn_run2_assert_guard()            # LAST setup step (rule 1)
    new_root <- argv[[3L]]
    gate <- kn_d2b_id_gate_read(file.path(KN_STUDY, "log", "gate_d2_identity.txt"))
    rows <- list()
    for (i in seq_len(nrow(tab))) {
      kn_run2_assert_guard()
      r <- tab[i, , drop = FALSE]
      fo <- kn_run2_out_file(old_root, r); fn <- kn_run2_out_file(new_root, r)
      if (!file.exists(fo) || !file.exists(fn)) {
        rows[[length(rows) + 1L]] <- data.frame(row_id = r$row_id, field = "record", same = FALSE, note = if (!file.exists(fo)) "no stage-2 record" else "no new record", stringsAsFactors = FALSE)
        next
      }
      o <- readRDS(fo); n <- readRDS(fn)
      oracle <- r$variant != "default"
      cmp <- kn_d2b_id_compare_records(o, n, KD2B_ID$fields_common, if (oracle) KD2B_ID$fields_oracle else KD2B_ID$fields_default,
                                       required = c(KD2B_ID$required_common, if (oracle) KD2B_ID$required_oracle))
      if (oracle) {
        # item (a): the stage-2 record and the new one name the build of the gate, and the gate reads PASS
        g_ok <- identical(gate$verdict, "PASS") && identical(o$extra$build_sha256, gate$oracle_build_sha256) && identical(n$extra$build_sha256, gate$oracle_build_sha256)
        cmp <- rbind(cmp, data.frame(field = "(a) build_sha256 = gate oracle_build_sha256, gate PASS", same = g_ok,
                                     note = substr(paste0(o$extra$build_sha256, ""), 1L, 12L), stringsAsFactors = FALSE))
      }
      if (!oracle) {
        # item (d), fix round 1 F1: the rerun loaded the oracle build, the stage-2 default fit the gate's reference library
        l_ok <- !is.na(expect_e2) && identical(n$library_hash, expect_e2) && identical(o$library_hash, gate$reference_library_hash_e2)
        cmp <- rbind(cmp, data.frame(field = "(d) library_hash: new = E2 hash of lib_d2_oracle, stage-2 = gate reference_library_hash_e2", same = l_ok,
                                     note = paste0("new ", substr(paste0(n$library_hash, ""), 1L, 12L), ", stage-2 ", substr(paste0(o$library_hash, ""), 1L, 12L)),
                                     stringsAsFactors = FALSE))
      }
      cmp$row_id <- r$row_id
      rows[[length(rows) + 1L]] <- cmp[, c("row_id", "field", "same", "note")]
    }
    res <- do.call(rbind, rows)
    for (j in seq_len(nrow(res))) cat(sprintf("%s %s | %s%s\n", if (res$same[j]) "SAME" else "DIFF", res$row_id[j], res$field[j], if (nzchar(res$note[j])) paste0(" (", res$note[j], ")") else ""))
    kn_run2_write_tsv(res, out_file)
    pass <- nrow(res) > 0L && all(res$same)
    cat(sprintf("%s: %d of %d fields the same over %d rows (%s)\n", if (pass) "D2B IDENTITY PASS" else "D2B IDENTITY FAIL", sum(res$same), nrow(res), nrow(tab), basename(argv[[2L]])))
    return(invisible(if (pass) 0L else 1L))
  }
  # direct (item e)
  if (length(argv) != 2L || is.null(out_file)) stop(usage, call. = FALSE)
  tab <- kn_split_guard_start(argv[[2L]]); kn_run2_assert_guard()              # LAST setup step (rule 1)
  ds_root <- Sys.getenv("KN_RUN2_DATASETS", file.path(KN_OUT, "datasets"))
  pop_root <- Sys.getenv("KN_RUN2_POPULATIONS", file.path(KN_OUT, "populations"))
  rows <- list()
  for (cl in unique(tab$cell)) {
    y <- tab[tab$cell == cl, , drop = FALSE]
    y <- y[order(y$rank), , drop = FALSE]
    pick <- NULL; tried <- 0L
    for (i in seq_len(nrow(y))) {
      kn_run2_assert_guard()
      r <- y[i, , drop = FALSE]; tried <- tried + 1L
      ds <- readRDS(file.path(ds_root, r$generator, paste0(r$dataset_id, ".rds")))
      ctx <- kn_d2b_id_ctx(ds, file.path(pop_root, r$generator, paste0(r$population_id, ".rds")))
      pop <- ctx$read_population()
      ct <- kn_e2_counts_times(kn_d2b_id_input(r, ds)$train)
      truth <- kn_run2_truth_object(ds, pop, r)
      fr <- kn_d2b_oracle("O-L1b", ct$counts, diff(ct$times), r$beta_fit, truth, pop$landscape, r$generator, as.numeric(pop$row$beta), r$condition_id)
      rm(pop)                                                                     # the ctx keeps the population of the data set it serves
      if (isTRUE(fr$info$`O-L1b`$acts) || i == nrow(y)) { pick <- list(row = r, ds = ds, ctx = ctx, acts = isTRUE(fr$info$`O-L1b`$acts)); break }
    }
    cmp <- kn_d2b_id_direct_one(pick$row, pick$ds, pick$ctx)
    cmp$cell <- cl; cmp$row_id <- pick$row$row_id; cmp$acts <- pick$acts; cmp$candidates_tried <- tried
    rows[[length(rows) + 1L]] <- cmp
  }
  res <- do.call(rbind, rows)
  for (j in seq_len(nrow(res))) cat(sprintf("%s %s | %s | %s%s\n", if (res$same[j]) "SAME" else "DIFF", res$cell[j], res$row_id[j], res$check[j], if (nzchar(res$note[j])) paste0(" (", res$note[j], ")") else ""))
  kn_run2_write_tsv(res, out_file)
  # fix round 1, F8: O-L1b must act in at least one cell of each of chr, ctx and iso
  acting_groups <- unique(sub("[|].*$", "", res$cell[res$acts]))
  missing_groups <- setdiff(KD2B_ID$groups_l1b, acting_groups)
  pass <- nrow(res) > 0L && all(res$same) && !length(missing_groups)
  cat(sprintf("%s: %d of %d checks the same over %d cells (O-L1b acting in %d; groups without an acting cell: %s)\n", if (pass) "D2B DIRECT PASS" else "D2B DIRECT FAIL",
              sum(res$same), nrow(res), length(unique(res$cell)), length(unique(res$cell[res$acts])), if (length(missing_groups)) paste(missing_groups, collapse = ", ") else "none"))
  invisible(if (pass) 0L else 1L)
}

# The gate file as plain key=value lines (the same reading as kn_d2_gate_read of R/kn_d2_lib.R, which `compare` does not
# source: it loads no karst). Entries by exact name.
kn_d2b_id_gate_read <- function(file) {
  if (!file.exists(file)) return(list(verdict = NA_character_))
  lines <- readLines(file, warn = FALSE)
  kv <- lines[-1L][grepl("=", lines[-1L], fixed = TRUE)]
  keys <- sub("=.*$", "", kv); vals <- sub("^[^=]*=", "", kv)
  one <- function(k) if (sum(keys == k) == 1L) vals[keys == k] else NA_character_
  list(verdict = lines[[1L]], oracle_build_sha256 = one("oracle_build_sha256"), reference_library_hash_e2 = one("reference_library_hash_e2"))
}

# Run only when this file is the script of the Rscript call (R/tests/test_kn_d2b.R sources it for its functions).
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_d2b_identity.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"), local = globalenv())   # (1) the strict guard first
    suppressPackageStartupMessages(library(digest))                                         # (2) packages and sources
    source(file.path(KN_STUDY, "R", "kn_split_guard.R"), local = globalenv())
    source(file.path(KN_STUDY, "R", "kn_run2_lib.R"), local = globalenv())
    source(file.path(KN_STUDY, "R", "kn_measures.R"), local = globalenv())
    r <- tryCatch(kn_d2b_identity_main(commandArgs(trailingOnly = TRUE)), error = function(e) e)
    if (inherits(r, "error")) {
      code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) 5L else 1L
      message("kn_d2b_identity: ", conditionMessage(r)); quit(status = code)
    }
    quit(status = r)
  }
})
