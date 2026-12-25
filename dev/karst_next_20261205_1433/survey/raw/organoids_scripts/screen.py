"""Write organoids_screening.tsv and organoids_search_log.tsv (package B2, stream organoids)."""
import csv, json, re, sys

D = 'data/'
OUTDIR = sys.argv[1]

M = {}  # manual decisions: id -> (decision, code, level, note)
def m(ids, dec, code, level, note=''):
    for i in ids.split():
        M[i] = (dec, code, level, note)

INC = 'include'
FT, TA = 'full text/metadata', 'title/abstract'
# PubMed
m('37258665', INC, '', FT, 'organoids-006 (seen)')
m('35752636', INC, '', FT, 'organoids-007')
m('36778661', INC, '', FT, 'organoids-005 (seen)')
m('38130902', 'exclude', 'E1', FT, 'scKaryo-seq at one time point; the 3 time points are bulk WES')
m('41986711', 'exclude', 'E2', TA, 'multiregional organoids, bulk WGS')
m('41419798 37292686 40146255', 'exclude', 'OS', TA, 'unit is a patient (patients stream); organoids only for drug tests')
m('42427700 PPR1213512', 'exclude', 'E1', TA, 'scRNA of PDOs; no single-cell time series stated (Europe PMC full text HTTP 500)')
m('39993200', 'exclude', 'E5', TA, 'mouse organoids; side list organoids_nonhuman.tsv')
m('38499266 39353725', 'exclude', 'E5', TA, 'rat / mouse model; side list')
m('43062998', 'unresolved', '', TA, 'parental and single-cell-derived HCC organoids with scRNA (possible tier 2 time points); cell.com full text HTTP 403, no PMC copy, no preprint found')
m('38310513 PPR753499', 'unresolved', '', TA, 'scWGS of unirradiated and irradiated rectal cancer organoids; whether the same line is sequenced at >=2 dates is not in the abstract; cell.com and biorxiv.org HTTP 403, no PMC/Europe PMC full text')
m('34479993', 'exclude', 'E2', TA, 'bulk WGS of knockout clones (cell lines)')
m('42190325 33221681', 'exclude', 'E1', TA, 'one time point')
# Europe PMC preprints
m('PPR1229178', INC, '', FT, 'organoids-008')
m('PPR480175', 'exclude', 'E7', TA, 'preprint of Karlsson 2023, merged into organoids-006')
m('PPR1212543 PPR1126529 PPR1221649 PPR616962 PPR528740 PPR108965 PPR1294496 PPR1046966 PPR1091112 PPR683737', 'exclude', 'E6', TA, 'method paper')
m('PPR1232027', 'exclude', 'E2', FT, 'bulk WES of 300 PDO samples')
m('PPR1050106 PPR510675 PPR689313 PPR505110 PPR565834 PPR812611 PPR674446 PPR977747', 'exclude', 'E2', TA, 'bulk sequencing only')
m('PPR539213', 'exclude', 'E1', FT, 'scDNA of three PDOs at one time point (eLife version PMC10174694)')
m('PPR1056717', 'exclude', 'E1', TA, 'organoid lines from pre- and post-treatment biopsies are separate units; ex vivo arms sampled at one date; bulk WGS plus scRNA (Europe PMC full text HTTP 500)')
m('PPR722396', 'exclude', 'OS', TA, 'immortalized cell lines (cell_lines stream); targeted Tapestri panel (Q1)')
m('PPR891765', 'exclude', 'OS', TA, 'patients stream (seed S08)')
m('PPR516442', 'exclude', 'OS', TA, 'cell lines stream')
m('PPR1120266 PPR1092945 PPR1293939 PPR1121104', 'exclude', 'E5', TA, 'non-human system')
m('PPR591230 PPR704558 PPR772396 PPR944035 PPR1093753 PPR1282934', 'exclude', 'E8', TA, 'normal or non-cancer cells')
m('PPR1223854 PPR1032189 PPR472674 PPR117403 PPR692162', 'exclude', 'E1', TA, 'no single-cell time series of one organoid unit')
m('PPR612444', 'exclude', 'OS', TA, 'patients, bulk RNA')
# citation tracking
m('38744814', INC, '', FT, 'organoids-003')
m('31036964', INC, '', FT, 'organoids-004')
m('34211178', 'exclude', 'E1', FT, 'each clonal organoid sequenced once (3D Live-Seq); Zenodo 10.5281/zenodo.4732372 file names list datasets by date of separate organoids')
m('PPR1348338', 'unresolved', '', TA, 'clonal outgrowth with single-genome sequencing in 34 cancer cell lines and organoids (McClelland lab, cc_by); likely >=2 time points; biorxiv.org HTTP 403, Europe PMC full text HTTP 500; shared with cell_lines (S14 lineage)')
m('40397712', 'exclude', 'E2', TA, 'bulk sequencing of tumoroid clones')
m('40022181 29224780 30718927 PPR1277349', 'exclude', 'E2', TA, 'bulk only')
m('38102228 PPR608975', 'exclude', 'E2', TA, 'urinoids, bulk genetic analysis')
m('38985518 33627108 42855540', 'exclude', 'E8', TA, 'non-transformed organoids or not cancer')
m('35831506', 'exclude', 'OS', TA, 'cell lines; missegregation rates (rate source, log)')
m('30146160', 'exclude', 'E8', TA, 'primary non-cancer cells; missegregation in organoids (rate source, log)')
m('36968230', 'exclude', 'E1', TA, 'CIN quantified by imaging; rate source (log)')
m('42897542 42343431 42249357 36778659 41794220 40065153 39433978', 'exclude', 'E6', TA, 'review or comment')
m('36543378 37734323 36810117 36671664 38433714 34611171 41037396', 'exclude', 'E1', TA, 'no single-cell time series of one organoid unit')
m('29643510', 'exclude', 'E2', TA, 'bulk WGS of single-cell-derived organoids, one time point')
m('30061675', 'exclude', 'E1', FT, 'M-FISH of about 20 metaphases per culture at one passage; passage series is bulk only')
# GEO
m('GSE173339', INC, '', FT, 'organoids-007')
m('GSE297148', 'exclude', 'E1', FT, 'snRNA of tumour and derived model: two units, each sampled once')
m('GSE324860', 'exclude', 'E1', FT, 'control and irradiated arms sampled at one date (7 days after one dose)')
m('GSE310477 GSE310476 GSE260907 GSE136929', 'exclude', 'E1', TA, 'no time series of one organoid unit')
m('GSE208216', 'exclude', 'E1', FT, 'scDNA of three PDOs at one time point')
m('GSE244559 GSE210995 GSE210991 GSE239283', 'exclude', 'E8', TA, 'non-transformed or non-cancer organoids')
m('GSE250015', 'exclude', 'OS', TA, 'patients')
# SRA
m('SRP271046', 'exclude', 'E7', FT, 'Kester data set (organoids-005)')
m('SRP136919', 'exclude', 'E1', FT, 'day-21 organoids, one time point (BioProject PRJNA448377)')
# EGA
m('EGAS00001006782', INC, '', FT, 'organoids-001, organoids-002')
m('EGAS00001003812', 'exclude', 'E1', FT, 'Bollen 2021, see 34211178')
m('EGAS00001007189', 'exclude', 'E1', FT, 'HGSOC PDO scDNA at one time point')
m('EGAS00001008251', 'exclude', 'E2', FT, 'bulk WGS (dataset EGAD00001015671)')
m('EGAS00001000881 EGAS00001001100 EGAS00001007076 EGAS50000001532', 'exclude', 'E2', TA, 'bulk sequencing')
m('EGAS00001001639', 'exclude', 'E2', TA, 'targeted amplicon sequencing of pooled clones, not per cell')
m('EGAS00001005221', 'exclude', 'OS', FT, 'scDNA of biopsies (patients); organoids bulk WGS')
m('EGAS00001006282 EGAS00001006886 EGAS00001005447 EGAS00001006160 EGAS00001006359 EGAS50000000698', 'exclude', 'E8', TA, 'normal tissue, atlas or engineered normal organoids')
m('EGAS00001008305 EGAS00001006852 EGAS00001003229', 'exclude', 'E1', TA, 'one time point per organoid')
m('EGAS50000001348', 'exclude', 'E1', FT, 'control and irradiated CRC PDO scRNA, two samples of one date (dataset EGAD50000001933); found in extra EGA scan for 38310513')
# dbGaP
m('phs001268.v3.p1 phs001181.v1.p1', 'exclude', 'OS', TA, 'HeLa / CLL patient; other streams')
# Zenodo
m('21456493', INC, '', FT, 'organoids-008')
m('7804635', 'exclude', 'E7', TA, 'Karlsson 2023 record, merged into organoids-006')
m('4732372', 'exclude', 'E1', FT, 'Bollen 2021, see 34211178')
m('17697351', 'exclude', 'E1', TA, 'prostate PDOs, no time series stated in record title')
m('22636874', 'exclude', 'E6', TA, 'method / pan-cancer')
m('12110542 10215356', 'exclude', 'E8', TA, 'non-cancer')
m('18059846', 'exclude', 'E5', TA, 'bacteria')
m('24374954', 'exclude', 'E2', TA, 'analysis scripts, no single-cell CN')
# Synapse
m('syn16805359 syn68698543 syn74506414', 'exclude', 'E1', TA, 'no single-cell CN time series of a cancer organoid')

