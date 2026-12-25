# Builds survey/raw/pdx.tsv (columns exactly as survey/EXTRACTION.tsv)
import csv,sys
STUDY='/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433'
cols=open(STUDY+'/survey/EXTRACTION.tsv').readline().rstrip('\n').split('\t')
assert len(cols)==69
INV='dev/realdata_provenance_20261205/INVENTORY.md'
PROT='survey/PROTOCOL.md'
# links
SAL='https://doi.org/10.1038/s41586-021-03648-3'
SALPMC='https://pmc.ncbi.nlm.nih.gov/articles/PMC8396073/'
SALEGA='https://ega-archive.org/studies/EGAS00001004448'
SALEGAS='https://metadata.ega-archive.org/studies/EGAS00001004448/samples'
FUN='https://doi.org/10.1038/s41586-022-05249-0'
FUNPMC='https://pmc.ncbi.nlm.nih.gov/articles/PMC9712114/'
FUNST3='https://static-content.springer.com/esm/art%3A10.1038%2Fs41586-022-05249-0/MediaObjects/41586_2022_5249_MOESM7_ESM.txt'
FUNEGAS='https://metadata.ega-archive.org/studies/EGAS00001006343/samples'
FUNZEN='https://zenodo.org/records/6998936'
FUNZENAPI='https://zenodo.org/api/records/6998936'
ZAHN='https://doi.org/10.1038/nmeth.4140'
ZAHNPM='https://pubmed.ncbi.nlm.nih.gov/28068316/'
ZAHNEGAS='https://metadata.ega-archive.org/studies/EGAS00001002170/samples'
LAKSEGAS='https://metadata.ega-archive.org/studies/EGAS00001003190/samples'
ISC='https://doi.org/10.1016/j.isci.2026.118229'
ISCPMC='https://pmc.ncbi.nlm.nih.gov/articles/PMC13832395/'
ISCZENAPI='https://zenodo.org/api/records/17635056'
ISCEGAS='https://metadata.ega-archive.org/studies/EGAS50000001515/samples'
KAB='https://doi.org/10.1186/s13059-024-03318-3'
KABEGAS='https://metadata.ega-archive.org/studies/EGAS00001007242/samples'
CXEGAS='https://metadata.ega-archive.org/studies/EGAS50000002035/samples'
GEO1='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE116237'
GEO1S='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE116237&targ=gsm&form=text&view=brief'
RAM='https://doi.org/10.1016/j.cell.2018.06.025'
RAMPM='https://pubmed.ncbi.nlm.nih.gov/30017245/'
XUE='https://doi.org/10.1038/nm.4369'
XUEPMC='https://pmc.ncbi.nlm.nih.gov/articles/PMC5696266/'
FRA='https://doi.org/10.1038/s41586-024-07690-9'
FRAPMC='https://pmc.ncbi.nlm.nih.gov/articles/PMC11925205/'
GEO2='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE247691'
GEO2S='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE247691&targ=gsm&form=text&view=brief'
COS='https://doi.org/10.1038/s41467-025-61222-1'
COSPMC='https://pmc.ncbi.nlm.nih.gov/articles/PMC12205070/'
COSEGA='https://ega-archive.org/studies/EGAS50000000582'
COSEGAM='https://metadata.ega-archive.org/studies/EGAS50000000582'
NR='not_reported'
T1RULE='| 1 | Single-cell DNA copy number, genome-wide, per cell | DLP, DLP+, ACT, 10x Chromium single-cell CNV, scKaryo-seq'
rows=[]
def row(**kw):
    r={c:'' for c in cols}
    for k,v in kw.items():
        if k in r and not isinstance(v,tuple): r[k]=v
        elif isinstance(v,tuple):
            assert k in r, k
            r[k]=v[0]; r[k+'_quote']=v[1]; r[k+'_link']=v[2]
        else: raise KeyError(k)
    for c in cols:
        if c.endswith('_quote') or c.endswith('_link'): continue
        if c+'_quote' in r and r[c]=='' : raise ValueError('missing '+c+' in '+kw['row_id'])
    rows.append(r)

