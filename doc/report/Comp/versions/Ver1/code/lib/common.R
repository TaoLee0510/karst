# Shared helpers of the Comp report scripts (KARST vs alfak comparison report).
#
# Copied from Ver11's code/lib/common.R and adapted. Every Comp script sources
# this file first. It
# - finds the roots: COMP (doc/report/Comp, where every output goes), V11
#   (doc/report/versions/Ver11, read only: its results, its fetched HPC files
#   and its local copy of the freeze manifest) and RC_HOME (benchmark/rc_1.1.4,
#   the frozen results, read only);
# - records every input a script reads, and at the end (finish_script())
#   checks each freeze input's sha256 against the freeze's MANIFEST.tsv; a
#   mismatch stops the script;
# - writes figures as PDF and PNG (save_fig()), tables as TSV (save_table()),
#   and the numbers cited in the text (set_facts()).
# Scripts only read RC_HOME, the repository and Ver11, and only write inside COMP.

suppressPackageStartupMessages({
  library(ggplot2)
  library(jsonlite)
})

comp_root <- local({
  root <- Sys.getenv("COMP_ROOT", "")
  if (!nzchar(root)) {
    file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
    script <- if (length(file_arg)) normalizePath(sub("^--file=", "", file_arg[[1]])) else normalizePath("code/x/x.R", mustWork = FALSE)
    root <- dirname(dirname(dirname(script)))
  }
  normalizePath(root)
})
v11_root <- normalizePath(file.path(comp_root, "..", "versions", "Ver11"))
rc_home <- normalizePath(Sys.getenv("RC_HOME", file.path(comp_root, "..", "..", "..", "benchmark", "rc_1.1.4")))
repo_root <- normalizePath(file.path(comp_root, "..", "..", ".."))
stopifnot(file.exists(file.path(rc_home, "MANIFEST.tsv")), dir.exists(file.path(comp_root, "code")),
          dir.exists(file.path(v11_root, "results")))

script_rel <- local({
  file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(file_arg)) {
    full <- normalizePath(sub("^--file=", "", file_arg[[1]]))
    sub(paste0("^", comp_root, "/"), "", full)
  } else NA_character_
})
script_name <- local({
  file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(file_arg)) sub("\\.R$", "", basename(sub("^--file=", "", file_arg[[1]]))) else "interactive"
})

# ---------------------------------------------------------------- inputs
.inputs <- new.env()
.inputs$paths <- character(0)

# A path inside the freeze (relative to RC_HOME), recorded as an input.
rc_path <- function(...) {
  rel <- file.path(...)
  full <- file.path(rc_home, rel)
  if (!file.exists(full)) stop("Input not found in the freeze: ", rel, call. = FALSE)
  .inputs$paths <- union(.inputs$paths, rel)
  full
}
# A path inside the repository outside the freeze (e.g. dev/kester_sampling),
# recorded as an input with its own sha256 (no manifest to compare with).
repo_path <- function(...) {
  rel <- file.path(...)
  full <- file.path(repo_root, rel)
  if (!file.exists(full)) stop("Input not found in the repository: ", rel, call. = FALSE)
  .inputs$paths <- union(.inputs$paths, paste0("repo:", rel))
  full
}
read_rc_tsv <- function(..., sep = "\t") {
  utils::read.delim(rc_path(...), sep = sep, stringsAsFactors = FALSE, check.names = FALSE)
}
read_rc_rds <- function(...) readRDS(rc_path(...))
read_rc_csv <- function(...) utils::read.csv(rc_path(...), stringsAsFactors = FALSE, check.names = FALSE)

# A frozen file that exists only in the HPC copy of the freeze, copied by
# Ver11's code/data/00_fetch_hpc.sh to Ver11's results/fetched/<same path>;
# checked against MANIFEST.tsv like any freeze input.
rc_fetched_path <- function(...) {
  rel <- file.path(...)
  full <- file.path(v11_root, "results", "fetched", rel)
  if (!file.exists(full)) stop("Fetched file missing (run code/data/00_fetch_hpc.sh): ", rel, call. = FALSE)
  .inputs$paths <- union(.inputs$paths, paste0("fetched:", rel))
  full
}

# A file of report Ver11 (read only), recorded as a Ver11 input.
v11_path <- function(...) {
  rel <- file.path(...)
  full <- file.path(v11_root, rel)
  if (!file.exists(full)) stop("Ver11 file not found: ", rel, call. = FALSE)
  .inputs$paths <- union(.inputs$paths, paste0("v11:", rel))
  full
}

sha256_files <- function(files) {
  if (!length(files)) return(character(0))
  out <- character(length(files))
  chunks <- split(seq_along(files), ceiling(seq_along(files) / 200))
  for (chunk in chunks) {
    res <- system2("shasum", c("-a", "256", shQuote(files[chunk])), stdout = TRUE)
    out[chunk] <- sub(" .*$", "", res)
  }
  out
}

