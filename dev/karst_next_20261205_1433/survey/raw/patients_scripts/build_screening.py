#!/usr/bin/env python3
"""Write survey/raw/patients_screening.tsv: every record screened by B2 stream patients.
Manual decisions (abstract or full text read) override a title-level keyword rule."""
import json, re
S = '/private/tmp/claude-107865/s/658345005886/scratchpad/b2p'
OUT = '/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/survey/raw/patients_screening.tsv'

INC = {  # id -> row id
 '29681456': 'patients-001', 'PRJNA396019': 'patients-001', '37653344': 'patients-002', 'GSE226327': 'patients-002', 'GSE226336': 'patients-002', 'PRJNA939710': 'patients-002', 'PRJNA939723': 'patients-002', 'GSE226335': 'patients-002', 'PPR632663': 'patients-002',
 '40378044': 'patients-003', '37066022': 'patients-004', 'PPR389719': 'patients-004', '39587361': 'patients-005', '27982015': 'patients-006', 'PRJNA336365': 'patients-006', 'PRJNA336364': 'patients-006', 'phs001181': 'patients-006',
 '33203646': 'patients-007', '35181666': 'patients-008', '41175874': 'patients-009', 'PRJNA1276620': 'patients-009', 'PRJNA1276619': 'patients-009', '39614124': 'patients-010', 'PRJNA1158752': 'patients-010',
 '34280548': 'patients-011', '35681052': 'patients-012', 'EGAS00001005784': 'patients-012', 'EGAS00001005821': 'patients-012', 'EGAS00001005823': 'patients-012', 'EGAS00001005824': 'patients-012', 'EGAS00001005825': 'patients-012', 'EGAS00001006306': 'patients-012',
 '35688262': 'patients-013', 'PPR464631': 'patients-013', '36343306': 'patients-014', '41998849': 'patients-015',
 'EGAS50000001627': 'patients-016', 'EGAS50000001687': 'patients-016', 'EGAS50000001709': 'patients-016', 'EGAS50000001729': 'patients-016', 'EGAS50000001749': 'patients-016', 'EGAS50000001753': 'patients-016',
 'EGAS50000000860': 'patients-017', 'EGAS50000001788': 'patients-018', 'EGAS50000001790': 'patients-018', 'EGAS50000001278': 'patients-019', 'EGAS00001005382': 'patients-020', '34644115': 'patients-020;patients-049',
 'PRJNA1530999': 'patients-021', 'PRJNA1530998': 'patients-021', 'EGAS00001007023': 'patients-022', '39969773': 'patients-023', '21160474': 'patients-024', 'GSE24412': 'patients-024', 'PRJNA132711': 'patients-024',
 '34712959': 'patients-025', 'GSE158724': 'patients-025', '35986270': 'patients-026', '37853686': 'patients-027', '35019859': 'patients-028', '33963182': 'patients-029', '37390336': 'patients-030', 'GSE235783': 'patients-030', 'PRJNA987620': 'patients-030',
 '34845188': 'patients-031', '39699274': 'patients-032', 'GSE281459': 'patients-032', 'PRJNA1183885': 'patients-032', '38900040': 'patients-033', '40876452': 'patients-034', '41803141': 'patients-035', '34112698': 'patients-036',
 '33558546': 'patients-037', '35196078': 'patients-038', '34031395': 'patients-039', '39363009': 'patients-040', 'GSE264205': 'patients-040', 'PRJNA1101461': 'patients-040', '40739818': 'patients-041', '41214597': 'patients-042',
 '42236943': 'patients-043', 'GSE326221': 'patients-043', 'GSE327580': 'patients-043', 'GSE324860': 'patients-043', 'GSE324714': 'patients-043', 'GSE324694': 'patients-043', 'GSE324481': 'patients-043', 'PRJNA1451270': 'patients-043', 'PRJNA1444157': 'patients-043', 'PRJNA1438006': 'patients-043', 'PRJNA1436575': 'patients-043', 'PRJNA1435233': 'patients-043',
 '38496580': 'patients-044', '42030938': 'patients-044', 'GSE292623': 'patients-044', 'PRJNA1240321': 'patients-044', '40229600': 'patients-045', '39083807': 'patients-046',
 '43132035': 'patients-047', 'GSE308433': 'patients-047', 'GSE308434': 'patients-047', 'GSE308435': 'patients-047', '41662591': 'patients-048', 'GSE290557': 'patients-048', 'GSE290264': 'patients-048', 'PRJNA1228615': 'patients-048', 'PRJNA1226939': 'patients-048',
 'GSE163655': 'patients-049', 'GSE163656': 'patients-049',
 '10.1016/j.cell.2019.10.026': 'patients-050', '31730858': 'patients-050', '22931248': 'patients-050', '37586362': 'patients-051', 'PRJNA799605': 'patients-051',
 'EGAS50000001681': 'patients-052', '42259789': 'patients-052', 'PPR1231561': 'patients-052', 'PRJNA471016': 'patients-053', '34001881': 'patients-054',
 '36539501': 'patients-055', '40346362': 'patients-056', 'GSE254249': 'patients-057', '41202810': 'patients-057', '38861923': 'patients-022', 'PPR573088': 'patients-022',
}
MAN = {  # id -> (decision, code, note)
 '34481846': ('exclude', 'E1', 'one time point per patient'), '36977461': ('exclude', 'E1', 'autopsy, one time point'), '32747365': ('exclude', 'E1', ''), '42098607': ('exclude', 'E1', 'one patient, one time'),
 '40062518': ('exclude', 'E2', 'temporal data bulk WGS; scRNA not longitudinal'), '39605649': ('exclude', 'E1', 'single-cell colonies from treated cells; patient data bulk'),
 '38826462': ('exclude', 'E8', 'normal HSPC colonies'), '40596442': ('exclude', 'E8', 'normal HSPC colonies'), 'PRJNA1058953': ('exclude', 'E8', 'normal HSPC colonies'),
 '41364805': ('exclude', 'E2', 'scRNA of CD138-negative cells; tumour bulk only'), '37399248': ('exclude', 'E3', 'Tapestri targeted panel'), '38667272': ('exclude', 'E3', 'Tapestri 20-gene panel'),
 '35563039': ('exclude', 'E3', 'targeted scDNA'), 'PRJNA748569': ('exclude', 'E3', 'targeted scDNA'), '42549449': ('exclude', 'E3', 'targeted scDNA'), 'PPR456950': ('exclude', 'E3', 'targeted scDNA'),
 '33714608': ('needs_browser', '', 'HGSOC serial ascites, single-cell quantitative imaging (locus-level, tier 3?); data deposit not checked; ovarian'),
 '41312364': ('exclude', 'E1', 'remission vs non-remission groups, not same-patient time series'), '32881995': ('exclude', 'E1', 'single-cell data pre-treatment only (abstract)'),
 '42928478': ('exclude', 'E7', 'reanalysis of published GBM pairs (Wang; CARE); primary data sets queued, not extracted'),
 '42914561': ('exclude', 'E4', 'only imaging data deposited (BloodPAC BPDC000163); single-cell CNV not deposited'),
 '32887501': ('exclude', 'E4', 'no deposit statement found in full text'), '34944989': ('exclude', 'E4', 'data on request'), '36010918': ('exclude', 'E4', 'data on request'), '31814120': ('exclude', 'E4', 'data on request'),
 '39229204': ('exclude', 'E1', 'patient CTCs one time point; cell-line part to cell_lines'), '39483900': ('exclude', 'E1', 'duplicate record of 39229204'), '39578659': ('exclude', 'E1', 'duplicate record of 39229204'), 'GSE270567': ('exclude', 'E1', 'cell lines (cell_lines stream)'),
 '41152985': ('exclude', 'E3', 'scDNA most likely targeted (abstract); not verified'), '32680998': ('exclude', 'E2', 'bulk WGS'), '29311117': ('exclude', 'E2', 'pooled CTC aCGH'),
 '22014070': ('exclude', 'E1', ''), '40196548': ('exclude', 'E7', 'cell lines and PDX (Salehi-type data); other streams'), '42166356': ('exclude', 'E8', 'iPSC model; cell_lines stream'),
 '41952634': ('exclude', 'E2', 'bulk WGS'), '42321191': ('exclude', 'E1', 'rapid autopsy, one time point'), '41724111': ('exclude', 'E6', 'modelling of public data'),
 '31113842': ('needs_browser', '', 'SCLC CTC single-cell sequencing during chemotherapy (CCR, not open access): whether CTC single-cell CN at several time points was deposited; PRJNA471016 holds tumour single-cell WES (patients-053), not CTCs'),
 'PRJNA471016x': ('', '', ''),
 '43060658': ('exclude', 'E2', 'enriched tumour-cell fractions, bulk'), '31697823': ('exclude', 'E2', 'bulk; single-cell confirmation in one case only'), '36624313': ('exclude', 'E2', 'bulk deconvolution (abstract)'),
 '36597488': ('exclude', 'E1', 'one CTC per patient'), '35790747': ('exclude', 'E1', ''), '37568766': ('exclude', 'E4', 'no deposit stated (abstract)'), '39978235': ('exclude', 'E1', ''), '34280125': ('exclude', 'E1', ''),
 '41415462': ('exclude', 'E2', 'bulk WGS; scRNA without CN'), '34272470': ('exclude', 'E1', 'CTCs at resistance only'), '40397797': ('exclude', 'E2', 'serial scRNA but no CN inference stated (abstract)'),
 '34385567': ('exclude', 'E1', ''), '33905021': ('exclude', 'E2', 'cell lines; targeted single-cell'), '38755140': ('exclude', 'E1', 'cross-sectional'), '35297204': ('exclude', 'E1', 'NDMM and RRMM are different patients'),
 '39955556': ('needs_browser', '', 'baseline and/or progression scRNA; same-patient pairs not stated'), '33728464': ('exclude', 'E1', 'synchronous sites'), '42365380': ('exclude', 'E2', 'patient data bulk; MCF7 model to cell_lines'),
 '36197314': ('exclude', 'E1', ''), '30891424': ('exclude', 'E1', 'cross-sectional karyotypes'), '30399426': ('exclude', 'E1', 'cross-sectional'), '10958946': ('exclude', 'E8', 'lymphocytes, not tumour'), '21935921': ('exclude', 'E1', ''),
 '42382092': ('exclude', 'E-case_report', 'single case report (main-session ruling 2026-12-05)'),
 '18341042': ('exclude', 'E-case_report', 'single case report (ruling)'), '17992398': ('exclude', 'E4', 'designed series but per-patient karyotypes at both time points not printed in text (Table 1 is an image, unread); also in needs_browser'), '12007502': ('exclude', 'E3', 'single-locus metaphase FISH for the diagnostic clone, not a karyotype (Q1 by analogy)'),
 '11188939': ('exclude', 'E6', 'overview'), '30133130': ('exclude', 'E4', 'HER2/CEP17 FISH on sections; no deposit stated (abstract)'), '41282671': ('exclude', 'E2', 'bulk'), 'PPR1114849': ('exclude', 'E2', 'bulk'),
 '40378044x': ('', '', ''),
 'PPR1288633': ('exclude', 'E1', 'scWGS at diagnosis only; cfDNA longitudinal'), 'EGAS50000002111': ('exclude', 'E1', 'scWGS at diagnosis only'), '39229105': ('exclude', 'E1', 'scWGS at diagnosis only'), 'PPR899583': ('exclude', 'E1', 'scWGS at diagnosis only'), 'syn66399325': ('exclude', 'E1', 'scWGS at diagnosis only'),
 'PPR1243833': ('exclude', 'E1', 'no time series stated (abstract)'), 'PPR1344013': ('exclude', 'E6', 'method; real longitudinal data used not checked (queue)'), 'PPR991478': ('exclude', 'E6', 'method; data used not checked (queue)'), 'PPR759552': ('exclude', 'E6', 'method; tested on SA501 (Salehi PDX)'), 'PPR108965': ('exclude', 'E6', 'method'),
 'PPR1305810': ('exclude', 'E7', 'reanalysis of GSE254249 and GSE233517 (rectal cancer paired scRNA); primary data sets queued, not extracted'),
 'PPR992790': ('needs_browser', '', 'paediatric ALL PTA scWGS; whether single cells were sequenced at several time points not verified (full text not accessible)'),
 'PPR644836': ('exclude', 'E2', 'bulk WES/RNA'), 'PPR745727': ('exclude', 'E2', ''), 'PPR1322649': ('exclude', 'E2', 'scRNA without CN inference stated'), 'PPR232734': ('exclude', 'E1', ''), 'PPR1385000': ('exclude', 'E1', 'diagnostic samples'),
 '10.64898/2026.06.09.731105': ('exclude', 'E6', 'SCOUT: simulated WGS cohort (ProCESS), no real data set'),
 'GSE199372': ('exclude', 'E1', 'scCNV of t(11;14) MM, no serial design stated'), 'GSE272403': ('exclude', 'E2', 'GEO series is bulk RNA-seq; raw data not deposited (GDPR)'),
 'GSE263733': ('exclude', 'E1', 'treatment-naive primary and synchronous liver metastasis'), 'GSE230559': ('exclude', 'E3', 'single-cell genotyping (targeted) + scRNA'), 'PRJNA961765': ('exclude', 'E3', 'targeted genotyping'),
 'GSE302960': ('exclude', 'E1', 'one snRNA sample per patient for nearly all patients (GEO sample titles)'), 'GSE302957': ('exclude', 'E1', 'as GSE302960'),
 'GSE283144': ('exclude', 'E2', 'T-cell lymphoma from CAR-T; scRNA without CN'), 'GSE27574': ('exclude', 'E1', ''), 'PRJNA181273': ('exclude', 'E1', ''), 'GSE180661': ('exclude', 'E1', 'MSK SPECTRUM, one collection'),
 'GSE154600': ('exclude', 'E1', ''), 'GSE118389': ('exclude', 'E1', ''), 'GSE118303': ('exclude', 'E1', ''), 'PRJNA749041': ('exclude', 'E1', 'MSK SPECTRUM'), 'syn25569736': ('exclude', 'E1', 'MSK SPECTRUM'), 'syn66366718': ('exclude', 'E1', 'seed S05'),
 'PRJNA1368928': ('exclude', 'E3', 'Tapestri'), 'PRJNA1368927': ('exclude', 'E3', 'Tapestri'), 'PRJNA947748': ('exclude', 'E3', 'targeted scDNA'), 'PRJNA947747': ('exclude', 'E3', 'targeted scDNA'), 'PRJNA659536': ('exclude', 'E3', 'Tapestri'),
 'PRJNA600009': ('exclude', 'E2', 'single patient BCMA deletion; single-cell CN at two time points not stated'), 'phs001268': ('exclude', 'E1', 'SCI-seq method data (cell lines, one tissue); other streams'),
 'syn22257780': ('exclude', 'E1', 'Johnson 2021: initial and recurrent tumours are unmatched (paper text)'), 'syn52146919': ('needs_browser', '', 'NF1 PNST single-cell project; may be the MPNST data set of patients-018'),
 'EGAS00001004421': ('exclude', 'E3', 'amplicon'), 'EGAS00001004440': ('exclude', 'E3', 'amplicon'), 'EGAS00001005029': ('exclude', 'E3', 'amplicon (110 genes)'), 'EGAS50000001651': ('exclude', 'E3', 'likely targeted; not verified'),
 'EGAS00001007427': ('exclude', 'E3', 'proteogenomics, targeted'), 'EGAS50000000580': ('exclude', 'E3', 'targeted'), 'EGAS50000001351': ('exclude', 'E3', 'seed S08: 596-amplicon panel, 253 genes; every-arm coverage not shown (Supplementary Table 4 not read)'), '41571832': ('exclude', 'E3', 'seed S08; see EGAS50000001351'),
 'EGAS00001006268': ('needs_browser', '', 'CLL 8 years, scDNA-seq platform not stated in main text (likely targeted)'), '35672297': ('needs_browser', '', 'see EGAS00001006268 (scDNA platform in supplement)'),
 'EGAS00001005901': ('exclude', 'E1', 'no time series stated in EGA description'), 'EGAS00001007074': ('exclude', 'E2', 'scRNA/CITE-seq with mtDNA and targeted SNVs; no single-cell CN'), 'EGAS00001007078': ('exclude', 'E2', 'as EGAS00001007074'),
 'EGAS50000002048': ('exclude', 'E1', 'primary and metastatic CRC; synchronous (not verified)'), 'EGAS50000002295': ('exclude', 'E1', 'three samples, not stated as time series'), 'EGAS50000001643': ('exclude', 'E1', ''), 'EGAS50000001458': ('exclude', 'E1', ''),
 'EGAS00001007912': ('needs_browser', '', 'DLP+ primary and metastatic samples; timing not stated'), 'EGAS50000002272': ('exclude', 'E1', 'multi-region samples; no time series stated'), 'EGAS50000001681x': ('', '', ''),
 'EGAS50000002078': ('exclude', 'E3', 'Tapestri'), 'EGAS00001006347': ('exclude', 'E1', 'diagnosis samples only'), 'EGAS50000000696': ('exclude', 'E1', 'MRD cells only stated; no paper found (provisional)'),
 'EGAS00001007446': ('exclude', 'E1', 'immunophenotypic subpopulations, one time point'), 'EGAS00001006382': ('exclude', 'E1', 'medulloblastoma single-cell, no time series stated'), 'EGAS00001006392': ('exclude', 'E1', 'as EGAS00001006382'),
 'EGAS50000000723': ('exclude', 'E1', ''), 'EGAS00001004448': ('exclude', 'E7', 'Salehi 2021 (PDX and cell lines; other streams; seen)'), 'EGAS00001006343': ('exclude', 'E7', 'Funnell 2022, other streams'), 'EGAS00001003190': ('exclude', 'E7', 'Laks 2019, other streams'),
 'EGAS50000001515': ('exclude', 'E7', 'PDX series (pdx stream)'), 'EGAS50000001246': ('exclude', 'E7', 'neuroblastoma PDX (pdx stream)'), 'EGAS50000001534': ('exclude', 'E7', 'PDX (pdx stream)'),
 'EGAS00001007716': ('exclude', 'E8', ''), 'EGAS50000001793': ('exclude', 'E8', ''), 'EGAS50000002109': ('exclude', 'E8', 'RPE1 models (cell_lines stream)'), 'EGAS50000002035': ('exclude', 'E8', 'cell models (cell_lines stream)'),
 '10.1038/s41467-024-47619-4': ('exclude', 'E2', 'shared paper from organoids: patient samples bulk/long-read; single-cell DNA only in organoids'),
 '10.1016/j.cell.2019.10.026x': ('', '', ''),
 '36474268': ('exclude', 'E2', '3 pre-post pairs scRNA; no CN inference stated (abstract)'), '42982889': ('exclude', 'E2', 'longitudinal scRNA; no CN inference stated (abstract)'), '38266804': ('exclude', 'E2', 'paired scRNA; no CN inference stated (abstract)'),
 '34703883': ('exclude', 'E7', 'reanalysis of Kim 2018 scRNA'), '33666651': ('exclude', 'E3', 'Tapestri'), '35948919': ('exclude', 'E2', 'bulk WES'), '32086311': ('exclude', 'E2', 'xenograft subclones, targeted'), 'PPR1347329': ('exclude', 'E2', 'bulk WGS'),
 '41297676': ('exclude', 'E2', 'imaging ploidy + bulk'),
 '37812025': ('exclude', 'E2', 'bulk WGS'), '35066105': ('exclude', 'E3', 'targeted single-cell NGS (provisional)'), '40912251': ('exclude', 'E1', ''), 'PPR1064339': ('exclude', 'E6', 'method (Phyllochron); real data used not checked'),
 '41563072': ('exclude', 'E2', 'gland-level, not single cells'), '37666991': ('exclude', 'E3', 'targeted single-cell genotyping'), '38177531': ('exclude', 'E1', 'one sample per patient (scWGS of 8 primary samples)'),
 '33087716': ('exclude', 'E3', 'Tapestri'), '32793890': ('exclude', 'E2', 'bulk'), '30651371': ('exclude', 'E2', 'bulk'), '29327728': ('exclude', 'E1', ''), '22385957': ('exclude', 'E1', ''),
 '41165701': ('exclude', 'E2', 'bulk'), 'PPR855528': ('exclude', 'E2', 'bulk'), '35046946': ('exclude', 'E2', 'mtDNA barcodes scRNA, no CN'), 'GSE233517': ('exclude', 'E2', 'bulk RNA-seq of 11 FFPE pairs'),
 '42928478x': ('', '', ''), 'PPR990933': ('exclude', 'E2', 'immune cells scRNA'), '40670783': ('exclude', 'E1', 'seed S05'), '33658...': ('', '', ''),
}
for k in list(MAN):
    if not MAN[k][0]:
        del MAN[k]

