# Round 2 updates to pdx_screening.tsv and pdx_search_log.tsv (run after screen.py, slog.py)
import csv,json,re
STUDY='/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433'
W='/private/tmp/claude-107865/s/658345005886/scratchpad/pdx/'
SF=STUDY+'/survey/raw/pdx_screening.tsv'
rows=list(csv.reader(open(SF),delimiter='\t')); hdr,rows=rows[0],rows[1:]
FT='full text/metadata'; TA='title/abstract'
U={ # record_id -> (level, decision, code, note)
'40463134':(FT,'include','','pdx-032 (LTL331, GEO GSE297328)'),
'36170831':(FT,'exclude','E1','scRNA: vehicle vs chemoradiotherapy at MRD (same time; GSE195682); GSE195680 is DNA barcoding (E2)'),
'36535627':(FT,'include','','pdx-033 (PDX 137, GEO GSE199716); baseline timing to be checked'),
'40294840':(TA,'needs_browser','','PDAC PDX scRNA across gemcitabine time; no PMC copy, no GEO series found'),
'36890137':(FT,'exclude','E1','xenograft scRNA: control vs treated at day 8 (same time); patient series to patients stream'),
'39510072':(FT,'include','','pdx-027, pdx-028 (PDX passages), pdx-029 (patient unit, Q-P1); GEO GSE278154'),
'36316307':(FT,'exclude','E4','U87 cell-line xenografts; data available on request only'),
'MED:39514406':(FT,'needs_browser','','Cambridge PDTX: scRNA design (treated vs regrown) in figures/supplement; EGA EGAS00001001913'),
'10.1101/2023.01.10.523259':(TA,'needs_browser','','preprint of 39514406'),
'10.1038/nature09650':(FT,'exclude','E4','only SNP arrays deposited (GEO GSE24412); per-cell FISH only in Supplementary Information PDF'),
'PRJNA656356':(TA,'needs_browser','','24 WXS runs titled "WES of human BRA1-deficient PDX: female breast tumor"; no paper found; time points unknown'),
'PRJNA1482631':(TA,'exclude','E2','sample metadata: bulk libraries (OTHER) of tumours/metastases; no single-cell'),
'PRJNA1473615':(TA,'exclude','E2','sample metadata: bulk RNA-seq'),
'EGAS00001003387':(FT,'exclude','E7','one SA501 sample (X0662-11) and two OV2295 lines; adds no time point to pdx-005'),
'10.64898/2026.04.28.721240':(TA,'exclude','E6','scUnique method; abstract names no new data'),
'PPR:PPR1126529':(TA,'exclude','E6','method on existing scWGS of 8 TNBC'),
'10.1101/2023.06.10.544434':(TA,'exclude','E1','23 primary tumour/PDX pairs (patient->PDX, Q-P1 first clause); published 10.1016/j.celrep.2024.113988'),
'GSE293911':(FT,'include','','pdx-026 (patient unit, Q-P1)'),'PRJNA1247410':(FT,'include','','= GSE293911, pdx-026'),
'EGAS50000000582':(FT,'include','','pdx-011, pdx-012 (PDX units) and pdx-013..025 (patient units, Q-P1)'),
'PRJEB13742':(FT,'exclude','E5','Bakker 2016: mouse T-ALL; human B-ALL primary sample vs its xenograft = Q-P1 first clause (E1); nonhuman list'),
'PRJNA935426':(FT,'exclude','E1','osteosarcoma one-passage expansions: covered by patients stream (patients-004)'),
}
for r in rows:
    if r[0] in U:
        lv,dec,code,note=U[r[0]]; r[2],r[3],r[4],r[6]=lv,dec,code,note
add=[]
add.append(['10.1038/s43018-019-0020-z','Single-cell analyses reveal increased intratumoral heterogeneity after the onset of therapy resistance in small-cell lung cancer.',FT,'include','','TS-Stewart','pdx-030, pdx-031 (GEO GSE138474); patient CTC series to patients stream'])
add.append(['MED:42429323','Interferon beta drives therapy resistance in a patient-derived model of high-grade serous ovarian cancer.',FT,'exclude','E2','citation: citation of Franca2024','data are TCGA-OV (bulk)'])
add.append(['PPR:PPR1227425','Interferon Beta Drives Therapy Resistance in a Patient-Derived Model of High-Grade Serous Ovarian Cancer',TA,'exclude','E2','citation: citation of Franca2024','preprint of 42429323'])
p1=re.compile(r'xenograft|PDX|patient.derived|CDX',re.I)
for fn in ['track_round2.json','track_round3.json']:
    for k,v in json.load(open(W+fn)).items():
        idd=f"{v.get('src')}:{v.get('id')}" if v.get('id') else k
        if idd in ('MED:42429323','PPR:PPR1227425'): continue
        t=v.get('title') or ''
        note='title read (flagged): not a xenograft time series with single-cell data' if p1.search(t) else 'title filter: no xenograft/single-cell term'
        add.append([idd,t.replace('\t',' ')[:250],'title','exclude','T-OUT','citation: '+'; '.join(v['via'][:2]),note])
