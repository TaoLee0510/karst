"""Build survey/raw/organoids.tsv from hand-checked quotes (package B2, stream organoids)."""
import csv, sys

OUT = sys.argv[1]
HEADER = open(sys.argv[2]).readline().rstrip('\n').split('\t')
assert len(HEADER) == 69, len(HEADER)

INV = 'dev/realdata_provenance_20261205/INVENTORY.md'
NR = 'not_reported'

U = dict(
    usman='https://doi.org/10.1038/s41525-022-00342-9',
    usman_pmc='https://pmc.ncbi.nlm.nih.gov/articles/PMC9763422/',
    ega_usman='https://ega-archive.org/studies/EGAS00001006782',
    ng='https://doi.org/10.1038/s41467-024-47619-4',
    ng_pmc='https://pmc.ncbi.nlm.nih.gov/articles/PMC11094127/',
    li_pmc='https://pmc.ncbi.nlm.nih.gov/articles/PMC6065407/',
    bol='https://www.nature.com/articles/s41588-019-0399-6',
    ena_bol='https://www.ebi.ac.uk/ena/browser/view/PRJEB27084',
    kes='https://doi.org/10.1016/j.xgen.2022.100096',
    kes_pmc='https://pmc.ncbi.nlm.nih.gov/articles/PMC9903660/',
    sra_kes='https://www.ncbi.nlm.nih.gov/bioproject/PRJNA645018',
    kar='https://doi.org/10.1038/s41586-023-06102-8',
    kar_pmc='https://pmc.ncbi.nlm.nih.gov/articles/PMC10247377/',
    zen_kar='https://doi.org/10.5281/zenodo.6401895',
    occ='https://doi.org/10.1038/s41467-022-31376-3',
    occ_pmc='https://pmc.ncbi.nlm.nih.gov/articles/PMC9233687/',
    geo_occ='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE173339',
    ena_occ='https://www.ebi.ac.uk/ena/browser/view/PRJEB44785',
    pdx='https://doi.org/10.64898/2026.01.05.697006',
    pdx_epmc='https://europepmc.org/article/PPR/PPR1229178',
    zen_pdx='https://doi.org/10.5281/zenodo.21456493',
)

def f(v, q='', l=''):
    return (v, q, l)

def nr(link):
    return (NR, '', link)

rows = []

