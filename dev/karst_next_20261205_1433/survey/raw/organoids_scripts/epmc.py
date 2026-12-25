import json, sys, time, urllib.parse, urllib.request, re, subprocess
def fetch(u): return subprocess.run(['curl','-s','-m','120',u],capture_output=True,check=True).stdout
sys.path.insert(0, '')
OUT = sys.argv[1]
src = open(sys.argv[2]).read()
ns = {}
exec(src.split("Q = {")[0], ns)  # get blocks T1,T2,T3,TIME,S,F
def strip(q): return q.replace('[tiab]','')
F2 = '(cancer OR tumor OR tumour OR neoplas* OR carcinoma OR leukemi* OR lymphoma OR myeloma OR "chromosomal instability")'
Q = {}
for k,mind in [('T1','2010-01-01'),('T2','2010-01-01'),('T3','1996-01-01')]:
    q = f"(({strip(ns[k])}) AND {strip(ns['TIME'])} AND {strip(ns['S'])} AND {F2}) AND SRC:PPR AND FIRST_PDATE:[{mind} TO 2026-12-05]"
    Q['EP-'+k] = q
res = {}
for k,q in Q.items():
    recs = []; cursor='*'
    while True:
        u = 'https://www.ebi.ac.uk/europepmc/webservices/rest/search?' + urllib.parse.urlencode({'query':q,'format':'json','pageSize':1000,'resultType':'core','cursorMark':cursor})
        j = json.loads(fetch(u))
        for r in j.get('resultList',{}).get('result',[]):
            recs.append(dict(id=r.get('id'), doi=r.get('doi',''), title=r.get('title',''), abstract=r.get('abstractText','')[:1500], year=r.get('pubYear',''), publisher=r.get('bookOrReportDetails',{}).get('publisher','') if isinstance(r.get('bookOrReportDetails'),dict) else '', source=r.get('source')))
        nc = j.get('nextCursorMark')
        if not nc or nc == cursor or len(recs) >= int(j.get('hitCount',0)): break
        cursor = nc
    res[k] = dict(query=q, count=j.get('hitCount'), records=recs)
    print(k, j.get('hitCount'), len(recs))
json.dump(res, open(OUT,'w'), indent=1)
