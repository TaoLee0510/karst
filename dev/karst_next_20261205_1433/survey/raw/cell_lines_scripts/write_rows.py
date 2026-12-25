# Writes survey/raw/cell_lines.tsv (package B2, stream cell_lines). Values, quotes and links typed from
# the sources read on 2026-12-05 (papers and metadata pages only). Run: python3 -I write_rows.py <out.tsv>
import csv, sys
HDR = open(sys.argv[2]).readline().rstrip('\n').split('\t')   # survey/EXTRACTION.tsv header
INV = 'dev/realdata_provenance_20261205/INVENTORY.md'
NR = 'not_reported'
SAL = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC8396073/'
SALD = 'https://www.nature.com/articles/s41586-021-03648-3#data-availability'
FUN = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC9712114/'
LUK = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC8933054/'
DAT = 'https://europepmc.org/article/PPR/PPR1008455'
DATE = 'https://www.ebi.ac.uk/ena/browser/view/PRJEB115769'
SCH = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11810791/'
SCHG = 'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE270567'
KT = 'https://pmc.ncbi.nlm.nih.gov/articles/PMC11463636/'
KTA = 'https://europepmc.org/article/PPR/PPR722396'
KTB = 'https://www.ncbi.nlm.nih.gov/bioproject/950110'
WAN = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC6067130/'
HON = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC6718416/'
HONG = 'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE122743'
HONS = 'https://static-content.springer.com/esm/art%3A10.1038%2Fs41467-019-11721-9/MediaObjects/41467_2019_11721_MOESM1_ESM.pdf'
RTP = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC10015890/'
RTPG = 'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE221180'
MAR = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC7563413/'
FRA = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11925205/'
FRAG = 'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE247684'
ORE = 'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC9209846/'
OREG = 'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE150949'
NOTL = ('no', 'not listed', INV)

def F(v, q='', l=''):
    return (v, q, l)

rows = []

# ---------- tier 1 ----------
rows.append(dict(
 row_id='cell_lines-001', data_set_name='184-hTERT wild type (p53wt) serial passage time series', unit_id='SA039 (184-hTERT L9 wild type)',
 doi_primary='10.1038/s41586-021-03648-3', doi_other='10.1016/j.cell.2019.10.026; 10.1038/s41586-022-05249-0',
 papers='Salehi 2021 Nature; Laks 2019 Cell (same lines, mis-segregation); Funnell 2022 Nature (reuse); Beck 2025 Nat Commun (reuse)',
 found_via='seed S01', tier='1', notes='Seen by KARST. cells_per_timepoint_qc as total per series (schema rule 9: range from the steward summary to be filled by B4/steward).',
 system=F('cell_line','We first applied the framework to immortalized 184hTERT diploid breast epithelial cell lines',SAL),
 tissue=F('breast epithelium (immortalized, non-transformed)','immortalized 184hTERT diploid breast epithelial cell lines',SAL),
 technology=F('DLP+','Raw sequencing data for DLP + and 10x scRNA-seq are available from the European Genome-Phenome under study ID EGAS00001004448',SALD),
 cn_resolution=F(NR,'',SAL),
 n_timepoints=F('4','Genome sequencing was undertaken at passages 25, 30, 51 and 60 from the wild type branch',SAL),
 timepoint_labels=F('p25; p30; p51; p60','Genome sequencing was undertaken at passages 25, 30, 51 and 60 from the wild type branch',SAL),
 interval_days=F(NR,'',SAL),
 interval_passages=F('5; 21; 9','derived: 30-25; 51-30; 60-51; inputs: Genome sequencing was undertaken at passages 25, 30, 51 and 60 from the wild type branch',SAL),
 interval_divisions_est=F('not_applicable','',SAL),
 doubling_time_hours=F(NR,'',SAL),
 cells_per_timepoint_qc=F('2713 (total over 4 time points; basis total)','A median of 1,231 cells per passage were whole genome sequenced yielding a total of 2713, 3264, and 4881 genomes for each timeseries, respectively',SAL),
 treatment=F('untreated','We contrasted 4 timeseries samples of wildtype (p53wt) cells (60 passages over 300 days)',SAL),
 ploidy_or_wgd=F('diploid at start','immortalized 184hTERT diploid breast epithelial cell lines',SAL),
 lineage_structure=F('serial','Genome sequencing was undertaken at passages 25, 30, 51 and 60 from the wild type branch',SAL),
 access=F('controlled','Raw sequencing data for DLP + and 10x scRNA-seq are available from the European Genome-Phenome under study ID EGAS00001004448',SALD),
 accession=F('EGA:EGAS00001004448','available from the European Genome-Phenome under study ID EGAS00001004448',SALD),
 licence=F(NR,'',SALD),
 has_processed_cn_matrix=F('unknown','Single-cell data from this report may be visualized in an instance of our scWGS exploration platform, Alhena, available at https://www.cellmine.org . Source data are provided with this paper.',SALD),
 seen_by_karst=F('yes','| Salehi SA039 | **Used in development** (development line) | same | same |',INV)))

