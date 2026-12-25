# Step 12.2 (local): the decision table; every value is read from the result files.
#   Rscript scripts/s12_decision_table.R    -> report/decision_table.tsv
suppressPackageStartupMessages(library(jsonlite))
f4 <- function(x, d = 4) formatC(x, format = "f", digits = d, flag = "+")
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE)
HR <- rd("p1_salehi/historical_replay.tsv"); IH <- rd("p1_salehi/input_horizon.tsv"); TS <- rd("p1_salehi/tv_by_source_horizon.tsv")
GS <- rd("p1_salehi/group_contributions_summary.tsv"); FB <- rd("p1_salehi/fallback.tsv"); LO <- rd("p1_salehi/loso.tsv")
MD <- fromJSON("p1_salehi/major_decision.json"); IV <- rd("p1_salehi/interval_summary.tsv")
AS <- rd("p1_alfak/summary.tsv"); AM <- rd("p1_alfak/method_status.tsv"); AI <- rd("p1_alfak/interval_summary.tsv")
OS <- rd("p1_oracle/summary.tsv"); TU <- rd("p1_oracle/truth_units.tsv")
PR <- rd("p2_design/old_regression.tsv"); PD <- rd("p2_design/power_decision.tsv"); V <- fromJSON("p2_confirm/verdict.json")
SM <- rd("p2_confirm/smoke_check.tsv"); SC <- rd("p2_confirm/seed_check.tsv"); RC <- rd("manifest/recheck.tsv")
row <- function(question, data, version, comparison, metric, threshold, denominator, value, grade, verdict, limits, files)
  data.frame(question = question, data = data, version = version, comparison = comparison, metric = metric, threshold = threshold,
             denominator = denominator, value = value, evidence_grade = grade, verdict = verdict, limitations = limits, source_files = files)
