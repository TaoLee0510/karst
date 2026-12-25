"""Write p3_matched_edges.tsv (step 12A inventory). Content is hand-entered from the
sources listed in sources/manifest.tsv; no value is computed here.

Usage: python3 -I build_p3_table.py <out.tsv>
"""
import sys

COLS = ["row_id", "source_id", "doi_or_accession", "species", "cell_background", "tissue",
        "culture_condition", "control_type", "chromosome", "gain_or_loss", "baseline_copy_number",
        "other_shared_changes", "ploidy", "measurement_unit", "time_scale", "n_replicates",
        "effect_available", "error_available", "two_timepoint_karyotype_counts_available",
        "usable_ids", "evidence_class", "usability", "held_out_unit", "label_role",
        "table_location", "status", "notes"]

S17 = "10.1016/j.ccell.2016.12.004; SRA SRP094642 (PRJNA356424)"
W24 = "10.1038/s41588-024-01665-2; SRA PRJNA634423; github emmavwatson/NatGen2024@18b7b015"
K26 = "10.1038/s44319-026-00767-8"
H26 = "10.1371/journal.pgen.1012210; SRA PRJNA1414607"
B21 = "10.1038/s41588-021-00891-2; 10.5281/zenodo.4732372; 10.5281/zenodo.4762533 (CIN_PDO)"

HCT_CULT = "DMEM+10% FBS，37°C、5% CO2；改良 3T3：每孔 3×10^5 细胞，每 3 天合并计数并按同密度重铺（mmc1.pdf 补充方法）"
HCT_CTRL = "亲本：同一 HCT116 亲本经微细胞介导染色体转移得到的衍生系（Stingele 等 2012）"
HCT_TT = "否：只有细胞系 bulk 低深度 WGS（Fig. 5A、7B；SRP094642），没有单细胞核型计数"
HCT_LOC = "Cancer Cell 31:240 正文 Fig. 5B（生长曲线）、5C（每次传代倍增数均值）、5D（与 dsRed+ 亲本竞争）、5E–G（集落、软琼脂）、5H（移植瘤）；无源数据表"
HMEC_BG = "hTERT-HMEC（ATCC PCS-600-010 primary HMEC，由 Elledge 实验室以 hTERT 永生化；TP53 野生型）"
HMEC_CULT = "Lonza HMEC 培养基+BPE；生长实验每孔 2×10^4 细胞（24 孔板），次日计数为第 0 天，连续计数 5 天，第 3 天换液，指数模型拟合"
RPTEC_BG = "hTERT-RPTEC（ATCC CRL-4031）"
RPTEC_CULT = "DMEM/F12+2% FBS+ATCC RPTEC 添加物；生长实验同 HMEC（每孔 2×10^4，连续计数 5 天，指数拟合）"
W_TT = ("非标准：同背景有 t0 单细胞（reversine 48 h 后，SRA 标题 HM_rev_sc* 109 个 / RP_rev_sc* 82 个原始读段）与 t1 克隆核型"
        "（Fig. 1b,c；约 2 次群体倍增后单细胞克隆，再扩增约 20 次群体倍增）；t1 经克隆形成筛选，不是同一测量方式的两时间点计数")
W_LOC_H = "NatGen_2024_Fig4_All_data.RData → data.frame dfHMEC（7 行；列 strain, frequency_score, N, growth_rate, sd, se, ci）"
W_LOC_R = "NatGen_2024_Fig4_All_data.RData → data.frame dfRPTEC（14 行；列 X, strain, frequency_score, N, growth_rate, sd, se, ci）"
W_N_NOTE = "N 的含义（孔、克隆或独立实验）未写明；方法只说每个细胞系至少三复孔。同一核型组可能合并多个克隆"
K_BG = "S. cerevisiae BY4741/BY4742 衍生株（S288c，SSD1 野生型）"
K_LOC_G = "Source data Fig. 1（MOESM4 zip）→ Figure 1BC numeric data.xlsx，工作表 chromosome gain（第 3 行起；列 aneuploidy, URA/HIS, LYS/LEU, 两种标记方向各 replicate 1–4, growt average, aneuploid ORFs, pred. Growth）；Dataset EV1 工作表 YPAD"