nonhuman = re.compile(r'\b(mouse|mice|murine|canine|dog|rat|yeast|zebrafish|drosophila|porcine|feline)\b', re.I)
review = re.compile(r'\breview\b|perspective|overview|landscape of .* methods|\bguide\b', re.I)
sc_dna = re.compile(r'single[- ]?(cell|nucle\w*)[- ](\w+[- ]){0,2}(DNA|genome|WGS|copy|CNV)|scDNA|scWGS|DLP|copy[- ]number.{0,40}single', re.I)
sc_rna = re.compile(r'scRNA|snRNA|single[- ]cell RNA|single[- ]nucle\w* RNA|transcriptom|spatial|ATAC|multiome', re.I)
timew = re.compile(r'longitudinal|serial|relapse|recurren|pre-?\s?(and|/)\s?post|before and after|time ?points|progression|during (treatment|therapy)|paired', re.I)

def rule(title, abstract='', pt=''):
    t = title + ' ' + abstract
    if 'Review' in pt or review.search(title):
        return 'exclude', 'E6', 'rule: review/overview (title level)'
    if nonhuman.search(title):
        return 'exclude', 'E5', 'rule: non-human system in title (title level)'
    if sc_dna.search(t) and timew.search(t):
        return 'exclude', 'E1', 'rule: single-cell DNA but no same-patient time series found on reading the title/abstract'
    if sc_dna.search(t):
        return 'exclude', 'E1', 'rule: single-cell DNA, single time point (title level)'
    if sc_rna.search(t) and timew.search(t):
        return 'exclude', 'E2', 'rule: single-cell RNA/ATAC with no copy-number inference at two same-patient time points stated (title/abstract level)'
    if sc_rna.search(t):
        return 'exclude', 'E2', 'rule: single-cell RNA, cross-sectional or no copy number (title level)'
    return 'exclude', 'E2', 'rule: bulk, imaging or no per-cell copy number (title level)'