ORG = re.compile(r'organoid|tumoroid|\bPDOs?\b|3D culture', re.I)
CN = re.compile(r'single[- ]cell|single[- ]nucle|scWGS|scDNA|karyotyp|copy[- ]number|aneuploid|CNV|CNA|chromosom|M-FISH|spectral', re.I)
TM = re.compile(r'passag|longitudinal|time[- ]?point|time course|serial|over time|evolution|long-term|weeks|months|clonal outgrowth|relapse|resistan|pre-? and post|before and after', re.I)
def default_code(t):
    if re.search(r'review|overview|perspective|advances|challenges|landscape of .* research', t, re.I): return 'E6'
    if re.search(r'\bmouse\b|murine|\bmice\b|\brat\b|canine|zebrafish|drosophila|yeast|xenopus|bacteri|clostridium|enterococcus|escherichia', t, re.I): return 'E5'
    if re.search(r'SARS|COVID|virus|viral infection|influenza|pluripotent|iPSC|hESC|fetal|foetal|prenatal|embryo|neuron|brain|cortical|retina|cochlea|heart|cardio|kidney|lung development|Down syndrome|autism|dementia|schizophren|infection|stem cell differentiation|thyroid|inflammatory bowel', t, re.I): return 'E8'
    return 'E1'

screen = {}   # id -> row
def add(rid, title, source_line, level=TA, auto=False, abstract=''):
    if rid in screen:
        if source_line not in screen[rid]['found_in']: screen[rid]['found_in'].append(source_line)
        return
    if rid in M:
        dec, code, lev, note = M[rid]
    elif auto:
        dec, code, lev, note = 'exclude', 'PRE', TA, 'keyword pre-screen: title/abstract lacks an organoid term, a single-cell/copy-number term or a time term'
    else:
        t = (title or '') + ' ' + (abstract or '')
        dec, code, lev, note = 'exclude', default_code(t), TA, 'title-level screen, code by keyword rule after reading the title'
    screen[rid] = dict(record_id=rid, title=(title or '').replace('\t', ' ').replace('\n', ' '), level=lev, decision=dec, exclusion_code=code, found_in=[source_line], note=note)

