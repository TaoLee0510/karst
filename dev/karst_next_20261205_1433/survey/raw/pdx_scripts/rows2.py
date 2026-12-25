# Round 2 (after main-session rulings Q-P1..Q-P5): run after rows.py.
import csv
STUDY='/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433'
OUT=STUDY+'/survey/raw/pdx.tsv'
cols=open(STUDY+'/survey/EXTRACTION.tsv').readline().rstrip('\n').split('\t')
rows=list(csv.DictReader(open(OUT),delimiter='\t'))
INV='dev/realdata_provenance_20261205/INVENTORY.md'; NR='not_reported'
# Q-P4 vocabulary
cnmap={'pdx-001':'integer_cn','pdx-003':'integer_cn','pdx-005':'integer_cn','pdx-006':'integer_cn','pdx-007':'binned_reads','pdx-008':'binned_reads'}
for r in rows:
    if r['row_id'] in cnmap: r['has_processed_cn_matrix']=cnmap[r['row_id']]
    if r['has_processed_cn_matrix']=='unknown': r['notes']+=' has_processed_cn_matrix left unknown: supplemental files not opened (outside the Q-P4 vocabulary).'
    r['notes']=r['notes'].strip()
# Q-P2 note
for r in rows:
    if r['row_id'] in ('pdx-001','pdx-002','pdx-003','pdx-004','pdx-005','pdx-006','pdx-007','pdx-008','pdx-009','pdx-010','pdx-011','pdx-012'):
        r['notes']='branching_passages: time points are different mice (next passage or treatment arm). '+r['notes']
def F(v,q,l): return (v,q,l)
def add(**kw):
    r={c:'' for c in cols}
    for k,v in kw.items():
        assert k in r,k
        if isinstance(v,tuple): r[k],r[k+'_quote'],r[k+'_link']=v
        else: r[k]=v
    for c in cols:
        if c+'_quote' in r and r[c]=='' and c not in ('use_tier',): raise ValueError((kw['row_id'],c))
    rows.append(r)
