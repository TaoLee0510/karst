#!/usr/bin/env python3
# UA_4.1: coverage of the recomputations of stage 2B and module M2. No new reading is computed.
# Run: python3 -I R/kn_ua_s4_coverage.py <dir with red_<label>.sha> <output tsv>
import csv, hashlib, os, re, sys

STUDY = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RED, OUT = sys.argv[1], sys.argv[2]
L2B, LM2 = 'ua_s2b_20261227', 'ua_s3m2_20261229'
B = f'{STUDY}/results_local/ua/{L2B}'
M = f'{STUDY}/results_local/ua/{LM2}'
S2B, C2B, SM2, CM2 = f'{B}/score_s2b', f'{B}/second', f'{M}/score_m2', f'{M}/second'

def rows(p):
    with open(p, newline='') as f:
        r = csv.DictReader(f, delimiter='\t', quoting=csv.QUOTE_NONE)
        data = list(r)
        assert 'split' not in r.fieldnames, p
        return data

def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for c in iter(lambda: f.read(1 << 20), b''):
            h.update(c)
    return h.hexdigest()

# ---- 1. hashes
print('== hashes')
for lab, sdir, man, known in ((L2B, S2B, 'ua_manifest.tsv', '4899b044'), (LM2, SM2, 'm2_manifest.tsv', 'b4e6a39d')):
    red = {}
    for line in open(f'{RED}/red_{lab}.sha'):
        h, p = line.split(None, 1)
        red[p.strip()] = h
    c = dict(n=0, mac=0, mac_diff=0, mac_absent=0, red=0, red_diff=0, red_absent=0)
    absent = {}
    entries = [(r['role'], r['file'], r['sha256']) for r in rows(f'{sdir}/{man}')]
    entries = [e for e in entries if e[0] != 'role']
    for role, name, want in entries:
        c['n'] += 1
        if role == 'output':
            lp, rp = f'{sdir}/{name}', f'results_hpc/ua/{lab}/{os.path.basename(sdir)}/{name}'
        elif role in ('code_list', 'spec'):
            lp, rp = f'{STUDY}/{name}', name
        else:
            lp, rp = f'{STUDY}/results_local/ua/{lab}/{name}', f'results_hpc/ua/{lab}/{name}'
        if os.path.isfile(lp):
            c['mac'] += 1
            c['mac_diff'] += sha(lp) != want
        else:
            c['mac_absent'] += 1
            absent[role] = absent.get(role, 0) + 1
        if rp in red:
            c['red'] += 1
            c['red_diff'] += red[rp] != want
        else:
            c['red_absent'] += 1
    mp = f'results_hpc/ua/{lab}/{os.path.basename(sdir)}/{man}'
    mh = sha(f'{sdir}/{man}')
    print(lab, c, 'absent on Mac by role', absent, 'manifest mac', mh[:8], mh.startswith(known), 'red equal', red.get(mp) == mh)

# ---- 2. table coverage
KEYS = {'set', 'engine', 'arm', 'ref', 'bin', 'design_id', 'rate', 'class', 'horizon', 'item', 'reading', 'units', 'kind',
        'distances', 'id', 'version', 'nodes', 'rate_id', 'fault', 'point', 'by', 'level', 'measure', 'role', 'distance', 'order'}

def num(s):
    try:
        return float(s)
    except ValueError:
        return None

