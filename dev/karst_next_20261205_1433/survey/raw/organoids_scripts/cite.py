import json,subprocess,urllib.parse,sys,time
def fetch(u):
    for k in range(4):
        o=subprocess.run(['curl','-s','-m','120',u],capture_output=True).stdout
        try: return json.loads(o)
        except Exception: time.sleep(2)
    return {}
out=json.load(open(sys.argv[1])) if len(sys.argv)>2 and sys.argv[2]=='append' else {}
seeds=json.loads(sys.argv[3]) if len(sys.argv)>3 else {}
for name,(src,pid) in seeds.items():
    for kind in ('citations','references'):
        recs=[];page=1
        while True:
            j=fetch(f'https://www.ebi.ac.uk/europepmc/webservices/rest/{src}/{pid}/{kind}?format=json&pageSize=1000&page={page}')
            lst=(j.get('citationList') or {}).get('citation') or (j.get('referenceList') or {}).get('reference') or []
            recs+=lst
            if len(lst)<1000: break
            page+=1
        out[f'{name}:{kind}']=[dict(id=r.get('id'),source=r.get('source'),title=r.get('title'),year=r.get('pubYear'),doi=r.get('doi'),journal=r.get('journalAbbreviation')) for r in recs]
        print(name,kind,len(recs))
json.dump(out,open(sys.argv[1],'w'),indent=1)