# ---------------------------------------------------------------- organoids-001 / -002 (Usman 2022)
usman_common = dict(
    doi_primary='10.1038/s41525-022-00342-9', doi_other='',
    papers='Usman OH, Zhang L, Xie G, Kocher HM, Hwang C, Wang YJ, Mallory X, Irianto J. Genomic heterogeneity in pancreatic cancer organoids and its stability with culture. NPJ Genom Med (2022)',
    found_via='EGA-1; EGA-5; WEB-1', tier='1',
    system=f('organoid', 'Two patient-derived primary tumor PDAC organoids (hPT1 and hPT2) were acquired and expanded for this study', U['usman_pmc'] + ' [Results, first section]'),
    tissue=f('pancreas, pancreatic ductal adenocarcinoma (primary tumour)', 'Two patient-derived primary tumor PDAC organoids (hPT1 and hPT2) were acquired and expanded for this study', U['usman_pmc'] + ' [Results, first section]'),
    technology=f('10x_CNV', '~20,000 cells were then processed using chromium single-cell CNV (10× Genomics) for scWGS', U['usman_pmc'] + ' [Methods, single-cell whole-genome sequencing]'),
    cn_resolution=f('5000 kb bins', 'We derived the copy number profile of each cell at 5 Mb resolution.', U['usman_pmc'] + ' [Results, scWGS section]'),
    n_timepoints=f('2', 'We further examined each organoid line at two passage numbers to gain insights into the genomic stability of organoid culture.', U['usman_pmc'] + ' [Results, scWGS section]'),
    doubling_time_hours=f('168', 'The doubling time of both organoids was about 7 days, hence the organoids were passaged at a 1:2 ratio weekly.', U['usman_pmc'] + ' [Results, first section]'),
    treatment=nr(U['usman_pmc'] + ' [Methods; no drug treatment of the scWGS cultures stated]'),
    lineage_structure=None,
    access=f('controlled', 'The SNPa, RNA-seq, and scWGS data are available through European Genome-Phenome Archive (EGAD00001009741). Access to the data will be subjected to a Data Access Agreement.', U['usman_pmc'] + ' [Data availability]'),
    accession=f('EGA:EGAD00001009741;EGA:EGAS00001006782', 'The SNPa, RNA-seq, and scWGS data are available through European Genome-Phenome Archive (EGAD00001009741). | EGAS00001006782 PDAC organoid genomic heterogeneity', U['usman_pmc'] + ' [Data availability] ; ' + U['ega_usman']),
    licence=nr(U['ega_usman']),
    has_processed_cn_matrix=f('unknown', 'Two primary tumor-derived PDAC organoids were subjected to SNP array, RNA-seq, and single-cell WGS.', U['ega_usman'] + ' [dataset EGAD00001009741 description; no file opened]'),
    seen_by_karst=f('no', 'not listed', INV),
)
rows.append(dict(usman_common,
    row_id='organoids-001', data_set_name='hPT1 organoid, passages 3 and 14', unit_id='hPT1',
    timepoint_labels=f('P3;P14', 'From passage 3 of hPT1 organoids (hPT1 P3), we acquired scWGS data from 705 cells. | From passage 14 of hPT1 organoids (hPT1 P14), we acquired scWGS data of 744 cells.', U['usman_pmc'] + ' [Results, scWGS section; Fig. 2a,b legend]'),
    interval_days=f('77', 'derived: 11 weeks * 7 days; inputs: As we passaged the organoids weekly, hPT1 P3 was cultured for 11 weeks to reach hPT1 P14.', U['usman_pmc'] + ' [Results, scWGS section]'),
    interval_passages=f('11', 'derived: 14 - 3; inputs: As we passaged the organoids weekly, hPT1 P3 was cultured for 11 weeks to reach hPT1 P14.', U['usman_pmc'] + ' [Results, scWGS section]'),
    interval_divisions_est=f('11', 'derived: 77 * 24 / 168; inputs: hPT1 P3 was cultured for 11 weeks to reach hPT1 P14 | The doubling time of both organoids was about 7 days', U['usman_pmc'] + ' [Results, scWGS section] ; ' + U['usman_pmc'] + ' [Results, first section]'),
    cells_per_timepoint_qc=f('705;744', 'From passage 3 of hPT1 organoids (hPT1 P3), we acquired scWGS data from 705 cells. | From passage 14 of hPT1 organoids (hPT1 P14), we acquired scWGS data of 744 cells.', U['usman_pmc'] + ' [Results, scWGS section]'),
    ploidy_or_wgd=f('sub-triploid, 57.1 chromosomes (SNP array)', 'resulting in a sub-triploid ploidy of 57.1 and 57 chromosomes for hPT1 and hPT2, respectively', U['usman_pmc'] + ' [Results, first section]'),
    lineage_structure=f('serial', 'As we passaged the organoids weekly, hPT1 P3 was cultured for 11 weeks to reach hPT1 P14.', U['usman_pmc'] + ' [Results, scWGS section]'),
    notes='cells basis: cells with scWGS data as stated; the paper does not say whether this count is after quality control (B4: basis per_time_point or before_qc). doubling_time as_stated "about 7 days". Use-tier guess V2 (tier 1, controlled).',
))
rows.append(dict(usman_common,
    row_id='organoids-002', data_set_name='hPT2 organoid, passages 6 and 16', unit_id='hPT2',
    timepoint_labels=f('P6;P16', 'From passage 6 of hPT2 organoids (hPT2 P6), we acquired scWGS data from 873 cells. | From passage 16 of hPT2 organoids (hPT2 P16), we acquired scWGS data of 999 cells.', U['usman_pmc'] + ' [Results, scWGS section; Fig. 2d,e legend]'),
    interval_days=f('70', 'derived: (16 - 6) passages * 7 days; inputs: the organoids were passaged at a 1:2 ratio weekly | From passage 6 of hPT2 organoids (hPT2 P6) | From passage 16 of hPT2 organoids (hPT2 P16)', U['usman_pmc'] + ' [Results, first section] ; ' + U['usman_pmc'] + ' [Results, scWGS section]'),
    interval_passages=f('10', 'derived: 16 - 6; inputs: From passage 6 of hPT2 organoids (hPT2 P6) | From passage 16 of hPT2 organoids (hPT2 P16)', U['usman_pmc'] + ' [Results, scWGS section]'),
    interval_divisions_est=f('10', 'derived: 70 * 24 / 168; inputs: the organoids were passaged at a 1:2 ratio weekly | The doubling time of both organoids was about 7 days', U['usman_pmc'] + ' [Results, first section]'),
    cells_per_timepoint_qc=f('873;999', 'From passage 6 of hPT2 organoids (hPT2 P6), we acquired scWGS data from 873 cells. | From passage 16 of hPT2 organoids (hPT2 P16), we acquired scWGS data of 999 cells.', U['usman_pmc'] + ' [Results, scWGS section]'),
    ploidy_or_wgd=f('sub-triploid, 57 chromosomes (SNP array)', 'resulting in a sub-triploid ploidy of 57.1 and 57 chromosomes for hPT1 and hPT2, respectively', U['usman_pmc'] + ' [Results, first section]'),
    lineage_structure=f('serial', 'From passage 6 of hPT2 organoids (hPT2 P6) | From passage 16 of hPT2 organoids (hPT2 P16)', U['usman_pmc'] + ' [Results, scWGS section]'),
    notes='interval_days assumes weekly passaging between P6 and P16 (stated for both organoids). cells basis as organoids-001. Use-tier guess V2 (tier 1, controlled).',
))