def match(a, b, name):
    """Equality of the score table and the second program's table, every shared column."""
    cols = [c for c in a[0] if c in b[0] and c != 'req']
    ALIAS = {'C1': 'K0m', 'C2': 'F1b-m'}
    def norm(c, v):
        if c in ('word', 'value'):
            v = v.replace(', size open', '')
        if c == 'hangs' and v == '-':
            return ''
        if name in ('ua_guardrails', 'ua_decision') and c in ('C', 'value', 'item', 'set'):
            return ALIAS.get(v, v)
        if name == 'ua_alfak' and c == 'ref' or name.startswith('m2_fc') and c in ('arm', 'ref'):
            return v.replace('+default', '')
        if name == 'm2_guardrails' and c == 'measure':
            v = re.sub(r',? (G3 (minus|/) default|median of G3 / default.*)$', '', v).rstrip(',')
            return {'share of convergence code 1': 'share of code 1', 'fitting time': 'time ratio'}.get(v, v)
        if c == 'word':
            return v.replace(', size open', '')
        if name == 'ua_decision' and c == 'value':
            return v.replace(', size open', '')
        if c == 'why':
            return re.sub(r'^\d+ ', '', v)
        return v
    a = [{c: norm(c, v) for c, v in r.items()} for r in a]
    b = [{c: norm(c, v) for c, v in r.items()} for r in b]
    keys = [c for c in cols if c in KEYS]
    if name in ('ua_counts',):
        keys += ['status', 'message']
    if name == 'ua_guardrails':
        keys = ['C', 'id', 'set']
    if name == 'ua_guard52':
        keys = ['set', 'engine', 'C']
    if name == 'm2_guardrails':
        keys = ['id', 'measure', 'set', 'rate', 'role', 'distance']
    idx = {}
    for r in b:
        idx.setdefault(tuple(r[k] for k in keys), []).append(r)
    out = dict(matched=0, unmatched=0, str_diff=0, max_num=0.0, cols=len(cols),
               not_in_second=[c for c in a[0] if c not in b[0]])
    used = set()
    for r in a:
        cand = idx.get(tuple(r[k] for k in keys), [])
        if len(cand) != 1:
            out['unmatched'] += 1
            out.setdefault('um', []).append((tuple(r[k] for k in keys), len(cand)))
            continue
        s = cand[0]
        used.add(id(s))
        out['matched'] += 1
        for c in cols:
            x, y = num(r[c]), num(s[c])
            if x is not None and y is not None:
                d = abs(x - y)
                out['max_num'] = max(out['max_num'], d if d == d else 0.0)
            elif r[c] != s[c]:
                out['str_diff'] += 1
                out.setdefault('which', {}).setdefault(c, []).append((r[c], s[c]))
    out['second_only'] = len(b) - len(used)
    return out

out = []
def add(label, table, kind, n, carries, by, nc, nd, big, tol, only, reason, cov):
    out.append([label, table, kind, n, carries, by, nc, nd, big, tol, only, reason, cov])

cmp2b = {r['table']: r for r in rows(f'{C2B}/compare.tsv')}
cmpm2 = {r['table']: r for r in rows(f'{CM2}/compare.tsv')}
BY2B = 'second program Ver5 (second/compare.tsv; jobs 25988120-26)'
BYM2 = 'second program Ver4 (second/compare.tsv; job 26017946)'

def files(d):
    res = {}
    for root, _, fs in os.walk(d):
        for f in fs:
            res[f] = os.path.join(root, f)
    return res

def kinds(name, data):
    """(kind of row, carries, rows)."""
    def split(cond, a, b):
        x = [r for r in data if cond(r)]
        y = [r for r in data if not cond(r)]
        return [k for k in ((a[0], a[1], x), (b[0], b[1], y)) if k[2]]
    if name == 'ua_diff':
        return split(lambda r: r['word'] not in ('', 'NA'), ('rows with a word', 'word'), ('rows without a word', 'none'))
    if name in ('ua_diff_by_day', 'ua_by_rate'):
        return split(lambda r: r['word'] not in ('', 'NA'), ('rows with a word (no rule)', 'word'), ('rows without a word', 'none'))
    if name == 'ua_decision':
        return [('words, guardrail states, naming, verdict', 'verdict', data)]
    if name == 'ua_guardrails':
        return [('guardrail rows', 'state', data)]
    if name == 'ua_guard52':
        return [('signal rule rows', 'state', data)]
    if name in ('ua_failures', 'ua_no_distance'):
        return [('rows with flag above_5pct', 'state', data)]
    if name == 'ua_counts':
        return [('fit status counts (bookkeeping)', 'none', data)]
    if name in ('ua_sel', 'ua_sel_rate', 'ua_d_i', 'ua_fig2d'):
        return [('estimates; status = computed or not', 'none', data)]
    if name == 'm2_map':
        return [('rows with state (rule)', 'state', data)]
    if name == 'm2_guardrails':
        return split(lambda r: r['role'] == 'rule', ('rule rows', 'state'), ('rows beside (state, no rule)', 'state'))
    if name == 'm2_fc':
        res = []
        for kd in ('log_score', 'records'):
            for ro in ('rule', 'beside'):
                x = [r for r in data if r['kind'] == kd and r['role'] == ro]
                if x:
                    res.append((f'{kd}, {ro}', ('word' if kd == 'log_score' else 'state'), x))
        rest = [r for r in data if r['kind'] not in ('log_score', 'records')]
        if rest:
            res.append(('other kinds', 'none', rest))
        return res
    if name == 'm2_fc_by':
        return split(lambda r: r['word'] not in ('', 'NA'), ('rows with a word (no rule)', 'word'), ('rows without a word', 'none'))
    return [('all rows', 'none', data)]

