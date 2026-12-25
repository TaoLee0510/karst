import json,subprocess,sys,re,collections
acc=sys.argv[1]
allr=[];off=0
while True:
    p=subprocess.run(['curl','-s','--max-time','120',f'https://metadata.ega-archive.org/studies/{acc}/samples?limit=1000&offset={off}'],capture_output=True)
    d=json.loads(p.stdout or b'[]')
    if isinstance(d,dict): print(d); break
    allr+=d
    if len(d)<1000: break
    off+=1000
json.dump(allr,open(f'ega_samples_{acc}.json','w'))
print(acc,'samples',len(allr))
g=collections.defaultdict(list)
for s in allr:
    g[(s.get('subject_id'), 'DLP' if re.search(r'DLP|single cell (whole )?genome|scWGS',s['title'] or '',re.I) else ('10x' if '10x' in (s['title'] or '') else 'other'))].append(s['description'] or s['title'])
for k in sorted(g, key=str):
    descs=sorted(set(g[k]))
    print(k,len(g[k]),'|',' ; '.join(descs)[:700])
