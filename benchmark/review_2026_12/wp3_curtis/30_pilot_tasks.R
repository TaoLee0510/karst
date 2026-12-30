# Register the four-culture Curtis pilot on the previously approved calls.
# Primary input versions are own09 and clone; own05 is a sensitivity check.
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "wp3_curtis", "pilot_lib.R"))
population <- do.call(rbind, lapply(curtis_cultures, curtis_population))
tasks <- expand.grid(culture = curtis_cultures, version = curtis_versions, method = curtis_methods,
                     minobs = curtis_minobs, stringsAsFactors = FALSE)
for (i in seq_len(nrow(tasks))) curtis_read(tasks$culture[i], tasks$version[i])
task_dir <- file.path(home, "tasks", "curtis_pilot")
table_dir <- file.path(home, "tables", "wp3", "pilot")
dir.create(task_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)
write <- function(x, f) utils::write.table(x, f, sep = "\t", row.names = FALSE, quote = FALSE)
write(population, file.path(table_dir, "population.tsv"))
for (m in curtis_methods) write(tasks[tasks$method == m, ], file.path(task_dir, paste0("fit_", m, ".tsv")))
cat(nrow(tasks), "Curtis fit tasks across", length(curtis_methods), "methods\n")
