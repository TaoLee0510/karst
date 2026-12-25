"""Data-availability look-up for rows whose access/accession B2 left 'not extracted'.
usage: da.py <doi|PMID> ...   prints, per paper, the sentences of methods/back matter that hold an accession or an access statement."""
import sys, json
from b3lib import *
from design import *
from epmc_lookup import lookup
ACC = re.compile(r'GSE\d{4,}|EGA[SDC]\d{6,}|phs\d{6}|HRA\d{6}|PRJ[NE][AB]\d+|SRP\d+|E-MTAB-\d+|zenodo|synapse|syn\d{6,}|dbGaP|figshare|Mendeley Data|CNP\d+|OMIX\d+|GSA|upon (reasonable )?request|on (reasonable )?request|data access committee|controlled access|publicly available|deposited', re.I)
for q in sys.argv[1:]:
    res = lookup(q)
    if not res: print(f'## {q}: not in Europe PMC'); continue
    r = res[0]; pmc = r.get('pmcid')
    print(f"## {q} | PMID {r.get('pmid')} | {pmc} | {r.get('journalInfo',{}).get('journal',{}).get('isoabbreviation')} {r.get('pubYear')} | {(r.get('title') or '')[:70]}")
    if not pmc: print('   no PMC copy'); continue
    t = pmc_xml(pmc)
    if len(t) < 2000: print('   PMC XML not served', len(t)); continue
    seen = set(); n = 0
    for top, cur, txt in design_text(t):
        for s in sentences(txt):
            if ACC.search(s) and s not in seen and len(s) > 25:
                seen.add(s); n += 1
                if n <= 5: print(f'   [{top[:25]} > {cur[:25]}] {s[:330]}')
    if not n: print('   no accession sentence in methods/back matter; xml chars', len(t))