rows.append(dict(
 row_id='cell_lines-002', data_set_name='184-hTERT TP53-/- (p53-/-) branches a and b serial passage time series', unit_id='SA906 (184-hTERT-L9 TP53-/- clone 95.22; branches SA906a, SA906b)',
 doi_primary='10.1038/s41586-021-03648-3', doi_other='10.1016/j.cell.2019.10.026; 10.1038/s41586-022-05249-0',
 papers='Salehi 2021 Nature; Laks 2019 Cell; Funnell 2022 Nature (extra serial-passage cells SA906a-extra, SA906b-extra); Beck 2025 Nat Commun (reuse)',
 found_via='seed S01', tier='1', notes='Seen by KARST. Funnell 2022 Supplementary Table 3 adds SA906a-extra (3061 high-quality cells) and SA906b-extra (4732) from serial passaging; Zenodo 6998936 (CC-BY-4.0) holds processed per-cell copy number for those.',
 system=F('cell_line','two isogenic null (p53−/−) parallel branches (p53−/−a and p53−/−b), each passaged over 60 generations (285 and 220 days, respectively), and sampled 7 times',SAL),
 tissue=F('breast epithelium (immortalized, TP53 knockout)','The human mammary epithelial cell line 184-hTERT wild type and isogenic 184-hTERT-P53 KO cell line, generated from 184hTERT WT-L9',SAL),
 technology=F('DLP+','Raw sequencing data for DLP + and 10x scRNA-seq are available from the European Genome-Phenome under study ID EGAS00001004448',SALD),
 cn_resolution=F('500 kb bins','The genome was segregated into 500-kb bins, and GC-corrected read counts were calculated for each bin.',FUN),
 n_timepoints=F('7 per branch','passages 10, 15, 25, 30, 40, 50 and 57 from p53−/− branch a and passages 20, 30, 35, 40, 45, 50 and 55 from p53−/− branch b',SAL),
 timepoint_labels=F('a: p10; p15; p25; p30; p40; p50; p57 | b: p20; p30; p35; p40; p45; p50; p55','passages 10, 15, 25, 30, 40, 50 and 57 from p53−/− branch a and passages 20, 30, 35, 40, 45, 50 and 55 from p53−/− branch b',SAL),
 interval_days=F(NR,'',SAL),
 interval_passages=F('a: 5; 10; 5; 10; 10; 7 | b: 10; 5; 5; 5; 5; 5','derived: differences of consecutive passages; inputs: passages 10, 15, 25, 30, 40, 50 and 57 from p53−/− branch a and passages 20, 30, 35, 40, 45, 50 and 55 from p53−/− branch b',SAL),
 interval_divisions_est=F('not_applicable','',SAL),
 doubling_time_hours=F(NR,'',SAL),
 cells_per_timepoint_qc=F('a: 3264 total; b: 4881 total (basis total)','A median of 1,231 cells per passage were whole genome sequenced yielding a total of 2713, 3264, and 4881 genomes for each timeseries, respectively',SAL),
 treatment=F('untreated','Two branches of 184-hTERT-p53−/− (clone 95.22) along with the counterpart wild type branch were serially passaged over ~55-60 generations',SAL),
 ploidy_or_wgd=F('WGD in part of branch a','Clone A, the highest fitness clone in p53−/−a (57% of cells at last timepoint, 1 + s = 1.05 ± 0.09) exhibited whole genome doubling',SAL),
 lineage_structure=F('branching','Two branches of 184-hTERT-p53−/− (clone 95.22) along with the counterpart wild type branch were serially passaged over ~55-60 generations',SAL),
 access=F('controlled','available from the European Genome-Phenome under study ID EGAS00001004448',SALD),
 accession=F('EGA:EGAS00001004448; Zenodo:6998936','available from the European Genome-Phenome under study ID EGAS00001004448',SALD),
 licence=F(NR,'',SALD),
 has_processed_cn_matrix=F('unknown','Single-cell data from this report may be visualized in an instance of our scWGS exploration platform, Alhena',SALD),
 seen_by_karst=F('yes','| Salehi SA906 | **Used in development** (confirmation line until 2026-11-21, then spent; also WGD evidence) | same | same |',INV)))

rows.append(dict(
 row_id='cell_lines-003', data_set_name='184-hTERT TP53-/- with BRCA1 or BRCA2 loss-of-function lineages', unit_id='SA1054 (BRCA1-/-); SA1292 (BRCA1+/-); SA1055, SA1056 (BRCA2-/-); SA1188 (BRCA2+/-); parents SA039, SA906',
 doi_primary='10.1038/s41586-022-05249-0', doi_other='',
 papers='Funnell 2022 Nature',
 found_via='seed S04', tier='1', notes='Time axis is the lineage WT -> TP53-/- -> BRCA edits at relative passages (Fig. 1a, image); per-passage cell counts not in text. Parents are seen sets; derived lines are not listed in INVENTORY. Treat as seen until the main session rules (Q5 analogue). Check Fig. 1a for passages.',
 system=F('cell_line','Single-cell genome properties of CRISPR–Cas9-derived isogenic genotypes of 184-hTERT mammary epithelial cell lines.',FUN),
 tissue=F('breast epithelium (immortalized; TP53, BRCA1, BRCA2 edited)','We generated TP53 (ref. ), TP53 and BRCA1, and TP53 and BRCA2 loss-of-function genotype lineages from diploid non-transformed 184-hTERT mammary epithelial cells using CRISPR–Cas9 editing',FUN),
 technology=F('DLP+','184-hTERT single-cell genomes sequenced with DLP+.',FUN),
 cn_resolution=F('500 kb bins','The genome was segregated into 500-kb bins, and GC-corrected read counts were calculated for each bin.',FUN),
 n_timepoints=F(NR,'',FUN),
 timepoint_labels=F(NR,'',FUN),
 interval_days=F(NR,'',FUN),
 interval_passages=F(NR,'',FUN),
 interval_divisions_est=F('not_applicable','',FUN),
 doubling_time_hours=F(NR,'',FUN),
 cells_per_timepoint_qc=F('per line: SA1054 382; SA1055 391; SA1056 496; SA1188 472 (+1395 extra); SA1292 377 (basis: per lineage, not per time point)','Supplementary Table 3 | rows SA1054, SA1055, SA1056, SA1188, SA1188-extra, SA1292 | column n_high_quality_cells | 382; 391; 496; 472; 1395; 377','https://static-content.springer.com/esm/art%3A10.1038%2Fs41586-022-05249-0/MediaObjects/41586_2022_5249_MOESM7_ESM.txt'),
 treatment=F('untreated','Genotype lineage diagram showing wild-type→TP53→BRCA1/BRCA2 alleles. The horizontal axis shows the relative passage number',FUN),
 ploidy_or_wgd=F('most BRCA1-/- cells genome doubled','In BRCA1−/− cell lines, most cells had also undergone whole-genome duplication',FUN),
 lineage_structure=F('branching','Genotype lineage diagram showing wild-type→TP53→BRCA1/BRCA2 alleles. The horizontal axis shows the relative passage number; the number of cell genomes per lineage is shown in parentheses.',FUN),
 access=F('open','Processed data including somatic mutation data for bulk WGS, total (and allele-specific) copy number profiles for DLP+ data and filtered count matrices for scRNA-seq data are available for download at https://zenodo.org/record/6998936.',FUN),
 accession=F('Zenodo:6998936; EGA:EGAS00001006343','Raw single-cell sequencing data generated for this study are available from https://ega-archive.org/studies/EGAS00001006343',FUN),
 licence=F('cc-by-4.0','license: cc-by-4.0','https://zenodo.org/records/6998936'),
 has_processed_cn_matrix=F('yes','total (and allele-specific) copy number profiles for DLP+ data ... are available for download at https://zenodo.org/record/6998936.',FUN),
 seen_by_karst=F('unknown','## 1. Salehi (SA039, SA1035, SA532, SA535, SA609, SA906)',INV)))