# ---------------------------------------------------------------- organoids-003 (Ng 2024, CAM277)
rows.append(dict(
    row_id='organoids-003', data_set_name='CAM277 oesophageal adenocarcinoma organoid, DLP+ at passages 4 and 15', unit_id='CAM277',
    doi_primary='10.1038/s41467-024-47619-4', doi_other='',
    papers='Ng AWT, McClurg DP, Wesley B, et al. Disentangling oncogenic amplicons in esophageal adenocarcinoma. Nat Commun (2024); organoid line derived in Li X et al. Organoid cultures recapitulate esophageal adenocarcinoma heterogeneity... Nat Commun (2018), doi 10.1038/s41467-018-05190-9 (bulk and M-FISH only)',
    found_via='citation: forward of 10.1038/s41588-019-0399-6', tier='1',
    system=f('organoid', 'Organoids from passage 4 and passage 15 were frozen in Recovery Cell Culture Freezing Medium (Thermo #12648010) and processed at BCCRC as described', U['ng_pmc'] + ' [Methods, DLP+ library preparation]'),
    tissue=f('oesophagus, oesophageal adenocarcinoma', 'To characterize the clonal shifts from the primary biopsy to the organoid across passages 4 and 15 in CAM277, we carried out bulk short-read sequencing of the normal squamous, tumor, and organoids and DLP+ single-cell sequencing at two time points', U['ng_pmc'] + ' [Results, single-cell section]'),
    technology=f('DLP+', 'A single-cell DNA sequenced DLP+ library was generated for an organoid at 2 time points.', U['ng_pmc'] + ' [Results, cohort overview]'),
    cn_resolution=f('500 kb bins', 'Genomic regions are binned into 0.5Mbp bins.', U['ng_pmc'] + ' [Fig. 5 legend]'),
    n_timepoints=f('2', 'A single-cell DNA sequenced DLP+ library was generated for an organoid at 2 time points.', U['ng_pmc'] + ' [Results, cohort overview]'),
    timepoint_labels=f('passage 4;passage 15', 'Organoids from passage 4 and passage 15 were frozen in Recovery Cell Culture Freezing Medium', U['ng_pmc'] + ' [Methods, DLP+ library preparation]'),
    interval_days=nr(U['ng_pmc'] + ' [Methods; passage schedule not stated]'),
    interval_passages=f('11', 'derived: 15 - 4; inputs: Organoids from passage 4 and passage 15 were frozen in Recovery Cell Culture Freezing Medium', U['ng_pmc'] + ' [Methods, DLP+ library preparation]'),
    doubling_time_hours=nr(U['li_pmc'] + ' [Results; only a range across cultures is given]'),
    interval_divisions_est=('not_applicable', '', U['ng_pmc']),
    cells_per_timepoint_qc=f('354;580', 'A total of 354 cells for passage 4 and 580 cells for passage 15 were included in the analysis.', U['ng_pmc'] + ' [Fig. 5 legend, panel F]'),
    treatment=nr(U['ng_pmc'] + ' [Methods, organoid culture]'),
    ploidy_or_wgd=nr(U['ng_pmc']),
    lineage_structure=f('serial', 'Organoids from passage 4 and passage 15 were frozen in Recovery Cell Culture Freezing Medium', U['ng_pmc'] + ' [Methods, DLP+ library preparation]'),
    access=f('controlled', 'The raw sequencing data are available under restricted access due to data privacy laws for sensitive controlled genomic data', U['ng_pmc'] + ' [Data availability]'),
    accession=f('EGA:EGAD00001007785;EGA:EGAD00001006083', 'The sequencing data generated in this study have been submitted to the European Genome-phenome Archive (EGA; https://ega-archive.org/ ) under the accession numbers EGAD00001007785 and EGAD00001006083 respectively.', U['ng_pmc'] + ' [Data availability]'),
    licence=f('ICGC DACO data access agreement', 'access can be requested to the ICGC Data Access Compliance Office', U['ng_pmc'] + ' [Data availability]'),
    has_processed_cn_matrix=nr(U['ng_pmc'] + ' [Data availability; Source Data file not opened]'),
    seen_by_karst=f('no', 'not listed', INV),
    notes='Which of the two EGA datasets holds the DLP+ reads is not stated. Li 2018 gives an organoid doubling time range "ranging from 18 to 30 hours" across cultures, not for CAM277. "approximately 1000 cells were sequenced" (Methods) is the count before QC. has_processed_cn_matrix written not_reported because unknown has no quote; read as unknown. Use-tier guess V2 (tier 1, controlled).',
))

