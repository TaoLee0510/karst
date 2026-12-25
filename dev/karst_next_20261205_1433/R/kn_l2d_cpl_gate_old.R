# L2d, stage C, step C.3: the old-path gate (design/D2d_COUPLING_r2.md 11.0, requirement L5).
#
# Three exact tests; one differing bit fails; a failure is stop S-C2.
#   Landscapes  the fitness of stored landscape objects at the 45 karyotypes of the founder's neighbourhood and 5,000 karyotypes
#               of the region Omega_16, in both GRF styles: identical() between the study's own library and the patched one.
#   Parts       rv_landscape_parts_cpp() of the patched library on the same karyotypes: a list identical() to the study's own
#               (same names, same order, same values).
#   Populations each patched simulator reproduces one stored development population at every record day: identical() counts.
#
# Two libraries cannot be loaded into one R process (one package name), so the gate runs in three modes, in separate processes:
#   --mode values      --side old|new --home CODE_HOME --lib LIBRARY --tasks TASKS.tsv --out DIR
#                      writes DIR/values_<side>.rds (fitness and parts per landscape task) and a table of input hashes
#   --mode population  --home CODE_HOME --lib LIBRARY --tasks TASKS.tsv --out DIR    (the patched side only; the stored
#                      population is the reference)
#   --mode compare     --out DIR --verdict FILE    reads DIR/values_old.rds, values_new.rds, population_new.rds
#                      writes DIR/old_path_gate.tsv and the verdict file (first line PASS or FAIL)
#
# TASKS.tsv has a `split` column and is read only through the split guard (kn_split_guard_start). Columns:
#   check          landscape | population
#   task_id        a unique label
#   condition_id   the design condition (for the record)
#   landscape_id   the stored landscape's id (names the key of the karyotype sample)
#   split          development
#   file           path of the stored RDS: a landscape object, or a population object
# A population file is an RDS list with the fields of sim/20_trajectory.R's result: `simulator`, `landscape`, `snapshots`
# (named by day), `settings` (beta, beta_chr, seed, abm, end_day); optional `initial` (default: 5e4 diploid cells) and
# `passages_until`. A file that lacks a field stops the gate with the list of what is missing (read_population() is the one
# place to adapt).
# Every read of a stored object is made after kn_split_guard_start().

args <- commandArgs(trailingOnly = TRUE)
opt <- function(name, default = NULL) { i <- match(paste0("--", name), args); if (is.na(i) || i == length(args)) default else args[i + 1L] }
mode <- opt("mode")
study <- Sys.getenv("KN_STUDY", "")
if (!nzchar(study)) stop("Set KN_STUDY to the study folder.", call. = FALSE)
study <- normalizePath(study, mustWork = TRUE)
out <- opt("out"); if (is.null(out) || is.null(mode)) stop("usage: --mode values|population|compare --out DIR ...", call. = FALSE)
dir.create(out, recursive = TRUE, showWarnings = FALSE)
src_hash <- function(p) digest::digest(file = p, algo = "sha256", serialize = FALSE)

