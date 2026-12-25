# Step 1 (PLAN.md): scan the stored records for fits reported after "nlminb
# failed". Paper round and Kester: run.Rds and karst_fit.Rds, one copy per fit
# (the lowest minobs). Own round: the 14,000 KARST records (status, detail,
# seconds). Writes scan/paper_kester.tsv and scan/own_records.tsv.
# Rscript R/scan.R            (BRC from the environment)
# NF_SCAN_LIMIT=n limits each part to its first n fits (a test).
brc <- Sys.getenv("BRC", "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc")
limit <- as.integer(Sys.getenv("NF_SCAN_LIMIT", "0"))
start_scale <- log(0.01)

num <- function(x) if (is.null(x) || !length(x)) NA_real_ else as.numeric(x[[1L]])
chr <- function(x) if (is.null(x) || !length(x)) NA_character_ else paste(as.character(x), collapse = "; ")
clip <- function(x, n = 200L) if (is.na(x)) x else gsub("[\t\r\n]+", " ", substr(x, 1L, n))

one_copy <- function(root, pattern) {
  runs <- list.files(root, pattern = "^run\\.Rds$", recursive = TRUE, full.names = FALSE)
  runs <- runs[grepl(pattern, runs)]
  key <- dirname(dirname(runs))
  minobs <- as.integer(sub(".*/minobs_([0-9]+)/run\\.Rds$", "\\1", runs))
  runs <- runs[order(key, minobs)]
  runs <- runs[!duplicated(dirname(dirname(runs)))]
  if (limit > 0L) {
    group <- paste(sub("/.*$", "", runs), sub("^.*/(karst[^/]*)/minobs_.*$", "\\1", runs))
    runs <- unlist(lapply(split(runs, group), head, limit), use.names = FALSE)
  }
  runs
}

# The optimisation record of one fit. Pairwise and state-space fits may keep
# one record per part; every part is read.
optimisation_parts <- function(opt) {
  if (is.null(opt)) return(list())
  if (!is.null(opt$stage) || !is.null(opt$status)) return(list(opt))
  if (is.list(opt) && length(opt) && all(vapply(opt, function(o) is.list(o) && !is.null(o$stage), logical(1)))) {
    return(opt)
  }
  list(opt)
}

scan_run <- function(dir, part, source, input, design, method) {
  r <- tryCatch(readRDS(file.path(dir, "run.Rds")), error = function(e) NULL)
  fit_file <- file.path(dir, "karst_fit.Rds")
  row <- data.frame(part = part, source = source, input = input, design = design, method = method,
                    status = if (is.null(r)) "unreadable" else chr(r$status), has_fit = file.exists(fit_file),
                    error_class = NA_character_, error_message = NA_character_, convergence = NA_real_,
                    n_parts = NA_integer_, stage = NA_character_, nlminb_message = NA_character_,
                    nlminb_failed = NA, failed_parts = NA_integer_, reasons = NA_character_,
                    evaluations = NA_real_, min_eigen = NA_real_, objective = NA_real_,
                    posterior_objective = NA_real_, history = NA_real_, n_candidates = NA_integer_,
                    candidates_converged = NA_integer_, other_candidate_converged = NA,
                    scales_at_start = NA, log_scales = NA_character_, fit_seconds = NA_real_,
                    path = dir, stringsAsFactors = FALSE)
  if (is.null(r)) return(row)
  if (!identical(r$status, "ok")) {
    row$error_class <- chr(r$condition_class)
    row$error_message <- clip(chr(r$message))
    return(row)
  }
  row$convergence <- num(r$convergence)
  parts <- optimisation_parts(r$optimisation)
  row$n_parts <- length(parts)
  if (length(parts)) {
    stage <- vapply(parts, function(o) chr(o$stage), character(1))
    message <- vapply(parts, function(o) chr(o$nlminb_message), character(1))
    failed <- stage == "none" | message == "nlminb failed"
    row$stage <- paste(unique(stage), collapse = ",")
    row$nlminb_message <- clip(paste(unique(message), collapse = " | "))
    row$failed_parts <- sum(failed, na.rm = TRUE)
    row$nlminb_failed <- any(failed, na.rm = TRUE)
    row$reasons <- clip(paste(unique(vapply(parts, function(o) chr(o$reasons), character(1))), collapse = " | "))
    row$evaluations <- suppressWarnings(min(vapply(parts, function(o) num(o$evaluations), numeric(1)), na.rm = TRUE))
    row$min_eigen <- suppressWarnings(min(vapply(parts, function(o) num(o$min_eigen), numeric(1)), na.rm = TRUE))
  }
  row$objective <- num(r$objective)
  row$posterior_objective <- num(r$posterior_objective)
  row$history <- num(r$history)
  hp <- r$history_profile
  if (is.data.frame(hp) && nrow(hp)) {
    row$n_candidates <- nrow(hp)
    row$candidates_converged <- sum(hp$convergence == 0, na.rm = TRUE)
    chosen <- if (is.finite(row$history)) abs(hp$history - row$history) < 1e-9 else rep(FALSE, nrow(hp))
    row$other_candidate_converged <- any(hp$convergence[!chosen] == 0, na.rm = TRUE)
  }
  row$fit_seconds <- num(r$fit_seconds)
  if (row$has_fit) {
    fit <- tryCatch(readRDS(fit_file), error = function(e) NULL)
    s <- fit$posterior$log_scale
    if (!is.null(s)) {
      row$log_scales <- paste(sprintf("%.6g", s), collapse = ",")
      row$scales_at_start <- all(abs(s - start_scale) < 1e-10)
    }
  }
  row
}