# ---------------------------------------------------------------- organoids-004 (Bolhaqueiro 2019, 16T clones)
rows.append(dict(
    row_id='organoids-004', data_set_name='monoclonal tumor PDO 16T lines (clones 1-3), scKaryo-seq at 3 and 24 weeks', unit_id='16T (clones 1, 2, 3)',
    doi_primary='10.1038/s41588-019-0399-6', doi_other='',
    papers='Bolhaqueiro ACF, Ponsioen B, Bakker B, et al. Ongoing chromosomal instability and karyotype evolution in human colorectal cancer organoids. Nat Genet 51:824-834 (2019)',
    found_via='seed S10', tier='1',
    system=f('organoid', 'we generated three monoclonal tumor PDO 16T lines by seeding and clonal outgrowth of single cells (Fig. 6b ).', U['bol'] + ' [Results, In vitro karyotype evolution in tumor PDO 16T]'),
    tissue=f('colorectal cancer (tumor PDO, non-hypermutated)', 'The remaining five PDOs (9T, 14T, 16T, 18T and 31T; where ‘T’ indicates tumor) were classified as non-hypermutated', U['bol'] + ' [Results, first section]'),
    technology=f('scKaryo-seq', 'Heterogeneity and aneuploidy scores in tumor PDO 16T clones at two time points (weeks 3 and 24) as determined by scKaryo-Seq.', U['bol'] + ' [Supplementary Fig. 7 legend, panel c]'),
    cn_resolution=f('5000 kb bins', 'Each row represents a cell and the copy number state (5-Mb bins) is indicated in colors.', U['bol'] + ' [Fig. 6c legend]'),
    n_timepoints=f('2', 'genome-wide copy number plots of three clones derived from tumor PDO 16T at two time points (3 and 24 weeks after generation of the lines)', U['bol'] + ' [Fig. 6c legend]'),
    timepoint_labels=f('3 weeks;24 weeks', 'genome-wide copy number plots of three clones derived from tumor PDO 16T at two time points (3 and 24 weeks after generation of the lines)', U['bol'] + ' [Fig. 6c legend]'),
    interval_days=f('147', 'derived: (24 - 3) weeks * 7 days; inputs: at two time points (3 and 24 weeks after generation of the lines)', U['bol'] + ' [Fig. 6c legend]'),
    interval_passages=nr(U['bol'] + ' [Methods, organoid culture]'),
    doubling_time_hours=nr(U['bol'] + ' [Fig. 5a gives growth curves; no doubling time in text]'),
    interval_divisions_est=('not_applicable', '', U['bol']),
    cells_per_timepoint_qc=nr(U['bol'] + ' [Fig. 6c; counts not in text]'),
    treatment=nr(U['bol'] + ' [Methods]'),
    ploidy_or_wgd=nr(U['bol']),
    lineage_structure=f('branching', 'we generated three monoclonal tumor PDO 16T lines by seeding and clonal outgrowth of single cells (Fig. 6b ).', U['bol'] + ' [Results, In vitro karyotype evolution in tumor PDO 16T]'),
    access=f('open', 'The accession number for the single-cell and bulk whole-genome sequencing is PRJEB27084 (ENA repository).', U['bol'] + ' [Data availability]'),
    accession=f('ENA:PRJEB27084', 'The accession number for the single-cell and bulk whole-genome sequencing is PRJEB27084 (ENA repository).', U['bol'] + ' [Data availability]'),
    licence=nr(U['ena_bol']),
    has_processed_cn_matrix=nr(U['bol'] + ' [Data availability names sequencing reads only]'),
    seen_by_karst=f('no', 'not listed', INV),
    notes='Unit = 16T with three single-cell-derived clones (branching); B4 may split into three data sets. ENA run metadata (sample_title, no file opened) lists runs per sample: "P16 clone 1 t1" 96, "P16 clone 2 t1" 96, "P16 clone 3 t1" 48, each "t2" 24; runs may be cells before QC. Same paper: tumour PDO missegregation rates (rate source for B5, see log). has_processed_cn_matrix read as unknown. Use-tier guess V2 (tier 1, open raw reads only, needs CN calling).',
))

