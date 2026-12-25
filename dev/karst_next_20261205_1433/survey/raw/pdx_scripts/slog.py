import json,csv
W='/private/tmp/claude-107865/s/658345005886/scratchpad/pdx/'
STUDY='/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433'
Q=json.load(open(W+'queries.json')); ep=json.load(open(W+'ep_recs.json')); R=json.load(open(W+'repo_ids.json'))
s1=json.load(open(W+'pm_T2sup.json')); s2=json.load(open(W+'pm_T2sup2.json'))
sra=json.load(open(W+'sra_T1_pdx.json')); bp=json.load(open(W+'bioproject_pdx.json')); zen=json.load(open(W+'zenodo.json')); gap=json.load(open(W+'dbgap.json'))
D='2026-12-05'
L=[]
L.append(['PM-T1','PubMed (E-utilities esearch, sort=relevance)',Q['pm_T1'],D,'date range in string (2010/01/01 to 3000)','33','33','end of list (33)','pdx-001..004; pdx-005; pdx-007; pdx-009','PROTOCOL 6.2 string as written with stream block PDX'])
L.append(['PM-T2','PubMed (E-utilities esearch, sort=relevance)',Q['pm_T2'],D,'2010/01/01 to 3000','19','19','end of list (19)','none (Kabeer 2024 merged)',''])
L.append(['PM-T3','PubMed (E-utilities esearch, sort=relevance)',Q['pm_T3'],D,'1996/01/01 to 3000','11','11','end of list (11)','none',''])
for k,lab in [('ep_T1','EP-T1'),('ep_T2','EP-T2'),('ep_T3','EP-T3')]:
    L.append([lab,'Europe PMC REST search (preprints)',ep[k]['query'],D,'SRC:PPR; FIRST_PDATE range in string',str(ep[k]['count']),str(len(ep[k]['hits'])),'end of list','pdx-007 (preprint) only' if lab=='EP-T1' else 'none','PubMed string with [tiab] removed; Europe PMC matches full text of preprints, hence many off-topic hits'])
L.append(['GEO-T1','GEO DataSets (E-utilities db=gds)',R['geo_T1']['query'],D,'Organism and entry type in string',R['geo_T1']['count'],R['geo_T1']['count'],'end of list (all summaries read by script; PDX-mention records read manually)','none','records without xenograft/PDX in title or summary marked T-OUT (other streams)'])
L.append(['GEO-T2','GEO DataSets (E-utilities db=gds)',R['geo_T2']['query'],D,'as GEO-T1',R['geo_T2']['count'],R['geo_T2']['count'],'end of list','none','tier-2 variant'])
L.append(['SRA-T1','SRA (E-utilities db=sra)',R['sra_T1']['query'],D,'as written',R['sra_T1']['count'],'0','not screened (124,603 runs; no relevance order)','none','replaced for this stream by SRA-T1-pdx (new line, reason: size)'])
L.append(['SRA-T1-pdx','SRA (E-utilities db=sra)',sra['query'],D,'stream-restricted variant of SRA-T1',sra['count'],'4 studies (164 runs)','end of list','none','new string: last group replaced by (xenograft OR PDX) because SRA-T1 returned 124,603 runs'])
L.append(['BP-pdx','BioProject (E-utilities db=bioproject)',bp['query'],D,'added source line',bp['count'],bp['count'],'end of list','none','added: BioProject search for PDX single-cell DNA projects'])
for q,lab in [('single cell whole genome','EGA-q1'),('single-cell DNA','EGA-q2'),('scDNA','EGA-q3'),('DLP','EGA-q4'),('copy number single cell','EGA-q5'),('scWGS','EGA-q6'),('longitudinal single cell','EGA-q7')]:
    n=len(json.load(open(W+'ega_hits.json'))['hits'][q])
    L.append([lab,'EGA metadata API (all 10,902 study records downloaded; free text matched locally on title+description+abstract)',q,D,'all words present (q1,q2,q5,q7); whole-word match (q3,q4,q6)',str(n),str(n),'end of list','pdx-001..007, pdx-011..012 via EGAS00001002170, -3190, -4448, -6343, -7242, EGAS50000001515, -0582' if lab in('EGA-q1','EGA-q5') else '','EGA web search refuses automated use; local match on https://metadata.ega-archive.org/studies?limit=1000&offset=k'])
L.append(['DBGAP','dbGaP (E-utilities db=gap)',gap['query'],D,'as written',gap['count'],'2 studies','end of list','none',''])
L.append(['ZEN','Zenodo REST API (type=dataset and resource_type.type=dataset)',zen['query'],D,'size 25 per page (API limit for anonymous use)','9 + 18','18 unique','end of list','none',''])
for i,q in enumerate(['single cell DNA','scDNA','single cell copy number','DLP'],1):
    L.append([f'SYN-{i}','Synapse REST search (POST /repo/v1/search)',q,D,'top 100 hits by Synapse relevance','10000' if i in(1,3) else ('1' if i==2 else '7'),'40' if i in(1,3) else ('1' if i==2 else '7'),'first 40 hits read; no PDX project in them' if i in(1,3) else 'end of list','none',''])
L.append(['HTAN','HTAN data portal','Assay facet scDNA / Single Cell DNA / WGS; Biospecimen Timepoint',D,'','not run','0','not run','none','DEVIATION: explore pages returned no facet values to WebFetch (JavaScript); not settled'])
L.append(['PM-T2sup','PubMed (E-utilities, sort=relevance)',s1['query'],D,'2010/01/01 to 3000',s1['count'],str(len(s1['ids'])),'end of list','pdx-008','NEW LINE (deviation): tier-2 data can be made from any scRNA (I3), but T2 requires CNV words; TIME block narrowed'])
L.append(['PM-T2sup2','PubMed (E-utilities, sort=relevance)',s2['query'],D,'2010/01/01 to 3000',s2['count'],str(len(s2['ids'])),'300 of 356 (no include among the last 200 screened)','none','NEW LINE (deviation): as PM-T2sup with the full TIME block'])
for name,n_c,n_r in [('Salehi2021 10.1038/s41586-021-03648-3',133,42),('Laks2019 10.1016/j.cell.2019.10.026',230,48),('Funnell2022 10.1038/s41586-022-05249-0',127,66),('Eirew2015 10.1038/nature13952',506,25),('Zahn2017 10.1038/nmeth.4140',173,50),('Kabeer2024 10.1186/s13059-024-03318-3',11,64),('Xue2017 10.1038/nm.4369',151,48),('iScience2026 10.1016/j.isci.2026.118229',0,74),('Rambow2018 10.1016/j.cell.2018.06.025',694,55),('Costea2025 10.1038/s41467-025-61222-1',5,53)]:
    L.append(['C-'+name.split()[0],'Europe PMC citations/references REST','citation: backward|forward of '+name.split()[1],D,'one generation','%d forward, %d backward'%(n_c,n_r),'all titles (2,198 unique over all ten papers)','end of list','none new','title screen: 372 titles matched a xenograft or single-cell copy-number term and were read; 33 abstracts read; others excluded at title (T-OUT)'])
with open(STUDY+'/survey/raw/pdx_search_log.tsv','w',newline='') as f:
    w=csv.writer(f,delimiter='\t',lineterminator='\n')
    w.writerow(['line_id','source','exact_string','date_run','filters','hits','records_screened','stop_position','includes','note'])
    w.writerows(L)
print(len(L))
