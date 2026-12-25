import json,csv,re,os
W='/private/tmp/claude-107865/s/658345005886/scratchpad/pdx/'  # inputs also copied to pdx_scripts/inputs (geo summaries reduced to a PDX_MENTION flag; abstracts removed)
STUDY='/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433'
rows=[]; seen=set()
def add(rid,title,level,decision,code,note="",found=""):
    key=(rid,found)
    if key in seen: return
    seen.add(key)
    rows.append([rid,(title or "").replace("\t"," ").replace("\n"," ")[:250],level,decision,code,found,note])
TA='title/abstract'; FT='full text/metadata'; TT='title'
M={  # manual decisions: id -> (level, decision, code, note)
'34163070':(FT,'include','','pdx-001..004 (SA609, SA1035, SA535, SA532); seed S01'),
'28068316':(FT,'include','','pdx-005 (SA501 X3, X4); EGA EGAS00001002170 sample metadata'),
'28714990':(FT,'include','','pdx-009 (PDX1D Par vs EiR, 69 cells)'),
'43135724':(FT,'include','','pdx-007 (SA919); SA535 and SA609 arms noted in pdx-003, pdx-001'),
'39026273':(FT,'include (merged)','E7','10x scRNA time series of SA609, SA1035, SA535, SA604: merged into pdx-001, -002, -003, -006'),
'40060559':(TA,'exclude','E7','cisplatin-treated TNBC PDX scWGS: by abstract the Salehi/Aparicio series; data source not verified in full text'),
'37090647':(TA,'exclude','E7','PERT; time-series xenografts are the Salehi series (published 10.1038/s41467-024-52544-7)'),
'40196548':(TA,'exclude','E7','ECO-K reanalysis of serially passaged TNBC PDX (Salehi data)'),
'32572264':(TA,'exclude','E1','three ascites-derived xenografts, one scRNA time point each; ascites series belongs to patients stream'),
'39587361':(FT,'exclude','E1','Strand-seq of 5 PDXs, each one time point; patient sample vs PDX are two units (PROTOCOL 5) - open question Q-P1'),
'33591953':(FT,'exclude','E1','scRNA of 8 MPNST PDX at passage 5, one time point each'),
'37324492':(FT,'exclude','E1','PDAC PDX scRNA: control vs gemcitabine groups at the same end point (no second time point)'),
'40773595':(FT,'exclude','E1','G&T-seq of one untreated neuroblastoma PDX (one time point); time course only by MYCN FISH (one locus, E2)'),
'42210429':(FT,'exclude','E1','multiome of one PDX time point; PDX vs primary WGS is bulk'),
'33886505':(FT,'exclude','E2','STAR-FISH (ERBB2, PIK3CA) and CycIF: not genome-wide per-cell copy number'),
'21670474':(TA,'exclude','E2','CDKN2A locus FISH and bulk CNA arrays'),
'26084335':(TA,'exclude','E1','34 PDX cells, scRNA once; drug treatment in vitro'),
'40256931':(TA,'exclude','E1','ASCC PDX scRNA at one time; treated vs control tumours'),
'20511191':(TA,'exclude','E4','SKY of ependymoma xenograft reported in paper; no per-cell deposit; SKY time points not stated'),
'16155594':(TA,'exclude','E1','SKY of one subline'),
'16818704':(TA,'exclude','E1','cytogenetics of xenografts vs original tissue; no single-cell series'),
'25560784':(TA,'exclude','E1','G-banding of two xenografts, one time each'),
'16080955':(TA,'exclude','E1','cell line (other stream)'),
'15548691':(TA,'exclude','E5','mouse endothelial cells from xenografts'),
'19191266':(TA,'exclude','E1','cell line SKY, one time'),
'23433318':(TA,'exclude','E1','cell line SKY, one time'),
'21734803':(TA,'exclude','E5','rat cell line'),
'25537021':(TA,'exclude','E1','paired cultures from PDX at the same time; not time points'),
'42258786':(TA,'exclude','E1','resistant MTC cells (cell_lines stream); xenografts not sequenced per cell'),
'30017245':(FT,'include','','pdx-008 (MEL006 scDNA T0, T28; scRNA T0, T4, T28, Tres)'),
'40463134':(TA,'unresolved','','LTL331/331R PDX scRNA over seven stages (tier 2 candidate); accession not found in session - queue'),
'36170831':(TA,'unresolved','','GBM therapy-adapted PDX, scRNA at initiation, MRD, recurrence (tier 2 candidate) - queue'),
'36535627':(TA,'unresolved','','EGFR lung PDX DTP after 5-6 weeks erlotinib; whether baseline is a separate time point not checked - queue'),
'40294840':(TA,'unresolved','','PDAC PDX scRNA across time under gemcitabine (tier 2 candidate) - queue'),
'36890137':(TA,'unresolved','','AML patients and xenografts, longitudinal scRNA with monosomy detection; PDX part not checked - queue'),
'39510072':(TA,'unresolved','','GBM serial xenograft transplantation with scRNA; time points not checked - queue'),
'36316307':(TA,'unresolved','','U87 cell-line xenograft serial implantation, TMZ-R tumours scRNA; time points not checked - queue'),
'36482068':(TA,'exclude','E1','WHIM2 PDX scRNA vehicle vs erlotinib at 9 weeks (same time)'),
'31452835':(TA,'exclude','E1','neuroblastoma cell lines over passages (ddPCR); scRNA once'),
'38357092':(TA,'exclude','E1','one PDX scRNA; longitudinal data are liquid biopsies (bulk)'),
'36543880':(TA,'exclude','E1','patient bone marrow series (patients stream); xenografts for drug tests'),
'42990376':(TA,'exclude','E6','reanalysis of public datasets'),
'41485222':(TA,'exclude','E1','patient samples (patients stream)'),
'37745469':(TA,'exclude','E1','GBM neurosphere time courses (cell_lines stream); PDX once'),
'38658567':(TA,'exclude','E1','cell-line xenograft scRNA after therapy, one time'),
'32460812':(TA,'exclude','E1','primary + PDX vehicle/tipifarnib (GSE145137)'),
'35921474':(TA,'exclude','E5','longitudinal scRNA in GEMM (mouse); PDX not longitudinal by abstract'),
}
G={ # GEO / SRA / EGA / Zenodo / Synapse / dbGaP manual
'GSE293911':(TA,'exclude','E1','two PDX lines (MDA PCa 177-B, 189-1) from one patient before/after therapy = two units - open question Q-P1'),
'GSE232760':(TA,'exclude','E2','single-cell transposon insertion sites, not copy number'),
'GSE173339':(TA,'exclude','E1','cell lines and organoids (organoids/cell_lines streams)'),
'GSE188894':(TA,'exclude','E2','expression arrays of PDX spheroids'),
'GSE145137':(TA,'exclude','E1','primary + PDX vehicle/tipifarnib, one time each'),
'GSE273120':(TA,'exclude','E1','2 samples'),
'GSE274638':(TA,'exclude','E5','zebrafish rhabdomyosarcoma'),'GSE274639':(TA,'exclude','E5','zebrafish'),
'GSE212249':(TA,'exclude','E1','patient-derived cell lines (cell_lines stream)'),
'PRJEB13742':(FT,'exclude','E5','Bakker 2016: mouse T-ALL; human B-ALL primary vs xenograft = patient->PDX pair (Q-P1); nonhuman list'),
'PRJNA1404307':(TA,'exclude','E1','myeloma PDX compared with original patient sample (patient->PDX); preprint 10.64898/2026.10.14.755992'),
'PRJNA935426':(FT,'exclude','E1','osteosarcoma: each patient sample expanded one passage in mice; time series is patient-level (patients stream); dbGaP phs003209'),
'PRJNA454346':(TT,'exclude','E1','prostate organoids (organoids stream)'),
'PRJNA656356':(TT,'unresolved','','"WES of BRCA1-associated human PDX models (Single Cell)": no paper identified - queue'),
'PRJNA752223':(TA,'exclude','E1','PDX and CTC-derived xenografts = different units; bulk WGS'),
'PRJNA1482631':(TT,'unresolved','','AK1 TNBC PDX metastasis model: design not checked - queue'),'PRJNA1473615':(TT,'unresolved','','same as PRJNA1482631'),
'PRJNA1467604':(TT,'exclude','E2','KCNQ3 pan-cancer'),'PRJNA1247410':(TA,'exclude','E1','= GSE293911'),
'PRJNA1140207':(TT,'exclude','E1','= GSE273120'),'PRJNA753811':(TT,'exclude','E1','HeLa (cell_lines stream)'),
'PRJNA606183':(TA,'exclude','E1','= GSE145137'),'PRJNA547815':(TT,'exclude','E2','bulk WGS'),
'EGAS00001002170':(FT,'include','','pdx-005'),'EGAS00001003190':(FT,'include (merged)','E7','Laks 2019 PDX libraries: SA501, SA604, SA609, SA532, SA535 merged into rows; SA611 X3, SA995 X5 one passage (E1)'),
'EGAS00001004448':(FT,'include','','pdx-001..004'),'EGAS00001006343':(FT,'include','','pdx-005, pdx-006; HGSC PDX only passage 1 sublines (E1)'),
'EGAS00001007242':(FT,'include (merged)','E7','Kabeer 2024'),'EGAS50000001515':(FT,'include','','pdx-007'),
'EGAS50000002035':(FT,'include (merged)','E7','CX-5461 and cisplatin DLP of SA535, SA609 merged into pdx-003, pdx-001; hTERT lines to cell_lines; paper not identified'),
'EGAS50000000582':(FT,'include','','pdx-011, pdx-012'),
'EGAS50000001246':(FT,'exclude','E1','neuroblastoma PDX scDNA once per model; treated arms by bulk WES (study description); paper not found'),
'EGAS50000001040':(FT,'exclude','E1','G&T-seq of one untreated PDX'),
'EGAS00001003387':(TA,'unresolved','','clonealign TNBC PDX scRNA+scDNA: number of time points not checked - queue'),
'EGAS50000001534':(TA,'exclude','E2','bulk RNA of SA919/SA535 clones'),
'EGAS00001001944':(TA,'exclude','E1','CTCs and CDX, one time'),
'21456493':(TA,'exclude','E1','PDOX series (organoids stream found it); PDX scRNA not a time series'),
'19822548':(TT,'exclude','E5','myeloma mouse model; nonhuman list'),
'syn52146919':(TA,'exclude','E4','NF1 PNST project: data not yet released; system not stated'),
'phs001181.v1.p1':(TA,'exclude','E1','CLL patient (patients stream)'),'phs001268.v3.p1':(TA,'exclude','E6','SCI-seq method'),
}
T={ # tracking
'MED:30560892':(FT,'exclude','E2','TNBC xenograft treatment cohorts: bulk/targeted assays and single-cell-derived cultures'),
'MED:34548081':(TA,'exclude','E5','mouse CRC organoids serially transplanted'),
'MED:33452364':(TA,'exclude','E2','PDX-BRB4 long-term passages: bulk assays'),
'MED:31433055':(TA,'exclude','E2','CM PDX clonal evolution from bulk allele-specific CN'),
'MED:32099592':(FT,'exclude','E2','bulk sequencing of PDX metastasis'),
'MED:34590283':(TA,'exclude','E6','methods chapter'),
'MED:33790302':(TA,'exclude','E2','mass cytometry, not copy number'),
'MED:39514406':(FT,'unresolved','','Cambridge PDTX: scRNA of treated/regrown tumours; time-point structure not resolved - queue'),
'PPR:PPR1126529':(TA,'unresolved','','scWGS of 8 TNBC; source of data not checked - queue'),
'PPR:PPR1348338':(TA,'exclude','E1','cell lines and organoids (organoids stream listed it)'),
'PPR:PPR1300429':(TA,'exclude','E1','patient MPNST and recurrence (patients stream)'),
'MED:41563072':(TA,'exclude','E1','patients (patients stream)'),
'MED:40404288':(TA,'exclude','E6','model only'),
'MED:38871738':(TA,'exclude','E5','mouse models and isogenic cell lines'),
'MED:42835773':(TA,'exclude','E2','AML PDX platform: no single-cell copy number in abstract'),
'PPR:PPR1344068':(TA,'exclude','E1','myeloma PDX vs patient'),
'PPR:PPR909096':(TA,'exclude','E1','patients, one time'),'MED:40912251':(TA,'exclude','E1','patients, one time'),
'MED:42007974':(TA,'exclude','E1','patients, treatment-naive, one time'),
'MED:21464223':(TA,'exclude','E2','bulk genome-wide profiling (diagnosis vs xenograft)'),
'PPR:PPR1064339':(TA,'exclude','E6','method'),'PPR:PPR991478':(TA,'exclude','E6','method'),
'MED:32401198':(TA,'exclude','E1','patients, one time'),
'MED:25532760':(TT,'exclude','E2','barcoding'),'MED:30770823':(TT,'exclude','E2','barcoding'),'MED:28526679':(TT,'exclude','E2','barcoding'),'MED:28396495':(TT,'exclude','E2','barcoding'),
'MED:28991255':(TT,'exclude','E2','bulk CNA'),'MED:33414553':(TT,'exclude','E2','bulk CNA'),'MED:35484194':(TT,'exclude','E2','bulk CNA'),'MED:30587497':(TT,'exclude','E2','bulk multiregion'),
'MED:25470049':(FT,'exclude','E2','seed S18: single-cell SNV genotyping only'),
'MED:34163070':(FT,'include','','seed S01'),'MED:31730858':(FT,'include (merged)','E7','seed S03'),'MED:36289342':(FT,'include','','seed S04'),
'MED:39353885':(TA,'exclude','E7','PERT published version (Salehi series)'),'MED:41805696':(TA,'exclude','E7','ECO-K published version'),
'PPR:PPR1109273':(TA,'include (merged)','E7','preprint of iScience 2026 (pdx-007)'),'PPR:PPR983047':(TA,'exclude','E7','as PMID 40060559'),
'PPR:PPR994048':(TA,'exclude','E7','ECO-K preprint'),'MED:39587361':(FT,'exclude','E1','see PubMed record'),
'MED:21670474':(TA,'exclude','E2','see PubMed record'),
}
# 1 PubMed
pm=json.load(open(W+'pm_recs.json'))
for k,lab in [('pm_T1','PM-T1'),('pm_T2','PM-T2'),('pm_T3','PM-T3')]:
    for i,r in pm[k]:
        m=M.get(i,(TA,'exclude','T-OUT','no xenograft series with single-cell data in title/abstract'))
        add(i,r['title'],*m,found=lab)
