# Makes MADE-UP populations for the end-to-end test of the level `miss` (the study's dry-run populations are lit4: no karyotype but the modal one reaches 1.35%, so every `miss` row there is
# no_candidate). Nothing real: the file is the dry-run population's file with its `snapshots` replaced by made-up clone shares; every other field (row, timeline, record days, digests, run
# record) is the dry-run population's own, so the dry table's rows and the tasks work on it unchanged.
#   Rscript R/tests/make_mock_population.R SOURCE_ROOT MOCK_ROOT        (cwd: the study folder; both roots hold dry_v4_populations/<generator>/...)
a <- commandArgs(TRUE); stopifnot(length(a) == 2L)
lab <- function(i) { cn <- rep(2L, 22L); k <- (i - 1L) %% 22L + 1L; cn[k] <- cn[k] + 1L + (i - 1L) %/% 22L; paste(cn, collapse = ".") }
labs <- vapply(1:206, lab, "")
snap <- function(day) {
  # F is the modal clone; A rises, B falls, C is steady, D is above the 0.20 limit's reach (stays 0.04..0.05); E is below p_det; 200 further clones share the rest
  sh <- c(F = 0.70 - 0.004 * (day - 30), A = 0.06 + 0.003 * (day - 30), B = 0.05 - 0.0008 * (day - 30), C = 0.04, D = 0.02, E = 0.004)
  rest <- (1 - sum(sh)) / 200
  x <- round(c(sh, rep(rest, 200)) * 1e6); names(x) <- labs; x
}
for (g in c("abm_karst", "abm_alfak")) {
  f <- file.path(a[1L], "dry_v4_populations", g, paste0(g, "__MG-J4-P2-s__S160501__lit4.rds")); p <- readRDS(f)
  p$snapshots <- stats::setNames(lapply(p$record_days, snap), names(p$snapshots)); stopifnot(identical(names(p$snapshots), format(p$record_days, scientific = FALSE, trim = TRUE)))
  d <- file.path(a[2L], "dry_v4_populations", g); dir.create(d, recursive = TRUE, showWarnings = FALSE)
  saveRDS(p, file.path(d, basename(f))); file.copy(paste0(f, ".run.tsv"), file.path(d, paste0(basename(f), ".run.tsv")), overwrite = TRUE)
}
cat("mock populations written to", a[2L], "\n")