print('== tables')
for label, sdir, cdir, cmp_, by, tol in ((L2B, S2B, C2B, cmp2b, BY2B, '1e-12'), (LM2, SM2, CM2, cmpm2, BYM2, None)):
    second = files(cdir)
    for name, path in sorted(files(sdir).items()):
        if name in ('ua_manifest.tsv', 'm2_manifest.tsv', 'ua_sheet.txt', 'm2_verdict.tsv', 'm2_checks.tsv'):
            continue
        t = name[:-4]
        data = rows(path)
        sec = rows(second[name]) if name in second else None
        c = cmp_.get(t)
        m = match(data, sec, t) if sec else None
        if t == 'ua_kh':
            m = match(data, rows(f'{cdir}/ua_kh.tsv'), t)
        brief = {k: v for k, v in m.items() if k not in ('which', 'um')}
        print(t, len(data), brief, {k: (len(v), v[:2]) for k, v in m.get('which', {}).items()}, m.get('um', [])[:3])
        tl = tol or ('1e-9' if t.startswith(('m2_map', 'm2_changes', 'm2_guard')) else '1e-12')
        big = max(float(c[k]) for k in ('max_value', 'max_interval', 'largest') if k in c)
        only = int(c.get('not_asked', 0)) if label == L2B else int(c['only_mine_beside'])
        only += int(c['only_theirs']) + (int(c['only_mine']))
        reason = ''
        if only:
            reason = ('second program only: neutral minus default KARST at default rate, not asked by the rules' if label == L2B
                      else 'second program only: all-over-all rows without a rule')
        # differences of representation: note text (guard52), state of rows without a rule (m2_fc), computed flag (m2_fc_by)
        bad = []
        for col, pairs in m.get('which', {}).items():
            if t == 'ua_guard52' and col == 'note' and all(y == '' for _, y in pairs):
                reason += ('; ' if reason else '') + 'note text is not filled by the second program'
            elif t == 'm2_fc' and col == 'state' and all(y == 'NA' for _, y in pairs):
                reason += ('; ' if reason else '') + f'{len(pairs)} log_score rows without a rule: state only in the scorer'
            elif t == 'm2_fc_by' and col == 'word' and all(p == ('ok', 'NA') for p in pairs):
                reason += ('; ' if reason else '') + f'{len(pairs)} rows: status ok in word column only in the scorer (no word)'
            else:
                bad.append((col, pairs[:2]))
        if bad:
            print('UNEXPLAINED', t, bad)
        ok = c and c['differ'] == '0' and m['unmatched'] == 0 and not bad and m['max_num'] <= float(tl) and not m['not_in_second']
        if only or len(kinds(t, data)) > 1:
            reason += ('; ' if reason else '') + 'differences and one-program rows are counted per table'
        for kind, carries, sub in kinds(t, data):
            add(label, t, kind, len(sub), carries, by, len(sub), c['differ'], f'{big:.2g}', tl, only, reason, 'yes' if ok else 'partly')

# verdict tables of M2
sv, cv = rows(f'{SM2}/m2_verdict.tsv'), rows(f'{CM2}/m2_verdict.tsv')
def canon(v):
    return v.replace('map point 2: ', '').replace('map point 1: ', '').replace(' rate', '')
a = [(r['item'], canon(r['value'])) for r in sv if r['item'] in ('verdict', 'broken', 'falls')]
b = [(r['item'], canon(r['value'])) for r in cv]
c = cmpm2['m2_verdict']
print('m2_verdict: verdict+broken+falls equal', a == b, len(a), len(b))
add(LM2, 'm2_verdict', 'verdict', 1, 'verdict', BYM2, c['rows'], c['differ'], c['largest'], '1e-12', 0, '', 'yes')
add(LM2, 'm2_verdict', 'broken and falls rows', len(a) - 1, 'state', 'second/m2_verdict.tsv lists them; compare.tsv counts 1 row only; matched here', len(b) - 1, sum(x != y for x, y in zip(a, b)) , 0, 'text', 0,
    'not counted in compare.tsv; the states behind them are compared in m2_map', 'yes' if a == b else 'partly')