bind <- function(rows) {
  columns <- unique(unlist(lapply(rows, names)))
  do.call(rbind, lapply(rows, function(x) { for (n in setdiff(columns, names(x))) x[[n]] <- NA; x[columns] }))
}

dir.create("scan", showWarnings = FALSE)
started <- Sys.time()

# Paper round: fits/<source>/<input>/<design>/<method>/minobs_N/run.Rds
paper_root <- file.path(brc, "Results/rc/part1_paper/round_6ae2a24/fits")
paper <- one_copy(paper_root, "^[^/]+/[^/]+/[^/]+/karst[^/]*/minobs_[0-9]+/run\\.Rds$")
rows <- lapply(paper, function(run) {
  p <- strsplit(run, "/", fixed = TRUE)[[1L]]
  scan_run(file.path(paper_root, dirname(run)), "paper", p[1], p[2], p[3], p[4])
})
cat("paper:", length(rows), "fits,", format(difftime(Sys.time(), started)), "\n")

# Kester: fits/<input>/<rate>/<method>/minobs_N/run.Rds
kester_root <- file.path(brc, "Results/rc/part3_kester/fits")
kester <- one_copy(kester_root, "^[^/]+/[^/]+/karst[^/]*/minobs_[0-9]+/run\\.Rds$")
rows <- c(rows, lapply(kester, function(run) {
  p <- strsplit(run, "/", fixed = TRUE)[[1L]]
  scan_run(file.path(kester_root, dirname(run)), "kester", "kester", p[1], p[2], p[3])
}))
paper_kester <- bind(rows)
utils::write.table(paper_kester, "scan/paper_kester.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("kester:", length(kester), "fits,", format(difftime(Sys.time(), started)), "\n")

# Own round: fits/<dataset_id>__<method>.rds
own_root <- file.path(brc, "Results/rc/part2_own/round_6ae2a24/fits")
own_files <- list.files(own_root, pattern = "__karst_sparse_joint(_balance)?\\.rds$")
if (limit > 0L) own_files <- head(own_files, limit)
own <- bind(lapply(own_files, function(f) {
  r <- tryCatch(readRDS(file.path(own_root, f)), error = function(e) NULL)
  id <- sub("__karst_sparse_joint(_balance)?\\.rds$", "", f)
  method <- sub("^.*__", "", sub("\\.rds$", "", f))
  detail <- if (is.null(r)) NA_character_ else chr(r$detail)
  field <- function(name) {
    m <- regmatches(detail, regexpr(paste0(name, "=[^ ]+"), detail))
    if (length(m)) sub("^[^=]+=", "", m) else NA_character_
  }
  data.frame(dataset_id = id, method = method,
             split = sub("_.*$", "", id),
             landscape = sub("^[^_]+_(L[0-9]+)_.*$", "\\1", id),
             scenario = sub("^[^_]+_L[0-9]+_P[0-9]+_", "", id),
             status = if (is.null(r)) "unreadable" else chr(r$status),
             convergence = suppressWarnings(as.integer(field("convergence"))),
             states = suppressWarnings(as.integer(field("states"))),
             major = suppressWarnings(as.integer(field("major"))),
             seconds = if (is.null(r)) NA_real_ else num(r$seconds),
             detail = clip(detail), stringsAsFactors = FALSE)
}))
utils::write.table(own, "scan/own_records.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("own:", nrow(own), "records,", format(difftime(Sys.time(), started)), "\n")

ok <- paper_kester$status == "ok"
print(table(part = paste(paper_kester$part, paper_kester$source, paper_kester$method)[ok],
            nlminb_failed = paper_kester$nlminb_failed[ok], useNA = "ifany"))
print(table(status = paper_kester$status, part = paper_kester$part))
print(table(method = own$method, convergence = own$convergence, useNA = "ifany"))