rows.append(dict(
 row_id='cell_lines-004', data_set_name='A375 Mps1i-pulsed vs untreated competition in vemurafenib', unit_id='A375',
 doi_primary='10.1016/j.devcel.2021.07.009', doi_other='', papers='Lukow 2021 Dev Cell', found_via='seed S15', tier='1',
 notes='Run-to-day mapping in SRA not labelled (run names like "A375 MPS1i A-H"); per-time-point cell numbers only in Fig. 3B heatmap. Very small cell numbers.',
 system=F('cell_line','isolated single A375 cells from either Mps1i-treated (BFP-expressing) or untreated (RFP-expressing) cells competed in vemurafenib for 0, 6, or 21 days.',LUK),
 tissue=F('melanoma','isolated single A375 cells from either Mps1i-treated (BFP-expressing) or untreated (RFP-expressing) cells',LUK),
 technology=F('scWGS_other','Raw short read sequencing data generated for this study have been deposited in the NCBI Short Read Archive and are available under BioProject accession number PRJNA725851.',LUK),
 cn_resolution=F(NR,'',LUK),
 n_timepoints=F('3','competed in vemurafenib for 0, 6, or 21 days.',LUK),
 timepoint_labels=F('day 0; day 6; day 21','competed in vemurafenib for 0, 6, or 21 days.',LUK),
 interval_days=F('6; 15','derived: 6-0; 21-6; inputs: competed in vemurafenib for 0, 6, or 21 days.',LUK),
 interval_passages=F(NR,'',LUK),
 interval_divisions_est=F('12; 30','derived: interval_days*24/12; inputs: competed in vemurafenib for 0, 6, or 21 days. | for the duration of approximately two cell doubling times (24 hours for A375 and RPE1',LUK),
 doubling_time_hours=F('12','derived: 24 h / 2 doublings; inputs: pulse-treated with 2μM AZ-3146 for the duration of approximately two cell doubling times (24 hours for A375 and RPE1',LUK),
 cells_per_timepoint_qc=F(NR,'',LUK),
 treatment=F('treated','pulse-treated with 2μM AZ-3146 for the duration of approximately two cell doubling times',LUK),
 ploidy_or_wgd=F(NR,'',LUK),
 lineage_structure=F('branching','isolated single A375 cells from either Mps1i-treated (BFP-expressing) or untreated (RFP-expressing) cells competed in vemurafenib',LUK),
 access=F('open','have been deposited in the NCBI Short Read Archive and are available under BioProject accession number PRJNA725851.',LUK),
 accession=F('SRA:PRJNA725851','available under BioProject accession number PRJNA725851.',LUK),
 licence=F(NR,'',LUK),
 has_processed_cn_matrix=F('no','Raw short read sequencing data generated for this study have been deposited in the NCBI Short Read Archive',LUK),
 seen_by_karst=F('unknown','## 5. Melanoma (5 data sets; 3 with 3–5 time points)',INV)))

rows.append(dict(
 row_id='cell_lines-005', data_set_name='RPE1 Mps1i-pulsed vs untreated competition in paclitaxel', unit_id='RPE1 (hTERT RPE-1)',
 doi_primary='10.1016/j.devcel.2021.07.009', doi_other='', papers='Lukow 2021 Dev Cell', found_via='seed S15', tier='1',
 notes='As cell_lines-004: run-to-day mapping unlabelled; small cell numbers.',
 system=F('cell_line','competed in 3nM paclitaxel for 0, 6, and 24 days.',LUK),
 tissue=F('retinal pigment epithelium (hTERT-immortalized)','(24 hours for A375 and RPE1',LUK),
 technology=F('scWGS_other','deposited in the NCBI Short Read Archive and are available under BioProject accession number PRJNA725851.',LUK),
 cn_resolution=F(NR,'',LUK),
 n_timepoints=F('3','competed in 3nM paclitaxel for 0, 6, and 24 days.',LUK),
 timepoint_labels=F('day 0; day 6; day 24','competed in 3nM paclitaxel for 0, 6, and 24 days.',LUK),
 interval_days=F('6; 18','derived: 6-0; 24-6; inputs: competed in 3nM paclitaxel for 0, 6, and 24 days.',LUK),
 interval_passages=F(NR,'',LUK),
 interval_divisions_est=F('12; 36','derived: interval_days*24/12; inputs: competed in 3nM paclitaxel for 0, 6, and 24 days. | approximately two cell doubling times (24 hours for A375 and RPE1',LUK),
 doubling_time_hours=F('12','derived: 24 h / 2 doublings; inputs: pulse-treated with 2μM AZ-3146 for the duration of approximately two cell doubling times (24 hours for A375 and RPE1',LUK),
 cells_per_timepoint_qc=F(NR,'',LUK),
 treatment=F('treated','competed in 3nM paclitaxel for 0, 6, and 24 days.',LUK),
 ploidy_or_wgd=F(NR,'',LUK),
 lineage_structure=F('branching','competed in 3nM paclitaxel for 0, 6, and 24 days.',LUK),
 access=F('open','available under BioProject accession number PRJNA725851.',LUK),
 accession=F('SRA:PRJNA725851','available under BioProject accession number PRJNA725851.',LUK),
 licence=F(NR,'',LUK),
 has_processed_cn_matrix=F('no','Raw short read sequencing data generated for this study have been deposited in the NCBI Short Read Archive',LUK),
 seen_by_karst=NOTL and F(*NOTL)))

