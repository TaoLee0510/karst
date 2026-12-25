# K1 (PLAN.md 7.4): families 0-8 return bit-identical fitness on 10,000 random karyotypes each, and
# both ABMs reproduce trajectories bit for bit. "Old" = the review round's unmodified code (copies in
# landscape/code/orig, library build/lib_rvsim_old); "new" = this study's code. Both halves are run
# by K1_part.R from the same seeds (landscapes, karyotypes, ABM seeds); K1.R compares them.
#   Rscript K1_part.R old; Rscript K1_part.R new; Rscript K1.R
# The comparison with the review round's *stored* trajectories reads benchmark_rc/Results, which is
# sealed for developers; it is the replay gate of C7 (landscape/hpc/k1_replay_compare.R).
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
source(file.path(STUDY, "R", "kn_guard.R"))
kn_guard_install(sealed = file.path(STUDY, "isolation", "SEALED.tsv"), allowed = STUDY)
out <- file.path(STUDY, "landscape", "checks", "out")
old <- readRDS(file.path(out, "K1_old.rds")); new <- readRDS(file.path(out, "K1_new.rds"))
res <- data.frame(check = character(), pass = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(n, p, d = "") { res[nrow(res) + 1L, ] <<- list(n, isTRUE(p), d); cat(sprintf("%s  %s  %s\n", if (isTRUE(p)) "PASS" else "FAIL", n, d)) }
chk("constructors: landscapes of families 0-8 are identical objects (old R code vs new R code)", identical(old$landscapes, new$landscapes),
    sprintf("%d landscapes", length(old$landscapes)))
for (f in names(old$fit)) {
  o <- old$fit[[f]]; n <- new$fit[[f]]
  chk(sprintf("family %s: fitness bit-identical, GRF style 0 and 1, and viability, %d karyotypes", f, nrow(o$K)),
      identical(o$K, n$K) && identical(o$f0, n$f0) && identical(o$f1, n$f1) && identical(o$viable, n$viable),
      sprintf("%d viable, %d with f <= 0 (style 0)", sum(o$viable), sum(o$f0 <= 0)))
}
chk("ABMs: every trajectory (snapshots, passages, passage snapshots) bit-identical, both simulators", identical(old$runs, new$runs),
    sprintf("%d trajectories (families G A E D N P T K S x 2 simulators, plus per-chromosome rates), 40 days, 5e4 founders", length(old$runs)))
for (nm in names(old$runs)) chk(paste("trajectory", nm), identical(old$runs[[nm]], new$runs[[nm]]),
                                sprintf("%d snapshots, %d passages, last snapshot %d clones", length(new$runs[[nm]]$snapshots), nrow(new$runs[[nm]]$passages),
                                        length(new$runs[[nm]]$snapshots[[length(new$runs[[nm]]$snapshots)]])))
utils::write.table(res, file.path(out, "K1_results.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("K1: %d of %d checks pass\n", sum(res$pass), nrow(res)))
