"""Write sources/manifest.tsv: every consulted or downloaded item.
sha256 is computed here for every local file; descriptions are hand-entered.

Usage: python3 -I build_manifest.py <inventory dir> <repo root>
"""
import hashlib
import os
import sys

COLS = ["item_id", "doi_or_accession", "url", "access_date", "version", "sha256", "local_path",
        "used_tables_columns_rows", "access_level", "notes"]
DATE = "2026-11-22"
ZEN = "https://zenodo.org/api/records/4732372/files/%s/content"
GHW = "https://raw.githubusercontent.com/emmavwatson/NatGen2024/main/%s"
GHC = "https://raw.githubusercontent.com/ucl-cssb/CIN_PDO/master/%s"
SPR = "https://static-content.springer.com/esm/art%%3A%s/MediaObjects/%s"
EPMC_S = "https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=DOI:%%22%s%%22&format=json&resultType=core"
ENA_S = ("https://www.ebi.ac.uk/ena/portal/api/search?result=study&query=study_accession=%s%%20OR%%20secondary_study_accession=%s"
         "&fields=study_accession,secondary_study_accession,study_title,scientific_name,tax_id,first_public,last_updated&format=tsv")
ENA_R = ("https://www.ebi.ac.uk/ena/portal/api/filereport?accession=%s&result=read_run"
         "&fields=run_accession,sample_accession,scientific_name,library_strategy,instrument_model,first_public&format=tsv")

