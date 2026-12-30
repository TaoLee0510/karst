# Comp report: takes the figures, page tables and facts that this report uses
# unchanged from report Ver11 (doc/report/versions/Ver11, read only).
#
# - Figures and page tables: every <figure data-fig="s/n"> and <!--TABLE:s/n-->
#   of src/sections/*.html that no Comp script makes (see made_here() below;
#   run this after the analysis scripts, as code/run_all.sh does).
# - Facts: every results/facts/*.json of Ver11 except the files a Comp script
#   writes (found from the set_facts() calls in code/) and the files of the
#   pages this report leaves out.
# - results/carried/labels.json (the karyotype labels of the Part 1 widgets).
# Every copied file is listed with its source and sha256 in
# logs/copied_from_ver11.tsv; figures also get a provenance record
# (logs/figures/<section>__<name>.txt) naming this script and the source.
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))

# Ver6: the Kester pages (B5, E7) are dropped with their facts.
DROPPED_FACTS <- c("realdata_gbm", "40_fig4", "50_fig5", "60_fig6", "65_fig456_agreement", "data_abm", "data_fig1b",
                   "realdata_kester", "rate_b7")
log_file <- file.path(comp_root, "logs", "copied_from_ver11.tsv")
previous <- if (file.exists(log_file)) utils::read.delim(log_file, stringsAsFactors = FALSE)$path else character(0)

pages <- list.files(file.path(comp_root, "src", "sections"), pattern = "\\.html$", full.names = TRUE)
html <- paste(unlist(lapply(pages, readLines, warn = FALSE)), collapse = "\n")
fig_keys <- unique(regmatches(html, gregexpr('data-fig="[A-Za-z0-9_/.-]+"', html))[[1]])
fig_keys <- sub('^data-fig="(.*)"$', "\\1", fig_keys)
tab_keys <- unique(regmatches(html, gregexpr("<!--TABLE:[A-Za-z0-9_/.-]+-->", html))[[1]])
tab_keys <- sub("^<!--TABLE:(.*)-->$", "\\1", tab_keys)

# A file is made here when this report has its own copy of the Ver11 script
# that writes it (same path under code/): for a figure, the script named in
# Ver11's provenance record; for a table, a Ver11 script that names the table.
# Files only this report has (not in Ver11) are made here too.
comp_scripts <- sub(paste0("^", comp_root, "/"), "", list.files(file.path(comp_root, "code"), pattern = "\\.R$",
                                                                 recursive = TRUE, full.names = TRUE))
v11_scripts <- sub(paste0("^", v11_root, "/"), "", list.files(file.path(v11_root, "code"), pattern = "\\.R$",
                                                               recursive = TRUE, full.names = TRUE))
v11_text <- stats::setNames(lapply(v11_scripts, function(f) paste(readLines(file.path(v11_root, f), warn = FALSE), collapse = "\n")),
                            v11_scripts)
producer_here <- function(rel) {
  if (startsWith(rel, "figures/")) {
    key <- sub("\\.(png|pdf)$", "", sub("^figures/", "", rel))
    pl <- file.path(v11_root, "logs", "figures", paste0(sub("/", "__", key), ".txt"))
    return(file.exists(pl) && readLines(pl, n = 1L) %in% comp_scripts)
  }
  name <- sub("\\.tsv$", "", basename(rel))
  makers <- names(v11_text)[vapply(v11_text, function(t) grepl(paste0('"', name, '"'), t, fixed = TRUE), logical(1))]
  any(makers %in% comp_scripts)
}
made_here <- function(rel) (file.exists(file.path(comp_root, rel)) && !(rel %in% previous)) || producer_here(rel)
rows <- list()
copy_one <- function(rel) {
  src <- v11_path(rel)
  dst <- file.path(comp_root, rel)
  dir.create(dirname(dst), recursive = TRUE, showWarnings = FALSE)
  if (!file.copy(src, dst, overwrite = TRUE, copy.date = FALSE)) stop("copy failed: ", rel)
  Sys.setFileTime(dst, Sys.time())
  rows[[length(rows) + 1L]] <<- data.frame(path = rel, source = file.path("doc/report/versions/Ver11", rel),
                                           sha256 = sha256_files(dst), stringsAsFactors = FALSE)
}

n_fig <- 0L
for (k in fig_keys) {
  sec <- dirname(k); name <- basename(k)
  png <- file.path("figures", sec, paste0(name, ".png")); pdf <- file.path("figures", sec, paste0(name, ".pdf"))
  if (made_here(png)) next
  copy_one(png); copy_one(pdf)
  d <- file.path(comp_root, "logs", "figures"); dir.create(d, recursive = TRUE, showWarnings = FALSE)
  writeLines(c(script_rel, format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
               paste("copied unchanged from", file.path("doc/report/versions/Ver11", png))),
             file.path(d, paste0(sec, "__", name, ".txt")))
  n_fig <- n_fig + 1L
}
n_tab <- 0L
for (k in tab_keys) {
  rel <- file.path("tables", paste0(k, ".tsv"))
  if (made_here(rel)) next
  copy_one(rel); n_tab <- n_tab + 1L
}

# Facts files written by Comp scripts.
code <- unlist(lapply(list.files(file.path(comp_root, "code"), pattern = "\\.R$", recursive = TRUE, full.names = TRUE),
                      readLines, warn = FALSE))
own <- unique(sub('.*set_facts(_fresh)?\\("([A-Za-z0-9_]+)".*', "\\2", grep('set_facts(_fresh)?\\("', code, value = TRUE)))
n_facts <- 0L
for (f in list.files(file.path(v11_root, "results", "facts"), pattern = "\\.json$")) {
  key <- sub("\\.json$", "", f)
  if (key %in% c(own, DROPPED_FACTS)) next
  copy_one(file.path("results", "facts", f)); n_facts <- n_facts + 1L
}
copy_one(file.path("results", "carried", "labels.json"))

log <- do.call(rbind, rows)
dir.create(dirname(log_file), recursive = TRUE, showWarnings = FALSE)
utils::write.table(log, log_file, sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("[00_copy_ver11] copied %d figures (PNG+PDF), %d tables, %d facts files from Ver11; Comp scripts write %d facts files: %s\n",
            n_fig, n_tab, n_facts, length(own), paste(sort(own), collapse = ", ")))
finish_script()