import csv
SEEN = {r['row_id']: r['seen_by_karst'] for r in csv.DictReader(open('/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/survey/raw/patients.tsv'), delimiter='\t', quoting=csv.QUOTE_NONE)}
rows = []; seen = set()
def add(rid, title, source, level, abstract='', pt=''):
    if rid in seen:
        return
    seen.add(rid)
    if rid in INC:
        if any(SEEN.get(x) == 'no' for x in INC[rid].split(';')):
            title = '[title withheld: data set unseen by KARST (rule of 2026-12-05); see record id]'
        rows.append((rid, title, source, 'full text/metadata', 'include', '', INC[rid]))
    elif rid in MAN:
        d, c, n = MAN[rid]
        rows.append((rid, title, source, 'abstract/full text/metadata', d, c, n))
    else:
        d, c, n = rule(title, abstract, pt)
        rows.append((rid, title, source, level, d, c, n))

for r in json.load(open(f'{S}/recs.json')):
    add(r['pmid'], r['title'], f"PubMed q{r['q']} rank {r['rank']} (doi {r['doi']})", 'title/abstract', r['abstract'], r['pt'])
for r in json.load(open(f'{S}/epmc.json')):
    add(r['id'], r['title'], f"EuropePMC-PPR q{r['q']} rank {r['rank']} (doi {r['doi']})", 'title/abstract', r['abstract'])
