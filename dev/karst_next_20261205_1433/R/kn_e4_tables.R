# kn_e4_tables.R -- the table steps of package E from the score records (step E4; E1 5-9; PLAN_Ver5 9.2, 11.3: E4-map, E4-att).
#
#   Rscript R/kn_e4_tables.R --step check --table TABLE [--label L]
#   Rscript R/kn_e4_tables.R --step map   --table TABLE --cells CELLS --label L [--missing-final REASON]
#   Rscript R/kn_e4_tables.R --step cause --table TABLE --att-table ATT --cells CELLS --map MAPLABEL --label L [--missing-final REASON]
#     TABLE   the baseline score table (tasks_e4_score_baseline.tsv); ATT the attribution score table (tasks_e4_score_att.tsv).
#             map and cause take a baseline TABLE (every variant "none") and an attribution ATT (the variants of E1 9) only;
#             check takes either (F8)
#     CELLS   consequence 4 of DESIGN 11 with the forecast measures forecast_h1..3 (kn_truth_invalid_cells()$cells, stage 1's
#             truth_invalid_cells.tsv); a unit without its cell stops
#     L       the output folder <KN_RUN2_OUT>/e4_tables/<L> (map, cause: refused when it exists, a table is never overwritten;
#             check: an existing folder only when L begins with "check_", F14)
#     --missing-final REASON  the runs still missing are final failures (hpc/e4_missing_rows.sh): the 5% stop on missing runs
#             (F4) is lifted; REASON is written into <what>__missing_by_cell.tsv, flags.tsv and the manifest
# check: every planned score is there (a completed run without a score stops the other steps; its chunk is listed for a rerun).
# Fix round 1 (audit E4a-1): every step lists the score records with a defect (<what>__defects.tsv; map and cause stop on one,
# E1 1.1; F1), the scores whose forecast record changed since (F15: rerun with --supersede), and the missing runs by group x
# method x variant x arm x rate level (<what>__missing_by_cell.tsv; map and cause stop when a cell is above 5%, PLAN 13, unless
# --missing-final; F4). The cause step checks that the attribution tables were made from the map label it is given (F7). Every
# label folder gets e4_tables_manifest.tsv (inputs, code, flags, outputs with sha256; F7).
# map (E4-map): the deficit map of E1 8 in the default arm (it decides) and the oracle arm (beside), the comparator choices
#   (cross-fitted, held fixed), the deficit groups file (written before any attribution run), and beside (decides nothing): the
#   comparisons of E1 8.3, missing as no change (E1 6), rho per method and horizon, the subsets of E1 5, lit4 beside, the
#   recorded outcomes, the W1 failures (E1 12 point 5), the cell-level map (exploratory).
# cause (E4-att): the cause rule of E1 9 for every deficit group, deficit measure and item; beside: against each build, by
#   rate level, by design kind; the variants' numbers (c_T, c_A, b, ...).
# Every step refuses: score records with a defect, score records of two code hashes, a completed run without a score.
# Setup order of rule 1: kn_guard first, packages, sources, kn_split_guard_start(<score table>) last; the attribution table
# through kn_dev_rows (rule 3); kn_run2_assert_guard() before each read loop (rule 2).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
invisible(suppressPackageStartupMessages({ library(digest); library(transport); if (requireNamespace("matrixStats", quietly = TRUE)) loadNamespace("matrixStats") }))   # (2)
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e4_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k) if (k %in% a) a[match(k, a) + 1L] else NULL
step <- opt("--step"); label <- opt("--label"); missing_final <- opt("--missing-final")
if (!is.null(missing_final) && (!nzchar(missing_final) || startsWith(missing_final, "--"))) stop("--missing-final needs a reason", call. = FALSE)
abs_ <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(KN_STUDY, p)
table_file <- abs_(opt("--table")); att_file <- abs_(opt("--att-table")); cells_file <- abs_(opt("--cells")); map_label <- opt("--map")
if (is.null(step) || !(step %in% c("check", "map", "cause")) || is.null(table_file) ||
    (step != "check" && (is.null(cells_file) || is.null(label))) || (step == "cause" && (is.null(att_file) || is.null(map_label))))
  stop("usage: kn_e4_tables.R --step check|map|cause --table TABLE [--att-table ATT] [--cells CELLS] [--map MAPLABEL] [--label L]", call. = FALSE)