# ---------------------------------------------------------------- organoids-005 (Kester 2022)
rows.append(dict(
    row_id='organoids-005', data_set_name='APKS colon organoid parallel evolution (replicates 1-3), 12 time points', unit_id='APKS (replicate 1, 2, 3)',
    doi_primary='10.1016/j.xgen.2022.100096', doi_other='',
    papers='Kester L, de Barbanson B, et al., van Oudenaarden A. Integration of multiple lineage measurements from the same cell reconstructs parallel tumor evolution. Cell Genomics 2:100096 (2022)',
    found_via='seed S12; PM-T1; SRA-1org', tier='1',
    system=f('organoid', 'we used early-passage human-derived APKS colon organoid cultures in triplicates (hereafter referred to as replicate 1, replicate 2, and replicate 3).', U['kes_pmc'] + ' [Results, first section]'),
    tissue=f('colon; engineered APC/TP53/KRAS G12D/SMAD4 organoids (carcinoma-stage model)', 'APC −/− TP53 −/− KRAS G12D SMAD4 −/− (APKS) organoids morphologically and phenotypically resemble carcinoma-stage colorectal tumors and have pronounced CIN.', U['kes_pmc'] + ' [Introduction]'),
    technology=f('scWGS_other', 'single cells were harvested at regular intervals and processed for single-cell DNA sequencing using an NLA-III restriction enzyme-based technique', U['kes_pmc'] + ' [Results, CNV detection]'),
    cn_resolution=f('500 kb bins', 'After binning the mapped reads using 500 kb bins', U['kes_pmc'] + ' [Results, CNV detection]'),
    n_timepoints=f('12', 'single-cell DNA sequencing is performed at 12 time points to detect CNVs, SNVs, and viral lineage barcodes', U['kes_pmc'] + ' [Introduction, last paragraph]'),
    timepoint_labels=nr(U['kes_pmc'] + ' [Figure 2; labels not in text]'),
    interval_days=nr(U['kes_pmc'] + ' [Results; 26 weeks in total]'),
    interval_passages=nr(U['kes_pmc'] + ' [Results; 25 passages in total]'),
    doubling_time_hours=nr(U['kes_pmc'] + ' [Summary gives 100 generations over 6 months]'),
    interval_divisions_est=('not_applicable', '', U['kes_pmc']),
    cells_per_timepoint_qc=nr(U['kes_pmc'] + ' [Results; only a total of 1,641 cells is given]'),
    treatment=nr(U['kes_pmc'] + ' [Methods]'),
    ploidy_or_wgd=f('diploid (single-cell B-allele frequencies)', 'indicating the cells were diploid and not tetraploid', U['kes_pmc'] + ' [Results, CNV detection]'),
    lineage_structure=f('branching', 'we used early-passage human-derived APKS colon organoid cultures in triplicates', U['kes_pmc'] + ' [Results, first section]'),
    access=f('open', 'The accession numbers for the datasets reported in this study are available on SRA: Bio project id: PRJNA645018.', U['kes_pmc'] + ' [Data and code availability]'),
    accession=f('SRA:PRJNA645018', 'The accession numbers for the datasets reported in this study are available on SRA: Bio project id: PRJNA645018.', U['kes_pmc'] + ' [Data and code availability]'),
    licence=nr(U['sra_kes']),
    has_processed_cn_matrix=nr(U['kes_pmc'] + ' [Data and code availability names SRA reads only]'),
    seen_by_karst=f('yes', '| Kester (colon organoids, PRJNA645018) | **Descriptive only** (not development; closest to "checked only"). Not "never used" |', INV),
    notes='Seen by KARST (INVENTORY section 6). Total cells: "a total of 1,641 cells" after filtering; "a 26-week (25 passages) in vitro evolution period"; "over 100 generations, spanning 6 months". INVENTORY also names A3 and AP1 cultures in the same BioProject; the paper describes APKS only. Use-tier guess V3 (seen).',
))