for k,lab in [('pm_T2sup.json','PM-T2sup'),('pm_T2sup2.json','PM-T2sup2')]:
    d=json.load(open(W+k))
    for i in d['ids']:
        r=d['recs'].get(i,{})
        m=M.get(i,(TT,'exclude','T-OUT','title/flag screen: no xenograft time series with single-cell data'))
        add(i,r.get('title',''),*m,found=lab)
# 2 EPMC preprints
ep=json.load(open(W+'ep_recs.json'))
EPM={'10.1101/2023.09.19.558329':(TA,'include (merged)','E7','Kabeer preprint'),'10.1101/2025.10.27.684911':(TA,'include (merged)','E7','preprint of pdx-007'),
 '10.1101/2025.02.24.639589':(TA,'exclude','E7','as 40060559'),'10.1101/2023.04.10.536250':(TA,'exclude','E7','PERT preprint'),'10.1101/2025.03.23.644809':(TA,'exclude','E7','ECO-K'),
 '10.1101/2020.05.08.081349':(TA,'include (merged)','E7','Salehi 2021 preprint'),'10.64898/2026.04.28.721240':(TA,'unresolved','','scUnique (ongoing CIN): data source not checked - queue'),
 '10.1101/2023.01.10.523259':(TA,'unresolved','','preprint of 39514406 (Cambridge PDTX) - queue'),'10.1101/2023.01.10.523464':(TA,'exclude','E7','TreeAlign: Aparicio/Shah PDX data reuse (title level)'),
 '10.64898/2026.01.05.697006':(TA,'exclude','E1','PDOX: organoids stream'),'10.1101/2020.12.04.20242818':(TA,'exclude','E1','MPNST preprint'),
 '10.1101/2020.09.25.314229':(TA,'exclude','E1','Lukow 2021 cell lines (cell_lines stream)'),'10.1101/2023.06.10.544434':(TA,'unresolved','','chromosome arm aberrations in breast cancer: data source not checked - queue'),
 '10.1101/2022.08.05.502978':(TA,'exclude','E6','modelling'),'10.1101/2020.01.14.906453':(TA,'exclude','E6','LACE method (title level)'),
 '10.1101/2024.02.26.582054':(TA,'exclude','E1','organoids stream (CRC mutation rates)')}
