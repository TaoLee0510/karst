# Step 07.5-07.6 (local): Oracle / K / N / P comparison on the 15 development
# landscapes, from results/p1_oracle/collect/collect.rds and engine_checks.rds.
#   Rscript scripts/o_score.R
# Paired differences per unit x horizon (same sampled D, same pi, same E); then
# templates equal within a landscape -> landscapes equal within lambda -> lambdas
# equal. Main reading: 30 days, score on the sampled D. Descriptive bootstrap:
# landscapes resampled within lambda (2000, seed 295001), units of a landscape kept together.
# Output p1_oracle/{paired_scores, by_landscape, summary, engine_checks, truth_units, blind_inputs}.tsv,
#   decision.md, oracle_vs_k.pdf
x <- readRDS("results/p1_oracle/collect/collect.rds")
RW <- x$rows; units <- x$units
D <- readRDS("inputs/oracle_design.rds")
cmp <- list("Oracle-N" = c("Oracle", "N"), "K-N" = c("K", "N"), "Oracle-K" = c("Oracle", "K"), "N-P" = c("N", "P"),
            "Oracle_mean-N" = c("Oracle_mean", "N"), "Oracle-Oracle_mean" = c("Oracle", "Oracle_mean"),
            "Oracle_native-N" = c("Oracle_native", "N"), "Oracle_native-Oracle" = c("Oracle_native", "Oracle"),
            "Native_trueC-Oracle_native" = c("Native_trueC", "Oracle_native"), "K-P" = c("K", "P"), "Oracle-P" = c("Oracle", "P"))
