"""Keyword search of the methods-like sections of each row's PMC sources for fields B2 left empty.
Writes out/absent_check.tsv (row, field, result: none | hit, sentence). Methods sections only."""
from b3lib import *
from design import *
from corrections import DROP, MERGE
RX = {'doubling_time_hours': r'doubling time|population doubling|doublings? (per|every)|divide every|generation time',
      'cn_resolution': r'\b\d+(\.\d+)?[- ]?(kb|Mb|kbp|Mbp)\b[^.]{0,40}\b(bin|window|resolution|segment)|\b(bin|window)s? (size )?of \d+|variable bins|\d+[- ]?(kb|Mb) (bins|windows|resolution)'}
gone = set(DROP) | {b for a, b, k, n in MERGE}
cache = {}
out = []
for s in STREAMS:
    for x in rows(s):
        if x['row_id'] in gone: continue
        pmcs = sorted(set(re.findall(r'PMC\d+', ' '.join(x[f + '_link'] for f in FIELDS))))
        for f, rx in RX.items():
            v = x[f].strip().lower()
            if not re.match(r'not[ _](reported|extracted)|inferred from', v): continue
            if not pmcs: out.append((x['row_id'], f, 'no_fulltext', '')); continue
            hits = []
            for p in pmcs:
                if p not in cache: cache[p] = design_text(pmc_xml(p))
                for top, cur, txt in cache[p]:
                    for sen in sentences(txt):
                        if re.search(rx, sen, flags=re.I): hits.append(f'[{p} {cur[:30]}] {sen[:260]}')
            out.append((x['row_id'], f, 'hit' if hits else 'none', ' || '.join(hits[:2])))
with open('out/absent_check.tsv', 'w') as fo:
    fo.write('row_id\tfield\tresult\tsentences\n')
    for o in out: fo.write('\t'.join(o) + '\n')
import collections
print(collections.Counter((o[1], o[2]) for o in out))
seen = set()
for o in out:
    if o[2] == 'hit' and (o[1], o[3]) not in seen:
        seen.add((o[1], o[3])); print(o[0], o[1], '|', o[3][:420])