for gse,t,dec,code,note in [('GSE297328','Longitudinal single-cell RNA sequencing of a neuroendocrine transdifferentiation model (LTL331)','include','','pdx-032'),
  ('GSE195682','MRD GBM [single-cell RNA-seq]','exclude','E1','control vs treated at the same time'),('GSE195680','MRD GBM [barcoding]','exclude','E2','DNA barcodes'),
  ('GSE199716','DTP erlotinib EGFR LUAD [scRNA]','include','','pdx-033'),('GSE278154','GBM PDX scRNA (Neuron 2024)','include','','pdx-027..029'),('GSE138474','SCLC CDX scRNA (Stewart 2020)','include','','pdx-030, pdx-031')]:
    add.append([gse,t,FT,dec,code,'GEO lookup (round 2)',note])
with open(SF,'w',newline='') as f:
    w=csv.writer(f,delimiter='\t',lineterminator='\n'); w.writerow(hdr); w.writerows(rows+add)
import collections
allr=rows+add
print(len(allr),collections.Counter(r[3] for r in allr))
# search log lines
LF=STUDY+'/survey/raw/pdx_search_log.tsv'
L=[['TS-Stewart','Europe PMC REST search (targeted known-item search, main-session ruling)','TITLE:"intratumoral heterogeneity after the onset of therapy resistance"','2026-12-05','','1','1','end of list','pdx-030; pdx-031','known item named by the main session; DOI 10.1038/s43018-019-0020-z'],
 ['GEO-LTL331','GEO DataSets','LTL331[All Fields] AND gse[Entry Type]','2026-12-05','','15','15','end of list','pdx-032','lookup of accession for queue item 40463134'],
 ['GEO-GBMMRD','GEO DataSets','(glioblastoma[All Fields] AND "minimal residual disease"[All Fields]) AND gse[Entry Type]','2026-12-05','','5','5','end of list','none','queue item 36170831'],
 ['GEO-EGFRDTP','GEO DataSets','(erlotinib[All Fields] AND persister*[All Fields] AND xenograft[All Fields]) AND gse[Entry Type]','2026-12-05','','3','3','end of list','pdx-033','queue item 36535627'],
 ['GEO-PDAC','GEO DataSets','(scConGraph[All Fields] OR (gemcitabine[All Fields] AND "patient-derived xenograft"[All Fields] AND "single cell"[All Fields] AND pancrea*[All Fields])) AND gse[Entry Type]','2026-12-05','','2','2','end of list','none','queue item 40294840: not found; needs_browser'],
 ['NAT-Anderson','nature.com article page (accession section only)','https://www.nature.com/articles/nature09650','2026-12-05','','1','1','','none','deposit check'],
 ['C-Franca2024','Europe PMC citations/references REST','citation: backward|forward of 10.1038/s41586-024-07690-9','2026-12-05','one generation','193 forward, 73 backward','new titles screened (round 2, with Stewart2020: 592 unique new)','end of list','none','round 2'],
 ['C-Stewart2020','Europe PMC citations/references REST','citation: backward|forward of 10.1038/s43018-019-0020-z','2026-12-05','one generation','336 forward, 50 backward','see C-Franca2024','end of list','none','round 2'],
 ['C-Neuron2024','Europe PMC citations/references REST','citation: backward|forward of 10.1016/j.neuron.2024.10.012','2026-12-05','one generation','30 forward, 56 backward','210 unique new (with next two lines)','end of list','none','round 3'],
 ['C-JTO2023','Europe PMC citations/references REST','citation: backward|forward of 10.1016/j.jtho.2022.12.003','2026-12-05','one generation','62 forward, 61 backward','see C-Neuron2024','end of list','none','round 3'],
 ['C-LTL331','Europe PMC citations/references REST','citation: backward|forward of 10.1101/2025.05.14.653660 (PMID 40463134)','2026-12-05','one generation','0 forward, 33 backward','see C-Neuron2024','end of list','none','round 3; no PMID-based record for the Costea/Costea-like T-ALL patient rows beyond Costea2025 (tracked in round 1)']]
with open(LF,'a',newline='') as f: csv.writer(f,delimiter='\t',lineterminator='\n').writerows(L)
print('log lines added',len(L))