# ---------------------------------------------------------------- organoids-006 (Karlsson 2023)
rows.append(dict(
    row_id='organoids-006', data_set_name='TP53-deficient human gastric organoid cultures, scRNA-seq at early, mid and late time points', unit_id='12 cultures (D1C1 ... D3C3; seven TP53-/-, two APC/TP53, three WT)',
    doi_primary='10.1038/s41586-023-06102-8', doi_other='10.1101/2022.04.09.487529',
    papers='Karlsson K, Przybilla MJ, Kotler E, et al., Curtis C. Deterministic evolution and stringent selection during preneoplasia. Nature 618:383-393 (2023)',
    found_via='seed S13; PM-T1; EP-T1 (preprint); ZEN-1', tier='2',
    system=f('organoid', 'WT and replicate TP53 –/– HGOs were sampled at multiple time points (early, about 100 days, orange; mid, about 320 days, blue; late, about 770 days, purple) and subjected to scRNA-seq.', U['kar_pmc'] + ' [Fig. 3a legend]'),
    tissue=f('stomach; human gastric organoids with engineered TP53 loss (preneoplasia model)', 'Here we model occult preneoplasia by biallelic inactivation of TP53 , a common early event in gastric cancer, in human gastric organoids.', U['kar_pmc'] + ' [Abstract]'),
    technology=f('scRNA_inferred', 'Arm-level CNAs were inferred from the scRNA-seq data using inferCNV ( Methods )', U['kar_pmc'] + ' [Results, barcoded subclones]'),
    cn_resolution=f('chromosome arm', 'Arm-level CNAs were inferred from the scRNA-seq data using inferCNV', U['kar_pmc'] + ' [Results, barcoded subclones]'),
    n_timepoints=f('3', 'sampled at multiple time points (early, about 100 days, orange; mid, about 320 days, blue; late, about 770 days, purple) and subjected to scRNA-seq', U['kar_pmc'] + ' [Fig. 3a legend]'),
    timepoint_labels=f('early (about day 100);mid (about day 320);late (about day 770)', 'sampled at multiple time points (early, about 100 days, orange; mid, about 320 days, blue; late, about 770 days, purple) and subjected to scRNA-seq', U['kar_pmc'] + ' [Fig. 3a legend]'),
    interval_days=f('220;450', 'derived: 320 - 100; 770 - 320; inputs: early, about 100 days, orange; mid, about 320 days, blue; late, about 770 days, purple', U['kar_pmc'] + ' [Fig. 3a legend]'),
    interval_passages=nr(U['kar_pmc'] + ' [Methods]'),
    doubling_time_hours=nr(U['kar_pmc']),
    interval_divisions_est=('not_applicable', '', U['kar_pmc']),
    cells_per_timepoint_qc=nr(U['kar_pmc'] + ' [Results; only a total over 12 cultures is given]'),
    treatment=nr(U['kar_pmc'] + ' [genetic TP53 knockout; no drug]'),
    ploidy_or_wgd=nr(U['kar_pmc']),
    lineage_structure=f('branching', 'Five TP53 –/– (D1C1, D1C3, D2C1, D2C2, D2C3) and one TP53 –/– , APC –/– (D3C2) culture were transduced with ECB lentivirus between days 101 and 115 and evolved in parallel to the non-barcoded cultures for over 1 year.', U['kar_pmc'] + ' [Results, expressed cellular barcodes]'),
    access=f('open', 'Metadata and cellranger outputs are available at Zenodo (10.5281/zenodo.6401895).', U['kar_pmc'] + ' [Data availability]'),
    accession=f('Zenodo:10.5281/zenodo.6401895;dbGaP:phs003249.v1;BioProject:PRJNA838456', 'Metadata and cellranger outputs are available at Zenodo (10.5281/zenodo.6401895). Expressed cellular barcodes (ECB) sequencing data are available at bioProject ID ( PRJNA838456 ). Genomic sequencing and scRNA-seq data are available at dbGAP under accession no. phs003249.v1.', U['kar_pmc'] + ' [Data availability]'),
    licence=nr(U['zen_kar']),
    has_processed_cn_matrix=nr(U['kar_pmc'] + ' [Data availability names cellranger outputs, no CN table]'),
    seen_by_karst=f('yes', '| Curtis gastric organoids (phs003249, Numbat calls) | **Descriptive only** (pilot, nothing chosen) |', INV),
    notes='Seen by KARST (INVENTORY section 7). One row for 12 cultures; per-culture time points in Supplementary Table 2 (not read); B4 may split. Total "31,606 cells for analysis following quality control" over 12 cultures. scDNA-seq used only as a check (Supplementary Fig. 19). Preprint DOI from Europe PMC PPR480175. Use-tier guess V3 (tier 2, seen).',
))

