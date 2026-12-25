"""B3 decisions: drops, merges, field corrections, flags. Every entry was checked by B3 against the source
named in its link (see log/B3.md for the check outputs). No result on how karyotypes evolved is written here."""

PMC = 'https://pmc.ncbi.nlm.nih.gov/articles/'
GEO = 'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc='
EGA = 'https://metadata.ega-archive.org/'
INV = 'dev/realdata_provenance_20261205/INVENTORY.md'

# ---------------------------------------------------------------- rows dropped (brief: tier, time-point count or access not verifiable)
DROP = {
 'patients-003': ('tier and access not verifiable', 'Abstract verifies two biopsies (before, 7 days after radiotherapy) and scDNA-seq in 8 patients. The scDNA platform and any accession could not be found: no PMC copy, cell.com returns HTTP 403, no accession in GEO/BioProject/dbGaP searches by B2. Re-admit when the full text gives platform and data availability.'),
 'patients-013': ('time-point count not verifiable', 'The abstract names single-cell WGS of recurrent hepatic lesions of one patient; it does not say that single cells come from two dates. Mendeley Data record 10.17632/pbbx6gckck.1 is open (verified). Full text and preprint not reachable (publisher 403, repository copy HTTP 502). Re-admit when the full text confirms single cells at two dates.'),
 'patients-014': ('access not verifiable', 'Abstract verifies diagnosis, post-induction and first-relapse samples of one patient. No data-availability statement reachable (PMC10043564 serves no body text by API; publisher page not open). Re-admit when an accession is found.'),
 'patients-015': ('tier and access not verifiable', 'Abstract only. scDNA platform (genome-wide or targeted panel, ruling Q1) and data access unknown; no PMC copy. Re-admit when the full text gives both.'),
 'patients-016': ('time-point count not verifiable', 'EGA records only (6 studies, not yet released). Each data set holds one sample of one patient; the study text says "at diagnosis and relapse" but does not say that one patient was sampled at both. Two data-set titles share a patient label (GBM01-HD), which hints at pairs but is not a statement. No paper. Re-admit when a paper or the released records state the pairs.'),
 'patients-023': ('access not verifiable', 'Tier 3 (G-banding). Abstract only; whether per-time-point karyotype data are published in the paper or a supplement could not be checked (no PMC copy). Re-admit when the full text shows them.'),
 'patients-024': ('access not verifiable', 'Tier 3 (multiplex interphase FISH). Abstract only; GEO GSE24412 holds bulk SNP arrays, not the per-cell FISH data; whether per-cell FISH counts are published could not be checked (no PMC copy). Re-admit when the full text or supplement shows them.'),
 'patients-041': ('access not verifiable', 'Tier 2. Abstract only; no PMC copy; publisher page did not answer. No accession known. Re-admit when a data-availability statement is found.'),
 'patients-049': ('time-point count not verifiable (E1 by sample labels)', 'GEO sample titles: diagnostic series GSE163655 holds pCGY2932 and pCGY3749; relapse series GSE163656 holds pCGY2937_recurrent, pCGY3402_recurrent and pCGY4021_recurrent. No patient label is shared, so no unit has two time points in the deposited scATAC data.'),
}

# ---------------------------------------------------------------- merges (same samples under two accessions)
MERGE = [
 ('patients-002', 'patients-020', 'sample ids P1217, P1388, P1389, P1438, P1460, P1479, P1498, P1555, P1643, P1698',
  'The 10 samples of EGA EGAS00001005382 (subject ids) are 10 of the scCNV samples of GEO GSE226327 (sample titles Patient_<id>_Pre) and of Supplementary Table 1 of Lee 2023 (same laboratory, 10x scCNV of CD138+ myeloma cells). One data set under two accessions: EGA raw reads of an earlier subset (Nikolic 2021), GEO processed files of the full set (Lee 2023). patients-002 keeps the row; EGAS00001005382 and 10.1126/sciadv.abg6045 are added to it.'),
]

# ---------------------------------------------------------------- flags added to notes
RESULTS_READ = {  # rows listed in log/VIOLATIONS.md, plus rows where B3 itself met a result sentence (see log/B3.md)
 'pdx-005': 'B2 pdx', 'pdx-006': 'B2 pdx', 'pdx-007': 'B2 pdx', 'pdx-026': 'B2 pdx',
 **{f'pdx-{i:03d}': 'B2 pdx (T-ALL)' for i in range(11, 26)},
 'organoids-004': 'B3 (abstract sentence met in a keyword search of the publisher page)',
 'organoids-008': 'B2 organoids (a quote held a cell-state statement; replaced by B3)',
 'cell_lines-007': 'B2 cell_lines (a quote held a ploidy outcome; removed by B3)',
 'cell_lines-008': 'B2 cell_lines (a quote held a ploidy outcome; removed by B3)',
 'cell_lines-013': 'B2 cell_lines (a quote held a ploidy outcome; removed by B3)',
}
FLAGS = {
 'patients-001': ['biased_sampling', 'small'],
 'patients-005': ['small'],
 'patients-006': ['small'],
 'patients-012': ['biased_sampling'],
 'patients-051': ['biased_sampling'],
 'patients-053': ['small'],
 'cell_lines-011': ['biased_sampling'],
 'cell_lines-012': ['biased_sampling'],
 'pdx-026': ['no_paper'],
 'organoids-004': ['small'],
}
UNFLAG = {'patients-022': ['no_paper']}   # paper found by B2 (Sarkozy 2024); the old flag text stayed in the note