if (is.null(label)) label <- paste0("check_", format(Sys.time(), "%Y%m%dT%H%M%S"))
if (!grepl("^[A-Za-z0-9_.-]+$", label)) stop("the label may hold only letters, digits, _ . -", call. = FALSE)
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
odir <- file.path(run2_root, "e4_tables", label)
if (step != "check" && file.exists(odir)) stop("the output folder exists (a table is never overwritten): ", odir, call. = FALSE)
if (step == "check" && file.exists(odir) && !startsWith(label, "check_"))                       # F14
  stop("check: the output folder exists and its label does not begin with check_ (a map or cause folder is never rewritten): ", odir, call. = FALSE)
tab_kind <- ke4_table_kind(tab)                                                                   # F8
if (step != "check" && tab_kind != "baseline") stop("--table must be the baseline score table (every variant none); it is an ", tab_kind, " table", call. = FALSE)
flags <- data.frame(flag = character(0), value = character(0), stringsAsFactors = FALSE)
manifest_in <- c(table = table_file, cells = cells_file)
w <- function(x, f) if (!is.null(x)) kn_run2_write_tsv(x, file.path(odir, f))
say <- function(...) cat(sprintf(...), "\n", sep = "")

# The score records of a score table; stops on a defect, two code hashes, or a completed run without a score (after writing the
# lists). Returns list(recs, missing).
read_scores <- function(t, what) {
  t$fit_ids[is.na(t$fit_ids)] <- ""
  ke4_check_score_table(t)
  kn_run2_assert_guard()                                                           # rule 2, before the read loop
  recs <- vector("list", nrow(t)); miss <- character(nrow(t))
  stale_msg <- "score of another forecast record than the completed one (rescore the chunk with --supersede)"
  for (i in seq_len(nrow(t))) {
    row <- t[i, ]
    sf <- ke4_score_file(run2_root, row)
    ff <- if (row$method == KE4$no_change) NA_character_ else ke4_fc_file(run2_root, row$method, row$rate_id, row$fc_id)
    fc_done <- !is.na(ff) && file.exists(ff) && file.exists(paste0(ff, ".run.tsv"))
    if (file.exists(sf) && file.exists(paste0(sf, ".run.tsv"))) {
      kn_run2_assert_guard(); recs[[i]] <- readRDS(sf)
      if (!is.na(ff)) {                                                           # F15: the score is of the current forecast record
        have <- if (fc_done) kn_run2_record_value(kn_run2_read_record(paste0(ff, ".run.tsv")), "result_sha256") else NA_character_
        used <- recs[[i]]$input_sha256[["forecast"]]
        if (is.na(have) || !identical(unname(used), have)) miss[i] <- stale_msg
      }
      next
    }
    if (row$method == KE4$no_change) { miss[i] <- "no change not scored"; next }
    miss[i] <- if (fc_done) "completed run without a score" else KE4$missing_reason
  }
  m <- data.frame(task = t$task, chunk = t$chunk, fc_id = t$fc_id, method = t$method, rate_id = t$rate_id, reason = miss, stringsAsFactors = FALSE)[nzchar(miss), , drop = FALSE]
  dir.create(odir, recursive = TRUE, showWarnings = FALSE)
  w(m, paste0(what, "__missing.tsv"))
  rerun <- sort(unique(m$chunk[m$reason != KE4$missing_reason]))
  w(data.frame(chunks = kn_run2_compress(rerun), n = length(rerun), supersede = any(m$reason == stale_msg)), paste0(what, "__rerun_chunks.tsv"))
  # F1: every score record with a defect, listed
  dfx <- vapply(recs, function(r) !is.null(r) && nzchar(r$defect), NA)
  dl <- data.frame(task = t$task[dfx], chunk = t$chunk[dfx], fc_id = t$fc_id[dfx], defect = vapply(recs[dfx], function(r) r$defect, ""), stringsAsFactors = FALSE)
  w(dl, paste0(what, "__defects.tsv"))
  # F4: missing runs by group x method x variant x arm x rate level, against the 5% of PLAN 13
  mc <- ke4_missing_table(t, miss)
  mc$missing_final <- if (is.null(missing_final)) "" else missing_final
  w(mc, paste0(what, "__missing_by_cell.tsv"))
  say("%s: %d rows; %d scored; %d runs missing; %d completed without a current score (rerun chunks: %s); %d score record(s) with a defect; %d cell(s) above 5%% missing",
      what, nrow(t), sum(!vapply(recs, is.null, NA)), sum(m$reason == KE4$missing_reason), sum(m$reason != KE4$missing_reason),
      kn_run2_compress(rerun), nrow(dl), sum(mc$over))
  if (nrow(dl)) say("DEFECT records of %s: %d (listed in %s__defects.tsv; first: %s: %s)", what, nrow(dl), what, dl$fc_id[1L], dl$defect[1L])
  if (any(mc$over)) say("cells of %s above 5%% missing runs: %s", what, paste(sprintf("%s %s %s %s %s (%d of %d)", mc$group[mc$over], mc$method[mc$over],
                        mc$variant[mc$over], mc$arm[mc$over], mc$rate_level[mc$over], mc$n_missing[mc$over], mc$n_runs[mc$over]), collapse = "; "))
  recs <- Filter(Negate(is.null), recs)
  if (step == "check") return(list(recs = recs, missing = m))
  if (length(rerun)) stop("score records are missing or stale for completed runs (", length(rerun), " chunk(s)); rerun them first", call. = FALSE)
  hs <- unique(vapply(recs, function(r) r$score_code_hash, ""))
  if (length(hs) > 1L) stop("score records of ", length(hs), " code hashes in ", what, call. = FALSE)
  if (nrow(dl)) stop(nrow(dl), " score record(s) of ", what, " carry a defect (E1 1.1: the score step stops; listed in ", what, "__defects.tsv; first: ",
                     dl$fc_id[1L], ": ", dl$defect[1L], ")", call. = FALSE)
  if (any(mc$over)) {
    if (is.null(missing_final)) stop(sum(mc$over), " cell(s) of ", what, " have more than 5% of their runs missing (PLAN 13; ", what,
                                     "__missing_by_cell.tsv). Rerun them, or pass --missing-final REASON once hpc/e4_missing_rows.sh shows the failures are final", call. = FALSE)
    say("--missing-final given (%s): %d cell(s) of %s above 5%% missing go on; written into %s__missing_by_cell.tsv and flags.tsv", missing_final, sum(mc$over), what, what)
    flags <<- rbind(flags, data.frame(flag = paste0("missing-final (", what, ")"), value = sprintf("%s; %d cell(s) above 5%%", missing_final, sum(mc$over))))
  }
  list(recs = recs, missing = m)
}

