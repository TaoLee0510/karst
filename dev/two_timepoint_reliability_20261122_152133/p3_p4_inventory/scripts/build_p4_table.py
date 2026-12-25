"""Write p4_measurement_map.tsv (step 12C inventory). Hand-entered from the sources in
sources/manifest.tsv; nothing is estimated here.

Usage: python3 -I build_p4_table.py <out.tsv>
"""
import sys

COLS = ["row_id", "dataset_id", "doi_or_accession", "dataset_description", "quantity", "availability",
        "file_or_key", "access_level", "supports", "missing", "status", "notes"]

B21 = "10.1038/s41588-021-00891-2; Zenodo 10.5281/zenodo.4732372; CIN_PDO 10.5281/zenodo.4762533 / github ucl-cssb/CIN_PDO@57b06e5a"
EGA = "EGAS00001003812（DAC EGAC00001000432）"
H26 = "10.1371/journal.pgen.1012210; SRA PRJNA1414607"
W24 = "10.1038/s41588-024-01665-2; SRA PRJNA634423; github emmavwatson/NatGen2024@18b7b015"

D1 = "B21-3DLS-imaged"
D1_DESC = "PDTO-9 3D Live-Seq 成像谱系+全部细胞 scDNA：#1 27112018（23 个细胞，21 个测序成功）、#4 09042019_1（25/25）、#5 09042019_2（13/12）、#7 04032020（19/18）"
D2 = "B21-photoconverted"
D2_DESC = "单次分裂成像后光转换两个子细胞并测序，剩余细胞合为 bulk；每次分裂来自不同类器官"
D3 = "B21-clonal-PDTO-scDNA"
D3_DESC = "未成像的克隆类器官全细胞 scDNA：PDTO-9 #2、#3、#6、#8；PDTO-19b #1–#4；另有新鲜 CRC 腺体 C274（2 组）与正常隐窝 C575B"
D4 = "B21-60trees"
D4_DESC = "转盘共聚焦长时成像的 60 棵谱系树（无测序），用于错误分裂后出生率变化的似然比检验"
D5 = "B21-organoid-forming"
D5_DESC = "同一亲本克隆类器官的单细胞：部分直接测序（11012021_#1 57 个、12012021_#2 79 个），其余单细胞培养 9 天成类器官后 bulk 测序（#1-bulk 79 个、#2-bulk 34 个）"
H = "H26-yeast"
H_DESC = "二倍体酵母 CAN1/VIO 系统：逐染色体单体形成率 μA、回复率 μR、相对适应度 ωA；CEN4-tetO 活细胞成像"
W = "W24-reversine-pool"
W_DESC = "hTERT-HMEC/RPTEC 经 reversine 48 h 处理后的单细胞 DNA 测序（HMEC 109、RPTEC 82 个细胞）与克隆生长实验"

M = "每分裂／每可追踪染色体错分离"
R = "分裂率"
N = "仅群体净增长"
X = "不支持（辅助字段）"

