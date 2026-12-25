# Ver3 (fix round L2D_3.3_fix2; design/D2d_PLUGIN_r3.md, sha256 6b0fd873e6917cf07480df8a9e3ad8e39b9c36919a282ff369ba898a8de68e01, 5.3, "(r3, Tao at S-3)"): the size of the `avg` extension no longer comes
# from the sizing's rule file. `lists` needs --n-per-base N (n = 16 in force, Tao at S-3, 2026-12-18) and writes N and its source (--n-source TEXT) into l2d_s3_select_counts.tsv; it does not read
# l2d_s3_size_rule.tsv. Nothing else differs from R/kn_l2d_pilot_select.R (the Ver2 set's file, unchanged).
# kn_l2d_pilot_select_Ver3.R -- the data sets of the pilot of stage 3 of line L2d: the seeded selection and the task tables
# (design/D2d_PLUGIN_r2.md, sha256 6f988ffe8bfd6174328e1e2b18452fab30978295c692141301b667d69a6966b5, section 5; PLAN_L2d_AMENDMENT_1_r2 section 3.2).
#
#   Rscript R/kn_l2d_pilot_select_Ver3.R lists --s1-dir DIR --run2-root DIR --out DIR --n-per-base N [--n-source TEXT] [--expect-bases 23]
#   Rscript R/kn_l2d_pilot_select_Ver3.R tasks --baseline TABLE --out DIR [--label NAME]
#     lists   Reads stage 1's tables (<s1-dir>/<group>/l2d_datasets.tsv and l2d_units.tsv.gz), development half only, through the guard, and the field
#             `convergence` of the stored default records of the core data sets. Writes l2d_s3_select.tsv, l2d_s3_select_counts.tsv and
#             l2d_s3_chk_convergence.tsv to --out. N: data sets per base of the `avg` (core and extension; 16 in force), required; its source TEXT is written with it.
#     tasks   Makes the three task tables of the runner (purposes L2d-s3-check, L2d-s3-modes, L2d-s3-pilot) from the lists and the stage-2
#             baseline fit task table, with the seed key of the stored default fit in every row (note 3.4, route 1), and their manifest.
#
# What the selection may read (note 5.1): stage 1's `kept`, `dataset_id`, `base_id`, `group`, `rate_id`, and of a unit the primary class `class_p`,
# `inf_side` and `marked_side`. It reads no column that holds an error of a fit or a fitted value. One read of a fit outcome, for the check set
# only (ruling (a)): the field `convergence` of the stored default records of the core data sets. No random number is used: every order is the
# sha256 of "karst_next|<key>", ascending, in the C locale.
# Setup order of rule 1 (PLAN_Ver5 5): kn_guard first, packages and sources, kn_split_guard_start() last.

KSEL <- list(
  version = "L2d pilot selection Ver1 (design/D2d_PLUGIN_r2.md 6f988ffe)",
  rates = c("lit1", "lit2", "lit3"), driver_groups = c("iso", "chr", "ctx"), bg_groups = c("bg-G", "bg-MG"),
  n_bases_expected = 23L, core_per_base = 4L, core_fifth_bases = 8L, ext_cap = 16L, evt_cap = 100L, bkg_per_group = 20L, check_per_group = 5L,
  check_start = c(iso = "lit1", chr = "lit2", ctx = "lit3"),
  # the columns the selection may read (note 5.1); `split` is read to cut the development rows
  allowed_dataset_cols = c("dataset_id", "split", "base_id", "group", "rate_id", "kept"),
  allowed_unit_cols = c("dataset_id", "split", "base_id", "group", "rate_id", "arm", "major", "chrom", "class_p", "inf_side", "marked_side"),
  forbidden_re = "^(p_|lev_|err_|low_|high_|I_|U_|kappa|sd_|g_|x$|levA|levB|off_|t_|self_|n_lev)"
)

