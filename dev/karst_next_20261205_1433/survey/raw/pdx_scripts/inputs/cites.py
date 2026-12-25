import json,sys,urllib.parse
from ncbi import get
def pages(kind,src,id_):
    out=[];page=1
    while True:
        u=f'https://www.ebi.ac.uk/europepmc/webservices/rest/{src}/{id_}/{kind}?format=json&pageSize=1000&page={page}'
        d=json.loads(get(u))
        key='citationList' if kind=='citations' else 'referenceList'
        sub='citation' if kind=='citations' else 'reference'
        lst=(d.get(key) or {}).get(sub,[])
        out+=lst
        if len(lst)<1000: break
        page+=1
    return out
res={}
for spec in sys.argv[1:]:
    name,src,id_=spec.split(':')
    c=pages('citations',src,id_); r=pages('references',src,id_)
    res[name]=dict(src=src,id=id_,citations=[dict(id=x.get('id'),src=x.get('source'),title=x.get('title'),year=x.get('pubYear'),doi=x.get('doi')) for x in c],
                   references=[dict(id=x.get('id'),src=x.get('source'),title=x.get('title'),year=x.get('pubYear'),doi=x.get('doi')) for x in r])
    print(name,len(c),len(r))
old={}
try: old=json.load(open('cites.json'))
except: pass
old.update(res); json.dump(old,open('cites.json','w'))