rows.append(dict(
 row_id='cell_lines-006', data_set_name='dATAC SW620 5-FU evolution (replicate arms A and B)', unit_id='SW620',
 doi_primary='10.1101/2025.04.15.648959', doi_other='', papers='Mossner 2025 bioRxiv (dATAC)', found_via='EPMC-T1 rank 8', tier='1',
 notes='Interval days conflict between Results (cycles of 4 d + 4-5 d holiday) and Methods (5 d treatment); per-time-point QC counts only in Fig. 4c; QC total 513/1920 cells. ATAC-only cells exist too (tier 2). Data availability statement not readable (bioRxiv 403).',
 system=F('cell_line','In a CRC cell line treated with chemotherapy, dATAC revealed convergent and parallel epigenome evolution',DAT),
 tissue=F('colorectal cancer','SW620 colorectal cancer cells',DAT),
 technology=F('scWGS_other','high-throughput, high-quality, concurrent whole genome sequencing and chromatin accessibility profiling of individual somatic cells',DAT),
 cn_resolution=F('500 kb bins','copy number calling was performed using the HMMcopy tool with reads segmented into non-overlapping 500kb genomic regions.',DAT),
 n_timepoints=F('4 per arm','cells were harvested before treatment (T0), after one (T1) and four (T4) cycles of 5-FU treatment as well as after acquiring drug tolerance (T11/T12)',DAT),
 timepoint_labels=F('T0; T1; T4; T11 (arm A) or T12 (arm B)','cells were harvested before treatment (T0), after one (T1) and four (T4) cycles of 5-FU treatment as well as after acquiring drug tolerance (T11/T12)',DAT),
 interval_days=F(NR,'',DAT),
 interval_passages=F(NR,'',DAT),
 interval_divisions_est=F('not_applicable','',DAT),
 doubling_time_hours=F(NR,'',DAT),
 cells_per_timepoint_qc=F('513 total (basis total; per time point in Fig. 4c only)','copy number calls for 513/1920 cells',DAT),
 treatment=F('treated','each cycle consisting of 4 days of 5-FU exposure followed by 4-5 days of treatment holiday',DAT),
 ploidy_or_wgd=F('SW620 male with somatic duplication of chromosome X','SW620 cells are male with a somatic duplication of chromosome X',DAT),
 lineage_structure=F('branching','Cultures were maintained in replicates',DAT),
 access=F('open','SW620 5-FU treated T11 replicate A',DATE),
 accession=F('ENA:PRJEB115769','SW620 untreated T0 baseline replicate A',DATE),
 licence=F(NR,'',DATE),
 has_processed_cn_matrix=F('unknown','',DATE),
 seen_by_karst=F(*NOTL)))

for uid, n, labels, cells, rid in [
  ('PC3','4 dated states (control; DPT1; DPT10; progeny-1)','ctrl; DPT1 (cisplatin or docetaxel); DPT10 (cisplatin or docetaxel); progeny-1 (about 2 months)','ctrl 34; cisDPT1 8; docDPT1 37; cisDPT10 39; docDPT10 16; progeny_1 15 (basis before_qc, GEO sample counts)','cell_lines-007'),
  ('MDA-MB-231','3 (control; DPT1; DPT10)','ctrl; DPT1 (cisplatin or docetaxel); DPT10 (cisplatin or docetaxel)','8 per condition (basis before_qc, GEO sample titles)','cell_lines-008')]:
    rows.append(dict(
     row_id=rid, data_set_name=f'{uid} polyploid cancer cells after docetaxel or cisplatin', unit_id=uid,
     doi_primary='10.1038/s41388-024-03212-z', doi_other='10.1101/2024.08.19.608632; 10.21203/rs.3.rs-4921634/v1',
     papers='Schmidt 2024 Oncogene; bioRxiv and Research Square preprints', found_via='PM-T1 rank 78 (PMID 39229204); GEO-T1 GSE270567', tier='1',
     notes='Calendar date of the DMSO control relative to treated harvests not stated; cell numbers small and before QC; output is segmented ratios, not integer copy number; genome build conflict hg19 (GEO) vs hg38 (supplementary methods).',
     system=F('cell_line','Treatment of PC3 and MDA-MB-231 cell lines with sublethal doses of docetaxel or cisplatin in vitro resulted in induction of polyploid cancer cells.',SCHG),
     tissue=F('prostate cancer' if uid=='PC3' else 'breast cancer (TNBC)','Treatment of PC3 and MDA-MB-231 cell lines with sublethal doses of docetaxel or cisplatin',SCHG),
     technology=F('scWGS_other','Single cell copy number profiling was conducted to understand resistance of polyploid cancer cells to chemotherapy.',SCHG),
     cn_resolution=F(NR,'',SCH),
     n_timepoints=F(n,'Cells were then allowed to recover in normal medium for 1 or 10 days.',SCH),
     timepoint_labels=F(labels,'only 2 polyploid docetaxel-treated PC3 cells gave rise to progeny after 2 months (progeny-1) and 2.5 months (progeny-2).' if uid=='PC3' else 'Cells were then allowed to recover in normal medium for 1 or 10 days.',SCH),
     interval_days=F('9 (DPT1 to DPT10); control interval not reported','derived: 10-1; inputs: Cells were then allowed to recover in normal medium for 1 or 10 days.',SCH),
     interval_passages=F(NR,'',SCH),
     interval_divisions_est=F('not_applicable','',SCH),
     doubling_time_hours=F(NR,'',SCH),
     cells_per_timepoint_qc=F(cells,'derived: count of GEO sample records (one per cell) per condition; inputs: GEO series GSE270567, 211 samples, sample titles by condition',SCHG),
     treatment=F('treated','docetaxel (PC3: 5 nM, MDA-MB-221: 10 nM) or cisplatin (10 µM) for 72 hours. Cells were then allowed to recover in normal medium for 1 or 10 days.',SCH),
     ploidy_or_wgd=F('treated cells polyploid (WGD)','suggests that cells are undergoing complete WGD rather than displaying specific copy number alterations',SCH),
     lineage_structure=F('branching','docetaxel (PC3: 5 nM, MDA-MB-221: 10 nM) or cisplatin (10 µM) for 72 hours.',SCH),
     access=F('open','Cell line scDNA-seq (GSE270567) and scRNA-seq (GSE270568) are available through GEO.',SCH),
     accession=F('GEO:GSE270567; SRA:PRJNA1127499','Cell line scDNA-seq (GSE270567) and scRNA-seq (GSE270568) are available through GEO.',SCH),
     licence=F(NR,'',SCHG),
     has_processed_cn_matrix=F('yes','GSE270567_pc3_mda_processed_cnv_dna.csv.gz',SCHG),
     seen_by_karst=F(*NOTL)))

