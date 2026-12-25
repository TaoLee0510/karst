import json,urllib.request,urllib.parse,re,sys
out=[]
for i in (1,2,3):
    q=open(f'query{i}.txt').read().strip()
    q=q.replace('[tiab]','').replace('[pt]','')
    q=re.sub(r'AND \("\d{4}/01/01"\[dp\] : "3000"\[dp\]\)','',q)
    q=q.replace('NOT review NOT comment','')
    q=f'({q}) AND SRC:PPR'
    open(f'epmc_query{i}.txt','w').write(q)
    cur='*'; n=0
    while True:
        url='https://www.ebi.ac.uk/europepmc/webservices/rest/search?'+urllib.parse.urlencode({'query':q,'format':'json','pageSize':1000,'cursorMark':cur,'resultType':'core'})
        import subprocess; d=json.loads(subprocess.run(['curl','-s',url],capture_output=True).stdout)
        if n==0: print(i,'hitCount',d.get('hitCount'))
        for r in d['resultList']['result']:
            n+=1
            out.append({'q':i,'rank':n,'id':r.get('id'),'doi':(r.get('doi') or '').lower(),'year':r.get('pubYear'),'title':r.get('title',''),'abstract':r.get('abstractText','') or '','server':r.get('bookOrReportDetails',{}).get('publisher','') if isinstance(r.get('bookOrReportDetails'),dict) else ''})
        nc=d.get('nextCursorMark')
        if not nc or nc==cur or len(d['resultList']['result'])==0: break
        cur=nc
json.dump(out,open('epmc.json','w')); print(len(out))