SALQ_SERIES='We generated serial scWGS samples from one Her2 positive (HER2+SA532) and three TNBC (TNBC-SA609, TNBC-SA1035, TNBC-SA535), sampled over 927, 619, 381 and 353 days, respectively'
SALQ_PASS='HER+SA532 and TNBC-SA609 PDX were passaged upto 10 generations and scDNAseq was carried out at each timepoint. The other three untreated and treated PDX timeseries were generated in the same way for 4-5 passages.'
SALQ_TECH='sequencing >129,500 whole genomes from single cells over interval passaging (scWGS DLP+ method'
SALQ_MED='yielding a median of 303 high quality genomes per sample (9,970 total) for downstream analysis'
SALQ_DATA='Raw sequencing data for DLP+ and 10x scRNASeq is available from the European Genome-Phenome archive at: [ https://ega-archive.org/studies/EGAS00001004448 ].'
SALQ_CIS='Cisplatin (Accord DIN: 02355183) was administered intraperitoneally (IP) at 2 mg kg −1 every third day for 8 doses maximum (Q3Dx8)'
SALQ_HOL='we tested the impact of lifting the drug selective pressure at each timepoint, with drug holiday replicate transplants'
SALQ_LINES='TNBC-SA609 PDX was processed to establish 5 independent lines to explore the biological and technical replicate tumours as well as treatment series.'
TNBCQ='three TNBC (TNBC-SA609, TNBC-SA1035, TNBC-SA535)'
common_sal=dict(stream='pdx',doi_primary='10.1038/s41586-021-03648-3',tier='1',use_tier='',b3_status='',
  system=('PDX','We generated serial scWGS samples from one Her2 positive (HER2+SA532) and three TNBC (TNBC-SA609, TNBC-SA1035, TNBC-SA535)',SALPMC),
  technology=('DLP+',SALQ_TECH,SALPMC),
  cn_resolution=(NR,'',SALPMC+' (Methods; Supplementary Information not opened)'),
  doubling_time_hours=(NR,'',SALPMC+' (Methods)'),
  interval_divisions_est=('not_applicable','',SALPMC+' (doubling time not reported)'),
  access=('controlled',SALQ_DATA,SALPMC+' (Data Availability)'),
  licence=('EGA data access agreement (DAC); terms not quoted','',SALEGA),
  has_processed_cn_matrix=('no',SALQ_DATA,SALPMC+' (Data Availability)'),
)
def salrow(rid,unit,name,tissue_q,ntp,labels,lab_q,days_v,days_q,cells,cells_q,cells_l,treat,treat_q,lin,lin_q,ega,inv_line,notes,others,papers,acc_extra=''):
    d=dict(common_sal)
    d.update(row_id=rid,data_set_name=name,unit_id=unit,doi_other=others,papers=papers,found_via='seed S01; PM-T1 #6; EGA-q1/q5/q6 (EGAS00001004448)',notes=notes,
      tissue=tissue_q, n_timepoints=(str(ntp),'derived: count of distinct passage labels '+unit+'X<n> in EGA sample metadata; inputs: '+lab_q,SALEGAS),
      timepoint_labels=(labels,'derived: passage labels from EGA sample titles; inputs: '+lab_q,SALEGAS),
      interval_days=days_v if isinstance(days_v,tuple) else (days_v,days_q,SALPMC),
      interval_passages=('1 (between consecutive serial passages; '+str(ntp-1)+' intervals)',SALQ_PASS,SALPMC),
      cells_per_timepoint_qc=(cells,cells_q,cells_l),
      treatment=(treat,treat_q,SALPMC), ploidy_or_wgd=(NR,'',SALPMC+' (results on PDX series)'),
      lineage_structure=(lin,lin_q,SALPMC),
      accession=('EGA:EGAS00001004448'+acc_extra,SALQ_DATA,SALPMC+' (Data Availability)'),
      seen_by_karst=('yes',inv_line,INV))
    row(**d)

salrow('pdx-001','SA609','TNBC-SA609 PDX transplant series (untreated Lines 1-2, cisplatin-treated and drug-holiday lines)',
  ('triple-negative breast cancer (TNBC), patient-derived xenograft',TNBCQ,SALPMC),10,'X1;X2;X3;X4;X5;X6;X7;X8;X9;X10',"'SA609X5XB03223 un-rx' (sample titles carry SA609X1 to SA609X10)",
  ('not_reported (total span 619 days over the series)', SALQ_SERIES, SALPMC),'',
  'not_reported (basis: range over all four PDX series: median 303 high-quality genomes per sample)',SALQ_MED,SALPMC,
  'mixed',SALQ_CIS+' ... '+SALQ_HOL,'branching',SALQ_LINES,'',
  '| Salehi SA609 | **Used in development** (a "development line", 2026-11-19) |',
  'Seen unit (V3). Five transplant lineages with untreated, cisplatin (UT..UTTTT) and holiday (UTU..) arms; per-passage intervals in days not in text. Also in: Laks 2019 (EGAS00001003190: SA609X3-X7 libraries), Funnell 2022 (EGAS00001006343, Zenodo 6998936 lists SA609 with 6033 HQ cells), Kabeer 2024 (10x scRNA X3-X7, EGAS00001007242), iScience 2026 (Pt5-SA609 metastasis), EGAS50000002035 (cisplatin UUUTTU etc. DLP). Time point = a different mouse at the next passage.',
  '10.1016/j.cell.2019.10.026;10.1038/s41586-022-05249-0;10.1186/s13059-024-03318-3;10.1038/s41467-024-52544-7;10.1016/j.isci.2026.118229;10.1101/2020.05.08.081349',
  'Salehi 2021 Nature; Laks 2019 Cell; Funnell 2022 Nature; Kabeer 2024 Genome Biol; Weiner 2024 Nat Commun (PERT); iScience 2026 (Pt5-SA609); ECO-K 2026 and active-mutational-process preprint 2025 (reanalyses)',
  ';EGA:EGAS00001006343;EGA:EGAS00001007242;EGA:EGAS50000002035')
