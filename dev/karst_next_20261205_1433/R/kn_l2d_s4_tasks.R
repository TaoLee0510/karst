# kn_l2d_s4_tasks.R -- the frame, the identity set and the fit task tables of stage 4 of line L2d (step 4.3, code A).
# Specification: design/D2d_STAGE4_r2.md (sha256 9e2ca13a095b4e0ed446c351e2ed376cd534288fb700350028f664933cda8ab8), sections 2, 3.1, 4.2 and 12;
# PLAN_L2d_AMENDMENT_2_r2.md (approved by Tao on 2026-12-18 with every default: U2 only; row L not in force; no fits on the 142 failed data sets).
#
#   Rscript R/kn_l2d_s4_tasks.R frame        --l2d-root DIR --s1-dir DIR --s3-dir DIR [--out DIR]
#   Rscript R/kn_l2d_s4_tasks.R identity_set --l2d-root DIR --s1-dir DIR --baseline TABLE [--out DIR]
#   Rscript R/kn_l2d_s4_tasks.R tasks        --l2d-root DIR --s1-dir DIR --s3-dir DIR --baseline TABLE [--out DIR]
#     --l2d-root  results_hpc/l2d/<label>; its last part must match ^l2d_s4_ (stage 4 has one label and never writes anywhere else)
#     --s1-dir    stage 1's tables: <s1-dir>/<group>/l2d_datasets.tsv (development rows, through the guard)
#     --s3-dir    stage 3's tables folder (l2d_s3_select.tsv, l2d_s3_fits.tsv: tables with no `split` column)
#     --baseline  the stage-2 baseline fit task table (read only through kn_split_guard_start)
#     frame         2.3: the counts of the frame per group, rate set and arm, against the values the amendment expects; exit 1 when a total differs (stop S-4a)
#     identity_set  4.2: the 40 rows of the identity set from the stored table (l2d_s4_stored.tsv) and the frame; exit 1 when fewer than 40 can be drawn (stop S-4a)
#     tasks         2.2: the three task tables (identity 40 rows, first 616, fit 3,960) and their manifest; every assertion of 2.2 is a stop S-4a
# What the frame reads: stage 1's `dataset_id`, `split`, `base_id`, `group`, `rate_id`, `kept` only (the code selects by name and stops on any other column);
# no column with a fit's error or a fitted value. No random number is used: every order is the sha256 of "karst_next|<key>", ascending, in the C locale.
# This file is also sourced by R/kn_l2d_s4_checks.R for its functions; sourcing runs nothing.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