rows.append(dict(
 row_id='cell_lines-009', data_set_name='KaryoTap in vitro evolution screens (reversine), day 2 and day 28', unit_id='pooled immortalized human mammary, pancreas and melanocyte lines (names not verified)',
 doi_primary='10.1101/2023.09.08.555746', doi_other='', papers='Mays 2023-2025 bioRxiv (KaryoTap, Davoli lab)', found_via='EPMC-T1 rank 26; shared_papers (organoids)', tier='1',
 notes='Tier 1 by main-session ruling 1 (panel covers all autosome arms except acrocentric short arms 13p,14p,15p,21p,22p). v3 full text (with screens) not readable (bioRxiv 403): cell lines and cells per day unverified. Lines pooled in one Tapestri run per day.',
 system=F('cell_line','we performed in vitro evolution screens on immortalized human cells from mammary gland, pancreas and melanocytes.',KTA),
 tissue=F('mammary gland, pancreas, melanocytes (immortalized)','in vitro evolution screens on immortalized human cells from mammary gland, pancreas and melanocytes.',KTA),
 technology=F('targeted_scDNA_panel','330 PCR probes that target and amplify specific loci across all 22 autosomes and the X chromosome',KT),
 cn_resolution=F('chromosome arm','combining custom targeted panels for the Tapestri platform with a Bayesian gaussian mixture model to detect chromosome- and chromosome arm-scale aneuploidy',KTA),
 n_timepoints=F('2','Aneuploidy induction experiment day 2',KTB),
 timepoint_labels=F('Day 2; Day 28','Aneuploidy induction experiment day 28',KTB),
 interval_days=F('26','derived: 28-2; inputs: Aneuploidy induction experiment day 2 | Aneuploidy induction experiment day 28',KTB),
 interval_passages=F(NR,'',KTB),
 interval_divisions_est=F('not_applicable','',KTB),
 doubling_time_hours=F(NR,'',KT),
 cells_per_timepoint_qc=F(NR,'',KTA),
 treatment=F('treated','By comparing aneuploidy frequencies immediately after reversine-induced missegregation versus after extended proliferation',KTA),
 ploidy_or_wgd=F(NR,'',KTA),
 lineage_structure=F('serial','Aneuploidy induction experiment day 2',KTB),
 access=F('open','Sequencing data for Tapestri experiments are available in the SRA repository under NCBI BioProject accession PRJNA950110',KT),
 accession=F('SRA:PRJNA950110','available in the SRA repository under NCBI BioProject accession PRJNA950110',KT),
 licence=F(NR,'',KTB),
 has_processed_cn_matrix=F('unknown','',KTB),
 seen_by_karst=F(*NOTL)))

# ---------- tier 3 ----------
rows.append(dict(
 row_id='cell_lines-010', data_set_name='SW480 single-cell-derived lines, early and late', unit_id='SW480 (parental and 11 single-cell-derived daughter lines)',
 doi_primary='10.1093/carcin/bgy068', doi_other='', papers='Wangsa 2018 Carcinogenesis', found_via='seed S17', tier='3',
 notes='Per-nucleus counts not deposited (GSE102647 is bulk expression); published tables give major clone patterns above 4-5% thresholds only. Borderline E4; main session to rule. HT-29 has one sampling only (E1).',
 system=F('cell_line','To follow the clonal evolution of the SW480 single cell-derived lines, we harvested cells … from two specific points',WAN),
 tissue=F('colorectal cancer','The evolution of single cell-derived colorectal cancer cell lines',WAN),
 technology=F('interphase_FISH','image relocation for 300 individual cells',WAN),
 cn_resolution=F('locus probes (12)','image relocation for 300 individual cells',WAN),
 n_timepoints=F('3 (parental; ~15 PD; ~22 PD)','after ~15 population doublings (1.4 × 10 4 cells), and 22 population doublings (2.5 × 10 6 cells)',WAN),
 timepoint_labels=F('parental; early (~15 PD); late (~22 PD)','after ~15 population doublings (1.4 × 10 4 cells), and 22 population doublings (2.5 × 10 6 cells)',WAN),
 interval_days=F(NR,'',WAN),
 interval_passages=F(NR,'',WAN),
 interval_divisions_est=F('not_applicable','',WAN),
 doubling_time_hours=F(NR,'',WAN),
 cells_per_timepoint_qc=F('about 300 per sample (basis per_time_point, approximate)','image relocation for 300 individual cells',WAN),
 treatment=F('untreated','after ~15 population doublings (1.4 × 10 4 cells), and 22 population doublings',WAN),
 ploidy_or_wgd=F(NR,'',WAN),
 lineage_structure=F('branching','To follow the clonal evolution of the SW480 single cell-derived lines',WAN),
 access=F('open','Parental threshold >4%; Single cell clones cell line threshold >5%',WAN),
 accession=F(NR,'',WAN),
 licence=F(NR,'',WAN),
 has_processed_cn_matrix=F('no','',WAN),
 seen_by_karst=F(*NOTL)))

# ---------- tier 2 ----------
rows.append(dict(
 row_id='cell_lines-011', data_set_name='MCF7 oestrogen-deprivation time course and LTED', unit_id='MCF7 (and MCF7-LTED)',
 doi_primary='10.1038/s41467-019-11721-9', doi_other='', papers='Hong 2019 Nat Commun', found_via='GEO-T1 GSE122743', tier='2',
 notes='Days 2-7 are FACS-sorted CD44high/low subpopulations; LTED is a separate one-year line, not descended from the day-0 sample.',
 system=F('cell_line','Long-term oestrogen-deprived (LTED) cells originate from ESR1 wild-type MCF7',HON),
 tissue=F('ER-positive breast cancer','ERα positive breast cancer cells',HONG),
 technology=F('scRNA_inferred','CNAs were estimated directly from the scRNA-seq data, using an approach similar to the one used by Patel et al.',HON),
 cn_resolution=F(NR,'A genome-wide scan was then conducted using a sliding window of 100 genes, with a step of 10',HON),
 n_timepoints=F('5','scRNA-seq profiles at 4 and 7 days of E2 deprivation',HON),
 timepoint_labels=F('day 0; day 2; day 4; day 7; LTED (about 1 year)','scRNA-seq profiles at 4 and 7 days of E2 deprivation',HON),
 interval_days=F('2; 2; 3; 358','derived: 2-0; 4-2; 7-4; 365-7; inputs: scRNA-seq profiles at 4 and 7 days of E2 deprivation | derived from MCF7 or T47D after 1 year oestrogen deprivation',HON),
 interval_passages=F(NR,'',HON),
 interval_divisions_est=F('not_applicable','',HON),
 doubling_time_hours=F(NR,'',HON),
 cells_per_timepoint_qc=F('day 0: 1215 + 4981 + 4998; day 2: 4999 + 4977; day 4: 1649 + 2013; day 7: 2129 + 2697; LTED: 1944 (basis per_time_point, sum of sorted fractions)','MCF7 CD44H -E2 2days 18,261 4,999 B',HONS),
 treatment=F('treated','treatment: E2 starvation for 7 days',HONG),
 ploidy_or_wgd=F(NR,'',HON),
 lineage_structure=F('branching','Long-term oestrogen-deprived (LTED) cells originate from ESR1 wild-type MCF7',HON),
 access=F('open','GSE122743',HONG),
 accession=F('GEO:GSE122743; SRA:PRJNA506208','GSE122743',HONG),
 licence=F(NR,'',HONG),
 has_processed_cn_matrix=F('no','GSE122743_expression_matrix.rawCounts',HONG),
 seen_by_karst=F(*NOTL)))