NOTE = {
 'organoids-003': 'B3: neither EGA data set named by the paper (EGAD00001007785, EGAD00001006083) mentions single-cell or DLP+ data in its description; their files are bam/cram of bulk WGS cohorts. Whether the DLP+ reads are deposited is not confirmed by the repository pages.',
 'organoids-004': 'B3: body text of the paper is behind a paywall; quotes replaced by text of the open part of the publisher page (Supplementary Fig. 7 legend, data availability).',
 'cell_lines-001': 'B3: access and processed copy number follow the pdx-001 convention (most processed data): Funnell 2022 Zenodo 6998936 lists data set SA039 (878 high-quality cells; passages covered not stated). Salehi 2021 itself deposits raw reads only (EGA, controlled).',
 'cell_lines-002': 'B3: n_timepoints is per branch (a and b, 7 each). Funnell 2022 data-set table (Supplementary Table 3): SA906a 650, SA906b 984, SA906a-extra 3061, SA906b-extra 4732 high-quality cells.',
 'cell_lines-004': 'B3: seen_by_karst stays unknown by the protocol rule (melanoma tissue); the INVENTORY melanoma sets are patient data sets, this unit is a cell line with accession PRJNA725851.',
 'cell_lines-006': 'B3: ENA run records with library strategy OTHER (the genome part) per sample title: T0 192, T1 192, T4 384 (383 in replicate B), T11/T12 384, for each replicate (before QC). Methods state 5 days of 5-FU per treatment; Results state cycles of 4 days plus 4-5 days of holiday; interval_days stays not_reported.',
 'cell_lines-007': 'B3: GEO sample titles count PC3_ctrl 34, cisDPT1 8, docDPT1 37, cisDPT10 39, docDPT10 16, progeny_1 15, progeny_2 22. progeny_1 (2 months) and progeny_2 (2.5 months) descend from two different treated cells: two lineages, not two successive time points. Processed file holds segmented means, not integer copy number.',
 'cell_lines-009': 'B3: SRA experiments of PRJNA950110 named day2 and day28 (BioSamples "Day 2", "Day 28") confirm two time points; which cell lines they hold and the cells per day are not verified (the version of the preprint that describes the screens is not readable by API).',
 'cell_lines-011': 'B3: days 2-7 are FACS-sorted CD44-high and CD44-low fractions; day 0 has an unsorted and two sorted samples. LTED is a separate long-term line.',
 'cell_lines-015': 'B3: seen_by_karst stays unknown by the protocol rule (melanoma tissue); this unit is a cell line with accession GSE247684.',
 'pdx-005': 'B3: EGA sample metadata confirm DLP+ records at passages 2, 5, 6, 11, 15 (EGAS00001006343), DLP records at X3 and X4 (EGAS00001002170; 296 and 298 libraries called one_cell) and X2, X5, X6, X11 libraries in EGAS00001003190. The open processed copy number (Zenodo 6998936) belongs to Funnell 2022; which passages it holds is not visible from the file list (one archive). X3 and X4 are in the controlled EGA study only. Cells per time point after QC are not public at sample level.',
 'pdx-006': 'B3: EGA sample metadata confirm DLP+ records at passages 6, 7, 8 and 10x scRNA at 6, 7, 8, 9. Cells per time point after QC are not public at sample level.',
 'pdx-007': 'B3: Zenodo record 17635056 is open (CC-BY-NC-ND-4.0) and holds batch archives; the record text names HMMcopy reads and metrics files. Funnell 2022 EGA study has two SA919 passage-7 records.',
 'pdx-008': 'B3: seen_by_karst stays unknown by the protocol rule (melanoma tissue); the INVENTORY melanoma sets are patient data sets, this unit is a PDX with accession GSE116237.',
 'pdx-011': 'B3 (timing question): the paper states 7 days of in-vivo treatment; treated and untreated mice were harvested on the same day (Methods, In-vivo drug treatment). The EGA study text ("0, 15 and 30 days") describes an in-vivo test of one sample that the paper does not report; no EGA sample label carries a day. The two time points of this row are the diagnostic PDX (VASA-seq) and its re-engrafted passage (10x).',
 'pdx-012': 'B3 (timing question): as pdx-011.',
 'pdx-030': 'B3 (timing question): arms of one experiment. Vehicle tumours were harvested once they had doubled in size, treated tumours after response and relapse on reaching 300 mm3 (Methods, CDX drug response). The untreated tumour is a sibling, not an earlier sampling of the relapsed one, and no harvest day is stated. Kept as two time points by the arm convention of the pdx stream (branching_passages); main session to confirm.',
 'pdx-031': 'B3 (timing question): arms of one experiment. Mice were treated with vehicle or cisplatin from 150 mm3 until the tumour reached 1,000 mm3, then harvested (Methods, CDX drug response). The vehicle tumour is a sibling, not an earlier sampling of the relapsed one, and no harvest day is stated. Kept as two time points by the arm convention of the pdx stream (branching_passages); main session to confirm.',
 'pdx-032': 'B3: all time points are host mice of generation 11 (no passage between them).',
 'pdx-033': 'B3 (timing question, open): GEO labels the baseline sample "treatment: control" and gives 30 days of erlotinib for the DTP tumours; the abstract gives 5 to 6 weeks. When the baseline tumour was harvested is not in GEO or the abstract; the full text is not reachable (HTTP 403).',
 'patients-002': 'B3: Supplementary Table 1 (patient sample sheet) lists scCNV samples per patient. Seven patients have a sample before and after CAR T or T-cell engager (MM-01, -02, -03, -15, -18, -19, -20); six more have two to four serial scCNV samples around an earlier line of therapy (MM-11 four; MM-12 and MM-26 three; MM-25, MM-27, MM-28 two). GEO GSE226327 has 37 scCNV samples (28 titled Pre, 9 Post), each with a cellranger-dna cnv_data.h5 file. Cells per sample are not in a sample-level table (Supplementary Tables 5 and 6 are not cell-count tables); the mean is derived. Includes the samples of former row patients-020 (EGA EGAS00001005382, raw reads, controlled).',
 'patients-004': 'B3: processed CHISEL results are in a public GitHub repository (kidcancerlab/sc-OsteoCNAs, BSD-3-Clause; not opened); raw reads are controlled (dbGaP phs003209.v1).',
 'patients-006': 'B3: dbGaP id as the paper states it (phs001177); the dbGaP pages answer with a browser check, so the id found by B2 in a dbGaP search (phs001181) could not be compared.',
 'patients-007': 'B3: n_timepoints is the number of blood draws (17); the number of draws with sequenced single CTCs may be lower.',
 'patients-008': 'B3: n_timepoints is a lower bound per patient (24 draws over 5 patients).',
 'patients-011': 'B3: access as the paper states it ("publicly accessible"); GSA-Human pages could not be opened to see whether a request is needed.',
 'patients-012': 'B3: the EGA study lists five data sets (amplicon, exome, SNP array, low-pass WGS x2); none is a single-cell data set. Whether the single-cell reads are deposited is not confirmed by the repository pages.',
 'patients-017': 'B3: EGA data set EGAD50000001254 (low-coverage single-cell WGS, controlled) lists 2 samples (subject ids BOS-E, BOS-5).',
 'patients-018': 'B3: EGA sample records name one subject (MPNST_patient_001): one primary tumour and five recurrence regions, in both the DLP+ and the 10x study.',
 'patients-019': 'B3: EGA sample records name one case (XG111) at diagnosis (D0) and relapses 1 to 3 (Q1, Q2, Q3).',
 'patients-021': 'B3: n_timepoints is a lower bound; the share of the 115 patients with single-cell WGS at two dates is not stated.',
 'patients-022': 'B3: paper found by B2 (Sarkozy 2024). The EGA study lists 11 "DLP+ Single Cell Genomic Library" data sets, 36 10x gene-expression libraries and one BCR library.',
 'patients-027': 'B3: deposit in the Korean Nucleotide Archive verified from the paper; whether access is open or controlled is not stated.',
 'patients-033': 'B3: deposit in GSA-Human verified from the paper; whether access is open or controlled is not stated.',
 'patients-046': 'B3: deposit in the HTAN portal verified from the paper; the access level is not stated.',
 'patients-050': 'B3: seen_by_karst stays unknown by the protocol rule (ovarian tissue); the unit is a set of cell lines profiled by DLP+ (Zenodo 3445364, EGAS00001003190), not named in INVENTORY.',
 'patients-053': 'B3: SRA run titles count 69 primary and 76 relapse single-cell exomes, plus one bulk WGS each of normal, primary and relapse. That the two tumours come from one patient is not stated (one normal sample suggests it).',
 'patients-057': 'B3: primary paper identified from the GEO record (PMID 41202810, Cancer Cell 2025).',
}