# ---------------------------------------------------------------- organoids-007 (occult polyclonality, PDO-1)
rows.append(dict(
    row_id='organoids-007', data_set_name='PDAC PDO-1, scRNA-seq at early (passage 4) and late (+10 passages)', unit_id='PDO-1',
    doi_primary='10.1038/s41467-022-31376-3', doi_other='',
    papers='Occult polyclonality of preclinical pancreatic cancer models drives in vitro evolution. Nat Commun (2022), PMID 35752636',
    found_via='PM-T1; PM-T2; GEO-1org; GEO-2org', tier='2',
    system=f('organoid', 'Organoids were expanded and grown up to passage 4 (PDO early), at which point there were a sufficient number of cells in culture to be processed for single cell sequencing', U['occ_pmc'] + ' [Methods, Organoid generation]'),
    tissue=f('pancreas, pancreatic ductal adenocarcinoma (EUS-FNA biopsy)', 'An EUS-FNA biopsy procedure was conducted and confirmation of pancreatic ductal adenocarcinoma present in biopsy-obtained tissue specimens was provided by a pathologist.', U['occ_pmc'] + ' [Methods, Sample acquisition for organoid generation]'),
    technology=f('scRNA_inferred', 'we inferred copy number aberrations from the scRNA-seq data using the inferCNV package', U['occ_pmc'] + ' [Results, Patient-derived organoids evolve with time]'),
    cn_resolution=nr(U['occ_pmc'] + ' [Fig. 6d]'),
    n_timepoints=f('2', 'we generated scRNA-seq profiles on a PDAC PDO at two timepoints, “early” and “late”, separated by 10 passages.', U['occ_pmc'] + ' [Results, Patient-derived organoids evolve with time]'),
    timepoint_labels=f('PDO early (passage 4);PDO late (passage 4 + 10)', 'Organoids were expanded and grown up to passage 4 (PDO early) | After an additional 10 passages, PDO cells were harvested for single cell sequencing to be compared as “PDO late” in this study.', U['occ_pmc'] + ' [Methods, Organoid generation]'),
    interval_days=nr(U['occ_pmc'] + ' [Methods, Organoid generation]'),
    interval_passages=f('10', 'After an additional 10 passages, PDO cells were harvested for single cell sequencing to be compared as “PDO late” in this study.', U['occ_pmc'] + ' [Methods, Organoid generation]'),
    doubling_time_hours=nr(U['occ_pmc']),
    interval_divisions_est=('not_applicable', '', U['occ_pmc']),
    cells_per_timepoint_qc=nr(U['occ_pmc'] + ' [Results and Methods]'),
    treatment=nr(U['occ_pmc'] + ' [Methods]'),
    ploidy_or_wgd=nr(U['occ_pmc']),
    lineage_structure=f('serial', 'After an additional 10 passages, PDO cells were harvested for single cell sequencing', U['occ_pmc'] + ' [Methods, Organoid generation]'),
    access=f('open', 'The scRNAseq and scATACseq datasets generated in this study have been deposited in the Gene Expression Omnibus repository under accession code GSE173339 . These datasets are publicly available.', U['occ_pmc'] + ' [Data availability]'),
    accession=f('GEO:GSE173339', '!Sample_title = PDO-1 early | !Sample_title = PDO-1 late', U['geo_occ'] + ' [sample list]'),
    licence=nr(U['geo_occ']),
    has_processed_cn_matrix=f('no', '!Series_supplementary_file = ftp://ftp.ncbi.nlm.nih.gov/geo/series/GSE173nnn/GSE173339/suppl/GSE173339_RAW.tar', U['geo_occ'] + ' [file list; no file opened]'),
    seen_by_karst=f('no', 'not listed', INV),
    notes='Single-cell CNV (10x, ENA PRJEB44785) covers cell lines only, not the PDO (ENA run metadata sample titles). Cell lines of the same paper (Panc-1 2D vs 3D, MiaPaCa2 from three labs) are for the cell_lines stream. Use-tier guess V3 (tier 2).',
))