rows.append(dict(
 row_id='cell_lines-012', data_set_name='T47D oestrogen-deprivation day 0, day 2 and LTED', unit_id='T47D (and T47D-LTED)',
 doi_primary='10.1038/s41467-019-11721-9', doi_other='', papers='Hong 2019 Nat Commun', found_via='GEO-T1 GSE122743', tier='2',
 notes='LTED provided by another lab; not descended from the day-0 sample.',
 system=F('cell_line','T47D and LTED were kindly provided by Matthew Ellis',HON),
 tissue=F('ER-positive breast cancer','ERα positive breast cancer cells',HONG),
 technology=F('scRNA_inferred','CNAs were estimated directly from the scRNA-seq data, using an approach similar to the one used by Patel et al.',HON),
 cn_resolution=F(NR,'A genome-wide scan was then conducted using a sliding window of 100 genes, with a step of 10',HON),
 n_timepoints=F('3','T47D CD44H -E2 2days 4,120 4,020 D',HONS),
 timepoint_labels=F('day 0; day 2; LTED (about 1 year)','T47D CD44H -E2 2days 4,120 4,020 D',HONS),
 interval_days=F('2; 363','derived: 2-0; 365-2; inputs: T47D CD44H -E2 2days | derived from MCF7 or T47D after 1 year oestrogen deprivation',HON),
 interval_passages=F(NR,'',HON),
 interval_divisions_est=F('not_applicable','',HON),
 doubling_time_hours=F(NR,'',HON),
 cells_per_timepoint_qc=F('day 0: 4233 + 3280; day 2: 4020; LTED: 4272 (basis per_time_point)','T47D CD44H -E2 2days 4,120 4,020 D',HONS),
 treatment=F('treated','treatment: E2 starvation for 7 days',HONG),
 ploidy_or_wgd=F(NR,'',HON),
 lineage_structure=F('branching','T47D and LTED were kindly provided by Matthew Ellis',HON),
 access=F('open','GSE122743',HONG),
 accession=F('GEO:GSE122743; SRA:PRJNA506208','GSE122743',HONG),
 licence=F(NR,'',HONG),
 has_processed_cn_matrix=F('no','GSE122743_expression_matrix.rawCounts',HONG),
 seen_by_karst=F(*NOTL)))

rows.append(dict(
 row_id='cell_lines-013', data_set_name='HCT116 radiation-tolerant persistence time course (SMART-seq)', unit_id='HCT116 p53+/+ (4016) and p53-/- (379.2)',
 doi_primary='10.1002/advs.202204177', doi_other='', papers='Adv Sci 2023 (PMID 36658726)', found_via='GEO-T1 GSE221180', tier='2',
 notes='biased_sampling. SMART-seq cells hand-picked by morphological stage (not a random sample). 10x arm (GSE221171) adds 421 unirradiated, 2976 irradiated, 1099 repopulated cells (day of the irradiated fraction not stated). Two genotypes could be split into two units.',
 system=F('cell_line','HCT116 p53−/− (379.2) and p53+/+ (4016) were homologous recombinant cell lines as a gift from the laboratory of Dr. Bert Vogelstein',RTP),
 tissue=F('colorectal carcinoma','human colorectal cancer cells HCT116 before and exposed to irradiation',RTPG),
 technology=F('scRNA_inferred','inferCNV was firstly performed to estimate the copy number variation (CNV) of each cellular stage (Figure 7A)',RTP),
 cn_resolution=F(NR,'',RTP),
 n_timepoints=F('4','time: Day 0',RTPG),
 timepoint_labels=F('Day 0; Day 7; Day 10; Day 30','time: Day 0',RTPG),
 interval_days=F('7; 3; 20','derived: 7-0; 10-7; 30-10; inputs: GEO sample characteristics "time: Day 0/7/10/30"',RTPG),
 interval_passages=F(NR,'',RTP),
 interval_divisions_est=F('not_applicable','',RTP),
 doubling_time_hours=F(NR,'',RTP),
 cells_per_timepoint_qc=F('13; 17; 66; 19 (basis before_qc, GEO sample records, both genotypes)','A total of 115 single‐cell transcriptomes (69 from HCT116 p53+/+ and 46 from HCT116 p53−/− cells)',RTP),
 treatment=F('treated','Cancer cells enter a radiation‐tolerant persister (RTP) state by polyploidization to survive radiation.',RTP),
 ploidy_or_wgd=F('polyploidization after irradiation','Cancer cells enter a radiation‐tolerant persister (RTP) state by polyploidization to survive radiation.',RTP),
 lineage_structure=F('serial','time: Day 0',RTPG),
 access=F('open','GSE221180',RTPG),
 accession=F('GEO:GSE221181; GEO:GSE221180; GEO:GSE221171','GSE221180',RTPG),
 licence=F(NR,'',RTPG),
 has_processed_cn_matrix=F('no','GSE221180_gene_count_matrix.csv.gz',RTPG),
 seen_by_karst=F(*NOTL)))

