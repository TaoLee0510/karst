# kn_l2d_cpl_fc_refcheck.R -- the checks C1 to C4 on the references of stage C (the forecast from the true landscape T and its target record), step C.F3 of line L2d (design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 6, 7). A NEW file.
#   Rscript R/kn_l2d_cpl_fc_refcheck.R --l2d-root DIR --units-table T [--slot first|all] [--c2-per-cell N] [--node-kinds FILE] [--part K --of N] [--out DIR] [--eval-only]
#     --l2d-root    results_hpc/l2d/<label>; its last part must match ^l2d_cpl_
#     --units-table tasks_l2d_cpl_fc_units.tsv (a table with a `split` column: read only through the split guard): the data sets of the option
#     --slot        first (the timing stage: slot 1, step C.F6) or all (every T, step C.F7; default all). The work goes by POPULATION (a population holds the nine data sets of one interval design and depth mix): population i of the sorted
#                   list goes to part ((i - 1) mod N) + 1 with --part K --of N
#     --c2-per-cell C2 is made on N data sets (default 1) per (condition, simulator) of the units table, taken by the digest of `karst_next|l2d|cpl_fc|c2|<condition>|<generator>|<dataset_id>` (22 data sets with B, 12 with B0)
#     --node-kinds  a table (node, kind) from hpc/l2d_form_nodekinds.sh (it asks Slurm and computes nothing)
#     --eval-only   writes, for the data sets of the part, the evaluation of the landscape at the reference set under <label>/fc_check/c1_eval/ (the node rule's second half for C1: the landscape only, no forecast)
# C1  the reference's fitness and viability against the node table of the truth object, at the karyotypes both hold: identical() (the node rule: a difference between two nodes of one kind is a stop; between two kinds the
#     evaluation is done again on the stored side's kind (--eval-only), and equal there is a pass with the size of the difference written down; at most 2% of the T checked may need it)
# C2  the same values from the reference implementation in R of the tests of C.3 (CPL 15.2; a copy of the reference of R/tests/test_kn_l2d_cpl_landscape_Ver2.R, section 7), in the style of the background that the simulator uses
#     (ABM-Karst's GRF scale pi, ABM-alfak's 3.14159): at most 1e-12 * max(1, |f|). The driver's multiplier is read from the parts of the compiled code (its own gate was C.8); the layer and the mixture are the reference's
# C3  the target record: horizons kept = the data set's scored_forecast; day = cutoff + horizon; draw = the data set's stored 640-cell draw; parent = the last training column; cells on and off the support add up to the snapshot;
#     the draw of a day is the same at all three depths (all data sets of one population): exact
# C4  every usable data set has a completed T and a target record; no reference holds a recorded engine error
# Writes <label>/tables/l2d_cpl_fc_refcheck_<slot>_<part>.tsv (item, data set, pass, verdict, differ, nodes: stays on RED) and a summary without ids; exit 1 on the first row that is not a pass (stop S-CF, "all T are checked before the unit step starts").
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources (the patched simulators included), kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.
# L2D_C.F4_fix (begin; header of the fix round)
# kn_l2d_cpl_fc_refcheck_Ver3.R: the fix round of step L2D_C.F4_fix on kn_l2d_cpl_fc_refcheck.R (the first version stays). Changed: the truth record is read at its real depth and place (<label>/truths/<generator>/<id>__truth.rds, `$truth$nodes`; audit 1);   # L2D_C.F4_fix2
# C1, C3 and C4 ask only for usable data sets (audit 14); a unknown node kind is a stop (7f); the node rule by commands, only the named rows (--rows-file), readings with a tag that never overwrite (7, 23); the bound is the collect step's.
# L2D_C.F4_fix (end)
# L2D_C.F4_fix2 (begin; header of the second fix round)
# kn_l2d_cpl_fc_refcheck_Ver3.R: the second fix round (step L2D_C.F4_fix2) on kn_l2d_cpl_fc_refcheck_Ver2.R (Ver2 stays). Every changed line carries `L2D_C.F4_fix2`. N1: a node of a reading with --tag kinds or --tag second (the node of an evaluation made by
# --eval-only, or of either side of a difference) that is not in the --node-kinds file is not "a node of another kind": the nodes are written to <stem>_nodes_missing.txt, the line says which command to run next, the exit code is 10 and nothing of the
# reading is written. N2: every path in the index files (<stem>_second_index.tsv) is relative to the study folder. S2: --part K --of N is allowed together with --rows-file (a tagged reading), so that the readings of several parts have names of their
# own; every row must belong to part K. --eval-only writes fc_check/c1_eval/node_<node>.txt (the node it ran on), for the look-up step of the commands.
# L2D_C.F4_fix2 (end)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard_install(strict = TRUE)
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
# the patched landscape code and its library first (note 3.1), as the plug-in does for a reference; the library of any other build is refused by rv_load_simulators()
.rc_code <- Sys.getenv("KN_CPL_CODE", file.path(Sys.getenv("KN_STUDY"), "lib_l2d_cpl_code"))
if (!file.exists(file.path(.rc_code, "BUILD.tsv")) || basename(normalizePath(.rc_code)) != "lib_l2d_cpl_code") stop("kn_l2d_cpl_fc_refcheck: the patched landscape code lib_l2d_cpl_code (with BUILD.tsv) is missing: ", .rc_code, call. = FALSE)
if (basename(Sys.getenv("RVSIM_LIB")) != "lib_l2d_cpl_rvsim") stop("kn_l2d_cpl_fc_refcheck: RVSIM_LIB must be the patched library lib_l2d_cpl_rvsim, not ", Sys.getenv("RVSIM_LIB"), call. = FALSE)
.rc_code <- normalizePath(.rc_code); Sys.setenv(ROUND_HOME = .rc_code)
source(file.path(.rc_code, "sim", "sim_api.R")); source(file.path(.rc_code, "sim", "landscape", "kn_landscape.R")); rv_load_simulators()
if (!exists("rv_cpl_parts_cpp", mode = "function")) stop("kn_l2d_cpl_fc_refcheck: the loaded simulators are not the patched ones (no rv_cpl_parts_cpp)", call. = FALSE)
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_run2_truth_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib_Ver3.R", "kn_l2d_cpl_fc_units_Ver3.R", "kn_l2d_cpl_fc_make_tasks_Ver3.R"))   # L2D_C.F4_fix: Ver2 names   # L2D_C.F4_fix2
  source(file.path(Sys.getenv("KN_STUDY"), "R", f))