salrow('pdx-002','SA1035','TNBC-SA1035 PDX series (untreated, cisplatin, holiday)',
  ('triple-negative breast cancer (TNBC), patient-derived xenograft',TNBCQ,SALPMC),5,'X4;X5;X6;X7;X8',"'SA1035X4XB02879' ... 'SA1035X8XB03425'",
  ('not_reported (total span 381 days)',SALQ_SERIES,SALPMC),'',
  '2015 cells over the untreated series (basis: total, not per time point)','Heatmap representation of copy number profiles of 2,015 cells from TNBC-SA1035',SALPMC+' (Extended Data Fig. 4a)',
  'mixed',SALQ_CIS+' ... '+SALQ_HOL,'branching',SALQ_HOL,'',
  '| Salehi SA1035 | **Used in development** (confirmation line, then spent) |',
  'Seen unit (V3). Also 10x scRNA X4-X8 in Funnell 2022 / Kabeer 2024 EGA.',
  '10.1038/s41586-022-05249-0;10.1186/s13059-024-03318-3','Salehi 2021 Nature; Funnell 2022 Nature (10x only); Kabeer 2024 Genome Biol',';EGA:EGAS00001007242')
salrow('pdx-003','SA535','TNBC-SA535 PDX series (untreated, cisplatin, holiday; later CX-5461 and metastasis series)',
  ('triple-negative breast cancer (TNBC), patient-derived xenograft',TNBCQ,SALPMC),7,'X4;X5;X6;X7;X8;X9;X10',"'SA535X4XB09109' ... 'SA535X10XB03693'",
  ('not_reported (total span 353 days)',SALQ_SERIES,SALPMC),'',
  '1549 cells (basis: total, not per time point)','Analogous to a-c but for TNBC+SA535 ( n =1,549 cells; reference Clone C)',SALPMC+' (Extended Data Fig. 4d-f)',
  'mixed',SALQ_CIS+' ... '+SALQ_HOL,'branching',SALQ_HOL,'',
  '| Salehi SA535 | **Used in development** (confirmation line, then spent) |',
  'Seen unit (V3). Passage labels X4-X10 pooled over Salehi/Kabeer EGA titles. Extra arms with the same unit: iScience 2026 Pt2-SA535 primary and metastasis X4-X7 (EGAS50000001515, Zenodo 17635056); CX-5461 series X7-X9 (EGAS50000002035, e.g. SA535X9XB03703 UTTTTT).',
  '10.1186/s13059-024-03318-3;10.1016/j.isci.2026.118229','Salehi 2021; Kabeer 2024; iScience 2026 (Pt2-SA535); EGAS50000002035 study (paper not identified)',';EGA:EGAS00001007242;EGA:EGAS50000001515;EGA:EGAS50000002035')
salrow('pdx-004','SA532','HER2+SA532 PDX untreated series',
  ('HER2-positive breast cancer, patient-derived xenograft','one Her2 positive (HER2+SA532)',SALPMC),10,'X1;X2;X3;X4;X5;X6;X7;X8;X9;X10',"'Late passage SA532' ; 'SA532X10 repeat (digested cells)' ; 'SA532X2XB00147'",
  ('not_reported (total span 927 days)',SALQ_SERIES,SALPMC),'',
  '2193 cells (basis: total, not per time point)','Analogous to a-c but for HER2+SA532 ( n =2,193 cells; reference Clone A)',SALPMC+' (Extended Data Fig. 4g-i)',
  'untreated','HER+SA532 and TNBC-SA609 PDX were passaged upto 10 generations and scDNAseq was carried out at each timepoint.','serial',SALQ_PASS,'',
  '| Salehi SA532 | **Used in development** (confirmation line, then spent) |',
  'Seen unit (V3). Lineage taken as serial (no treatment arm stated for SA532); B3 to confirm.','10.1016/j.cell.2019.10.026','Salehi 2021; Laks 2019 (SA532X2/X4/X8 libraries)','')