t2 <- TS[TS$source == "all" & TS$stratum == "all main", ]
ia <- IH[IH$stratum == "all", ]
gkn <- GS[GS$comparison == "K-N" & GS$stratum == "all main", ]
oo <- function(cmp, h = 30, m = "score_obs", b = "all") OS[OS$comparison == cmp & OS$horizon == h & OS$measure == m & OS$block == b, ]
as_ <- function(cmp, set = "four arms (main)") AS[AS$comparison == cmp & AS$set == set, ]
ivN <- IV[IV$method == "N" & IV$event == "major", ]
R <- rbind(
  row("历史锚点能否复现", "Salehi 6 来源（TTR collect，只读）", "历史对象 karst 1.1.3", "N−P、K−N、W−N、S−N、6 折 s、major MAE、分母",
      "nat/可判读细胞；计数", "评分容差 1e−10（6 位舍入锚点 5e−7）", "440 合格 / 62 目标 / 328 行 / 61 目标 / 6 来源；112 失败 = 62 拟合 + 50 导出",
      sprintf("%d/%d 项通过；N−P %+.6f，K−N %+.6f，W−N %+.6f", sum(HR$pass), nrow(HR), HR$recomputed[HR$item == "N-P (+0.749166)"],
              HR$recomputed[HR$item == "K-N (-0.980394)"], HR$recomputed[HR$item == "W-N (+0.001004)"]),
      "A（复算）", "历史复现", "只复算，不是新证据", "p1_salehi/historical_replay.tsv"),
  row("K 与 N 的预测分布有多接近", "Salehi 主配对", "OLD 逐种子预测（1.1.3）", "TV(K,N) 对比半块种子波动", "TV（Q 尺度）",
      "描述性：两同块 K–N 距离都超过两法半块距离最大值", sprintf("%d 行 / %d 目标 / %d 来源", t2$rows, t2$targets, t2$sources),
      sprintf("TV(K,N) 中位 %.3f [IQR %.3f–%.3f]；半块 TV(K1,K2) %.3f、TV(N1,N2) %.3f；%.1f%% 行超过波动", t2$TVQ_KN_median, t2$TVQ_KN_q25,
              t2$TVQ_KN_q75, t2$TVQ_K1K2_median, t2$TVQ_N1N2_median, 100 * t2$share_beyond_noise),
      "A（6 来源）", "开发信号：K 与 N 差异远超种子波动", "描述性判据；半块不是独立生物重复", "p1_salehi/tv_by_task.tsv; tv_by_source_horizon.tsv"),
  row("K 是否胜过 N（全组成）", "Salehi 主配对", "OLD 逐种子预测", "K−N 对数评分", "nat/可判读细胞", "—（P1 已判未达标）",
      sprintf("%d 行 / %d 目标 / 6 来源", ia$rows, ia$targets), sprintf("%s；major 组 %s、C 已见组 %s、其余 E %s、OTHER 0", f4(ia$score_K_minus_N, 3),
      f4(gkn$g1_major, 3), f4(gkn$g2_C_seen, 3), f4(gkn$g3_not_in_C, 3)), "A", "未通过（维持原 P1 判决 s = 0）",
      "组贡献只说明误差落点，不是模块归因", "p1_salehi/group_contributions_summary.tsv"),
  row("major 点预测是否值得另立验证", "Salehi 主配对", "OLD 逐种子预测", "MAE_N − MAE_K（Q 尺度，行内 major 等权）", "频率绝对误差",
      "≥ 0.005，≥ 4/6 来源为正，两种子块、原生两点子集同向，共同回退后为正", "328 行 / 61 目标 / 6 来源",
      sprintf("%s（%d/6 来源为正；种子块 %s / %s；原生两点 %s；回退 %s）；总质量绝对误差 N−K %s；删 SA039 后 %s",
              f4(MD$gain_MAE_N_minus_K), sum(unlist(MD$by_source) > 0), f4(MD$seed_block_1), f4(MD$seed_block_2), f4(MD$native_two_point),
              f4(MD$common_fallback), f4(MD$costs$total_mass_abs_err_N_minus_K), f4(LO$gain_MAE_N_minus_K[LO$dropped == "SA039"])),
      "B", MD$decision, "只在 30–60 天为正（0–15、15–30 天为负）；删去 SA039（1 个目标）后转负", "p1_salehi/major_decision.json; major_by_source.tsv; loso.tsv"),
  row("预测区间的实测覆盖", "Salehi 主配对（N，major）", "OLD 逐种子预测", "二项基线 vs 来源留出 beta-binomial", "覆盖率、区间评分",
      "描述性（名义 0.80 / 0.95）", sprintf("%d 个 major 事件 / %d 行 / 6 来源", ivN$events[1], ivN$rows[1]),
      sprintf("二项 %.3f / %.3f → BB %.3f / %.3f；区间评分 %.3f → %.3f（80%%）", ivN$coverage[ivN$model == "binomial" & ivN$level == 0.8],
              ivN$coverage[ivN$model == "binomial" & ivN$level == 0.95], ivN$coverage[ivN$model == "beta_binomial" & ivN$level == 0.8],
              ivN$coverage[ivN$model == "beta_binomial" & ivN$level == 0.95], ivN$interval_score[ivN$model == "binomial" & ivN$level == 0.8],
              ivN$interval_score[ivN$model == "beta_binomial" & ivN$level == 0.8]),
      "B（6 来源）", "开发信号：覆盖缺口缩小但仍低于名义", "不宣称新患者有名义覆盖", "p1_salehi/interval_summary.tsv; interval_rho.tsv"),
  row("K 是否胜过 ALFAK", "Salehi 原生两点小面板（21 起点）", "当前快照 1.1.4；alfakR dev2 f93b2d2", "K−ALFAK、N−ALFAK、K−N、N−P",
      "nat/可判读细胞", "描述性（开发 benchmark）", sprintf("%d 行 / %d 目标 / 6 来源（四臂共同）；入选主窗 55 行", as_("K - A")$rows, as_("K - A")$targets),
      sprintf("K−ALFAK %s（%d/6）；N−ALFAK %s；K−N %s；N−P %s；共同回退 K−ALFAK %s", f4(as_("K - A")$value, 3), as_("K - A")$sources_positive,
              f4(as_("N - A")$value, 3), f4(as_("K - N")$value, 3), f4(as_("N - P")$value, 3), f4(as_("K - A", "common fallback (all selected main rows)")$value, 3)),
      "B（小面板，嵌套于已看资料）", "开发信号：K > ALFAK，但 N 远胜两者", sprintf("1 个起点两法都失败（%s）", paste(unique(AM$traj_id[AM$fit_status != "ok"]), collapse = ",")),
      "p1_alfak/summary.tsv; method_status.tsv"),
  row("知道真实景观能提高多少", "模拟开发景观 15 个 × 2 模板", "stt 生成器快照；alfakR ABM 与原生引擎", "Oracle−N（30 天主读）",
      "nat/抽样细胞", "Oracle−N > 0、≥ 4/5 档 λ、两种子块同向", "15 景观 / 5 档 λ / 30 单元",
      sprintf("%s [%.3f, %.3f]，%d/5 档，%d/15 景观；种子块 %s / %s；15 天 %s、60 天 %s", f4(oo("Oracle-N")$value), oo("Oracle-N")$boot_lo, oo("Oracle-N")$boot_hi,
              oo("Oracle-N")$lambdas_positive, oo("Oracle-N")$landscapes_positive, f4(oo("Oracle-N", b = "b1")$value), f4(oo("Oracle-N", b = "b2")$value),
              f4(oo("Oracle-N", 15)$value), f4(oo("Oracle-N", 60)$value)),
      "C（只有模拟真值）", "开发信号：Oracle 稳健为正", "两个观测模板；不能转述为 Salehi 的真实选择强度", "p1_oracle/summary.tsv; decision.md"),
  row("两点拟合恢复了多少", "同上", "同上", "K−N；(K−N)/(Oracle−N)", "nat/抽样细胞", "描述性", "同上",
      sprintf("K−N %s（%d/5 档）；比值 %.2f；Oracle_mean−N %s，Oracle−Oracle_mean %s；K 的 C 加权分裂率 / 真值 中位 %.2f", f4(oo("K-N")$value),
              oo("K-N")$lambdas_positive, oo("K-N")$value / oo("Oracle-N")$value, f4(oo("Oracle_mean-N")$value), f4(oo("Oracle-Oracle_mean")$value),
              stats::median(TU$rate_ratio_K_over_Oracle)),
      "C", "未恢复：K 不胜 N，后续优先查估计和导出（含整体速率）", "原生引擎与表驱动一致（Oracle_native−Oracle 约 0）", "p1_oracle/summary.tsv; truth_units.tsv"),
  row("P2 开发回归与功效", "OLD 100 景观（只读）", "OLD 评分记录", "旧集回归；功效（保留景观间变异）", "计数、比值、通过概率",
      "回归全部通过；两假设、主推演与敏感性的无条件半效应通过率都 ≥ 0.80", "100 景观 / 800 core",
      sprintf("回归 %d/%d；n = %d/档（主推演 H1 %.3f、H2 %.3f；敏感性 H1 %.3f、H2 %.3f）", sum(PR$pass, na.rm = TRUE), sum(!is.na(PR$pass)), PD$n_per_lambda[PD$chosen][1],
              PD$H1_pass[PD$chosen & PD$scenario == "swap_half"], PD$H2_pass[PD$chosen & PD$scenario == "swap_half"],
              PD$H1_pass[PD$chosen & PD$scenario == "sensitivity"], PD$H2_pass[PD$chosen & PD$scenario == "sensitivity"]),
      "A（复算）", "通过（冻结 n = 60）", "功效是对已看旧数据的重抽", "p2_design/old_regression.tsv; power_decision.tsv"),
  row("H1 邻边方向（T−B）", "新 GRF 300 景观（种子 287001–287300）", "karst 1.1.4 快照；冻结 11:16:08", "T−B 方向正确率差", "比例差",
      "≥ 0.05 且单侧下界 > 0", sprintf("%d 景观 / %d core / %d 条边", V$landscapes, V$core, V$edges),
      sprintf("%s [%.4f, %.4f]", f4(V$H1$H1), V$H1$H1_lower, V$H1$H1_upper), "确认（独立模拟）", V$H1_verdict,
      "GRF 模拟；方向信息，T 的数值误差高于 B", "p2_confirm/verdict.json; per_lambda.tsv"),
  row("H2 平滑景观数值误差（C1/B）", "同上，λ 1.2、1.6", "同上", "C1/B RMSE 比", "比值", "≤ 0.95 且单侧上界 < 1",
      sprintf("120 景观 / %d 原生 D 节点（全五档）", V$native_D), sprintf("%.4f [%.4f, %.4f]", V$H2$H2, V$H2$H2_lower, V$H2$H2_upper),
      "确认（独立模拟）", V$H2_verdict, "只限较平滑 GRF；λ 不能用于真实数据选模型", "p2_confirm/verdict.json; per_lambda.tsv"),
  row("独立复算", "本轮全部原始输出", "—", "重读原始输出复算", "—", "全部通过", sprintf("%d 项", nrow(RC)), sprintf("%d/%d 通过", sum(RC$pass), nrow(RC)),
      "—", if (all(RC$pass)) "通过" else "未通过", "—", "manifest/recheck.tsv")
)
utils::write.table(R, "report/decision_table.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat(nrow(R), "rows\n"); print(R[, c("question", "value", "verdict")], right = FALSE)