# F7: the manifest of a label folder: inputs, code, flags and every output, with sha256.
write_manifest <- function() {
  code <- file.path(KN_STUDY, "R", c("kn_e4_tables.R", "kn_e4_lib.R", "kn_forecast_measures.R", "kn_measures.R", "kn_run2_lib.R", "kn_split_guard.R"))
  ins <- manifest_in
  if (nrow(flags)) w(flags, "flags.tsv")
  outs <- setdiff(list.files(odir, full.names = TRUE), file.path(odir, "e4_tables_manifest.tsv"))
  mf <- data.frame(role = c(rep("input", length(ins)), rep("code", length(code)), rep("output", length(outs))),
                   name = c(names(ins), basename(code), basename(outs)), file = c(ins, code, outs),
                   sha256 = vapply(c(ins, code, outs), kn_run2_sha256, ""), stringsAsFactors = FALSE)
  mf <- rbind(mf, data.frame(role = "flag", name = c("step", "label", if (nrow(flags)) flags$flag), file = "",
                             sha256 = c(step, label, if (nrow(flags)) flags$value), stringsAsFactors = FALSE))
  kn_run2_write_tsv(mf, file.path(odir, "e4_tables_manifest.tsv"))
}

if (step == "check") {
  invisible(read_scores(tab, tab_kind))
  write_manifest()
  say("written: %s", odir); quit(status = 0L)
}
kn_run2_assert_guard()
cells <- utils::read.delim(cells_file, stringsAsFactors = FALSE, quote = "", comment.char = "")
base <- read_scores(tab, "baseline")
u <- ke4_join_cells(ke4_units(base$recs), cells)
say("baseline units: %d (%d score records)", nrow(u), length(base$recs))
w(ke4_status_counts(u), "status_counts_baseline.tsv")