# ---------------------------------------------------------------- organoids-008 (prostate P20-11 PDO)
rows.append(dict(
    row_id='organoids-008', data_set_name='P20-11 prostate cancer PDO, scRNA-seq after 3 and 21 days with or without androgens', unit_id='P20-11 PDO',
    doi_primary='10.64898/2026.01.05.697006', doi_other='',
    papers='A modular patient-derived organoid-xenograft platform reveals molecular and clinical trajectories of prostate cancer progression. bioRxiv (2026), Europe PMC PPR1229178',
    found_via='EP-T1; EP-T2; ZEN-1', tier='2',
    system=f('organoid', 'we took advantage of our remaining P20-11 PDO vials (i.e., established directly from the patients’ sample) and performed scRNA-seq with MULTI-seq sample multiplexing ( 34 ) at two time points and in the presence or absence of androgens', U['pdx_epmc'] + ' [Results, longitudinal scRNA-seq]'),
    tissue=f('prostate, advanced prostate cancer', 'we report the establishment of serially transplantable xenografts series derived from two advanced PCa PDO lines', U['pdx_epmc'] + ' [Abstract]'),
    technology=f('scRNA_inferred', 'Single-cell gene expression libraries were prepared according to the Chromium Next GEM Single Cell 3’ v3.1 Dual Index User Guide (10x Genomics, Revision B).', U['pdx_epmc'] + ' [Methods, Library preparation]'),
    cn_resolution=nr(U['pdx_epmc'] + ' [no CN inferred from scRNA in the paper]'),
    n_timepoints=f('2', 'performed scRNA-seq with MULTI-seq sample multiplexing ( 34 ) at two time points and in the presence or absence of androgens', U['pdx_epmc'] + ' [Results, longitudinal scRNA-seq]'),
    timepoint_labels=f('day 3;day 21', 'While no transcriptomic shift between the two conditions was observed after 3 days ( Figure 4b , top panel), a clear separation occurred after 21 days in culture', U['pdx_epmc'] + ' [Results, longitudinal scRNA-seq]'),
    interval_days=f('18', 'derived: 21 - 3; inputs: Optimized clustering analysis identified five cell clusters at day 3 (short-term: clusters S1-5) and six cell clusters at day 21', U['pdx_epmc'] + ' [Results, longitudinal scRNA-seq]'),
    interval_passages=nr(U['pdx_epmc']),
    doubling_time_hours=nr(U['pdx_epmc']),
    interval_divisions_est=('not_applicable', '', U['pdx_epmc']),
    cells_per_timepoint_qc=nr(U['pdx_epmc'] + ' [Results and Methods]'),
    treatment=f('mixed', 'performed scRNA-seq with MULTI-seq sample multiplexing ( 34 ) at two time points and in the presence or absence of androgens', U['pdx_epmc'] + ' [Results, longitudinal scRNA-seq]'),
    ploidy_or_wgd=nr(U['pdx_epmc']),
    lineage_structure=f('branching', 'at two time points and in the presence or absence of androgens', U['pdx_epmc'] + ' [Results, longitudinal scRNA-seq]'),
    access=f('open', 'access_right: open; license: cc-by-4.0', 'https://zenodo.org/api/records/21456493 [record metadata]'),
    accession=f('Zenodo:10.5281/zenodo.21456493', 'sce_obj_P20.11_PDO_3days_260916_14h23.rds | sce_obj_P20.11_PDO_21days_260916_14h27.rds', U['zen_pdx'] + ' [file list; no file opened]'),
    licence=f('CC BY 4.0', "license: {'id': 'cc-by-4.0'}", 'https://zenodo.org/api/records/21456493 [record metadata]'),
    has_processed_cn_matrix=f('unknown', 'P20.11_CNA_Matrix.txt', U['zen_pdx'] + ' [file list; file not opened; whether it is per cell is not stated]'),
    seen_by_karst=f('no', 'not listed', INV),
    notes='Arms: DHT 1 nM and DHT 0 nM (as_stated "presence or absence of androgens"). Xenograft series PDOX and re-cultured PDOXO of the same preprint belong to the pdx stream (shared_papers.tsv). Zenodo files are processed scRNA objects (rds); raw-read accession not found in the text read. Preprint; peer-reviewed version not found. Use-tier guess V3 (tier 2).',
))

FIELDS = ['system', 'tissue', 'technology', 'cn_resolution', 'n_timepoints', 'timepoint_labels', 'interval_days',
          'interval_passages', 'interval_divisions_est', 'doubling_time_hours', 'cells_per_timepoint_qc', 'treatment',
          'ploidy_or_wgd', 'lineage_structure', 'access', 'accession', 'licence', 'has_processed_cn_matrix', 'seen_by_karst']

with open(OUT, 'w', newline='') as fh:
    w = csv.writer(fh, delimiter='\t', lineterminator='\n', quoting=csv.QUOTE_MINIMAL)
    w.writerow(HEADER)
    for r in rows:
        out = {k: '' for k in HEADER}
        for k in ['row_id', 'data_set_name', 'unit_id', 'doi_primary', 'doi_other', 'papers', 'found_via', 'tier', 'notes']:
            out[k] = r.get(k, '')
        out['stream'] = 'organoids'
        out['use_tier'] = ''
        out['b3_status'] = ''
        for fld in FIELDS:
            v, q, l = r[fld]
            assert len(q) <= 300 or q.startswith('derived:') or ' | ' in q, (r['row_id'], fld, len(q))
            out[fld], out[fld + '_quote'], out[fld + '_link'] = v, q, l
        assert set(out) == set(HEADER)
        w.writerow([out[k].replace('\t', ' ').replace('\n', ' ') for k in HEADER])
print('rows', len(rows))
