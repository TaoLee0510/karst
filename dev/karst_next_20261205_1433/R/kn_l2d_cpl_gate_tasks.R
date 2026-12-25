# L2d, stage C, step C.7t: the task tables of the old-path gate and of the law gate, made through the split guard.
# (design/D2d_COUPLING_r2.md 11.0 and 11.1; the gates are R/kn_l2d_cpl_gate_old_Ver2.R and R/kn_l2d_cpl_gate_law.R.)
#
#   Rscript R/kn_l2d_cpl_gate_tasks.R --out DIR [--pop-root REL] [--design-dir DIR]
#                                     [--stage-c-populations REL.tsv --stage-c-pop-root REL]
#
#   --out DIR                 new folder (created; the script refuses if one of its three files exists): gate_tasks.tsv, gate_landscapes.tsv (only with
#                             --stage-c-populations) and gate_tasks_manifest.tsv. Relative to the working folder, which is the study folder (KN_DIR) on RED.
#   --pop-root REL            where the design's stored development populations are: <REL>/<generator>/<population_id>.rds with <file>.run.tsv beside it
#                             (the layout of R/kn_population_task.R: <KN_OUT>/populations/...). Default results/populations (KN_OUT is <KN_DIR>/results).
#   --design-dir DIR          the folder of the four design tables (default <KN_STUDY>/design/tables); for tests on synthetic tables.
#   --stage-c-populations     (optional) the population table of a stage-C label (columns population_id, generator, landscape_id, split) and
#   --stage-c-pop-root        its population folder (<REL>/<generator>/<population_id>.rds): the law gate's table of production landscapes.
# Every path in the tables is relative to the study folder (the working folder of the gates' job). No absolute path is written.
#
# What it makes
#   gate_tasks.tsv       columns check, task_id, condition_id, landscape_id, split, file: the input `--tasks` of R/kn_l2d_cpl_gate_old_Ver2.R.
#                        Eight `landscape` rows (one per condition of 11.0) and two `population` rows (`MG-J3-P4-g` at lit2, one per simulator).
#                        `file` of a landscape row is the stored development population of that landscape (a population file carries its landscape in the field
#                        `landscape`; the design stores no landscape object of its own, the gate reads either).
#   gate_landscapes.tsv  columns task_id, landscape_id, split, file: the optional `--landscapes` of R/kn_l2d_cpl_gate_law.R (one stored population per
#                        development landscape of the stage-C table).
#   gate_tasks_manifest.tsv  item, value, sha256: version, this script's hash, the rule, the design tables' hashes, the number of candidates per condition,
#                        both tables' rows and hashes.
#
# The guard. landscapes.tsv and populations.tsv are read ONLY through kn_split_guard_start() (development rows; a row that names a sealed id, in any of the four
# design tables, is refused by the guard). The two other design tables are read by the guard's own lookup only. No id of a sealed population or landscape is
# ever formed here, no sealed file is looked for. This script prints counts only.
#
# The selection rule (one development base seed per condition; deterministic; no absolute path in any key)
#   candidates  the development landscapes of the condition (landscapes.tsv, development rows) that have a development population in populations.tsv; for
#               `MG-J3-P4-g` only those that have a development population at the rate lit2 for BOTH simulators (abm_karst and abm_alfak): 11.0 re-runs one
#               stored population per simulator;
#   key         "cpl|gate_tasks|<condition id>|S<base seed>"; its rank is the SHA-256 (hexadecimal text) of that key;
#   choice      the candidate with the smallest rank. It does not depend on the row order of the design tables. If its stored file is absent the script refuses
#               and names every absent file (no later candidate takes its place: a missing file is a fact the main session must see).
#   population  for a landscape: the development population of that landscape in the order abm_karst before abm_alfak, rate lit2 before any other, then by
#               rate id and population id. For `MG-J3-P4-g`: the lit2 row of each simulator.
# The conditions are those of 11.0: the four wave-field controls G-w0p2, G-w0p4, G-w0p8, G-w1p6, MG-J3-P4-g, MG-J3-global, MD-J3P4g-chr-x2, MD-G0p8-iso-x2.