pm = json.load(open(D + 'pubmed.json'))
for k, v in pm.items():
    for r in v['records']:
        add(r['pmid'], r.get('title'), k, abstract=r.get('abstract', ''))
ep = json.load(open(D + 'epmc.json'))
for k, v in ep.items():
    for r in v['records']:
        add(r['id'], r.get('title'), k, abstract=r.get('abstract', ''))
geo = json.load(open(D + 'geo.json'))
for k in ['GEO-1org', 'GEO-2org']:
    for r in geo[k]['records']:
        add(r['acc'], r['title'], k, abstract=r.get('summary', ''))
for k in ['GEO-1', 'GEO-2']:
    for r in geo[k]['records']:
        if r['acc'] in screen:
            screen[r['acc']]['found_in'].append(k); continue
        t = (r['title'] or '') + ' ' + (r['summary'] or '')
        if ORG.search(t):
            add(r['acc'], r['title'], k, abstract=r.get('summary', ''))
        else:
            screen[r['acc']] = dict(record_id=r['acc'], title=r['title'], level=TA, decision='exclude', exclusion_code='OS',
                                    found_in=[k], note='no organoid term in title or summary: not an organoid unit (other streams screen this query)')
sra = json.load(open(D + 'sra.json'))
for s in sra['studies']:
    add(s['study'], s['name'], 'SRA-1org')
