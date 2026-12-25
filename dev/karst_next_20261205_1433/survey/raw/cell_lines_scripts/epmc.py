import json,urllib.request,urllib.parse,re,time
from util import getj
pm=json.load(open('pm.json'))
out={}
for k in pm:
    q=pm[k]['query'].replace('[tiab]','')
    q=q.replace(' NOT review[pt] NOT comment[pt]','')
    q='('+q+') AND SRC:PPR'
    res=[];cur='*'
    while True:
        u='https://www.ebi.ac.uk/europepmc/webservices/rest/search?'+urllib.parse.urlencode({'query':q,'format':'json','pageSize':1000,'cursorMark':cur,'resultType':'core'})
        d=getj(u)
        for x in d['resultList']['result']:
            res.append({'id':x.get('id'),'doi':x.get('doi',''),'title':x.get('title',''),'year':x.get('pubYear',''),'ab':x.get('abstractText','')[:2500],'first':x.get('authorString','')[:60],'pub':x.get('bookOrReportDetails',{}).get('publisher','')})
        nc=d.get('nextCursorMark')
        if not nc or nc==cur or len(d['resultList']['result'])==0: break
        cur=nc
    k2='EPMC-'+k[3:]
    out[k2]={'query':q,'count':d['hitCount'],'recs':res}
    print(k2,d['hitCount'],len(res))
json.dump(out,open('epmc.json','w'))