rest = [r['item'] for r in sv if r['item'] not in ('verdict', 'broken', 'falls')]
add(LM2, 'm2_verdict', 'restatement rows: ' + ', '.join(sorted(set(rest))), len(rest), 'word', 'none', 0, '', '', '', len(rest),
    'text rows of the scorer only; words and states they repeat are compared in m2_fc and m2_map; the rest is fixed text', 'partly')
ch = rows(f'{SM2}/m2_checks.tsv')
add(LM2, 'm2_checks', 'run checks C1-C6', len(ch), 'state', 'none', 0, '', '', '', len(ch),
    'states of run checks (C4 explained by main), not a reading of results; no second program', 'no')

# sheet of 2B: every line of the decision, guardrail and failure sections against the compared tables
sheet = open(f'{S2B}/ua_sheet.txt').read()
exp = [f"{r['item']} {r['set']}: {r['value']}" for r in rows(f'{S2B}/ua_decision.tsv')]
exp += [f"{r['C']} {r['id']} {r['set']}: {r['state']}" for r in rows(f'{S2B}/ua_guardrails.tsv')]
exp += [f"{r['arm']} {r['engine']}: {r['n_planned']}, {r['n_failed']}" for r in rows(f'{S2B}/ua_failures.tsv')]
sec, seen = None, []
for line in sheet.splitlines():
    if line.startswith('## '):
        sec = line[3:].split()[0]
    elif line and sec in ('decision', 'guardrails', 'failures'):
        seen.append(line)
miss = [x for x in seen if x not in exp]
print('sheet lines', len(seen), 'not in tables', miss)
add(L2B, 'ua_sheet.txt', 'decision, guardrail and failure lines', len(seen), 'verdict', 'no own comparison; lines equal the compared ua_decision, ua_guardrails, ua_failures', len(seen) - len(miss), len(miss), '', 'text', 0, 'text copy of compared tables', 'yes' if not miss else 'partly')

# used by the reports, outside the score folders
add(LM2, 'by_base_job26017970.txt', 'the four bases behind the one fall (report first page)', '', 'none', 'none', 0, '', '', '', '',
    'made after the scoring from the second program counts; no rule; itself not recomputed', 'no')

with open(OUT, 'x', newline='') as f:
    w = csv.writer(f, delimiter='\t', lineterminator='\n')
    w.writerow('label table kind_of_rows rows carries compared_by rows_compared rows_different largest_difference tolerance only_in_one_program reason covered'.split())
    w.writerows(out)
print('rows written', len(out))

# ---- 3. first pages
def first_page(p):
    t = open(p).read()
    return t[t.index('## First page'):t.index('\n## 1. ')]

def dec(s):
    return len(s.split('.')[1]) if '.' in s else 0

def same(s, v, scale=1.0):
    s = s.replace('−', '-').replace('+', '').replace(',', '')
    return abs(float(v) * scale - float(s)) <= 0.5 * 10 ** (-dec(s)) + 1e-9

NUM = r'[+−-]?\d+(?:,\d{3})*(?:\.\d+)?'
res = dict(traced=0, bad=[])
SEEN = set()
def chk(tag, s, v, scale=1.0):
    if v is not None and same(s, v, scale):
        res['traced'] += 1
        SEEN.add(s.replace('−', '-').replace('+', ''))
    else:
        res['bad'].append((tag, s, v))

def one(table, **f):
    x = [r for r in table if all(r[k] == v for k, v in f.items())]
    assert len(x) == 1, (f, len(x))
    return x[0]

def seq(tag, strings, row, cols, scale=1.0):
    for s, c in zip(strings.split(), cols.split()):
        chk(f'{tag}:{c}', s, row[c], scale)

# 2B
d = rows(f'{S2B}/ua_diff.tsv'); fp = first_page(f'{STUDY}/report/REP_UA_stage2B_Ver2.md')
ARM = {'Route 1': 'K0m', 'Route 2': 'F1b-m', 'default KARST': 'K0', 'neutral': 'N', 'the true landscape': 'T', 'route 1': 'K0m'}
SETS = ('held_own_pool3', 'held_cpl_old15')
for line in fp.splitlines():
    g = re.match(r'\| (Route \d) minus ([^|(]+?)(?: \([^)]*\))? \|(.*)\|(.*)\|$', line)
    if g:
        for st, cell in zip(SETS, (g.group(3), g.group(4))):
            r = one(d, set=st, arm=ARM[g.group(1)], ref=ARM[g.group(2)])
            v = re.findall(NUM, cell)
            seq(f'table {r["arm"]}-{r["ref"]} {st}', ' '.join(v), r, 'D lo hi')
            w = re.sub(r'\[.*?\]|' + NUM, '', cell).strip()
            if w:
                chk_w = w.split('(')[0].strip()
                if chk_w != r['word']:
                    res['bad'].append(('word', w, r['word']))
