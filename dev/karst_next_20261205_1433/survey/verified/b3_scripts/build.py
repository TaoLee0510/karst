"""Build survey/verified/{stream}.tsv, field_status.tsv, merges.tsv, dropped.tsv from the raw sheets,
the quote-match tables (out/match_*.tsv) and corrections.py.  Prints the counts for log/B3.md."""
import collections, sys
from b3lib import *
from corrections import *

OUT = f'{STUDY}/survey/verified'
HEAD = open(f'{STUDY}/survey/EXTRACTION.tsv').read().strip('\n').split('\t')
ABS = re.compile(r'^\s*(not[ _]reported|not[ _]extracted|not found|not estimated|not[ _]applicable|unknown)\b', re.I)

def absent(v):
    m = ABS.match(v or '')
    if not m: return None
    k = m.group(1).lower().replace(' ', '_')
    return 'not_applicable' if k == 'not_applicable' else ('unknown' if k == 'unknown' else 'not_reported')

def clean(x):
    return re.sub(r'\s+', ' ', (x or '').replace('\t', ' ')).strip()

TECH = [(r'\bDLP\+', 'DLP+'), (r'\bACT\b|acoustic cell tagmentation', 'ACT'), (r'10x Genomics single-cell CNV|single-cell CNV \(scCNV\)|scCNV', '10x_CNV'),
        (r'G-banding', 'G-banding'), (r'interphase FISH', 'interphase_FISH'), (r'mtscATAC|scATAC-seq with', 'scATAC_inferred'),
        (r'scRNA|snRNA|single-nucleus RNA', 'scRNA_inferred')]
def tech_enum(v, tier):
    if v in ('DLP+', 'ACT', '10x_CNV', 'scKaryo-seq', 'scWGS_other', 'targeted_scDNA_panel', 'scRNA_inferred', 'multiome_inferred', 'scATAC_inferred', 'M-FISH', 'SKY', 'G-banding', 'interphase_FISH', 'other'):
        return v
    for rx, e in TECH:
        if re.search(rx, v, flags=re.I): return e
    return 'scWGS_other' if str(tier) == '1' else 'other'

def match_table(stream):
    d = collections.defaultdict(list)
    with open(f'out/match_{stream}.tsv') as f:
        for x in csv.DictReader(f, delimiter='\t'):
            d[(x['row_id'], x['field'])].append(x['status'])
    return d

INVTOK = {'yes': [r'PRJNA645018', r'phs003249', r'\bSA(039|1035|532|535|609|906|000|001)\b'],
          'unknown': [r'gliobl|glioma|\bGBM\b', r'ovar', r'melanom', r'head and neck|HNSC']}
def seen_rule(x):
    blob = ' '.join([x['unit_id'], x['accession'], x['data_set_name']])
    if any(re.search(p, blob) for p in INVTOK['yes']): return 'yes'
    if any(re.search(p, x['tissue'] + ' ' + x['data_set_name'], flags=re.I) for p in INVTOK['unknown']): return 'unknown'
    return 'no'

merged_away = {b: a for a, b, k, n in MERGE}
ACHK = {}
if os.path.exists('out/absent_check.tsv'):
    with open('out/absent_check.tsv') as f:
        for a in csv.DictReader(f, delimiter='\t'): ACHK[(a['row_id'], a['field'])] = a['result']
fs = []          # field status rows
dropped = []
counts = collections.Counter()
rowstat = {}
unresolved = []
keys_seen = collections.defaultdict(list)

