import json,subprocess,urllib.parse,time,re
def fetch(u):
    for k in range(4):
        o=subprocess.run(['curl','-s','-m','120',u],capture_output=True).stdout
        try: return json.loads(o)
        except Exception: time.sleep(2)
    return {}
c=json.load(open('data/cite.json'))
uniq={}
for k,lst in c.items():
    for r in lst:
        key=(r['source'],r['id'])
        if r['id'] is None: key=('NOID',r.get('title'))
        uniq.setdefault(key,dict(r,found=[]))['found'].append(k)
print('unique',len(uniq))
ids=[k for k in uniq if k[0] in ('MED','PPR','PMC')]
abst={}
for i in range(0,len(ids),40):
    chunk=ids[i:i+40]
    q=' OR '.join(f'(EXT_ID:{x} AND SRC:{s})' for s,x in chunk)
    j=fetch('https://www.ebi.ac.uk/europepmc/webservices/rest/search?'+urllib.parse.urlencode({'query':q,'format':'json','resultType':'core','pageSize':100}))
    for r in (j.get('resultList') or {}).get('result',[]):
        abst[(r.get('source'),r.get('id'))]=dict(abstract=r.get('abstractText',''),doi=r.get('doi',''),pmid=r.get('pmid',''))
for k,v in uniq.items():
    a=abst.get(k,{}); v['abstract']=a.get('abstract',''); v['doi']=v.get('doi') or a.get('doi','')
json.dump([dict(v,key=list(k)) for k,v in uniq.items()],open('data/cite_uniq.json','w'),indent=1)
print('with abstract',sum(1 for v in uniq.values() if v['abstract']))