if (step == "map") {
  planned <- ke4_planned_base(tab)
  md <- ke4_map_arm(u, planned, "default")
  mo <- ke4_map_arm(u, planned, "oracle", groups = KE4$groups[!grepl("\\|r1$", KE4$groups)])
  map <- rbind(cbind(md$map, decides = TRUE), cbind(mo$map, decides = FALSE))
  choice <- rbind(md$choice, mo$choice)
  # lit4 beside (E1 5): the same statistic on lit4 alone per set, its own comparator (decides nothing)
  l4 <- list(); l4c <- list()
  for (g in KE4$groups[grepl("\\|lit34$", KE4$groups)]) {
    t4 <- tab[fm_group_of(tab$set, tab$rate_id) %in% g & tab$rate_id == "lit4", , drop = FALSE]
    if (!nrow(t4)) next
    pb <- sort(unique(as.character(t4$base_seed)), method = "radix")
    for (arm in c("default", "oracle")) for (ms in fm_rules$measures) {
      s4 <- ke4_group_scores(u, g, arm, decides = FALSE)
      s4 <- s4[s4$rate_level == "lit4", , drop = FALSE]
      d4 <- fm_deficit(s4, paste0(g, "|lit4 beside"), arm, pb, ms); d4$group <- g; d4$rows <- "lit4 (beside)"
      l4[[length(l4) + 1L]] <- d4
    }
  }
  w(map, "map.tsv"); w(choice, "comparator_choice.tsv")
  groups <- ke4_deficit_groups(map)
  w(groups, "deficit_groups.tsv")                                                  # PLAN 11.3: written before any attribution run
  w(if (length(l4)) cbind(do.call(rbind, l4), decides = FALSE), "map_lit4_beside.tsv")
  w1 <- rbind(ke4_w1_share(u, "default"), ke4_w1_share(u, "oracle"))
  w(w1, "w1_failures.tsv")
  fl <- w1$group[w1$flag & w1$arm == "default"]                                    # F6: any flagged group of the default arm
  if (length(fl)) {
    v2d <- map[map$arm == "default" & map$measure == "fig2d" & map$group %in% fl, , drop = FALSE]
    say("WARNING (E1 12 point 5): %d group(s) of the default arm have more than 5%% of their units with a W1 that could not be computed (%s); their Fig. 2d verdicts go to the main session before the map is read: %s",
        length(fl), paste(fl, collapse = ", "), paste(sprintf("%s: %s", v2d$group, v2d$status), collapse = "; "))
  }
  bes <- list(); rho <- list(); sub <- list(); cm <- list(); msum <- list()
  for (arm in c("default", "oracle")) for (g in KE4$groups) {
    if (arm == "oracle" && grepl("\\|r1$", g)) next
    cls <- ke4_choice_vector(choice, g, "log_score", arm); c2d <- ke4_choice_vector(choice, g, "fig2d", arm)
    s <- ke4_group_scores(u, g, arm, methods = unique(u$method))
    if (!nrow(s)) next
    bes[[length(bes) + 1L]] <- ke4_beside_table(s, cls, c2d, g, arm, "verdict")
    rho[[length(rho) + 1L]] <- ke4_rho_by_method(s, g, arm, "verdict")
    msum[[length(msum) + 1L]] <- ke4_method_summary(s, g, arm, "verdict")                          # F10
    ks <- s[s$method %in% c("karst", KE4$builds), , drop = FALSE]
    sub[[length(sub) + 1L]] <- ke4_subsets(ks, cls, c2d, g, arm)
    cm[[length(cm) + 1L]] <- ke4_cell_map(ks, cls, g, arm)
    if (grepl("\\|lit34$", g)) {
      s4 <- ke4_group_scores(u, g, arm, methods = unique(u$method), decides = FALSE); s4 <- s4[s4$rate_level == "lit4", , drop = FALSE]
      if (nrow(s4)) { rho[[length(rho) + 1L]] <- ke4_rho_by_method(s4, g, arm, "lit4 (beside)"); msum[[length(msum) + 1L]] <- ke4_method_summary(s4, g, arm, "lit4 (beside)") }
    }
  }
  w(do.call(rbind, bes), "beside.tsv"); w(do.call(rbind, rho), "rho_by_method.tsv"); w(do.call(rbind, sub), "subsets.tsv"); w(do.call(rbind, cm), "cell_map.tsv")
  w(do.call(rbind, msum), "method_summary.tsv")
  print(map[map$arm == "default", c("group", "measure", "n_base", "estimate", "ci_low", "ci_high", "status", "deficit")], row.names = FALSE)
  say("deficit groups (default arm): %s", if (nrow(groups)) paste(sprintf("%s [%s]", groups$group, groups$measures), collapse = ", ") else "none")
  write_manifest()
  say("written: %s", odir)
  quit(status = 0L)
}