# ---------------------------------------------------------------- field corrections
# (row, field): dict(value=, quote=, link=, status=, note=).  Omitted keys keep the raw entry.
C = {}
def fix(rows, field, **kw):
    for r in ([rows] if isinstance(rows, str) else rows):
        C[(r, field)] = dict(kw)

# ---- organoids
for r in ('organoids-001', 'organoids-002'):
    fix(r, 'has_processed_cn_matrix', value='no', quote='EGAD00001009741 | file list | 3 bam, 3 bai, 6 checksum files', link=EGA + 'datasets/EGAD00001009741/files', status='corrected', note='was unknown; file list of the EGA data set read (names only)')
fix('organoids-003', 'has_processed_cn_matrix', value='no', quote='EGAD00001007785 | file list | 992 bam ; EGAD00001006083 | file list | 1220 cram', link=EGA + 'datasets/EGAD00001007785/files ; ' + EGA + 'datasets/EGAD00001006083/files', status='corrected', note='was not_reported')
NAT = 'https://www.nature.com/articles/s41588-019-0399-6'
Q16T = 'Heterogeneity and aneuploidy scores in tumor PDO 16T clones at two time points (weeks 3 and 24) as determined by scKaryo-Seq.'
fix('organoids-004', 'system', quote=Q16T, link=NAT + ' [Supplementary Fig. 7 legend]', status='corrected', note='quote replaced; the raw quote is in the paywalled body text')
fix('organoids-004', 'tissue', value='colorectal cancer (tumour PDO)', quote='Ongoing chromosomal instability and karyotype evolution in human colorectal cancer organoids', link=NAT + ' [title]', status='corrected', note='"non-hypermutated" removed: its quote is in the paywalled body text')
for f in ('n_timepoints', 'timepoint_labels'):
    fix('organoids-004', f, quote=Q16T, link=NAT + ' [Supplementary Fig. 7 legend]', status='corrected', note='quote replaced by one on the open part of the page; value unchanged')
fix('organoids-004', 'interval_days', quote='derived: (24 - 3) weeks * 7 days; inputs: ' + Q16T, link=NAT + ' [Supplementary Fig. 7 legend]', status='corrected', note='input quote replaced; value unchanged')
fix('organoids-004', 'lineage_structure', quote='tumor PDO 16T clones at three time points (3, 15, 24 weeks after generation of the monoclonal line)', link=NAT + ' [Supplementary Fig. 7 legend]', status='corrected', note='quote replaced; value unchanged')
fix('organoids-004', 'has_processed_cn_matrix', value='no', quote='The accession number for the single-cell and bulk whole-genome sequencing is PRJEB27084 (ENA repository).', link=NAT + ' [Data availability]', status='corrected', note='was not_reported; reads only')
fix('organoids-005', 'has_processed_cn_matrix', value='no', quote='The accession numbers for the datasets reported in this study are available on SRA: Bio project id: PRJNA645018.', link=PMC + 'PMC9903660/', status='corrected', note='was not_reported; reads only')
fix('organoids-006', 'has_processed_cn_matrix', value='no', quote='Metadata and cellranger outputs are available at Zenodo (10.5281/zenodo.6401895).', link=PMC + 'PMC10247377/', status='corrected', note='was not_reported; expression outputs only')
fix('organoids-007', 'accession', link=GEO + 'GSE173339&targ=gsm&form=text&view=brief', status='corrected', note='link changed to the sample list, where the quoted titles are')
ZQ = 'sce_obj_P20.11_PDO_3days_260916_14h23.rds | sce_obj_P20.11_PDO_21days_260916_14h27.rds'
fix('organoids-008', 'timepoint_labels', quote=ZQ, link='https://zenodo.org/api/records/21456493 [file names]', status='corrected', note='quote replaced: the raw quote stated an outcome')
fix('organoids-008', 'interval_days', quote='derived: 21 - 3; inputs: ' + ZQ, link='https://zenodo.org/api/records/21456493 [file names]', status='corrected', note='input quote replaced by file names')
fix('organoids-008', 'access', quote='"access_right": "open"', link='https://zenodo.org/api/records/21456493', status='verified', note='record metadata read')

# ---- cell lines
FUN_DA = 'Processed data including somatic mutation data for bulk WGS, total (and allele-specific) copy number profiles for DLP+ data and filtered count matrices for scRNA-seq data are available for download at https://zenodo.org/record/6998936 .'
MOESM7 = 'https://static-content.springer.com/esm/art%3A10.1038%2Fs41586-022-05249-0/MediaObjects/41586_2022_5249_MOESM7_ESM.txt'
fix('cell_lines-001', 'cn_resolution', value='500 kb bins', quote='The genome was segregated into 500-kb bins, and GC-corrected read counts were calculated for each bin.', link=PMC + 'PMC9712114/', status='corrected', note='was not_reported; DLP+ processing as described by Funnell 2022 for the same libraries')
for r, q in (('cell_lines-001', 'Supplementary Table 3 | row SA039 | n_high_quality_cells | 878'), ('cell_lines-002', 'Supplementary Table 3 | row SA906a-extra | n_high_quality_cells | 3061')):
    fix(r, 'has_processed_cn_matrix', value='integer_cn', quote=FUN_DA + ' | ' + q, link=PMC + 'PMC9712114/ ; ' + MOESM7, status='corrected', note='was unknown; Funnell 2022 Zenodo holds DLP+ copy number of its data sets')
    fix(r, 'access', value='open', quote=FUN_DA, link=PMC + 'PMC9712114/ (processed, Zenodo); raw reads controlled: https://ega-archive.org/studies/EGAS00001004448', status='corrected', note='was controlled; access is that of the most processed copy-number data (schema)')
    fix(r, 'licence', value='CC-BY-4.0 (Zenodo processed); EGA raw under DAC', quote='"license": {"id": "cc-by-4.0"}', link='https://zenodo.org/api/records/6998936', status='corrected', note='was not_reported')
