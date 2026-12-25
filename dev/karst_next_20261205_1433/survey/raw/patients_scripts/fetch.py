import json,urllib.request,urllib.parse,xml.etree.ElementTree as ET,time,sys,csv
out=[]
for i in (1,2,3):
    ids=json.load(open(f'es{i}.json'))['esearchresult']['idlist']
    for k in range(0,len(ids),150):
        chunk=ids[k:k+150]
        data=urllib.parse.urlencode({'db':'pubmed','id':','.join(chunk),'retmode':'xml'}).encode()
        x=urllib.request.urlopen('https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi',data).read()
        root=ET.fromstring(x)
        recs={}
        for a in root.findall('.//PubmedArticle'):
            pmid=a.findtext('.//MedlineCitation/PMID')
            t=''.join(a.find('.//ArticleTitle').itertext()) if a.find('.//ArticleTitle') is not None else ''
            ab=' '.join(''.join(e.itertext()) for e in a.findall('.//Abstract/AbstractText'))
            doi=''
            for e in a.findall('./PubmedData/ArticleIdList/ArticleId'):
                if e.get('IdType')=='doi': doi=e.text
            yr=a.findtext('.//PubDate/Year') or a.findtext('.//PubDate/MedlineDate') or ''
            pt=';'.join(e.text for e in a.findall('.//PublicationType'))
            recs[pmid]=(t,ab,doi,yr,pt)
        for r,p in enumerate(chunk):
            t,ab,doi,yr,pt=recs.get(p,('','','','',''))
            out.append({'q':i,'rank':k+r+1,'pmid':p,'doi':(doi or '').lower(),'year':yr,'title':t,'abstract':ab,'pt':pt})
        time.sleep(0.4)
json.dump(out,open('recs.json','w'))
print(len(out))
