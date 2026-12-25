#!/usr/bin/env python3
"""Build survey/raw/patients.tsv for package B2, stream patients.
Every quote is checked to be a verbatim substring of the source text that was read
(PubMed abstract, PMC/Europe PMC full text, GEO/BioProject/EGA metadata), unless it is a
derived value ('derived: ...') or empty."""
import json, glob, os, sys, csv

S = '/private/tmp/claude-107865/s/658345005886/scratchpad/b2p'
STUDY = '/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433'
A = json.load(open(f'{S}/abs.json'))
FT = {os.path.basename(f)[:-4]: open(f).read() for f in glob.glob(f'{S}/ft/*.txt')}
GEO = {}
for f in ('geo.json',):
    for r in json.load(open(f'{S}/{f}')):
        GEO[r['acc']] = r['title'] + ' ' + r['summary']
for u, x in list(json.load(open(f'{S}/geo_sel.json'))['result'].items()) + list(json.load(open(f'{S}/geo_extra.json'))['result'].items()):
    if u != 'uids':
        GEO[x['accession']] = x['title'] + ' ' + x.get('summary', '')
BP = {}
for u, x in json.load(open(f'{S}/bps.json'))['result'].items():
    if u != 'uids':
        BP[x['project_acc']] = x.get('project_title', '') + ' ' + x.get('project_description', '')
EGA = {x['accession_id']: ' '.join(str(x.get(k) or '') for k in ('title', 'description', 'abstract'))
       for x in json.load(open(f'{S}/ega_all.json'))}
INV = open('/Users/4482173/Documents/GitHub/karst/dev/realdata_provenance_20261205/INVENTORY.md').read()

def src_text(key):
    if key.startswith('PMID'):
        return A[key[4:]]
    if key.startswith('PMC') or key.startswith('kim'):
        return FT[key]
    if key.startswith('GSE'):
        return GEO[key]
    if key.startswith('PRJ'):
        return BP[key]
    if key.startswith('EGAS'):
        return EGA[key]
    if key == 'INV':
        return INV
    if key == 'WEB':
        return None  # quote taken from a web page read with WebFetch/WebSearch; checked by B3
    raise KeyError(key)

def norm(s):
    return ' '.join(s.split())

CHECKS = []
def F(value, quote='', link='', src=None):
    if quote and not quote.startswith('derived:') and src:
        t = src_text(src)
        if t is not None and norm(quote) not in norm(t):
            raise SystemExit(f'QUOTE NOT FOUND in {src}: {quote[:120]}')
        CHECKS.append((src, quote[:60]))
    if len(quote) > 300 and not quote.startswith('derived:'):
        raise SystemExit(f'QUOTE TOO LONG: {quote[:80]}')
    return (str(value), quote, link)

def NR(link, what='not reported'):
    return (what, '', link)

PM = lambda p: f'https://pubmed.ncbi.nlm.nih.gov/{p}/ (Abstract)'
PMC = lambda p, sec: f'https://pmc.ncbi.nlm.nih.gov/articles/{p}/ ({sec})'
GEOL = lambda g: f'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc={g}'
BPL = lambda b: f'https://www.ncbi.nlm.nih.gov/bioproject/{b}'
EGAL = lambda e: f'https://ega-archive.org/studies/{e} (study description; metadata.ega-archive.org/studies)'
INVL = 'dev/realdata_provenance_20261205/INVENTORY.md (Summary: label and last development use per data set)'
NA_PAT = ('not applicable (patient; no culture passages)', '', 'survey/PROTOCOL.md section 9 (Units)')
NO_DT = lambda link: ('not reported', '', link)

def seen_no(tissue):
    return ('no', f'derived: tissue "{tissue}" matches none of the INVENTORY sets (Salehi lines, GBM, Ovarian, HNSC, Melanoma, Kester colon organoids, Curtis gastric organoids); inputs: INVENTORY summary table', INVL)
def seen_unknown(label):
    return F('unknown', label, INVL, 'INV')

FIELDS = ['system', 'tissue', 'technology', 'cn_resolution', 'n_timepoints', 'timepoint_labels',
          'interval_days', 'interval_passages', 'interval_divisions_est', 'doubling_time_hours',
          'cells_per_timepoint_qc', 'treatment', 'ploidy_or_wgd', 'lineage_structure', 'access',
          'accession', 'licence', 'has_processed_cn_matrix', 'seen_by_karst']
BOOK = ['row_id', 'stream', 'data_set_name', 'unit_id', 'doi_primary', 'doi_other', 'papers',
        'found_via', 'tier', 'use_tier', 'b3_status', 'notes']

ROWS = []
def row(**kw):
    ROWS.append(kw)

ABS_NOTE = 'Abstract/repository-level extraction only; full text not read in B2 (fields marked "not extracted").'
def NX(link):
    return ('not extracted', '', link)

exec(open(f'{S}/rows_def.py').read())

header = open(f'{STUDY}/survey/EXTRACTION.tsv').readline().rstrip('\n').split('\t')
out = []
for i, r in enumerate(ROWS, 1):
    rec = {'row_id': f'patients-{i:03d}', 'stream': 'patients', 'use_tier': '', 'b3_status': ''}
    for b in BOOK:
        if b in r:
            rec[b] = r[b]
    for fld in FIELDS:
        v, q, l = r[fld]
        rec[fld], rec[fld + '_quote'], rec[fld + '_link'] = v, q, l
    for h in header:
        rec.setdefault(h, '')
        rec[h] = str(rec[h]).replace('\t', ' ').replace('\n', ' ')
    out.append(rec)

with open(f'{STUDY}/survey/raw/patients.tsv', 'w', newline='') as fh:
    fh.write('\t'.join(header) + '\n')
    for rec in out:
        fh.write('\t'.join(rec[h] for h in header) + '\n')
print('rows', len(out), 'quote checks', len(CHECKS))