n=13
# --- T-ALL patient units (Q-P1: two PDXs from one patient at two dates = patient time points)
COS='https://doi.org/10.1038/s41467-025-61222-1'; COSPMC='https://pmc.ncbi.nlm.nih.gov/articles/PMC12205070/'
COSEGAS='https://metadata.ega-archive.org/studies/EGAS50000000582/samples'
for p in ['P1','P2','P3','P4','P5','P6','P7','P8','P9','P10','P11','P12','P27']:
    cells=(NR,'',COSPMC+' (per-patient counts in Supplementary Data, not opened)')
    if p=='P2': cells=('653;578 (basis: per_time_point)','UMAP illustration of the cellular composition at initial diagnosis ( n = 653 cells from one sample) ( d ) and relapse ( n = 578 cells from one sam',COSPMC+' (Fig. 1 legend)')
    add(row_id='pdx-%03d'%n,stream='pdx',data_set_name='Pediatric T-ALL patient '+p+': PDX of diagnosis and PDX of relapse (VASA-seq)',unit_id=p,
      doi_primary='10.1038/s41467-025-61222-1',doi_other='10.1101/2024.06.24.600391',papers='Costea 2025 Nat Commun',found_via='EGA-q7 (EGAS50000000582); ruling Q-P1',tier='2',use_tier='',b3_status='',
      notes='pre_sequencing_culture: each time point was expanded as a separate PDX before sequencing (Q-P1 ruling: unit is the patient; B3/B4 may move the row to the patients stream).'+(' Direct patient samples also deposited for this patient (patients stream).' if p in ('P1','P10','P6') else '')+(' The diagnostic PDX of this patient is also pdx-0'+('11' if p=='P1' else '12')+'.' if p in ('P1','P10') else ''),
      system=F('patient','we conduct single-cell RNA sequencing on 13 matched pediatric T-ALL patient-derived samples at diagnosis and relapse',COSPMC),
      tissue=F('pediatric T-cell acute lymphoblastic leukemia (T-ALL); cells expanded as PDX','Longitudinal single-cell transcriptomic study in patient-derived xenografts of pediatric T-ALL','https://ega-archive.org/studies/EGAS50000000582'),
      technology=F('scRNA_inferred','we therefore conduct single-cell full-length total RNA sequencing on patient-derived samples with VASA-seq',COSPMC),
      cn_resolution=F(NR,'',COSPMC),
      n_timepoints=F('2','derived: one diagnosis PDX and one relapse PDX per patient; inputs: '+p+'INIPDX | '+p+'RELPDX',COSEGAS),
      timepoint_labels=F('Ini (diagnosis PDX);Rel (relapse PDX)',p+'INIPDX ... '+p+'RELPDX',COSEGAS),
      interval_days=F(NR,'',COSPMC+' (diagnosis-to-relapse times not in text; Supplementary Data not opened)'),
      interval_passages=F('not_applicable','',COSPMC+' (patient unit)'),
      interval_divisions_est=F('not_applicable','',COSPMC),doubling_time_hours=F(NR,'',COSPMC),
      cells_per_timepoint_qc=cells,
      treatment=F('treated','with the aim to follow the evolution of treatment-resistant cell populations from initial diagnosis to relapse in the same patient',COSPMC),
      ploidy_or_wgd=F(NR,'',COSPMC),
      lineage_structure=F('serial','13 matched pediatric T-ALL patient-derived samples at diagnosis and relapse',COSPMC),
      access=F('controlled','Due to the sensitive nature of human genomic data and to protect participant privacy, the data is access-controlled.',COSPMC),
      accession=F('EGA:EGAS50000000582','The scRNA-seq data generated in this study have been deposited in the European Genome phenome Archive database under accession code EGAS50000000582 .',COSPMC),
      licence=F('EGA data access agreement (DAC)','Data access is governed by the Data Access Committee (DAC)',COSPMC),
      has_processed_cn_matrix=F('no','The scRNA-seq data generated in this study have been deposited in the European Genome phenome Archive database under accession code EGAS50000000582 .',COSPMC),
      seen_by_karst=F('no','not listed',INV)); n+=1
# --- MDA PCa 177-B / 189-1 (patient unit, two dates)
G1='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE293911'
add(row_id='pdx-%03d'%n,stream='pdx',data_set_name='Prostate cancer patient: paired PDX models MDA PCa 177-B and MDA PCa 189-1 (before and after therapy)',unit_id='MDA PCa 177-B; MDA PCa 189-1',
  doi_primary=NR,doi_other='',papers='GEO GSE293911 (primary paper not found)',found_via='GEO-T1/GEO-T2; ruling Q-P1',tier='2',use_tier='',b3_status='',
  notes='pre_sequencing_culture (Q-P1). Order of the two models in time is not stated on the GEO page. GEO summary mentions single-cell DNA sequencing, but only scRNA is deposited in GEO; tier set to 2 until a scDNA deposit is found.',
  system=F('patient','a longitudinally paired patient-derived xenograft model of aggressive PCa progression before and after therapeutic intervention',G1),
  tissue=F('prostate cancer (castration-resistant course); cells expanded as PDX','!Sample_characteristics_ch1 = tissue: prostate ... strain: PDX',G1+'&targ=gsm&form=text&view=brief'),
  technology=F('scRNA_inferred','scRNA library processing using the Chromium Single Cell Gene Expression 10X Genomics protocol',G1),
  cn_resolution=F(NR,'',G1),
  n_timepoints=F('2','a longitudinally paired patient-derived xenograft model of aggressive PCa progression before and after therapeutic intervention',G1),
  timepoint_labels=F('MDA PCa 177-B;MDA PCa 189-1 (order not stated)','we characterized the MDA PCa 177-B (androgen receptor [AR]-negative, basal) and MDA PCa 189-1 (AR-positive, luminal) models',G1),
  interval_days=F(NR,'',G1),interval_passages=F('not_applicable','',G1+' (patient unit)'),
  interval_divisions_est=F('not_applicable','',G1),doubling_time_hours=F(NR,'',G1),
  cells_per_timepoint_qc=F(NR,'',G1),
  treatment=F('treated','before and after therapeutic intervention',G1),
  ploidy_or_wgd=F(NR,'',G1),lineage_structure=F('serial','a longitudinally paired patient-derived xenograft model',G1),
  access=F('open','!Series_supplementary_file = ftp://ftp.ncbi.nlm.nih.gov/geo/series/GSE293nnn/GSE293911/suppl/GSE293911_RAW.tar',G1),
  accession=F('GEO:GSE293911;BioProject:PRJNA1247410','!Series_relation = BioProject: https://www.ncbi.nlm.nih.gov/bioproject/PRJNA1247410',G1),
  licence=F(NR,'',G1),has_processed_cn_matrix=F('no','Chromium Single Cell Gene Expression 10X Genomics protocol',G1+' (scRNA only)'),
  seen_by_karst=F('no','not listed',INV)); n+=1