for k,lab in [('ep_T1','EP-T1'),('ep_T2','EP-T2'),('ep_T3','EP-T3')]:
    for h in ep[k]['hits']:
        m=EPM.get(h[1],(TT,'exclude','T-OUT','title level: not a xenograft single-cell time series'))
        add(h[1] or h[0],h[2],*m,found=lab)
# 3 GEO
geo=json.load(open(W+'geo_recs.json'))
for k,lab in [('geo_T1','GEO-T1'),('geo_T2','GEO-T2')]:
    for r in geo[k]:
        txt=(r['title'] or '')+' '+(r['summary'] or '')
        if r['acc'] in G: m=G[r['acc']]
        elif re.search(r'xenograft|PDX|PDXs|patient-derived|SA\d{3}',txt,re.I): m=(TA,'exclude','T-OUT','PDX mentioned but no xenograft time series with single-cell data in summary')
        else: m=(TA,'exclude','T-OUT','no xenograft/PDX in title or summary (other streams)')
        add(r['acc'],r['title'],*m,found=lab)
# 4 SRA / BioProject
for acc,t in [('PRJEB13742','Single cell genome sequencing of murine and human leukemia cells to identify copy number variations in individual cells'),('PRJNA1404307','Patient-derived xenografts in multiple myeloma'),('PRJNA935426','Structurally complex osteosarcoma genomes exhibit limited heterogeneity within individual tumors and across evolutionary time'),('PRJNA454346','Establishment and characterization of prostate cancer organoids')]:
    add(acc,t,*G[acc],found='SRA-T1-pdx')