for r in json.load(open(f'{S}/geo.json')):
    add(r['acc'], r['title'], f"GEO q{r['q']} rank {r['rank']}", 'series summary', r['summary'])
bp = json.load(open(f'{S}/bps.json'))['result']
for i, u in enumerate(bp['uids'], 1):
    x = bp[u]; add(x['project_acc'], x.get('project_title', ''), f'BioProject (SRA aggregation) rank {i}', 'project description', x.get('project_description', ''))
for a, t in [('phs001268', 'Sequencing Thousands of Single Cell Genomes with Combinatorial Indexing'), ('phs001181', 'Single-Cell DNA and RNA Sequencing over A 29-Year Period of A CLL Patient')]:
    add(a, t, 'dbGaP', 'study page')
for i, r in enumerate(json.load(open(f'{S}/zen.json')), 1):
    add(r['doi'], r['title'], f'Zenodo rank {i}', 'record page', r['desc'])
ega = json.load(open(f'{S}/ega_all.json'))
egat = re.compile(r'single[- ](cell|nucle\w*)[- ](\w+[- ]){0,2}(DNA|genome|WGS|copy|CNV|karyotyp|whole)|scDNA|scWGS|\bDLP\+?\b|Strand-seq|scKaryo|single[- ]cell copy', re.I)
for x in ega:
    t = ' '.join(str(x.get(k) or '') for k in ('title', 'description', 'abstract'))
    if egat.search(t):
        add(x['accession_id'], x['title'] or '', 'EGA (local search of all 10,902 study records)', 'study description', t)