# pdx-005 SA501
row(row_id='pdx-005',stream='pdx',data_set_name='TNBC xenograft SA501 serial passages (DLP, DLP+)',unit_id='SA501',
  doi_primary='10.1038/s41586-022-05249-0',doi_other='10.1038/nmeth.4140;10.1016/j.cell.2019.10.026',
  papers='Zahn 2017 Nat Methods (X3, X4); Laks 2019 Cell (DLP+ libraries X2, X5, X6, X11); Funnell 2022 Nature (adds X15; processed CN on Zenodo)',
  found_via='seed S04; PM-T1 #20 (Zahn 2017); EGA-q1/q4/q5 (EGAS00001002170, EGAS00001003190, EGAS00001006343)',tier='1',use_tier='',b3_status='',
  notes='Primary paper set to Funnell 2022 (processed open data). Time points pooled from three EGA studies; some may be separate transplant lines (sample suffixes A/B). Per-time-point QC counts are in Funnell ST2 (per-cell table, not opened). Not in INVENTORY.',
  system=('PDX','Triple negative breast cancer patient-derived xenograft SA501 passage 15',FUNEGAS),
  tissue=('triple-negative breast cancer (TNBC), patient-derived xenograft','Triple negative breast cancer patient-derived xenograft SA501 passage 2',FUNEGAS),
  technology=('DLP+','total (and allele-specific) copy number profiles for DLP+ data',FUNPMC+' (Data availability)'),
  cn_resolution=(NR,'',FUNPMC+' (Methods)'),
  n_timepoints=('7','derived: distinct passages; inputs: EGAS00001002170 subjects SA501X3F, SA501X4F | EGAS00001006343 descriptions SA501 passage 2, 5, 6, 11, 15',ZAHNEGAS+' ; '+FUNEGAS),
  timepoint_labels=('X2;X3;X4;X5;X6;X11;X15','derived: inputs: SA501X3F microfluidic DLP whole-genome library identified as one_cell | Triple negative breast cancer patient-derived xenograft SA501 passage 11',ZAHNEGAS+' ; '+FUNEGAS),
  interval_days=(NR,'',FUNPMC+' (Methods); '+ZAHN),
  interval_passages=('1;1;1;1;5;4','derived: differences of passage numbers X2,X3,X4,X5,X6,X11,X15; inputs: SA501X3F | SA501X4F | SA501 passage 2 | 5 | 6 | 11 | 15',ZAHNEGAS+' ; '+FUNEGAS),
  interval_divisions_est=('not_applicable','',FUNPMC),
  doubling_time_hours=(NR,'',FUNPMC),
  cells_per_timepoint_qc=('2473 high-quality cells over all Funnell passages (basis: total); X3: 296, X4: 298 libraries called one_cell before QC (Zahn)','Supplementary Table 3 | row SA501 | n_sequenced_cells 14551 | n_high_quality_cells 2473 | cell_type TNBC ; SA501X3F microfluidic DLP whole-genome library identified as one_cell (x296); SA501X4F ... one_cell (x298)',FUNST3+' ; '+ZAHNEGAS),
  treatment=('untreated','not_reported in text; no treatment named in sample descriptions: Triple negative breast cancer patient-derived xenograft SA501 passage 11',FUNEGAS),
  ploidy_or_wgd=(NR,'',FUNPMC),
  lineage_structure=('serial','from which we generated patient-derived xenografts (PDXs), passaged over a multi-year period using subcutaneous engraftment',FUNPMC),
  access=('open','Processed data including somatic mutation data for bulk WGS, total (and allele-specific) copy number profiles for DLP+ data and filtered count matrices for scRNA-seq data are available for download at https://zenodo.org/record/6998936 .',FUNPMC+' (Data availability)'),
  accession=('EGA:EGAS00001002170;EGA:EGAS00001003190;EGA:EGAS00001006343;Zenodo:10.5281/zenodo.6998936','previously published single-cell sequencing data used in this study are available at https://ega-archive.org/studies/EGAS00001004448 and https://ega-archive.org/studies/EGAS00001003190',FUNPMC+' (Data availability)'),
  licence=('CC-BY-4.0 (Zenodo processed data); EGA raw under DAC',"'license': {'id': 'cc-by-4.0'}",FUNZENAPI),
  has_processed_cn_matrix=('yes','total (and allele-specific) copy number profiles for DLP+ data ... are available for download at https://zenodo.org/record/6998936',FUNPMC+' (Data availability)'),
  seen_by_karst=('no','not listed',INV))
# pdx-006 SA604
row(row_id='pdx-006',stream='pdx',data_set_name='TNBC PDX SA604 serial passages (DLP+, 10x scRNA)',unit_id='SA604',
  doi_primary='10.1038/s41586-022-05249-0',doi_other='10.1016/j.cell.2019.10.026;10.1186/s13059-024-03318-3',
  papers='Funnell 2022 Nature; Laks 2019 Cell (SA604X6XB01979 libraries); Kabeer 2024 Genome Biol (10x X6-X8)',
  found_via='seed S04; seed S03; EGA-q1/q5 (EGAS00001006343)',tier='1',use_tier='',b3_status='',
  notes='DLP+ at X6, X7, X8; 10x scRNA at X6-X9 (tier 2 extra time point X9). Per-time-point QC counts only in per-cell ST2 (not opened). Not in INVENTORY.',
  system=('PDX','Triple negative breast cancer patient-derived xenograft SA604 passage 6',FUNEGAS),
  tissue=('triple-negative breast cancer (TNBC), patient-derived xenograft','Triple negative breast cancer patient-derived xenograft SA604 passage 7',FUNEGAS),
  technology=('DLP+','total (and allele-specific) copy number profiles for DLP+ data',FUNPMC+' (Data availability)'),
  cn_resolution=(NR,'',FUNPMC+' (Methods)'),
  n_timepoints=('3','derived: distinct DLP+ passages; inputs: SA604X6XB01972 A | SA604X7XB02089 A | SA604X8XB02204 A',FUNEGAS),
  timepoint_labels=('X6;X7;X8','Triple negative breast cancer patient-derived xenograft SA604 passage 6 ; passage 7 ; passage 8',FUNEGAS),
  interval_days=(NR,'',FUNPMC),
  interval_passages=('1;1','derived: 7-6, 8-7; inputs: SA604 passage 6 | passage 7 | passage 8',FUNEGAS),
  interval_divisions_est=('not_applicable','',FUNPMC),doubling_time_hours=(NR,'',FUNPMC),
  cells_per_timepoint_qc=('2139 high-quality cells over all passages (basis: total)','Supplementary Table 3 | row SA604 | n_sequenced_cells 6630 | n_high_quality_cells 2139 | cell_type TNBC',FUNST3),
  treatment=('untreated','no treatment named in sample descriptions: Triple negative breast cancer patient-derived xenograft SA604 passage 8',FUNEGAS),
  ploidy_or_wgd=(NR,'',FUNPMC),
  lineage_structure=('serial','from which we generated patient-derived xenografts (PDXs), passaged over a multi-year period using subcutaneous engraftment',FUNPMC),
  access=('open','total (and allele-specific) copy number profiles for DLP+ data ... are available for download at https://zenodo.org/record/6998936',FUNPMC+' (Data availability)'),
  accession=('EGA:EGAS00001006343;EGA:EGAS00001003190;Zenodo:10.5281/zenodo.6998936','Raw single-cell sequencing data generated for this study are available from https://ega-archive.org/studies/EGAS00001006343',FUNPMC+' (Data availability)'),
  licence=('CC-BY-4.0 (Zenodo processed data); EGA raw under DAC',"'license': {'id': 'cc-by-4.0'}",FUNZENAPI),
  has_processed_cn_matrix=('yes','total (and allele-specific) copy number profiles for DLP+ data ... are available for download at https://zenodo.org/record/6998936',FUNPMC+' (Data availability)'),
  seen_by_karst=('no','not listed',INV))
