# Draw the sample of the main run (PLAN.md "Sample") and write manifest.tsv:
# one row per task (id, kind, path) with its strata. A fit drawn into more
# than one stratum is one task, counted in each.
# Rscript R/sample.R   (after R/scan_frame.R; BRC from the environment)
brc <- Sys.getenv("BRC", "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc")
set.seed(20261204L)
frame <- utils::read.delim("frame/paper_frame.tsv", stringsAsFactors = FALSE)
frame$id <- paste(frame$source, frame$input, frame$design, frame$method, sep = "__")
usable <- frame$status == "ok" & frame$has_fit
main <- usable & frame$method == "karst"
window <- ifelse(grepl("_all$|^all$", frame$design), "all", "ends")

# Positive controls: the 1.1.3 scan's rebuilds that failed at the stored mode
# or moved on from it (main root; the free-root fit is not in benchmark_rc).
positive <- c(
  "abm__w_0p2_m_5e-05_rep_89__w8_all__karst",
  "salehi__SA039U_X60_l_4_d1_0_d2_0__all__karst",
  "abm__w_0p8_m_5e-05_rep_72__w8_all__karst",
  "abm__w_0p4_m_5e-05_rep_62__w4_all__karst_state_space",
  "abm__w_1p6_m_5e-05_rep_84__w8_all__karst_state_space",
  "salehi__SA906b_X45_l_5_d1_1_d2_1__all__karst",
  "abm__w_0p8_m_5e-05_rep_52__w8_all__karst_state_space",
  "abm__w_0p2_m_5e-05_rep_62__w8_all__karst_state_space",
  "abm__w_0p2_m_5e-05_rep_19__w8_all__karst_state_space")
missing <- setdiff(positive, frame$id[usable])
if (length(missing)) stop("positive controls not found: ", paste(missing, collapse = ", "))

pick <- function(rows, k) if (length(rows) <= k) rows else rows[sample.int(length(rows), k)]
flag <- main & (frame$convergence %in% 1 | frame$posterior_restart %in% 1 |
                  (is.finite(frame$rebuild_gradient) & frame$rebuild_gradient > 1e-6))
flagged <- pick(which(flag & !frame$id %in% positive), 40L)
random_of <- function(src, k) {
  half <- k %/% 2L
  c(pick(which(main & frame$source == src & window == "all"), half),
    pick(which(main & frame$source == src & window == "ends"), k - half))
}
random <- list(abm = random_of("abm", 40L), misseg = random_of("misseg", 20L), salehi = random_of("salehi", 40L))

tasks <- data.frame(id = frame$id, kind = "paper", path = frame$path, stringsAsFactors = FALSE)
membership <- list(positive = match(positive, frame$id), flagged = flagged,
                   random_abm = random$abm, random_misseg = random$misseg, random_salehi = random$salehi)
chosen <- sort(unique(unlist(membership)))
manifest <- tasks[chosen, ]
for (s in names(membership)) manifest[[s]] <- chosen %in% membership[[s]]
manifest$random_own <- FALSE

# Own benchmark: 40 held-out datasets whose balance fit is ok in the round.
own_dir <- file.path(brc, "Results/rc/part2_own/round_6ae2a24/fits")
own_files <- list.files(own_dir, pattern = "^heldout_.*__karst_sparse_joint_balance\\.rds$")
own_ids <- sub("__karst_sparse_joint_balance\\.rds$", "", own_files)
own_ids <- own_ids[sample.int(length(own_ids))]
own_ok <- character(0)
own_convergence <- integer(0)
for (id in own_ids) {
  r <- readRDS(file.path(own_dir, paste0(id, "__karst_sparse_joint_balance.rds")))
  if (identical(r$status, "ok")) {
    own_ok <- c(own_ok, id)
    own_convergence <- c(own_convergence, as.integer(sub(".*convergence=([0-9]+).*", "\\1", r$detail)))
  }
  if (length(own_ok) == 40L) break
}
own <- data.frame(id = own_ok, kind = "own", path = NA_character_, positive = FALSE, flagged = FALSE,
                  random_abm = FALSE, random_misseg = FALSE, random_salehi = FALSE, random_own = TRUE,
                  stringsAsFactors = FALSE)
manifest <- rbind(manifest, own)
manifest$task <- seq_len(nrow(manifest))
utils::write.table(manifest, "manifest.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat(nrow(manifest), "tasks\n")
print(colSums(manifest[, c("positive", "flagged", "random_abm", "random_misseg", "random_salehi", "random_own")]))
cat("flagged pool (karst):", sum(flag & !frame$id %in% positive), "of", sum(main), "\n")
cat("own: convergence = 1 in", sum(own_convergence == 1L), "of", length(own_convergence), "\n")
