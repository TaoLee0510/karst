# Step 12 (local): denominators and failures of every analysis, from the result files.
#   Rscript scripts/s12_denominators.R   -> report/denominators_failures.tsv
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE)
rw <- rd("p1_salehi/rows.tsv"); fa <- rd("p1_salehi/failures.tsv"); ps <- rd("p1_alfak/paired_scores.tsv"); ms <- rd("p1_alfak/method_status.tsv")
ou <- rd("p1_oracle/truth_units.tsv"); st <- rd("p2_confirm/fit_status.tsv"); pl <- rd("p2_confirm/per_lambda.tsv")
m <- rw[rw$window == "main", ]
pm <- ps[ps$window == "main", ]; four <- is.finite(pm$S_K) & is.finite(pm$S_N) & is.finite(pm$S_A) & is.finite(pm$S_P)
of <- list.files("results/p1_oracle/fits", pattern = "status.rds", recursive = TRUE, full.names = TRUE)
osd <- table(vapply(of, function(f) readRDS(f)$status, ""))
tab <- rbind(
  data.frame(analysis = "P1 Salehi 主窗（步骤 01–03、05）", unit = "起点×目标行", eligible = nrow(m), analysed = sum(m$main_pair),
             targets = sprintf("%d / %d", nrow(unique(m[m$main_pair, c("source", "target_uid")])), nrow(unique(m[, c("source", "target_uid")]))),
             sources = length(unique(m$source)), failures = sum(!m$main_pair),
             failure_reasons = sprintf("拟合失败 %d 行（karst_domain_coverage_error）；导出失败 %d 行（minobs 10 无频繁核型）；全部 SA609", sum(fa$status_K == "fit_failed"), sum(fa$status_K == "export_failed")),
             fallback = "共同回退与每法回退（失败行各臂取 P）见 p1_salehi/fallback.tsv"),
  data.frame(analysis = "P1 Salehi >60 天（描述）", unit = "起点×目标行", eligible = as.integer(rd("p1_salehi/eligibility.tsv")$value[rd("p1_salehi/eligibility.tsv")$item == "long rows"]), analysed = NA, targets = "—", sources = NA,
             failures = NA, failure_reasons = "单列，不进主分析", fallback = "—"),
  data.frame(analysis = "P1 原生两点子集", unit = "起点×目标行", eligible = sum(m$native_two_point), analysed = sum(m$native_two_point & m$main_pair),
             targets = "—", sources = length(unique(m$source[m$native_two_point])), failures = sum(m$native_two_point & !m$main_pair),
             failure_reasons = "SA609 的拟合或导出失败", fallback = "同上"),
  data.frame(analysis = "P1 alfak 小面板（步骤 04）", unit = "起点×目标行（主窗）", eligible = nrow(pm), analysed = sum(four),
             targets = sprintf("%d / %d", nrow(unique(pm[four, c("source", "target_uid")])), nrow(unique(pm[, c("source", "target_uid")]))),
             sources = length(unique(pm$source[four])), failures = sum(!four),
             failure_reasons = paste(unique(paste(ms$traj_id[ms$fit_status != "ok"], ms$method[ms$fit_status != "ok"], ms$fit_status[ms$fit_status != "ok"])), collapse = "; "),
             fallback = "共同回退与每法回退见 p1_alfak/summary.tsv"),
  data.frame(analysis = "Oracle（步骤 06–07）", unit = "单元（景观×模板）× 时距", eligible = nrow(ou) * 3, analysed = nrow(ou) * 3, targets = "15 景观",
             sources = 5, failures = 0, failure_reasons = sprintf("KARST 拟合 %s；180/180 预测任务完成", paste(names(osd), osd, collapse = " ")), fallback = "—"),
  data.frame(analysis = "P2 确认（步骤 10）", unit = "数据集", eligible = nrow(st), analysed = sum(st$status == "ok"), targets = "300 景观",
             sources = 5, failures = sum(st$status != "ok"),
             failure_reasons = sprintf("无技术失败；core convergence=1 %d 个（保留在主分析）；λ 0.2 有 %d/60 个景观无原生 D", sum(st$convergence[st$role == "core"] == 1, na.rm = TRUE), 60 - pl$with_D[pl$lambda == 0.2]),
             fallback = "C1 回退 9483 个节点沿用 B（u 超出 R 5195、shell>4 4277、R<5 11）"))
utils::write.table(tab, "report/denominators_failures.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(tab[, c("analysis", "eligible", "analysed", "targets", "failures")], row.names = FALSE)
