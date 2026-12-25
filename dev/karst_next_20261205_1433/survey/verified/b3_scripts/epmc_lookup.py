"""Europe PMC lookup: for DOIs / PMIDs / PPR ids print source, id, pmcid, open access, full-text availability."""
import sys, json
from b3lib import *
def lookup(q):
    if q.startswith('10.'): query = f'DOI:"{q}"'
    elif q.startswith('PPR'): query = f'EXT_ID:{q} AND SRC:PPR'
    elif q.startswith('PMC'): query = f'PMCID:{q}'
    else: query = f'EXT_ID:{q} AND SRC:MED'
    t = epmc_core(query)
    try: res = json.loads(t)['resultList']['result']
    except Exception: return []
    return res
if __name__ == '__main__':
    for q in sys.argv[1:]:
        res = lookup(q)
        if not res: print(q, '| NOT IN EUROPE PMC'); continue
        for r in res[:2]:
            ft = [u.get('availability', '') + ':' + u.get('documentStyle', '') + ':' + u.get('site', '') for u in r.get('fullTextUrlList', {}).get('fullTextUrl', [])]
            print(q, '|', r.get('source'), r.get('id'), '| pmcid', r.get('pmcid'), '| OA', r.get('isOpenAccess'), '| inEPMC', r.get('inEPMC'), '| inPMC', r.get('inPMC'), '|', r.get('journalInfo', {}).get('journal', {}).get('isoabbreviation') or r.get('bookOrReportDetails', {}).get('publisher'), r.get('pubYear'), '|', (r.get('title') or '')[:80], '| doi', r.get('doi'), '|', ';'.join(sorted(set(ft)))[:160])