# --- GBM Neuron 2024
NEU='https://doi.org/10.1016/j.neuron.2024.10.012'; NEUPMC='https://pmc.ncbi.nlm.nih.gov/articles/PMC11659040/'; G2='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE278154'
GBMINV='| GBM (20) | **Used in development**, weakly, plus design reference from the start |'
QT1='Three P0 and four P10 samples derived from the same patient T1 GBM were combined for this analysis (n = 14,075 total cells, from n = 7 samples, Figure 5D ).'
QT12='We analyzed two T12 PDX primary low-passage (P1), three primary high-passage (P10), and four recurrent low-passage (P1) GBM samples by 10X single-cell RNAseq (n = 31,062 total cells from n = 9 PDX samples, Figure S7G ).'
common=dict(stream='pdx',doi_primary='10.1016/j.neuron.2024.10.012',doi_other='',papers='Neuron 2024 (Parada lab)',found_via='PM-T2sup #4 (39510072)',use_tier='',b3_status='',tier='2',
  technology=F('scRNA_inferred','we submitted whole tumor samples derived from low or high passage number PDXs for 10X single-cell RNA sequencing',NEUPMC),
  cn_resolution=F(NR,'',NEUPMC),interval_days=F(NR,'',NEUPMC+' (maintenance of 2-6 years over the PDX collection; not per unit)'),
  interval_divisions_est=F('not_applicable','',NEUPMC),doubling_time_hours=F(NR,'',NEUPMC),
  treatment=F(NR,'',NEUPMC+' (passage series; treatment of these samples not stated)'),ploidy_or_wgd=F(NR,'',NEUPMC),
  access=F('open','The scRNA-seq and bulk RNA-seq data have been deposited at GEO',NEUPMC),
  accession=F('GEO:GSE278154','This paper GEO: GSE278154',NEUPMC+' (key resources table)'),
  licence=F(NR,'',G2),has_processed_cn_matrix=F('no','The scRNA-seq and bulk RNA-seq data have been deposited at GEO',NEUPMC),
  seen_by_karst=F('unknown',GBMINV,INV))
add(row_id='pdx-%03d'%n,data_set_name='GBM PDX T1: orthotopic serial transplantation, passages P0 and P10 (10x scRNA)',unit_id='T1',
  notes='branching_passages. Mapping of T1 to GEO sample names not checked.',
  system=F('PDX',QT1,NEUPMC),tissue=F('glioblastoma (GBM), orthotopic patient-derived xenograft',QT1,NEUPMC),
  n_timepoints=F('2',QT1,NEUPMC),timepoint_labels=F('P0;P10',QT1,NEUPMC),interval_passages=F('10','derived: 10-0; inputs: '+QT1,NEUPMC),
  cells_per_timepoint_qc=F('14075 cells over 7 samples (basis: total)',QT1,NEUPMC),
  lineage_structure=F('branching',QT1,NEUPMC),**common); n+=1