for acc,t in [('PRJNA1482631','AK1 TNBC PDX [WES]'),('PRJNA1473615','AK1 TNBC PDX'),('PRJNA1467604','KCNQ3 pan-cancer'),('PRJNA1247410','Paired PDX prostate'),('PRJNA1140207','Dasatinib BRAF/MEK'),('PRJNA753811','HeLa single-clonal growth'),('PRJNA752223','NSCLC PDX and CDX WGS'),('PRJNA656356','WES of BRCA1-associated human PDX models (Single Cell)'),('PRJNA606183','scRNA chemo-resistant bladder cancer'),('PRJNA547815','WGS pediatric ALL relapsing into AML')]:
    add(acc,t,*G[acc],found='BP-pdx')
# 5 EGA
ega={s['accession_id']:s for s in json.load(open(W+'ega_all.json'))}
hits=json.load(open(W+'ega_hits.json'))['hits']
qmap={'single cell whole genome':'EGA-q1','single-cell DNA':'EGA-q2','scDNA':'EGA-q3','DLP':'EGA-q4','copy number single cell':'EGA-q5','scWGS':'EGA-q6','longitudinal single cell':'EGA-q7'}
for q,lst in hits.items():
    for a in lst:
        s=ega[a]; txt=' '.join(str(s.get(x) or '') for x in ['title','description'])
        if a in G: m=G[a]
        elif re.search(r'xenograft|\bPDX|patient.derived',txt,re.I): m=(TA,'exclude','T-OUT','PDX/organoid mentioned; no xenograft time series with single-cell data in study text')
        else: m=(TA,'exclude','T-OUT','no xenograft in study text (other streams)')
        add(a,s['title'],*m,found=qmap[q])