# ---- orders (note 5.2) -------------------------------------------------------------------------------------------------------------------
# The sha256 of "karst_next|<key>" as 64 hex digits (the seed formula's own digest); the order of items is the order of these strings.
kn_l2d_digest <- function(key) vapply(key, function(k) digest::digest(enc2utf8(paste0("karst_next|", k)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
kn_l2d_order_by_key <- function(keys) order(kn_l2d_digest(keys), method = "radix")
# A "round over bases": the first item of each base in base order, then the second of each, and so on.
# `base_order`: bases in order; `items`: list named by base of the items of a base in order. Returns the items as a data.frame(base, item, rank).
kn_l2d_round_over_bases <- function(base_order, items) {
  out <- list(); r <- 1L
  repeat {
    got <- FALSE
    for (b in base_order) {
      it <- items[[b]]
      if (length(it) >= r) { out[[length(out) + 1L]] <- data.frame(base = b, item = it[[r]], rank = r, stringsAsFactors = FALSE); got <- TRUE }
    }
    if (!got) break
    r <- r + 1L
  }
  if (length(out)) do.call(rbind, out) else data.frame(base = character(0), item = character(0), rank = integer(0), stringsAsFactors = FALSE)
}
# The data sets of a base in the order of the key built by `key_fn(base, dataset)`.
kn_l2d_ordered_sets <- function(frame, key_fn) {
  split_ds <- split(frame$dataset_id, frame$base_id)
  lapply(split_ds, function(ds) { b <- frame$base_id[match(ds[[1L]], frame$dataset_id)]; ds[kn_l2d_order_by_key(vapply(ds, function(d) key_fn(b, d), ""))] })
}

# ---- the frame and the strata (5.3, 5.4) --------------------------------------------------------------------------------------------------
# `frame`: data.frame(dataset_id, base_id, group, rate_id) of the kept data sets at lit1 to lit3.
# avg: the core (4 per base, then a fifth for the first 8 bases in the order of bases that have one) and the extension (ranks 5..n, n at most 16).
kn_l2d_sel_avg <- function(frame, n_per_base = 4L, expect_bases = KSEL$n_bases_expected) {
  f <- frame[frame$group %in% KSEL$driver_groups, , drop = FALSE]
  bases <- sort(unique(f$base_id), method = "radix")
  if (!is.na(expect_bases) && length(bases) != expect_bases) {
    stop(sprintf("the frame of iso, chr and ctx at lit1 to lit3 has %d base landscapes, not %d (open question O6 of the note): the main session decides which list is meant", length(bases), expect_bases), call. = FALSE)
  }
  ord <- kn_l2d_ordered_sets(f, function(b, d) sprintf("l2d|s3|select|avg|%s|%s", b, d))
  base_order5 <- bases[kn_l2d_order_by_key(sprintf("l2d|s3|select|avg5|%s", bases))]
  base_rank <- stats::setNames(match(bases, base_order5), bases)
  has5 <- base_order5[vapply(base_order5, function(b) length(ord[[b]]) >= 5L, NA)]
  fifth_bases <- utils::head(has5, KSEL$core_fifth_bases)
  core <- do.call(rbind, lapply(bases, function(b) {
    ds <- ord[[b]]; take <- utils::head(ds, KSEL$core_per_base)
    data.frame(dataset_id = take, base_id = b, rank = seq_along(take), stringsAsFactors = FALSE)
  }))
  fifth <- do.call(rbind, lapply(fifth_bases, function(b) data.frame(dataset_id = ord[[b]][[5L]], base_id = b, rank = 5L, stringsAsFactors = FALSE)))
  core <- rbind(core, fifth)
  n_ext <- min(as.integer(n_per_base), KSEL$ext_cap)
  ext <- if (n_ext > KSEL$core_per_base) {
    do.call(rbind, lapply(bases, function(b) {
      ds <- ord[[b]]; if (length(ds) < 5L) return(NULL)
      r <- seq(5L, min(n_ext, length(ds)))
      x <- data.frame(dataset_id = ds[r], base_id = b, rank = r, stringsAsFactors = FALSE)
      x[!(x$dataset_id %in% core$dataset_id), , drop = FALSE]
    }))
  } else NULL
  if (!is.null(ext)) rownames(ext) <- NULL
  short <- vapply(bases, function(b) max(0L, KSEL$core_per_base - length(ord[[b]])), 0L)
  list(core = core, ext = ext, bases = bases, base_rank = base_rank, shortfall = sum(short), n_ext = n_ext)
}

# evt: data sets with at least one one-sided unit whose informed side is an event neighbour (marked_side informed or both). `units`: oracle-arm rows
# of the frame's data sets with dataset_id, class_p, marked_side. Returns list(selected, qualifying (all, in order of the key), counts).
kn_l2d_sel_evt <- function(frame, units) {
  u <- units[units$class_p %in% c("gain_only", "loss_only") & units$marked_side %in% c("informed", "both"), , drop = FALSE]
  u <- u[u$dataset_id %in% frame$dataset_id, , drop = FALSE]
  ds <- sort(unique(u$dataset_id), method = "radix")
  f <- frame[match(ds, frame$dataset_id), , drop = FALSE]
  counts <- data.frame(what = c("data_sets_informed_or_both", "units_informed_or_both", "data_sets_informed_only", "units_informed_only", "units_both"),
                       n = c(length(ds), nrow(u), length(unique(u$dataset_id[u$marked_side == "informed"])), sum(u$marked_side == "informed"), sum(u$marked_side == "both")),
                       stringsAsFactors = FALSE)
  if (!nrow(f)) return(list(selected = f[0, c("dataset_id", "base_id")], qualifying = f, counts = counts))
  bases <- sort(unique(f$base_id), method = "radix")
  base_order <- bases[kn_l2d_order_by_key(sprintf("l2d|s3|select|evt|base|%s", bases))]
  ord <- kn_l2d_ordered_sets(f, function(b, d) sprintf("l2d|s3|select|evt|%s|%s", b, d))
  rr <- kn_l2d_round_over_bases(base_order, ord)
  sel <- utils::head(rr, KSEL$evt_cap)
  list(selected = data.frame(dataset_id = sel$item, base_id = sel$base, rank = sel$rank, base_rank = match(sel$base, base_order), stringsAsFactors = FALSE), qualifying = f, counts = counts)
}

# bkg: 20 data sets of bg-G and 20 of bg-MG, each by a round over bases.
kn_l2d_sel_bkg <- function(frame) {
  do.call(rbind, lapply(KSEL$bg_groups, function(lab) {
    f <- frame[frame$group == lab, , drop = FALSE]
    if (!nrow(f)) return(NULL)
    bases <- sort(unique(f$base_id), method = "radix")
    base_order <- bases[kn_l2d_order_by_key(sprintf("l2d|s3|select|bkg|%s|base|%s", lab, bases))]
    ord <- kn_l2d_ordered_sets(f, function(b, d) sprintf("l2d|s3|select|bkg|%s|%s|%s", lab, b, d))
    rr <- utils::head(kn_l2d_round_over_bases(base_order, ord), KSEL$bkg_per_group)
    data.frame(dataset_id = rr$item, base_id = rr$base, rank = rr$rank, base_rank = match(rr$base, base_order), label = lab, stringsAsFactors = FALSE)
  }))
}

# The check set (5.5): 15 data sets of the core, 5 per group; within a group the rates are visited in a cycle from the group's starting rate and each visit
# takes the next qualifying data set of that (group, rate) in the order of key l2d|s3|select|check|<group>|<rate>|<dataset>. `core`: data.frame(dataset_id,
# group, rate_id); `qualifies`: named logical by data set (convergence 0 in both arms of the stored default fits). A cell with nothing left is skipped.
kn_l2d_sel_check <- function(core, qualifies) {
  picked <- list(); skipped <- list()
  for (g in KSEL$driver_groups) {
    start <- match(KSEL$check_start[[g]], KSEL$rates)
    visits <- KSEL$rates[(start - 1L + seq_len(KSEL$check_per_group) - 1L) %% length(KSEL$rates) + 1L]
    queue <- lapply(KSEL$rates, function(r) {
      d <- core[core$group == g & core$rate_id == r, , drop = FALSE]
      d$dataset_id[kn_l2d_order_by_key(sprintf("l2d|s3|select|check|%s|%s|%s", g, r, d$dataset_id))]
    }); names(queue) <- KSEL$rates
    for (r in visits) {
      q <- queue[[r]]
      while (length(q) && !isTRUE(qualifies[[q[[1L]]]])) { skipped[[length(skipped) + 1L]] <- data.frame(dataset_id = q[[1L]], group = g, rate_id = r, stringsAsFactors = FALSE); q <- q[-1L] }
      if (length(q)) { picked[[length(picked) + 1L]] <- data.frame(dataset_id = q[[1L]], group = g, rate_id = r, stringsAsFactors = FALSE); q <- q[-1L] }
      queue[[r]] <- q
    }
  }
  list(picked = if (length(picked)) do.call(rbind, picked) else NULL, skipped = if (length(skipped)) do.call(rbind, skipped) else NULL)
}

# Stops when a column the selection may not read is asked for (note 5.1).
kn_l2d_sel_assert_columns <- function(cols, allowed) {
  bad <- cols[grepl(KSEL$forbidden_re, cols) | !(cols %in% allowed)]
  if (length(bad)) stop("the selection may not read the column(s): ", paste(bad, collapse = ", "), call. = FALSE)
  invisible(cols)
}

# The n the selection was given and its source, as rows of l2d_s3_select_counts.tsv (note 5.3, r3): `n` = the n; the source is in `what`.
kn_l2d_sel_n_rows <- function(n, source) data.frame(what = c("n_per_base_given", paste0("n_per_base_source: ", source)), stratum = "avg", group = "all", rate_id = "all", n = as.integer(n), stringsAsFactors = FALSE)

# ---- the lists as one table (9.4) ----------------------------------------------------------------------------------------------------
kn_l2d_sel_table <- function(frame, avg, evt, bkg, check) {
  one <- function(stratum, ds, base_rank = NULL, rank = NULL, arms, key_fn) {
    if (is.null(ds) || !nrow(ds)) return(NULL)
    f <- frame[match(ds$dataset_id, frame$dataset_id), , drop = FALSE]
    keys <- key_fn(ds)
    data.frame(stratum = stratum, dataset_id = ds$dataset_id, base_id = f$base_id, group = f$group, rate_id = f$rate_id,
               rank = if (is.null(rank)) seq_len(nrow(ds)) else rank,
               base_rank = if (is.null(base_rank)) NA_integer_ else base_rank, order_key = keys, digest16 = substr(kn_l2d_digest(keys), 1L, 16L), arms = arms, stringsAsFactors = FALSE)
  }
  avg_key <- function(ds) sprintf("l2d|s3|select|avg|%s|%s", ds$base_id, ds$dataset_id)
  both <- "oracle,default"
  rbind(one("avg_core", avg$core, avg$base_rank[avg$core$base_id], avg$core$rank, both, avg_key),
        one("avg_ext", avg$ext, avg$base_rank[avg$ext$base_id], avg$ext$rank, "oracle", avg_key),
        one("evt", evt$selected, evt$selected$base_rank, evt$selected$rank, "oracle", function(ds) sprintf("l2d|s3|select|evt|%s|%s", ds$base_id, ds$dataset_id)),
        one("bkg", bkg, bkg$base_rank, bkg$rank, "oracle", function(ds) sprintf("l2d|s3|select|bkg|%s|%s|%s", bkg$label[match(ds$dataset_id, bkg$dataset_id)], ds$base_id, ds$dataset_id)),
        one("check", check$picked, NULL, NULL, both, function(ds) sprintf("l2d|s3|select|check|%s|%s|%s", ds$group, ds$rate_id, ds$dataset_id)))
}

# ---- the task tables (note 3.2, 3.4) ---------------------------------------------------------------------------------------------------------
# `base`: development rows of the stage-2 baseline fit task table (method karst, variant default). Rows for L2d variants are made with the runner's own
# kn_run2_rows(); the seed key of every row is replaced by key0 = fit|<data set>|karst|default (route 1), before kn_run2_finish().
kn_l2d_task_rows <- function(base, dataset_ids, arm, variant, purpose) {
  b <- base[base$method == "karst" & base$variant == "default" & base$dataset_id %in% dataset_ids & base$n_tp == 2L, , drop = FALSE]
  b <- b[kn_run2_in_arm(b$arm, arm), , drop = FALSE]
  b <- b[!duplicated(b$dataset_id), , drop = FALSE]
  if (!nrow(b)) return(NULL)
  r <- kn_run2_rows(b, "fit", purpose, "karst", arm, variant)
  r$seed_key <- sprintf("fit|%s|karst|default", r$dataset_id)
  r
}
kn_l2d_task_tables <- function(base, sel) {
  take <- function(strata) unique(sel$dataset_id[sel$stratum %in% strata])
  chk <- unique(sel$dataset_id[sel$stratum == "check"])
  rows_check <- list()
  for (v in c("L2d-U0", "L2d-U1", "L2d-U2")) for (a in c("oracle", "default")) rows_check[[length(rows_check) + 1L]] <- kn_l2d_task_rows(base, chk, a, v, "L2d-s3-check")
  rows_check <- Filter(Negate(is.null), rows_check)
  rows_modes <- list()
  for (f in KL2DC_FORMS) for (k in 1:4) rows_modes[[length(rows_modes) + 1L]] <- kn_l2d_task_rows(base, chk, "oracle", sprintf("L2d-%s-m%d", f, k), "L2d-s3-modes")
  rows_modes <- Filter(Negate(is.null), rows_modes)
  # the pilot: every form on every selected (data set, arm), without the 60 fits of the first array
  pil <- list()
  arms_of <- function(a) strsplit(a, ",", fixed = TRUE)[[1L]]
  for (st in c("avg_core", "avg_ext", "evt", "bkg")) {
    s <- sel[sel$stratum == st, , drop = FALSE]
    for (a in unique(unlist(lapply(s$arms, arms_of)))) for (v in c("L2d-U1", "L2d-U2")) {
      ids <- s$dataset_id[vapply(s$arms, function(x) a %in% arms_of(x), NA)]
      ids <- setdiff(ids, character(0))
      pil[[length(pil) + 1L]] <- kn_l2d_task_rows(base, ids, a, v, "L2d-s3-pilot")
    }
  }
  pil <- Filter(Negate(is.null), pil)
  pilot <- if (length(pil)) do.call(rbind, pil) else NULL
  if (!is.null(pilot)) {
    pilot <- pilot[!duplicated(pilot$row_id), , drop = FALSE]
    first <- unlist(lapply(rows_check, function(r) r$row_id))
    pilot <- pilot[!(pilot$row_id %in% first), , drop = FALSE]
  }
  list(check = kn_run2_finish(rows_check), modes = kn_run2_finish(rows_modes), pilot = if (is.null(pilot)) NULL else kn_run2_finish(list(pilot)))
}
KL2DC_FORMS <- c("U0", "U1", "U2")

# ---- the jobs (run as a script) ---------------------------------------------------------------------------------------------------------------
kn_l2d_select_main <- function(argv) {
  mode <- argv[[1L]]
  opt <- function(k, d = NULL) if (k %in% argv) argv[match(k, argv) + 1L] else d
  out <- opt("--out"); if (is.null(out)) stop("--out is required", call. = FALSE)
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  kn_run2_assert_guard()
  if (mode == "lists") {
    s1 <- opt("--s1-dir"); run2 <- opt("--run2-root"); if (is.null(s1) || is.null(run2)) stop("--s1-dir and --run2-root are required", call. = FALSE)
    n_ext <- opt("--n-per-base")
    if (is.null(n_ext)) stop("--n-per-base N is required (design/D2d_PLUGIN_r3.md 5.3: the size is an explicit argument; the rule file is not read)", call. = FALSE)
    n_ext <- as.integer(n_ext)
    if (is.na(n_ext) || n_ext < KSEL$core_per_base) stop("--n-per-base must be a whole number of at least 4", call. = FALSE)
    n_source <- opt("--n-source", "given by --n-per-base, no source named")
    expect <- as.integer(opt("--expect-bases", KSEL$n_bases_expected))
    rd <- function(g, nm, keep, allowed) {
      f <- file.path(s1, g, nm); if (!file.exists(f)) return(NULL)
      hd <- l2d_header(f); kn_l2d_sel_assert_columns(keep, allowed)
      cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[keep] <- ifelse(keep %in% KL2D$text_cols, "character", NA)
      cc[is.na(cc)] <- NA_character_
      l2d_read_dev_tsv(f, cc)
    }
    ds <- do.call(rbind, lapply(KL2D$groups, function(g) rd(g, "l2d_datasets.tsv", KSEL$allowed_dataset_cols, KSEL$allowed_dataset_cols)))
    ds <- ds[ds$kept %in% c(TRUE, "TRUE") & ds$rate_id %in% KSEL$rates, , drop = FALSE]
    frame <- data.frame(dataset_id = as.character(ds$dataset_id), base_id = as.character(ds$base_id), group = as.character(ds$group), rate_id = as.character(ds$rate_id), stringsAsFactors = FALSE)
    say("frame: %d kept data sets at lit1 to lit3 (%s)", nrow(frame), paste(names(table(frame$group)), as.vector(table(frame$group)), sep = " ", collapse = ", "))
    avg <- kn_l2d_sel_avg(frame, n_ext, expect)
    units <- do.call(rbind, lapply(KL2D$groups, function(g) rd(g, "l2d_units.tsv.gz", c("dataset_id", "split", "arm", "class_p", "marked_side"), KSEL$allowed_unit_cols)))
    units <- units[units$arm == "oracle", , drop = FALSE]
    evt <- kn_l2d_sel_evt(frame, units)
    bkg <- kn_l2d_sel_bkg(frame)
    # the one read of a fit outcome: `convergence` of the stored default records of the core data sets, both arms
    core <- frame[match(avg$core$dataset_id, frame$dataset_id), , drop = FALSE]
    conv <- do.call(rbind, lapply(seq_len(nrow(core)), function(i) do.call(rbind, lapply(c("oracle", "default"), function(a) {
      f <- kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = core$rate_id[i], row_id = kn_run2_fit_id(core$dataset_id[i], "karst", a, "default")))
      r <- if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) readRDS(f) else NULL
      data.frame(dataset_id = core$dataset_id[i], group = core$group[i], rate_id = core$rate_id[i], arm = a, convergence = if (is.null(r)) NA_integer_ else as.integer(r$convergence), stringsAsFactors = FALSE)
    }))))
    qual <- tapply(conv$convergence, conv$dataset_id, function(v) length(v) == 2L && all(v %in% 0L)); qualifies <- stats::setNames(as.logical(qual), names(qual))
    chk <- kn_l2d_sel_check(core, qualifies)
    sel <- kn_l2d_sel_table(frame, avg, evt, bkg, chk)
    cells <- stats::aggregate(list(n_core_fits = rep(1L, nrow(conv)), n_convergence_0 = as.integer(conv$convergence %in% 0L), n_other = as.integer(!(conv$convergence %in% 0L))),
                              conv[, c("group", "rate_id", "arm")], sum)
    cells$skipped_datasets <- vapply(seq_len(nrow(cells)), function(i) if (is.null(chk$skipped)) "" else paste(chk$skipped$dataset_id[chk$skipped$group == cells$group[i] & chk$skipped$rate_id == cells$rate_id[i]], collapse = ";"), "")
    sel_counts <- data.frame(what = "selected", stratum = sel$stratum, group = sel$group, rate_id = sel$rate_id, stringsAsFactors = FALSE)
    sel_counts <- stats::aggregate(list(n = rep(1L, nrow(sel_counts))), sel_counts, sum)
    counts <- rbind(sel_counts,
                    cbind(data.frame(what = evt$counts$what, stratum = "evt", group = "all", rate_id = "all", stringsAsFactors = FALSE), n = evt$counts$n),
                    kn_l2d_sel_n_rows(n_ext, n_source),
                    data.frame(what = c("bases_in_frame_iso_chr_ctx", "core_shortfall_below_4_per_base", "extension_n_per_base", "avg_core", "avg_ext"),
                               stratum = "avg", group = "all", rate_id = "all", n = c(length(avg$bases), avg$shortfall, avg$n_ext, nrow(avg$core), if (is.null(avg$ext)) 0L else nrow(avg$ext)), stringsAsFactors = FALSE))
    l2d_write_tsv(sel, file.path(out, "l2d_s3_select.tsv")); l2d_write_tsv(counts, file.path(out, "l2d_s3_select_counts.tsv")); l2d_write_tsv(cells, file.path(out, "l2d_s3_chk_convergence.tsv"))
    say("lists: core %d, extension %d, evt %d (of %d qualifying data sets), bkg %d, check %d", nrow(avg$core), if (is.null(avg$ext)) 0L else nrow(avg$ext), nrow(evt$selected), nrow(evt$qualifying), nrow(bkg), nrow(chk$picked))
    if (is.null(chk$picked) || nrow(chk$picked) < 15L) say("NOTE: only %d data sets could be drawn for the check set: tell the main session before submission", if (is.null(chk$picked)) 0L else nrow(chk$picked))
    return(invisible(0L))
  }
  if (mode == "tasks") {
    bt <- opt("--baseline"); if (is.null(bt)) stop("--baseline is required", call. = FALSE)
    base <- kn_split_guard_start(bt)
    sel <- utils::read.delim(file.path(out, "l2d_s3_select.tsv"), stringsAsFactors = FALSE, colClasses = "character")
    tabs <- kn_l2d_task_tables(base, sel)
    man <- list()
    for (nm in names(tabs)) {
      if (is.null(tabs[[nm]])) next
      f <- file.path(out, sprintf("tasks_l2d_%s.tsv", nm)); kn_run2_write_tsv(tabs[[nm]], f)
      man[[length(man) + 1L]] <- data.frame(role = "output", file = file.path("tables", basename(f)), sha256 = kn_run2_sha256(f), stringsAsFactors = FALSE)
      say("task table %s: %d rows (%s)", basename(f), nrow(tabs[[nm]]), paste(names(table(tabs[[nm]]$variant)), as.vector(table(tabs[[nm]]$variant)), sep = ":", collapse = " "))
    }
    kn_run2_write_tsv(do.call(rbind, man), file.path(out, "run2_tables_manifest.tsv"))
    return(invisible(0L))
  }
  stop("usage: kn_l2d_pilot_select_Ver3.R lists|tasks ...", call. = FALSE)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_pilot_select_Ver3.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    if (!length(argv) || !(argv[[1L]] %in% c("lists", "tasks"))) stop("usage: kn_l2d_pilot_select_Ver3.R lists|tasks ...", call. = FALSE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2d_select_main(argv))
  }
})