add(row_id='pdx-%03d'%n,data_set_name='GBM PDX T12 primary lineage: passages P1 and P10 (10x scRNA)',unit_id='T12 (primary)',
  notes='branching_passages. Recurrent-tumour PDX of the same patient is pdx-%03d.'%(n+1),
  system=F('PDX',QT12,NEUPMC),tissue=F('glioblastoma (GBM), orthotopic patient-derived xenograft',QT12,NEUPMC),
  n_timepoints=F('2',QT12,NEUPMC),timepoint_labels=F('P1;P10',QT12,NEUPMC),interval_passages=F('9','derived: 10-1; inputs: '+QT12,NEUPMC),
  cells_per_timepoint_qc=F('31062 cells over 9 samples incl. recurrent PDX (basis: total)',QT12,NEUPMC),
  lineage_structure=F('branching',QT12,NEUPMC),**common); n+=1
c2=dict(common); c2['interval_days']=F(NR,'',NEUPMC)
add(row_id='pdx-%03d'%n,data_set_name='GBM patient T12: PDX of primary tumour and PDX of recurrent tumour, both at P1 (10x scRNA)',unit_id='T12',
  notes='pre_sequencing_culture (Q-P1): primary and recurrent tumours of one patient, each expanded as PDX.',
  system=F('patient',QT12,NEUPMC),tissue=F('glioblastoma (GBM); cells expanded as PDX',QT12,NEUPMC),
  n_timepoints=F('2',QT12,NEUPMC),timepoint_labels=F('primary PDX P1;recurrent PDX P1',QT12,NEUPMC),interval_passages=F('not_applicable','',NEUPMC+' (patient unit)'),
  cells_per_timepoint_qc=F('31062 cells over 9 samples incl. P10 (basis: total)',QT12,NEUPMC),
  lineage_structure=F('serial',QT12,NEUPMC),**{k:v for k,v in c2.items() if k!='interval_days'},interval_days=c2['interval_days']); n+=1
# --- SCLC CDX, Stewart 2020
STW='https://doi.org/10.1038/s43018-019-0020-z'; STWPMC='https://pmc.ncbi.nlm.nih.gov/articles/PMC7842382/'; G3='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE138474&targ=gsm&form=text&view=brief'
cs=dict(stream='pdx',doi_primary='10.1038/s43018-019-0020-z',doi_other='',papers='Stewart 2020 Nat Cancer',found_via='TS-Stewart (targeted search, ruling)',tier='2',use_tier='',b3_status='',
  tissue=F('small cell lung cancer (SCLC), circulating-tumour-cell-derived xenograft (CDX)','tissue: CDX flank ... patient diagnosis: small cell lung cancer (SCLC)',G3),
  technology=F('scRNA_inferred','We performed baseline single-cell RNAseq analyses of platinum-sensitive and resistant CDX models, as well as longitudinal single-cell RNAseq analyses of CDX models and patient CTCs over the course of therapy.',STWPMC),
  cn_resolution=F(NR,'',STWPMC),interval_days=F(NR,'',STWPMC),interval_passages=F(NR,'',STWPMC),
  interval_divisions_est=F('not_applicable','',STWPMC),doubling_time_hours=F(NR,'',STWPMC),cells_per_timepoint_qc=F(NR,'',STWPMC),
  ploidy_or_wgd=F(NR,'',STWPMC),
  access=F('open','The single cell RNA-seq and Bulk RNA-seq data have been deposited into the NCBI Gene Expression Omnibus (GEO) database',STWPMC),
  accession=F('GEO:GSE138474','with accession number GSE138474 .',STWPMC),licence=F(NR,'',G3),
  has_processed_cn_matrix=F('no','The single cell RNA-seq and Bulk RNA-seq data have been deposited into the NCBI Gene Expression Omnibus (GEO) database',STWPMC),
  seen_by_karst=F('no','not listed',INV))