fix('cell_lines-001', 'accession', value='EGA:EGAS00001004448; Zenodo:10.5281/zenodo.6998936', status='corrected', note='Zenodo record of the processed data added')
fix('cell_lines-002', 'n_timepoints', value='7', status='verified', note='7 per branch (a and b); value made an integer')
fix('cell_lines-002', 'system', status='verified', note='quote found; the source has a reference number inside the sentence')
fix('cell_lines-002', 'ploidy_or_wgd', value='diploid at start', quote='immortalized 184hTERT diploid breast epithelial cell lines', link=PMC + 'PMC8396073/', status='corrected', note='the raw value and quote described a change during the time course (schema: starting population only)')
LUK = 'The single-cell sequencing protocol was adapted from ( Baslan et al. 2012 ). Cells from competition experiments were single-cell sorted into 96-well PCR plates'
for r in ('cell_lines-004', 'cell_lines-005'):
    fix(r, 'technology', quote=LUK, link=PMC + 'PMC8933054/ [STAR Methods, Single-cell sequencing]', status='corrected', note='quote replaced: the raw quote was the accession sentence')
ENA_FR = 'https://www.ebi.ac.uk/ena/portal/api/filereport?accession=PRJEB115769&result=read_run&fields=sample_title,library_strategy,library_source&format=tsv'
fix('cell_lines-006', 'n_timepoints', value='4', status='verified', note='4 per replicate arm; value made an integer')
fix('cell_lines-006', 'access', link=ENA_FR, status='corrected', note='link changed to the ENA run report, where the quoted sample title is; the project is public')
fix('cell_lines-006', 'accession', link=ENA_FR, status='corrected', note='link changed to the ENA run report')
fix('cell_lines-007', 'n_timepoints', value='4', status='verified', note='control, DPT1, DPT10, progeny (two progeny lineages at 2 and 2.5 months); value made an integer')
fix('cell_lines-007', 'timepoint_labels', value='ctrl; DPT1 (cisplatin or docetaxel); DPT10 (cisplatin or docetaxel); progeny-1 (about 2 months) and progeny-2 (about 2.5 months, a second lineage)', status='corrected', note='progeny-2 added (GEO sample titles)')
fix('cell_lines-007', 'cells_per_timepoint_qc', value='ctrl 34; cisDPT1 8; docDPT1 37; cisDPT10 39; docDPT10 16; progeny_1 15; progeny_2 22 (basis before_qc, GEO sample counts)', quote='derived: count of GEO sample titles per condition (211 samples); inputs: PC3_ctrl | PC3_cisDPT1 | PC3_docDPT1 | PC3_cisDPT10 | PC3_docDPT10 | PC3_progeny_1 | PC3_progeny_2', link=GEO + 'GSE270567&targ=gsm&form=text&view=brief', status='corrected', note='progeny_2 (22) was missing; the other counts recomputed and equal')
fix('cell_lines-008', 'n_timepoints', value='3', status='verified', note='control, DPT1, DPT10; value made an integer')
fix('cell_lines-008', 'cells_per_timepoint_qc', quote='derived: count of GEO sample titles per condition; inputs: MDAMB231_ctrl | MDAMB231_cisDPT1 | MDAMB231_docDPT1 | MDAMB231_cisDPT10 | MDAMB231_docDPT10', link=GEO + 'GSE270567&targ=gsm&form=text&view=brief', status='verified', note='recomputed: 8 per condition')
for r in ('cell_lines-007', 'cell_lines-008'):
    fix(r, 'ploidy_or_wgd', value='not_reported', quote='', link=PMC + 'PMC11810791/', status='corrected', note='the raw value and quote described an outcome of the treatment, not the starting population; removed')
    fix(r, 'has_processed_cn_matrix', value='binned_reads', quote='Supplementary files format and content: csv file containing segmented means', link=GEO + 'GSE270567&targ=gsm&form=text&view=brief', status='corrected', note='was yes; the processed file holds segmented means, not integer copy number')
SRA9 = 'https://www.ncbi.nlm.nih.gov/sra?term=PRJNA950110'
for f in ('n_timepoints', 'timepoint_labels', 'lineage_structure'):
    fix('cell_lines-009', f, quote='day2 | day28', link=SRA9 + ' [experiment names; BioSamples SAMN55282929 "Day 2", SAMN55282930 "Day 28"]', status='corrected', note='quote replaced by the SRA experiment names; value unchanged')
fix('cell_lines-009', 'interval_days', quote='derived: 28-2; inputs: day2 | day28', link=SRA9, status='corrected', note='input quote replaced; value unchanged')
fix('cell_lines-009', 'has_processed_cn_matrix', value='no', quote='Sequencing data for Tapestri experiments are available in the SRA repository under NCBI BioProject accession PRJNA950110', link=PMC + 'PMC11463636/', status='corrected', note='was unknown; reads only')
fix('cell_lines-011', 'tissue', value='breast cancer (MCF7)', quote='cell line: MCF7 full population', link=GEO + 'GSE122743&targ=gsm&form=text&view=brief', status='corrected', note='the raw quote is not on the linked page; receptor status removed')
fix('cell_lines-012', 'tissue', value='breast cancer (T47D)', quote='cell line: T47D full population', link=GEO + 'GSE122743&targ=gsm&form=text&view=brief', status='corrected', note='the raw quote is not on the linked page; receptor status removed')
HONG = 'https://static-content.springer.com/esm/art%3A10.1038%2Fs41467-019-11721-9/MediaObjects/41467_2019_11721_MOESM1_ESM.pdf'
fix('cell_lines-011', 'cells_per_timepoint_qc', quote='Supplementary Table 2 | row MCF7 CD44H -E2 2days | column Filtered Cells | 4,999', link=HONG, status='verified', note='all rows of the table read: MCF7 1,215; CD44H +E2 4,981; CD44L +E2 4,998; -E2 2days 4,999 and 4,977; 4days 1,649 and 2,013; 7days 2,129 and 2,697; LTED 1,944')
fix('cell_lines-011', 'treatment', link=GEO + 'GSE122743&targ=gsm&form=text&view=brief', status='corrected', note='link changed to the sample list')
for f in ('n_timepoints', 'timepoint_labels', 'cells_per_timepoint_qc'):
    fix('cell_lines-012', f, quote='Supplementary Table 2 | row T47D CD44H -E2 2days | column Filtered Cells | 4,020', link=HONG, status='verified', note='table read: T47D 4,233; CD44H +E2 3,280; -E2 2days 4,020; T47D-LTED 4,272')
fix('cell_lines-012', 'interval_days', status='verified', note='inputs checked in the supplementary table and the paper')
G13 = GEO + 'GSE221180&targ=gsm&form=text&view=brief'
for f in ('n_timepoints', 'timepoint_labels', 'lineage_structure'):
    fix('cell_lines-013', f, link=G13, status='corrected', note='link changed to the sample list, where the quoted characteristic is')