# pdx-007 SA919
ISCQ_CELLS='For Pt1-SA919, we analyzed 7 primary tumors and 7 metastasis samples from passages X3, X4, and X7 using scWGS DLP+, yielding a total of 7,074 high-quality single-cell genomes, with a median of 482 single cells per sample ( Table S5 ).'
row(row_id='pdx-007',stream='pdx',data_set_name='Pt1-SA919 TNBC PDX passages X3, X4, X7 (primary-site and metastasis samples; remix-and-retransplant arms)',unit_id='SA919 (Pt1)',
  doi_primary='10.1016/j.isci.2026.118229',doi_other='10.1101/2025.10.27.684911;10.1038/s41586-022-05249-0',
  papers='iScience 2026 (Aparicio lab; preprint bioRxiv 2025); Funnell 2022 (SA919 X7 library)',
  found_via='PM-T1 #33; EP-T1 #12; EGA-q4/q5 (EGAS50000001515)',tier='1',use_tier='',b3_status='',
  notes='Each passage has primary-site and metastasis samples from 3-4 transplant replicates; remix/retransplant arms branch from X7. Per-sample counts in Table S5 (not opened). Not in INVENTORY. Same paper has Pt2-SA535 (seen; noted in pdx-003).',
  system=('PDX','Using xenografts from nine neoadjuvant-naive triple-negative breast cancers',ISCPMC),
  tissue=('triple-negative breast cancer (TNBC), patient-derived xenograft (orthotopic, with spontaneous metastases)','Using xenografts from nine neoadjuvant-naive triple-negative breast cancers',ISCPMC),
  technology=('DLP+',ISCQ_CELLS,ISCPMC),
  cn_resolution=(NR,'',ISCPMC+' (STAR Methods)'),
  n_timepoints=('3',ISCQ_CELLS,ISCPMC),
  timepoint_labels=('X3;X4;X7',ISCQ_CELLS,ISCPMC),
  interval_days=(NR,'',ISCPMC+' (Figure 1, Table S1 not opened)'),
  interval_passages=('1;3','derived: 4-3, 7-4; inputs: '+ISCQ_CELLS,ISCPMC),
  interval_divisions_est=('not_applicable','',ISCPMC),doubling_time_hours=(NR,'',ISCPMC),
  cells_per_timepoint_qc=('not_reported per time point; 7074 high-quality cells in 14 samples, median 482 per sample (basis: total)',ISCQ_CELLS,ISCPMC),
  treatment=('untreated','Using xenografts from nine neoadjuvant-naive triple-negative breast cancers',ISCPMC),
  ploidy_or_wgd=(NR,'',ISCPMC),
  lineage_structure=('branching','followed by retransplantation at the orthotopic site and single-cell sequencing of the emergent primary and metastatic tumors',ISCPMC),
  access=('open','processed datasets derived from these data, including RNA-seq kallisto abundance files for primary and metastatic PDX samples and DLP+ HMMcopy reads and metrics, have been deposited at Zenodo and are publicly available',ISCPMC+' (Data and code availability)'),
  accession=('EGA:EGAS50000001515;EGA:EGAD50000002188;Zenodo:10.5281/zenodo.17635056','Raw DLP+ single-cell whole-genome sequencing data (BAM files) derived from human samples have been deposited at the European Genome-phenome Archive (EGA) as EGA: EGAS50000001515, EGAD50000002188). They are available upon request if access is granted.',ISCPMC),
  licence=('CC-BY-NC-ND-4.0 (Zenodo processed); EGA raw under DAC',"'license': {'id': 'cc-by-nc-nd-4.0'}",ISCZENAPI),
  has_processed_cn_matrix=('yes','For each sample, we provide HMMcopy reads files (per-bin read counts used for copy number inference) and HMMcopy metrics files',ISCZENAPI+' (record description; per-bin reads, not integer states: B4 to judge)'),
  seen_by_karst=('no','not listed',INV))