ROWS = [
    # ---------------- Sheltzer et al. 2017 ----------------
    ["P3-001", "S17-HCT116-5/3", S17, "Homo sapiens", "HCT116 亲本（近二倍体结直肠癌细胞系）", "结直肠癌细胞系",
     HCT_CULT, HCT_CTRL, "5", "gain", "2（原文 trisomic for chromosome 5；亲本 5 号逐拷贝未在本次资料中核实）",
     "HCT116 亲本自身已有的拷贝改变（本次未逐条核实）", "近二倍体",
     "每次传代群体倍增数（PD/传代）；竞争实验中 dsRed+ 亲本占比；集落、软琼脂、移植瘤体积",
     "每 3 天一次传代；竞争 12 天", "Fig. 5C 写 multiple replicates，次数未写明",
     "仅图（无源数据，需数字化）", "图中 SEM", HCT_TT, "HCT116；HCT116 5/3",
     "同背景直接生长差", "仅可检验趋势方向", "细胞系 HCT116（Sheltzer 实验）", "训练",
     HCT_LOC, "仅有图",
     "正文已给出定性大小（3/3、5/3、5/4 每次传代约少一次倍增），因此放在训练侧而不作确认"],
    ["P3-002", "S17-HCT116-8/3c4", S17, "Homo sapiens", "HCT116 亲本（近二倍体）", "结直肠癌细胞系",
     HCT_CULT, HCT_CTRL, "8", "gain", "2（原文 gained a complete extra copy of chromosome 8）",
     "同上", "近二倍体", "同 P3-001", "同 P3-001", "同 P3-001",
     "仅图（无源数据，需数字化）", "图中 SEM", HCT_TT, "HCT116；HCT116 8/3 c4",
     "同背景直接生长差", "仅可检验趋势方向", "细胞系 HCT116（Sheltzer 实验）", "训练",
     HCT_LOC, "仅有图", "正文写 8/3 系分裂速度接近亲本，后期可见小而显著的延迟（已读）"],
    ["P3-003", "S17-HCT116-3/3", S17, "Homo sapiens", "HCT116 亲本", "结直肠癌细胞系", HCT_CULT, HCT_CTRL,
     "3", "gain（三体与四体区段并存）", "2", "同上", "近二倍体", "同 P3-001", "同 P3-001", "同 P3-001",
     "仅图", "图中 SEM", HCT_TT, "HCT116；HCT116 3/3", "同背景直接生长差", "不可匹配",
     "细胞系 HCT116（Sheltzer 实验）", "不分配", HCT_LOC, "仅有图",
     "含区段四体，不是 KARST 的整条染色体一步边"],
    ["P3-004", "S17-HCT116-5/4", S17, "Homo sapiens", "HCT116 亲本", "结直肠癌细胞系", HCT_CULT, HCT_CTRL,
     "5", "gain（三体与四体区段并存）", "2", "同上", "近二倍体", "同 P3-001", "同 P3-001", "同 P3-001",
     "仅图", "图中 SEM", HCT_TT, "HCT116；HCT116 5/4", "同背景直接生长差", "不可匹配",
     "细胞系 HCT116（Sheltzer 实验）", "不分配", HCT_LOC, "仅有图", "区段四体，非整条一步边"],
    ["P3-005", "S17-HCT116-8/3c3", S17, "Homo sapiens", "HCT116 亲本", "结直肠癌细胞系", HCT_CULT, HCT_CTRL,
     "8（部分）", "gain（部分染色体）", "2", "同上", "近二倍体", "同 P3-001", "同 P3-001", "同 P3-001",
     "仅图", "图中 SEM", HCT_TT, "HCT116；HCT116 8/3 c3", "同背景直接生长差", "不可匹配",
     "细胞系 HCT116（Sheltzer 实验）", "不分配", HCT_LOC, "仅有图", "部分获得，非整条一步边"],
    ["P3-006", "S17-HCT116-5/3-xeno-revert", S17, "Homo sapiens", "HCT116 5/3 移植瘤再建系", "结直肠癌细胞系（移植瘤再建）",
     HCT_CULT, "亲本：移植前的 HCT116 5/3（Fig. 7C–E）", "5", "loss（回到亲本核型）", "3",
     "移植瘤生长期间可能获得的其他改变（本系未见，见 Fig. 7B）", "近二倍体",
     "增殖曲线与集落形成（Fig. 7C–E）", "移植瘤 30–35 天后再建；增殖实验时长未核实", "未写明",
     "仅图", "图中 SEM", "否：只有再建系 bulk 低深度 WGS（Fig. 7B）", "HCT116 5/3 line 1（再建后）",
     "同背景直接生长差", "仅可检验趋势方向", "细胞系 HCT116（Sheltzer 实验）", "训练",
     "正文 Fig. 7B（核型）、7C–E（集落与增殖）", "仅有图",
     "line 2 同时获得 +3、+12，属多步，不计入；体内选择后背景可能已有其他改变"],
    ["P3-007", "S17-MEF-Ts1", S17, "Mus musculus", "同胞匹配二倍体 MEF（Robertsonian 杂交）", "胚胎成纤维细胞",
     "DMEM+10% FBS；改良 3T3，每 3 天计数重铺，最多 10 次传代；转导 p53dd、E1a、LTa、MYC、RasV12 等",
     "等基因（同窝二倍体）", "小鼠 1 号", "gain", "2", "转导的癌基因组合（逐实验不同）", "二倍体",
     "累计群体倍增数；癌基因/空载体细胞数比；集落、软琼脂、移植瘤", "约 30 天（10 次传代）",
     "Ts1 只来自一个胚胎，只有单次实验（补充方法）", "仅图", "图中 SEM（部分面板）", "否",
     "WT 与 Ts1（各转导条件）", "同背景直接生长差", "不可匹配", "实验（小鼠胚胎系）", "不分配",
     "正文 Fig. 1–4；补充图 S1–S7（mmc1.pdf）", "仅有图", "小鼠 19 对常染色体，不在 KARST 的 22 条人常染色体状态空间；只可作跨物种方法检验"],
    ["P3-008", "S17-MEF-Ts13", S17, "Mus musculus", "同胞匹配二倍体 MEF", "胚胎成纤维细胞", "同 P3-007",
     "等基因（同窝二倍体）", "小鼠 13 号", "gain", "2", "同 P3-007", "二倍体", "同 P3-007", "同 P3-007",
     "多次独立来源系（Fig. S3B、S5–S7），次数逐实验不同", "仅图", "图中 SEM（部分面板）", "否",
     "WT 与 Ts13", "同背景直接生长差", "不可匹配", "实验（小鼠胚胎系）", "不分配",
     "正文 Fig. 2–4、7；补充图 S3、S5、S8", "仅有图", "同 P3-007"],
    ["P3-009", "S17-MEF-Ts16", S17, "Mus musculus", "同胞匹配二倍体 MEF", "胚胎成纤维细胞", "同 P3-007",
     "等基因（同窝二倍体）", "小鼠 16 号", "gain", "2", "同 P3-007", "二倍体", "同 P3-007", "同 P3-007",
     "p53dd+RasV12 组合用 5 个独立系重复 6 次（Fig. S7 文字）", "仅图", "图中 SEM（部分面板）", "否",
     "WT 与 Ts16", "同背景直接生长差", "不可匹配", "实验（小鼠胚胎系）", "不分配",
     "正文 Fig. 2–4；补充图 S3、S5–S7", "仅有图", "同 P3-007"],
    ["P3-010", "S17-MEF-Ts19", S17, "Mus musculus", "同胞匹配二倍体 MEF", "胚胎成纤维细胞", "同 P3-007",
     "等基因（同窝二倍体）", "小鼠 19 号", "gain", "2", "同 P3-007", "二倍体", "同 P3-007", "同 P3-007",
     "Ts19+LTa 有 3 个独立系（Fig. S7A）", "仅图", "图中 SEM（部分面板）", "否",
     "WT 与 Ts19", "同背景直接生长差", "不可匹配", "实验（小鼠胚胎系）", "不分配",
     "正文 Fig. 2–4、7；补充图 S5、S7、S8", "仅有图", "同 P3-007；部分系在传代中获得 +mChr2"],
    ["P3-011", "S17-Mps1i-transient", S17, "Homo sapiens / Mus musculus", "HCT116；转导癌基因的 MEF", "结直肠癌细胞系；胚胎成纤维细胞",
     "AZ3146 2 µM 或 reversine 500 nM 处理 24 h 后停药，每 3 天传代", "同系未处理对照", "多条（复杂核型，未逐细胞测定）",
     "混合", "未知", "未知", "未知", "累计群体倍增数；集落；软琼脂", "约 1 个月", "未写明",
     "仅图", "图中 SEM", "否", "无逐核型 ID", "同背景直接生长差", "不可匹配", "实验", "不分配",
     "正文 Fig. 6A–E", "仅有图", "处理后群体核型未测定，无法对应到边"],
    # ---------------- Watson, Lee et al. 2024: HMEC (training) ----------------
    ["P3-012", "W24-HMEC-+8", W24, "Homo sapiens", HMEC_BG, "乳腺上皮", HMEC_CULT,
     "等基因：同一亲本二倍体群体经 reversine 处理后得到的独立克隆（不是母女谱系）", "8", "gain", "2", "无（单一整条获得）",
     "二倍体", "群体倍增/天（PD/day，指数拟合）", "5 天", "dfHMEC 中 N：diploid 12、tri_8 15；" + W_N_NOTE,
     "是（growth_rate；本次未读出数值）", "是（sd、se、ci）", W_TT, "dfHMEC strain=diploid；strain=tri_8",
     "同背景直接生长差", "仅可检验趋势方向", "细胞系 hTERT-HMEC（Watson 实验）", "训练",
     W_LOC_H + "；行 strain=diploid、tri_8；Source Data Fig. 4（MOESM5，63 MB，未下载）", "已核实",
     "已核实表结构与行；若将来认定 t0 单细胞 + t1 克隆可作 KARST 两点输入，可升级为可验证两点方向"],
    ["P3-013", "W24-HMEC-+20", W24, "Homo sapiens", HMEC_BG, "乳腺上皮", HMEC_CULT, "同 P3-012", "20", "gain", "2",
     "无", "二倍体", "群体倍增/天", "5 天", "dfHMEC 中 N：diploid 12、tri_20 6；" + W_N_NOTE,
     "是（本次未读出数值）", "是（sd、se、ci）", W_TT, "dfHMEC strain=diploid；strain=tri_20",
     "同背景直接生长差", "仅可检验趋势方向", "细胞系 hTERT-HMEC（Watson 实验）", "训练",
     W_LOC_H + "；行 strain=diploid、tri_20", "已核实", "同 P3-012"],
    ["P3-014", "W24-HMEC-+2|+8", W24, "Homo sapiens", HMEC_BG, "乳腺上皮", HMEC_CULT,
     "等基因：独立克隆之间比较（tri_8 为参照）", "2", "gain", "2", "+8（双方共有）", "二倍体范围",
     "群体倍增/天", "5 天", "dfHMEC 中 N：tri_8 15、tri_2_tri_8 7；" + W_N_NOTE,
     "是（本次未读出数值）", "是（sd、se、ci）", W_TT, "dfHMEC strain=tri_8；strain=tri_2_tri_8",
     "同背景直接生长差", "仅可检验趋势方向", "细胞系 hTERT-HMEC（Watson 实验）", "训练",
     W_LOC_H + "；行 strain=tri_8、tri_2_tri_8", "已核实", "两克隆并非母女关系，差值包含克隆间的其他差异"],
    ["P3-015", "W24-HMEC-multi", W24, "Homo sapiens", HMEC_BG, "乳腺上皮", HMEC_CULT, "同 P3-012",
     "10p、15、20；5、17、20；9、12", "混合（含 10p 单体、臂水平或标注为 tr 的改变）", "2", "见 strain 标签",
     "二倍体范围", "群体倍增/天", "5 天", "dfHMEC 中 N：mono_10p_tri_15_tri_20 6、tri_5_tr_17_tri_20 7、tri_9_tr_12 7",
     "是（本次未读出数值）", "是", W_TT, "dfHMEC strain=mono_10p_tri_15_tri_20；tri_5_tr_17_tri_20；tri_9_tr_12",
     "同背景直接生长差", "不可匹配", "细胞系 hTERT-HMEC（Watson 实验）", "不分配", W_LOC_H, "已核实",
     "含臂水平改变或多步差异；标签中 tr_17、tr_12 的含义（部分获得？）未核实"],
    ["P3-016", "W24-HMEC-evo-vs-ancestor", W24, "Homo sapiens", HMEC_BG + "；进化前祖先克隆", "乳腺上皮",
     HMEC_CULT + "；体外进化每次传代分到约 1×10^5 细胞，平均 35–40 次群体倍增",
     "亲本：同一谱系进化前的祖先克隆", "20（整条）；另有 8q、1q（臂水平）", "gain",
     "按谱系而定（未核实）", "谱系祖先的原有改变", "二倍体或二倍体范围（按谱系）",
     "群体倍增/天", "生长实验 5 天；进化 35–40 次群体倍增",
     "growth_rate_combined4 共 81 行：status1 orig 42 / evo 39；strain5 diploid 21、C05 16、HM4 11、G23_C1_19 12、G23_C1_22 9、NA 12",
     "是（本次未读出数值）", "逐重复值可得（每行一个测量）", "否：进化过程只有 bulk 低深度 WGS 时间序列（SRA 标题如 *_20b、*_40c）",
     "growth_rate_combined4 strain5=C05、HM4、G23_C1_19、G23_C1_22", "同背景直接生长差", "仅可检验趋势方向",
     "细胞系 hTERT-HMEC（Watson 实验）", "训练",
     "NatGen_2024_Fig4_All_data.RData → growth_rate_combined4（列 status1, strain5, growth_rate）；各谱系获得的 CNA 只在 Fig. 4c 分面与 Ext. Data Fig. 5 中",
     "仅有图", "数值在 RData 中已核实；谱系与所获 CNA 的对应只在图中，故状态记为仅有图。只限获得整条 +20 的谱系可匹配；进化后群体可能是亚克隆混合"],
    ["P3-017", "W24-HMEC-clonal-takeover", W24, "Homo sapiens", HMEC_BG + "（含 4N 范围谱系 CQ、CG）", "乳腺上皮",
     HMEC_CULT, "亲本：祖先克隆", "按谱系（1q、20、8q 等）", "gain", "按谱系", "谱系原有改变", "二倍体范围或四倍体范围",
     "祖先与进化后生长率、log2 倍数变化、亚克隆接管时间（群体倍增数）", "35–40 次群体倍增",
     "time_to_clonal_takeover 共 6 行（id：bq、CQ-35-G、CQ-35-I、CG-35-L、ae、dc）", "是（本次未读出数值）",
     "否（只有汇总值）", "否", "time_to_clonal_takeover id=bq、CQ-35-G、CQ-35-I、CG-35-L、ae、dc",
     "同背景直接生长差", "仅可检验趋势方向", "细胞系 hTERT-HMEC（Watson 实验）", "训练",
     "NatGen_2024_Fig4_All_data.RData → time_to_clonal_takeover（列 id, orig_growth_rate, evol_growth_rate, log2FC_growth, time_to_subclone）；Fig. 4d",
     "未核实", "各谱系所获 CNA 是否为整条染色体未核实；含臂水平者不可匹配"],
    # ---------------- Watson, Lee et al. 2024: RPTEC (confirmation; availability only) ----------------
] + [
    [rid, "W24-RPTEC-" + label, W24, "Homo sapiens", RPTEC_BG, "肾近端小管上皮", RPTEC_CULT,
     ctrl, chrom, "gain", "2", shared, "二倍体", "群体倍增/天（PD/day，指数拟合）", "5 天",
     "dfRPTEC 中 N：" + nn + "；" + W_N_NOTE, "是（确认标签，只核实存在，未读数值）", "是（sd、se、ci 列存在）",
     W_TT.replace("HM_rev_sc* 109 个 / RP_rev_sc* 82 个", "RP_rev_sc* 82 个"), ids,
     "同背景直接生长差", "仅可检验趋势方向", "细胞系 hTERT-RPTEC（Watson 实验）", "确认（仅记录可用性）",
     W_LOC_R + "；" + rows, "已核实", note]
    for rid, label, ctrl, chrom, shared, nn, ids, rows, note in [
        ("P3-018", "+3", "等基因：同一亲本二倍体群体的独立克隆", "3", "无", "diploid 7、chr3 3",
         "dfRPTEC strain=diploid；chr3", "行 strain=diploid、chr3", "数值未读"),
        ("P3-019", "+5", "同 P3-018", "5", "无", "diploid 7、chr5 6", "dfRPTEC strain=diploid；chr5",
         "行 strain=diploid、chr5", "正文定性描述已读（+5 生长接近二倍体）；数值未读"),
        ("P3-020", "+7", "同 P3-018", "7", "无", "diploid 7、chr7 3", "dfRPTEC strain=diploid；chr7",
         "行 strain=diploid、chr7", "数值未读"),
        ("P3-021", "+20|+5", "等基因：独立克隆之间（chr5 为参照）", "20", "+5", "chr5 6、chr5_chr20 3",
         "dfRPTEC strain=chr5；chr5_chr20", "行 strain=chr5、chr5_chr20", "正文定性描述已读（+5+20 生长接近二倍体）；数值未读"),
        ("P3-022", "+7|+5", "等基因：独立克隆之间（chr5 为参照）", "7", "+5", "chr5 6、chr5_chr7 3",
         "dfRPTEC strain=chr5；chr5_chr7", "行 strain=chr5、chr5_chr7", "与 P3-023 共用 chr5_chr7 行；数值未读"),
        ("P3-023", "+5|+7", "等基因：独立克隆之间（chr7 为参照）", "5", "+7", "chr7 3、chr5_chr7 3",
         "dfRPTEC strain=chr7；chr5_chr7", "行 strain=chr7、chr5_chr7", "与 P3-022 共用 chr5_chr7 行；数值未读"),
        ("P3-024", "+12|+7", "等基因：独立克隆之间（chr7 为参照）", "12", "+7", "chr7 3、chr7_chr12 6",
         "dfRPTEC strain=chr7；chr7_chr12", "行 strain=chr7、chr7_chr12", "数值未读"),
        ("P3-025", "+17|+7", "等基因：独立克隆之间（chr7 为参照）", "17", "+7", "chr7 3、chr7_chr17 3",
         "dfRPTEC strain=chr7；chr7_chr17", "行 strain=chr7、chr7_chr17", "标签 chr7_chr17 是否为整条 17 未核实；数值未读"),
        ("P3-026", "+20|+7", "等基因：独立克隆之间（chr7 为参照）", "20", "+7", "chr7 3、chr7_chr20 3",
         "dfRPTEC strain=chr7；chr7_chr20", "行 strain=chr7、chr7_chr20", "数值未读"),
        ("P3-027", "+8|+5+7", "等基因：独立克隆之间（chr5_chr7 为参照）", "8", "+5、+7", "chr5_chr7 3、chr5_chr7_chr8 3",
         "dfRPTEC strain=chr5_chr7；chr5_chr7_chr8", "行 strain=chr5_chr7、chr5_chr7_chr8", "数值未读"),
    ]
] + [
    ["P3-028", "W24-RPTEC-multi", W24, "Homo sapiens", RPTEC_BG, "肾近端小管上皮", RPTEC_CULT, "同 P3-018",
     "12+20；17q+20；2+5+7+10；2+7+11+20", "gain（含 17q 臂水平）", "2", "见 strain 标签", "二倍体范围",
     "群体倍增/天", "5 天", "dfRPTEC 中 N：各 3", "是（未读数值）", "是", W_TT,
     "dfRPTEC strain=chr12_chr20；chr17q_chr20；chr2_chr5_chr7_chr10；chr2_chr7_chr11_chr20",
     "同背景直接生长差", "不可匹配", "细胞系 hTERT-RPTEC（Watson 实验）", "确认（仅记录可用性）",
     W_LOC_R, "已核实",
     "对二倍体为 2–4 步，没有对应的单步亲本克隆；两个 4 步核型是仅有的远端读数，但每个背景不足 3 个，不能做景观级排序检验"],
    # ---------------- Watson screens (enrichment) ----------------
    ["P3-029", "W24-HMEC-screen1-enrich", W24, "Homo sapiens", HMEC_BG, "乳腺上皮",
     "reversine 75 nM 处理 48 h，恢复约 2 次群体倍增（5–7 天）后单细胞克隆，扩增约 20 次群体倍增后 WGS",
     "无（与处理后单细胞错分离频率和 TCGA 频率比较）", "1–22、X（逐染色体）", "gain 与 loss 频率",
     "2（二倍体亲本）；另有四倍体范围克隆", "各克隆自身的其他改变", "二倍体与四倍体范围",
     "选出克隆中整条获得的频率；reversine 后单细胞错分离频率", "48 h 处理 + 约 2 次群体倍增 + 约 20 次群体倍增",
     "屏 1：6 个独立 reversine 处理组；49 个 2N 范围、13 个 4N 范围克隆，4 个平衡四倍体",
     "是（每染色体频率）", "否（频率无重复误差；组间可算）", W_TT,
     "Fig_S2a_c 列 HMEC_amp_screen1、HMEC_misseg_freq；克隆谱见 Fig. 1b", "组织内筛选富集", "仅可检验趋势方向",
     "实验（HMEC 屏 1）", "训练",
     "NatGen_2024_ExtDataFig2_All_data.RData → Fig_S2a_c（23 行=染色体 1–22、X）；克隆拷贝数谱在 NatGen_2024_Fig1_All_data.RData（55.9 MB，未下载）与 SRA PRJNA634423",
     "已核实", "富集同时受错分离供给、共现、克隆形成能力与选择时间影响，只能给染色体层面的方向或秩"],
    ["P3-030", "W24-HMEC-screen2-enrich", W24, "Homo sapiens", HMEC_BG, "乳腺上皮", "同 P3-029（重复屏，无 PI 染色与冻存）",
     "无", "1–22、X", "gain 频率", "2", "各克隆自身改变", "二倍体与四倍体范围", "选出克隆中整条获得的频率",
     "同 P3-029", "屏 2（Ext. Data Fig. 1j,k）", "是（确认标签，未读数值）", "否", W_TT,
     "Fig_S2a_c 列 HMEC_amp_screen2", "组织内筛选富集", "仅可检验趋势方向", "实验（HMEC 屏 2）", "确认（仅记录可用性）",
     "NatGen_2024_ExtDataFig2_All_data.RData → Fig_S2a_c 列 HMEC_amp_screen2；Ext. Data Fig. 1j,k", "已核实",
     "Ext. Data Fig. 2a 图注给出两屏相关 r2（已读），逐染色体数值未读"],
    ["P3-031", "W24-RPTEC-screens-enrich", W24, "Homo sapiens", RPTEC_BG, "肾近端小管上皮",
     "reversine 150 nM 处理 48 h，其余同 HMEC 屏", "无", "1–22、X", "gain 频率", "2", "各克隆自身改变", "二倍体",
     "选出克隆中整条获得的频率；reversine 后单细胞错分离频率", "同 P3-029",
     "屏 1：76 个 2N 克隆；屏 2 见 Ext. Data Fig. 1l", "是（确认标签，未读数值）", "否", W_TT.replace("HM_rev_sc* 109 个 / RP_rev_sc* 82 个", "RP_rev_sc* 82 个"),
     "Fig_S2a_c 列 RPTEC_amp_screen1、RPTEC_amp_screen2、RPTEC_misseg_freq", "组织内筛选富集", "仅可检验趋势方向",
     "细胞系 hTERT-RPTEC（Watson 实验）", "确认（仅记录可用性）",
     "NatGen_2024_ExtDataFig2_All_data.RData → Fig_S2a_c 列 RPTEC_*", "已核实", "数值未读"],
    ["P3-032", "W24-HMEC-evolution-recurrence", W24, "Homo sapiens", HMEC_BG, "乳腺上皮",
     "体外长期进化：六孔板，最高约 1.5×10^6 细胞，每次传代分到约 1×10^5", "亲本：PD0 克隆谱（同一谱系）",
     "按实验（+20、+8q、+1q、−16 等）", "gain 与 loss", "按谱系", "谱系原有改变", "二倍体与四倍体范围",
     "平行培养中新获 CNA 的出现与回复（是/否）", "35–40 次群体倍增（部分 40–100）",
     "70 个进化实验（文中另称 90 个用于频率）；多数谱系 2–3 个平行培养", "是（事件有无）", "否",
     "否：bulk 低深度 WGS 时间序列（SRA 标题如 eh_20b、eh_40b），不是单细胞计数",
     "Fig. 2b 列（谱系-重复）；SRA PRJNA634423 bulk 运行", "组织内筛选富集", "仅可检验趋势方向",
     "细胞系 hTERT-HMEC（Watson 实验）", "训练",
     "Fig. 2b；Ext. Data Fig. 5a–c；NatGen_2024_Fig2_All_code.r 中对象 Fig2B_summary_evo_CNAS_wreps_absolutem_merge（Fig2 RData 94.9 MB，未下载）",
     "仅有图", "平行重复中反复出现可作为方向证据，但不是生长差"],
    ["P3-033", "W24-HMEC-1q-coculture", W24, "Homo sapiens", HMEC_BG, "乳腺上皮",
     "BFP/crimson 标记两两共培养 72 h，±2 µM GSI；部分加计数微球", "等基因：WT 1q 与 +1q 克隆", "1q", "gain（臂水平）",
     "2", "按克隆", "二倍体范围", "crimson 比例变化；共培养中的绝对生长率（log2 倍数）", "72 h",
     "三次生物学重复（Ext. Data Fig. 10a）", "是（汇总）", "是", "否",
     "ExtData_Fig10a_data；ExtData_Fig10c_data；competition_assay_summary2_and_3", "同背景直接生长差", "不可匹配",
     "细胞系 hTERT-HMEC（Watson 实验）", "不分配",
     "NatGen_2024_ExtDataFig10_All_data.RData、NatGen_2024_Fig6_All_data.RData（均未下载）；Fig. 6i、Ext. Data Fig. 10", "未核实",
     "臂水平且依赖共培养伙伴（频率依赖），不能对应 KARST 的整条染色体单核型适应度"],
    # ---------------- Koller et al. 2026 (yeast) ----------------
    ["P3-034", "K26-gain-singles-YPAD", K26, "Saccharomyces cerevisiae", K_BG + "，单倍体", "无（单细胞真核）",
     "合成培养基预培养 18 h，ROTOR HDA 点到 YPAD 平板，30°C，24 h 定量菌落强度", "等基因：同背景单倍体 WT（归一化参照）",
     "14 条单二体（16 条中缺 2 条）", "gain", "1", "无", "单倍体", "菌落积分强度相对 WT", "24 h",
     "4 次独立高通量实验 × 2 种标记方向", "是", "是（逐重复值）", "否",
     "Figure 1BC numeric data.xlsx chromosome gain 中单标签行（14 行有值）", "酵母结构检验", "不可匹配",
     "实验（染色体获得集合，YPAD）", "训练", K_LOC_G, "已核实", "仅作跨家族结构检验；人类参数不能由此得到"],
    ["P3-035", "K26-gain-doubles-YPAD", K26, "Saccharomyces cerevisiae", K_BG + "，单倍体", "无",
     "同 P3-034", "等基因：同背景 WT 与对应单二体", "两条染色体组合（91 组有值；正文称 90/136）", "gain+gain", "1", "无", "单倍体",
     "菌落积分强度相对 WT；按单二体乘积的预测；上位性分数", "24 h", "同 P3-034", "是", "是（逐重复值）", "否",
     "chromosome gain 中 [a, b] 标签行", "酵母结构检验", "不可匹配", "实验（染色体获得集合，YPAD）", "训练",
     K_LOC_G, "已核实", "可检验“双改变≈两单改变相加（对数尺度）”何时失效"],
    ["P3-036", "K26-gain-conditions", K26, "Saccharomyces cerevisiae", K_BG + "，单倍体", "无",
     "YPAD+DMSO、0.02% MMS、40 µg/ml 潮霉素 B、5 nM 雷帕霉素、17.5 µg/ml 苯菌灵、39°C、18°C；24–48 h 定量",
     "等基因：同背景 WT", "单条与两条组合（每表 121 个标签行）", "gain", "1", "无", "单倍体",
     "菌落强度；相对对照的生长；上位性分数", "24–48 h", "Fig. 2B 为两次独立实验的均值；EV1 给两种标记方向",
     "是（确认标签，只核实存在）", "部分（两种标记方向；逐重复值未核实）", "否",
     "Dataset EV1 工作表 DMSO、MMS、Hygromycin、Rapamycin、Benomyl、39°C、18°C", "酵母结构检验", "不可匹配",
     "实验（药物/温度条件）", "确认（仅记录可用性）",
     "Dataset EV1（MOESM3）各条件工作表，第 2 行为表头，第 3 行起为菌株", "已核实",
     "核对表头时每张表第 3 行（[1, 2] 组合）数值被一并显示，该行记为已暴露；与训练集共用菌株，只在条件层面独立"],
    ["P3-037", "K26-loss-collection", K26, "Saccharomyces cerevisiae", K_BG + "，二倍体（PGAL1-CEN3 URA3 条件着丝粒）", "无",
     "诱导错分离 3 h 后点到 5-FOA 平板，72 h 定量", "等基因：同背景二倍体", "单条与两条单体组合", "loss", "2", "无", "二倍体",
     "菌落强度（按 10 个参照株在 YPAD 上校正）", "72 h", "未核实", "是（确认标签，只核实存在）", "未核实", "否",
     "Figure 1BC numeric data.xlsx 工作表 chromosome loss（137 个标签行；列 Nx、xN）；Figure 1D.xlsx（Mono13、Mono13; tub2∆、Mono6; Mono13）",
     "酵母结构检验", "不可匹配", "实验（染色体丢失集合）", "确认（仅记录可用性）",
     "Source data Fig. 1（MOESM4 zip）两表", "已核实", "只读了表头和标签行数；正文对 13 号单体与 6 号的相互作用有定性描述（已读）"],
    ["P3-038", "K26-competition-dis2&4", K26, "Saccharomyces cerevisiae", K_BG + "，单倍体荧光标记株", "无",
     "共培养，每 24 h 同法稀释；对照 YPAD+0.6% DMSO，处理 30 µg/ml 苯菌灵；流式定比例", "等基因：WT、dis2、dis4",
     "2+4", "gain", "1", "按配对", "单倍体", "两株相对丰度", "每天一次，共 3 个时间点", "未核实", "仅图（源数据未下载）",
     "未核实", "否（第 3 天单菌落 qPCR 核型 5/5，不是群体计数）", "Fig. EV5E", "酵母结构检验", "不可匹配",
     "实验（竞争）", "不分配", "Fig. EV5E；源数据位置（Fig. 6 源数据 zip，4.6 MB）未下载", "未核实", "竞争中 dis2 株获得 +13"],
    ["P3-039", "K26-arm-deletions", K26, "Saccharomyces cerevisiae", K_BG, "无", "部分染色体缺失（端粒种子序列）后药物平板稀释点样",
     "等基因：完整二体", "臂或区段", "loss（部分）", "按株", "无", "单倍体", "稀释点样定量", "24–48 h", "未核实",
     "仅图（源数据 zip 未下载）", "未核实", "否", "Fig. 3–6", "酵母结构检验", "不可匹配", "实验", "不分配",
     "Source data Fig. 3–6（MOESM6–9 zip，4.6–25 MB，未下载）", "未核实", "臂水平，不在 KARST 整条染色体状态空间"],
    # ---------------- Henault et al. 2026 (yeast) ----------------
    ["P3-040", "H26-monosomy-fitness", H26, "Saccharomyces cerevisiae", "杂合二倍体（CAN1/VIO 标记系统；多数 S288c，部分 JAY291 杂交）", "无",
     "YPD，微孔板生长曲线；预选单体克隆", "等基因：同背景二倍体对照", "1–16 号（逐染色体单体）", "loss", "2", "无", "二倍体",
     "相对适应度 ωA（最大斜率之比）", "生长曲线（时长未核实）", "预选单体每株 3 个独立克隆，二倍体对照三复", "是（表 D）",
     "是（重复斜率）", "否", "S1 Appendix 表 D", "酵母结构检验", "不可匹配", "实验", "不分配",
     "S1 Appendix（pgen.1012210.s016.xlsx）表 D；该文件下载被拒（PLOS 与 Europe PMC 均 403）", "未核实",
     "只核实了表目录（图注）；主要用于方案四（错分离与回复率）"],
    # ---------------- Bollen et al. 2021 ----------------
    ["P3-041", "B21-denovo-fitness-proxies", B21, "Homo sapiens", "PDTO-9（MSS 结直肠癌类器官，HUB 生物库 p9T）", "结直肠癌类器官",
     "BME 中培养，每周传代，<10 次传代；成像前 5–7 天传代", "同一类器官内正常分裂产生的子细胞", "按事件", "混合", "按核心核型",
     "核心核型", "近二倍体核心（含多处已有 CNA）", "错误分裂所产生子细胞的凋亡比例；细胞周期时长比；单细胞形成类器官（bulk 核型）",
     "数天（成像 72 h；类器官形成 9 天）", "按图（Fig. 5b–e 括号内计数）", "仅图（无源数据）", "否", "否",
     "Zenodo 4732372：#1-bulk-18012021（79）、#2-bulk-18012021（34）", "同背景直接生长差", "不可匹配", "实验（类器官）", "不分配",
     "Fig. 5b–e；Overview_datasets.xlsx 第 32–35 行", "仅有图", "没有指定染色体与方向的边级效应；对方案四更有用（见 p4_measurement_map.tsv）"],
]


def main():
    out = sys.argv[1]
    with open(out, "w", encoding="utf-8") as fh:
        fh.write("\t".join(COLS) + "\n")
        for r in ROWS:
            if len(r) != len(COLS):
                raise SystemExit("row %s has %d fields, expected %d" % (r[0], len(r), len(COLS)))
            for x in r:
                if "\t" in x or "\n" in x:
                    raise SystemExit("tab or newline in row %s" % r[0])
            fh.write("\t".join(r) + "\n")
    print("wrote", out, len(ROWS), "rows")


if __name__ == "__main__":
    main()