KL2S4 <- list(
  version = "L2d stage 4 tasks Ver1 (design/D2d_STAGE4_r2.md 9e2ca13a)",
  note_sha256 = "9e2ca13a095b4e0ed446c351e2ed376cd534288fb700350028f664933cda8ab8",
  label_re = "^l2d_s4_[A-Za-z0-9_.-]+$",
  purposes = c(identity = "L2d-s4-identity", first = "L2d-s4-first", fit = "L2d-s4-fit"),
  tables = c(identity = "tasks_l2d_s4_identity.tsv", first = "tasks_l2d_s4_first.tsv", fit = "tasks_l2d_s4_fit.tsv"),
  variants = c(identity = "L2d-U0", first = "L2d-U2", fit = "L2d-U2"),
  # G1 (3.1): the build hash of lib_l2d_form is also a constant, the same full 64-digit hash in this file, in hpc/l2d_s4_submit.sh and in hpc/l2d_s4_array_task.sh (one line each, marked `L2D-S4 build constant`);
  # the value is build_sha256 of results_hpc/l2d/l2d_s3_build/L2D_BUILD.tsv, pasted by the main session.
  build_sha256 = "45c76b1b30e1639b13f38b38d3c89fdbba6b3c9e696990fbcf59c63f73f5a9fe",          # L2D-S4 build constant (full hash, pasted by the main session)
  build_prefix = "45c76b1b",
  gate_s3 = "log/gate_l2d_s3_checks.txt", gate_s4 = "log/gate_l2d_s4_start.txt",
  allowed_dataset_cols = c("dataset_id", "split", "base_id", "group", "rate_id", "kept"),
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG"), driver_groups = c("iso", "chr", "ctx"), bg_groups = c("bg-G", "bg-MG"),
  rates_main = c("lit1", "lit2", "lit3"), rate_r1 = "r1",
  beta_default = 5e-5,
  # the identity set (4.2)
  id_r1_per_group = 4L, id_bg_visits = list(`bg-G` = c("lit1", "lit2", "lit3", "lit1", "lit2"), `bg-MG` = c("lit2", "lit3", "lit1", "lit2", "lit3")),
  id_rows_expected = 40L,
  # the counts of A 3.1 and of 2.2 / 2.3 (the code must reach them; a difference is stop S-4a)
  expected = c(kept = 2828L, g_iso = 895L, g_chr = 669L, g_ctx = 658L, `g_bg-G` = 293L, `g_bg-MG` = 313L, r_lit1 = 693L, r_lit2 = 565L, r_lit3 = 490L, r_r1 = 1080L,
               planned_u2 = 4576L, carry = 576L, carry_oracle = 476L, carry_default = 100L, in_pilot = 476L, main_datasets = 1502L, main_bases = 23L, bg_lit_datasets = 246L,
               pool3_r1 = 720L, bg_r1 = 360L),
  expected_rows = c(identity = 40L, first = 616L, fit = 3960L, planned = 4576L),
  # the cells the scorer and the failed-share table read (5.2): group sets, and (arm, rate set) pairs; `both` goes with r1 only
  group_sets = list(pool3 = c("iso", "chr", "ctx"), all5 = c("iso", "chr", "ctx", "bg-G", "bg-MG"), iso = "iso", chr = "chr", ctx = "ctx", `bg-G` = "bg-G", `bg-MG` = "bg-MG"),
  arm_rates = list(list(arm = "oracle", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")), list(arm = "oracle", rate_set = "lit1", rates = "lit1"),
                   list(arm = "oracle", rate_set = "lit2", rates = "lit2"), list(arm = "oracle", rate_set = "lit3", rates = "lit3"),
                   list(arm = "default", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")), list(arm = "default", rate_set = "lit1", rates = "lit1"),
                   list(arm = "default", rate_set = "lit2", rates = "lit2"), list(arm = "default", rate_set = "lit3", rates = "lit3"),
                   list(arm = "both", rate_set = "r1", rates = "r1")),
  tol_failed = 0.05
)

# ---- 1. Refusals the scripts and the tests share (3.1) --------------------------------------------------------------------------------------------
kn_l2s4_stop <- function(msg, stop = "S-4a") stop(structure(class = c("kn_l2s4_stop", "error", "condition"), list(message = sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
kn_l2s4_label_ok <- function(label) is.character(label) && length(label) == 1L && !is.na(label) && grepl(KL2S4$label_re, label)
# The label of a --l2d-root folder (its last part). Stage 4 has one label; a stage-3 label or any other name is refused.
kn_l2s4_label_of_root <- function(root) {
  lab <- basename(sub("/+$", "", root))
  if (!kn_l2s4_label_ok(lab)) stop(sprintf("refused: the results folder %s is not a stage-4 label folder (l2d_s4_<date>)", root), call. = FALSE)
  lab
}
# KN_SUPERSEDE is refused (G3): a label is never overwritten. `value` is the variable's value; empty is the only accepted value.
kn_l2s4_refuse_supersede <- function(value = Sys.getenv("KN_SUPERSEDE", "")) {
  if (nzchar(value)) stop("refused: KN_SUPERSEDE is set; a stage-4 label is never overwritten (design/D2d_STAGE4_r2.md 3.1, G3)", call. = FALSE)
  invisible(TRUE)
}
kn_l2s4_refuse_args <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop(sprintf("refused: %s is not an option of a stage-4 script", intersect(argv, c("--supersede", "--force"))[1L]), call. = FALSE)
  invisible(TRUE)
}

# ---- 2. The gate, as the shell scripts read it (3.1); the same rules in R so that the two can be tested against each other --------------------------------
kn_l2s4_build_sha256 <- function(pkg_dir) {
  rel <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"); rel <- rel[order(rel, method = "radix")]
  f <- file.path(pkg_dir, rel)
  if (!all(file.exists(f))) stop("the library lacks: ", paste(rel[!file.exists(f)], collapse = ", "), call. = FALSE)
  if (exists("kn_split_guard_active", mode = "function") && isTRUE(kn_split_guard_active())) kn_assert_dev_path(f)
  lines <- paste0(vapply(f, function(p) digest::digest(file = p, algo = "sha256"), ""), "  ", rel, "\n")
  digest::digest(enc2utf8(paste(lines, collapse = "")), algo = "sha256", serialize = FALSE)
}
# TRUE when the gate file reads PASS for the build: at least two lines; line 1 trimmed is PASS; line 2 trimmed is build_sha256=<B>; and, for the start gate,
# line 3 trimmed is label=<label>. Returns list(ok, why).
kn_l2s4_gate_file <- function(file, build, label = NULL) {
  if (!file.exists(file)) return(list(ok = FALSE, why = "the gate file is missing"))
  x <- readLines(file, warn = FALSE)
  if (length(x) < 2L) return(list(ok = FALSE, why = "the gate file has fewer than two lines"))
  if (!identical(trimws(x[[1L]]), "PASS")) return(list(ok = FALSE, why = "line 1 is not PASS"))
  if (!identical(trimws(x[[2L]]), paste0("build_sha256=", build))) return(list(ok = FALSE, why = "line 2 names another build"))
  if (!is.null(label) && !(length(x) >= 3L && identical(trimws(x[[3L]]), paste0("label=", label)))) return(list(ok = FALSE, why = "line 3 does not name this label"))
  list(ok = TRUE, why = "")
}
# The whole check for one table of one label: label, table name (the file name decides the kind), the build (from the four files, never from the caller), G1, part 1, and part 2 for `fit`.
kn_l2s4_gate_check <- function(study, label, table_name, build_const = KL2S4$build_sha256) {
  no <- function(why) list(ok = FALSE, why = why)
  if (!kn_l2s4_label_ok(label)) return(no("the label is not a stage-4 label (l2d_s4_<date>)"))
  kind <- names(KL2S4$tables)[match(table_name, KL2S4$tables)]
  if (is.na(kind)) return(no(sprintf("the table %s is not one of %s", table_name, paste(KL2S4$tables, collapse = ", "))))
  B <- tryCatch(kn_l2s4_build_sha256(file.path(study, "lib_l2d_form", "karst")), error = function(e) NULL)
  if (is.null(B)) return(no("the build hash of lib_l2d_form cannot be computed"))
  if (!identical(nchar(build_const), 64L) || !identical(B, build_const)) return(no("the build hash is not the constant of G1 (or the constant is not filled in)"))
  g1 <- kn_l2s4_gate_file(file.path(study, KL2S4$gate_s3), B)
  if (!g1$ok) return(no(paste("part 1:", g1$why)))
  if (kind == "fit") { g2 <- kn_l2s4_gate_file(file.path(study, KL2S4$gate_s4), B, label); if (!g2$ok) return(no(paste("part 2:", g2$why))) }
  list(ok = TRUE, why = "", build = B, kind = kind)
}

# ---- 3. Digests and orders (4.2) ---------------------------------------------------------------------------------------------------------------------
kn_l2s4_digest <- function(key) vapply(key, function(k) digest::digest(enc2utf8(paste0("karst_next|", k)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
kn_l2s4_order <- function(keys) order(kn_l2s4_digest(keys), method = "radix")

# ---- 4. Readers (guarded) -------------------------------------------------------------------------------------------------------------------------------
kn_l2s4_read_tsv <- function(f, cols = NULL) {            # tables of this study with no `split` column (stage 3's lists, our own check tables)
  kn_run2_assert_guard()
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  cc <- rep("character", length(hd)); names(cc) <- hd
  if (!is.null(cols)) { miss <- setdiff(cols, hd); if (length(miss)) stop(sprintf("%s lacks: %s", basename(f), paste(miss, collapse = ", ")), call. = FALSE); cc[setdiff(hd, cols)] <- "NULL" }
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA")
}
# Stage 1's data-set tables, development rows, only the allowed columns; the kept rows are the frame (2.1).
kn_l2s4_read_frame <- function(s1_dir) {
  want <- KL2S4$allowed_dataset_cols
  out <- lapply(KL2D$groups, function(g) {
    f <- file.path(s1_dir, g, "l2d_datasets.tsv"); if (!file.exists(f)) return(NULL)
    hd <- l2d_header(f); miss <- setdiff(want, hd)
    if (length(miss)) stop(sprintf("%s lacks: %s", f, paste(miss, collapse = ", ")), call. = FALSE)
    cc <- rep("NULL", length(hd)); names(cc) <- hd
    cc[want] <- ifelse(want %in% KL2D$text_cols, "character", NA_character_)
    l2d_read_dev_tsv(f, cc)
  })
  x <- do.call(rbind, Filter(Negate(is.null), out))
  if (is.null(x) || !nrow(x)) stop("no stage-1 data-set table found under ", s1_dir, call. = FALSE)
  x <- x[x$kept %in% c(TRUE, "TRUE"), c("dataset_id", "base_id", "group", "rate_id"), drop = FALSE]
  x <- as.data.frame(lapply(x, as.character), stringsAsFactors = FALSE)
  x <- x[order(x$dataset_id, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  x
}

# ---- 5. The frame, the planned rows and their classes (2.2, 2.3) ---------------------------------------------------------------------------------------------
kn_l2s4_check_frame <- function(frame) {
  if (anyDuplicated(frame$dataset_id)) kn_l2s4_stop(sprintf("the frame lists %s twice", frame$dataset_id[duplicated(frame$dataset_id)][1L]))
  bad_g <- setdiff(unique(frame$group), KL2S4$groups); if (length(bad_g)) kn_l2s4_stop(sprintf("the frame holds a group that is not one of the five: %s", paste(bad_g, collapse = ", ")))
  bad_r <- setdiff(unique(frame$rate_id), c(KL2S4$rates_main, KL2S4$rate_r1)); if (length(bad_r)) kn_l2s4_stop(sprintf("the frame holds a rate set outside lit1 to lit3 and r1: %s", paste(bad_r, collapse = ", ")))
  invisible(frame)
}
# One row per (data set, arm): lit1 to lit3 in the arms oracle and default, r1 once (arm both). Ids of the U2 fit and of the stored default fit.
kn_l2s4_planned <- function(frame) {
  kn_l2s4_check_frame(frame)
  lit <- frame[frame$rate_id %in% KL2S4$rates_main, , drop = FALSE]; r1 <- frame[frame$rate_id == KL2S4$rate_r1, , drop = FALSE]
  parts <- list(if (nrow(lit)) cbind(lit, arm = "oracle", stringsAsFactors = FALSE), if (nrow(lit)) cbind(lit, arm = "default", stringsAsFactors = FALSE), if (nrow(r1)) cbind(r1, arm = "both", stringsAsFactors = FALSE))
  x <- do.call(rbind, Filter(Negate(is.null), parts))
  x$fit_id <- kn_run2_fit_id(x$dataset_id, "karst", x$arm, "L2d-U2"); x$stored_fit_id <- kn_run2_fit_id(x$dataset_id, "karst", x$arm, "default")
  x <- x[order(x$dataset_id, x$arm, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  x
}
# The (data set, arm) pairs of an identity set: `arms` is "both" or "oracle,default".
kn_l2s4_identity_pairs <- function(id_set) {
  if (is.null(id_set) || !nrow(id_set)) return(data.frame(dataset_id = character(0), arm = character(0), stringsAsFactors = FALSE))
  do.call(rbind, lapply(seq_len(nrow(id_set)), function(i) data.frame(dataset_id = id_set$dataset_id[i], arm = strsplit(id_set$arms[i], ",", fixed = TRUE)[[1L]], stringsAsFactors = FALSE)))
}
# Adds in_pilot, carry, in_identity_set and `table` (first for a carry-over row and for the U2 row of an identity-set pair; fit for the rest).
kn_l2s4_classify <- function(planned, in_pilot_ids, carry_fit_ids, id_pairs) {
  planned$in_pilot <- planned$dataset_id %in% in_pilot_ids
  planned$carry <- planned$fit_id %in% carry_fit_ids
  planned$in_identity_set <- paste(planned$dataset_id, planned$arm) %in% paste(id_pairs$dataset_id, id_pairs$arm)
  planned$table <- ifelse(planned$carry | planned$in_identity_set, "first", "fit")
  planned
}
# 2.3: the counts of the frame. `carry`: the fit ids of the carry-over rows; returns list(table = rows per (group, rate_id, arm), totals = item / value / expected / match).
kn_l2s4_frame_counts <- function(planned, carry_fit_ids, expected = KL2S4$expected) {
  tab <- stats::aggregate(list(n_datasets = planned$dataset_id), planned[, c("group", "rate_id", "arm")], function(z) length(unique(z)))
  tab$n_planned_u2 <- stats::aggregate(list(n = planned$fit_id), planned[, c("group", "rate_id", "arm")], length)$n
  tab <- tab[order(tab$group, tab$rate_id, tab$arm, method = "radix"), , drop = FALSE]; rownames(tab) <- NULL
  ds <- planned[!duplicated(planned$dataset_id), , drop = FALSE]
  cr <- planned[planned$fit_id %in% carry_fit_ids, , drop = FALSE]
  main <- ds[ds$group %in% KL2S4$driver_groups & ds$rate_id %in% KL2S4$rates_main, , drop = FALSE]
  v <- c(kept = nrow(ds), stats::setNames(vapply(KL2S4$groups, function(g) sum(ds$group == g), 0L), paste0("g_", KL2S4$groups)),
         stats::setNames(vapply(c(KL2S4$rates_main, "r1"), function(r) sum(ds$rate_id == r), 0L), paste0("r_", c(KL2S4$rates_main, "r1"))),
         planned_u2 = nrow(planned), carry = nrow(cr), carry_oracle = sum(cr$arm == "oracle"), carry_default = sum(cr$arm == "default"), in_pilot = sum(ds$in_pilot),
         main_datasets = nrow(main), main_bases = length(unique(main$base_id)),
         bg_lit_datasets = sum(ds$group %in% KL2S4$bg_groups & ds$rate_id %in% KL2S4$rates_main),
         pool3_r1 = sum(ds$group %in% KL2S4$driver_groups & ds$rate_id == "r1"), bg_r1 = sum(ds$group %in% KL2S4$bg_groups & ds$rate_id == "r1"))
  ex <- expected[names(v)]
  totals <- data.frame(item = names(v), value = as.integer(v), expected = as.integer(ex), match = !is.na(ex) & as.integer(v) == as.integer(ex), stringsAsFactors = FALSE)
  list(table = tab, totals = totals)
}

# ---- 6. The identity set (4.2) ---------------------------------------------------------------------------------------------------------------------------------
# One row per data set (`arms`: both, or oracle,default), so 30 rows give the 40 identity fits (kn_l2s4_identity_pairs). `frame`: dataset_id, base_id, group, rate_id (kept). `stored`: dataset_id, arm, convergence of the stored default fit of every planned (data set, arm).
# `in_pilot_ids`: data sets of any stratum of stage 3's lists. `generator`: named character by data set id (from the baseline table).
# A data set qualifies when it is kept, not in the pilot, and the stored default fit of every arm it is drawn for has convergence 0.
kn_l2s4_identity_set <- function(frame, stored, in_pilot_ids, generator) {
  conv0 <- function(ds, arms) {
    s <- stored[stored$dataset_id == ds & stored$arm %in% arms, , drop = FALSE]
    nrow(s) == length(arms) && all(suppressWarnings(as.integer(s$convergence)) %in% 0L)
  }
  free <- frame[!(frame$dataset_id %in% in_pilot_ids), , drop = FALSE]
  rows <- list(); cells <- list()
  # r1: the first 4 qualifying data sets of each group, arm both
  for (g in KL2S4$groups) {
    cand <- free[free$group == g & free$rate_id == "r1", , drop = FALSE]
    key <- sprintf("l2d|s4|identity|r1|%s|%s", g, cand$dataset_id); o <- kn_l2s4_order(key)
    cand <- cand[o, , drop = FALSE]; key <- key[o]
    q <- vapply(cand$dataset_id, conv0, NA, arms = "both")
    take <- utils::head(which(q), KL2S4$id_r1_per_group)
    cells[[length(cells) + 1L]] <- data.frame(part = "r1", group = g, rate_id = "r1", n_candidates = nrow(cand), n_qualifying = sum(q), n_skipped_convergence = sum(!q), n_taken = length(take), stringsAsFactors = FALSE)
    for (j in seq_along(take)) rows[[length(rows) + 1L]] <- data.frame(part = "r1", group = g, rate_id = "r1", dataset_id = cand$dataset_id[take[j]], base_id = cand$base_id[take[j]],
                                                                       arms = "both", rank = j, order_key = key[take[j]], stringsAsFactors = FALSE)
  }
  # the backgrounds at lit1 to lit3: 5 data sets each, rates visited in a cycle, one data set per visit, each in both arms
  for (g in KL2S4$bg_groups) {
    queue <- lapply(KL2S4$rates_main, function(r) {
      cand <- free[free$group == g & free$rate_id == r, , drop = FALSE]
      key <- sprintf("l2d|s4|identity|bg|%s|%s|%s", g, r, cand$dataset_id); o <- kn_l2s4_order(key)
      list(cand = cand[o, , drop = FALSE], key = key[o])
    }); names(queue) <- KL2S4$rates_main
    n_skip <- stats::setNames(integer(3L), KL2S4$rates_main); n_take <- n_skip; n_q <- n_skip
    for (r in KL2S4$rates_main) n_q[[r]] <- sum(vapply(queue[[r]]$cand$dataset_id, conv0, NA, arms = c("oracle", "default")))
    rank <- 0L
    for (r in KL2S4$id_bg_visits[[g]]) {
      q <- queue[[r]]; i <- 1L
      while (i <= nrow(q$cand) && !conv0(q$cand$dataset_id[i], c("oracle", "default"))) { n_skip[[r]] <- n_skip[[r]] + 1L; i <- i + 1L }
      if (i <= nrow(q$cand)) {
        rank <- rank + 1L; n_take[[r]] <- n_take[[r]] + 1L
        rows[[length(rows) + 1L]] <- data.frame(part = "bg", group = g, rate_id = r, dataset_id = q$cand$dataset_id[i], base_id = q$cand$base_id[i], arms = "oracle,default", rank = rank, order_key = q$key[i], stringsAsFactors = FALSE)
        i <- i + 1L
      }
      q$cand <- q$cand[seq_len(nrow(q$cand)) >= i, , drop = FALSE]; q$key <- q$key[seq_len(length(q$key)) >= i]; queue[[r]] <- q
    }
    for (r in KL2S4$rates_main) cells[[length(cells) + 1L]] <- data.frame(part = "bg", group = g, rate_id = r, n_candidates = sum(free$group == g & free$rate_id == r), n_qualifying = n_q[[r]],
                                                                          n_skipped_convergence = n_skip[[r]], n_taken = n_take[[r]], stringsAsFactors = FALSE)
  }
  set <- if (length(rows)) do.call(rbind, rows) else data.frame(part = character(0), group = character(0), rate_id = character(0), dataset_id = character(0), base_id = character(0), arms = character(0), rank = integer(0), order_key = character(0), stringsAsFactors = FALSE)
  set$generator <- unname(generator[set$dataset_id]); set$digest16 <- substr(kn_l2s4_digest(set$order_key), 1L, 16L)
  set <- set[, c("part", "group", "rate_id", "dataset_id", "base_id", "generator", "arms", "rank", "order_key", "digest16")]
  list(set = set, cells = do.call(rbind, cells))
}

# ---- 7. The task tables (2.2) ---------------------------------------------------------------------------------------------------------------------------------
# Rows for one (arm, variant) on the data sets `ids`: the runner's own kn_run2_rows() on the stage-2 baseline rows (method karst, variant default, two time points), the seed key of the stored
# default fit written over the key the runner gives (route 1 of the plug-in note 3.4), as kn_l2d_task_rows of stage 3 does.
kn_l2s4_task_rows <- function(base, ids, arm, variant, purpose) {
  b <- base[base$method == "karst" & base$variant == "default" & base$dataset_id %in% ids & base$n_tp == 2L, , drop = FALSE]
  b <- b[kn_run2_in_arm(b$arm, arm), , drop = FALSE]; b <- b[!duplicated(b$dataset_id), , drop = FALSE]
  if (!nrow(b)) return(NULL)
  r <- kn_run2_rows(b, "fit", purpose, "karst", arm, variant)
  r$seed_key <- sprintf("fit|%s|karst|default", r$dataset_id)
  r
}
# `base`: development rows of the baseline table; `planned`: kn_l2s4_classify() result; `id_pairs`: kn_l2s4_identity_pairs(); `stored`: the stored table (fit ids with status);
# `expected`: the row counts (NULL: not asserted). Returns list(identity, first, fit) of finished tables. Every assertion of 2.2 is a stop S-4a.
kn_l2s4_task_tables <- function(base, planned, id_pairs, stored = NULL, expected = KL2S4$expected_rows) {
  ids_all <- unique(planned$dataset_id)
  u2 <- list(kn_l2s4_task_rows(base, ids_all, "default", "L2d-U2", "tmp"), kn_l2s4_task_rows(base, unique(planned$dataset_id[planned$rate_id %in% KL2S4$rates_main]), "oracle", "L2d-U2", "tmp"))
  u2 <- do.call(rbind, Filter(Negate(is.null), u2))
  if (is.null(u2) || !setequal(u2$row_id, planned$fit_id) || anyDuplicated(u2$row_id)) kn_l2s4_stop(sprintf("the baseline table gives %d U2 rows, the frame plans %d, and they are not the same rows", if (is.null(u2)) 0L else nrow(u2), nrow(planned)))
  tbl <- planned$table[match(u2$row_id, planned$fit_id)]
  first <- u2[tbl == "first", , drop = FALSE]; fit <- u2[tbl == "fit", , drop = FALSE]
  first$purpose <- KL2S4$purposes[["first"]]; fit$purpose <- KL2S4$purposes[["fit"]]
  ids_r1 <- unique(id_pairs$dataset_id[id_pairs$arm == "both"]); ids_bg <- unique(id_pairs$dataset_id[id_pairs$arm != "both"])
  ident <- do.call(rbind, Filter(Negate(is.null), list(
    if (length(ids_r1)) kn_l2s4_task_rows(base, ids_r1, "default", "L2d-U0", KL2S4$purposes[["identity"]]),
    if (length(ids_bg)) kn_l2s4_task_rows(base, ids_bg, "default", "L2d-U0", KL2S4$purposes[["identity"]]),
    if (length(ids_bg)) kn_l2s4_task_rows(base, ids_bg, "oracle", "L2d-U0", KL2S4$purposes[["identity"]]))))
  if (!is.null(ident)) ident <- ident[paste(ident$dataset_id, ident$arm) %in% paste(id_pairs$dataset_id, id_pairs$arm), , drop = FALSE]
  n_id <- if (is.null(ident)) 0L else nrow(ident)
  # the assertions of 2.2
  chk <- function(cond, msg) if (!isTRUE(cond)) kn_l2s4_stop(msg)
  chk(n_id == nrow(id_pairs), sprintf("the identity table has %d rows for %d identity pairs", n_id, nrow(id_pairs)))
  all_ids <- c(if (n_id) ident$row_id, first$row_id, fit$row_id)
  chk(!anyDuplicated(all_ids), "a fit id is in two tables")
  chk(all(first$purpose == KL2S4$purposes[["first"]]) && all(fit$purpose == KL2S4$purposes[["fit"]]) && (n_id == 0L || all(ident$purpose == KL2S4$purposes[["identity"]])), "a row has another purpose than its table's")
  chk(setequal(c(first$row_id, fit$row_id), planned$fit_id) && nrow(first) + nrow(fit) == nrow(planned), "the first and the fit table together are not the planned U2 rows, each once")
  chk(all(c(first$seed_key, fit$seed_key, if (n_id) ident$seed_key) == sprintf("fit|%s|karst|default", c(first$dataset_id, fit$dataset_id, if (n_id) ident$dataset_id))), "a seed key is not fit|<dataset_id>|karst|default")
  chk(all(first$variant == "L2d-U2") && all(fit$variant == "L2d-U2") && (n_id == 0L || all(ident$variant == "L2d-U0")), "a row has a variant that is not its table's")
  chk(all(ifelse(first$arm == "default" | first$arm == "both", first$beta_fit == KL2S4$beta_default, first$beta_fit == first$beta_own)) &&
        all(ifelse(fit$arm == "default" | fit$arm == "both", fit$beta_fit == KL2S4$beta_default, fit$beta_fit == fit$beta_own)), "a beta_fit is neither 5e-5 (default, both) nor the population's own rate (oracle)")
  if (!is.null(stored)) {
    st <- stored$status[match(planned$stored_fit_id, stored$stored_fit_id)]
    chk(!anyNA(st) && all(st == "ok"), sprintf("%d planned row(s) have no stored default record with a completed run record of status ok", sum(is.na(st) | st != "ok")))
  }
  if (!is.null(expected)) {
    got <- c(identity = n_id, first = nrow(first), fit = nrow(fit), planned = nrow(planned))
    for (k in names(expected)) chk(is.na(expected[[k]]) || identical(as.integer(got[[k]]), as.integer(expected[[k]])), sprintf("the %s table has %d rows, the plan has %d", k, got[[k]], expected[[k]]))
  }
  list(identity = if (n_id) kn_run2_finish(list(ident)) else NULL, first = kn_run2_finish(list(first)), fit = if (nrow(fit)) kn_run2_finish(list(fit)) else NULL)
}

# The manifest the submit script reads: one `output` row per task table (file tables/<name>), `input` rows, the build hash and the sha256 of stage 3's gate file.
kn_l2s4_manifest <- function(outputs, inputs, build_sha, gate_sha) {
  rows <- list()
  for (f in outputs) rows[[length(rows) + 1L]] <- data.frame(role = "output", file = file.path("tables", basename(f)), sha256 = kn_run2_sha256(f), stringsAsFactors = FALSE)
  for (f in inputs) rows[[length(rows) + 1L]] <- data.frame(role = "input", file = f, sha256 = kn_run2_sha256(f), stringsAsFactors = FALSE)
  rows[[length(rows) + 1L]] <- data.frame(role = "build", file = "lib_l2d_form/karst", sha256 = build_sha, stringsAsFactors = FALSE)
  rows[[length(rows) + 1L]] <- data.frame(role = "gate", file = KL2S4$gate_s3, sha256 = gate_sha, stringsAsFactors = FALSE)
  do.call(rbind, rows)
}

# ---- 8. The jobs (run as a script) --------------------------------------------------------------------------------------------------------------------------------
kn_l2s4_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d = opt("--l2d-root"), s1 = opt("--s1-dir"), s3 = opt("--s3-dir"), baseline = opt("--baseline"), out = opt("--out"), stored = opt("--stored"))
}
kn_l2s4_say <- function(...) cat(sprintf(...), "\n", sep = "")
kn_l2s4_write_tsv <- function(x, f) { kn_run2_write_tsv(x, f); invisible(f) }
kn_l2s4_s3_inputs <- function(s3_dir) {
  sel <- kn_l2s4_read_tsv(file.path(s3_dir, "l2d_s3_select.tsv"), c("stratum", "dataset_id"))
  fits <- kn_l2s4_read_tsv(file.path(s3_dir, "l2d_s3_fits.tsv"), c("fit_id", "dataset_id", "arm", "variant"))
  list(in_pilot = unique(sel$dataset_id), carry = fits$fit_id[fits$variant == "L2d-U2"])
}

kn_l2s4_main <- function(argv) {
  kn_l2s4_refuse_args(argv); kn_l2s4_refuse_supersede()
  A <- kn_l2s4_args(argv)
  if (is.na(A$mode) || !(A$mode %in% c("frame", "identity_set", "tasks"))) stop("usage: kn_l2d_s4_tasks.R frame|identity_set|tasks ...", call. = FALSE)
  if (is.null(A$l2d) || is.null(A$s1)) stop("--l2d-root and --s1-dir are required", call. = FALSE)
  label <- kn_l2s4_label_of_root(A$l2d)
  out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  kn_run2_assert_guard()
  frame <- kn_l2s4_read_frame(A$s1)
  kn_l2s4_say("L2d stage 4 %s (%s), label %s: %d kept data sets in the frame", A$mode, KL2S4$version, label, nrow(frame))
  if (A$mode == "frame") {
    if (is.null(A$s3)) stop("--s3-dir is required", call. = FALSE)
    s3 <- kn_l2s4_s3_inputs(A$s3)
    planned <- kn_l2s4_classify(kn_l2s4_planned(frame), s3$in_pilot, s3$carry, kn_l2s4_identity_pairs(NULL))
    fc <- kn_l2s4_frame_counts(planned, s3$carry)
    kn_l2s4_write_tsv(fc$table, file.path(out, "l2d_s4_frame_counts.tsv")); kn_l2s4_write_tsv(fc$totals, file.path(out, "l2d_s4_frame_totals.tsv"))
    print(fc$totals)
    if (!all(fc$totals$match)) { kn_l2s4_say("STOP S-4a: %d total(s) differ from the amendment's: %s", sum(!fc$totals$match), paste(fc$totals$item[!fc$totals$match], collapse = ", ")); return(invisible(1L)) }
    return(invisible(0L))
  }
  if (is.null(A$baseline)) stop("--baseline is required", call. = FALSE)
  base <- kn_split_guard_start(A$baseline)
  stored_f <- if (is.null(A$stored)) file.path(out, "l2d_s4_stored.tsv") else A$stored
  generator <- stats::setNames(as.character(base$generator[!duplicated(base$dataset_id)]), base$dataset_id[!duplicated(base$dataset_id)])
  if (A$mode == "identity_set") {
    if (is.null(A$s3)) stop("--s3-dir is required", call. = FALSE)
    s3 <- kn_l2s4_s3_inputs(A$s3)
    st <- kn_l2s4_read_tsv(stored_f, c("dataset_id", "arm", "convergence"))
    res <- kn_l2s4_identity_set(frame, st, s3$in_pilot, generator)
    kn_l2s4_write_tsv(res$set, file.path(out, "l2d_s4_identity_set.tsv")); kn_l2s4_write_tsv(res$cells, file.path(out, "l2d_s4_identity_cells.tsv"))
    print(res$cells)
    n_pairs <- nrow(kn_l2s4_identity_pairs(res$set))             # the 40 rows of the amendment are (data set, arm) pairs: 20 at r1 (arm both) and 10 background data sets in two arms
    kn_l2s4_say("identity set: %d data sets, %d identity fits (%d expected)", nrow(res$set), n_pairs, KL2S4$id_rows_expected)
    if (n_pairs != KL2S4$id_rows_expected) { kn_l2s4_say("STOP S-4a: fewer than 40 identity rows can be drawn: the set is what exists (4.2)"); return(invisible(1L)) }
    return(invisible(0L))
  }
  # tasks
  if (is.null(A$s3)) stop("--s3-dir is required", call. = FALSE)
  study <- Sys.getenv("KN_STUDY")
  g <- kn_l2s4_gate_check(study, label, KL2S4$tables[["first"]])        # part 1 of the gate: the tables are made for the stage-3 build only
  if (!g$ok) kn_l2s4_stop(sprintf("the gate does not hold, no task table is written: %s", g$why))
  s3 <- kn_l2s4_s3_inputs(A$s3)
  id_set <- kn_l2s4_read_tsv(file.path(out, "l2d_s4_identity_set.tsv"), c("dataset_id", "arms"))
  planned <- kn_l2s4_classify(kn_l2s4_planned(frame), s3$in_pilot, s3$carry, kn_l2s4_identity_pairs(id_set))
  fc <- kn_l2s4_frame_counts(planned, s3$carry)
  if (!all(fc$totals$match)) kn_l2s4_stop(sprintf("the frame differs from the amendment's counts: %s", paste(fc$totals$item[!fc$totals$match], collapse = ", ")))
  st <- kn_l2s4_read_tsv(stored_f, c("stored_fit_id", "status"))
  tabs <- kn_l2s4_task_tables(base, planned, kn_l2s4_identity_pairs(id_set), st)
  outs <- character(0)
  for (nm in c("identity", "first", "fit")) {
    if (is.null(tabs[[nm]])) next
    f <- file.path(out, KL2S4$tables[[nm]]); kn_run2_write_tsv(tabs[[nm]], f); outs <- c(outs, f)
    kn_l2s4_say("task table %s: %d rows (%s)", basename(f), nrow(tabs[[nm]]), paste(names(table(tabs[[nm]]$arm)), as.vector(table(tabs[[nm]]$arm)), sep = ":", collapse = " "))
  }
  ins <- c(A$baseline, file.path(A$s3, c("l2d_s3_select.tsv", "l2d_s3_fits.tsv")), file.path(out, "l2d_s4_identity_set.tsv"))
  man <- kn_l2s4_manifest(outs, ins, g$build, kn_run2_sha256(file.path(study, KL2S4$gate_s3)))
  kn_run2_write_tsv(man, file.path(out, "run2_tables_manifest.tsv"))
  kn_l2s4_say("manifest written with %d row(s); counts reached: identity %d, first %d, fit %d", nrow(man), nrow(tabs$identity), nrow(tabs$first), nrow(tabs$fit))
  invisible(0L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s4_tasks.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    if (!length(argv) || !(argv[[1L]] %in% c("frame", "identity_set", "tasks"))) stop("usage: kn_l2d_s4_tasks.R frame|identity_set|tasks ...", call. = FALSE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2s4_main(argv))
  }
})
