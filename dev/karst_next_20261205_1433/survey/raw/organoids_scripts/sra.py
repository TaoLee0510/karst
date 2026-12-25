import json, sys, subprocess, urllib.parse, time, re
def fetch(u):
    for k in range(5):
        o=subprocess.run(['curl','-s','-m','180',u],capture_output=True).stdout
        if o[:1] in (b'{',b'['): return o
        time.sleep(3)
    raise SystemExit('fetch failed')
E='https://eutils.ncbi.nlm.nih.gov/entrez/eutils/'
q0='("single cell"[All Fields] OR "single-cell"[All Fields] OR "single nucleus"[All Fields]) AND "wgs"[Strategy] AND "Homo sapiens"[Organism] AND (passage[All Fields] OR longitudinal[All Fields] OR "time point"[All Fields] OR serial[All Fields] OR organoid[All Fields] OR xenograft[All Fields])'
q=q0+' AND (organoid[All Fields] OR organoids[All Fields] OR tumoroid[All Fields] OR tumoroids[All Fields] OR PDO[All Fields])'
j=json.loads(fetch(E+'esearch.fcgi?'+urllib.parse.urlencode({'db':'sra','term':q,'retmax':10000,'retmode':'json'})))
ids=j['esearchresult']['idlist']; print('count',j['esearchresult']['count'],len(ids))
studies={}
for i in range(0,len(ids),200):
    s=json.loads(fetch(E+'esummary.fcgi?'+urllib.parse.urlencode({'db':'sra','id':','.join(ids[i:i+200]),'retmode':'json'})))
    for u in s['result'].get('uids',[]):
        x=s['result'][u]['expxml']
        st=re.search(r'<Study acc="([^"]+)" name="([^"]*)"',x)
        bp=re.search(r'<Bioproject>([^<]+)</Bioproject>',x)
        key=st.group(1) if st else 'NA'
        d=studies.setdefault(key,dict(study=key,name=st.group(2) if st else '',bioproject=bp.group(1) if bp else '',n=0,title=''))
        d['n']+=1
        t=re.search(r'<Title>([^<]*)</Title>',x)
        if t and not d['title']: d['title']=t.group(1)
    time.sleep(0.4)
json.dump(dict(query=q,count=j['esearchresult']['count'],studies=list(studies.values())),open(sys.argv[1],'w'),indent=1)
for d in studies.values(): print(d['study'],d['bioproject'],d['n'],'|',d['name'][:110],'|',d['title'][:60])