# pdx-008 MEL006
row(row_id='pdx-008',stream='pdx',data_set_name='Melanoma PDX MEL006 before and on BRAF/MEK inhibition (scDNA T0, T28; scRNA T0, T4, T28, Tres)',unit_id='MEL006',
  doi_primary='10.1016/j.cell.2018.06.025',doi_other='',papers='Rambow 2018 Cell',
  found_via='PM-T2sup #1 (supplementary scRNA query); GEO series metadata',tier='1',use_tier='',b3_status='',
  notes='Tier 1 at T0 and T28 (PicoPLEX scDNA); scRNA (Smart-seq2) adds T4 and Tres (57 d). Time points are different mice of one cohort. <100 cells per time point (small). seen_by_karst unknown: melanoma matches an INVENTORY tissue whose source is not given.',
  system=('PDX','tissue: tumor (PDX MEL006)',GEO1S),
  tissue=('BRAF V600E melanoma, patient-derived xenograft','tissue: tumor (PDX MEL006) ... genotype: BRAFmut (V600E)',GEO1S),
  technology=('scWGS_other','the single cells’ DNA was purified and amplified using Picoplex (Rubicon R30050)',GEO1S),
  cn_resolution=('500 kb bins','LogR values were calculated for genomic bins of 500,000 uniquely mappable positions',GEO1S),
  n_timepoints=('2','We performed single cell RNA and single cell DNA sequencing from a PDX melanoma model before and on treatment (BRAF&MEK inhibitors).',GEO1),
  timepoint_labels=('before treatment (T0);28d on treatment (T28)','age: before treatment ... age: 28d on treatment',GEO1S+' (scDNA samples: Sample_molecule_ch1 = genomic DNA, e.g. MEL06_T28_1c)'),
  interval_days=('28','age: 28d on treatment',GEO1S),
  interval_passages=(NR,'',GEO1S+' (no passage numbers given; both time points are tumours of one PDX MEL006 cohort)'),
  interval_divisions_est=('not_applicable','',RAMPM),doubling_time_hours=(NR,'',RAMPM),
  cells_per_timepoint_qc=('97;84-87 (basis: before_qc; GEO scDNA samples: 97 before treatment, 87 at 28 d)','derived: count of GEO samples with library strategy OTHER (genomic DNA) by age; inputs: age: before treatment (97) | age: 28d on treatment (87)',GEO1S),
  treatment=('treated','Mice with tumors reaching 1000 mm³ were started on the BRAF-MEK combination via daily oral gavage ... BRAF inhibitor dabrafenib (Tafinlar capsules) and MEK inhibitor trametinib (MCE)',GEO1S),
  ploidy_or_wgd=(NR,'',RAMPM),
  lineage_structure=('serial','We performed single cell RNA and single cell DNA sequencing from a PDX melanoma model before and on treatment (BRAF&MEK inhibitors).',GEO1),
  access=('open','tab-delimited matrix containing normalised, GC corrected read counts per bin',GEO1S+' (Sample_data_processing of scDNA samples; GEO public)'),
  accession=('GEO:GSE116237','!Series_title = Towards minimal residual disease-directed therapy in melanoma ... !Series_pubmed_id = 30017245',GEO1),
  licence=(NR,'',GEO1),
  has_processed_cn_matrix=('yes','tab-delimited matrix containing normalised, GC corrected read counts per bin',GEO1S+' (binned logR-type values, not integer copy number; file not opened)'),
  seen_by_karst=('unknown','| Melanoma (5) | **Used in development**, at candidate level only | 2026-11-20 | same |',INV))
# fix cells value typo
rows[-1]['cells_per_timepoint_qc']='97;87 (basis: before_qc; GEO scDNA samples per time point)'
# pdx-009 Xue PDX1D
row(row_id='pdx-009',stream='pdx',data_set_name='PDX1D parental and ERK-inhibitor-resistant (EiR) tumour pair',unit_id='PDX1D',
  doi_primary='10.1038/nm.4369',doi_other='',papers='Xue 2017 Nat Med',found_via='PM-T1 #9',tier='1',use_tier='',b3_status='',
  notes='69 cells over both time points (small). Raw-read deposit not stated ("supplemental files"). Tissue of PDX1D (lung cancer or melanoma set) is in Table 1, not in text; seen_by_karst unknown because melanoma is possible.',
  system=('PDX','we performed bulk and single-cell sequencing in a parental and EiR tumor pair derived from PDX1D',XUEPMC),
  tissue=(NR+' (BRAF V600E tumour; lung cancer or melanoma PDX set)','this treatment inhibited tumor growth in 11/11-lung cancer and melanoma PDX',XUEPMC),
  technology=('scWGS_other','CN assessment of single cells was performed using the Ginkgo5 pipeline 20 ( http://qb.cshl.edu/ginkgo ) using the following settings: variable bin size of 250 kb',XUEPMC),
  cn_resolution=('250 kb bins','variable bin size of 250 kb',XUEPMC),
  n_timepoints=('2','Copy number (CN) profiles of 69 single cells derived from parental (Par) and ERK inhibitor-resistant (EiR) PDX-1D tumors.',XUEPMC),
  timepoint_labels=('Par;EiR','Copy number (CN) profiles of 69 single cells derived from parental (Par) and ERK inhibitor-resistant (EiR) PDX-1D tumors.',XUEPMC),
  interval_days=(NR,'',XUEPMC),
  interval_passages=(NR,'',XUEPMC+' (The tumors that grew on ERKi treatment had diminished sensitivity to this drug in subsequent passages)'),
  interval_divisions_est=('not_applicable','',XUEPMC),doubling_time_hours=(NR,'',XUEPMC),
  cells_per_timepoint_qc=('69 cells over both time points (basis: total)','Copy number (CN) profiles of 69 single cells derived from parental (Par) and ERK inhibitor-resistant (EiR) PDX-1D tumors.',XUEPMC),
  treatment=('treated','The tumors that grew on ERKi treatment had diminished sensitivity to this drug in subsequent passages',XUEPMC),
  ploidy_or_wgd=(NR,'',XUEPMC),
  lineage_structure=('serial','we performed bulk and single-cell sequencing in a parental and EiR tumor pair derived from PDX1D',XUEPMC),
  access=('open','The sequencing data generated in this project are available as supplemental files .',XUEPMC+' (Data availability)'),
  accession=(NR,'The sequencing data generated in this project are available as supplemental files .',XUEPMC),
  licence=(NR,'',XUEPMC),
  has_processed_cn_matrix=('unknown','The sequencing data generated in this project are available as supplemental files .',XUEPMC),
  seen_by_karst=('unknown','| Melanoma (5) | **Used in development**, at candidate level only | 2026-11-20 | same |',INV))