# (item_id, doi/accession, url, version, local path relative to sources/, use, access, notes)
DOWNLOADED = [
    ("D01", "10.1016/j.ccell.2016.12.004", EPMC_S % "10.1016/j.ccell.2016.12.004", "检索时版本",
     "europepmc_search_10_1016_j_ccell_2016_12_004/search.json", "PMCID PMC5713901、开放状态、全文入口", "公开元数据", "第一次请求无响应，重试成功"),
    ("D02", "10.1038/s41588-024-01665-2", EPMC_S % "10.1038/s41588-024-01665-2", "检索时版本",
     "europepmc_search_10_1038_s41588-024-01665-2/search.json", "PMCID PMC11096114", "公开元数据", ""),
    ("D03", "10.1038/s44319-026-00767-8", EPMC_S % "10.1038/s44319-026-00767-8", "检索时版本",
     "europepmc_search_10_1038_s44319-026-00767-8/search.json", "PMCID PMC13219433", "公开元数据", ""),
    ("D04", "10.1038/s41588-021-00891-2", EPMC_S % "10.1038/s41588-021-00891-2", "检索时版本",
     "europepmc_search_10_1038_s41588-021-00891-2/search.json", "PMCID PMC8346364", "公开元数据", ""),
    ("D05", "10.1371/journal.pgen.1012210", EPMC_S % "10.1371/journal.pgen.1012210", "检索时版本",
     "europepmc_search_10_1371_journal_pgen_1012210/search.json", "PMCID PMC13318051", "公开元数据", ""),
    ("D06", "10.1016/j.xgen.2022.100096", EPMC_S % "10.1016/j.xgen.2022.100096", "检索时版本",
     "europepmc_search_10_1016_j_xgen_2022_100096/search.json", "Kester：仅登记元数据（PMCID、开放状态）", "公开元数据", "封存来源；只看登记信息"),
    ("D07", "10.1038/s41586-021-03648-3", EPMC_S % "10.1038/s41586-021-03648-3", "检索时版本",
     "europepmc_search_10_1038_s41586-021-03648-3/search.json", "Salehi：摘要中的系别描述（breast epithelium；TNBC PDX）", "公开元数据", "用于重叠核查"),
    ("D08", "PMC11096114", "https://www.ebi.ac.uk/europepmc/webservices/rest/PMC11096114/fullTextXML", "Europe PMC 全文 XML",
     "epmc_fulltext_Watson2024_PMC11096114/fulltext.xml", "正文、方法（Establishing clonal aneuploid cell lines；Growth assays；Competition assays）、图注、数据可用性",
     "公开（CC BY）", ""),
    ("D09", "PMC13219433", "https://www.ebi.ac.uk/europepmc/webservices/rest/PMC13219433/fullTextXML", "Europe PMC 全文 XML",
     "epmc_fulltext_Koller2026_PMC13219433/fulltext.xml", "正文、方法、图注、补充材料目录", "公开（CC BY）", ""),
    ("D10", "PMC13318051", "https://www.ebi.ac.uk/europepmc/webservices/rest/PMC13318051/fullTextXML", "Europe PMC 全文 XML",
     "epmc_fulltext_Henault2026_PMC13318051/fulltext.xml", "方法、S1 Appendix 表目录、数据可用性（PRJNA1414607）", "公开（CC BY）",
     "与本地 literature_sources_20261121/Henault_2026.xml 哈希不同（来源格式不同）"),
    ("D11", "PMC8346364", "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=8346364", "NCBI efetch XML",
     "ncbi_efetch_Bollen2021_PMC8346364/efetch.xml", "方法（类器官培养、成像、测序、建模）、数据可用性（EGA、Zenodo）", "公开（CC BY）",
     "Europe PMC fullTextXML 返回 500，改用 NCBI"),
    ("D12", "PMC5713901", "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=5713901", "NCBI efetch XML（作者稿）",
     "ncbi_efetch_Sheltzer2017_PMC5713901/efetch.xml", "正文、图注 1–7、表 1、SRA 编号", "公开（NIH 作者稿）", "Europe PMC fullTextXML 返回 500"),
    ("D13", "10.1016/j.ccell.2016.12.004", "https://api.crossref.org/works/10.1016/j.ccell.2016.12.004", "Crossref 记录",
     "crossref_sheltzer2017/work.json", "PII S1535610816305992，用于定位补充文件", "公开元数据", ""),
    ("D14", "10.1016/j.ccell.2016.12.004", "https://ars.els-cdn.com/content/image/1-s2.0-S1535610816305992-mmc1.pdf", "mmc1（补充信息）",
     "sheltzer2017_mmc1/1-s2.0-S1535610816305992-mmc1.pdf", "补充图 S1–S8 图注；Supplemental Experimental Procedures（细胞计数、3T3 传代、竞争实验）", "公开", "pdftotext 转文本阅读"),
    ("D15", "10.5281/zenodo.4732372", "https://zenodo.org/api/records/4732372", "记录 2021-05-18 更新；CC BY 4.0",
     "zenodo_4732372_record/record.json", "文件清单（23 个文件、大小、md5）", "公开", ""),
    ("D16", "10.5281/zenodo.4732372", ZEN % "Overview_datasets.xlsx", "md5 7f963363b68c65bd16bf8462b6846f8d（与记录一致）",
     "zenodo_4732372_overview/Overview_datasets.xlsx",
     "工作表 Overview_datasets 第 4–35 行（数据集 ID、细胞数、成像与否、光转换分裂 ID）；工作表 Overview_samples 全部列（细胞 ID）", "公开", ""),
    ("D17", "10.5281/zenodo.4732372", ZEN % "dataset_P9T_20190409_2.csv", "md5 8ee091139d626ed2ec677858a51d85c5（与记录一致）",
     "zenodo_4732372_dataset_P9T_20190409_2/dataset_P9T_20190409_2.csv", "只核对结构：列 CHR;START;END+12 个细胞列；23 条染色体 bin 数；拷贝数取值集合", "公开", ""),
    ("D18", "10.5281/zenodo.4732372", ZEN % "dataset_photoconverted.csv", "md5 2a5bfbff54ff71af4067b27e3ccee7f1（与记录一致）",
     "zenodo_4732372_dataset_photoconverted/dataset_photoconverted.csv", "只核对结构：191 个样品列（.1/.2/.3 后缀计数）、24 条染色体、拷贝数取值集合", "公开", ""),
    ("D19", "10.1038/s41588-021-00891-2", SPR % ("10.1038%2Fs41588-021-00891-2", "41588_2021_891_MOESM3_ESM.xlsx"), "MOESM3",
     "bollen2021_MOESM3_supptables/41588_2021_891_MOESM3_ESM.xlsx", "Table 1（引物）全表；Table 2 第 1–6 行（与 Zenodo Overview 相同）", "公开", ""),
    ("D20", "10.5281/zenodo.4762533", "https://zenodo.org/api/records/4762533", "CIN_PDO 记录；CC BY 4.0", "zenodo_4762533_record/record.json",
     "确认 CIN_PDO.zip 为 Bollen 建模仓库的存档（未下载 zip）", "公开", ""),
    ("D21", "github ucl-cssb/CIN_PDO", "https://api.github.com/repos/ucl-cssb/CIN_PDO/git/trees/HEAD?recursive=1", "commit 57b06e5a（2021-05-14）",
     "github_CIN_PDO_tree/tree.json", "仓库目录：data/trees/4trees、60trees、abc_smc 等", "公开（MIT）", ""),
    ("D22", "github ucl-cssb/CIN_PDO", "https://api.github.com/repos/ucl-cssb/CIN_PDO/commits/master", "commit 57b06e5a", "github_CIN_PDO_headcommit/commit.json",
     "版本记录", "公开", ""),
    ("D23", "github ucl-cssb/CIN_PDO", GHC % "README.md", "commit 57b06e5a", "github_CIN_PDO_f01/README.md.txt", "模型与输出说明", "公开", ""),
    ("D24", "github ucl-cssb/CIN_PDO", GHC % "data/README.md", "commit 57b06e5a", "github_CIN_PDO_f02/data_README.md.txt",
     "树文件字段定义（帧长 3 min / 4.5 min）、数据汇总表（错误次数、死亡次数）", "公开", ""),
    ("D25", "github ucl-cssb/CIN_PDO", GHC % "script/README.md", "commit 57b06e5a", "github_CIN_PDO_f03/script_README.md.txt", "脚本目录说明", "公开", "未运行任何脚本"),
    ("D26", "github ucl-cssb/CIN_PDO", GHC % "data/trees/4trees/dataset_20190409_2.nwk", "commit 57b06e5a", "github_CIN_PDO_f04/data_trees_4trees_dataset_20190409_2.nwk.txt", "叶节点命名与分支长度", "公开", ""),
    ("D27", "github ucl-cssb/CIN_PDO", GHC % "data/trees/4trees/dataset_20190409_2_divtree.txt", "commit 57b06e5a", "github_CIN_PDO_f05/data_trees_4trees_dataset_20190409_2_divtree.txt.txt", "列 parent, child, time", "公开", ""),
    ("D28", "github ucl-cssb/CIN_PDO", GHC % "data/trees/4trees/dataset_20190409_2_divtree_blenratio.txt", "commit 57b06e5a", "github_CIN_PDO_f06/data_trees_4trees_dataset_20190409_2_divtree_blenratio.txt.txt", "列 type, time, after, before, after21, after22", "公开", ""),
    ("D29", "github ucl-cssb/CIN_PDO", GHC % "data/trees/4trees/dataset_20190409_2_full_elist.txt", "commit 57b06e5a", "github_CIN_PDO_f07/data_trees_4trees_dataset_20190409_2_full_elist.txt.txt", "列 type(E/N), parent, child, length", "公开", ""),
    ("D30", "github ucl-cssb/CIN_PDO", GHC % "data/trees/4trees/dataset_20190409_2_rvec.txt", "commit 57b06e5a", "github_CIN_PDO_f08/data_trees_4trees_dataset_20190409_2_rvec.txt.txt", "汇总统计格式", "公开", ""),
    ("D31", "github ucl-cssb/CIN_PDO", GHC % "data/trees/4trees/dataset_20190409_2.txt", "commit 57b06e5a", "github_CIN_PDO_f09/data_trees_4trees_dataset_20190409_2.txt.txt", "片段表格式；细胞 ID 列（12 个细胞）", "公开", ""),
    ("D32", "github ucl-cssb/CIN_PDO", GHC % "data/trees/60trees/early_P5_OE_155.nwk", "commit 57b06e5a", "github_CIN_PDO_f10/data_trees_60trees_early_P5_OE_155.nwk.txt", "60 棵树的格式示例", "公开", ""),
    ("D33", "github ucl-cssb/CIN_PDO", GHC % "data/trees/60trees/early_P5_OE_155.txt", "commit 57b06e5a", "github_CIN_PDO_f11/data_trees_60trees_early_P5_OE_155.txt.txt", "边表格式", "公开", ""),
    ("D34", "github ucl-cssb/CIN_PDO", GHC % "data/trees/60trees/early_P5_OE_155_full.txt", "commit 57b06e5a", "github_CIN_PDO_f12/data_trees_60trees_early_P5_OE_155_full.txt.txt", "边表+E/N", "公开", ""),
    ("D35", "github ucl-cssb/CIN_PDO", GHC % "script/preprocess/parse_real_cna.R", "commit 57b06e5a", "github_CIN_PDO_f13/script_preprocess_parse_real_cna.R.txt",
     "以文本检索有无叶节点↔细胞 ID 对照（未找到）", "公开", "只作文本阅读，未执行"),
    ("D36", "github ucl-cssb/CIN_PDO", GHC % "data/trees/4trees/dataset_20181127_full_elist.txt", "commit 57b06e5a", "github_CIN_PDO_f14/data_trees_4trees_dataset_20181127_full_elist.txt.txt", "第二套树的格式核对", "公开", ""),
    ("D37", "github ucl-cssb/CIN_PDO", GHC % "data/trees/4trees/dataset_20181127_divtree_blenratio.txt", "commit 57b06e5a", "github_CIN_PDO_f15/data_trees_4trees_dataset_20181127_divtree_blenratio.txt.txt", "格式核对", "公开", ""),
    ("D38", "github emmavwatson/NatGen2024", "https://api.github.com/repos/emmavwatson/NatGen2024", "仓库元数据；GPL-3.0", "github_NatGen2024_repo/repo.json", "许可与默认分支", "公开", ""),
    ("D39", "github emmavwatson/NatGen2024", "https://api.github.com/repos/emmavwatson/NatGen2024/git/trees/HEAD?recursive=1", "commit 18b7b015（2023-12-17）",
     "github_NatGen2024_tree/tree.json", "文件清单与大小（Fig1/Fig2/Fig5 RData 55.9/94.9/95.9 MB 未下载）", "公开", ""),
    ("D40", "github emmavwatson/NatGen2024", "https://api.github.com/repos/emmavwatson/NatGen2024/commits/main", "commit 18b7b015", "github_NatGen2024_headcommit/commit.json", "版本记录", "公开", ""),
    ("D41", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_Fig4_All_data.RData", "commit 18b7b015", "github_NatGen2024_Fig4_data/NatGen_2024_Fig4_All_data.RData",
     "dfHMEC（7 行）、dfRPTEC（14 行）：strain 与 N；growth_rate_combined4（81 行）：status1、strain5 计数；time_to_clonal_takeover（6 行）：id。数值列未读",
     "公开", "未用 R 加载；用 scripts/rdata_frames.py 按字节解析结构"),
    ("D42", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_ExtDataFig2_All_data.RData", "commit 18b7b015", "github_NatGen2024_ExtDataFig2_data/NatGen_2024_ExtDataFig2_All_data.RData",
     "Fig_S2a_c：列名与 23 行染色体；数值未读", "公开", "同上"),
    ("D43", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_ExtDataFig1_All_data.RData", "commit 18b7b015", "github_NatGen2024_ExtDataFig1_data/NatGen_2024_ExtDataFig1_All_data.RData",
     "只做字符串扫描：存在 Sample_ID、Chromosome、copy.number 等片段表列与单细胞 bam 名", "公开", "含 S4/环境对象，结构解析器在此停止；未用 R 加载"),
    ("D44", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_Fig4_All_code.r", "commit 18b7b015", "github_NatGen2024_code_NatGen_2024_Fig4_All_code/NatGen_2024_Fig4_All_code.r.txt",
     "Fig. 4a–e 用到的对象与列名；脚本内写死的亲本二倍体生长率参考线（HMEC 与 RPTEC 各一）已被看到", "公开", "只作文本阅读"),
    ("D45", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_ExtDataFig1_All_code.r", "commit 18b7b015", "github_NatGen2024_code_NatGen_2024_ExtDataFig1_All_code/NatGen_2024_ExtDataFig1_All_code.r.txt", "单细胞片段表来源说明", "公开", "只作文本阅读"),
    ("D46", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_Fig1_All_code.r", "commit 18b7b015", "github_NatGen2024_code_NatGen_2024_Fig1_All_code/NatGen_2024_Fig1_All_code.r.txt", "Fig. 1b,c 克隆谱对象名", "公开", "只作文本阅读"),
    ("D47", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_Fig2_All_code.r", "commit 18b7b015", "github_NatGen2024_code_NatGen_2024_Fig2_All_code/NatGen_2024_Fig2_All_code.r.txt", "Fig. 2b 进化实验对象名", "公开", "只作文本阅读"),
    ("D48", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_ExtDataFig10_All_code.r", "commit 18b7b015", "github_NatGen2024_code_NatGen_2024_ExtDataFig10_All_code/NatGen_2024_ExtDataFig10_All_code.r.txt", "共培养实验对象名", "公开", "只作文本阅读"),
    ("D49", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_Fig6_All_code.r", "commit 18b7b015", "github_NatGen2024_code_NatGen_2024_Fig6_All_code/NatGen_2024_Fig6_All_code.r.txt", "竞争实验对象名", "公开", "只作文本阅读"),
    ("D50", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_ExtDataFig2_All_code.r", "commit 18b7b015", "github_NatGen2024_code_NatGen_2024_ExtDataFig2_All_code/NatGen_2024_ExtDataFig2_All_code.r.txt", "Fig_S2a_c 列用途", "公开", "只作文本阅读"),
    ("D51", "github emmavwatson/NatGen2024", GHW % "NatGen_2024_ExtDataFig5_All_code.r", "commit 18b7b015", "github_NatGen2024_code_NatGen_2024_ExtDataFig5_All_code/NatGen_2024_ExtDataFig5_All_code.r.txt", "进化实验数据指向 PRJNA634423", "公开", "只作文本阅读"),
    ("D52", "10.1038/s41588-024-01665-2", SPR % ("10.1038%2Fs41588-024-01665-2", "41588_2024_1665_MOESM3_ESM.xlsx"), "MOESM3",
     "watson2024_MOESM3_supptables/41588_2024_1665_MOESM3_ESM.xlsx", "工作表名与行数（TableS1–S4）；TableS1、TableS4 表头", "公开", "突变/SV/Notch 基因集，与生长无关"),
    ("D53", "10.1038/s44319-026-00767-8", SPR % ("10.1038%2Fs44319-026-00767-8", "44319_2026_767_MOESM3_ESM.xlsx"), "Dataset EV1",
     "koller2026_datasetEV1/44319_2026_767_MOESM3_ESM.xlsx",
     "Legend 全表；8 个条件工作表的第 1–3 行与标签列计数（第 3 行 [1, 2] 数值被显示）", "公开", "确认侧只核实存在"),
    ("D54", "10.1038/s44319-026-00767-8", SPR % ("10.1038%2Fs44319-026-00767-8", "44319_2026_767_MOESM4_ESM.zip"), "Source data Fig. 1",
     "koller2026_sourcedata_fig1/44319_2026_767_MOESM4_ESM.zip", "zip 目录（2 个 xlsx 与 __MACOSX 元文件）", "公开", "只用 zipfile 读取，不解压可执行内容"),
    ("D55", "10.1038/s44319-026-00767-8", "（由 D54 解出）", "Source data Fig. 1", "koller2026_sourcedata_fig1_extracted/Figure_1BC_numeric_data.xlsx",
     "chromosome gain 第 1–4 行与有值行计数（训练）；chromosome loss 只读表头与标签行数（确认）", "公开", "从 D54 解出，与压缩包分开存放"),
    ("D56", "10.1038/s44319-026-00767-8", "（由 D54 解出）", "Source data Fig. 1", "koller2026_sourcedata_fig1_extracted/Figure_1D.xlsx", "只读表头（确认侧）", "公开", "从 D54 解出"),
    ("D57", "PRJNA645018", ENA_S % ("PRJNA645018", "PRJNA645018"), "检索时版本", "ena_study_PRJNA645018/study.tsv", "Kester 登记：研究标题、SRP271046、公开日期", "公开元数据", "封存来源，只查登记"),
    ("D58", "PRJNA645018", ENA_R % "PRJNA645018", "检索时版本", "ena_runs_PRJNA645018/runs.tsv", "只数运行数与文库类型（1068 个：AMPLICON 941、WGS 127）", "公开元数据", "未看样品标题与时间点"),
    ("D59", "PRJNA634423", ENA_S % ("PRJNA634423", "PRJNA634423"), "检索时版本", "ena_study_PRJNA634423/study.tsv", "Watson 登记", "公开元数据", ""),
    ("D60", "PRJNA634423", ENA_R % "PRJNA634423", "检索时版本", "ena_runs_PRJNA634423/runs.tsv", "运行数与文库类型（1122 个）", "公开元数据", ""),
    ("D61", "PRJNA634423", "https://www.ebi.ac.uk/ena/portal/api/filereport?accession=PRJNA634423&result=read_run&fields=run_accession,sample_accession,sample_alias,sample_title,library_name,library_strategy,first_public&format=tsv",
     "检索时版本", "ena_runs_PRJNA634423_titles/runs_titles.tsv", "样品标题计数：HM_rev_sc* 109、RP_rev_sc* 82；进化时间序列标题格式", "公开元数据", ""),
    ("D62", "SRP094642", ENA_S % ("SRP094642", "SRP094642"), "检索时版本", "ena_study_SRP094642/study.tsv", "Sheltzer 登记（PRJNA356424）", "公开元数据", ""),
    ("D63", "SRP094642", ENA_R % "SRP094642", "检索时版本", "ena_runs_SRP094642/runs.tsv", "运行数：人 29、小鼠 73（WGS）", "公开元数据", ""),
    ("D64", "PRJNA1414607", ENA_S % ("PRJNA1414607", "PRJNA1414607"), "检索时版本", "ena_study_PRJNA1414607/study.tsv", "Hénault 登记", "公开元数据", ""),
    ("D65", "PRJNA1414607", ENA_R % "PRJNA1414607", "检索时版本", "ena_runs_PRJNA1414607/runs.tsv", "运行数：483（WGS）", "公开元数据", ""),
]

# consulted but not downloaded (or refused)
CONSULTED = [
    ("C01", "10.1038/s41588-024-01665-2", SPR % ("10.1038%2Fs41588-024-01665-2", "41588_2024_1665_MOESM5_ESM.xlsx"), "HEAD：63,357,565 字节",
     "未下载：Source Data Figs. 1–6、ED 1–10（含图像），超出最小必要", "公开"),
    ("C02", "10.1038/s41588-024-01665-2", SPR % ("10.1038%2Fs41588-024-01665-2", "41588_2024_1665_MOESM1_ESM.pdf"), "HEAD：270,141 字节", "未下载（补充图注）", "公开"),
    ("C03", "10.1038/s44319-026-00767-8", SPR % ("10.1038%2Fs44319-026-00767-8", "44319_2026_767_MOESM1_ESM.pdf"), "HEAD：94,473,300 字节", "未下载（Appendix，含 qPCR 核型表 S1）", "公开"),
    ("C04", "10.1038/s44319-026-00767-8", SPR % ("10.1038%2Fs44319-026-00767-8", "44319_2026_767_MOESM5_ESM.zip … MOESM9_ESM.zip"),
     "HEAD：131,078；25,405,329；6,239,618；11,864,849；4,574,531 字节", "未下载（Fig. 2–6 源数据）", "公开"),
    ("C05", "10.1038/s41588-021-00891-2", SPR % ("10.1038%2Fs41588-021-00891-2", "41588_2021_891_MOESM1_ESM.pdf"), "HEAD：12,567,525 字节",
     "未下载（Supplementary Notes 1–4：光转换分裂谱图、谱系映射、建模）", "公开"),
    ("C06", "10.1016/j.ccell.2016.12.004", "https://ars.els-cdn.com/content/image/1-s2.0-S1535610816305992-mmc2.pdf", "HEAD：8,736,644 字节", "未下载", "公开"),
    ("C07", "10.1371/journal.pgen.1012210", "https://journals.plos.org/plosgenetics/article/file?type=supplementary&id=10.1371/journal.pgen.1012210.s016",
     "302 后 403", "下载被拒；S1 Appendix 表 A–I 未取得", "公开（访问被拒）"),
    ("C08", "PMC11096114 等", "https://europepmc.org/articles/PMC<ID>/bin/<file>", "403", "Europe PMC 补充文件入口对本客户端返回 403（6 个文件）", "公开（访问被拒）"),
    ("C09", "PMC5713901", "https://pmc.ncbi.nlm.nih.gov/articles/instance/5713901/bin/NIHMS908957-supplement-Supplemental.pdf", "返回 1.8 kB HTML", "未取得；改用 Elsevier mmc1", "公开"),
    ("C10", "PMC13318051", "https://www.ebi.ac.uk/europepmc/webservices/rest/PMC13318051/supplementaryFiles", "HEAD：zip，大小未给出", "未下载（含 .avi 影片）", "公开"),
    ("C11", "PMC8346364 / PMC5713901", "https://www.ebi.ac.uk/europepmc/webservices/rest/<PMCID>/fullTextXML", "HTTP 500", "改用 NCBI efetch", "公开"),
    ("C12", "EGAS00001003812", "https://ega-archive.org/studies/EGAS00001003812", "—", "未访问；论文写明 BAM 受控访问，DAC EGAC00001000432", "受控访问"),
    ("C13", "10.5281/zenodo.4732372", ZEN % "<其余 20 个 dataset_*.csv>", "记录中 md5", "未下载；只按记录登记文件名与大小", "公开"),
    ("C14", "github heasleyl/A_unified_model_of_aneuploid_karyotype_dynamics；github mhenault1/fflucsim", "https://github.com/heasleyl/A_unified_model_of_aneuploid_karyotype_dynamics", "—",
     "未查看（Hénault 正文所列脚本仓库）", "公开"),
    ("C15", "github emmavwatson/CNAplot", "https://github.com/emmavwatson/CNAplot", "—", "未查看（拷贝数调用流程）", "公开"),
]


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main():
    inv, repo = sys.argv[1], sys.argv[2]
    src = os.path.join(inv, "sources")
    rows = []
    seen = set()
    for item, acc, url, ver, rel, use, access, notes in DOWNLOADED:
        p = os.path.join(src, rel)
        if not os.path.isfile(p):
            raise SystemExit("missing " + p)
        seen.add(os.path.normpath(p))
        rows.append([item, acc, url, DATE, ver, sha(p), "sources/" + rel, use, access, notes])
    for root, _, files in os.walk(src):
        for f in files:
            p = os.path.normpath(os.path.join(root, f))
            if f == "manifest.tsv":
                continue
            if p not in seen:
                raise SystemExit("unlisted download " + p)
    for item, acc, url, ver, use, access in CONSULTED:
        rows.append([item, acc, url, DATE, ver, "—", "—（未下载）", use, access, ""])
    local = [
        ("L01", "dev/literature_sources_20261121/Henault_2026.xml", "Hénault 全文（既有下载，只读复用）", "与 D10 互相核对"),
        ("L02", "dev/literature_sources_20261121/Kester_2022_PMC9903660_BioC.json", "Kester：只用于类器官系来源（Methods：APKS 来自 Clevers 实验室，Drost 等；P11N 供体系）",
         "关键词检索时屏幕上显示了部分结果段落；本清单未使用其中任何结果"),
        ("L03", "dev/literature_sources_20261121/crossref.json", "15 篇论文题录（核对 Lee 等即 Watson、Lee 等同一篇）", ""),
        ("L04", "dev/PLAN_TWO_TIMEPOINT_RELIABILITY_CLAUDE_20261122.md", "步骤 12 与数据入口段", "规格"),
        ("L05", "dev/KARST_局限与改进方案_文献调研_20261121.md", "方案三、方案四、来源与复核", "规格"),
        ("L06", "R/sparse-joint-rates.R", "fit_sparse_joint_rates()、predict 方法全文", "与 snapshot/pkg/R 副本哈希相同"),
        ("L07", "R/sparse-joint.R", "fit_sparse_joint() 默认值（beta=0.00005，birth_rate=1，birth_rate_log_sd=0.05）与参数说明（第 820–829、988–995 行）", ""),
        ("L08", "src/karst_core.h", "chromosome_transition_probability()（第 101–115 行）：每拷贝以 β 错分离、各以 1/2 去向两子细胞", ""),
        ("L09", "benchmark/paper/R/salehi.R", "第 30 行：SA906、SA039 每次传代按 5 天，PDX 按 15 天", "dt 单位"),
        ("L10", "dev/realdata/PLAN.md", "第 150–151 行：Salehi 开发组与确认组、GBM 的划分", "重叠核查"),
    ]
    for item, rel, use, notes in local:
        p = os.path.join(repo, rel)
        rows.append([item, "本地仓库文件", "file://" + p, DATE, "工作树当前版本", sha(p), p, use, "本地只读", notes])
    out = os.path.join(src, "manifest.tsv")
    with open(out, "w", encoding="utf-8") as fh:
        fh.write("\t".join(COLS) + "\n")
        for r in rows:
            assert len(r) == len(COLS), r[0]
            for x in r:
                assert "\t" not in x and "\n" not in x, r[0]
            fh.write("\t".join(r) + "\n")
    print("wrote", out, len(rows), "rows")


if __name__ == "__main__":
    main()
