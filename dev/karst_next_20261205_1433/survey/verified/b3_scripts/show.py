import sys
from b3lib import *
s=sys.argv[1]; ids=set(sys.argv[2:])
prev={}
for x in rows(s):
    if ids and x['row_id'] not in ids: continue
    print('#'*4, x['row_id'], '|', x['data_set_name'], '| unit:', x['unit_id'], '| doi:', x['doi_primary'], '| other:', x['doi_other'], '| tier', x['tier'], '| via', x['found_via'][:60])
    print('  papers:', x['papers'][:200]); print('  notes:', x['notes'])
    for f in FIELDS:
        t=(x[f],x[f+'_quote'],x[f+'_link'])
        if prev.get(f)==t: print(f'[{f}] = same as previous row'); continue
        prev[f]=t
        l=re.sub(r'https://(pmc\.ncbi\.nlm\.nih\.gov|www\.ncbi\.nlm\.nih\.gov/pmc)/articles/','PMC:',x[f+'_link']).replace('https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=','GEO:').replace('https://pubmed.ncbi.nlm.nih.gov/','PMID:')
        print(f'[{f}] {x[f]}\n   Q: {x[f+"_quote"]}\n   L: {l}')
