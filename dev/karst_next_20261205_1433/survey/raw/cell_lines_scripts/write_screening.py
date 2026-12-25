# Builds survey/raw/cell_lines_screening.tsv from the saved query results (scratch JSON) and manual decisions.
# Run: python3 -I write_screening.py <scratch_dir> <out.tsv>
import json, csv, sys, os
d = sys.argv[1]
pm = json.load(open(os.path.join(d,'pm.json'))); recs = json.load(open(os.path.join(d,'recs.json')))
ep = json.load(open(os.path.join(d,'epmc.json'))); geo = json.load(open(os.path.join(d,'geo.json')))
sra = json.load(open(os.path.join(d,'sra.json')))
DEF = ('exclude','SCR','title/abstract: not a human cell line followed at >=2 time points with per-cell copy number (patient/PDX/organoid-only, single time point, bulk, method or unrelated)')
M = {  # manual decisions: id -> (decision, code, reason)
 # PubMed
 '42856523':('exclude','E5','mouse iNKT cells and mESCs; side list'),
 '36289492':('exclude','E1','19 HAP1 lines each karyotyped once (M-FISH); passage numbers differ between lines, not within a line'),
 '35752636':('exclude','E1','scCNVseq once per line (ENA PRJEB44785); MiaPaCa2 from three labs are not time points; PDO passages go to organoids (shared_papers)'),
 '33905021':('exclude','E2','time course by bulk exome; single-cell part is targeted SNV sequencing'),
 '39229204':('include','','cell_lines-007, cell_lines-008 (preprint of 10.1038/s41388-024-03212-z)'),
 '39483900':('include','','same study as 39229204 (Research Square version)'),
 '39578659':('include','','same study as 39229204 (Oncogene version, primary)'),
 '32911681':('include','','cell_lines-014 (tier 2, scRNA at T1-T3)'),
 '28068316':('exclude','E1','DLP method; cell lines one time point; passage dynamics are xenografts (PDX stream)'),
 '32150835':('exclude','E1','U2-OS sublines without stated sampling times; VA-13 control from another study (Sakellariou 2013); open question'),
 '37090647':('exclude','E7','PERT; serially passaged cell lines are the Salehi/Funnell 184-hTERT series (cell_lines-001..003)'),
 '29061642':('exclude','E2','FaDu: locus FISH and targeted NGS only'),
 '41175874':('exclude','E2','acquired-resistant melanoma lines; CNVs from bulk; single-cell CN not described in abstract'),
 '41727087':('maybe','Q','86,239 scWGS cells incl. 9 experimental systems; whether new cell-line time series exist not checked (queue)'),
 '41929227':('maybe','Q','ecDNA single-cell multiomics under CHK1i selection; full text unreadable (bioRxiv 403); likely ecDNA-locus only (queue)'),
 '36906590':('exclude','E1','GBM lines characterised once (SKY)'),
 '32205176':('exclude','E1','primary cultures from primary and recurrent tumour are different cultures; bulk multi-omics'),
 '37662291':('exclude','E2','LTED lines vs parental: bulk WGS/RNA'),'37897495':('exclude','E2','same as 37662291'),
 '40167268':('exclude','E1','eccDNA; resistant MM lines scRNA/scATAC; no time series stated'),
 '34433064':('exclude','E1','scATAC of drug-naive vs drug-resistant leukemic T cells; not checked as same line over time (queue low priority)'),
 '33068522':('exclude','E6','DNTR-seq method'),
 '34247147':('exclude','E4','Kashima 2021: H1975/PC9 parental, OR30, OR2000 scRNA/scATAC; no accession found'),
 '37324492':('exclude','OOS','PDX models (PDX stream)'),
 '32721119':('maybe','Q','HEK293T SKY before and after TLX vector; full text not checked (tier 3 queue)'),
 '32669109':('exclude','E1','Eyler 2020: scRNA only at day 28; other days bulk barcodes'),
 '39677655':('exclude','E2','iPSC chr12 single-probe FISH'),
 '24282558':('exclude','E2','chr7 single-locus FISH'),
 '24119551':('exclude','E2','melanoma clones by bulk arrays'),
 '31447068':('exclude','E2','bulk WGS of T-cell line clones'),
 '40773595':('exclude','E2','ecDNA MYCN locus quantification'),
 '28714990':('exclude','OOS','PDX (PDX stream)'),
 '32555901':('exclude','E2','no copy number data'),
 '37803452':('exclude','E5','mouse liver; side list'),'38766154':('exclude','E5','mouse fibroblasts; side list'),
 '41597190':('exclude','E1','two isogenic lines from one patient before/after RT, each profiled once by scRNA'),
 '39622638':('exclude','E2','snCUT&RUN, no CN'),
 '40196548':('exclude','E7','reanalysis of Salehi series'),
 '40667108':('exclude','E6','ALFA-K method (uses Salehi data)'),'41455703':('exclude','E6','ALFA-K method'),
 '26780865':('exclude','E8','MSC normal'),'18419597':('exclude','E8','adipose stem cells normal'),'30366433':('exclude','E8','endometrial MSC'),
 '24357832':('exclude','E8','MSC'),'19750258':('exclude','E8','MSC'),'35356283':('exclude','E8','MSC'),
 '12775915':('maybe','Q','Struski 2003 ovarian lines and chemoresistant derivatives, cytogenetic evolution (tier 3 queue)'),
 '12532417':('maybe','Q','Kotchetkov 2003 neuroblastoma resistant derivatives, karyotype changes (tier 3 queue)'),
 '12697993':('maybe','Q','Weise 2002 sensitive vs resistant T-ALL lines M-FISH (tier 3 queue)'),
 '19446745':('maybe','Q','Salido 2009 NCI-H69 vs H69AR SKY (tier 3 queue)'),
 '15218237':('maybe','Q','Bylund 2004 HEK293 cytogenetic stability over passages (tier 3 queue)'),
 '31332273':('maybe','Q','Binz 2019 293 cells before and after irradiation M-FISH (tier 3 queue)'),
 '12550772':('maybe','Q','Wiegant 2002 M-FISH in vitro progression of common lines (tier 3 queue)'),
 '15492826':('maybe','Q','Hu 2004 doxorubicin-resistant HCC SKY (tier 3 queue)'),
 '19426152':('maybe','Q','Zimonjic 2009 Hep3B TGF-beta resistance SKY (tier 3 queue)'),
 '10564593':('maybe','Q','Knutsen 2000 mitoxantrone-resistant lines (tier 3 queue)'),
 '16675563':('maybe','Q','Li 2006 glioma resistance SKY (tier 3 queue)'),
 '15580308':('maybe','Q','Abdel-Rahman 2005 HCA7 MMR restoration, translocations over time (tier 3 queue)'),
 '12717429':('maybe','Q','Dowen 2003 HPV keratinocytes passages (tier 3 queue)'),
 '16729884':('maybe','Q','Rao 2006 immortalized HMEC cytogenetics (tier 3 queue)'),
 '16965960':('maybe','Q','Varella-Garcia 2006 telomerase-induced leiomyoma lines (tier 3 queue)'),
 '15034869':('maybe','Q','Zitzelsberger 2004 radiation-transformed RPE lines (tier 3 queue)'),
 '20428235':('maybe','Q','Hovatta 2010 hESC lines genomic changes (tier 3 queue)'),
 '21544441':('maybe','Q','Ozen 1996 prostate carcinogenesis model passages (tier 3 queue)'),
 '11836559':('exclude','E1','MCF-7 strains from different labs (not time points)'),
 '14695175':('exclude','E1','NCI-60 karyotypes once'),
 '22161874':('exclude','E5','mouse epithelial cells; side list'),'26254261':('exclude','E5','mouse NIH/3T3; side list'),
 '15703817':('exclude','E5','mouse; side list'),'15258806':('exclude','E5','mouse MEFs; side list'),
 '12660031':('exclude','E5','mouse; side list'),'22559978':('exclude','E5','mouse'),'11861397':('exclude','E5','mouse'),
 '16102579':('exclude','E5','mouse'),'19389504':('exclude','E5','mouse'),'11474192':('exclude','E5','mouse'),'21734803':('exclude','E5','rat'),
 '38499266':('exclude','E5','rat'),'39206452':('exclude','E5','Drosophila'),
}
EPM = {  # Europe PMC preprints by id
 'PPR1212543':('exclude','E4','scUnique: PEO1 parent + 6 single-cell clones (up to 75 days) by mDLP+; ENA PRJEB111889 stated but not public on 2026-12-05; recheck'),
 'PPR1126529':('maybe','Q','Hernando 2025: induced-CIN models; full text unreadable (bioRxiv 403) (queue)'),
 'PPR1251756':('exclude','E6','SCOUT synthetic WGS resource (Q4 paper; patients stream screens it)'),
 'PPR1008455':('include','','cell_lines-006 (dATAC SW620)'),
 'PPR733731':('exclude','E4','Guscott 2023: Kuramochi and OCM66 parental + clones (~22 divisions); no accession; successor 10.64898/2026.10.16.759545 in queue'),
 'PPR722396':('include','','cell_lines-009 (KaryoTap; Q1)'),
 'PPR897915':('maybe','Q','CIOV1-3 HGSOC lines over passages; probably bulk tracking; full text unreadable (queue)'),
 'PPR423846':('maybe','Q','BRAF ecDNA/HSR plasticity in melanoma lines; single-cell CN not checked (queue)'),
 'PPR693850':('exclude','E1','ecDNA co-segregation imaging and single-cell sequencing at one time (abstract)'),
 'PPR600838':('exclude','E1','neuroblastoma lines DNA+RNA same cell, one time point (abstract)'),
 'PPR1082574':('exclude','E5','Leishmania; side list'),
 'PPR727697':('exclude','OOS','TNBC time series with co-measured scDNA: PDX/Shah lab (PDX stream)'),
 'PPR551565':('exclude','E1','KaryoCreate: engineered aneuploidy, no time series of single-cell CN (abstract)'),
 'PPR484718':('exclude','E1','motor-based missegregation method; single time'),
 'PPR772396':('exclude','E1','iPSC 1q31.3 variant subclones characterised once'),
 'PPR594976':('exclude','E1','ReDACT isogenic lines, no time series'),
 'PPR1243833':('exclude','OOS','patient samples (DNTR-seq co-sequencing)'),
 'PPR1300429':('exclude','OOS','MPNST patient primary and recurrence (patients stream)'),
}
GEOM = {
 'GSE270567':('include','','cell_lines-007, cell_lines-008'),
 'GSE122743':('include','','cell_lines-011, cell_lines-012'),
 'GSE221180':('include','','cell_lines-013'),'GSE221171':('include','','cell_lines-013 (10x arm)'),
 'GSE193437':('exclude','E2','Hintzen 2022 bulk RNA; scWGS in ENA PRJEB49640 covers parental and one clone without stated age (E1)'),
 'GSE282370':('exclude','E1','iPSC AML-CK model scRNA; time axis not stated in summary (queue low)'),
 'GSE346002':('exclude','E2','fusion-derived clonal populations by bulk low-pass WGS'),
 'GSE286212':('exclude','E1','cell-cell fusion mapping; single time (summary)'),
 'GSE254936':('exclude','E2','in vitro evolution 50 passages; bulk low-coverage WGS and aCGH'),
 'GSE102647':('exclude','E2','Wangsa 2018 NanoString bulk expression (data set itself is cell_lines-010)'),
 'GSE75088':('exclude','E1','fibroblast sister-cell pairs after one division (one generation)'),
 'GSE81394':('exclude','E2','near-tetraploid clones; expression arrays'),
 'GSE311521':('exclude','E1','pan-cancer cell line atlas, one time per line'),
 'GSE116180':('exclude','E3','serial spheroids: targeted single-cell DNA panel'),
 'GSE112873':('exclude','E8','irradiated fibroblast clones (bulk)'),'GSE112812':('exclude','E8','irradiated fibroblast clones (bulk)'),
 'GSE25925':('exclude','E2','hESC/iPSC CNV by bulk arrays'),'GSE120794':('exclude','E2','hPSC mutations bulk'),
}
SRAM = {
 'PRJNA1399717':('exclude','E1','CP-A Barrett lineage: parental, Cas9, 3 TP53-KO clones and p16-KO/dnMCAK derivatives, 24 cells each, one sampling each, no stated ages (like Hintzen); flag for main session'),
 'PRJNA200694':('exclude','E1','HG008-T single passage p23'),
 'PRJNA821311':('exclude','OOS','Shah HGSC patients (patients stream)'),
 'PRJNA1276620':('exclude','OOS','patient samples dbGaP phs004102'),
 'PRJNA645018':('exclude','OOS','Kester organoids (organoids stream; seen)'),
 'PRJEB13742':('exclude','OOS','B-ALL patient cells'),
 'PRJNA561434':('exclude','E8','single sperm'),
 'PRJNA1404307':('exclude','OOS','PDX'),
 'PRJNA935426':('exclude','OOS','osteosarcoma patients'),
 'PRJNA448377':('exclude','OOS','MSK patient samples'),
 'PRJNA1546019':('exclude','E1','KOLF2.1J iPSC parental, one run'),
}
EXTRA = [  # found by helpers / tracking, not in the query results above
 ('10.1038/s41586-021-03648-3','Salehi 2021 Clonal fitness inferred from time-series modelling of single-cell cancer genomes','seed S01','full text','include','','cell_lines-001, -002'),
 ('10.1016/j.cell.2019.10.026','Laks 2019 Clonal decomposition and DNA replication states (DLP+)','seed S03','full text','maybe','Q','184-hTERT series = Salehi lines; OV2295 / OV2295(R2) / TOV2295(R) lines (Zenodo 3445364, per-cell CN file listed): time relation of the three lines not stated in Laks; needs source of the lines'),
 ('10.1038/s41586-022-05249-0','Funnell 2022 Single-cell genomic variation induced by mutational processes','seed S04','full text','superseded','','round1 row cell_lines-003 removed by ruling 2 (see round2 line); SA906 extras merged into cell_lines-002'),
 ('10.1016/j.devcel.2021.07.009','Lukow 2021 CIN accelerates evolution of resistance','seed S15','full text','include','','cell_lines-004, -005'),
 ('10.1093/nargab/lqaa016','Andor 2020 gastric cancer lines scDNA+scRNA','seed S16','full text + SRA','exclude','E1','one scDNA library per line (PRJNA498809, 9 runs); SNU-16/SNU-668 have scDNA and scRNA at different passages (mixed tiers; open question)'),
 ('10.1093/carcin/bgy068','Wangsa 2018 single cell-derived CRC lines','seed S17','full text','superseded','','round1 row cell_lines-010 removed by ruling 3 (see round2 line); HT-29 one sampling (E1)'),
 ('10.1101/2023.09.27.559836','Guscott 2023 Tracking genome evolution in single cell clones','seed S14','full text (Wayback)','exclude','E4','no accession'),
 ('10.64898/2026.10.16.759545','Guscott 2026 Chromosomal instability drives continual flux in cancer genomes','citation: forward of 10.1101/2023.09.27.559836','title/abstract','maybe','Q','34 (or 20) lines and organoids, chemotherapy time course; full text unreadable (queue, high priority)'),
 ('10.7554/eLife.69799','Lynch 2022 Quantifying CIN from karyotype diversity','seed S19','not opened','exclude','E6','rate source for B5 only'),
 ('10.1371/journal.pone.0268579','Hintzen 2022 monosomies, trisomies and CIN (RPE-1)','GEO-T1 GSE193437','full text + ENA','exclude','E1','scWGS of parental and one clone (SA6) only, clone age not stated'),
 ('10.1038/s41588-024-01665-2','Watson 2024 Chromosome evolution screens','helper lead; INVENTORY lists Watson 2024 tables','full text','exclude','E1','single-cell DNA only immediately post-reversine; evolved clones by bulk WGS'),
 ('10.1101/gad.350182.122','Adell 2023 Adaptation to SAC inhibition (RPE1, 30/60/90 d)','helper lead','full text','exclude','E2','population low-coverage WGS (bulk), 7.5-Mb intervals'),
 ('10.1038/s41586-024-07690-9','França 2024 Cellular adaptation along a resistance continuum','helper lead','full text','include','','cell_lines-015, -016 (Kuramochi series accession not verified)'),
 ('10.1038/s41586-021-03796-6','Oren 2021 Cycling cancer persister cells','helper lead','full text','include','','cell_lines-017'),
 ('10.1038/s41467-021-21884-z','Aissa 2021 Single-cell transcriptional changes with drug tolerance (PC9 erlotinib, GSE149383)','helper lead','not opened','maybe','Q','tier-2 candidate (queue)'),
 ('10.1038/s41467-019-11721-9','Hong 2019 Single-cell transcriptomics: multi-step adaptations to endocrine therapy','GEO-T1 GSE122743','full text','include','','cell_lines-011, -012'),
 ('10.1002/advs.202204177','Cancer cells enter adaptive persistence to survive radiotherapy (HCT116)','GEO-T1 GSE221180','full text','include','','cell_lines-013'),
 ('10.1186/s13059-020-02085-1','Eyler 2020 glioblastoma drug resistance lineage','PM-T1','full text','exclude','E1','scRNA only at day 28'),
 ('10.1158/0008-5472.CAN-20-2811','Kashima 2021 EGFR-TKI resistance single-cell','PM-T2','full text','exclude','E4','no accession'),
 ('10.3390/cancers12030591','Raftopoulou 2020 Karyotypic flexibility (U2-OS, VA-13, Saos-2)','PM-T1','full text','exclude','E1','see PMID 32150835; VA-13 borderline (open question)'),
 ('10.1038/s41419-026-08418-5','SW620/SW620-TET2CD clone culturing scRNA day 6-15 (GSE188329)','helper lead','not opened','maybe','Q','tier-2 candidate; DOI not verified (queue)'),
 ('GSE275199','PC9 osimertinib 4 and 11 days, H358 sotorasib, scRNA+scATAC (GSE275199/GSE275305)','helper lead','not opened','maybe','Q','tier-2 candidate; paper not identified (queue)'),
]
with open(sys.argv[2],'w',newline='') as fh:
    w=csv.writer(fh,delimiter='\t',lineterminator='\n')
    w.writerow(['record_id','title','source_query','rank','level_reached','decision','exclusion_code','reason'])
    seen=set()
    for k in ['PM-T1','PM-T2','PM-T3']:
        for n,i in enumerate(pm[k]['ids']):
            dec=M.get(i,DEF); lvl='full text' if i in M and dec[0]=='include' else 'title/abstract'
            w.writerow(['PMID:'+i+(' doi:'+recs[i]['doi'] if recs[i]['doi'] else ''),recs[i]['title'][:200],k,n+1,lvl,dec[0],dec[1],dec[2]])
    for k in ep:
        for n,x in enumerate(ep[k]['recs']):
            dec=EPM.get(x['id'],DEF)
            w.writerow([x['id']+(' doi:'+x['doi'] if x['doi'] else ''),x['title'][:200],k,n+1,'title/abstract',dec[0],dec[1],dec[2]])
    for k in geo:
        for n,x in enumerate(geo[k]['recs']):
            dec=GEOM.get(x['acc'],('exclude','SCR','metadata keyword filter (no cell-line term and copy-number term in title+summary) or read in the filtered list: out of scope'))
            w.writerow([x['acc'],x['title'][:200],k,n+1,'metadata (series summary)',dec[0],dec[1],dec[2]])
    for n,(bp,v) in enumerate(sorted(sra['bioprojects'].items(),key=lambda t:-t[1]['runs'])):
        dec=SRAM.get(bp,DEF)
        w.writerow([bp,'SRA BioProject; example sample '+str(v.get('sample_eg')),'SRA',n+1,'metadata (BioProject)',dec[0],dec[1],dec[2]])
    for e in EXTRA:
        w.writerow([e[0],e[1],e[2],'',e[3],e[4],e[5],e[6]])
    # ---- round 2 (after main-session rulings) ----
    R='round2: '
    egaq=json.load(open(os.path.join(d,'ega_q.json'))); egak=json.load(open(os.path.join(d,'ega_keep.json')))
    EGAM={'EGAS50000002109':('exclude','E4','hTERT-RPE1 TP53/BRCA1/BRCA2 clones "profiled across increasing numbers of doubling times"; study and dataset EGAD50000003031 not released (is_released false); recheck; likely data of Hernando 2025'),
          'EGAS00001004448':('include','','Salehi (cell_lines-001, -002)'),'EGAS00001003190':('exclude','E1','Laks 2019 (OV2295 lines each profiled once; see OV2295 line)'),
          'EGAS00001002170':('exclude','E1','Zahn 2017 DLP (cell lines one time)'),'EGAS00001007242':('exclude','OOS','TNBC PDX serial passaging (PDX stream)'),
          'EGAS50000001515':('exclude','OOS','serially passaged PDX (PDX stream)'),'EGAS00001004909':('exclude','OOS','GBM patient longitudinal specimens'),
          'EGAS50000000509':('exclude','E1','neuroblastoma lines DNA+RNA one time'),'EGAS00001002077':('exclude','E1','RPE-1 telomere crisis clones, one sampling'),
          'EGAS00001000790':('exclude','E2','cell lines grown from single cell 3 months; bulk exome'),'EGAS00001002680':('exclude','E2','same, bulk WGS'),
          'EGAS00001004824':('exclude','E8','normal tissue single-cell-derived clones')}
    for n,a in enumerate(egak['allsub']):
        dec=EGAM.get(a,('exclude','SCR','EGA study listing matched locally; not a cell line followed at >=2 time points with single-cell CN (title/description)'))
        w.writerow([a,'EGA study (metadata listing)','EGA (local match of 7 strings, cell-line subset)',n+1,'metadata (study description)',R+dec[0],dec[1],dec[2]])
    w.writerow(['phs001268.v3.p1','Sequencing Thousands of Single Cell Genomes with Combinatorial Indexing','dbGaP','1','metadata','round2: exclude','E1','SCI-seq method; no time series'])
    w.writerow(['phs001181.v1.p1','Single-Cell DNA and RNA Sequencing over A 29-Year Period of A CLL Patient','dbGaP','2','metadata','round2: exclude','OOS','patient (patients stream)'])
    z=json.load(open(os.path.join(d,'zenodo.json')))
    for n,x in enumerate(z['recs']):
        w.writerow(['zenodo:'+str(x['id']),x['title'][:200],'Zenodo',n+1,'metadata (record page)','round2: exclude','SCR','not a cell-line time series (organoid/PDX/other)'])
    sy=json.load(open(os.path.join(d,'synapse.json')))
    seen=set()
    for q,v in sy.items():
        for n,x in enumerate(v['hits']):
            if x.get('id') in seen: continue
            seen.add(x.get('id'))
            w.writerow(['synapse:'+str(x.get('id')),(x.get('name') or '')[:200],'Synapse: '+q,n+1,'metadata (name/wiki snippet)','round2: exclude','SCR','no cell line followed at >=2 time points with single-cell CN'])
    cd=json.load(open(os.path.join(d,'cites_dedup.json')))
    CM={'42166356':('maybe','Q','iPSC-derived HSPC aneuploid evolution tracked "at single-cell resolution" (Blood 2025); paywalled, no PMC; needs full text (needs_browser)'),
        '34352223':('maybe','Q','Ippolito 2021 Dev Cell: aneuploid cells under chemotherapy, recurrent karyotypes; no PMC; needs full text (needs_browser)'),
        '26151317':('maybe','Q','Kuznetsova 2015: tetraploidization, multicolor karyotyping over time? full text not retrieved (tier 3 queue)'),
        '33203674':('exclude','E1','Replogle 2020: single-chromosome gain lines, no time series of single-cell CN (abstract)'),
        '41179709':('exclude','OOS','scAlign: primary and metastatic cancers (patients)'),
        '41968576':('exclude','E5','yeast CNV lineages; side list'),'41501175':('exclude','E2','PrEC centrosome loss lines: CNV signature (bulk, abstract)'),
        '39614124':('exclude','OOS','SPRINTER: NSCLC patient longitudinal scWGS (patients stream)'),
        'PPR991478':('exclude','E6','NestedBD-Long method'),'38129519':('exclude','E1','PGCC scRNA one time'),'40404288':('exclude','E6','model paper')}
    for k,v in cd.items():
        x=v['x'];i=x.get('id') or ''
        dec=CM.get(i,('exclude','SCR','title screen (keyword filter then read): not a cell line followed at >=2 time points with single-cell CN'))
        w.writerow([(x.get('source','') or '')+':'+i+(' doi:'+x['doi'] if x.get('doi') else ''),(x.get('title') or '')[:200],'citation: '+';'.join(v['k']),'','title',R+dec[0],dec[1],dec[2]])
    for e in [('10.1038/s41586-022-05249-0','Funnell 2022 BRCA1/2 lineages (former cell_lines-003)','ruling 2','full text','round2: exclude','E1','parent to derived line: relative passages only in Fig. 1a image, no stated time or passages in text'),
              ('10.1093/carcin/bgy068','Wangsa 2018 SW480 (former cell_lines-010)','ruling 3','full text','round2: exclude','E4','per-nucleus karyotypes not deposited or tabulated (major clones above threshold only)'),
              ('10.1093/nargab/lqaa016','Andor 2020 per technology (ruling 4)','ruling 4','full text + SRA/GEO','round2: exclude','E1','scDNA: one library per line (PRJNA498809, 9 runs); scRNA (GSE142750): SNU-16 and HGC-27 two replicates at one passage; no technology has >=2 time points for a line'),
              ('10.3390/cancers12030591','Raftopoulou 2020 VA-13','ruling 6','full text','round2: exclude','E1','biased_sampling (metaphases picked by ploidy group); untreated control from another study (Sakellariou 2013)'),
              ('10.1186/1471-2407-12-379','Letourneau 2012 matched cell lines from primary and recurrent serous ovarian cancer (source of OV2295 lines)','Laks OV2295 source','full text','round2: exclude','E1','OV2295 (diagnosis), TOV2295(R), OV2295(R2) (relapse) are separate lines each profiled once by Laks 2019 (Zenodo 3445364); patient-level time points only; open question'),
              ('GSE275199','PC9/H358 drug-tolerant persisters scRNA (hashed) + scATAC GSE275305 (PMID 40352726)','tier-2 lead','metadata','round2: maybe','Q','ctrl vs drug per line; days not on GEO page; paper not read'),
              ('GSE247685','Franca 2024 Kuramochi bulk ATAC; Kuramochi inDrop scRNA accession not found in GSE247684-87','tier-2 lead','metadata','round2: maybe','Q','Kuramochi scRNA accession unresolved'),
              ('10.1038/s41467-021-21884-z','Aissa 2021','tier-2 lead','full text','round2: include','','cell_lines-018'),
              ('10.1038/s41419-026-08418-5','Li 2026 Cell Death Dis (GSE188329)','tier-2 lead','metadata','round2: include','','cell_lines-019')]:
        w.writerow([e[0],e[1],e[2],'',e[3],e[4],e[5],e[6]])
print('ok')