manifest_index <- function() {
  cache <- file.path(v11_root, "results", "manifest_local.tsv")
  if (!file.exists(cache)) stop("results/manifest_local.tsv is missing (made by code/data/00_manifest.sh).", call. = FALSE)
  m <- data.table::fread(cache, sep = "\t", header = TRUE, select = c("path", "sha256"), showProgress = FALSE)
  stats::setNames(m$sha256, m$path)
}

# A result of another Comp script (inside COMP), recorded as a Comp input.
comp_path <- function(...) {
  rel <- file.path(...)
  full <- file.path(comp_root, rel)
  if (!file.exists(full)) stop("Comp file not found (run its script first): ", rel, call. = FALSE)
  .inputs$paths <- union(.inputs$paths, paste0("comp:", rel))
  full
}

# Checks the recorded inputs and writes logs/inputs/<script>.tsv. Stops on a
# freeze input whose sha256 differs from MANIFEST.tsv.
finish_script <- function() {
  paths <- .inputs$paths
  kind <- ifelse(startsWith(paths, "repo:"), "repo", ifelse(startsWith(paths, "v11:"), "v11",
                 ifelse(startsWith(paths, "comp:"), "comp", ifelse(startsWith(paths, "fetched:"), "fetched", "freeze"))))
  rel <- sub("^(repo|v11|comp|fetched):", "", paths)
  full <- ifelse(kind == "repo", file.path(repo_root, rel),
                 ifelse(kind == "v11", file.path(v11_root, rel),
                        ifelse(kind == "comp", file.path(comp_root, rel),
                               ifelse(kind == "fetched", file.path(v11_root, "results", "fetched", rel), file.path(rc_home, rel)))))
  # Folders are listed file by file.
  rows <- list()
  for (i in seq_along(full)) {
    files <- if (dir.exists(full[[i]])) list.files(full[[i]], recursive = TRUE, full.names = TRUE) else full[[i]]
    rel_files <- if (dir.exists(full[[i]])) file.path(rel[[i]], list.files(full[[i]], recursive = TRUE)) else rel[[i]]
    rows[[i]] <- data.frame(kind = kind[[i]], path = rel_files, full = files, stringsAsFactors = FALSE)
  }
  tab <- if (length(rows)) do.call(rbind, rows) else data.frame(kind = character(), path = character(), full = character())
  tab$sha256 <- sha256_files(tab$full)
  tab$manifest_sha256 <- NA_character_
  if (any(tab$kind == "freeze")) {
    idx <- manifest_index()
    sel <- tab$kind == "freeze"
    tab$manifest_sha256[sel] <- unname(idx[tab$path[sel]])
  }
  if (any(tab$kind == "fetched")) {
    mf <- utils::read.delim(file.path(v11_root, "results", "manifest_fetched.tsv"), stringsAsFactors = FALSE)
    sel <- tab$kind == "fetched"
    tab$manifest_sha256[sel] <- mf$sha256[match(tab$path[sel], mf$path)]
  }
  checked <- tab$kind %in% c("freeze", "fetched")
  tab$match <- ifelse(checked, !is.na(tab$manifest_sha256) & tab$sha256 == tab$manifest_sha256, NA)
  dir.create(file.path(comp_root, "logs", "inputs"), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(tab[, c("kind", "path", "sha256", "manifest_sha256", "match")],
                     file.path(comp_root, "logs", "inputs", paste0(script_name, ".tsv")),
                     sep = "\t", quote = FALSE, row.names = FALSE)
  bad <- tab[checked & !tab$match, ]
  if (nrow(bad)) {
    stop("Inputs that differ from MANIFEST.tsv (or are not in it):\n", paste(utils::head(bad$path, 20), collapse = "\n"), call. = FALSE)
  }
  cat(sprintf("[%s] %d inputs checked (%d from the freeze, all match MANIFEST.tsv)\n",
              script_name, nrow(tab), sum(checked)))
  invisible(tab)
}

# ---------------------------------------------------------------- outputs
out_dir <- function(kind, section) {
  d <- file.path(comp_root, kind, section)
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  d
}

# Writes <name>.pdf and <name>.png into figures/<section>/ (width and height in
# inches; PNG at 200 dpi).
save_fig <- function(plot, name, section, width, height, dpi = 200) {
  d <- out_dir("figures", section)
  pdf_file <- file.path(d, paste0(name, ".pdf"))
  png_file <- file.path(d, paste0(name, ".png"))
  grDevices::cairo_pdf(pdf_file, width = width, height = height, family = FONT)
  print(plot)
  grDevices::dev.off()
  ragg::agg_png(png_file, width = width, height = height, units = "in", res = dpi, background = "white")
  print(plot)
  grDevices::dev.off()
  log_figure(section, name)
  invisible(c(pdf_file, png_file))
}

# Base-graphics version: `draw` is a function that draws the figure.
save_fig_base <- function(draw, name, section, width, height, dpi = 200) {
  d <- out_dir("figures", section)
  grDevices::cairo_pdf(file.path(d, paste0(name, ".pdf")), width = width, height = height, family = FONT)
  draw()
  grDevices::dev.off()
  ragg::agg_png(file.path(d, paste0(name, ".png")), width = width, height = height, units = "in", res = dpi, background = "white")
  draw()
  grDevices::dev.off()
  log_figure(section, name)
  invisible(NULL)
}

# Which script wrote a figure (logs/figures/<section>__<name>.txt): the build
# checks that every embedded figure has a script and is newer than it.
log_figure <- function(section, name) {
  d <- file.path(comp_root, "logs", "figures")
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  writeLines(c(script_rel, format(Sys.time(), "%Y-%m-%d %H:%M:%S")), file.path(d, paste0(section, "__", name, ".txt")))
}

save_table <- function(df, name, section) {
  d <- out_dir("results", section)
  utils::write.table(df, file.path(d, paste0(name, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  invisible(file.path(d, paste0(name, ".tsv")))
}

# The numbers the text cites: results/facts/<section>.json, merged by the build.
# Values are stored as the strings the page prints.
set_facts <- function(section, ...) {
  new <- list(...)
  if (length(new) == 1 && is.list(new[[1]]) && is.null(names(new))) new <- new[[1]]
  d <- out_dir("results", "facts")
  file <- file.path(d, paste0(section, ".json"))
  old <- if (file.exists(file)) jsonlite::read_json(file, simplifyVector = TRUE) else list()
  for (k in names(new)) old[[k]] <- as.character(new[[k]])
  jsonlite::write_json(old, file, auto_unbox = TRUE, pretty = TRUE)
  invisible(old)
}

# Number formats used on the page.
fmt_num <- function(x, digits) {
  x <- suppressWarnings(as.numeric(x))
  ifelse(is.finite(x), formatC(x, format = "f", digits = digits), "\u2013")
}
f2 <- function(x) fmt_num(x, 2)
f3 <- function(x) fmt_num(x, 3)
f1 <- function(x) fmt_num(x, 1)
pct <- function(x, digits = 0) paste0(formatC(100 * x, format = "f", digits = digits), "%")
ci <- function(lo, hi, f = f2) sprintf("%s to %s", f(lo), f(hi))

# ---------------------------------------------------------------- style
FONT <- "Helvetica"
COL <- c(
  KARST = "#eb6834",          # KARST default (anchored with > 2 time points)
  alfak = "#2a78d6",          # alfak dev2 f93b2d2
  paper = "#898781",          # the paper's own fits (alfak main 4ad82b0), reference only
  karst_ends = "#1baf7a",     # KARST, first and last time point only
  state_space = "#6250d6",
  pairwise = "#e87ba4",
  truth = "#0b0b0b",          # true landscape (simulations)
  neutral = "#b8b6ae",
  persistence = "#52514e"
)
INK <- "#0b0b0b"; INK2 <- "#52514e"; MUTED <- "#898781"; GRID <- "#e1e0d9"; AXIS <- "#c3c2b7"
METHOD_LABEL <- c(KARST = "KARST", alfak = "alfak", paper = "paper's fits")

theme_report <- function(base_size = 9) {
  theme_classic(base_size = base_size, base_family = FONT) %+replace%
    theme(
      axis.line = element_line(colour = AXIS, linewidth = 0.4),
      axis.ticks = element_line(colour = AXIS, linewidth = 0.4),
      axis.text = element_text(colour = INK2, size = rel(0.9)),
      axis.title = element_text(colour = INK),
      strip.background = element_rect(fill = "white", colour = AXIS, linewidth = 0.4),
      strip.text = element_text(colour = INK, size = rel(0.95), margin = margin(3, 3, 3, 3)),
      panel.grid.major.y = element_line(colour = GRID, linewidth = 0.3),
      legend.key = element_blank(),
      legend.title = element_text(colour = INK, size = rel(0.95)),
      legend.text = element_text(colour = INK2, size = rel(0.9)),
      plot.title = element_text(colour = INK, face = "bold", size = rel(1.1), hjust = 0, margin = margin(0, 0, 4, 0)),
      plot.subtitle = element_text(colour = INK2, size = rel(0.95), hjust = 0, margin = margin(0, 0, 6, 0)),
      plot.tag = element_text(face = "bold", size = rel(1.2)),
      plot.margin = margin(6, 8, 6, 6)
    )
}
theme_set(theme_report())

scale_method_colour <- function(...) scale_colour_manual(values = COL, labels = function(x) ifelse(x %in% names(METHOD_LABEL), METHOD_LABEL[x], x), ...)
scale_method_fill <- function(...) scale_fill_manual(values = COL, labels = function(x) ifelse(x %in% names(METHOD_LABEL), METHOD_LABEL[x], x), ...)

# Method codes of the paper benchmark's tables -> report codes.
method_code <- function(m) {
  out <- c(karst = "KARST", alfak = "alfak", alfak_paper = "paper",
           karst_pairwise = "pairwise", karst_state_space = "state_space")[m]
  ifelse(is.na(out), m, out)
}