fix('cell_lines-013', 'interval_days', quote='derived: 7-0; 10-7; 30-10; inputs: time: Day 0 | time: Day 7 | time: Day 10 | time: Day 30', link=G13, status='corrected', note='inputs quoted as they stand in the sample records')
fix('cell_lines-013', 'cells_per_timepoint_qc', status='verified', note='recomputed from the sample records: Day 0 13, Day 7 17, Day 10 66, Day 30 19 (both genotypes)')
fix('cell_lines-013', 'treatment', quote='human colorectal cancer cells HCT116 before and exposed to irradiation', link=GEO + 'GSE221180', status='corrected', note='quote replaced: the raw quote stated an outcome')
fix('cell_lines-013', 'ploidy_or_wgd', value='not_reported', quote='', link=PMC + 'PMC10015890/', status='corrected', note='the raw value and quote described an outcome of the treatment, not the starting population; removed')
for r in ('cell_lines-015', 'cell_lines-016'):
    fix(r, 'has_processed_cn_matrix', value='no', quote='GSE247684_a375_all_C_to_T4.csv.gz | GSE247684_a375_metadata_g1.tsv.gz', link=GEO + 'GSE247684', status='corrected', note='was unknown; series file names are expression tables')
G18 = GEO + 'GSE149383&targ=gsm&form=text&view=brief'
fix('cell_lines-018', 'tissue', link=G18, status='corrected', note='link changed to the sample list')
fix('cell_lines-018', 'treatment', link=G18, status='corrected', note='link changed to the sample list')

# ---- pdx
fix('pdx-001', 'has_processed_cn_matrix', status='verified', note='data-set table read: row SA609, n_sequenced_cells 14008, n_high_quality_cells 6033')
fix('pdx-003', 'has_processed_cn_matrix', status='verified', note='data-set table read: row SA535, n_sequenced_cells 5984, n_high_quality_cells 1801')
fix('pdx-005', 'n_timepoints', status='verified', note='EGA sample metadata read: EGAS00001002170 subjects SA501X3F, SA501X4F; EGAS00001006343 descriptions "SA501 passage" 2, 5, 6, 11, 15')
fix('pdx-005', 'interval_passages', status='verified', note='recomputed from the passage numbers')
fix('pdx-005', 'cells_per_timepoint_qc', status='verified', note='data-set table read (row SA501: 14551 sequenced, 2473 high-quality cells); EGA records counted (one_cell: SA501X3F 296, SA501X4F 298)')
fix('pdx-006', 'timepoint_labels', status='verified', note='EGA sample descriptions read: "SA604 passage" 6, 7, 8 for DLP+ records')
fix('pdx-006', 'cells_per_timepoint_qc', status='verified', note='data-set table read (row SA604: 6630 sequenced, 2139 high-quality cells)')
for r, p in (('pdx-005', 'passage 11'), ('pdx-006', 'passage 8')):
    fix(r, 'treatment', value='not_reported', quote='', link=EGA + 'studies/EGAS00001006343/samples', status='corrected', note='was untreated; no source states it (the sample descriptions name no treatment)')
fix('pdx-008', 'cells_per_timepoint_qc', status='verified', note='recomputed from the GEO sample records: genomic DNA samples, 97 before treatment and 87 at 28 days on treatment')
for r in ('pdx-011', 'pdx-012'):
    fix(r, 'interval_days', value='not_reported', status='verified', note='treatment phase 7 days (paper); engraftment time not given')
    fix(r, 'cells_per_timepoint_qc', value='not_reported', status='verified', note='30,174 cells for P1 and P10 together after re-engraftment (basis total)')
fix('pdx-032', 'interval_passages', value='not_reported', status='corrected', note='was "0 (same generation 11)": no passage lies between the time points')
fix('pdx-033', 'interval_days', value='30-42 (range)', quote='derived: 30 days (GEO) to 6 weeks x 7 (abstract); inputs: DTP PDXs were treated daily with 50 mg/kg erlotinib (UHN Shanghai, Toronto, Canada) by oral gavage (excluding weekends) for 30 days. | Daily treatment of tumor-bearing mice for 5 to 6 weeks with the EGFR inhibitor erlotinib', link=GEO + 'GSE199716&targ=gsm&form=text&view=brief ; https://pubmed.ncbi.nlm.nih.gov/36535627/', status='corrected', note='the GEO sample record gives 30 days, the abstract 5 to 6 weeks; both kept as a range')

