# c8_common.R -- shared header of the C8 qualification scripts (brief C8; DESIGN 4.1, 8.2, 9, 11; DEFINITION 9). Truth only.
# Source it first. It installs the strict guard (through R/kn_task_common.R), loads the simulators' landscape code, R/kn_qualify.R,
# R/kn_rules_v4.R and R/kn_pilot_lib.R, and defines the small helpers the C8 scripts share. No file of the population or data-set
# code hash is changed: everything C8 adds lives in scripts/c8/.
#
# Environment: KN_STUDY (the study folder; default: two levels above this file), KN_OUT (results root; default <study>/results_local),
# RVSIM_LIB (default build/lib_rvsim_kn_V4, the library of the production populations), KN_EXTRA_ALLOWED (more read roots, ':'-separated).
# The development half only: file lists are built from the design tables' split == "development" rows. No directory of results is
# listed, so a sealed result file is never named, let alone opened.
this_file <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
if (!nzchar(Sys.getenv("KN_STUDY", ""))) Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this_file), "..", "..")))
if (!nzchar(Sys.getenv("RVSIM_LIB", ""))) {
  v4 <- file.path(Sys.getenv("KN_STUDY"), "build", "lib_rvsim_kn_V4")
  if (dir.exists(v4)) Sys.setenv(RVSIM_LIB = v4)
}
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))
source(file.path(KN_STUDY, "R", "kn_qualify.R"))
source(file.path(KN_STUDY, "R", "kn_pilot_lib.R"))
source(file.path(KN_STUDY, "R", "kn_rules_v4.R"))

C8 <- list(
  tables = file.path(KN_STUDY, "design", "tables"),
  card = file.path(KN_STUDY, "cards", "salehi_timepoint_summary.tsv"),
  main_rates = paste0("lit", 1:4), control_rate = "r1",
  # Q1-Q3 inputs (PLAN 7.5, DEFINITION 9.8): the four single-wavelength controls, the main patchy conditions, the rows shown beside
  controls = c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6"),
  q3_heights = "MG-J3-P4-g", q3_equal = "MG-J3-P4-g-eqh",
  # Q4 and Q5 are judged at the reference design; the other designs' last training days are reported beside (DESIGN 9)
  ref_design = "T2-i2-d2"
)
C8$patchy <- c(outer(c("MG-J2", "MG-J3", "MG-J4"), c("P2-g", "P2-s", "P4-g", "P4-s", "P8-g", "P8-s"), paste, sep = "-"))
# patch level of each rule condition: the number after "P" in the id; only patch 2 and 4 are in the Q1 rule (PLAN 7.5)
C8$patch_level <- function(cid) suppressWarnings(as.integer(ifelse(grepl("-P[0-9]+-[gs]", cid), sub("^.*-P([0-9]+)-[gs].*$", "\\1", cid), NA)))
C8$patch_of <- stats::setNames(C8$patch_level(C8$patchy), C8$patchy)
C8$patch_of_rule <- C8$patch_of[C8$patch_of %in% c(2L, 4L)]
C8$beside <- c(stats::setNames(rep(list(c(2L, 4L, 8L)), 4L), c("MG-J2-global", "MG-J3-global", "MG-J4-global", C8$q3_equal)),
               lapply(stats::setNames(nm = names(C8$patch_of[C8$patch_of == 8L])), function(x) 8L))

c8_read <- function(name) { f <- file.path(C8$tables, name); h <- names(utils::read.delim(f, nrows = 1L)); utils::read.delim(f, stringsAsFactors = FALSE, colClasses = if ("population_id" %in% h) c(population_id = "character") else NA) }
c8_conditions <- function() utils::read.delim(file.path(C8$tables, "conditions.tsv"), stringsAsFactors = FALSE, colClasses = c(scale_value = "character"))
c8_params <- function() {
  if (!is.null(c8_opt("--intervals"))) return(list(I = as.numeric(strsplit(c8_opt("--intervals"), ",")[[1L]]), D = as.numeric(strsplit(c8_opt("--depths"), ",")[[1L]])))   # tests on the dry run (other intervals and depths)
  p <- utils::read.delim(file.path(C8$tables, "observation_params.tsv"), stringsAsFactors = FALSE)
  list(I = as.numeric(p$value[p$item %in% c("I1", "I2", "I3")]), D = as.numeric(p$value[p$item %in% c("D1", "D2", "D3")])) }