ROWS = [
    # ---- D1: imaged 3D Live-Seq trees ----
    ["P4-001", D1, B21, D1_DESC, "母女配对", "是（成像谱系树的父子节点）",
     "CIN_PDO data/trees/4trees/dataset_<ID>_divtree.txt（parent, child, time）、dataset_<ID>_full_elist.txt（type, parent, child, length）、dataset_<ID>.nwk",
     "公开", M, "叶节点与测序细胞 ID 的对照表（见 P4-010）", "已核实", "已读 20190409_2 与 20181127 两套文件；其余两套只见于仓库目录"],
    ["P4-002", D1, B21, D1_DESC, "分裂事件时间", "是（分支长度，单位为帧，×3 得分钟）",
     "dataset_<ID>.nwk 与 *_full_elist.txt 的 length 列；*_divtree_blenratio.txt（type, time, after, before, after21, after22）",
     "公开", R, "无；末端分支在成像结束处截尾，需按截尾处理", "已核实",
     "data/README.md 写明帧长 3 min；起点为接种约 30 h 后的双细胞"],
    ["P4-003", D1, B21, D1_DESC, "可追踪染色体", "是（每个测序细胞 1–22、X 的 1 Mb 可变 bin 整数拷贝数）",
     "Zenodo dataset_P9T_<ID>.csv（列 CHR;START;END;<细胞 ID>…，分号分隔）；CIN_PDO dataset_<ID>.txt（片段表）",
     "公开", M, "无", "已核实", "已读 dataset_P9T_20190409_2.csv：12 个细胞列，23 条染色体，拷贝数取值 1–5；md5 与 Zenodo 一致"],
    ["P4-004", D1, B21, D1_DESC, "可判定分裂数", "部分（树中每次分裂有类型 N/LC/AB/MP 或 E/N；能在 CN 上判定的只限两侧子细胞谱系都已测序且能定位的分裂）",
     "*_full_elist.txt type 列；data/README.md 汇总（#1 9 次错误、#4 13 次、#5 7 次、#7 11 次）", "公开", M,
     "叶节点↔细胞 ID 对照（同 P4-010）", "部分核实", "正文称多数 CNA 可匹配多个分支，只有沿光转换支的事件能精确定位"],
    ["P4-005", D1, B21, D1_DESC, "绝对活细胞数", "部分（每个类器官最终细胞数，及树中随时间的细胞数）",
     "Overview_datasets.xlsx 工作表 Overview_datasets 第 6–17 行列 PDTO/gland size；树文件", "公开", N,
     "没有跨传代的群体绝对计数序列", "已核实", "只能描述单个类器官早期增长"],
    ["P4-006", D1, B21, D1_DESC, "死亡记录", "部分（只有文字计数：#1 与 #7 各 1 次死亡）",
     "CIN_PDO data/README.md 数据汇总表", "公开", X, "逐细胞死亡时间与身份；树按纯出生树处理", "已核实", "不足以估死亡率"],
    ["P4-007", D1, B21, D1_DESC, "培养条件", "是", "论文 Methods（Patient-derived organoid culture；Confocal live-cell microscopy）",
     "公开", X, "无", "已核实", "BME，含 Noggin、R-spondin1、EGF 等；单细胞接种 30 h 后开始 3 min/帧成像"],
    ["P4-008", D1, B21, D1_DESC, "失访", "部分（每组挑取、测序、成功测序细胞数；末端截尾）",
     "Overview_datasets.xlsx 第 4–17 行列 # Handpicked cells、# sequenced cells、# succesfully sequenced cells", "公开", X,
     "未成功测序细胞的身份", "已核实", "例如 #5：13 个细胞中 12 个测序成功"],
    ["P4-009", D1, B21, D1_DESC, "测量误差", "否（无每细胞 CN 误差；只有 QC 排除与 ≥25 Mb、偏离 >0.6 的判定规则）",
     "论文 Methods Genomic analysis；原始 BAM 在 EGA", "受控访问（BAM）", X,
     "原始读段（" + EGA + "）与检出灵敏度；4 个细胞 15–30× 深测序只用于该事件", "已核实", "整条单拷贝变化的漏检率未知"],
    ["P4-010", D1, B21, D1_DESC, "CN 与成像谱系一对一连接", "部分（只有光转换细胞是确定锚点；其余细胞的叶位置只在图中）",
     "Fig. 2c、3a、4a、Ext. Data Fig. 6 与 Supplementary Note 3（MOESM1 PDF，12.6 MB，未下载）", "仅图", M,
     "叶节点编号（如 1.1.2 或 full_elist 中的 1–13）与 Zenodo 细胞 ID（如 SC26.P9T.09042019_dedup）的对照表", "未核实",
     "CIN_PDO 的 ABC 只用汇总统计，不需要逐叶连接；本次未找到公开对照表"],
    # ---- D2: photoconverted divisions ----
    ["P4-011", D2, B21, D2_DESC, "母女配对", "是（同一分裂 ID 下 .1、.2 为两个子细胞，.3 为剩余细胞 bulk）",
     "Zenodo dataset_photoconverted.csv 列名（如 X5.1.P9T.11042019、X5.2…、X5.3…）；Overview_datasets.xlsx 第 26–30 行（类型与分裂 ID）",
     "公开", M, ".1/.2/.3 的含义未在数据字典中写明，是按 Fig. 2a 图注推断", "部分核实",
     "列中 .1 63 个、.2 63 个、.3 62 个，另 3 个 P19BT 细胞（SC01/02/07.P19BT.31072018）列在 N 类；md5 与 Zenodo 一致"],
    ["P4-012", D2, B21, D2_DESC, "分裂事件时间", "否（只记录单次分裂，无前后周期时长）", "—", "公开", X,
     "无周期时长", "已核实", "不能由此估分裂率"],
    ["P4-013", D2, B21, D2_DESC, "可追踪染色体", "是（1–22、X、Y 的 bin 拷贝数，取值 0–6）", "dataset_photoconverted.csv", "公开", M,
     "无", "已核实", "KARST 只用 1–22 号；暴露量分母只计 22 条常染色体"],
    ["P4-014", D2, B21, D2_DESC, "可判定分裂数", "是（论文：N 37、CB 18、LC 9，共 64；另 2 个有丝分裂滑移 M3、M4）",
     "Overview_datasets.xlsx 第 26–30 行；dataset_photoconverted.csv；dataset_photoconverted_M3_M4.csv（未下载）", "公开", M,
     "成像时如何挑选分裂（随机或按表型）未写明", "部分核实",
     "Overview 中 N 类为 36 个 PDTO-9 分裂 + 1 组 P19BT 细胞，正文称 64 次分裂均来自 PDTO-9，二者不一致；LC 类有 1 次分裂缺 bulk"],
    ["P4-015", D2, B21, D2_DESC, "绝对活细胞数", "否", "—", "公开", X, "无", "已核实", ""],
    ["P4-016", D2, B21, D2_DESC, "死亡记录", "否", "—", "公开", X, "无", "已核实", ""],
    ["P4-017", D2, B21, D2_DESC, "培养条件", "是", "Methods：成像前 5–7 天传代，24 h 前收集，BME 半包埋，30 s/帧，405 nm 光转换",
     "公开", X, "无", "已核实", ""],
    ["P4-018", D2, B21, D2_DESC, "失访", "部分（缺 bulk 的分裂可数；测序失败的子细胞未单列）", "dataset_photoconverted.csv 列名", "公开", X,
     "测序失败记录", "部分核实", ""],
    ["P4-019", D2, B21, D2_DESC, "测量误差", "否（同 P4-009）", "Methods；EGA BAM", "受控访问（BAM）", X,
     "检出率、假阳性率；" + EGA, "已核实", "需要估计“漏检一次整条互补事件”的概率才能校正 β"],
    ["P4-020", D2, B21, D2_DESC, "CN 与成像谱系一对一连接", "是（光转换直接标记两个子细胞）", "dataset_photoconverted.csv 列名前缀=分裂 ID",
     "公开", M, ".1/.2 与成像中哪个子细胞（是否获得滞后染色质的一侧）对应未给出", "部分核实", "计数互补事件不需要区分哪一侧"],
    # ---- D3: non-imaged clonal PDTO scDNA ----
    ["P4-021", D3, B21, D3_DESC, "母女配对", "否（无成像树）", "—", "公开", X, "谱系树", "已核实", "只能由互补 CNA 推断姐妹关系"],
    ["P4-022", D3, B21, D3_DESC, "可判定分裂数", "间接（克隆类器官细胞数−1 为分裂数；互补 CNA 计为事件；Fig. 1d 汇总约每 10 次分裂 1 次 CNA 事件）",
     "Overview_datasets.xlsx 第 6–22 行；Zenodo dataset_<ID>.csv；CIN_PDO data/abc_smc/neutral/smc-cna-dataset_*（ABC 结果）",
     "公开", M, "死亡与未测序细胞使分母不确定；事件含臂水平", "部分核实",
     "作者在无树数据上假设 b=0.5/天估 μ1、μ2（每分裂互补 CNA 数，按细胞而非按拷贝）"],
    ["P4-023", D3, B21, D3_DESC, "可追踪染色体", "是（1–22、X）", "Zenodo dataset_<ID>.csv", "公开", M, "无", "部分核实",
     "只打开了 1 个 PDTO 文件；其余文件结构按 Zenodo 说明推定"],
    ["P4-024", D3, B21, D3_DESC, "绝对活细胞数", "部分（每个类器官或腺体片段细胞总数）", "Overview_datasets.xlsx 列 PDTO/gland size", "公开", N,
     "时间维度", "已核实", "C274 #1 写 no count"],
    ["P4-025", D3, B21, D3_DESC, "失访", "是（挑取/测序/成功测序数）", "Overview_datasets.xlsx", "公开", X, "无", "已核实",
     "回收率约 45%–100%"],
    # ---- D4: 60 trees ----
    ["P4-026", D4, B21, D4_DESC, "母女配对", "是", "CIN_PDO data/trees/60trees/<名称>.txt（parent, child, length）", "公开", R,
     "无", "已核实", "只读了 early_P5_OE_155 一例；文件名前缀 early_P5–P8 的含义未核实"],
    ["P4-027", D4, B21, D4_DESC, "分裂事件时间", "是（帧×4.5 min）", "<名称>.nwk；<名称>_full.txt（type E/N, parent, child, length）",
     "公开", R, "末端截尾", "已核实", ""],
    ["P4-028", D4, B21, D4_DESC, "死亡记录", "未核实（文件为纯出生树；Fig. 5b,c 的凋亡计数只在图中）", "Fig. 5b,c", "仅图", X,
     "逐细胞死亡时间", "未核实", ""],
    ["P4-029", D4, B21, D4_DESC, "CN 与成像谱系一对一连接", "否（未测序）", "—", "公开", X, "CN", "已核实", "只能估分裂率及其在错误分裂后的变化"],
    # ---- D5: organoid forming ----
    ["P4-030", D5, B21, D5_DESC, "绝对活细胞数", "否（只记录成形类器官的核型，不计数）", "Overview_datasets.xlsx 第 32–35 行；Zenodo dataset_P9T_bulk_*",
     "公开", X, "接种单细胞数与成形率的逐核型分母", "部分核实", "是存活与成形筛选，不是分裂率"],
    ["P4-031", D5, B21, D5_DESC, "培养条件", "是（单细胞重接种，培养 9 天）", "Methods：Organoid-forming capacity", "公开", X, "无", "已核实", ""],
    # ---- EGA ----
    ["P4-032", "B21-EGA-BAM", EGA, "全部单细胞 BAM", "测量误差（原始读段重分析）", "受控访问", EGA, "受控访问", X,
     "需经 UMC Utrecht 遗传学数据访问委员会与 HUB 批准", "受控访问", "本次未申请"],
    # ---- Henault yeast ----
    ["P4-033", H, H26, H_DESC, "每分裂错分离（单体形成率 μA）", "是（逐染色体，每细胞每次分裂，原文 per cell per generation；canavanine 波动实验，mlemur 估计并按 ωA 校正）",
     "S1 Appendix 表 G（菌落计数）、表 H（速率）", "公开（下载被拒）", M, "S1 Appendix 文件本身（PLOS 与 Europe PMC 均 403）", "未核实",
     "只核实了表目录；标记同源物丢失才被计入，未标记同源物的丢失不可见（按系统设计推断）"],
    ["P4-034", H, H26, H_DESC, "回复率 μR", "是（单体重铺实验）", "S1 Appendix 表 E（计数与群体大小）、表 F（速率）", "公开（下载被拒）", M,
     "同上", "未核实", "部分染色体的高“回复”来自断裂-重组机制，不是二次不分离"],
    ["P4-035", H, H26, H_DESC, "相对适应度 ωA", "是（最大斜率之比）", "S1 Appendix 表 D", "公开（下载被拒）", N, "同上", "未核实",
     "是净增长的相对值，不能分开分裂与死亡"],
    ["P4-036", H, H26, H_DESC, "绝对活细胞数（群体大小）", "是（波动实验每管群体大小，中位 7.3×10^6，约 13.8 次群体倍增）", "S1 Appendix 表 E、G", "公开（下载被拒）", R,
     "同上", "未核实", "波动实验以群体分裂次数为分母"],
    ["P4-037", H, H26, H_DESC, "母女配对与分裂事件（成像）", "部分（CEN4-tetO 在母细胞与芽之间的分离；葡萄糖 59 次、半乳糖 60 次分裂）",
     "正文 Fig. 7、8 与 S1–S6 Movie", "仅图", M, "逐分裂表；该系统用诱导失活着丝粒，不是自发错分离", "已核实",
     "只追踪 4 号染色体一条标记"],
    ["P4-038", H, H26, H_DESC, "CN 与表型连接（克隆 WGS）", "是（逐克隆核型分析）", "S1 Appendix 表 B、C、I；SRA PRJNA1414607（483 个 WGS 运行）",
     "公开（表下载被拒；读段公开）", M, "S1 Appendix 文件", "部分核实", "ENA 登记已核实"],
    ["P4-039", H, H26, H_DESC, "培养条件", "是（YPD，30°C，微孔 48 h 预生长）", "Methods：Canavanine fluctuation tests", "公开", X, "无", "已核实", ""],
    ["P4-040", H, H26, H_DESC, "测量误差", "部分（速率的 95% 区间）", "S1 Appendix 表 F、H；S3、S5 Fig", "公开（下载被拒）", X, "同上", "未核实", ""],
    # ---- Watson reversine pool ----
    ["P4-041", W, W24, W_DESC, "每染色体错分离频率", "是（reversine 48 h 后单细胞中各染色体获得/丢失的比例）",
     "NatGen_2024_ExtDataFig2_All_data.RData → Fig_S2a_c 列 HMEC_misseg_freq、RPTEC_misseg_freq；原始读段 SRA 标题 HM_rev_sc*（109）、RP_rev_sc*（82）",
     "公开", X, "分裂次数分母；诱导条件", "已核实", "是每细胞频率而非每分裂，且为药物诱导，不能当基线 β"],
    ["P4-042", W, W24, W_DESC, "绝对活细胞数", "部分（每日自动计数，仅拟合后的生长率在 RData 中）",
     "dfHMEC/dfRPTEC（growth_rate、sd）；原始计数可能在 Source Data（MOESM5，63 MB，未下载）", "公开", N, "原始每日计数（未核实）", "部分核实", ""],
    ["P4-043", W, W24, W_DESC, "共培养绝对生长率", "是（加计数微球）", "Ext. Data Fig. 10c；ExtData_Fig10c_data（RData 未下载）", "公开", N, "无", "未核实", "臂水平 1q 实验"],
    # ---- other P3 sources with only net growth ----
    ["P4-044", "S17-3T3-counts", "10.1016/j.ccell.2016.12.004", "Sheltzer 等每 3 天计数重铺", "绝对活细胞数", "仅图", "Fig. 2A、3A、5B、6A–C；补充图",
     "仅图", N, "源数据表", "仅有图", "只支持净增长（倍增数），分裂与死亡不可分"],
    ["P4-045", "K26-doubling", "10.1038/s44319-026-00767-8", "Koller 等 OD600 每 15 min 测 24 h", "分裂事件时间", "否（群体 OD）",
     "Methods：Doubling time measurements；源数据位置未核实", "公开", N, "逐株数据位置", "未核实", ""],
]


def main():
    out = sys.argv[1]
    with open(out, "w", encoding="utf-8") as fh:
        fh.write("\t".join(COLS) + "\n")
        for r in ROWS:
            if len(r) != len(COLS):
                raise SystemExit("row %s has %d fields" % (r[0], len(r)))
            for x in r:
                if "\t" in x or "\n" in x:
                    raise SystemExit("tab/newline in %s" % r[0])
            fh.write("\t".join(r) + "\n")
    print("wrote", out, len(ROWS), "rows")


if __name__ == "__main__":
    main()
