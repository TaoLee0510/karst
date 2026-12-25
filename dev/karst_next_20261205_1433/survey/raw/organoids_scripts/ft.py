import json,subprocess,urllib.parse,re,sys
def fetch(u): return subprocess.run(['curl','-s','-m','120',u],capture_output=True).stdout
for arg in sys.argv[1:]:
    name,doi=arg.split('=',1)
    j=json.loads(fetch('https://www.ebi.ac.uk/europepmc/webservices/rest/search?'+urllib.parse.urlencode({'query':f'DOI:"{doi}"','format':'json','resultType':'lite'})))
    r=j['resultList']['result']
    r=r[0] if r else {}
    print(name,doi,'pmid',r.get('pmid'),'pmcid',r.get('pmcid'),'oa',r.get('isOpenAccess'),'cited',r.get('citedByCount'))
    if r.get('pmcid'):
        x=fetch(f"https://www.ebi.ac.uk/europepmc/webservices/rest/{r['pmcid']}/fullTextXML").decode('utf8','replace')
        open(f'ft/{name}.xml','w').write(x)
        t=re.sub(r'\s+',' ',re.sub(r'<[^>]+>',' ',x)); open(f'ft/{name}.txt','w').write(t); print('  chars',len(t))
