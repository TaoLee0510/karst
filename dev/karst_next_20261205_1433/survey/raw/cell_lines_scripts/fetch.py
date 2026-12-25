import json,urllib.request,urllib.parse,time,xml.etree.ElementTree as ET
pm=json.load(open('pm.json'))
ids=[]
for k in pm:
    for i in pm[k]['ids']:
        if i not in ids: ids.append(i)
recs={}
for s in range(0,len(ids),150):
    chunk=ids[s:s+150]
    u='https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi'
    x=urllib.request.urlopen(u,urllib.parse.urlencode({'db':'pubmed','id':','.join(chunk),'retmode':'xml'}).encode(),timeout=120).read()
    root=ET.fromstring(x)
    for a in root.findall('.//PubmedArticle'):
        pmid=a.findtext('.//PMID')
        title=''.join(a.find('.//ArticleTitle').itertext()) if a.find('.//ArticleTitle') is not None else ''
        ab=' '.join(''.join(t.itertext()) for t in a.findall('.//Abstract/AbstractText'))
        yr=a.findtext('.//PubDate/Year') or a.findtext('.//PubDate/MedlineDate') or ''
        doi=''
        for e in a.findall('./PubmedData/ArticleIdList/ArticleId'):
            if e.get('IdType')=='doi': doi=e.text
        jr=a.findtext('.//Journal/ISOAbbreviation') or ''
        au=a.findall('.//AuthorList/Author')
        first=au[0].findtext('LastName') if au else ''
        recs[pmid]={'title':title,'abstract':ab,'year':yr,'doi':doi,'journal':jr,'first':first}
    time.sleep(0.4)
json.dump(recs,open('recs.json','w'))
print(len(ids),len(recs))