# ---- cause ----
mdir <- file.path(run2_root, "e4_tables", map_label)
kn_run2_assert_guard()
# F7: the attribution tables were made from this map label: the score table's manifest names the attribution forecast table,
# whose manifest (e4_att_tables_manifest.tsv beside it) holds the sha256 of this label's deficit groups and comparator choices
rd_mf <- function(f) { if (!file.exists(f)) stop("no manifest ", f, call. = FALSE); utils::read.delim(f, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "") }
sa_mf <- rd_mf(sub("[.]tsv$", ".manifest.tsv", att_file))
if (!identical(ke4_manifest_sha(sa_mf, basename(att_file), "output"), kn_run2_sha256(att_file))) stop("the attribution score table is not the output of its manifest", call. = FALSE)
fc_in <- sa_mf[sa_mf$role == "input" & basename(sa_mf$file) == "tasks_e4_att_forecast.tsv", , drop = FALSE]
if (nrow(fc_in) != 1L) stop("the attribution score table's manifest names no (or more than one) tasks_e4_att_forecast.tsv", call. = FALSE)
fc_path <- if (grepl("^/", fc_in$file)) fc_in$file else file.path(KN_STUDY, fc_in$file)
at_mf <- rd_mf(file.path(dirname(fc_path), "e4_att_tables_manifest.tsv"))
if (!identical(ke4_manifest_sha(at_mf, "tasks_e4_att_forecast.tsv", "output"), fc_in$sha256))
  stop("the attribution forecast table the score table was made from is not the output of ", file.path(dirname(fc_path), "e4_att_tables_manifest.tsv"), call. = FALSE)