# 6 dbGaP, Zenodo, Synapse
add('phs001268.v3.p1','Sequencing Thousands of Single Cell Genomes with Combinatorial Indexing',*G['phs001268.v3.p1'],found='DBGAP')
add('phs001181.v1.p1','Single-Cell DNA and RNA Sequencing over A 29-Year Period of A CLL Patient',*G['phs001181.v1.p1'],found='DBGAP')
for h in json.load(open(W+'zenodo.json'))['hits']:
    m=G.get(str(h['id']),(TT,'exclude','T-OUT','title level'))
    add('zenodo:'+str(h['id']),h['title'],*m,found='ZEN')
add('syn52146919','NF1-associated peripheral nerve sheath tumors at single cell resolution',*G['syn52146919'],found='SYN-2')
add('syn22314729','Genomic Variants (single cell Whole Genome Sequencing) - brain neurons',TA,'exclude','E8','normal brain neurons',found='SYN-1')
add('syn25569736','MSK SPECTRUM',TT,'exclude','E1','patients, one surgery (patients stream)',found='SYN-4')
# 7 tracking
tr=json.load(open(W+'track_round1.json'))
p1=re.compile(r'xenograft|PDX|patient.derived',re.I)
p2=re.compile(r'single.cell (DNA|genom|whole|copy|sequenc|karyo)|single.nucleus (DNA|genom|whole)|scDNA|scWGS|DLP|copy.number|karyotyp|aneuploid|chromosomal instab',re.I)
for k,v in tr.items():
    rid=k if ':' in k and not k.startswith('10.') else k
    idd=f"{v.get('src')}:{v.get('id')}"
    via='; '.join(v['via'][:3])
    if idd in T: m=T[idd]
    elif p1.search(v.get('title') or '') or p2.search(v.get('title') or ''): m=(TT,'exclude','T-OUT','title read (flagged): not a human xenograft time series with single-cell data')
    else: m=(TT,'exclude','T-OUT','title filter: no xenograft or single-cell copy-number term')
    add(idd if v.get('id') else k,v.get('title'),*m,found='citation: '+via)
with open(STUDY+'/survey/raw/pdx_screening.tsv','w',newline='') as f:
    w=csv.writer(f,delimiter='\t',lineterminator='\n')
    w.writerow(['record_id','title','level','decision','exclusion_code','found_in','note'])
    w.writerows(rows)
import collections
print(len(rows)); print(collections.Counter(r[3] for r in rows)); print(collections.Counter(r[4] for r in rows))
print(collections.Counter(r[5].split(':')[0] if r[5].startswith('citation') else r[5] for r in rows))