for s in STREAMS:
    M = match_table(s)
    out_rows = []
    for x in rows(s):
        rid = x['row_id']
        if rid in DROP:
            dropped.append((rid, s, x['data_set_name'], x['doi_primary'] or 'none', x['accession'], DROP[rid][0], DROP[rid][1])); counts['dropped'] += 1; continue
        if rid in merged_away:
            counts['merged'] += 1; continue
        y = dict(x); notes_add = []; as_stated = []; any_corr = False
        for k, v in BOOK.get(rid, {}).items():
            y[k] = v; any_corr = True
            fs.append((rid, k, 'corrected', clean(x[k]), v, 'B3 look-up', '', '', 'bookkeeping column changed by B3'))
        for f in FIELDS:
            raw_v, raw_q, raw_l = x[f], x[f + '_quote'], x[f + '_link']
            v, q, l = raw_v, raw_q, raw_l
            st = None; method = ''; note = ''
            c = C.get((rid, f))
            ms = M.get((rid, f), [])
            if c:
                v = c.get('value', v); q = c.get('quote', q); l = c.get('link', l); st = c['status']; note = c.get('note', ''); method = 'B3 check of the source'
            elif f == 'seen_by_karst':
                r = seen_rule(x)
                if r == raw_v.strip(): st = 'verified'; method = 'names and accessions against INVENTORY.md'
                else: st = 'corrected'; v = r; note = f'was {raw_v}'; method = 'names and accessions against INVENTORY.md'
            elif not raw_q.strip():
                a = absent(raw_v)
                if a:
                    if f in ('interval_passages', 'interval_divisions_est') and (a == 'not_applicable' or f == 'interval_divisions_est'):
                        st = 'absent_checked'; method = 'cannot apply or follows from missing inputs'
                        if f == 'interval_divisions_est': a = 'not_applicable'
                    elif ACHK.get((rid, f)) in ('none', 'hit'):
                        st = 'absent_checked'; method = 'keyword search of the methods sections of the row\'s PMC sources' + ('' if ACHK[(rid, f)] == 'none' else '; hits read, none gives a value for the single-cell data')
                    else:
                        st = 'absent_unchecked'; method = 'no value claimed by B2; not searched by B3'
                elif f == 'lineage_structure':
                    st = 'verified'; method = 'follows from the time-point design (quote of n_timepoints)'
                elif f == 'cn_resolution':
                    st = 'absent_checked' if ACHK.get((rid, f)) in ('none', 'hit') else 'absent_unchecked'; v = 'not_reported'; note = f'raw value without a quote: {clean(raw_v)}'; method = 'no quote; set to not_reported'
                elif f == 'has_processed_cn_matrix' and raw_v.strip().lower().startswith('no'):
                    st = 'verified'; method = 'follows from the deposit named in the accession field (raw reads or expression data only)'
                else:
                    unresolved.append((rid, f, 'value without quote', clean(raw_v)[:80])); st = 'not_found'
            else:
                bad = [m for m in ms if not (m in ('exact', 'squash'))]
                if ms and not bad: st = 'verified'; method = 'quote found in the linked source'
                elif ms and all(m.startswith('elsewhere') or m in ('exact', 'squash') for m in ms): st = 'verified'; method = 'quote found in a source of the row'
                else: unresolved.append((rid, f, 'quote not matched', ','.join(sorted(set(bad)))[:60])); st = 'not_found'
            # ---- vocabulary
            a = absent(v)
            extra = ''
            if a in ('not_reported', 'not_applicable') and f != 'has_processed_cn_matrix':
                rest = clean(ABS.sub('', v, count=1)).strip(' ;:()')
                if rest and st not in ('corrected',): extra = rest
                elif rest: extra = rest
                v = a
                if st == 'verified' and not q.strip(): st = 'absent_checked' if c else st
            if f == 'system':
                e = 'patient' if v.lower().startswith('patient') else v
                if e != v: as_stated.append(f'system = {clean(v)}'); v = e
            elif f == 'technology':
                e = tech_enum(v, x['tier'])
                if e != v: as_stated.append(f'technology = {clean(v)}'); v = e
            elif f == 'n_timepoints':
                m = re.match(r'\s*(?:up to )?(\d+)', v)
                e = m.group(1) if m else ('2' if re.search(r'several|longitudinal|serial', v) else v)
                if e != v.strip():
                    as_stated.append(f'n_timepoints = {clean(v)}')
                    if re.search(r'or more|several|\(in |longitudinal', v): notes_add.append('n_timepoints is a lower bound')
                    v = e
            elif f == 'treatment' and s == 'patients' and not a:
                e = 'untreated' if re.search(r'treatment-na', v, flags=re.I) else 'treated'
                if e != v: as_stated.append(f'treatment = {clean(v)}'); v = e
            elif f == 'lineage_structure':
                e = 'serial' if v.lower().startswith('serial') else ('branching' if v.lower().startswith('branching') else v)
                if e != v: as_stated.append(f'lineage_structure = {clean(v)}'); v = e
            elif f == 'access':
                lv = v.lower()
                e = 'open' if (lv.startswith('open') or lv.startswith('stated public')) else ('controlled' if lv.startswith('controlled') else v)
                if e != v: as_stated.append(f'access = {clean(v)}'); v = e
            elif f == 'has_processed_cn_matrix':
                lv = v.lower()
                e = v if v in ('integer_cn', 'binned_reads', 'no', 'unknown') else ('no' if lv.startswith('no') and not lv.startswith('not') else ('unknown' if lv.startswith(('unknown', 'not')) else v))
                if e != v:
                    if clean(v) not in ('not_reported',): as_stated.append(f'has_processed_cn_matrix = {clean(v)}')
                    v = e
                if v not in ('integer_cn', 'binned_reads', 'no', 'unknown'): unresolved.append((rid, f, 'vocabulary', v))
            if extra: as_stated.append(f'{f}: {extra}')
            y[f], y[f + '_quote'], y[f + '_link'] = clean(v), clean(q), clean(l)
            if st == 'corrected': any_corr = True
            counts[st] += 1
            raw_show = '[removed by B3: the raw value stated an outcome]' if (c and f == 'ploidy_or_wgd' and 'outcome' in note + ' ' + c.get('note', '') or (c and f == 'ploidy_or_wgd' and 'change during the time course' in c.get('note', ''))) else clean(raw_v)
            fs.append((rid, f, st, raw_show, clean(v), method, clean(q)[:300], clean(l), note))
        # ---- notes and flags
        n = clean(x['notes'])
        for fl in UNFLAG.get(rid, []): n = n.replace('Earlier note no_paper withdrawn: paper found.', 'Paper found by B2.').replace(fl, fl.replace('_', ' '))
        for fl in FLAGS.get(rid, []):
            if fl not in n: notes_add.insert(0, fl)
        rr = RESULTS_READ.get(rid) or ('B2 patients (log/VIOLATIONS.md names "most unseen patient rows" without a list; all patient-stream rows are labelled)' if s == 'patients' and y['seen_by_karst'] != 'yes' else None)
        if rr: notes_add.insert(0, f'results_read_by_survey [{rr}]')
        if rid in NOTE: notes_add.append(NOTE[rid])
        if as_stated: notes_add.append('as_stated: ' + ' | '.join(as_stated))
        y['notes'] = clean(n + (' || B3: ' if notes_add else '') + ' ; '.join(notes_add))
        y['b3_status'] = 'corrected' if any_corr else 'verified'
        y['use_tier'] = ''
        rowstat[rid] = y['b3_status']; counts['row_' + y['b3_status']] += 1
        for acc in re.findall(r'(GSE\d+|EGA[SD]\d+|PRJ[NE][AB]\d+|phs\d{6}|zenodo\.\d+)', y['accession']):
            keys_seen[(acc, clean(y['unit_id'])[:40])].append(rid)
        out_rows.append(y)
    with open(f'{OUT}/{s}.tsv', 'w') as fo:
        fo.write('\t'.join(HEAD) + '\n')
        for y in out_rows: fo.write('\t'.join(clean(y[h]) for h in HEAD) + '\n')
    print(s, 'rows written', len(out_rows))

with open(f'{OUT}/field_status.tsv', 'w') as fo:
    fo.write('row_id\tfield\tverify_status\traw_value\tverified_value\tmethod\tquote\tlink\tnote\n')
    for r in fs: fo.write('\t'.join(clean(str(a)) for a in r) + '\n')
with open(f'{OUT}/dropped.tsv', 'w') as fo:
    fo.write('row_id\tstream\tdata_set_name\tdoi_primary\taccession\treason\tdetail\n')
    for r in dropped: fo.write('\t'.join(clean(a) for a in r) + '\n')
with open(f'{OUT}/merges.tsv', 'w') as fo:
    fo.write('kept_row\tdropped_row\tkey\twho\tnote\n')
    for a, b, k, n in MERGE: fo.write('\t'.join([a, b, k, 'B3 (claude-fable-5-2)', n]) + '\n')

print('field statuses', {k: v for k, v in sorted(counts.items())})
dups = {k: v for k, v in keys_seen.items() if len(v) > 1}
print('same accession and unit in more than one kept row:', dups if dups else 'none')
print('unresolved', len(unresolved))
for u in unresolved: print('   ', u)