rows.append(dict(
 row_id='cell_lines-014', data_set_name='MDA-MB-231 navitoclax time course', unit_id='MDA-MB-231',
 doi_primary='10.3390/cancers12092551', doi_other='', papers='Marczyk 2020 Cancers', found_via='PM-T1 rank 79', tier='2',
 notes='Copy number not inferred from scRNA in the paper (bulk WGS); inferable from deposited per-cell reads. Time points from separate plates collected on one day by staggered starts.',
 system=F('cell_line','Cells were sampled before treatment, at 72 h of exposure, and after 10-day drug-free recovery from treatment.',MAR),
 tissue=F('triple-negative breast cancer','MDA-MB-231 triple-negative breast cancer (TNBC) cells',MAR),
 technology=F('scRNA_inferred','Chromium Single Cell 3′ Library and Gel Bead Kit V2',MAR),
 cn_resolution=F(NR,'',MAR),
 n_timepoints=F('3','T1: before treatment (or baseline), T2: after 3 days of 10-µM navitoclax exposure (on-treatment), and T3: after 10 days of recovery in drug-free medium post-3-day treatment',MAR),
 timepoint_labels=F('T1; T2; T3','T1: before treatment (or baseline), T2: after 3 days of 10-µM navitoclax exposure (on-treatment), and T3: after 10 days of recovery',MAR),
 interval_days=F('3; 10','derived: 3; 10; inputs: T2: after 3 days of 10-µM navitoclax exposure (on-treatment), and T3: after 10 days of recovery in drug-free medium post-3-day treatment',MAR),
 interval_passages=F(NR,'',MAR),
 interval_divisions_est=F('not_applicable','',MAR),
 doubling_time_hours=F(NR,'',MAR),
 cells_per_timepoint_qc=F(NR,'',MAR),
 treatment=F('treated','T2: after 3 days of 10-µM navitoclax exposure (on-treatment)',MAR),
 ploidy_or_wgd=F(NR,'',MAR),
 lineage_structure=F('branching','all samples were collected and processed on the same day by staggering the start date of experiments',MAR),
 access=F('open','deposited in Sequence Read Archive (SRA) under the project accession number PRJNA657088',MAR),
 accession=F('SRA:PRJNA657088','deposited in Sequence Read Archive (SRA) under the project accession number PRJNA657088',MAR),
 licence=F(NR,'',MAR),
 has_processed_cn_matrix=F('no','deposited in Sequence Read Archive (SRA) under the project accession number PRJNA657088',MAR),
 seen_by_karst=F(*NOTL)))

for rid, uid, drug, q, tissue in [
  ('cell_lines-015','A375','dabrafenib','Similar dose-escalation experiments were performed for A375 cells treated with dabrafenib (Selleckchem, S2807), starting at 30 nM until resistant to 4 μM (8 drug-adapted lines plus untreated control)','melanoma'),
  ('cell_lines-016','PC9','osimertinib','for PC9 cells treated with osimertinib (Selleckchem, S7297), starting at 8 nM until resistant to 1.2 μM (8 drug-adapted lines plus untreated control)','lung adenocarcinoma (EGFR-mutant)')]:
    rows.append(dict(
     row_id=rid, data_set_name=f'{uid} {drug} dose-escalation lines (resistance continuum)', unit_id=uid,
     doi_primary='10.1038/s41586-024-07690-9', doi_other='10.1101/2022.06.21.496830', papers='França 2024 Nature', found_via='helper lead (citation of Oren 2021 / tier-2 drug time courses)', tier='2',
     notes='Stage durations in days not found; samples pooled by CellPlex hashing (GEO has 6 libraries for A375 and PC9). The Kuramochi olaparib series of the same paper (inDrop, 10 states) has no accession verified here.',
     system=F('cell_line',q,FRA),
     tissue=F(tissue,q,FRA),
     technology=F('scRNA_inferred','Large-scale chromosomal alterations from scRNA-seq datasets were inferred by the inferCNV v1.4.0 package.',FRA),
     cn_resolution=F(NR,'',FRA),
     n_timepoints=F('9','(8 drug-adapted lines plus untreated control)',FRA),
     timepoint_labels=F(NR,'',FRA),
     interval_days=F(NR,'',FRA),
     interval_passages=F(NR,'',FRA),
     interval_divisions_est=F('not_applicable','',FRA),
     doubling_time_hours=F(NR,'',FRA),
     cells_per_timepoint_qc=F(NR,'',FRA),
     treatment=F('treated',q,FRA),
     ploidy_or_wgd=F(NR,'',FRA),
     lineage_structure=F('serial',q,FRA),
     access=F('open','Cellular adaptation to cancer therapy along a resistance continuum [scRNA-seq: A375_PC9]',FRAG),
     accession=F('GEO:GSE247684','Cellular adaptation to cancer therapy along a resistance continuum [scRNA-seq: A375_PC9]',FRAG),
     licence=F(NR,'',FRAG),
     has_processed_cn_matrix=F('unknown','',FRAG),
     seen_by_karst=F('unknown','## 5. Melanoma (5 data sets; 3 with 3–5 time points)',INV) if uid=='A375' else F(*NOTL)))

rows.append(dict(
 row_id='cell_lines-017', data_set_name='PC9 Watermelon osimertinib persister time course', unit_id='PC9 (Watermelon-PC9)',
 doi_primary='10.1038/s41586-021-03796-6', doi_other='', papers='Oren 2021 Nature', found_via='helper lead (tier-2 drug time courses)', tier='2',
 notes='Copy number not inferred in the paper; inferable from per-cell reads. Cell numbers are cells with a lineage barcode (subsampled at day 14), used in a statistical test.',
 system=F('cell_line','We treated Watermelon-PC9 cells with osimertinib for 14 days',ORE),
 tissue=F('lung adenocarcinoma (EGFR-mutant)','We treated Watermelon-PC9 cells with osimertinib for 14 days',ORE),
 technology=F('scRNA_inferred','Cycling cancer persisters arise from lineages with distinct transcriptional and metabolic programs',OREG),
 cn_resolution=F(NR,'',ORE),
 n_timepoints=F('4','Cells were harvested at day 0 (untreated), 3, 7 and 14 of drug treatment.',ORE),
 timepoint_labels=F('day 0; day 3; day 7; day 14','Cells were harvested at day 0 (untreated), 3, 7 and 14 of drug treatment.',ORE),
 interval_days=F('3; 4; 7','derived: 3-0; 7-3; 14-7; inputs: Cells were harvested at day 0 (untreated), 3, 7 and 14 of drug treatment.',ORE),
 interval_passages=F(NR,'',ORE),
 interval_divisions_est=F('not_applicable','',ORE),
 doubling_time_hours=F(NR,'',ORE),
 cells_per_timepoint_qc=F('5087; 11348; 4656; 11545 (basis per_time_point, barcoded cells; day 14 subsampled)','n = 5,087, day 0, n = 11,348, day 3, n = 4,656, day 7, n = 11,545, day 14 subsampled',ORE),
 treatment=F('treated','We treated Watermelon-PC9 cells with osimertinib for 14 days',ORE),
 ploidy_or_wgd=F(NR,'',ORE),
 lineage_structure=F('serial','Cells were harvested at day 0 (untreated), 3, 7 and 14 of drug treatment.',ORE),
 access=F('open','RNA-seq data have been deposited in the NCBI Genome Expression Omnibus (GEO) under the accession code',ORE),
 accession=F('GEO:GSE150949','Cycling cancer persisters arise from lineages with distinct transcriptional and metabolic programs',OREG),
 licence=F(NR,'',OREG),
 has_processed_cn_matrix=F('no','',OREG),
 seen_by_karst=F(*NOTL)))


