import json,subprocess,sys
kind=sys.argv[1]; out={}
for pmid in sys.argv[2:]:
    recs=[];page=1
    while True:
        u=f'https://www.ebi.ac.uk/europepmc/webservices/rest/MED/{pmid}/{kind}?page={page}&pageSize=1000&format=json'
        try: d=json.loads(subprocess.run(['curl','-s','--max-time','60',u],capture_output=True).stdout or b'{}')
        except Exception: d={}
        key='referenceList' if kind=='references' else 'citationList'
        sub='reference' if kind=='references' else 'citation'
        cl=d.get(key,{}).get(sub,[]); recs+=cl
        if len(cl)<1000: break
        page+=1
    out[pmid]=recs; print(kind,pmid,len(recs),flush=True)
json.dump(out,open(f'{kind}_round2.json','w'))