add(row_id='pdx-%03d'%n,data_set_name='SCLC CDX MDA-SC4: untreated and relapsed after talazoparib or prexasertib (scRNA)',unit_id='MDA-SC4',
  notes='branching_passages: untreated and two relapsed treatment arms are different mice; harvest days not stated. Patient CTC series of MDA-SC55 belongs to the patients stream.',
  system=F('PDX','SC4_Talazoparib.LB17004 ... tissue: CDX flank',G3),
  n_timepoints=F('2','treatment: untreated ... treatment: talazoparib, relapsed ... treatment: prexasertib, relapsed',G3),
  timepoint_labels=F('untreated;relapsed (talazoparib arm, prexasertib arm)','SC4.LB17009 ... SC4_Talazoparib.LB17004 ... SC4_LY2606368.LB17003',G3),
  treatment=F('mixed','treatment: talazoparib, relapsed ... treatment: prexasertib, relapsed',G3),
  lineage_structure=F('branching','treatment: talazoparib, relapsed ... treatment: prexasertib, relapsed',G3),**cs); n+=1
add(row_id='pdx-%03d'%n,data_set_name='SCLC CDX MDA-SC68: vehicle and cisplatin-relapsed (scRNA)',unit_id='MDA-SC68',
  notes='branching_passages. Whether the vehicle tumour was harvested before the relapsed tumour is not stated: B3 to check that these are two time points, not two arms at one time.',
  system=F('PDX','a treatment-naïve platinum-sensitive CDX (MDA-SC68s) was treated with vehicle or cisplatin until relapse ( Figure 5a ) and single-cell profiling was performed.',STWPMC),
  n_timepoints=F('2','treatment: vehicle-treated ... treatment: cisplatin, relapsed',G3),
  timepoint_labels=F('vehicle;cisplatin relapsed','SC68.LB19002 ... SC68_cr.LB19003',G3),
  treatment=F('mixed','was treated with vehicle or cisplatin until relapse',STWPMC),
  lineage_structure=F('branching','was treated with vehicle or cisplatin until relapse',STWPMC),**cs); n+=1
# --- LTL331 NEPC PDX
G4='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE297328'; G4S=G4+'&targ=gsm&form=text&view=brief'
add(row_id='pdx-%03d'%n,stream='pdx',data_set_name='Prostate cancer PDX LTL331 (11th generation): precastration and 2-22 weeks after host castration (scRNA)',unit_id='LTL331',
  doi_primary='10.1101/2025.05.14.653660',doi_other='',papers='bioRxiv 2025 (v2 2026), PMID 40463134',found_via='PM-T2sup #7; GEO lookup LTL331',tier='2',use_tier='',b3_status='',
  notes='branching_passages: each time point is a different host mouse of generation 11. First interval (precastration harvest to castration + 2 weeks) not stated.',
  system=F('PDX','We conducted scRNA-seq of LTL331 PDX model obtained by grafting under the kidney capsules of non-obese diabetic (NOD) served combined immunodeficiency (SCID) mice.',G4),
  tissue=F('prostate adenocarcinoma PDX (LTL331) under castration','tissue: prostate ... tissue type: LTL331; 11th genenation precastration tumor',G4S),
  technology=F('scRNA_inferred','Using CellRanger (v.6.0.0), raw sequencing reaes were aligned',G4),
  cn_resolution=F(NR,'',G4),
  n_timepoints=F('8','derived: count of distinct time labels in GEO sample titles; inputs: precastration | 2 | 4 | 8 | 12 | 16 | 20 | 22 weeks after PDX host castration',G4S),
  timepoint_labels=F('precastration;2 wk;4 wk;8 wk;12 wk;16 wk;20 wk (relapsed);22 wk (relapsed)','LTL331; 11th genenation precastration tumor 1 ... LTL331; 11th genenation 22 weeks after PDX host castration relapsed tumor 2',G4S),
  interval_days=F('not_reported;14;28;28;28;28;14','derived: (weeks difference) x 7; inputs: 2 weeks after PDX host castration | 4 weeks | 8 weeks | 12 weeks | 16 weeks | 20 weeks | 22 weeks',G4S),
  interval_passages=F('0 (same generation 11)','11th genenation',G4S),
  interval_divisions_est=F('not_applicable','',G4),doubling_time_hours=F(NR,'',G4),cells_per_timepoint_qc=F(NR,'',G4),
  treatment=F('treated','11th genenation 2 weeks after PDX host castration tumor',G4S),ploidy_or_wgd=F(NR,'',G4),
  lineage_structure=F('serial','LTL331; 11th genenation 8 weeks after PDX host castration tumor 1',G4S),
  access=F('open','aggregrate all 8 samples into a single count matrix using CellRanger aggr',G4),
  accession=F('GEO:GSE297328','!Series_title = Longitudinal single-cell RNA sequencing of a neuroendocrine transdifferentiation model',G4),
  licence=F(NR,'',G4),has_processed_cn_matrix=F('no','aggregrate all 8 samples into a single count matrix using CellRanger aggr',G4+' (expression only)'),
  seen_by_karst=F('no','not listed',INV)); n+=1
