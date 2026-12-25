# L2d, stage C, step C.3: the law gate of the layer (design/D2d_COUPLING_r2.md 11.1).
#
#   Rscript R/kn_l2d_cpl_gate_law.R --out DIR [--layers 2000] [--verdict FILE] [--landscapes TASKS.tsv]
#
# 2,000 layers under the keys cpl|law|<i> at phi = -1, -0.9, -0.5, -0.25, 0, 0.25, 0.5, 0.9, 1. Per phi, over all layers:
# the correlation of successive steps pooled over the 22 x 6 pairs of each layer (within 0.01 of phi; exactly +-1 to 1e-12 at
# phi = +-1), the correlation of steps two apart (within 0.02 of phi^2), the mean square (within 0.02 of 1; 0.03 at +-1) and the
# mean (within 0.01 of 0) of the steps, and that the anchor step of every chromosome equals eps exactly. The gate is run on a
# fixed grid, not on the solved phi (a solved phi has no law to meet in one landscape).
# With --landscapes TASKS.tsv (columns task_id, landscape_id, split, file; read only through the split guard): the table of every
# listed production landscape must equal tau times the generator's output at its stored phi, to 1e-12 (the last row of 11.1).
# Writes DIR/law_gate.tsv, DIR/law_gate_tables.tsv (if landscapes are given) and the verdict (first line PASS or FAIL, then
# the hashes of the inputs). Exit 0 on PASS, 1 on FAIL. Needs no compiled library: the layer is generated in R.
args <- commandArgs(trailingOnly = TRUE)
opt <- function(name, default = NULL) { i <- match(paste0("--", name), args); if (is.na(i) || i == length(args)) default else args[i + 1L] }
study <- Sys.getenv("KN_STUDY", "")
if (!nzchar(study)) stop("Set KN_STUDY to the study folder.", call. = FALSE)
study <- normalizePath(study, mustWork = TRUE)
out <- opt("out"); if (is.null(out)) stop("usage: --out DIR [--layers N] [--verdict FILE] [--landscapes TASKS.tsv]", call. = FALSE)
dir.create(out, recursive = TRUE, showWarnings = FALSE)
n_layers <- as.integer(opt("layers", "2000"))
src_hash <- function(p) digest::digest(file = p, algo = "sha256", serialize = FALSE)

source(file.path(study, "landscape", "code", "kn_launch.R"))
home <- file.path(study, "landscape", "code")          # kn_landscape.R is not changed by the patch: the study's own copy serves
Sys.setenv(ROUND_HOME = home)
source(file.path(home, "sim", "landscape", "kn_landscape.R"))
source(file.path(study, "R", "kn_l2d_cpl_landscape.R"))

draws <- lapply(seq_len(n_layers), kn_cpl_law_draw)
st <- do.call(rbind, lapply(KN_CPL$law_phis, function(p) as.data.frame(t(kn_cpl_law_stats(p, draws)))))
st <- kn_cpl_law_verdict(st)
st$n_layers <- n_layers
utils::write.table(st, file.path(out, "law_gate.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ok <- all(st$pass)
inputs <- c(gate = file.path(study, "R", "kn_l2d_cpl_gate_law.R"), constructor = file.path(study, "R", "kn_l2d_cpl_landscape.R"),
            kn_landscape = file.path(home, "sim", "landscape", "kn_landscape.R"))

tab_rows <- NULL
if (!is.null(opt("landscapes"))) {
  source(file.path(study, "R", "kn_split_guard.R"))
  tasks <- kn_split_guard_start(opt("landscapes"))     # development rows; the guard refuses a sealed id before any open
  inputs <- c(inputs, tasks = opt("landscapes"))
  tab_rows <- do.call(rbind, lapply(seq_len(nrow(tasks)), function(i) {
    obj <- readRDS(tasks$file[i])
    x <- if (is.character(obj$family) && identical(obj$family, "C")) obj else obj$landscape
    if (!identical(x$family, "C")) {                        # a driver layer: its background is the family-C landscape
      if (identical(x$family, "V") && identical(x$background$family, "C")) x <- x$background else stop("Not a family-C landscape: ", tasks$task_id[i], call. = FALSE)
    }
    r <- kn_cpl_check_table(x)
    data.frame(task_id = tasks$task_id[i], landscape_id = tasks$landscape_id[i], max_abs_diff = r$max_abs_diff, column2_zero = r$column2_zero, pass = r$pass && r$column2_zero, stringsAsFactors = FALSE)
  }))
  utils::write.table(tab_rows, file.path(out, "law_gate_tables.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  ok <- ok && all(tab_rows$pass)
}
verdict <- opt("verdict", file.path(out, "law_gate_verdict.txt"))
dir.create(dirname(verdict), recursive = TRUE, showWarnings = FALSE)
lines <- c(if (ok) "PASS" else "FAIL",
           sprintf("layers %d; phi grid %s; rows failed %d%s", n_layers, paste(KN_CPL$law_phis, collapse = " "), sum(!st$pass),
                   if (is.null(tab_rows)) "; tables of production landscapes: not checked (no --landscapes)" else sprintf("; tables checked %d, failed %d", nrow(tab_rows), sum(!tab_rows$pass))),
           sprintf("law_gate.tsv sha256 %s", src_hash(file.path(out, "law_gate.tsv"))),
           sprintf("input %s sha256 %s", names(inputs), vapply(inputs, src_hash, "")))
writeLines(lines, verdict)
cat(lines, sep = "\n")
print(st[, c("phi", "lag1", "lag2", "mean_sq", "mean_step", "anchor_exact", "pass")], digits = 5)
quit(status = if (ok) 0L else 1L)
