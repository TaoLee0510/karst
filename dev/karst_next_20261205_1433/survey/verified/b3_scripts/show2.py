import sys
from b3lib import *
s=sys.argv[1]; w=int(sys.argv[2]); ids=set(sys.argv[3:])
for x in rows(s):
    if ids and x['row_id'] not in ids: continue
    print('#'*4, x['row_id'], '|', x['data_set_name'], '| unit:', x['unit_id'][:80], '| doi:', x['doi_primary'], '| other:', x['doi_other'], '| tier', x['tier'], '| via', x['found_via'][:50])
    print('  papers:', x['papers'][:120]); print('  notes:', x['notes'][:w])
    empties=[]
    for f in FIELDS:
        if f=='seen_by_karst': print(f'[seen] {x[f]} :: {x[f+"_quote"][:90]}'); continue
        if not x[f+'_quote'].strip(): empties.append(f'{f}={x[f][:60]}'); continue
        l=re.sub(r'https://(pmc\.ncbi\.nlm\.nih\.gov|www\.ncbi\.nlm\.nih\.gov/pmc)/articles/','PMC:',x[f+'_link']).replace('https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=','GEO:').replace('https://pubmed.ncbi.nlm.nih.gov/','PMID:')
        print(f'[{f}] {x[f][:w]}\n   Q: {x[f+"_quote"][:w]}\n   L: {l[:160]}')
    print('  NOQUOTE:', ' ; '.join(empties))