get <- function(arm, block, col) { d <- RW[RW$arm == arm & RW$block == block, ]; stats::setNames(d[[col]], paste(d$unit, d$horizon)) }
keys <- unique(paste(RW$unit, RW$horizon))
ps <- list()
for (nm in names(cmp)) for (block in c("all", "b1", "b2")) for (col in c("score_obs", "score_true", "tv_obs", "tv_true", "mae_major_obs", "mae_major_true")) {
  a <- get(cmp[[nm]][1], block, col)[keys]; b <- get(cmp[[nm]][2], block, col)[keys]
  if (block != "all" && "P" %in% cmp[[nm]]) b <- get(cmp[[nm]][2], "all", col)[keys]
  ps[[length(ps) + 1L]] <- data.frame(key = keys, comparison = nm, block = block, measure = col, diff = unname(a - b))
}
PS <- do.call(rbind, ps)
PS$unit <- sub(" .*$", "", PS$key); PS$horizon <- as.integer(sub("^.* ", "", PS$key))
PS <- merge(PS, D[, c("unit", "landscape_id", "wavelength", "template")], by = "unit")
utils::write.table(PS, "p1_oracle/paired_scores.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
agg <- function(d) { # d: rows of one comparison/measure/block/horizon
  L <- stats::aggregate(diff ~ landscape_id + wavelength, d, mean)              # templates equal
  W <- stats::aggregate(diff ~ wavelength, L, mean)                               # landscapes equal
  list(overall = mean(W$diff), by_lambda = stats::setNames(W$diff, W$wavelength), landscapes = L) }
BL <- list(); SU <- list()
set.seed(295001)
lands <- unique(D[, c("landscape_id", "wavelength")])
boot_idx <- lapply(split(lands$landscape_id, lands$wavelength), function(v) replicate(2000, sample(v, length(v), replace = TRUE)))
for (nm in names(cmp)) for (col in c("score_obs", "score_true", "tv_obs", "tv_true", "mae_major_obs")) for (h in c(15L, 30L, 60L)) for (block in c("all", "b1", "b2")) {
  d <- PS[PS$comparison == nm & PS$measure == col & PS$horizon == h & PS$block == block & is.finite(PS$diff), ]
  if (!nrow(d)) next
  a <- agg(d)
  if (block == "all") BL[[length(BL) + 1L]] <- data.frame(comparison = nm, measure = col, horizon = h, a$landscapes)
  lm <- stats::setNames(a$landscapes$diff, a$landscapes$landscape_id)
  bs <- if (block == "all") vapply(1:2000, function(r) mean(vapply(names(boot_idx), function(w) mean(lm[boot_idx[[w]][, r]], na.rm = TRUE), 0)), 0) else NA
  SU[[length(SU) + 1L]] <- data.frame(comparison = nm, measure = col, horizon = h, block = block, value = a$overall,
    lambdas_positive = sum(a$by_lambda > 0), landscapes_positive = sum(a$landscapes$diff > 0), landscapes = nrow(a$landscapes),
    boot_lo = if (block == "all") unname(stats::quantile(bs, 0.025, na.rm = TRUE)) else NA,
    boot_hi = if (block == "all") unname(stats::quantile(bs, 0.975, na.rm = TRUE)) else NA,
    by_lambda = paste(sprintf("%s:%+.4f", names(a$by_lambda), a$by_lambda), collapse = " "))
}
BLT <- do.call(rbind, BL); SUT <- do.call(rbind, SU)
utils::write.table(BLT, "p1_oracle/by_landscape.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(SUT, "p1_oracle/summary.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# engine checks, truth units, blind inputs
ec <- readRDS("results/p1_oracle/engine_checks.rds")
ect <- rbind(data.frame(check = "conservation", item = ec$conservation$engine, value = ec$conservation$max_abs_freq_error),
             data.frame(check = "constant vs neutral", item = ec$constant$item, value = ec$constant$value),
             data.frame(check = "one-day growth (mean of 20 seeds)", item = paste(ec$growth$karyotype, "f =", signif(ec$growth$fitness, 4)),
                        value = sprintf("alfakR %.4f, generator %.4f, log1p(f dt)/dt %.4f", ec$growth$alfakR_rate, ec$growth$generator_rate, ec$growth$expected)),
             data.frame(check = "seeds", item = ec$seeds$item, value = ec$seeds$range))
um <- stats::aggregate(u ~ arm + horizon, RW[RW$block == "all", ], mean)
ect <- rbind(ect, data.frame(check = "forecast mass outside E (mean over units)", item = paste(um$arm, um$horizon, "d"), value = signif(um$u, 4)),
             data.frame(check = "true D mass outside E (mean over units)", item = c("15 d", "30 d", "60 d"),
                        value = signif(c(mean(units$true_other_15), mean(units$true_other_30), mean(units$true_other_60)), 4)))
utils::write.table(ect, "p1_oracle/engine_checks.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
tu <- merge(units, D[, c("unit", "landscape_id", "wavelength", "template", "interval", "depth_A", "depth_C", "depth_D")], by = "unit")
tu$rate_ratio_K_over_Oracle <- tu$rate_C_K / tu$rate_C_Oracle
utils::write.table(tu, "p1_oracle/truth_units.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
bi <- do.call(rbind, lapply(sort(D$alias), function(a) { b <- readRDS(file.path("results/p1_oracle/blind", paste0(a, ".rds")))
  data.frame(alias = a, fields = paste(sort(names(b)), collapse = ","), karyotypes = nrow(b$counts), cells_A = sum(b$counts[, 1]),
             cells_C = sum(b$counts[, 2]), interval = b$interval, beta = format(b$beta, digits = 17)) }))
utils::write.table(bi, "p1_oracle/blind_inputs.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# figure: per landscape, 30 days, Oracle-N vs K-N (score on sampled D)
f <- BLT[BLT$measure == "score_obs" & BLT$horizon == 30L & BLT$comparison %in% c("Oracle-N", "K-N"), ]
w <- reshape(f[, c("comparison", "landscape_id", "wavelength", "diff")], idvar = c("landscape_id", "wavelength"), timevar = "comparison", direction = "wide")
grDevices::pdf("p1_oracle/oracle_vs_k.pdf", width = 6, height = 6)
cols <- c("0.2" = "#1b9e77", "0.4" = "#d95f02", "0.8" = "#7570b3", "1.2" = "#e7298a", "1.6" = "#66a61e")
lim <- range(c(w$`diff.Oracle-N`, w$`diff.K-N`, 0), na.rm = TRUE)
graphics::plot(w$`diff.Oracle-N`, w$`diff.K-N`, pch = 16, col = cols[as.character(w$wavelength)], xlim = lim, ylim = lim,
               xlab = "Oracle - N (nat per sampled cell, 30 d)", ylab = "K - N (nat per sampled cell, 30 d)",
               main = "15 development landscapes, templates averaged")
graphics::abline(h = 0, v = 0, lty = 2, col = "grey50"); graphics::abline(0, 1, lty = 3, col = "grey50")
graphics::legend("topleft", paste("lambda", names(cols)), pch = 16, col = cols, bty = "n")
grDevices::dev.off()
s <- function(nm, col = "score_obs", h = 30L, block = "all") SUT[SUT$comparison == nm & SUT$measure == col & SUT$horizon == h & SUT$block == block, ]
on <- s("Oracle-N"); kn <- s("K-N")
oracle_robust <- on$value > 0 && on$lambdas_positive >= 4 && s("Oracle-N", block = "b1")$value > 0 && s("Oracle-N", block = "b2")$value > 0
k_consistent <- kn$value > 0 && kn$lambdas_positive >= 4
om <- s("Oracle_mean-N"); onat <- s("Oracle_native-N")
rate_or_engine_flag <- (om$value > 0) != (on$value > 0) || (onat$value > 0) != (on$value > 0)
reading <- if (!oracle_robust) "Oracle 相对 N 没有稳健优势：该观测设计（两模板、30 天）对选择信号的分辨能力有限" else
  if (!k_consistent) "Oracle 稳健为正而 K 相对 N 没有一致优势：后续优先查估计和导出" else "Oracle 与 K 相对 N 都为正"
if (rate_or_engine_flag) reading <- paste0(reading, "；同平均率真值或原生引擎给出不同方向：优先查整体速率和传播条件")
ratio <- if (oracle_robust) kn$value / on$value else NA
writeLines(c("# Oracle 开发判读（步骤 07.6，描述性）", "",
  sprintf("- 主读数（30 天，抽样 D 的对数评分，模板 → 景观 → λ 等权）：Oracle−N %+.4f（%d/5 档 λ 为正，%d/15 个景观为正；种子块 %+.4f / %+.4f）", on$value, on$lambdas_positive, on$landscapes_positive, s("Oracle-N", block = "b1")$value, s("Oracle-N", block = "b2")$value),
  sprintf("- K−N %+.4f（%d/5 档 λ 为正）；Oracle−K %+.4f；N−P %+.4f", kn$value, kn$lambdas_positive, s("Oracle-K")$value, s("N-P")$value),
  sprintf("- 同平均率真值 Oracle_mean−N %+.4f；原生引擎 Oracle_native−N %+.4f", om$value, onat$value),
  sprintf("- Oracle 稳健为正：%s；K 相对 N 一致占优：%s", oracle_robust, k_consistent),
  sprintf("- 比值 (K−N)/(Oracle−N)：%s", if (is.na(ratio)) "不描述（Oracle−N 不稳健为正）" else sprintf("%.3f（不截断）", ratio)),
  paste0("- 判读：", reading), "", "这些是模拟开发结果，不能转述成 Salehi 的真实选择强度。"), "p1_oracle/decision.md")
print(SUT[SUT$measure == "score_obs" & SUT$block == "all", c("comparison", "horizon", "value", "lambdas_positive", "landscapes_positive", "boot_lo", "boot_hi")], row.names = FALSE)
cat(readLines("p1_oracle/decision.md"), sep = "\n")