# ---- the reference implementation in R (a copy of R/tests/test_kn_l2d_cpl_landscape_Ver2.R, section 7; `pival` is the GRF scale of the simulator's style) -------------------------------------------------------------
kl2f_rc_unit_field <- function(cen, lambda, Xm) {
  acc <- numeric(nrow(Xm))
  for (r in seq_len(nrow(cen))) acc <- acc + sin(sqrt(rowSums((Xm - matrix(cen[r, ], nrow(Xm), ncol(Xm), byrow = TRUE))^2)) / lambda)
  acc * (1 / sqrt(nrow(cen) / 2))
}
kl2f_rc_grf <- function(comp, Xm, pival) {
  acc <- numeric(nrow(Xm))
  for (r in seq_len(nrow(comp$centroids))) acc <- acc + sin(sqrt(rowSums((Xm - matrix(comp$centroids[r, ], nrow(Xm), ncol(Xm), byrow = TRUE))^2)) / comp$lambda)
  acc / (pival * sqrt(nrow(comp$centroids)))
}
kl2f_rc_mix <- function(m, Xm, pival) {
  J <- length(m$components); n <- nrow(Xm)
  Fk <- vapply(m$components, kl2f_rc_grf, numeric(n), Xm = Xm, pival = pival)
  F0 <- vapply(m$components, function(cp) kl2f_rc_grf(cp, matrix(m$mix_founder, 1L), pival), numeric(1))
  Z <- vapply(seq_len(J), function(j) kl2f_rc_unit_field(m$gate_centroids[[j]], m$gate_lambda, Xm), numeric(n))
  E <- exp((Z - apply(Z, 1L, max)) / m$tau); W <- E / rowSums(E)
  v0 <- kl2f_rc_unit_field(m$height_centroids, m$height_lambda, matrix(m$mix_founder, 1L))
  Hk <- exp(m$eta * ((kl2f_rc_unit_field(m$height_centroids, m$height_lambda, Xm) - v0) / sqrt(2)))
  Tk <- rowSums(sweep(W * Fk, 2L, m$amp, "*")); T0 <- rowSums(sweep(W, 2L, m$amp * F0, "*"))
  g <- m$c * Hk
  g * Tk + (F0[1L] - g * T0)
}
kl2f_rc_cpl <- function(x, Xm, pival) {
  n <- nrow(Xm); cl <- pmin(pmax(Xm, 1L), 8L)
  a <- rowSums(matrix(x$cpl_table[cbind(rep(seq_len(22L), each = n), as.vector(cl))], n, 22L))
  kl2f_rc_mix(x$background, Xm, pival) + a
}
# The family-C object of a landscape (the landscape itself, or the background of a driver layer on it).
kl2f_rc_cobj <- function(ls) if (identical(ls$family, "V")) ls$background else ls

