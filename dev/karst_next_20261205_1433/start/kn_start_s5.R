# kn_start_s5.R -- runner for the truth checks S5a / S5b of package S (step S4 writes it; S5 runs it).
# Specification: start/DEFINITION_START.md revision 2, sections 8 and 12. Uses start/kn_start_lib.R (method), start/kn_drec.R (recorded divisions) and
# start/kn_start_tables.R (scoring). It runs the method on data sets and scores it against the stored truth; it fits nothing.
#
#   Rscript start/kn_start_s5.R method --datasets TABLE --data-root DIR --drec FILE --out DIR [--rows A-B] [--split development] [--g-hi PER_DAY] [--y-hi PER_STEP]
#   Rscript start/kn_start_s5.R truth  --datasets TABLE --data-root DIR --pop-root DIR --method-dir DIR --out DIR [--rows A-B] [--split development]
#   Rscript start/kn_start_s5.R score  --datasets TABLE --method-dir DIR --truth-dir DIR --drec FILE --out DIR [--split development] [--g-hi PER_DAY]
#                                      [--bias-table TABLE --bias-method-dir DIR --bias-truth-dir DIR]
#
#   TABLE        a data-set task table (design/tables/datasets.tsv, or design/tables/dry_v4/datasets.tsv for the dry run); for the bias arm
#                design/tables/datasets_bias.tsv (the id column is then bias_dataset_id and results lie under <split>/<generator>/)
#   --data-root  holds the data-set result files <generator>/<dataset_id>.rds (fair) or <split>/<generator>/<bias_dataset_id>.rds (bias)
#   --pop-root   holds the population result files <generator>/<population_id>.rds
#   --drec       the table written by start/kn_drec.R (D_rec per population and interval)
#   --rows A-B   the rows of the table (column dataset_task or bias_task) to process; default all rows of the split
#   --split      development (default). A sealed row is refused (isolation rules: the sealed half is never read before confirmation).
#
# method  reads, of each data-set file, ONLY the element `counts` (two columns) and, of the D_rec table, the row of the population and interval;
#         writes <out>/<id>.tsv with the method's rows (one per karyotype of U, rate range x division scenario x cap) and never sees a truth.
# truth   (needs the study's simulator library: run through kn_rscript on the HPC; RVSIM_LIB set) reads the population file (landscape, snapshots, timeline,
#         row) and the data-set file (scored_fit, divisions) and writes <out>/truth_<id>.tsv (label, x0, rate_true; bias arm: p_t0, q_t0, affected,
#         affected_wide) and <out>/meta_<id>.tsv (mean_rate_t0, mean_rate_t1, div_design, scored; bias arm: status, kstar). Truth is made here, outside the method.
# score   joins the method's rows with the truth and writes tables T1 to T7, the gate and the level rule to <out>/ (TSV). No sealed row is read.
#
# group (driver / driver-free) is read from the table's `set`: set M-D = driver (note 8.1: "the M-D conditions"); every other set = driver-free.
# The family of a condition is its `set` (the judged family of the ruling of 2026-12-07). Beside it every table also has a stratum `block_id` (the family constructor of
# design/tables/conditions.tsv, e.g. MF-K; for a table whose condition ids are not in the design, the condition id itself).
# The r1 control populations are never pooled with the main populations (note 8.1, 8.3, 8.4): the strata all, interval_days, depth, generator, group, family, block_id and the
# gate use the main populations only; the r1 controls are shown apart in the strata rate_id and population_kind (and in the S-G2 stratum r1).
# --y-hi PER_STEP (method): the step-clock bound y_hi of the step form. Default ks_step_bound(g_hi) = 0.1 ln 2 g_hi (0.089927 per step at the default g_hi: the 0.1-day
#   step of this study's simulators); pass it when the data come from a simulator with another step length.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
a <- commandArgs(TRUE); mode <- a[1L]; a <- a[-1L]
if (!(mode %in% c("method", "truth", "score"))) stop("usage: kn_start_s5.R method|truth|score ... (see the header)", call. = FALSE)
study <- Sys.getenv("KN_STUDY")
if (mode == "truth") source(file.path(study, "R", "kn_task_common.R")) else source(file.path(study, "R", "kn_boot_guard.R"))       # the strict guard first, always
Sys.setenv(KD_NO_MAIN = "1")
source(file.path(study, "start", "kn_start_lib.R")); source(file.path(study, "start", "kn_start_tables.R")); source(file.path(study, "start", "kn_drec.R"))
get <- function(f, d = NULL) { i <- match(f, a); if (is.na(i)) d else a[i + 1L] }
need <- function(f) { v <- get(f); if (is.null(v)) stop("missing ", f, call. = FALSE); v }
split_want <- get("--split", "development"); if (identical(split_want, "sealed")) stop("the sealed half is never read by this runner", call. = FALSE)
dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
read_tab <- function(f, rows = NULL) {
  tb <- utils::read.delim(f, stringsAsFactors = FALSE)
  is_bias <- "bias_dataset_id" %in% names(tb)
  if (is_bias) { tb$dataset_id <- tb$bias_dataset_id; tb$dataset_task <- tb$bias_task }
  tb <- tb[tb$n_tp == 2L & tb$split == split_want, , drop = FALSE]                    # the nine two-time-point designs (note 9); the series designs are not scored
  if (!is.null(rows)) { r <- as.integer(strsplit(rows, "-", fixed = TRUE)[[1L]]); tb <- tb[tb$dataset_task >= r[1L] & tb$dataset_task <= r[length(r)], , drop = FALSE] }
  tb$is_bias <- is_bias
  tb$group <- ifelse(tb$set == "M-D", "driver", "driver_free"); tb$family <- tb$set
  if (!("block_id" %in% names(tb))) {                                                      # the family constructor of the condition (design/tables/conditions.tsv); else the condition id
    cf <- file.path(study, "design", "tables", "conditions.tsv")
    cond <- if (file.exists(cf)) utils::read.delim(cf, stringsAsFactors = FALSE)[c("condition_id", "block_id")] else NULL
    tb$block_id <- if (!is.null(cond) && "condition_id" %in% names(tb)) cond$block_id[match(tb$condition_id, cond$condition_id)] else NA_character_
    tb$block_id <- ifelse(is.na(tb$block_id), if ("condition_id" %in% names(tb)) as.character(tb$condition_id) else as.character(tb$set), tb$block_id)
  }
  tb
}
ds_file <- function(root, row) if (isTRUE(row$is_bias)) file.path(root, row$split, row$generator, paste0(row$dataset_id, ".rds")) else file.path(root, row$generator, paste0(row$dataset_id, ".rds"))
wr <- function(x, f) if (!is.null(x) && nrow(x)) utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE)
outdir <- need("--out"); dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
tab <- read_tab(need("--datasets"), get("--rows"))
cat(sprintf("kn_start_s5 %s: %d rows of the %s split (two-time-point designs)\n", mode, nrow(tab), split_want))