for rid, t in [('syn22257780', 'Single Cell Glioma - Verhaak Laboratory'), ('syn52146919', 'NF1-associated peripheral nerve sheath tumors at single cell resolution'), ('syn25569736', 'MSK SPECTRUM'), ('syn66399325', 'MSK SPECTRUM cfDNA'), ('syn66366718', 'MSK SPECTRUM WGD')]:
    add(rid, t, 'Synapse', 'project wiki')
add('10.64898/2026.06.09.731105', 'Tumour evolution as ground truth for cancer whole-genome sequencing (SCOUT)', 'brief Q4 (SCOUT)', 'bioRxiv record + tool page')
add('10.1038/s41467-024-47619-4', 'Disentangling oncogenic amplicons in esophageal adenocarcinoma', 'shared_papers.tsv (from organoids)', 'abstract')
add('10.1016/j.cell.2019.10.026', 'Clonal Decomposition and DNA Replication States Defined by Scaled Single-Cell Genome Sequencing (Laks 2019)', 'shared_papers.tsv (from cell_lines); seed S03', 'full text')
cit = json.load(open(f'{S}/cit_29681456_37653344.json'))
for p, L in cit.items():
    for c in L:
        add(c.get('id'), c.get('title', ''), f'citation: forward of PMID {p}', 'title (abstract when flagged)')