KN_GT <- list(
  version = "L2d stage C gate tasks (step C.7t; design/D2d_COUPLING_r2.md 11.0, 11.1)",
  conditions = c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6", "MG-J3-P4-g", "MG-J3-global", "MD-J3P4g-chr-x2", "MD-G0p8-iso-x2"),
  population_condition = "MG-J3-P4-g", rate_id = "lit2", generators = c("abm_karst", "abm_alfak"),
  key_prefix = "cpl|gate_tasks",
  landscape_cols = c("landscape_id", "condition_id", "base_seed", "split"),
  population_cols = c("population_id", "generator", "landscape_id", "rate_id", "split"),
  stage_c_cols = c("population_id", "generator", "landscape_id", "split"),
  design_tables = c("landscapes.tsv", "populations.tsv", "datasets.tsv", "datasets_bias.tsv"),
  out_files = c(tasks = "gate_tasks.tsv", landscapes = "gate_landscapes.tsv", manifest = "gate_tasks_manifest.tsv"),
  default_pop_root = "results/populations"
)

.kn_gt_sha <- function(path) digest::digest(file = path, algo = "sha256", serialize = FALSE)
.kn_gt_rank <- function(key) digest::digest(key, algo = "sha256", serialize = FALSE)
.kn_gt_key <- function(condition_id, base_seed) sprintf("%s|%s|S%d", KN_GT$key_prefix, condition_id, as.integer(base_seed))

# a path under the study: relative, only [A-Za-z0-9_./-], no "..", not absolute
.kn_gt_check_rel <- function(x, what) {
  if (!is.character(x) || length(x) != 1L || is.na(x) || !nzchar(x) || !grepl("^[A-Za-z0-9_./-]+$", x) || startsWith(x, "/") || grepl("..", x, fixed = TRUE))
    stop(what, " must be a relative path under the study folder (only A-Z a-z 0-9 _ . / - and no ..): refused", call. = FALSE)
  sub("/+$", "", x)
}
.kn_gt_need_cols <- function(x, cols, what) {
  miss <- setdiff(cols, names(x))
  if (length(miss)) stop(what, " lacks the column(s): ", paste(miss, collapse = ", "), call. = FALSE)
}

# ---- 1. the design tables, development rows only, through the guard ----------------------------------------------------------------------------------
kn_gt_read_design <- function(design_dir = NULL) {
  tabs <- if (is.null(design_dir)) file.path(Sys.getenv("KN_STUDY"), "design", "tables") else design_dir
  td <- if (is.null(design_dir)) NULL else design_dir
  landscapes <- kn_split_guard_start(file.path(tabs, "landscapes.tsv"), tables_dir = td)
  populations <- kn_split_guard_start(file.path(tabs, "populations.tsv"), tables_dir = td)
  .kn_gt_need_cols(landscapes, KN_GT$landscape_cols, "landscapes.tsv")
  .kn_gt_need_cols(populations, KN_GT$population_cols, "populations.tsv")
  if (anyDuplicated(landscapes$landscape_id)) stop("landscapes.tsv: a landscape id occurs twice among the development rows", call. = FALSE)
  if (anyDuplicated(populations$population_id)) stop("populations.tsv: a population id occurs twice among the development rows", call. = FALSE)
  list(landscapes = landscapes, populations = populations, tables_dir = tabs)
}

# ---- 2. the choice of one development base seed per condition --------------------------------------------------------------------------------------------
.kn_gt_pop_order <- function(p) {       # a stage-C table has no rate column: then the order is the simulator, then the population id
  rate <- if ("rate_id" %in% names(p)) p$rate_id else rep("", nrow(p))
  p[order(match(p$generator, KN_GT$generators, nomatch = length(KN_GT$generators) + 1L), rate != KN_GT$rate_id, rate, p$population_id), , drop = FALSE]
}

# Returns list(landscape = one row, n_dev, n_cand). Stops when the condition has no landscape or no candidate.
kn_gt_select <- function(design, condition_id) {
  ls <- design$landscapes[design$landscapes$condition_id == condition_id, , drop = FALSE]
  if (!nrow(ls)) stop(sprintf("condition %s has no development landscape in landscapes.tsv", condition_id), call. = FALSE)
  if (any(is.na(suppressWarnings(as.integer(ls$base_seed))) | as.numeric(ls$base_seed) != as.integer(ls$base_seed)))
    stop(sprintf("condition %s: a base seed is not an integer", condition_id), call. = FALSE)
  pops <- design$populations
  ok <- vapply(ls$landscape_id, function(lid) {
    p <- pops[pops$landscape_id == lid, , drop = FALSE]
    if (identical(condition_id, KN_GT$population_condition))
      all(vapply(KN_GT$generators, function(g) any(p$generator == g & p$rate_id == KN_GT$rate_id), NA))
    else nrow(p) > 0L
  }, NA)
  cand <- ls[ok, , drop = FALSE]
  if (!nrow(cand)) stop(sprintf("condition %s: none of its %d development landscape(s) has a development population%s", condition_id, nrow(ls),
                                if (identical(condition_id, KN_GT$population_condition)) sprintf(" at %s for both simulators", KN_GT$rate_id) else ""), call. = FALSE)
  cand$key <- .kn_gt_key(condition_id, cand$base_seed)
  cand$rank <- vapply(cand$key, .kn_gt_rank, "", USE.NAMES = FALSE)
  cand <- cand[order(cand$rank), , drop = FALSE]
  list(landscape = cand[1L, , drop = FALSE], n_dev = nrow(ls), n_cand = nrow(cand))
}