# ---- the checks (pure on their inputs) --------------------------------------------------------------------------------------------------------------
# C1: the reference set's fitness and viability against the node table at the karyotypes both hold. `ref_set`: karyotype, fitness, viable; `nodes`: karyotype, fitness (NA where the karyotype is not viable).
# Returns list(same, size, n): same TRUE when identical(); size the largest absolute difference.
kl2f_rc_c1 <- function(ref_set, nodes) {
  both <- intersect(as.character(ref_set$karyotype), as.character(nodes$karyotype))
  a <- ref_set[match(both, ref_set$karyotype), , drop = FALSE]; b <- nodes[match(both, nodes$karyotype), , drop = FALSE]
  fa <- ifelse(a$viable %in% TRUE, a$fitness, NA_real_); fb <- as.numeric(b$fitness)
  list(same = length(both) > 0L && identical(fa, fb), size = if (length(both)) suppressWarnings(max(abs(fa - fb), na.rm = TRUE)) else NA_real_, n = length(both))
}
# C2: the values of the reference implementation against the recorded reference set. `style`: 0 (ABM-Karst) or 1 (ABM-alfak).
kl2f_rc_c2 <- function(landscape, ref_set, style) {
  K <- kn_run2_stt_parse_karyotypes(ref_set$karyotype); storage.mode(K) <- "integer"
  parts <- rv_landscape_parts(landscape, K, style)
  pival <- if (style == 1L) 3.14159 else pi
  rf <- kl2f_rc_cpl(kl2f_rc_cobj(landscape), K, pival)
  mult <- if (!is.null(parts$multiplier)) as.numeric(parts$multiplier) else rep(1, nrow(K))
  want <- rf * mult
  d <- abs(want - ref_set$fitness) / pmax(1, abs(want))
  list(same = all(is.finite(d)) && max(d) <= 1e-12, size = max(d), n = nrow(K))
}
# C3: the target record of one data set against the data set, the population and the parent. Returns the names of the items that differ (character(0): all hold).
kl2f_rc_c3 <- function(target, ds, pop) {
  dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
  bad <- character(0)
  want_h <- as.character(KE4$horizons[vapply(KE4$horizons, function(h) isTRUE(unname(ds$scored_forecast[dkey(ds$cutoff_day + h)])), NA)])
  if (!identical(names(target$horizons), want_h)) bad <- c(bad, "horizons kept")
  last <- ds$counts[, ncol(ds$counts)]; last <- last[last > 0]
  if (!identical(target$parent, last)) bad <- c(bad, "parent")
  for (h in names(target$horizons)) {
    th <- target$horizons[[h]]; key <- dkey(ds$cutoff_day + as.numeric(h))
    if (!isTRUE(th$target_day == ds$cutoff_day + as.numeric(h))) bad <- c(bad, paste0("day ", h))
    tg <- ds$targets[[key]]; Y <- if (is.null(tg)) NULL else tg[[length(tg)]]; Y <- Y[Y > 0]
    if (!identical(th$draw, Y)) bad <- c(bad, paste0("draw ", h))
    snap <- pop$snapshots[[key]]; snap <- snap[snap > 0]
    if (!isTRUE(abs(sum(th$truth_on_U) + th$truth_out_cells - sum(snap)) < 1e-6) || !isTRUE(th$truth_cells == sum(snap))) bad <- c(bad, paste0("cells on and off the support ", h))
  }
  bad
}
# C4: a completed T and a target record, no recorded engine error. `t_info`: kl2f_info() of T; `target_exists`: the target file exists.
kl2f_rc_c4 <- function(t_info, target_exists) {
  bad <- character(0)
  if (!kl1f_done(t_info)) return("T is not a completed record")
  if (!target_exists) bad <- c(bad, "no target record")
  if (any(grepl("^engine error caught and recorded", unname(t_info$rec$status)))) bad <- c(bad, "a recorded engine error")
  bad
}

