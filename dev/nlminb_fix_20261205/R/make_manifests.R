# Task tables (PLAN.md), from the count study (FX_COUNT: scan/, manifest.tsv,
# report/step2_refits.tsv) and the paper round's task tables.
#   manifest_pilot.tsv: the 12 known failed fits, 4 own and 4 paper fits that did not fail;
#   manifest_own.tsv:   the own convergence = 1 fits not refitted by the count study, and the 11 known failures;
#   manifest_paper.tsv: 30 paper fits by stratum (bit-identity), and the failed Salehi fit.
# Rscript R/make_manifests.R   (on the HPC; seed 20261205)
count <- Sys.getenv("FX_COUNT", "/share/lab_crd/taoli/Project/karst_dev/nlminb_failed_20261205")
brc <- Sys.getenv("BRC", "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc")
set.seed(20261205L)
columns <- c("id", "kind", "dataset_id", "method", "source", "dataset", "design", "pm", "n0", "nb", "path", "group")
own_row <- function(dataset_id, method, group) {
  data.frame(id = paste0("own__", dataset_id, "__", method), kind = "own", dataset_id = dataset_id, method = method,
             source = NA, dataset = NA, design = NA, pm = NA, n0 = NA, nb = NA, path = NA, group = group,
             stringsAsFactors = FALSE)
}

# Own.
records <- utils::read.delim(file.path(count, "scan/own_records.tsv"), stringsAsFactors = FALSE)
sampled <- utils::read.delim(file.path(count, "manifest.tsv"), stringsAsFactors = FALSE)
refits <- utils::read.delim(file.path(count, "report/step2_refits.tsv"), stringsAsFactors = FALSE)
conv1 <- records[records$status == "ok" & records$convergence %in% 1L, , drop = FALSE]
rest <- conv1[!paste(conv1$dataset_id, conv1$method) %in% paste(sampled$dataset_id, sampled$method), , drop = FALSE]
known <- refits[refits$nlminb_failed %in% TRUE, , drop = FALSE]
not_failed <- refits[refits$nlminb_failed %in% FALSE & refits$fit_seconds < 60, , drop = FALSE]
not_failed <- not_failed[sample.int(nrow(not_failed), 4L), , drop = FALSE]

# Paper: the round's task rows (n0, nb, pm) for each fit.
pk <- utils::read.delim(file.path(count, "scan/paper_kester.tsv"), stringsAsFactors = FALSE)
pk <- pk[pk$part == "paper" & pk$status == "ok", , drop = FALSE]
tables <- list.files(file.path(brc, "Code/rc/paper/tasks/6ae2a24"), pattern = "^tasks_.*\\.tsv$", full.names = TRUE)
tasks <- do.call(rbind, lapply(tables, function(f) {
  t <- utils::read.delim(f, stringsAsFactors = FALSE, colClasses = c(minobs = "character"))
  t[c("source", "dataset", "design", "method", "pm", "n0", "nb")]
}))
tasks <- tasks[!duplicated(tasks[c("source", "dataset", "design", "method")]), , drop = FALSE]
paper_row <- function(rows, group) {
  m <- merge(rows[c("source", "input", "design", "method", "path")],
             tasks, by.x = c("source", "input", "design", "method"), by.y = c("source", "dataset", "design", "method"))
  if (nrow(m) != nrow(rows)) stop("paper fits without a task row: ", nrow(rows) - nrow(m))
  data.frame(id = paste("paper", m$source, m$input, m$design, m$method, sep = "__"), kind = "paper",
             dataset_id = NA, method = m$method, source = m$source, dataset = m$input, design = m$design,
             pm = m$pm, n0 = m$n0, nb = m$nb, path = m$path, group = group, stringsAsFactors = FALSE)
}
failed_paper <- pk[pk$nlminb_failed %in% TRUE, , drop = FALSE]
small <- pk[!(pk$nlminb_failed %in% TRUE) & is.finite(pk$fit_seconds) & pk$fit_seconds <= 900, , drop = FALSE]
strata <- data.frame(source = rep(c("abm", "misseg", "salehi"), each = 3),
                     method = rep(c("karst", "karst_pairwise", "karst_state_space"), 3),
                     n = c(6, 4, 4, 4, 2, 2, 4, 2, 2))
draw <- function(source, method, n) {
  pool <- small[small$source == source & small$method == method, , drop = FALSE]
  half <- n %/% 2
  c1 <- which(pool$convergence %in% 1)
  c0 <- which(pool$convergence %in% 0)
  pick <- c(c1[sample.int(length(c1), min(half, length(c1)))])
  pick <- c(pick, c0[sample.int(length(c0), min(n - length(pick), length(c0)))])
  pool[pick, , drop = FALSE]
}
check_paper <- do.call(rbind, lapply(seq_len(nrow(strata)), function(i) draw(strata$source[i], strata$method[i], strata$n[i])))

paper_check <- paper_row(check_paper, "bit_identity")
pilot <- rbind(
  do.call(rbind, lapply(seq_len(nrow(known)), function(i) own_row(known$dataset_id[i], known$method[i], "known_failed"))),
  paper_row(failed_paper, "known_failed"),
  do.call(rbind, lapply(seq_len(nrow(not_failed)), function(i) own_row(not_failed$dataset_id[i], not_failed$method[i], "not_failed"))),
  paper_check[c(which(paper_check$source == "abm" & paper_check$method == "karst")[1],
                which(paper_check$method == "karst_pairwise")[1], which(paper_check$method == "karst_state_space")[1],
                which(paper_check$source == "salehi" & paper_check$method == "karst")[1]), , drop = FALSE])
own <- rbind(
  do.call(rbind, lapply(seq_len(nrow(rest)), function(i) own_row(rest$dataset_id[i], rest$method[i], "remaining"))),
  do.call(rbind, lapply(seq_len(nrow(known)), function(i) own_row(known$dataset_id[i], known$method[i], "known_failed"))))
paper <- rbind(paper_check, paper_row(failed_paper, "known_failed"))
for (name in c("pilot", "own", "paper")) {
  m <- get(name)[columns]
  m <- cbind(task = seq_len(nrow(m)), m)
  stopifnot(!anyDuplicated(m$id))
  utils::write.table(m, paste0("manifest_", name, ".tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(name, nrow(m), "tasks\n")
  print(table(m$kind, m$group))
}
cat("own record CPU-h of the remaining fits:", sum(rest$seconds) / 3600, "\n")