## ---------------------------------------------------------------------------------------------------------------------------
if (mode == "method") {
  drec <- utils::read.delim(need("--drec"), stringsAsFactors = FALSE); root <- need("--data-root")
  g_hi <- as.numeric(get("--g-hi", KS_G_HI))                                         # divisions per day, upper bound of "divisions unknown" (default: this study's 2 x founder)
  y_hi <- as.numeric(get("--y-hi", ks_step_bound(g_hi)))                           # per step; default 0.1 ln 2 g_hi (0.089927 at the default g_hi)
  if (!is.finite(y_hi) || y_hi <= 0) stop("--y-hi must be a positive number", call. = FALSE)
  skipped <- list()
  for (i in seq_len(nrow(tab))) {
    row <- tab[i, ]; f <- ds_file(root, row)
    if (!file.exists(f)) { skipped[[length(skipped) + 1L]] <- data.frame(dataset_id = row$dataset_id, reason = "no data-set file"); next }
    counts <- readRDS(f)[["counts"]]                                                   # the ONLY element of the data-set file the method's runner reads
    if (is.null(counts) || ncol(counts) != 2L) { skipped[[length(skipped) + 1L]] <- data.frame(dataset_id = row$dataset_id, reason = "no counts"); next }
    dr <- drec[drec$population_id == row$population_id & drec$t0 == row$t0 & drec$t1 == row$t0 + row$interval_days, ]
    d_rec <- if (nrow(dr) == 1L && dr$status == "ok") dr$d_rec else NA_real_
    lam <- c(unknown = ks_lambda_unknown(row$interval_days, g_hi), recorded = ks_lambda_recorded(d_rec))
    o <- do.call(rbind, lapply(c(main = KS_BETA_MAIN, stable = KS_BETA_STABLE), function(bh) { z <- ks_backproject(counts, caps = KS_CAPS, lambda_hi = lam, beta_hi = bh, y_hi = y_hi); z$beta_range <- rep(if (bh == KS_BETA_MAIN) "main" else "stable", nrow(z)); z }))   # rep(): a data set with no karyotype in U gives a 0-row table (S4-F2)
    if (!nrow(o)) { wr(data.frame(dataset_id = row$dataset_id, note = "no karyotype in U"), file.path(outdir, paste0(row$dataset_id, ".empty.tsv"))); next }
    o$dataset_id <- row$dataset_id; o$d_rec <- d_rec
    wr(o, file.path(outdir, paste0(row$dataset_id, ".tsv")))
  }
  # The name of the skip file must be unique per call: array tasks that end in the same second overwrote each other's records when it was the clock second (S4-F4).
  # With --rows it is the rows (skipped_<first>-<last>.tsv: a task owns its rows); without, the Slurm array task id (or "none") and the process id.
  skip_name <- if (!is.null(get("--rows"))) sprintf("skipped_rows%s.tsv", gsub("[^0-9A-Za-z-]", "_", get("--rows"))) else sprintf("skipped_task%s_pid%d.tsv", gsub("[^0-9A-Za-z]", "", Sys.getenv("SLURM_ARRAY_TASK_ID", "none")), Sys.getpid())
  wr(do.call(rbind, skipped), file.path(outdir, skip_name))
  cat("method done\n")
}