# pdx-010 HGSOC PDX 66799
row(row_id='pdx-010',stream='pdx',data_set_name='BRCA2-mutant HGSOC PDX 66799 talazoparib resistance series (R1, R3) and persistence cohort',unit_id='66799',
  doi_primary='10.1038/s41586-024-07690-9',doi_other='',papers='França 2024 Nature (Yanai lab)',
  found_via='shared_papers.tsv (cell_lines stream); full text read',tier='2',use_tier='',b3_status='',
  notes='scRNA (10x) of vehicle V1/V2, resistant passage 1 (R1.1, R1.2) and passage 3 (R3.1, R3.2, R3.V); inferred CNAs shown in ED Fig. 9g. Persistence cohort (doses, same time) not counted. seen_by_karst unknown: ovarian tissue matches INVENTORY Ovarian (13) without source.',
  system=('PDX','we used a previously characterized BRCA2 -mutated tumour derived from PDX models 43 (ID: 66799)',FRAPMC),
  tissue=('high-grade serous ovarian cancer (HGSOC), BRCA2-mutant, patient-derived xenograft','tissue: high grade serous ovarian cancer, patient derived xenograft ... genotype: BRCA2 mutant',GEO2S),
  technology=('scRNA_inferred','Cell loading for droplet-based scRNA-seq and library preparation was performed using the 10X Genomics Chromium platform',FRAPMC),
  cn_resolution=(NR,'',FRAPMC),
  n_timepoints=('2','Two replicates of vehicle (V1 and V2) and resistant tumours from passages 1 (R1.1 and R1.2) and 3 (R3.1 and R3.2) (including one treated with vehicle, R3.V) were collected for scRNA-seq at the humane endpoint.',FRAPMC+' (Fig. 4c legend)'),
  timepoint_labels=('passage 1 (V1, V2, R1.1, R1.2);passage 3 (R3.1, R3.2, R3.V)','resistant tumours from passages 1 (R1.1 and R1.2) and 3 (R3.1 and R3.2) (including one treated with vehicle, R3.V)',FRAPMC),
  interval_days=(NR,'',FRAPMC+' (Extended Data Fig. 9b-d not read for days)'),
  interval_passages=('2','derived: 3-1; inputs: resistant tumours from passages 1 (R1.1 and R1.2) and 3 (R3.1 and R3.2)',FRAPMC),
  interval_divisions_est=('not_applicable','',FRAPMC),doubling_time_hours=(NR,'',FRAPMC),
  cells_per_timepoint_qc=(NR,'',FRAPMC),
  treatment=('mixed','vehicle (10% dimethylacetamide, 5% Solutol HS15, 85% PBS) or talazoparib (0.0066 mg per mouse = 0.33 mg kg −1 , oral gavage 44 ) was administered',FRAPMC),
  ploidy_or_wgd=(NR,'',FRAPMC),
  lineage_structure=('branching','A replicate from passage 1 (R1*) was used to seed the second passage (R2).',FRAPMC),
  access=('open','Raw and processed data from this manuscript have been deposited in the NCBI Genome Expression Omnibus (GEO) under the accession number GSE247691 .',FRAPMC+' (Data availability)'),
  accession=('GEO:GSE247691','Raw and processed data from this manuscript have been deposited in the NCBI Genome Expression Omnibus (GEO) under the accession number GSE247691 .',FRAPMC),
  licence=(NR,'',GEO2),
  has_processed_cn_matrix=('no','Raw and processed data from this manuscript have been deposited in the NCBI Genome Expression Omnibus (GEO) under the accession number GSE247691 .',FRAPMC+' (scRNA only; copy number inferred in paper, not stated as deposited)'),
  seen_by_karst=('unknown','| Ovarian (13) | **Used in development** (the plan\'s development cohort) | 2026-11-20 |',INV))
