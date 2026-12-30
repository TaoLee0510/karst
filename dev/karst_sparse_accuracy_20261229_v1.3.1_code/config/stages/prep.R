# Stage "prep" (G0): a blind record and a truth record per data set of the frozen lists E and stress. No fit.
plan_stage <- function(run) { source(file.path(Sys.getenv("CODE"), "R", "generate.R"), local = TRUE)
  rd <- function(n) { x <- ua_acc_read_tsv(file.path(run, "manifest", "freeze", paste0(n, ".tsv"))); data.frame(list = n, dataset_id = x$dataset_id, stringsAsFactors = FALSE) }; x <- rbind(rd("E"), rd("stress")); x <- x[!duplicated(x$dataset_id), ]; b <- ua_acc_blind_id(x$dataset_id); if (anyDuplicated(b)) stop("two data sets share a blind id")
  one <- function(kind) data.frame(task = paste0(kind, "_", b), class = kind, script = paste0("scripts/task_", kind, ".R"), args = paste(x$list, b), libs = if (kind == "blind") "RUN/build/baseline/lib" else "", inputs = paste0("RUN/manifest/freeze/", x$list, ".tsv"),
    sources = "CODE/R/boot.R,CODE/R/manifest.R,CODE/R/guard.R,CODE/R/generate.R,CODE/R/designs.R,CODE/config/refs.tsv", output = paste0(kind, "/", b, ".rds"), mem = 8, timing = seq_along(b) <= 2L, stringsAsFactors = FALSE)
  rbind(one("blind"), one("truth")) }