## ---------------------------------------------------------------------------------------------------------------------------
if (mode == "truth") {
  droot <- need("--data-root"); proot <- need("--pop-root"); mdir <- need("--method-dir"); pop_cache <- list()
  for (i in seq_len(nrow(tab))) {
    row <- tab[i, ]; mf <- file.path(mdir, paste0(row$dataset_id, ".tsv"))
    is_empty <- !file.exists(mf) && file.exists(file.path(mdir, paste0(row$dataset_id, ".empty.tsv")))     # no karyotype in U: it still gets its meta file (it counts in every denominator)
    if (!file.exists(mf) && !is_empty) { message("no method output for ", row$dataset_id); next }
    if (!file.exists(ds_file(droot, row))) next
    labs <- if (is_empty) character(0) else unique(utils::read.delim(mf, stringsAsFactors = FALSE, colClasses = c(label = "character"))$label)
    pf <- file.path(proot, row$generator, paste0(row$population_id, ".rds"))
    if (is.null(pop_cache[[pf]])) { pop_cache <- list(); p <- readRDS(pf); pop_cache[[pf]] <- list(snap = p$snapshots, landscape = p$landscape, timeline = p$timeline[, c("day", "mean_rate")], beta = p$row$beta, fi = p$first_invalid_day); rm(p); gc() }
    pc <- pop_cache[[pf]]; dd <- readRDS(ds_file(droot, row))
    snap <- pc$snap[[dkey(row$t0)]]
    x0 <- kst_true_start(snap, labs)
    if (length(labs)) { fit <- rv_fitness(pc$landscape, labs, rv_grf_style(row$generator)); rate <- kst_true_rate(fit, pc$beta, row$generator) }
    tl <- pc$timeline; s0 <- kd_steps(row$t0); s1 <- kd_steps(row$t0 + row$interval_days); ts <- kd_steps(tl$day)
    meta <- data.frame(dataset_id = row$dataset_id, mean_rate_t0 = tl$mean_rate[ts == s0][1L], mean_rate_t1 = tl$mean_rate[ts == s1][1L], div_design = dd$divisions[1L],
                       scored = isTRUE(dd$scored_fit), first_invalid_day = pc$fi, stringsAsFactors = FALSE)
    tr <- if (length(labs)) data.frame(dataset_id = row$dataset_id, label = labs, x0 = x0, rate_true = rate, stringsAsFactors = FALSE) else NULL
    if (isTRUE(row$is_bias)) {
      bl <- dd$bias$labels
      if (!is.null(tr)) {
        k <- match(labs, bl$label)
        for (cn in c("p_t0", "q_t0")) tr[[cn]] <- bl[[cn]][k]
        for (cn in c("affected", "affected_wide")) { tr[[cn]] <- bl[[cn]][k]; tr[[cn]][is.na(tr[[cn]])] <- FALSE }
      }
      meta$status <- dd$bias$status; meta$kstar <- if (identical(dd$bias$status, "built") && identical(dd$bias$kind, "miss")) dd$bias$missed$label else NA_character_
      meta$bias_level <- row$bias_level
      wr(bl[bl$affected | bl$affected_wide, c("label", "p_t0", "q_t0", "affected", "affected_wide")], file.path(outdir, paste0("affected_", row$dataset_id, ".tsv")))
    }
    wr(tr, file.path(outdir, paste0("truth_", row$dataset_id, ".tsv"))); wr(meta, file.path(outdir, paste0("meta_", row$dataset_id, ".tsv")))
  }
  cat("truth done\n")
}