own = dict(set='held_own_pool3'); cpl = dict(set='held_cpl_old15')
cnt = rows(f'{S2B}/ua_counts.tsv')
for st, n_ds, nb in ((SETS[0], '635', '11'), (SETS[1], '843', '9')):
    chk('n data sets', n_ds, one(cnt, set=st, arm='K0', status='ok')['n'])
    chk('n bases', nb, one(d, set=st, arm='F1b-m', ref='K0')['n_base'])
chk('gain own', '0.381', one(d, arm='F1b-m', ref='K0', **own)['D']); chk('possible own', '1.255', one(d, arm='F1b-m', ref='K0', **own)['gamma'])
chk('gain cpl', '0.446', one(d, arm='F1b-m', ref='K0', **cpl)['D']); chk('possible cpl', '1.188', one(d, arm='F1b-m', ref='K0', **cpl)['gamma'])
seq('F-N own', '+0.156 +0.013 +0.381', one(d, arm='F1b-m', ref='N', **own), 'D lo hi')
seq('F-N cpl', '−0.087 −0.229 +0.106', one(d, arm='F1b-m', ref='N', **cpl), 'D lo hi')
for tag, s, a, r_, k in (('def own gain', '+0.430 +0.360 +0.628', 'F1b-m', 'K0', own), ('def cpl gain', '+0.466 +0.406 +0.713', 'F1b-m', 'K0', cpl),
                        ('def own N', '−0.074 −0.104 +0.104', 'F1b-m', 'N', own), ('def cpl N', '−0.106 −0.291 −0.051', 'F1b-m', 'N', cpl)):
    seq(tag, s, one(d, arm=a + '+default', ref=r_ + '+default', **k), 'D lo hi')
fg = rows(f'{S2B}/ua_fig2d.tsv')
seq('signal all cells own', '−0.056 −0.141 −0.009', one(fg, arm='F1b-m', ref='K0', **own), 'estimate ci_low ci_high')
seq('signal all cells cpl', '−0.057 −0.091 −0.027', one(fg, arm='F1b-m', ref='K0', **cpl), 'estimate ci_low ci_high')
for st, a2, a1 in (('all_bg-G', '−0.285', '−0.785'), ('all_bg-MG', '−0.198', '−0.385')):
    chk('controls lower end route 2', a2, one(d, set=st, arm='F1b-m', ref='N')['lo'])
    chk('controls lower end route 1', a1, one(d, set=st, arm='K0m', ref='N')['lo'])
chk('bound', '−0.02', one(rows(f'{S2B}/ua_guardrails.tsv'), C='F1b-m', id='F-b log score C-K0, lower end', set='all_bg-G')['bound'])
half = rows(f'{S2B}/ua_controls_by_half.tsv')
for st, tot in (('all_bg-G', '9'), ('all_bg-MG', '12')):
    chk('pilot bases', '6', one(half, set=st + ':pilot', arm='F1b-m', ref='K0')['n_base'])
    chk('all bases', tot, one(d, set=st, arm='F1b-m', ref='K0')['n_base'])
def left(page):
    t = re.sub(r'!\[.*?\)|`[^`]*`', ' ', page)
    return [x for x in re.findall(r'(?<![A-Za-z_\d.])' + NUM + r'(?:e[−-]\d+)?%?', t)
            if x.replace('−', '-').replace('+', '').rstrip('%') not in SEEN]
print('2B first page: traced', res['traced'], 'bad', res['bad'])
print('2B left', left(fp))
SEEN = set()