# ---- patients
SPR_MM = 'https://static-content.springer.com/esm/art%3A10.1038%2Fs41591-023-02491-5/MediaObjects/41591_2023_2491_MOESM3_ESM.xlsx'
fix('patients-002', 'n_timepoints', value='2', quote='Supplementary Table 1 | row MM-01 | column scCNV_pre_CAR/ TCE | P1759 (pre_CAR) ; column scCNV_post_CAR/ TCE | P1959 (post_CAR)', link=SPR_MM + ' (Supp Table 1; patient sample sheet)', status='corrected', note='2 per patient for most; 3 for MM-02, MM-12, MM-26; 4 for MM-11 (serial scCNV samples in the same sheet)')
fix('patients-002', 'has_processed_cn_matrix', value='integer_cn', quote='GSM7073151_P1217_cnv_data.h5', link=GEO + 'GSE226327&targ=gsm&form=text&view=brief', status='corrected', note='vocabulary (was yes); link changed to the sample list, where the file name is; cellranger-dna output per sample, not opened')
fix('patients-002', 'accession', value='GEO:GSE226327 (SubSeries of GEO:GSE226336); EGA:EGAS00001005382 (raw reads of 10 of the samples)', status='corrected', note='EGA study of the merged row patients-020 added')
fix('patients-004', 'access', value='open', status='corrected', note='processed CHISEL results public on GitHub; raw reads controlled (dbGaP phs003209.v1, St. Jude Cloud)')
fix('patients-004', 'has_processed_cn_matrix', value='integer_cn', status='corrected', note='vocabulary (was yes): CHISEL copy-number results on GitHub; repository exists and is public; not opened')
fix('patients-004', 'licence', value='BSD-3-Clause (GitHub repository of the processed results)', quote='"license": {"key": "bsd-3-clause"}', link='https://api.github.com/repos/kidcancerlab/sc-OsteoCNAs', status='corrected', note='was not reported')
fix('patients-005', 'has_processed_cn_matrix', value='no', status='corrected', note='was unknown; the statement names sequencing data only (EGA Strand-seq data sets, controlled)')
fix('patients-012', 'technology', value='ACT', quote='direct tagmentation chemistry was performed following the acoustic cell tagmentation (ACT) protocol', link=PMC + 'PMC9197769/ (Methods: Single-cell sequencing)', status='corrected', note='platform was "not extracted"')
fix('patients-012', 'treatment', quote='the initial treatment with surgery +/- radiotherapy', status='corrected', note='quote shortened to its design part')
fix('patients-017', 'access', value='controlled', quote='EGAD50000001254 | access_type | controlled', link=EGA + 'studies/EGAS50000000860/datasets', status='verified', note='EGA data-set record read')
fix('patients-017', 'accession', value='EGA:EGAS50000000860; EGA:EGAD50000001254', quote='EGAS50000000860 | title | Longitudinal Single-cell Genomic Analysis of Initial and Recurrent Meningioma', link=EGA + 'studies/EGAS50000000860', status='verified', note='EGA study record read')
fix('patients-018', 'access', value='controlled', quote='EGAD50000002569 | access_type | controlled', link=EGA + 'studies/EGAS50000001788/datasets', status='verified', note='EGA data-set record read')
fix('patients-018', 'accession', value='EGA:EGAS50000001788 (DLP+); EGA:EGAS50000001790 (10x)', quote='EGAS50000001788 | title | MPNST - DLPplus single nucleus DNAseq', link=EGA + 'studies/EGAS50000001788', status='verified', note='EGA study records read')
fix('patients-018', 'technology', value='DLP+', status='verified', note='DLP+ and 10x single-nucleus DNA, 6 samples each')
fix('patients-019', 'n_timepoints', value='4', quote='B-ALL XG111 diagnosis (D0) | B-ALL XG111 relapse 1 (Q1) | B-ALL XG111 relapse 2 (Q2) | B-ALL XG111 relapse 3 (Q3)', link=EGA + 'studies/EGAS50000001278/samples', status='corrected', note='was "2 or more"; EGA sample titles read')
fix('patients-019', 'timepoint_labels', value='diagnosis (D0); relapse 1 (Q1); relapse 2 (Q2); relapse 3 (Q3)', quote='B-ALL XG111 diagnosis (D0) | B-ALL XG111 relapse 3 (Q3)', link=EGA + 'studies/EGAS50000001278/samples', status='corrected', note='was not reported')
fix('patients-019', 'ploidy_or_wgd', value='high-hyperdiploid (as the sample records name the leukaemia)', quote='Bone marrow sample taken at diagnosis from high-hyperdiploid acute lymphoblastic leukemia case XG111', link=EGA + 'studies/EGAS50000001278/samples', status='corrected', note='was not reported')
fix('patients-019', 'access', value='controlled', quote='EGAD50000001820 | access_type | controlled', link=EGA + 'studies/EGAS50000001278/datasets', status='verified', note='EGA data-set record read')
fix('patients-019', 'accession', value='EGA:EGAS50000001278; EGA:EGAD50000001820', quote='EGAS50000001278', link=EGA + 'studies/EGAS50000001278', status='verified', note='EGA study record read')
fix('patients-021', 'accession', value='BioProject:PRJNA1530999; BioProject:PRJNA1530998', quote='Data available through dbGaP will include bulk and single-cell whole-genome sequencing data', link='https://www.ncbi.nlm.nih.gov/bioproject/PRJNA1530999', status='verified', note='dbGaP phs not found')
fix('patients-022', 'technology', value='DLP+', quote='DLP+ Single Cell Genomic Library', link=EGA + 'studies/EGAS00001007023/datasets', status='corrected', note='platform was "not extracted"; 11 EGA data sets carry this title')
fix('patients-022', 'access', value='controlled', quote='access_type | controlled', link=EGA + 'studies/EGAS00001007023/datasets', status='verified', note='EGA data-set records read')
fix('patients-022', 'accession', value='EGA:EGAS00001007023', quote='EGAS00001007023 | title | Integrated single cell analysis in transformed follicular lymphoma', link=EGA + 'studies/EGAS00001007023', status='verified', note='EGA study record read')
fix('patients-053', 'technology', status='verified', note='SRA experiment titles counted: 76 with this title')
fix('patients-053', 'cells_per_timepoint_qc', status='verified', note='SRA experiment titles counted: 69 primary, 76 relapse')
fix('patients-053', 'access', value='open', quote='single cell WXS of human: Primary Small Cell Lung Cancer', link='https://www.ncbi.nlm.nih.gov/sra?term=PRJNA471016', status='verified', note='148 public SRA experiments')
fix('patients-053', 'accession', value='BioProject:PRJNA471016', quote='Bulk WGS and single-cell WES for primary and relapse SCLC', link='https://www.ncbi.nlm.nih.gov/bioproject/PRJNA471016', status='verified', note='BioProject record read')
fix('patients-042', 'tissue', status='verified', note='short quote (the abbreviation) is in the abstract')
fix('patients-050', 'has_processed_cn_matrix', value='integer_cn', status='corrected', note='vocabulary (was yes): ov2295_cell_cn.csv.gz in the Zenodo file list, not opened')
fix('patients-050', 'access', value='open', status='verified', note='Zenodo record 3445364: access_right open; raw reads controlled (EGA)')
fix('patients-057', 'access', value='open', quote='!Series_status = Public on Oct 02 2025', link=GEO + 'GSE254249', status='verified', note='processed data on GEO; raw at GSA-Human HRA006512')