## ---------------------------------------------------------------------------------------------------------------------------
if (mode == "score") {
  mdir <- need("--method-dir"); tdir <- need("--truth-dir")
  rd <- function(f, cc) { h <- names(utils::read.delim(f, nrows = 1L, stringsAsFactors = FALSE)); utils::read.delim(f, stringsAsFactors = FALSE, colClasses = cc[names(cc) %in% h]) }   # labels stay text
  read_all <- function(tb, mdir, tdir, bias = FALSE) {
    out <- list(); truth <- list(); meta <- list(); aff <- list()
    for (i in seq_len(nrow(tb))) {
      id <- tb$dataset_id[i]; mf <- file.path(mdir, paste0(id, ".tsv")); tf <- file.path(tdir, paste0("truth_", id, ".tsv")); ef <- file.path(tdir, paste0("meta_", id, ".tsv"))
      if (file.exists(ef)) meta[[length(meta) + 1L]] <- rd(ef, c(kstar = "character", dataset_id = "character"))
      if (!file.exists(mf) || !file.exists(tf)) next
      out[[length(out) + 1L]] <- rd(mf, c(label = "character", dataset_id = "character"))
      truth[[length(truth) + 1L]] <- rd(tf, c(label = "character", dataset_id = "character"))
      af <- file.path(tdir, paste0("affected_", id, ".tsv")); if (bias && file.exists(af)) { z <- rd(af, c(label = "character")); z$dataset_id <- id; aff[[length(aff) + 1L]] <- z }
    }
    list(out = do.call(rbind, out), truth = do.call(rbind, truth), meta = do.call(rbind, meta),
         aff = if (length(aff)) do.call(rbind, aff) else data.frame(dataset_id = character(), label = character(), affected = logical(), affected_wide = logical(), stringsAsFactors = FALSE))   # truth mode writes no affected_<id>.tsv for an empty table: no affected karyotype at all gives a 0-row table with the same columns (S4-F3)
  }
  fair <- read_all(tab, mdir, tdir)
  drec <- utils::read.delim(need("--drec"), stringsAsFactors = FALSE)
  ds <- merge(tab, fair$meta, by = "dataset_id", all.x = TRUE)
  dr <- drec[match(paste(ds$population_id, ds$t0, ds$t0 + ds$interval_days), paste(drec$population_id, drec$t0, drec$t1)), c("lambda_real", "rbar_real", "max_rate_ovl", "max_rate_pp", "max_rate_seg")]
  ds <- cbind(ds, dr)
  sc_info <- kst_scored(ds); ds <- kst_add_kind(sc_info$ds)
  cat(sprintf("data sets scored %d (main %d, r1 controls %d); left out %d: truth invalid %d, no method / truth meta file %d\n", sc_info$n_kept, sum(ds$population_kind == "main"), sum(ds$population_kind == "r1"),
              sc_info$n_left_out, sc_info$n_truth_invalid, sc_info$n_no_file))
  wr(data.frame(n_scored = sc_info$n_kept, n_scored_main = sum(ds$population_kind == "main"), n_scored_r1 = sum(ds$population_kind == "r1"), n_left_out = sc_info$n_left_out,
                n_truth_invalid = sc_info$n_truth_invalid, n_no_file = sc_info$n_no_file), file.path(outdir, "scored_counts.tsv"))
  out <- fair$out[fair$out$dataset_id %in% ds$dataset_id, ]
  g_hi_t7 <- as.numeric(get("--g-hi", KS_G_HI))
  # Strata: list(by, all_rows). The r1 controls are never pooled with the main populations: the strata with all_rows = FALSE use the main populations only;
  # rate_id and population_kind show the r1 controls apart.
  strat <- list(all = list(character(), FALSE), rate_id = list("rate_id", TRUE), population_kind = list("population_kind", TRUE), interval_days = list("interval_days", FALSE),
                depth = list("depth", FALSE), generator = list("generator", FALSE), group = list("group", FALSE), block_id = list("block_id", FALSE))
  for (br in c("main", "stable")) {
    ob <- out[out$beta_range == br, ]; ob$beta_range <- NULL
    sc_all <- kst_prepare(ob, ds, fair$truth); dsum_all <- kst_dataset_summary(ob, ds, unique(ob[KST_CFG]))
    for (nm in names(strat)) {
      by <- strat[[nm]][[1L]]; sfx <- sprintf("%s_%s", br, nm)
      sc <- if (strat[[nm]][[2L]]) sc_all else kst_main_rows(sc_all); dsum <- if (strat[[nm]][[2L]]) dsum_all else kst_main_rows(dsum_all)
      wr(kst_t1(sc, by), file.path(outdir, sprintf("T1_%s.tsv", sfx)))
      if (br == "main") {
        t2 <- kst_t2(sc, dsum, by); wr(t2$classes, file.path(outdir, sprintf("T2_classes_%s.tsv", sfx))); wr(t2$uplus, file.path(outdir, sprintf("T2_uplus_%s.tsv", sfx))); wr(t2$widths, file.path(outdir, sprintf("T2_widths_%s.tsv", sfx)))
        t4 <- kst_t4(sc, dsum, by); wr(t4$share, file.path(outdir, sprintf("T4_share_%s.tsv", sfx))); wr(t4$flagged, file.path(outdir, sprintf("T4_flagged_%s.tsv", sfx)))
        t6 <- kst_t6(sc, dsum, by); wr(t6$ratio, file.path(outdir, sprintf("T6_ratio_%s.tsv", sfx))); wr(t6$share_sets, file.path(outdir, sprintf("T6_share_%s.tsv", sfx))); wr(t6$table2x2, file.path(outdir, sprintf("T6_2x2_%s.tsv", sfx)))
      } else wr(kst_t4(sc, dsum, by)$share, file.path(outdir, sprintf("T4_share_%s.tsv", sfx)))
    }
    if (br == "main") {
      wr(kst_t3(kst_main_rows(sc_all), "interval_days"), file.path(outdir, "T3_interval.tsv"))
      for (nm in c("family", "group", "rate_id", "population_kind", "generator", "block_id")) {
        allr <- nm %in% c("rate_id", "population_kind")
        wr(kst_t7_divisions_step(if (allr) ds else kst_main_rows(ds), nm, g_hi = g_hi_t7), file.path(outdir, sprintf("T7_divisions_step_%s.tsv", nm)))
        wr(kst_t7_cap(if (allr) sc_all else kst_main_rows(sc_all), nm), file.path(outdir, sprintf("T7_cap_%s.tsv", nm)))
      }
      wr(kst_t7_rate_table(ds$rate_id), file.path(outdir, "T7_rate_within.tsv"))                  # T7 (d): one line per rate id (r1 apart, as its own line)
    }
  }
  # bias arm
  bt <- get("--bias-table")
  miss_flags <- NULL
  if (!is.null(bt)) {
    btab <- read_tab(bt); bm <- need("--bias-method-dir"); bth <- need("--bias-truth-dir")
    b <- read_all(btab, bm, bth, bias = TRUE)
    bo <- b$out[b$out$beta_range == "main", ]; bo$beta_range <- NULL
    mmeta <- b$meta
    # only scored rows: the biased data set's own truth valid and its fair pair among the scored fair data sets; the rows left out are counted per stratum (audit change C6)
    for (by in list(c("bias_kind", "bias_level", "design_id"), c("bias_kind", "bias_level", "design_id", "rate_id", "generator"))) {
      bs <- kst_bias_scored(btab, mmeta, ds$dataset_id, by); wr(bs$counts, file.path(outdir, sprintf("bias_scored_%s.tsv", paste(by, collapse = "_"))))
    }
    ok_ids <- kst_bias_scored(btab, mmeta, ds$dataset_id)$ok_ids
    strength <- btab[btab$bias_kind == "strength" & btab$dataset_id %in% ok_ids, ]
    fo <- out[out$beta_range == "main", ]; fo$beta_range <- NULL
    for (by in list(c("level", "design_id"), c("level", "design_id", "rate_id", "generator"))) {
      st <- if (length(by) == 2L) kst_main_rows(strength) else strength               # the pooled level x design strata: main populations only; r1 appears in the finer one
      if (!nrow(st)) next
      scb <- kst_attach_bias_truth(bo[bo$dataset_id %in% st$dataset_id, ], b$truth)
      bds <- st[c("dataset_id", "fair_dataset_id", "bias_level", "design_id", "rate_id", "generator", "base_seed")]; names(bds)[3L] <- "level"
      t5 <- kst_t5(scb, bds, fo, b$aff[b$aff$dataset_id %in% st$dataset_id, c("dataset_id", "label", "affected", "affected_wide")], by = by)
      nm <- paste(by, collapse = "_"); wr(t5$shares, file.path(outdir, sprintf("T5_shares_%s.tsv", nm))); wr(t5$readings, file.path(outdir, sprintf("T5_readings_%s.tsv", nm))); wr(t5$share_affected, file.path(outdir, sprintf("T5_affected_%s.tsv", nm)))
    }
    mrows <- mmeta[mmeta$status == "built" & !is.na(mmeta$kstar) & mmeta$dataset_id %in% ok_ids, ]
    if (nrow(mrows)) {
      mdsx <- merge(mrows[c("dataset_id", "kstar")], btab[c("dataset_id", "base_seed", "rate_id")], by = "dataset_id")      # rate_id: the gate leaves the r1 controls out of S-G3
      miss_flags <- kst_miss_flags(bo, mdsx, unique(bo[KST_CFG])); wr(miss_flags, file.path(outdir, "miss_flags.tsv"))
    }
  }
  ob <- out[out$beta_range == "main", ]; ob$beta_range <- NULL
  sc <- kst_prepare(ob, ds, fair$truth); dsum <- kst_dataset_summary(ob, ds, unique(ob[KST_CFG]))          # all rows: kst_gate cuts main and r1 itself
  for (scn in c("recorded", "unknown")) {
    gate <- kst_gate(sc, dsum, miss_flags, scenario = scn)
    wr(cbind(scenario = scn, gate$summary), file.path(outdir, sprintf("gate_summary_%s.tsv", scn))); wr(cbind(scenario = scn, gate$sg2), file.path(outdir, sprintf("gate_sg2_%s.tsv", scn))); wr(cbind(scenario = scn, gate$sg3), file.path(outdir, sprintf("gate_sg3_%s.tsv", scn)))
    lr <- kst_level_rule(gate$summary)
    writeLines(c(sprintf("scenario %s (%s)", scn, if (scn == "recorded") "the gate is judged on this one" else "beside; decides nothing"), sprintf("status: %s", lr$status), sprintf("C1: %s", paste(lr$C1, collapse = " ")),
                 sprintf("C12: %s", paste(lr$C12, collapse = " ")), sprintf("c_flag: %s", lr$c_flag), sprintf("working level: %s", lr$working_level), sprintf("flag kept: %s", lr$flag_kept)), file.path(outdir, sprintf("level_rule_%s.txt", scn)))
    cat(sprintf("level rule (%s): %s; working level %s\n", scn, lr$status, lr$working_level))
  }
  cat("score done\n")
}
