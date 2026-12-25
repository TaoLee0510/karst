# Predicted time of the UNPATCHED simulator for the full runs, from the counters of the patch-B runs (same draws).
#   loop   = a * divisions + b(landscape) * clone-steps     (a, b from the unpatched short runs in out/profile.tsv)
#   record = k * sum over record days of clones^2
# k: Mac value from out/big_record.tsv; HPC value solved from "G-w0p8 lit3 about 153 min" (full + 25% + 50% runs).
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/sideline_alfak_lit4/speed/code/lib.R")
P <- read.delim(file.path(D, "out/profile.tsv")); u <- P[P$pkg == "kprof" & P$lib == "lib_gcc" & P$end <= 60, ]; u$loop <- u$elapsed - u$t_record
fit <- lm(loop ~ 0 + divisions + clone_steps:landscape, u); print(signif(coef(fit) * 1e6, 3))
a <- coef(fit)[[1]]; b <- coef(fit)[-1]; names(b) <- sub("clone_steps:landscape", "", names(b))
full <- P[P$pkg == "kprofB" & P$end == 510, ]
E <- do.call(rbind, lapply(seq_len(nrow(full)), function(i) { f <- full[i, ]
  p <- readRDS(file.path(D, "out", sprintf("prof_kprofB_lib_gcc_%s_%s_510.rds", f$landscape, f$rate))); rs <- as.integer(RD * 10); after <- c(p$clones[-1], f$last_clones)  # clones at the end of a step = clones at the start of the next
  one <- function(e) { q <- p$step <= e * 10; c(loop = a * sum(p$divisions[q]) + b[[f$landscape]] * sum(p$clones[q]), n2 = sum(after[rs[RD <= e]]^2)) }
  x <- one(510); y <- x + one(120) + one(251)
  cyc <- sum(after[p$step > 2550]^2) / sum(p$step > 2550) * 31   # expected sum of squares if the 31 record days fell at random in the second half
  data.frame(landscape = f$landscape, rate = f$rate, patched_s = f$elapsed, clone_steps = f$clone_steps, mean_clones = round(mean(p$clones)), max_clones = f$max_clones, max_recorded = max(after[rs]),
    loop_s = x[["loop"]], n2_full = x[["n2"]], n2_3runs = y[["n2"]], loop3_s = y[["loop"]], n2_random_days = cyc) }))
g <- E[E$landscape == "G-w0p8" & E$rate == "lit3", ]; cat("k on the HPC that gives 153 min for G-w0p8 lit3, loop 1x / 2x / 3x the Mac's (ns):", signif((153 * 60 - c(1, 2, 3) * g$loop3_s) / g$n2_3runs * 1e9, 3), "\n")
# Independent check: the HPC probe of MG-cont-P4-g lit3, same seed (log/MAIN.md 12:2x): 553 s to day 120, 1,248 s to day 251, about 2,141 s (3,942 - 553 - 1,248) to day 510.
p <- readRDS(file.path(D, "out/prof_kprofB_lib_gcc_MG-cont-P4-g_lit3_510.rds")); after <- c(p$clones[-1], NA); after[5100] <- full$last_clones[full$landscape == "MG-cont-P4-g" & full$rate == "lit3"]
h <- data.frame(end = c(120, 251, 510), hpc = c(553, 1248, 2141)); h$loop <- sapply(h$end, function(e) { q <- p$step <= e * 10; a * sum(p$divisions[q]) + b[["MG-cont-P4-g"]] * sum(p$clones[q]) })
h$n2 <- sapply(h$end, function(e) sum(after[RD[RD <= e] * 10]^2)); h$hpc_minus_k19 <- h$hpc - 19e-9 * h$n2; h$ratio_loop_k19 <- h$hpc_minus_k19 / h$loop; h$ratio_loop_k3.3 <- (h$hpc - 3.3e-9 * h$n2) / h$loop; print(h, digits = 4)
print(summary(lm(hpc ~ 0 + loop + n2, h))$coefficients)
# The HPC model: 1.27 * loop + 18.6 ns * sum of clones^2, for one full run and for the pilot task (full + 25% + 50% runs)
R <- E; R$mac_unpatched_h <- round((E$loop_s + 8e-9 * E$n2_full) / 3600, 2); R$hpc_full_h <- round((1.27 * E$loop_s + 18.6e-9 * E$n2_full) / 3600, 2); R$hpc_record_share <- round(18.6e-9 * E$n2_full / (3600 * R$hpc_full_h), 2)
R$hpc_task_min <- round((1.27 * E$loop3_s + 18.6e-9 * E$n2_3runs) / 60, 1); R$hpc_full_h_random_days <- round((1.27 * E$loop_s + 18.6e-9 * E$n2_random_days) / 3600, 2)
options(width = 250); print(R, digits = 3, row.names = FALSE); write.table(R, file.path(D, "out/estimate.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
