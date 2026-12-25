import json,subprocess,sys,re
out={}
for pmid in sys.argv[1:]:
    recs=[];page=1
    while True:
        u=f'https://www.ebi.ac.uk/europepmc/webservices/rest/MED/{pmid}/citations?page={page}&pageSize=1000&format=json'
        d=json.loads(subprocess.run(['curl','-s','--max-time','60',u],capture_output=True).stdout or b'{}')
        cl=d.get('citationList',{}).get('citation',[])
        recs+=cl
        if len(cl)<1000: break
        page+=1
    out[pmid]=recs; print(pmid,d.get('hitCount'),len(recs),flush=True)
json.dump(out,open('cit_'+'_'.join(sys.argv[1:3])+'.json','w'))