for kind, fn in (('backward', 'references_round2.json'), ('forward', 'citations_round2.json')):
    for p, L in json.load(open(f'{S}/{fn}')).items():
        for c in L:
            rid = c.get('id') or (c.get('title') or '')[:60]
            add(rid, c.get('title', '') or '', f'citation: {kind} of PMID {p} (round 2)', 'title (abstract when flagged)')
for rid, t in [('GSE254249', 'Remodeling of T and endothelial cells during total neoadjuvant therapy in rectal cancer'), ('GSE233517', 'Neoadjuvant chemoradiation alters biomarkers ... rectal cancer'), ('36539501', 'A single-cell atlas of glioblastoma evolution under therapy'), ('40346362', 'Deciphering the longitudinal trajectories of glioblastoma ecosystems by integrative single-cell genomics'), ('38861923', 'Integrated single cell analysis reveals co-evolution of malignant B cells and TME in transformed FL'), ('42259789', 'Single-cell whole-genome sequencing reveals convergent evolution in Burkitt lymphoma'), ('22931248', 'Derivation and characterization of matched cell lines from primary and recurrent serous ovarian cancer'), ('38177531', 'Chromosomal instability in aneuploid ALL associates with disease progression')]:
    add(rid, t, 'continuation: reanalysis primary sets / EGA paper search', 'abstract or full text')
for rid in ['35672297', '41571832', '34644115', '39614124', '41175874', '34280548', '35681052', '42030938', '38900040', '41662591']:
    if rid not in seen:
        add(rid, '', 'tracking / accession search', 'full text')

with open(OUT, 'w') as fh:
    fh.write('record_id\ttitle\tsource\tlevel_reached\tdecision\texclusion_code\tnote_or_row\n')
    for r in rows:
        fh.write('\t'.join(str(v).replace('\t', ' ').replace('\n', ' ') for v in r) + '\n')
from collections import Counter
print(len(rows), Counter(r[4] for r in rows), Counter(r[5] for r in rows if r[4] == 'exclude'))
