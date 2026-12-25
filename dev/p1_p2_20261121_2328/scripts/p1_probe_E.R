# P1 probe: align_list() E against the historical extend list for one id.
#   Rscript scripts/p1_probe_E.R ID
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
id <- commandArgs(TRUE)[[1]]
yi <- salehi_input(id, ends = TRUE, paths)
x <- as.matrix(yi$x)
E <- align_list(x)$E
h <- readRDS(file.path(Sys.getenv("DEV_RESULTS_RO"), "realdata", "extend", "lists", "two_step", paste0(id, ".rds")))
cat("names(h):", names(h), "\n")
cat("new", length(E), " old", length(h$E), " setequal", setequal(E, h$E), " same order", identical(E, h$E), "\n")
cat("new not in old", sum(!E %in% h$E), "  old not in new", sum(!h$E %in% E), "\n")
cat("class old", class(h$E), " head old", utils::head(h$E, 3), "\n head new", utils::head(E, 3), "\n")
if (!is.null(h$dist)) { cat("old dist table:\n"); print(table(h$dist)) }
cat("new dist table:\n"); print(table(align_list(x)$dist))
o <- match(E, h$E); cat("order monotone:", !is.unsorted(o), "\n")
f <- readRDS(file.path(Sys.getenv("DEV_RESULTS_RO"), "realdata", "extend", "fitness", "karst", paste0(id, ".rds")))
cat("fitness names:", names(f), " status", f$status, "\n")
K <- readRDS(file.path(run_results, "p1", "fits", id, "fitness_K.rds"))
m <- match(h$E, K$E)
cat("E_mean vs new mean on old order: max abs diff", max(abs(f$E_mean - K$mean[m])), "\n")