kl2f_abs <- function(f, study) if (is.null(f)) NULL else if (grepl("^/", f)) f else file.path(study, f)
# L2D_C.F4_fix (begin; the arguments and the main function of the fix round, replacing kl2f_rc_args and kl2f_rc_main of the first version)
# Arguments added: --tag (kinds | second: a second or third reading of the named rows only; the table of a reading is never overwritten), --rows-file (a text file, one data set id per line: only these rows are read or evaluated),
# --eval-only (now only with --rows-file). The node rule is carried out by commands (note 6; audit 7): reading 1 (no tag) lists a difference as `KINDS`; the runner asks Slurm for the kinds of the nodes (hpc/l2d_form_nodekinds.sh on the
# node names in the *_nodes.txt file); reading 2 (`--tag kinds --rows-file ... --node-kinds ...`) turns each into a stop or into `OPEN`; the second half (`--eval-only --rows-file ...`, submitted with --constraint of the stored side's
# kind) writes the evaluation under <label>/fc_check/c1_eval/; reading 3 (`--tag second --rows-file ... --node-kinds ...`) reads it back. `--refcheck-collect` of the score script puts the readings together and holds the bound.
kl2f_rc_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(l2d = opt("--l2d-root"), units = opt("--units-table"), slot = opt("--slot", "all"), c2 = as.integer(opt("--c2-per-cell", "1")), kinds = opt("--node-kinds"), part = as.integer(opt("--part", "1")), of = as.integer(opt("--of", "1")),
       out = opt("--out"), eval_only = "--eval-only" %in% a, tag = opt("--tag", ""), rows = opt("--rows-file"))
}
# The files the next reading needs (audit 7): the data sets to ask the node script about, the rows for the next reading, and for the second half one rows file per kind of the stored side's node. `x`: the rows table of this reading.
kl2f_rc_next_files <- function(x, out, stem, study) {   # L2D_C.F4_fix2: study, for the relative paths of the index (N2)
  w <- function(v, f) { if (length(v)) writeLines(v, f); length(v) }
  ck <- x[x$item == "C1" & grepl("^KINDS", x$verdict), , drop = FALSE]; co <- x[x$item == "C1" & grepl("^OPEN", x$verdict), , drop = FALSE]
  n1 <- w(ck$dataset_id, file.path(out, paste0(stem, "_rows_kinds.txt")))
  w(co$dataset_id, file.path(out, paste0(stem, "_rows_open.txt")))   # all the open rows of this reading in one file: the reading `--tag second` names them whatever kinds they have
  w(sort(unique(c(ck$node_new, ck$node_old, co$node_new, co$node_old)[!is.na(c(ck$node_new, ck$node_old, co$node_new, co$node_old))]), method = "radix"), file.path(out, paste0(stem, "_nodes.txt")))
  if (nrow(co)) {
    idx <- list()
    for (k in sort(unique(co$kind_old), method = "radix")) {
      f <- file.path(out, sprintf("%s_second_%s.txt", stem, gsub("[^A-Za-z0-9]+", "_", k))); ids <- co$dataset_id[co$kind_old == k]
      writeLines(ids, f); idx[[length(idx) + 1L]] <- data.frame(kind = k, rows_file = kl2f_rel(study, f), n = length(ids), stringsAsFactors = FALSE)   # L2D_C.F4_fix2: relative to the study folder (N2)
    }
    kn_run2_write_tsv(do.call(rbind, idx), file.path(out, paste0(stem, "_second_index.tsv")))
  }
  c(kinds = n1, open = nrow(co))
}
kl2f_rc_main <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop("refused: --supersede / --force is not an option of a stage-C script", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("refused: KN_SUPERSEDE is set; a stage-C label is never overwritten", call. = FALSE)
  study <- Sys.getenv("KN_STUDY"); A <- kl2f_rc_args(argv)
  if (is.null(A$l2d) || is.null(A$units)) stop("--l2d-root and --units-table are required", call. = FALSE)
  if (!kl2f_label_ok(basename(sub("/+$", "", A$l2d)))) stop(sprintf("refused: %s is not a stage-C label folder", A$l2d), call. = FALSE)
  if (!(A$slot %in% c("first", "all")) || is.na(A$part) || is.na(A$of) || A$part < 1L || A$part > A$of) stop("--slot is first or all; --part K --of N with 1 <= K <= N", call. = FALSE)
  if (!(A$tag %in% c("", "kinds", "second"))) stop("--tag is kinds or second", call. = FALSE)
  if (nzchar(A$tag) && is.null(A$rows)) stop("--tag kinds and --tag second read only the rows named by --rows-file", call. = FALSE)
  if (nzchar(A$tag) && is.null(A$kinds)) stop(sprintf("--tag %s needs --node-kinds (the kinds of the nodes)", A$tag), call. = FALSE)   # L2D_C.F4_fix2
  if (A$eval_only && (is.null(A$rows) || nzchar(A$tag))) stop("--eval-only evaluates only the rows named by --rows-file (and takes no --tag)", call. = FALSE)
  if (!is.null(A$rows) && A$eval_only && (A$part != 1L || A$of != 1L)) stop("--eval-only names its rows itself: no --part and --of", call. = FALSE)   # L2D_C.F4_fix2: a tagged reading may carry --part and --of (S2: its name), --eval-only may not
  root <- kl2f_abs(A$l2d, study); out <- kl2f_abs(A$out, study) %||% file.path(root, "tables")
  protocol_n <- kl2f_protocol_check(root, study, "refcheck")
  kn_run2_assert_guard()
  units <- kl2f_read_task_table(kl2f_abs(A$units, study))
  if (A$slot == "first") units <- units[units$stage == "timing", , drop = FALSE]
  all_u <- units                                                  # the whole slot: C2's data sets and the bound
  if (!is.null(A$rows)) {
    ids <- trimws(readLines(kl2f_abs(A$rows, study), warn = FALSE)); ids <- ids[nzchar(ids)]
    if (!length(ids) || !all(ids %in% units$dataset_id)) stop(sprintf("--rows-file names %d data set(s) that are not rows of the %s slot of the units table (or none)", sum(!(ids %in% units$dataset_id)), A$slot), call. = FALSE)
    units <- units[units$dataset_id %in% ids, , drop = FALSE]
    # L2D_C.F4_fix2 (begin; S2: --part K --of N names the reading; every row must be a row of part K of the slot, so that the readings of several parts cannot be mixed up)
    pops_all <- sort(unique(all_u$population_id), method = "radix"); in_part <- (((match(units$population_id, pops_all) - 1L) %% A$of) + 1L) == A$part
    if (any(!in_part)) stop(sprintf("--rows-file names %d data set(s) that are not rows of part %d of %d (first: %s)", sum(!in_part), A$part, A$of, units$dataset_id[!in_part][1L]), call. = FALSE)
    # L2D_C.F4_fix2 (end)
  } else {
    pops_all <- sort(unique(units$population_id), method = "radix")
    units <- units[units$population_id %in% pops_all[((seq_along(pops_all) - 1L) %% A$of) + 1L == A$part], , drop = FALSE]
  }
  kinds <- if (!is.null(A$kinds)) kl2f_read_plain_tsv(kl2f_abs(A$kinds, study), c("node", "kind")) else NULL
  all_u$h <- .kl2f_hash(paste0("karst_next|l2d|cpl_fc|c2|", all_u$condition_id, "|", all_u$generator, "|", all_u$dataset_id))
  c2_ids <- unlist(lapply(split(all_u, paste(all_u$condition_id, all_u$generator)), function(z) head(z$dataset_id[order(z$h, method = "radix")], A$c2)))
  stem <- sprintf("l2d_cpl_fc_refcheck_%s_%d_of_%d%s", A$slot, A$part, A$of, if (nzchar(A$tag)) paste0("_", A$tag) else "")
  if (A$eval_only) {                                     # C1's second half: only the evaluation of the landscape at the reference set, no forecast, only the named rows
    dir.create(file.path(root, "fc_check", "c1_eval"), recursive = TRUE, showWarnings = FALSE)
    for (i in seq_len(nrow(units))) {
      d <- units$dataset_id[i]; rate <- units$rate_id[i]; kn_run2_assert_guard()
      ef <- file.path(root, "fc_check", "c1_eval", paste0(d, "__eval.rds")); if (file.exists(ef)) stop(sprintf("refused: %s exists (an evaluation is never overwritten)", ef), call. = FALSE)
      pop <- readRDS(file.path(root, "populations", units$generator[i], paste0(units$population_id[i], ".rds"))); target <- readRDS(kl2f_target_file(root, rate, d))
      style <- rv_grf_style(units$generator[i]); K <- kn_run2_stt_parse_karyotypes(target$U); storage.mode(K) <- "integer"
      rs <- data.frame(karyotype = target$U, fitness = as.numeric(rv_landscape_parts(pop$landscape, K, style)$fitness), viable = kn_run2_viable(K, pop$landscape, units$generator[i]), stringsAsFactors = FALSE)
      kn_run2_atomic_rds(list(dataset_id = d, node = Sys.info()[["nodename"]], ref_set = rs), ef)
    }
    writeLines(Sys.info()[["nodename"]], file.path(root, "fc_check", "c1_eval", paste0("node_", gsub("[^A-Za-z0-9._-]", "_", Sys.info()[["nodename"]]), ".txt")))   # L2D_C.F4_fix2: the node this evaluation ran on, for the look-up step of the commands (N1)
    cat(sprintf("evaluated %d data set(s) on node %s\n", nrow(units), Sys.info()[["nodename"]])); return(invisible(0L))
  }
  rows <- list(); miss <- character(0)   # L2D_C.F4_fix2: nodes that are not in the kinds file (N1)
  add <- function(item, d, pass, verdict, differ = "", node_new = NA_character_, node_old = NA_character_, size = NA_real_, usable = TRUE, kind_new = NA_character_, kind_old = NA_character_)
    rows[[length(rows) + 1L]] <<- data.frame(item = item, dataset_id = d, pass = pass, verdict = verdict, differ = paste(differ, collapse = ","), node_new = node_new, node_old = node_old, kind_new = kind_new, kind_old = kind_old, size = size, usable = usable, stringsAsFactors = FALSE)
  for (p in unique(units$population_id)) {
    u <- units[units$population_id == p, , drop = FALSE]
    pop_file <- file.path(root, "populations", u$generator[1L], paste0(p, ".rds")); kn_run2_assert_guard()
    pop <- if (file.exists(pop_file)) readRDS(pop_file) else NULL
    for (i in seq_len(nrow(u))) {
      d <- u$dataset_id[i]; rate <- u$rate_id[i]
      ds_file <- file.path(root, "datasets", u$generator[i], paste0(d, ".rds")); kn_run2_assert_guard()
      ds <- if (file.exists(ds_file)) readRDS(ds_file) else NULL
      if (is.null(ds)) { add("C4", d, FALSE, "STOP: the data set file is missing", usable = NA); next }
      # note 6: C1, C3 and C4 are asked of every USABLE data set; a data set with a training day without cells has no T and no truth object (audit 14)
      if (is.null(ds$counts)) { add("C4", d, TRUE, "not usable: a training day has no cells (no T is asked for)", usable = FALSE); next }
      tinfo <- kl2f_info(root, "ref_true_landscape", rate, kn_run2_fc_id(d, "ref_true_landscape", "both", "none"))
      tfile <- kl2f_target_file(root, rate, d)
      c4 <- kl2f_rc_c4(tinfo, file.exists(tfile)); add("C4", d, !length(c4), if (!length(c4)) "ok" else "STOP: reference not usable", c4)
      if (length(c4) || is.null(pop)) { if (is.null(pop)) add("C3", d, FALSE, "STOP: the population file is missing"); next }
      target <- readRDS(tfile)
      c3 <- kl2f_rc_c3(target, ds, pop); add("C3", d, !length(c3), if (!length(c3)) "ok" else "STOP: the target record differs", c3)
      # the truth object of stage C: <label>/truths/<generator>/<data set id>__truth.rds (R/kn_l2d_cpl_truth_task_Ver2.R); the record is list(dataset_id, row_id, status, message, truth = <object>, ...): the node table lies in $truth$nodes (audit 1)
      tf <- file.path(root, "truths", u$generator[i], paste0(d, "__truth.rds")); kn_run2_assert_guard()
      if (!file.exists(tf)) { add("C1", d, FALSE, "STOP: the truth object is missing"); next }
      rec <- readRDS(tf); tr <- rec$truth
      if (is.null(tr) || !identical(as.character(rec$status), "ok") || is.null(tr$nodes)) { add("C1", d, FALSE, "STOP: the truth record holds no usable truth object (its status is not ok, or the object or its node table is missing)"); next }
      nodes <- tr$nodes
      c1 <- kl2f_rc_c1(target$ref_set, nodes)
      nn <- tinfo$node; no <- kn_run2_record_value(kn_run2_read_record(paste0(tf, ".run.tsv")), "node")
      # L2D_C.F4_fix2 (begin; N1: a node that is not in the kinds file at all is to be looked up, not a node of another kind: the reading stops before it writes its table)
      if (!c1$same && !is.null(kinds)) { m_ <- kl2f_nodes_missing(kinds, c(nn, no)); if (length(m_)) { miss <- union(miss, m_); next } }
      # L2D_C.F4_fix2 (end)
      kn_ <- kl2f_kind_of(kinds, nn); ko <- kl2f_kind_of(kinds, no)
      v1 <- if (c1$same) "ok" else if (is.null(kinds)) "KINDS: a difference; the kinds of the two nodes are needed (hpc/l2d_form_nodekinds.sh on the node names of the _nodes.txt file)" else if (is.na(kn_) || is.na(ko)) "STOP: the kind of a node cannot be found (a node that Slurm no longer knows is `unknown`)"
            else if (identical(kn_, ko)) "STOP: the same kind of node and a difference" else "OPEN: evaluate again on the stored side's kind (--eval-only)"
      pass1 <- c1$same
      ef <- file.path(root, "fc_check", "c1_eval", paste0(d, "__eval.rds"))                  # the node rule, second half: the evaluation of the landscape only, made on a node of the stored side's kind
      if (!c1$same && grepl("^OPEN", v1) && file.exists(ef)) {
        e <- readRDS(ef); c1b <- kl2f_rc_c1(e$ref_set, nodes)
        # L2D_C.F4_fix2 (begin; N1: the node of the evaluation is a node of the commands' own choosing (--constraint names a kind, not a node): look it up if it is not in the kinds file; the two STOP texts say what is wrong)
        m_ <- kl2f_nodes_missing(kinds, e$node); if (length(m_)) { miss <- union(miss, m_); next }
        ke_ <- kl2f_kind_of(kinds, e$node)
        if (is.na(ke_)) v1 <- "STOP: the kind of the evaluation's node cannot be found (it is `unknown`: Slurm no longer knows the node)"
        else if (!identical(ke_, ko)) v1 <- sprintf("STOP: the evaluation ran on a node of kind %s, not of the stored side's kind %s", ke_, ko)
        else if (c1b$same) { pass1 <- TRUE; v1 <- sprintf("ok after the evaluation on a node of the stored side's kind; the size of the first difference: %g", c1$size) }
        else v1 <- "STOP: different on a node of the stored side's kind too"
        # L2D_C.F4_fix2 (end)
      }
      add("C1", d, pass1, v1, if (!c1$same) sprintf("%d karyotypes, largest difference %g", c1$n, c1$size), nn, no, c1$size, kind_new = kn_, kind_old = ko)
      if (d %in% c2_ids) { c2 <- kl2f_rc_c2(pop$landscape, target$ref_set, rv_grf_style(u$generator[i])); add("C2", d, c2$same, if (c2$same) "ok" else "STOP: the reference implementation differs", if (!c2$same) sprintf("largest relative difference %g", c2$size), size = c2$size) }
    }
    # the draw of a day is the same at all three depths: the deepest draw of a target day agrees across the data sets of one population (a reading of the whole part only)
    if (is.null(A$rows)) {
      ds_all <- Filter(Negate(is.null), lapply(u$dataset_id, function(d) { kn_run2_assert_guard(); f <- file.path(root, "datasets", u$generator[1L], paste0(d, ".rds")); if (file.exists(f)) readRDS(f) else NULL }))
      ds_all <- Filter(function(x) !is.null(x$counts), ds_all)
      days <- unique(unlist(lapply(ds_all, function(x) names(x$targets))))
      same_depth <- all(vapply(days, function(k) { y <- lapply(ds_all, function(x) { z <- x$targets[[k]]; if (is.null(z)) NULL else z[[length(z)]] }); y <- Filter(Negate(is.null), y); length(y) < 2L || all(vapply(y[-1L], identical, NA, y[[1L]])) }, NA))
      add("C3", paste0("population:", p), same_depth, if (same_depth) "ok" else "STOP: the draw of a day differs between depths", if (!same_depth) "draw at three depths")
    }
  }
  dir.create(out, recursive = TRUE, showWarnings = FALSE)   # L2D_C.F4_fix2: before the look-up stop, which writes a file of its own
  # L2D_C.F4_fix2 (begin; N1: nodes that are not in the kinds file: write them, say which command is next, exit 10; nothing of this reading's table or index files is written)
  if (length(miss)) return(invisible(kl2f_nodes_missing_report(miss, file.path(out, paste0(stem, "_nodes_missing.txt")), kl2f_abs(A$kinds, study), study, sprintf("the C1 readings of %s", stem))))
  # L2D_C.F4_fix2 (end)
  x <- do.call(rbind, rows)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(out, paste0(stem, ".tsv"))
  if (file.exists(f)) stop(sprintf("refused: %s exists (a reading is never overwritten: its first differences would be lost; use --tag kinds or --tag second for a later reading)", f), call. = FALSE)
  kn_run2_write_tsv(x, f)
  s <- stats::aggregate(list(n = rep(1L, nrow(x)), n_pass = as.integer(x$pass)), list(item = x$item), sum)
  kn_run2_write_tsv(s, file.path(out, paste0(stem, "_summary.tsv")))
  for (i in seq_len(nrow(s))) cat(sprintf("%s: %d row(s), %d pass\n", s$item[i], s$n[i], s$n_pass[i]))
  nx <- kl2f_rc_next_files(x, out, stem, study)   # L2D_C.F4_fix2
  n1 <- sum(x$item == "C1"); bound <- kl2f_node_bound(nrow(all_u))
  cat(sprintf("node rule: %d C1 row(s) need the kinds of their nodes, %d need the evaluation on the stored side's kind (bound for the whole %s slot: floor(%d%% of %d T) = %d, all parts together; the score script's --refcheck-collect holds it); protocol files compared: %d\n",
              nx[["kinds"]], nx[["open"]], A$slot, KL2F$node_rerun_pct, nrow(all_u), bound, protocol_n))
  stops <- !x$pass & !grepl("^(KINDS|OPEN)", x$verdict)
  if (any(stops)) { cat(sprintf("STOP S-CF: %d check row(s) not passed: %s\n", sum(stops), paste(unique(x$verdict[stops]), collapse = " | "))); return(invisible(1L)) }
  if (nx[["open"]] > bound) { cat("STOP S-CF: more reruns than the bound of the node rule (floor of 2% of the T of the slot)\n"); return(invisible(1L)) }
  if (any(!x$pass)) cat(sprintf("%d row(s) go on to the next reading (see the files %s_*): not a pass yet, not a stop\n", sum(!x$pass), stem))
  invisible(0L)
}
# L2D_C.F4_fix (end)
local({
  if (!is.na(this) && identical(basename(this), "kn_l2d_cpl_fc_refcheck_Ver3.R")) {   # L2D_C.F4_fix   # L2D_C.F4_fix2
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kl2f_rc_main(argv), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_cpl_fc_refcheck: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