# ---- directories and atomic writes ---------------------------------------------------------------------------------------------
c8_out_dir <- function(default = file.path(KN_STUDY, "results", "qualification")) {
  a <- commandArgs(TRUE); i <- match("--out", a)
  d <- if (is.na(i)) default else a[i + 1L]
  dir.create(d, recursive = TRUE, showWarnings = FALSE); normalizePath(d)
}
c8_opt <- function(name, default = NULL) { a <- commandArgs(TRUE); i <- match(name, a); if (is.na(i)) default else a[i + 1L] }
c8_flag <- function(name) name %in% commandArgs(TRUE)
c8_cores <- function() { n <- as.integer(c8_opt("--cores", "2")); if (is.na(n) || n < 1L || n > 2L) stop("--cores must be 1 or 2 (at most 2 heavy R processes on the Mac)", call. = FALSE); n }
c8_write_tsv <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  invisible(file)
}
# runs fun over xs in at most `cores` forked workers, a failure stops the whole call (never counted as a missing item)
c8_map <- function(xs, fun, cores) {
  wrap <- function(x) tryCatch(list(ok = TRUE, value = fun(x)), error = function(e) list(ok = FALSE, msg = conditionMessage(e)))
  r <- if (cores > 1L) parallel::mclapply(xs, wrap, mc.cores = cores, mc.preschedule = FALSE, mc.set.seed = FALSE) else lapply(xs, wrap)
  bad <- !vapply(r, function(z) is.list(z) && isTRUE(z$ok), TRUE)
  if (any(bad)) stop(sum(bad), " task(s) failed, e.g. ", paste(utils::head(vapply(which(bad), function(i) if (is.list(r[[i]])) r[[i]]$msg else "worker killed", ""), 3L), collapse = " | "), call. = FALSE)
  lapply(r, `[[`, "value")
}

# ---- landscapes -------------------------------------------------------------------------------------------------------------
# An rv landscape object x (from kn_build_landscape) as a qualification landscape for a generator. Mixtures through the parts function
# (fitness and dominant component), the other families through rv_fitness (GRF style of the generator).
c8_qual_landscape <- function(x, landscape_id, generator) {
  st <- rv_grf_style(generator)
  if (identical(x$family, "M")) {
    kn_qual_from_parts(function(K) rv_landscape_parts(x, K, st), landscape_id, generator, gate = x$gate, J = x$J,
                       wavelengths = x$wavelengths, eta = x$eta, min_cn = x$min_cn, max_cn = x$max_cn)
  } else {
    kn_qual_landscape(function(K) rv_fitness(x, K, st), landscape_id, generator, n_chr = x$n_chr, min_cn = x$min_cn, max_cn = x$max_cn)
  }
}

# ---- development files ----------------------------------------------------------------------------------------------------
# The path of a result file from a task-table row. Only development rows are ever turned into paths.
# C8_ALLOW_SPLIT=calibration lets the self-tests run on the dry (calibration-seed) results; "sealed" is never allowed.
c8_splits_ok <- function() setdiff(c("development", Sys.getenv("C8_ALLOW_SPLIT", "")), c("", "sealed"))
c8_stop_if_sealed <- function(tab) if (any(!(tab$split %in% c8_splits_ok()))) stop("a row outside the development half reached C8 (", paste(utils::head(unique(tab$split[!(tab$split %in% c8_splits_ok())]), 3L), collapse = ","), "); the development half only", call. = FALSE)
c8_pop_file <- function(root, generator, population_id) file.path(root, generator, paste0(population_id, ".rds"))
c8_ds_file <- function(root, generator, dataset_id) file.path(root, generator, paste0(dataset_id, ".rds"))
# Counts of the sealed half from the tables (rows only; nothing of a result is read)
c8_sealed_counts <- function(tab) c(sealed_rows = sum(tab$split == "sealed"), development_rows = sum(tab$split == "development"))

# last training day of a design (DESIGN 9) = T0 + cutoff_offset of the design table (T2-i1: 11, T2-i2: 26, T2-i3: 70, S4-d2: 78 = 3 I_2, S8-d2: 182 = 7 I_2)
c8_designs <- function(dir = c8_opt("--tables-dir", C8$tables)) utils::read.delim(file.path(dir, "observation_designs.tsv"), stringsAsFactors = FALSE)