AIS='https://www.ncbi.nlm.nih.gov/pmc/articles/PMC7955121/'
AISG='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE149383'
rows.append(dict(
 row_id='cell_lines-018', data_set_name='PC9 erlotinib time course (Drop-seq)', unit_id='PC9',
 doi_primary='10.1038/s41467-021-21884-z', doi_other='', papers='Aissa 2021 Nat Commun', found_via='helper lead; tier-2 drug time courses', tier='2',
 notes='Copy number not inferred in the paper; inferable from per-cell reads. Same SuperSeries also has PC9 10x day 3 arms and M14 melanoma day 0/day 3 vemurafenib (not extracted). Cells per day not extracted.',
 system=F('cell_line','Drop-seq was done on cells at Day 0 (D0), Day 1 (D1), Day 2 (D2), Day 4 (D4), Day 9 (D9), and Day 11 (D11) of the treatments.',AIS),
 tissue=F('lung adenocarcinoma (EGFR-mutant)','Day 1 PC9 erlotinib',AISG),
 technology=F('scRNA_inferred','Drop-seq was done on cells at Day 0 (D0), Day 1 (D1), Day 2 (D2), Day 4 (D4), Day 9 (D9), and Day 11 (D11) of the treatments.',AIS),
 cn_resolution=F(NR,'',AIS),
 n_timepoints=F('6','Drop-seq was done on cells at Day 0 (D0), Day 1 (D1), Day 2 (D2), Day 4 (D4), Day 9 (D9), and Day 11 (D11) of the treatments.',AIS),
 timepoint_labels=F('D0; D1; D2; D4; D9; D11','Drop-seq was done on cells at Day 0 (D0), Day 1 (D1), Day 2 (D2), Day 4 (D4), Day 9 (D9), and Day 11 (D11) of the treatments.',AIS),
 interval_days=F('1; 1; 2; 5; 2','derived: differences of consecutive days; inputs: Drop-seq was done on cells at Day 0 (D0), Day 1 (D1), Day 2 (D2), Day 4 (D4), Day 9 (D9), and Day 11 (D11) of the treatments.',AIS),
 interval_passages=F(NR,'',AIS),
 interval_divisions_est=F('not_applicable','',AIS),
 doubling_time_hours=F(NR,'',AIS),
 cells_per_timepoint_qc=F(NR,'',AIS),
 treatment=F('treated','Day 9 PC9 erlotinib',AISG),
 ploidy_or_wgd=F(NR,'',AIS),
 lineage_structure=F('serial','Drop-seq was done on cells at Day 0 (D0), Day 1 (D1), Day 2 (D2), Day 4 (D4), Day 9 (D9), and Day 11 (D11) of the treatments.',AIS),
 access=F('open','Both the raw and processed scRNA-seq data has been deposited to the database Gene Expression Omnibus (GEO) (https://www.ncbi.nlm.nih.gov/geo) in SuperSeries under the accession number GSE149383.',AIS),
 accession=F('GEO:GSE149383','in SuperSeries under the accession number GSE149383.',AIS),
 licence=F(NR,'',AISG),
 has_processed_cn_matrix=F('no','Both the raw and processed scRNA-seq data has been deposited',AIS),
 seen_by_karst=F(*NOTL)))
SWG='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE188329'
SWP='https://doi.org/10.1038/s41419-026-08418-5'
rows.append(dict(
 row_id='cell_lines-019', data_set_name='SW620 and SW620-TET2CD clone culture, day 6 to day 15 (scRNA)', unit_id='SW620 (with SW620-TET2CD branch)',
 doi_primary='10.1038/s41419-026-08418-5', doi_other='', papers='Li 2026 Cell Death Dis', found_via='helper lead; GEO GSE188329', tier='2',
 notes='Paper text not read (metadata row from GEO). Day-15 samples split into colony inside/outside. Copy number not inferred in GEO summary; inferable from reads. Cells per day not extracted.',
 system=F('cell_line','we used the SW620/SW620-TET2CD clone from Day6/Day9/Day12/Day15 to start our single cell sequencing',SWG),
 tissue=F('colorectal cancer','Single cell analysis of SW620/SW620-TET2CD with long time clone culturing',SWG),
 technology=F('scRNA_inferred','analysis the diffference of single cell gene expression from different samples.',SWG),
 cn_resolution=F(NR,'',SWG),
 n_timepoints=F('4','we used the SW620/SW620-TET2CD clone from Day6/Day9/Day12/Day15',SWG),
 timepoint_labels=F('Day6; Day9; Day12; Day15','we used the SW620/SW620-TET2CD clone from Day6/Day9/Day12/Day15',SWG),
 interval_days=F('3; 3; 3','derived: differences of consecutive days; inputs: clone from Day6/Day9/Day12/Day15',SWG),
 interval_passages=F(NR,'',SWG),
 interval_divisions_est=F('not_applicable','',SWG),
 doubling_time_hours=F(NR,'',SWG),
 cells_per_timepoint_qc=F(NR,'',SWG),
 treatment=F('untreated','Single cell analysis of SW620/SW620-TET2CD with long time clone culturing',SWG),
 ploidy_or_wgd=F(NR,'',SWG),
 lineage_structure=F('branching','SW620/SW620-TET2CD clone from Day6/Day9/Day12/Day15',SWG),
 access=F('open','Single cell analysis of SW620/SW620-TET2CD with long time clone culturing',SWG),
 accession=F('GEO:GSE188329','Single cell analysis of SW620/SW620-TET2CD with long time clone culturing',SWG),
 licence=F(NR,'',SWG),
 has_processed_cn_matrix=F('no','',SWG),
 seen_by_karst=F(*NOTL)))
rows[:] = [r for r in rows if r['row_id'] not in ('cell_lines-003','cell_lines-010')]  # main-session rulings 2 and 3

with open(sys.argv[1], 'w', newline='') as fh:
    w = csv.writer(fh, delimiter='\t', lineterminator='\n', quoting=csv.QUOTE_MINIMAL)
    w.writerow(HDR)
    for r in rows:
        out = []
        for h in HDR:
            if h == 'stream': out.append('cell_lines'); continue
            if h in ('use_tier','b3_status'): out.append(''); continue
            base = h[:-6] if h.endswith('_quote') else h[:-5] if h.endswith('_link') else h
            if base in r and isinstance(r[base], tuple):
                v,q,l = r[base]
                out.append(v if base==h else q if h.endswith('_quote') else l)
            else:
                out.append(r.get(h,''))
        w.writerow(out)
print(len(rows))
