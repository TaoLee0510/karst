# Static check of benchmark_rc's code (doc/plan/benchmark_rc_plan.md, section 5).
#
#   Rscript Code/common/check_rng.R [BENCH_HOME]
#
# Every R process is seeded from its task key by Code/common/rprofile.R, so a
# random call anywhere is reproducible as long as the process runs through
# bench_rscript, round_rscript or rc_container_rscript. This check fails on
# what would still break reproducibility:
#   F1  a container call that bypasses the seeding profile (Rscript --vanilla
#       or a missing R_PROFILE_USER) in a script that runs analyses, or a
#       child Rscript started from R code with --vanilla (use rc_child_options
#       and rc_child_env, Code/common/repro.R)
#   F2  seed = -1 / abm_seed = -1 (alfakR's "use std::random_device")
#   F3  random_device in our own C++
#   F4  a seed taken from the clock or the process (Sys.time, Sys.getpid)
#   F5  set.seed(NULL)
#   F6  alfakR::predict_evo(..., prediction_type = "ABM") without abm_seed
# and lists, as warnings, the fitting calls (alfak(), as_alfak()) not preceded
# by rc_set_seed() within 6 lines (W1): sub-seeds keep a fit's random stream
# independent of what ran before it in the same process; and every forked
# worker call (W2: mclapply, mcparallel, mcmapply, pvec): a forked worker under
# Mersenne-Twister drops .Random.seed and reseeds from the clock, so a worker
# that draws random numbers must set its own seed first (rc_task_init,
# rc_set_seed or set.seed inside the worker). W2 lists them for review.
# Writes Results/00_provenance/check_rng.tsv; exits 1 on any failure.
args <- commandArgs(trailingOnly = TRUE)
home <- if (length(args)) args[[1L]] else Sys.getenv("BENCH_HOME", getwd())
code <- file.path(home, "Code")
files <- list.files(code, pattern = "\\.(R|r|sh|cpp|h|hpp)$", recursive = TRUE, full.names = TRUE)
# Build scripts compile in the image and run no analysis; Codex's rebuild
# scripts (review/codex_standalone) are kept for reference and never run.
skip <- grepl("/codex_standalone/|build_libs\\.sh$|build_karst\\.sh$|build_extra_r\\.sh$|/build\\.sh$|build_alfak_main\\.sh$|check_rng\\.R$|/freeze/",
              files)
files <- files[!skip]
rows <- list()
add <- function(f, i, rule, level, text) rows[[length(rows) + 1L]] <<- data.frame(
  file = sub(paste0(home, "/"), "", f, fixed = TRUE), line = i, rule = rule, level = level,
  text = substr(trimws(text), 1L, 160L))
for (f in files) {
  x <- readLines(f, warn = FALSE)
  code_only <- sub("#.*$", "", x)
  is_sh <- grepl("\\.sh$", f)
  for (i in seq_along(x)) {
    s <- code_only[[i]]
    if (is_sh && grepl("apptainer exec|singularity exec", s)) {
      # the variables are set before the call (APPTAINERENV_ exports) or on it
      block <- paste(x[max(1L, i - 40L):min(length(x), i + 25L)], collapse = "\n")
      if (grepl("--vanilla", block) || !grepl("R_PROFILE_USER", block)) add(f, i, "F1", "fail", s)
    }
    if (!is_sh && grepl("\"--vanilla\"", s)) add(f, i, "F1", "fail", s)
    if (grepl("(^|[^a-z_])(abm_)?seed\\s*=\\s*-\\s*1\\b", s)) add(f, i, "F2", "fail", s)
    if (grepl("\\.(cpp|h|hpp)$", f) && grepl("random_device", s)) add(f, i, "F3", "fail", s)
    if (grepl("set\\.seed\\s*\\([^)]*(Sys\\.time|Sys\\.getpid|proc\\.time)", s) ||
        grepl("seed\\s*(<-|=)\\s*[^#]*(Sys\\.time|Sys\\.getpid|proc\\.time)", s)) add(f, i, "F4", "fail", s)
    if (grepl("set\\.seed\\s*\\(\\s*NULL", s)) add(f, i, "F5", "fail", s)
    if (grepl("predict_evo\\s*\\(", s)) {
      call <- paste(code_only[i:min(length(x), i + 6L)], collapse = " ")
      if (grepl("\"ABM\"", call) && !grepl("abm_seed\\s*=", call)) add(f, i, "F6", "fail", s)
    }
    if (!is_sh && grepl("mclapply\\s*\\(|mcparallel\\s*\\(|mcmapply\\s*\\(|pvec\\s*\\(", s)) add(f, i, "W2", "warn", s)
    if (!is_sh && grepl("(^|[^_a-zA-Z.])(alfakR::)?alfak\\s*\\(|as_alfak\\s*\\(", s) &&
        !grepl("function\\s*\\(", s)) {
      before <- paste(code_only[max(1L, i - 6L):i], collapse = " ")
      if (!grepl("rc_set_seed|rc_with_seed", before)) add(f, i, "W1", "warn", s)
    }
  }
}
res <- if (length(rows)) do.call(rbind, rows) else
  data.frame(file = character(0), line = integer(0), rule = character(0), level = character(0), text = character(0))
out <- file.path(home, "Results", "00_provenance", "check_rng.tsv")
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, out, sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("%d files checked: %d failures, %d warnings (%s)\n", length(files), sum(res$level == "fail"),
            sum(res$level == "warn"), out))
if (any(res$level == "fail")) {
  print(res[res$level == "fail", c("file", "line", "rule", "text")], row.names = FALSE)
  quit(status = 1L)
}