for (f in c("deficit_groups.tsv", "comparator_choice.tsv"))
  if (!identical(ke4_manifest_sha(at_mf, f, "input"), kn_run2_sha256(file.path(mdir, f))))
    stop("the attribution tables were not made from the map label ", map_label, " (", f, " differs from the one in their manifest)", call. = FALSE)
manifest_in <- c(manifest_in, att_table = att_file, deficit_groups = file.path(mdir, "deficit_groups.tsv"),
                 comparator_choice = file.path(mdir, "comparator_choice.tsv"), att_forecast_manifest = file.path(dirname(fc_path), "e4_att_tables_manifest.tsv"))
groups <- utils::read.delim(file.path(mdir, "deficit_groups.tsv"), stringsAsFactors = FALSE, colClasses = "character")
choice <- utils::read.delim(file.path(mdir, "comparator_choice.tsv"), stringsAsFactors = FALSE, colClasses = c(base_id = "character"))
att_tab <- kn_dev_rows(utils::read.delim(att_file, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = c(fit_ids = "character")))   # rule 3
if (ke4_table_kind(att_tab) != "attribution") stop("--att-table must be an attribution score table (variants of E1 9)", call. = FALSE)   # F8
att <- read_scores(att_tab, "attribution")
ua <- ke4_join_cells(ke4_units(att$recs), cells)
w(ke4_status_counts(ua), "status_counts_attribution.tsv")
vn <- do.call(rbind, lapply(att$recs, function(r) {                              # long form: one row per run and number
  x <- r$variant_numbers; x <- x[vapply(x, function(z) length(z) == 1L, NA)]
  if (!length(x)) return(NULL)
  data.frame(fc_id = r$fc_id, variant = r$variant, rate_id = r$rate_id, set = r$set, run_status = r$run_status,
             name = names(x), value = vapply(x, function(z) as.character(z), ""), stringsAsFactors = FALSE)
}))
w(vn, "variant_numbers.tsv")
out <- list(); bes <- list()
for (i in seq_len(nrow(groups))) {
  g <- groups$group[i]
  for (ms in strsplit(groups$measures[i], ";", fixed = TRUE)[[1L]]) {
    ch <- ke4_choice_vector(choice, g, ms, "default")
    for (it in KE4$items) {
      out[[length(out) + 1L]] <- ke4_cause_one(u, ua, g, ms, it, ch)
      for (b in KE4$builds) {
        cb <- stats::setNames(rep(b, length(ch)), names(ch))
        if (it == "H") next                                                       # H's build is the deciding comparator's (E1 9)
        bes[[length(bes) + 1L]] <- ke4_cause_one(u, ua, g, ms, it, cb, rows = paste("against", b), decides = FALSE)
      }
      for (l in sort(unique(u$rate_level[u$group %in% g & u$decides]))) if (length(unique(u$rate_level[u$group %in% g & u$decides])) > 1L)
        bes[[length(bes) + 1L]] <- ke4_cause_one(u, ua, g, ms, it, ch, rows = paste("level", l), decides = FALSE, keep = function(s) s$rate_level == l)
      for (k in c(2L, 4L, 8L)) bes[[length(bes) + 1L]] <- ke4_cause_one(u, ua, g, ms, it, ch, rows = paste("time points", k), decides = FALSE,
                                                                       keep = function(s) s$n_tp == k)
    }
  }
}
cause <- do.call(rbind, out)
w(cause, "cause.tsv"); w(do.call(rbind, bes), "cause_beside.tsv")
if (!is.null(cause)) print(cause[, c("group", "measure", "item", "n_base", "D", "D_i", "G", "G_ci_low", "psi", "goes_on", "status")], row.names = FALSE)
if (!is.null(cause) && any(cause$goes_on & cause$item == "B7b")) say("item I (B7b) goes on: a cause without a candidate (package S closed); report at G-B (E1 9 step 7)")
write_manifest()
say("written: %s", odir)
