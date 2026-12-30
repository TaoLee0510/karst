# Shared helpers of part E (sourced by the scripts in Code/expansion).
#
#   ex_paths()            the folders of part E (design, populations, qualify, families)
#   ex_require_rvsim()    stop unless the prebuilt simulators (RVSIM_LIB) are in use: an E
#                         task never compiles the simulators itself (other compiler flags)
#   ex_rvsim_sources()    md5 of the sources the rvsim build was made from
#   ex_sha256(paths)      sha256 of files (a missing file stops)
#   ex_write_tsv(x, file) atomic TSV write (stops if the rename fails)
#   ex_prov(file, inputs) provenance sidecar <file>.prov.tsv: task key and seed, code hash,
#                         image, builds, node, time, and the sha256 of every input file;
#                         scripts write it before the result itself, and a result counts as
#                         existing only with its sidecar
ex_paths <- function() {
  home <- Sys.getenv("ROUND_HOME")
  bench <- Sys.getenv("BENCH_HOME")
  if (!nzchar(home) || !nzchar(bench)) stop("ROUND_HOME and BENCH_HOME must be set", call. = FALSE)
  ex <- file.path(bench, "Results", "expansion")
  list(home = home, bench = bench, ex = ex, design = file.path(ex, "design"),
       landscapes = file.path(ex, "design", "landscapes"), populations = file.path(ex, "populations"),
       qualify = file.path(ex, "qualify"), families = file.path(ex, "families"),
       params = file.path(bench, "Code", "expansion", "families", "params"),
       config = file.path(bench, "Code", "expansion", "config"))
}

ex_require_rvsim <- function() {
  lib <- Sys.getenv("RVSIM_LIB", "")
  if (!nzchar(lib) || !dir.exists(file.path(lib, "rvsim")))
    stop("RVSIM_LIB is not set or holds no rvsim build: part E runs only on the prebuilt simulators", call. = FALSE)
  invisible(lib)
}

ex_rvsim_sources <- function() {
  lib <- ex_require_rvsim()
  s <- utils::read.delim(file.path(lib, "rvsim", "sources.tsv"), stringsAsFactors = FALSE)
  stats::setNames(s$md5, s$file)
}

ex_sha256 <- function(paths) {
  vapply(paths, function(p) {
    if (!file.exists(p)) stop("input file missing: ", p, call. = FALSE)
    tool <- if (nzchar(Sys.which("sha256sum"))) "sha256sum" else "shasum"
    a <- if (tool == "shasum") c("-a", "256", shQuote(p)) else shQuote(p)
    sub(" .*", "", system2(tool, a, stdout = TRUE))
  }, character(1))
}

ex_write_tsv <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE)
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  invisible(file)
}

ex_prov <- function(file, inputs = character(0)) {
  info <- if (exists("rc_task_info", mode = "function")) rc_task_info() else list()
  flat <- function(v) if (is.null(v)) NA_character_ else paste(as.character(v), collapse = " | ")
  rows <- data.frame(item = c("task_key", "task_seed", "script", "code_hash", "sif_sha256", "build_karst", "build_rvsim",
                              "node", "started", "written"),
                     value = c(flat(info$task_key), flat(info$task_seed), flat(info$script), flat(info$code_hash),
                               flat(info$sif_sha256), flat(info$builds[["karst"]]), flat(info$builds[["rvsim"]]),
                               flat(info$node), flat(info$started), flat(info$written)),
                     stringsAsFactors = FALSE)
  if (nzchar(Sys.getenv("RVSIM_LIB")) && dir.exists(file.path(Sys.getenv("RVSIM_LIB"), "rvsim"))) {
    src <- ex_rvsim_sources()
    rows <- rbind(rows, data.frame(item = paste0("rvsim_source_md5:", names(src)), value = unname(src)))
  }
  if (length(inputs)) rows <- rbind(rows, data.frame(item = paste0("input_sha256:", inputs), value = unname(ex_sha256(inputs))))
  ex_write_tsv(rows, paste0(file, ".prov.tsv"))
}
