import json,subprocess
skip=0; seen=set(); 
while True:
    r=subprocess.run(['curl','-s','--max-time','120',f'https://metadata.ega-archive.org/studies?limit=1000&offset={skip}'],capture_output=True).stdout
    try: d=json.loads(r)
    except Exception: print('err',skip,flush=True); break
    if not d: break
    new=[x for x in d if x['accession_id'] not in seen]
    for x in d: seen.add(x['accession_id'])
    open(f'ega/p{skip}.json','w').write(json.dumps(new))
    print(skip,len(d),len(new),d[0]['accession_id'],d[-1]['accession_id'],flush=True)
    if len(new)==0 or len(d)<1000: break
    skip+=len(d)
print('done',len(seen),flush=True)