# access and accession found by B3 in the data-availability statements (B2: "not extracted")
DA = {
 'patients-026': ('controlled', 'EGA:EGAD00001008373', 'The accession numbers for single cell RNA-seq, bulk RNA-Seq and Whole exome sequencing datasets are EGAD00001008373, EGAD00001008374 and EGAD00001008375, respectively.', 'PMC9389773'),
 'patients-027': ('not_reported', 'KoNA:PRJKA220155', 'The raw data was deposited in Korean Nucleotide Archive (KoNA; https://kobic.re.kr/kona ) with the accession ID, PRJKA220155.', 'PMC10590706'),
 'patients-028': ('controlled', 'dbGaP:phs000159.v11.p5', 'eWGS, bulk RNA-seq, and scRNA-seq data generated during this study are available in dbGaP', 'PMC9924296'),
 'patients-029': ('open', 'BioProject:PRJNA694128', 'All sequencing data (10xWGS, WGS, WES, Bulk RNA-seq, and scRNA-seq) used in this study can be accessed at the NCBI under accession code PRJNA694128 .', 'PMC8105337'),
 'patients-031': ('open', 'GEO:GSE161801; EGA:EGAD00001006903', 'The processed scRNA-seq data used in this study are publicly available at Gene Expression Omnibus under accession number GSE161801 .', 'PMC8630108'),
 'patients-033': ('not_reported', 'GSA-Human:HRA005218; BioProject:PRJCA018851', 'The scRNA-seq data presented in this study have been deposited to the Genome Sequence Archive in the National Genomics Data Center, under BioProject ID: PRJCA018851', 'PMC11369626'),
 'patients-034': ('open', 'GEO:GSE303064; SND:10.48723/kfy8-5r05', 'The processed scRNA-seq data have been deposited in GEO under the accession number GEO: GSE303064', 'PMC12490240'),
 'patients-035': ('open', 'GEO:GSE238130', 'Filtered feature barcode matrices and raw scRNA data of all T-PLL samples have been deposited at GEO under accession number GSE238130 .', 'PMC12976252'),
 'patients-036': ('open', 'GEO:GSE163579; GEO:GSE165087', 'Single cell ATAC and RNA sequencing data for CLL1-9 can be downloaded from Gene Expression Omnibus (GEO) ( GSE163579 and GSE165087 ).', 'PMC8660953'),
 'patients-037': ('open', 'GEO:GSE153697; SRA:SRP269742', 'Processed data can be accessed from the NCBI Gene Expression Omnibus database (accession code GSE153697 ).', 'PMC7870924'),
 'patients-038': ('open', 'GEO:GSE165897; EGA:EGAS00001005010', 'Count data from scRNA-seq are available in Gene Expression Omnibus (GEO) with accession code GSE165897 .', 'PMC8865800'),
 'patients-039': ('open', 'GEO:GSE158722; dbGaP:phs002294', 'Single-cell RNA-seq data generated and analyzed during this study are available from the GEO database under accession GSE158722 .', 'PMC8144406'),
 'patients-042': ('open', 'GEO:GSE270296', 'The snRNA-seq data generated in this study, including the code and annotated data, are available on GEO under accession number GSE270296 .', 'PMC12599029'),
 'patients-045': ('open', 'HTAN:hta4_2025_nature-genetics_wenbao-yu; CELLxGENE:cee845e3-ec04-4781-9e2a-28734bb4f7ba', 'We also deposited the processed snRNA-seq data in the CELLxGENE database', 'PMC12081299'),
 'patients-046': ('not_reported', 'HTAN:HTAN-CHOP', 'The snRNA-seq and WGS data are available at https://humantumoratlas.org/explore under HTAN-CHOP for the discovery dataset and HTAN-HTTAP for the validation cohort.', 'PMC11609622'),
 'patients-054': ('controlled', 'EGA:EGAS00001005019', 'WES and All single-cell expression data generated in this study have been deposited in the European Genome-Phenome Archive (EGA) database under the accession code EGAS00001005019 .', 'PMC8128874'),
 'patients-055': ('open', 'GEO:GSE174554; EGA:EGAS00001004909', 'Spatial image data, processed expression and peak Supplementary Tables are available from the Gene Expression Omnibus repository', 'PMC9767870'),
 'patients-056': ('open', 'GEO:GSE274546; Synapse:care_glioblastoma', 'Processed snRNA-seq data generated for this study are available at the Gene Expression Omnibus under accession GSE274546 (10x Genomics).', 'PMC12081298'),
}
for r, (acc, accn, q, pmc) in DA.items():
    fix(r, 'access', value=acc, quote=q, link=PMC + pmc + '/ (Data availability)', status='corrected', note='B2 left it "not extracted"; found by B3 in the data-availability statement' + ('' if acc != 'not_reported' else '; a deposit is stated, open or controlled is not'))
    fix(r, 'accession', value=accn, quote=q, link=PMC + pmc + '/ (Data availability)', status='corrected', note='B2 left it "not extracted"; found by B3')
# access "open (GEO)" given by B2 without a quote: GEO series status read by B3
GEO_OPEN = {'patients-025': ('GSE158724', 'Public on Feb 09 2021'), 'patients-030': ('GSE235783', 'Public on Aug 01 2023'), 'patients-032': ('GSE281459', 'Public on Dec 09 2024'),
            'patients-040': ('GSE264205', 'Public on Oct 09 2024'), 'patients-043': ('GSE326221', 'Public on Apr 23 2026'), 'patients-044': ('GSE292623', 'Public on Mar 11 2026'),
            'patients-047': ('GSE308433', 'Public on Sep 28 2026'), 'patients-048': ('GSE290557', 'Public on Mar 03 2026')}
for r, (g, st) in GEO_OPEN.items():
    fix(r, 'access', value='open', quote='!Series_status = ' + st, link=GEO + g, status='verified', note='GEO series status read')

# bookkeeping columns changed by B3
BOOK = {
 'patients-002': {'unit_id': 'MM-01, MM-02, MM-03, MM-15, MM-18, MM-19, MM-20 (scCNV before and after CAR T or T-cell engager); MM-11, MM-12, MM-25, MM-26, MM-27, MM-28 (two to four serial scCNV samples around an earlier line of therapy)',
                  'doi_other': '10.21203/rs.3.rs-2657360/v1; 10.1126/sciadv.abg6045', 'papers': 'Lee H et al. Nat Med 2023; Nikolic A et al. Sci Adv 2021 (10 of the samples, EGA EGAS00001005382)'},
 'patients-018': {'unit_id': 'MPNST_patient_001'},
 'patients-019': {'unit_id': 'XG111'},
 'patients-057': {'doi_primary': '10.1016/j.ccell.2025.10.008', 'papers': 'Cancer Cell 2025 (PMID 41202810; primary paper named by the GEO record); reanalysis preprint 10.21203/rs.3.rs-10598815/v1'},
}

# ---- added after the first build (unresolved fields, bin sizes found by the methods keyword check)
fix('cell_lines-012', 'treatment', quote='treatment: E2 starvation for 2 days', link=GEO + 'GSE122743&targ=gsm&form=text&view=brief', status='corrected', note='quote replaced by the T47D sample characteristic; link changed to the sample list')
for r in ('pdx-002', 'pdx-004'):
    fix(r, 'licence', quote='EGAD00001006460 | access_type | controlled | policy_accession_id | EGAP00001001686', link=EGA + 'studies/EGAS00001004448/datasets', status='verified', note='EGA data-set record read; the policy text itself was not opened')
fix('patients-057', 'accession', value='GEO:GSE254249; GSA-Human:HRA006512', quote='Remodeling of T and endothelial cells during total neoadjuvant therapy', link=GEO + 'GSE254249', status='verified', note='GEO series record read; the GSA-Human id is as B2 gave it (GSA page not reachable)')
Q500 = 'The genome was segregated into 500-kb bins, and GC-corrected read counts were calculated for each bin.'
for r in ('pdx-001', 'pdx-003', 'pdx-005', 'pdx-006'):
    fix(r, 'cn_resolution', value='500 kb bins', quote=Q500, link=PMC + 'PMC9712114/ (Methods: DLP+ WGS quantification and analysis)', status='corrected', note='was not_reported; Funnell 2022 describes the DLP+ processing of its data sets, which include this unit')