# pdx-011 / pdx-012 T-ALL
COSQ='30,174 PDX-derived cells of 2 relapsing patients (P1 and P10) at the time of initial diagnosis have been re-engrafted into mice followed by in-vivo treatment for 7 days.'
for rid,u in [('pdx-011','P1'),('pdx-012','P10')]:
  row(row_id=rid,stream='pdx',data_set_name='Pediatric T-ALL diagnostic PDX '+u+': VASA-seq of diagnostic PDX, then re-engraftment and 7-day in vivo treatment (10x scRNA)',unit_id=u,
    doi_primary='10.1038/s41467-025-61222-1',doi_other='10.1101/2024.06.24.600391',papers='Costea 2025 Nat Commun',
    found_via='EGA-q7 (EGAS50000000582)',tier='2',use_tier='',b3_status='',
    notes='Technology differs between time points (VASA-seq vs 10x). EGA text says 10x after 0, 15 and 30 days of treatment; paper says 7 days: B3 to resolve. Diagnosis and relapse PDXs of the same patient are separate units (not counted). Cell counts per time point not separated.',
    system=('PDX',COSQ,COSPMC+' (Fig. 6d,e legend)'),
    tissue=('pediatric T-cell acute lymphoblastic leukemia (T-ALL), patient-derived xenograft','Longitudinal single-cell transcriptomic study in patient-derived xenografts of pediatric T-ALL',COSEGA),
    technology=('scRNA_inferred','we conducted single cell full length total RNA sequencing (VASA-seq) on 13 matched pediatric T-ALL PDX samples at initial diagnosis and relapse',COSEGAM),
    cn_resolution=(NR,'',COSPMC),
    n_timepoints=('2','derived: diagnostic PDX (VASA-seq) and re-engrafted PDX after treatment (10x); inputs: '+COSQ,COSPMC),
    timepoint_labels=('diagnostic PDX;re-engrafted PDX after 7 d treatment (and untreated control)',COSQ,COSPMC),
    interval_days=(NR+' (treatment phase 7 days; engraftment time not given)',COSQ,COSPMC),
    interval_passages=('1','derived: re-engraftment of the diagnostic PDX = next passage; inputs: '+COSQ,COSPMC),
    interval_divisions_est=('not_applicable','',COSPMC),doubling_time_hours=(NR,'',COSPMC),
    cells_per_timepoint_qc=(NR+' (30,174 cells for P1 and P10 together after re-engraftment)',COSQ,COSPMC),
    treatment=('mixed','We applied two different treatment protocols, using either Cytarabine or a combination of Vincristine, Doxorubicin and Dexamethasone (Supplementary Methods).',COSPMC),
    ploidy_or_wgd=(NR,'',COSPMC),
    lineage_structure=('branching','single cells that have not been treated (blue)',COSPMC+' (Fig. 6d,e legend; untreated and treated arms after re-engraftment)'),
    access=('controlled','Due to the sensitive nature of human genomic data and to protect participant privacy, the data is access-controlled.',COSPMC+' (Data availability)'),
    accession=('EGA:EGAS50000000582','The scRNA-seq data generated in this study have been deposited in the European Genome phenome Archive database under accession code EGAS50000000582 .',COSPMC),
    licence=('EGA data access agreement (DAC)','Data access is governed by the Data Access Committee (DAC)',COSPMC),
    has_processed_cn_matrix=('no','The scRNA-seq data generated in this study have been deposited in the European Genome phenome Archive database under accession code EGAS50000000582 .',COSPMC),
    seen_by_karst=('no','not listed',INV))

out=STUDY+'/survey/raw/pdx.tsv'
with open(out,'w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=cols,delimiter='\t',quoting=csv.QUOTE_MINIMAL,lineterminator='\n')
    w.writeheader()
    for r in rows:
        for k,v in r.items():
            assert '\t' not in v and '\n' not in v,(r['row_id'],k)
            if k.endswith('_quote') and len(v)>300 and not v.startswith('derived'): print('LONG',r['row_id'],k,len(v))
        w.writerow(r)
print('rows',len(rows))

# post-fix: SA609 and SA535 have processed DLP+ CN in Funnell 2022 Zenodo (ST3 lists them)
import csv
rr=list(csv.DictReader(open(out),delimiter='\t'))
for r in rr:
    if r['row_id'] in ('pdx-001','pdx-003'):
        u=r['unit_id']; st={'SA609':'Supplementary Table 3 | row SA609 | n_sequenced_cells 14008 | n_high_quality_cells 6033 | cell_type TNBC','SA535':'Supplementary Table 3 | row SA535 | n_sequenced_cells 5984 | n_high_quality_cells 1801 | cell_type TNBC'}[u]
        r['has_processed_cn_matrix']='yes'
        r['has_processed_cn_matrix_quote']='derived: Funnell 2022 Zenodo holds DLP+ copy number of its data sets and ST3 lists '+u+'; inputs: total (and allele-specific) copy number profiles for DLP+ data ... https://zenodo.org/record/6998936 | '+st
        r['has_processed_cn_matrix_link']=FUNPMC+' (Data availability) ; '+FUNST3
        r['access']='open'
        r['access_quote']='total (and allele-specific) copy number profiles for DLP+ data ... are available for download at https://zenodo.org/record/6998936'
        r['access_link']=FUNPMC+' (Data availability); Salehi raw data controlled: '+SALEGA
        r['accession']=';'.join(dict.fromkeys((r['accession']+';EGA:EGAS00001006343;Zenodo:10.5281/zenodo.6998936').split(';')))
        r['licence']='CC-BY-4.0 (Funnell Zenodo processed); EGA raw under DAC'
        r['licence_quote']="'license': {'id': 'cc-by-4.0'}"; r['licence_link']=FUNZENAPI
        r['notes']+=' Salehi 2021 itself deposits raw data only; processed CN of this unit is in Funnell 2022 Zenodo (which passages it covers is not stated).'
with open(out,'w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=cols,delimiter='\t',lineterminator='\n'); w.writeheader(); w.writerows(rr)
print('postfix done')