.kn_gt_pop_file <- function(pop_root, generator, population_id) file.path(pop_root, generator, paste0(population_id, ".rds"))

# ---- 3. the two tables --------------------------------------------------------------------------------------------------------------------------------------
# Returns list(tasks, selection (a counts table), files) ; `files` = every relative path the tasks table holds.
kn_gt_make_tasks <- function(design, pop_root) {
  rows <- list(); counts <- list()
  for (cn in KN_GT$conditions) {
    s <- kn_gt_select(design, cn)
    lid <- s$landscape$landscape_id
    p <- design$populations[design$populations$landscape_id == lid, , drop = FALSE]
    pp <- .kn_gt_pop_order(p)[1L, , drop = FALSE]
    rows[[length(rows) + 1L]] <- data.frame(check = "landscape", task_id = paste0("L_", cn), condition_id = cn, landscape_id = lid, split = "development",
                                            file = .kn_gt_pop_file(pop_root, pp$generator, pp$population_id), stringsAsFactors = FALSE)
    counts[[cn]] <- c(n_dev = s$n_dev, n_cand = s$n_cand)
    if (identical(cn, KN_GT$population_condition)) for (g in KN_GT$generators) {
      pg <- p[p$generator == g & p$rate_id == KN_GT$rate_id, , drop = FALSE]
      pg <- pg[order(pg$population_id), , drop = FALSE][1L, , drop = FALSE]
      rows[[length(rows) + 1L]] <- data.frame(check = "population", task_id = paste0("P_", g), condition_id = cn, landscape_id = lid, split = "development",
                                              file = .kn_gt_pop_file(pop_root, g, pg$population_id), stringsAsFactors = FALSE)
    }
  }
  tasks <- do.call(rbind, rows); rownames(tasks) <- NULL
  list(tasks = tasks, counts = do.call(rbind, counts))
}

# The stage-C table of production landscapes for the law gate: one stored development population per development landscape of the label's population table.
kn_gt_make_landscapes <- function(pop_table, pop_root, tables_dir = NULL) {
  p <- kn_split_guard_start(pop_table, tables_dir = tables_dir)
  .kn_gt_need_cols(p, KN_GT$stage_c_cols, basename(pop_table))
  if (!nrow(p)) stop(basename(pop_table), " has no development row", call. = FALSE)
  if (anyDuplicated(p$population_id)) stop(basename(pop_table), ": a population id occurs twice among the development rows", call. = FALSE)
  out <- lapply(sort(unique(p$landscape_id)), function(lid) {
    q <- .kn_gt_pop_order(p[p$landscape_id == lid, , drop = FALSE])[1L, , drop = FALSE]
    data.frame(task_id = paste0("C_", lid), landscape_id = lid, split = "development", file = .kn_gt_pop_file(pop_root, q$generator, q$population_id), stringsAsFactors = FALSE)
  })
  x <- do.call(rbind, out); rownames(x) <- NULL; x
}

# Every stored file must exist with its completed run record; stops naming ALL that are absent.
kn_gt_check_files <- function(files, study) {
  kn_assert_dev_path(files)                                  # the guard: no path names a sealed id
  need <- c(files, paste0(files, ".run.tsv"))
  absent <- need[!file.exists(file.path(study, need))]
  if (length(absent)) stop("a stored file is absent (", length(absent), "): ", paste(absent, collapse = "; "), call. = FALSE)
  invisible(TRUE)
}