fix('patients-005', 'cn_resolution', value='100 kb bins', quote='Reads aligned to the Watson and Crick strands were counted separately in the 100-kb genomic bins.', link=PMC + 'PMC11631769/ (Methods: Strand-seq-based structural variant discovery)', status='corrected', note='was not reported')
fix('patients-009', 'cn_resolution', value='variable bins averaging 220 kb', quote='We then counted aligned reads in variable bins (averaging 220 kb and normalized using GC content via lowess regression).', link=PMC + 'PMC12693071/ (STAR Methods: scWGS and analysis)', status='corrected', note='was not reported')
fix('patients-052', 'cn_resolution', value='100 kb bins', quote='Copy number inference was performed at 100 kb genomic bin resolution across all single cells.', link=PMC + 'PMC13402838/ (Methods: CNV annotation)', status='corrected', note='was not reported')
SHARE = 'B3: shares one time point (the diagnostic PDX) with row {}; the two rows are different units (PDX lineage and patient) under one accession.'
NOTE['pdx-011'] += ' ' + SHARE.format('pdx-013'); NOTE['pdx-012'] += ' ' + SHARE.format('pdx-022')
NOTE['pdx-013'] = SHARE.format('pdx-011'); NOTE['pdx-022'] = SHARE.format('pdx-012')
NOTE['pdx-028'] = 'B3: shares one time point (the primary-tumour PDX at P1) with row pdx-029; different units (PDX lineage and patient).'
NOTE['pdx-029'] = 'B3: shares one time point (the primary-tumour PDX at P1) with row pdx-028; different units (PDX lineage and patient).'
fix('patients-010', 'accession', value='EGA:EGAD00001015411; EGA:EGAS00001007912; Zenodo (processed data for figures)', status='corrected', note='EGA study EGAS00001007912 added: its only data set is EGAD00001015411 and its 10 samples are of subject CRUKP9145 (5 primary regions, 5 metastases)')
NOTE['patients-010'] = 'B3: EGA study EGAS00001007912 (on the needs-browser list of B2) is this data set. EGA data set EGAD00001015411 lists 12 bam files (raw).'
fix('patients-002', 'cells_per_timepoint_qc', value='704 (mean over 35 samples; basis total_divided; per-sample counts are not in a sample-level table)', status='corrected', note='derived value recomputed (24,643 / 35 = 704); the raw text pointed to Supplementary Table 5, which is not a cell-count table')

# ---- cell_lines-007 / -008: quotes from the GEO series summary named an outcome of the treatment; replaced by sample characteristics
G27 = GEO + 'GSE270567&targ=gsm&form=text&view=brief'
for r, cl, ti in (('cell_lines-007', 'PC3', 'Prostate'), ('cell_lines-008', 'MDAMB231', 'Breast')):
    fix(r, 'system', quote=f'cell line: {cl} | cell type: epithelial cell line', link=G27, status='corrected', note='quote replaced by the sample characteristics (the raw quote stated an outcome)')
    fix(r, 'tissue', quote=f'tissue: {ti} | cell line: {cl}', link=G27, status='corrected', note='quote replaced by the sample characteristics (the raw quote stated an outcome)')
    fix(r, 'technology', quote='Library strategy: scDNA-seq', link=G27, status='corrected', note='quote replaced by the sample record line (the raw quote stated an outcome)')

# ================= second pass, 2026-12-05 17:03 (main-session message and rulings logged 17:01 in log/MAIN.md)
ARM = ('E1: treatment arms with no stated or derivable interval (main-session ruling, log/MAIN.md 17:01)',
       'Untreated and relapsed tumours are arms of one experiment, each harvested at a size endpoint; no harvest day is stated (Stewart 2020, Methods, CDX drug response). Verified by B3; dropped by the ruling that such arms are not two time points.')
DROP['pdx-030'] = ARM
DROP['pdx-031'] = ARM

# ---- patients-058 (Su 2019, SCLC circulating tumour cells; PMID 31113842; BioProject PRJNA448888)
P58 = 'patients-058'
CCR = 'https://clincancerres.aacrjournals.org/content/clincanres/25/16/5049.full.pdf'
PM58 = 'https://pubmed.ncbi.nlm.nih.gov/31113842/ (Abstract: Experimental Design)'
for f in ('system', 'tissue', 'treatment'):
    fix(P58, f, status='verified', note='quote read in the Experimental Design part of the PubMed abstract')
fix(P58, 'technology', quote='After whole-genome amplification of the genome of a single CTC, qPCR was performed for 8 randomly selected loci to check the genomic integrity of the whole-genome amplification product.', link=CCR + ' (Materials and Methods: Isolation of CTCs and sequencing strategies)', status='corrected', note='quote replaced by a Methods sentence; SRA experiment titles: 68 "WGS of human: single circulating tumor cell", 103 "WXS of human: single circulating tumor cell"')
fix(P58, 'n_timepoints', value='2', quote='Somatic mutations and copy number alterations (CNA) were monitored by single-cell sequencing of CTCs during chemotherapy. | For patients for which only CTCs collected before treatment were available, 1 CTC from each patient was subjected to WGS. | collected at 4 time points during the treatment (before first-line',
    link=PM58 + ' ; ' + CCR + ' (Materials and Methods; third part: a line of the Results that states the sampling schedule of one patient)', status='corrected',
    note='lower bound. Design text shows serial CTC sampling during chemotherapy; one patient has 4 time points by a line fragment B3 met in its earlier search of the PDF (not read again). Which patients have two or more sequenced draws is not stated in the sections read.')
fix(P58, 'cells_per_timepoint_qc', value='not_reported (68 single-CTC WGS and 103 single-CTC WES libraries over all patients; basis total, before_qc)', quote='WGS of human: single circulating tumor cell', link='https://www.ncbi.nlm.nih.gov/sra?term=PRJNA448888 (experiment titles, counted)', status='corrected', note='SRA experiment titles counted by B3: 68 and 103. The per-patient count in the raw value was not checked and is left out. Per time point: not in the public metadata.')
fix(P58, 'lineage_structure', status='verified', note='quote read in the BioProject record')
fix(P58, 'cn_resolution', value='not_reported', status='verified', note='Methods read by keyword: no bin size for the single-cell copy number is given there')
fix(P58, 'access', value='open', quote='The raw sequence data are deposited at the National Center for | under accession number PRJNA448888.', link=CCR + ' (Materials and Methods) ; https://www.ncbi.nlm.nih.gov/bioproject/PRJNA448888', status='verified', note='208 public SRA experiments')
fix(P58, 'accession', value='BioProject:PRJNA448888', quote='under accession number PRJNA448888.', link=CCR + ' (Materials and Methods)', status='verified', note='BioProject record read: title and description match the paper')
fix(P58, 'has_processed_cn_matrix', value='no', quote='The raw sequence data are deposited at the National Center for', link=CCR + ' (Materials and Methods)', status='verified', note='raw reads only')
RESULTS_READ[P58] = 'B3 (result lines met in a text search of the PDF, which has no section marks; see log/B3.md section 9)'
NOTE[P58] = 'B3: time points are blood draws during first-line chemotherapy. The SRA and BioSample records do not say which single-CTC library belongs to which draw, so the time-point structure cannot be rebuilt from public metadata alone. Dates of the draws were not found in the Methods.'