if (mode == "compare") {
  old <- readRDS(file.path(out, "values_old.rds")); new <- readRDS(file.path(out, "values_new.rds"))
  pop <- if (file.exists(file.path(out, "population_new.rds"))) readRDS(file.path(out, "population_new.rds")) else list()
  rows <- list()
  add <- function(check, task, what, same, n) rows[[length(rows) + 1L]] <<- data.frame(check = check, task_id = task, what = what, identical = same, n = n, stringsAsFactors = FALSE)
  if (!setequal(names(old), names(new))) stop("The two sides ran different tasks.", call. = FALSE)
  for (t in sort(names(old))) {
    o <- old[[t]]; n <- new[[t]]
    for (nm in c("fitness_style0", "fitness_style1")) add("landscape", t, nm, identical(o[[nm]], n[[nm]]), length(o[[nm]]))
    for (nm in c("parts_style0", "parts_style1")) add("parts", t, nm, identical(o[[nm]], n[[nm]]), length(o[[nm]]$fitness))
  }
  for (t in sort(names(pop))) add("population", t, "snapshots", isTRUE(pop[[t]]$identical), pop[[t]]$n_days)
  tab <- do.call(rbind, rows)
  utils::write.table(tab, file.path(out, "old_path_gate.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  checks <- unique(tab$check)
  need <- c("landscape", "parts", "population")
  ok <- all(tab$identical) && all(need %in% checks)
  lines <- c(if (ok) "PASS" else "FAIL", sprintf("old_path_gate.tsv sha256 %s", src_hash(file.path(out, "old_path_gate.tsv"))),
             sprintf("rows %d; not identical %d; checks present: %s; missing: %s", nrow(tab), sum(!tab$identical), paste(checks, collapse = ","),
                     paste(setdiff(need, checks), collapse = ",")))
  inl <- unlist(lapply(c("old", "new"), function(side) {
    f <- file.path(out, sprintf("inputs_%s.tsv", side)); if (!file.exists(f)) return(character(0))
    t <- utils::read.delim(f, stringsAsFactors = FALSE); sprintf("input (%s) %s sha256 %s", side, t$item, t$sha256)
  }))
  fl <- unlist(lapply(c("values_old", "values_new"), function(nm) { f <- file.path(out, sprintf("task_files_%s.tsv", sub("values_", "", nm))); if (!file.exists(f)) return(character(0))
    t <- utils::read.delim(f, stringsAsFactors = FALSE); sprintf("stored object (%s) %s sha256 %s", sub("values_", "", nm), t$task_id, t$file_sha256) }))
  pf <- if (file.exists(file.path(out, "task_files_population.tsv"))) { t <- utils::read.delim(file.path(out, "task_files_population.tsv"), stringsAsFactors = FALSE); sprintf("stored object (population) %s sha256 %s", t$task_id, t$file_sha256) } else character(0)
  lines <- c(lines, inl, fl, pf)
  verdict <- opt("verdict", file.path(out, "old_path_gate_verdict.txt"))
  dir.create(dirname(verdict), recursive = TRUE, showWarnings = FALSE)
  writeLines(lines, verdict)
  cat(lines, sep = "\n")
  quit(status = if (ok) 0L else 1L)
}

# ---- modes that evaluate: load the code copy and its library, then the guard LAST -----------------------------------------
home <- normalizePath(opt("home"), mustWork = TRUE); lib <- opt("lib")
source(file.path(study, "landscape", "code", "kn_launch.R"))
Sys.setenv(ROUND_HOME = home)
if (!is.null(lib) && nzchar(lib)) Sys.setenv(RVSIM_LIB = normalizePath(lib, mustWork = TRUE)) else Sys.unsetenv("RVSIM_LIB")
source(file.path(home, "sim", "sim_api.R"))
source(file.path(home, "sim", "landscape", "kn_landscape.R"))
source(file.path(study, "R", "kn_l2d_cpl_landscape.R"))
rv_load_simulators()
source(file.path(study, "R", "kn_split_guard.R"))
tasks_file <- opt("tasks")
tasks <- kn_split_guard_start(tasks_file)        # development rows; the guard refuses a sealed id before any open

.landscape_of <- function(obj) if (is.list(obj) && is.character(obj$family)) obj else if (is.list(obj$landscape)) obj$landscape else stop("No landscape in the stored object.", call. = FALSE)
k0 <- rep(KN_CPL$founder_cn, KN_CPL$n_chr)
X45 <- rbind(k0, rv_one_step(k0)); dimnames(X45) <- NULL
read_population <- function(obj) {
  need <- c("simulator", "landscape", "snapshots", "settings")
  miss <- setdiff(need, names(obj))
  if (length(miss)) stop("The stored population lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  st <- obj$settings
  initial <- if (!is.null(obj$initial)) obj$initial else stats::setNames(5e4, paste(rep(2L, 22L), collapse = "."))
  list(simulator = obj$simulator, landscape = obj$landscape, initial = initial, beta = st$beta, beta_chr = st$beta_chr, seed = st$seed,
       abm = st$abm, end_day = st$end_day, days = as.numeric(names(obj$snapshots)), passages_until = if (is.null(obj$passages_until)) 0 else obj$passages_until)
}

if (mode == "values") {
  side <- opt("side"); stopifnot(side %in% c("old", "new"))
  land <- tasks[tasks$check == "landscape", , drop = FALSE]
  vals <- list()
  for (i in seq_len(nrow(land))) {
    ls <- .landscape_of(readRDS(land$file[i]))
    X16 <- kn_cpl_region(5000L, 16L, sprintf("cpl|oldgate|%s|omega16", land$landscape_id[i]))
    X <- rbind(X45, X16)
    vals[[land$task_id[i]]] <- list(
      condition_id = land$condition_id[i], n_near = nrow(X45), n_omega16 = nrow(X16),
      fitness_style0 = rv_fitness(ls, X, 0L), fitness_style1 = rv_fitness(ls, X, 1L),
      parts_style0 = rv_landscape_parts(ls, X, 0L), parts_style1 = rv_landscape_parts(ls, X, 1L))
  }
  saveRDS(vals, file.path(out, sprintf("values_%s.rds", side)))
  utils::write.table(data.frame(task_id = land$task_id, file_sha256 = vapply(land$file, src_hash, "", USE.NAMES = FALSE), stringsAsFactors = FALSE),
                     file.path(out, sprintf("task_files_%s.tsv", side)), sep = "\t", quote = FALSE, row.names = FALSE)
  hashes <- data.frame(item = c("tasks", "gate script", "constructor file", "sim_api.R", "landscape.h", "landscape_eval.cpp", "landscape.R", "library sources.tsv"),
    path = c(tasks_file, file.path(study, "R", "kn_l2d_cpl_gate_old.R"), file.path(study, "R", "kn_l2d_cpl_landscape.R"), file.path(home, "sim", "sim_api.R"),
             file.path(home, "sim", "landscape", "landscape.h"), file.path(home, "sim", "landscape", "landscape_eval.cpp"),
             file.path(home, "sim", "landscape", "landscape.R"), if (!is.null(lib) && nzchar(lib)) file.path(lib, "rvsim", "sources.tsv") else NA_character_),
    stringsAsFactors = FALSE)
  hashes$sha256 <- vapply(hashes$path, function(p) if (is.na(p)) NA_character_ else src_hash(p), "")
  hashes$path <- basename(hashes$path)
  utils::write.table(hashes, file.path(out, sprintf("inputs_%s.tsv", side)), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("values (%s): %d landscape task(s) evaluated\n", side, length(vals)))
} else if (mode == "population") {
  pops <- tasks[tasks$check == "population", , drop = FALSE]
  res <- list()
  for (i in seq_len(nrow(pops))) {
    obj <- readRDS(pops$file[i])
    p <- read_population(obj)
    run <- rv_sim_run(p$simulator, p$landscape, p$initial, beta = p$beta, seed = p$seed, record_days = p$days, passages_until = p$passages_until,
                      end_day = p$end_day, beta_chr = p$beta_chr, abm = p$abm)
    res[[pops$task_id[i]]] <- list(simulator = p$simulator, identical = identical(run$snapshots, obj$snapshots), n_days = length(p$days))
  }
  saveRDS(res, file.path(out, "population_new.rds"))
  utils::write.table(data.frame(task_id = pops$task_id, file_sha256 = vapply(pops$file, src_hash, "", USE.NAMES = FALSE), stringsAsFactors = FALSE),
                     file.path(out, "task_files_population.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("population: %d task(s); identical: %s\n", length(res), paste(vapply(res, function(r) r$identical, NA), collapse = ",")))
} else stop("Unknown mode ", mode, call. = FALSE)