# ---- 4. the whole job ---------------------------------------------------------------------------------------------------------------------------------------
kn_gt_run <- function(out, study, pop_root = KN_GT$default_pop_root, design_dir = NULL, stage_c_populations = NULL, stage_c_pop_root = NULL, self = NULL) {
  pop_root <- .kn_gt_check_rel(pop_root, "--pop-root")
  if (!is.null(stage_c_populations) != !is.null(stage_c_pop_root)) stop("--stage-c-populations and --stage-c-pop-root go together", call. = FALSE)
  if (!is.null(stage_c_populations)) { stage_c_populations <- .kn_gt_check_rel(stage_c_populations, "--stage-c-populations"); stage_c_pop_root <- .kn_gt_check_rel(stage_c_pop_root, "--stage-c-pop-root") }
  paths <- file.path(out, KN_GT$out_files)
  if (any(file.exists(paths))) stop("refused: an output file exists in ", out, " (nothing is overwritten)", call. = FALSE)
  if (!dir.exists(file.path(study, pop_root))) stop("the population root is absent: ", pop_root, call. = FALSE)
  design <- kn_gt_read_design(design_dir)
  mk <- kn_gt_make_tasks(design, pop_root)
  kn_gt_check_files(mk$tasks$file, study)
  lands <- NULL
  if (!is.null(stage_c_populations)) {
    if (!file.exists(file.path(study, stage_c_populations))) stop("the stage-C population table is absent: ", stage_c_populations, call. = FALSE)
    lands <- kn_gt_make_landscapes(file.path(study, stage_c_populations), stage_c_pop_root, tables_dir = if (is.null(design_dir)) NULL else design_dir)
    kn_gt_check_files(lands$file, study)
  }
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  utils::write.table(mk$tasks, paths[1L], sep = "\t", quote = FALSE, row.names = FALSE)
  if (!is.null(lands)) utils::write.table(lands, paths[2L], sep = "\t", quote = FALSE, row.names = FALSE)
  dsha <- vapply(KN_GT$design_tables, function(f) .kn_gt_sha(file.path(design$tables_dir, f)), "")
  man <- data.frame(item = c("version", "script", "rule", paste0("design/", KN_GT$design_tables), paste0("candidates/", rownames(mk$counts)), "pop_root",
                             "gate_tasks.tsv rows", "gate_landscapes.tsv rows"),
                    value = c(KN_GT$version, if (is.null(self)) NA_character_ else basename(self), "smallest SHA-256 of cpl|gate_tasks|<condition>|S<base seed> among the candidates",
                              rep("", length(dsha)), sprintf("%d of %d", mk$counts[, "n_cand"], mk$counts[, "n_dev"]), pop_root,
                              as.character(nrow(mk$tasks)), if (is.null(lands)) "0" else as.character(nrow(lands))),
                    sha256 = c("", if (is.null(self)) "" else .kn_gt_sha(self), "", unname(dsha), rep("", nrow(mk$counts)), "", .kn_gt_sha(paths[1L]),
                               if (is.null(lands)) "" else .kn_gt_sha(paths[2L])),
                    stringsAsFactors = FALSE)
  utils::write.table(man, paths[3L], sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("kn_l2d_cpl_gate_tasks: %d conditions; candidates per condition %d to %d; gate_tasks.tsv %d rows (%d landscape, %d population) sha256 %s; gate_landscapes.tsv %s\n",
              nrow(mk$counts), min(mk$counts[, "n_cand"]), max(mk$counts[, "n_cand"]), nrow(mk$tasks), sum(mk$tasks$check == "landscape"), sum(mk$tasks$check == "population"),
              .kn_gt_sha(paths[1L]), if (is.null(lands)) "not made" else sprintf("%d rows sha256 %s", nrow(lands), .kn_gt_sha(paths[2L]))))
  invisible(list(tasks = mk$tasks, landscapes = lands, manifest = man, counts = mk$counts))
}

# ---- 5. the script ------------------------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L && !interactive()) {
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(name, default = NULL) { i <- match(paste0("--", name), args); if (is.na(i) || i == length(args)) default else args[i + 1L] }
  known <- c("--out", "--pop-root", "--design-dir", "--stage-c-populations", "--stage-c-pop-root")
  flags <- args[startsWith(args, "--")]
  if (length(setdiff(flags, known))) stop("unknown option(s): ", paste(setdiff(flags, known), collapse = " "), call. = FALSE)
  self <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  study <- Sys.getenv("KN_STUDY", "")
  if (!nzchar(study)) study <- normalizePath(file.path(dirname(self), ".."), mustWork = TRUE)
  study <- normalizePath(study, mustWork = TRUE)
  out <- opt("out"); if (is.null(out)) stop("usage: --out DIR [--pop-root REL] [--design-dir DIR] [--stage-c-populations REL.tsv --stage-c-pop-root REL]", call. = FALSE)
  Sys.setenv(KN_STUDY = study)
  source(file.path(study, "R", "kn_split_guard.R"))
  setwd(study)
  invisible(kn_gt_run(out, study, pop_root = opt("pop-root", KN_GT$default_pop_root), design_dir = opt("design-dir"),
                      stage_c_populations = opt("stage-c-populations"), stage_c_pop_root = opt("stage-c-pop-root"), self = file.path(study, "R", "kn_l2d_cpl_gate_tasks.R")))
}