# M2
res = dict(traced=0, bad=[])
mp, fc = rows(f'{SM2}/m2_map.tsv'), rows(f'{SM2}/m2_fc.tsv')
gr, by_ = rows(f'{SM2}/m2_guardrails.tsv'), rows(f'{SM2}/m2_map_by.tsv')
fp2 = first_page(f'{STUDY}/report/REP_UA_M2_Ver2.md')
FAULT = {'Large steps fitted too low': 'E', 'Wrong sign on large steps': 'S', 'Steps off by at least the threshold': 'W'}
S = {'Own': 'own_pool3', 'Coupled': 'cpl_old15'}
for line in fp2.splitlines():
    c = [x.strip() for x in line.strip('|').split('|')]
    if line.startswith('|') and c[0] in FAULT:
        k = dict(fault=FAULT[c[0]], set=S[c[1]], rate=c[2])
        r2 = one(mp, point='2', **k)
        seq(f'map {k} n', ' '.join(x.strip() for x in c[3].split(' / ')), r2, 'n_bases n_data_sets n_pairs')
        seq(f'map {k} shares', c[4].strip('%') + ' ' + c[5].strip('%'), r2, 'share_default share_g3', 100)
        seq(f'map {k} 99.5', ' '.join(re.findall(NUM, c[6])), r2, 'diff_mean lo hi', 100)
        if c[7] != '–':
            seq(f'map {k} 98.3', ' '.join(re.findall(NUM, c[7])), one(mp, point='1', **k), 'lo hi', 100)
        seq(f'map {k} median', ' '.join(re.findall(NUM, c[8])), r2, 'diff_median med_lo med_hi', 100)
        st = one(mp, point='1' if 'falls' in c[9] else '2', **k)['state']
        if c[9].strip('*').split(':')[0] != st:
            res['bad'].append(('state', c[9], st))
    elif line.startswith('|') and c[0] in S:
        r = one(fc, kind='log_score', set=S[c[0]], rate=c[1])
        n_base, n_ds = c[2].split(' / ')
        chk('fc n bases', n_base, r['n_base'])
        fb = one(rows(f'{SM2}/m2_fc_by.tsv'), set=S[c[0]], rate=c[1], by='day', level='11', measure='log_score',
                 arm='G3' + ('+default' if c[1] == 'default' else ''), ref='F1b-m' + ('+default' if c[1] == 'default' else ''))
        chk('fc n data sets (day 11 units)', n_ds, fb['n_units'])
        seq('fc D', ' '.join(re.findall(NUM, c[3])), r, 'D lo hi')
        if c[4] != 'none exists':
            chk('fc gamma', c[4], r['gamma'])
        if c[5] != r['word'] or c[6] != r['state']:
            res['bad'].append(('fc word', c[5], r['word']))
def m(point, f, st, rate):
    return one(mp, point=point, fault=f, set=st, rate=rate)
for tag, s, f, st, rate in (('S own def', '+6.5 +1.7 +11.0', 'S', 'own_pool3', 'default'), ('S cpl def', '+12.0 +4.8 +19.2', 'S', 'cpl_old15', 'default'),
                            ('W own true', '+2.3 +1.0 +3.8', 'W', 'own_pool3', 'true'), ('W own def', '+1.4 +0.3 +2.6', 'W', 'own_pool3', 'default'),
                            ('W cpl def', '+1.3 +0.4 +2.3', 'W', 'cpl_old15', 'default'), ('W cpl true', '+0.6 +0.1 +1.1', 'W', 'cpl_old15', 'true')):
    seq(tag, s, m('2', f, st, rate), 'diff_mean lo hi', 100)
seq('S own shares', '32.0 38.6', m('2', 'S', 'own_pool3', 'default'), 'share_default share_g3', 100)
seq('S cpl shares', '62.0 74.0', m('2', 'S', 'cpl_old15', 'default'), 'share_default share_g3', 100)
chk('W own def median', '+1.0', m('2', 'W', 'own_pool3', 'default')['diff_median'], 100)
chk('W cpl def median', '+0.8', m('2', 'W', 'cpl_old15', 'default')['diff_median'], 100)
e = m('1', 'E', 'own_pool3', 'true')
seq('E shares', '27.0 23.1', e, 'share_default share_g3', 100)
seq('E fall', '−3.93 −9.33 −0.09', e, 'diff_mean lo hi', 100)
chk('E median', '0', e['diff_median']); chk('E bases', '11', e['n_bases'])
nd = [x for x in gr if x['id'] == 'N-d' and x['set'] == 'bg-G' and x['role'] == 'rule' and same('1.0195', x['value'])]
chk('controls A one-step ratio', '1.0195', nd[0]['value'] if nd else None)
chk('its bound', '1.02', nd[0]['bound'] if nd else None)
for st in ('own_pool3', 'cpl_old15'):
    x = one(gr, id='N-c', measure='failed fits, G3 minus default', set=st, rate='true')
    chk('failed fits difference = bound', x['bound'], x['value'])
print('M2 first page: traced', res['traced'], 'bad', res['bad'])
print('M2 left', left(fp2))
print('true_rate levels', sorted({(x['set'], x['level']) for x in by_ if x['by'] == 'true_rate'}))
