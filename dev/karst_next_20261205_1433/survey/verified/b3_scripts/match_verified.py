"""Pass 1: fetch every link of the raw sheets and test whether each quote is in the linked source.
Writes out/match_<stream>.tsv: row_id, field, part, status (exact|squash|elsewhere|no|empty|nofetch), link kinds.
Prints counts only; no source text is written into the study folder."""
import sys, collections
from b3lib import *
os.makedirs('out', exist_ok=True)
def urls(s):
    return [u.rstrip(';,).]') for u in re.findall(r'https?://[^\s\]]+', s)]
def parts(q):
    q = q.strip()
    if not q: return []
    if q.lower().startswith('derived:'):
        m = re.search(r'inputs?:(.*)$', q, flags=re.S)
        body = m.group(1) if m else ''
        qs = re.findall(r"'([^']{12,})'", body) + re.findall(r'"([^"]{12,})"', body)
        if not qs: qs = [p for p in re.split(r'\s\|\s', body)]
    else:
        qs = re.split(r'\s\|\s', q)
    out = []
    for p in qs:
        for pp in re.split(r'\s?\.\.\.\s?|\s?…\s?|\s\[\.\.\.\]\s', p):
            pp = pp.strip().strip('"').strip()
            if len(pp) >= 6: out.append(pp)
    return out
txt = {}
def T(u):
    if u not in txt:
        k, t = source_text(u)
        t2 = strip_tags(t)
        txt[u] = (k, norm(t2), squash(t2), len(t))
    return txt[u]
streams = sys.argv[1:] or STREAMS
for s in streams:
    R = rows(s, 'verified'); out = []; c = collections.Counter()
    for x in R:
        allu = sorted({u for f in FIELDS for u in urls(x[f + '_link'])})
        for f in FIELDS:
            us = urls(x[f + '_link']); ps = parts(x[f + '_quote'])
            if not ps:
                st = 'empty' if not x[f + '_quote'].strip() else 'noparts'
                out.append((x['row_id'], f, '', st, ','.join(T(u)[0] for u in us))); c[st] += 1; continue
            for p in ps:
                st = 'no'
                if not us: st = 'nolink'
                for u in us:
                    k, tn, ts, n = T(u)
                    if n < 200: st = 'nofetch' if st in ('no', 'nolink') else st; continue
                    r = found(p, tn, ts)
                    if r in ('exact', 'squash'): st = r; break
                    st = 'no'
                if st in ('no', 'nofetch', 'nolink'):
                    for u in allu:
                        k, tn, ts, n = T(u)
                        if n >= 200 and found(p, tn, ts) in ('exact', 'squash'): st = 'elsewhere:' + u; break
                out.append((x['row_id'], f, p, st, ','.join(T(u)[0] for u in us))); c[st.split(':')[0]] += 1
    with open(f'out/matchv_{s}.tsv', 'w') as fo:
        fo.write('row_id\tfield\tquote_part\tstatus\tlink_kinds\n')
        for o in out: fo.write('\t'.join(o) + '\n')
    print(s, dict(c))
bad = sorted((u, v[0], v[3]) for u, v in txt.items() if v[3] < 200)
print('links fetched', len(txt), 'failed', len(bad))
for b in bad: print('  FAIL', b)