dbg = json.load(open(D + 'dbgap.json'))
for r in dbg['records']:
    s = r.get('d_study_results') or {}
    if r['d_object_type'] == 'study':
        add(s.get('d_study_id'), s.get('d_study_name'), 'DBGAP-1')
ega = json.load(open(D + 'ega_studies.json'))
egaq = json.load(open(D + 'ega_q.json'))
by = {r['accession_id']: r for r in ega}
for i, (q, v) in enumerate(egaq.items(), 1):
    for a in v['org']:
        add(a, by[a]['title'], f'EGA-{i}', abstract=by[a].get('abstract') or '')
add('EGAS50000001348', by['EGAS50000001348']['title'], 'EGA-extra')
zen = json.load(open(D + 'zenodo.json'))
for r in zen['records']:
    add(str(r['id']), r['title'], 'ZEN-1')
syn = json.load(open(D + 'synapse.json'))
for i, (q, v) in enumerate(syn.items(), 1):
    for sid, name in v['org']:
        add(sid, name, f'SYN-{i}')
# citation tracking
kept = {tuple(r['key']) for r in json.load(open(D + 'cite_keep.json'))}
for fn, tag in [('cite_uniq.json', 'CT-1'), ('cite2_uniq.json', 'CT-2')]:
    for r in json.load(open(D + fn)):
        rid = r['key'][1] or (r.get('title') or 'NOID')
        t = (r.get('title') or '') + ' ' + (r.get('abstract') or '')
        line = tag + ':' + ';'.join(r['found'])
        if rid in M or rid in screen:
            add(rid, r.get('title'), line, abstract=r.get('abstract', ''))
        elif ORG.search(t) and CN.search(t):
            add(rid, r.get('title'), line, abstract=r.get('abstract', ''))
        else:
            add(rid, r.get('title'), line, auto=True)

with open(OUTDIR + '/organoids_screening.tsv', 'w', newline='') as fh:
    w = csv.writer(fh, delimiter='\t', lineterminator='\n')
    w.writerow(['record_id', 'title', 'level', 'decision', 'exclusion_code', 'found_in', 'note'])
    for r in screen.values():
        w.writerow([r['record_id'], r['title'], r['level'], r['decision'], r['exclusion_code'], ';'.join(r['found_in']), r['note']])
from collections import Counter
print('records', len(screen))
print(Counter((r['decision'], r['exclusion_code']) for r in screen.values()))
missing = [k for k in M if k not in screen]
print('manual decisions not matched to a record:', missing)