# --- EGFR lung PDX DTP
G5='https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE199716'
JTO='https://pubmed.ncbi.nlm.nih.gov/36535627/'
add(row_id='pdx-%03d'%n,stream='pdx',data_set_name='EGFR-mutant lung adenocarcinoma PDX 137: baseline and erlotinib drug-tolerant persisters (scRNA)',unit_id='137',
  doi_primary='10.1016/j.jtho.2022.12.003',doi_other='',papers='J Thorac Oncol 2023',found_via='PM-T2sup2 #70; GEO lookup',tier='2',use_tier='',b3_status='',
  notes='branching_passages. Whether baseline was harvested before treatment began (a time point) or as a control at the end (an arm) is not checked: full text needs a browser.',
  system=F('PDX','host strain: NOD SCID mice ... histology: LUAD',G5+'&targ=gsm&form=text&view=brief'),
  tissue=F('EGFR-mutant lung adenocarcinoma, patient-derived xenograft','We conducted an in vivo DTP study using a lung adenocarcinoma patient-derived xenograft tumor driven by an EGFR mutation.',JTO),
  technology=F('scRNA_inferred','single Cell RNAseq was performed on  Baseline(BL) and  DTP tumor',G5),
  cn_resolution=F(NR,'',G5),n_timepoints=F('2','single Cell RNAseq was performed on  Baseline(BL) and  DTP tumor',G5),
  timepoint_labels=F('Baseline (BL);DTP','BL_137 ... DTP_137',G5+'&targ=gsm&form=text&view=brief'),
  interval_days=F('35-42 (range)','derived: 5-6 weeks x 7; inputs: Daily treatment of tumor-bearing mice for 5 to 6 weeks with the EGFR inhibitor erlotinib',JTO),
  interval_passages=F(NR,'',G5),interval_divisions_est=F('not_applicable','',JTO),doubling_time_hours=F(NR,'',JTO),cells_per_timepoint_qc=F(NR,'',JTO),
  treatment=F('treated','Daily treatment of tumor-bearing mice for 5 to 6 weeks with the EGFR inhibitor erlotinib',JTO),ploidy_or_wgd=F(NR,'',JTO),
  lineage_structure=F('serial','single Cell RNAseq was performed on  Baseline(BL) and  DTP tumor',G5),
  access=F('open','!Series_pubmed_id = 36535627',G5),accession=F('GEO:GSE199716','!Series_pubmed_id = 36535627',G5),
  licence=F(NR,'',G5),has_processed_cn_matrix=F('no','single Cell RNAseq was performed',G5),seen_by_karst=F('no','not listed',INV)); n+=1
with open(OUT,'w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=cols,delimiter='\t',lineterminator='\n'); w.writeheader(); w.writerows(rows)
print('rows',len(rows))
