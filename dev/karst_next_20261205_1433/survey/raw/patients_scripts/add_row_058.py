# Append patients-058 (PMID 31113842) to patients.tsv; checks this row's quotes only (other sources deleted).
import xml.etree.ElementTree as ET, json, re
STUDY='/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433'
ab=' '.join(''.join(e.itertext()) for e in ET.parse('a31113842.xml').getroot().findall('.//Abstract/AbstractText'))
bp=json.load(open('bp448888.json'))['result']['448888']; bpt=bp['project_title']+' '+bp['project_description']
sra=' '.join(re.search(r'<Title>(.*?)</Title>',v['expxml']).group(1) for k,v in json.load(open('sra448888.json'))['result'].items() if k!='uids')
SRC={'ABS':ab,'BP':bpt,'SRA':sra}
n=lambda s:' '.join(s.split())
def F(v,q,l,src):
    assert n(q) in n(SRC[src]), q; return (v,q,l)
PM='https://pubmed.ncbi.nlm.nih.gov/31113842/ (Abstract: Experimental Design)'
BPL='https://www.ncbi.nlm.nih.gov/bioproject/PRJNA448888'
SRL='https://www.ncbi.nlm.nih.gov/sra?term=PRJNA448888 (run titles; BioSample isolate/tissue attributes)'
NX=lambda l:('not extracted','',l)
r={'row_id':'patients-058','stream':'patients','data_set_name':'Small cell lung cancer, single circulating tumour cells during chemotherapy (WGS and WES of single CTCs)',
 'unit_id':'Patients 01-49 (BioSample isolates); serial CTCs per patient not labelled by time point in metadata',
 'doi_primary':'10.1158/1078-0432.ccr-18-3571','doi_other':'','papers':'Su Z et al. Clin Cancer Res 2019','found_via':'PubMed T1 query rank 346 (was needs_browser); main-session message 2026-12-05 (SRA PRJNA448888)','tier':'1','use_tier':'','b3_status':'',
 'notes':'source_blood_ctc. Design, sample and data sections only (unseen-set rule); full text (Clin Cancer Res) not open, so per-patient time points and dates were not read: the main session reports at least one patient with 4 time points (not verified by B2). SRA/BioSample metadata label single CTCs as "Circulating tumor cells 1..n" per patient, which is a cell index, not a time point. 68 single-CTC WGS, 103 single-CTC WES, plus tissue, bulk-CTC and leukocyte libraries. Possibly related BioProject PRJNA471016 (patients-053, single-cell WES of tumour) is a different project. For B3: check time points in the full text.'}
f={
 'system':F('patient (circulating tumour cells)','CTCs were captured from each patient with CellSearch system.',PM,'ABS'),
 'tissue':F('small cell lung cancer','48 consecutively diagnosed patients with SCLC were recruited for this study.',PM,'ABS'),
 'technology':F('single-CTC whole-genome and whole-exome sequencing (CellSearch capture; amplification not extracted)','single-cell sequencing of circulating tumor cells',BPL,'BP'),
 'cn_resolution':NX(PM),
 'n_timepoints':F('2 or more (during chemotherapy); per-patient number not in metadata (main session: >=4 for one patient, unverified)','were monitored by single-cell sequencing of CTCs during chemotherapy',PM,'ABS'),
 'timepoint_labels':NX(PM),'interval_days':NX(PM),
 'interval_passages':('not applicable (patient; no culture passages)','','survey/PROTOCOL.md section 9 (Units)'),
 'interval_divisions_est':NX(PM),'doubling_time_hours':NX(PM),
 'cells_per_timepoint_qc':F('68 single-CTC WGS and 103 single-CTC WES libraries over all patients (per time point not extracted; Patient 03 has 21 WGS cells)','WGS of human: single circulating tumor cell',SRL,'SRA'),
 'treatment':F('chemotherapy (first line)','during chemotherapy',PM,'ABS'),
 'ploidy_or_wgd':('not extracted (results not read)','',PM),
 'lineage_structure':F('serial (blood draws during chemotherapy)','We monitored genomic alterations in SCLC patients on chemotherapy by single-cell sequencing of circulating tumor cells.',BPL,'BP'),
 'access':('open (SRA)','',BPL),'accession':('PRJNA448888','',BPL),'licence':('not reported','',BPL),
 'has_processed_cn_matrix':('no (raw reads only)','',SRL),
 'seen_by_karst':('no','derived: tissue "SCLC CTCs" matches none of the INVENTORY sets (Salehi lines, GBM, Ovarian, HNSC, Melanoma, Kester colon organoids, Curtis gastric organoids); inputs: INVENTORY summary table','dev/realdata_provenance_20261205/INVENTORY.md (Summary: label and last development use per data set)')}
for k,(v,q,l) in f.items(): r[k],r[k+'_quote'],r[k+'_link']=v,q,l
p=f'{STUDY}/survey/raw/patients.tsv'
hdr=open(p).readline().rstrip('\n').split('\t')
assert not any(l.startswith('patients-058\t') for l in open(p))
with open(p,'a') as fh: fh.write('\t'.join(str(r.get(h,'')).replace('\t',' ') for h in hdr)+'\n')
print('appended; quotes checked:',sum(1 for k,(v,q,l) in f.items() if q and not q.startswith('derived')))
