import json, sys, time, urllib.parse, urllib.request, xml.etree.ElementTree as ET
OUT = sys.argv[1]
T1 = '("single-cell"[tiab] OR "single cell"[tiab] OR "single-nucleus"[tiab] OR "single nucleus"[tiab] OR scDNA*[tiab] OR scWGS[tiab] OR "direct library preparation"[tiab] OR DLP[tiab] OR "acoustic cell tagmentation"[tiab] OR scKaryo*[tiab] OR "Strand-seq"[tiab] OR "SCI-seq"[tiab] OR "s3-WGS"[tiab]) AND ("copy number"[tiab] OR "copy-number"[tiab] OR CNV*[tiab] OR CNA*[tiab] OR aneuploid*[tiab] OR karyotyp*[tiab] OR "whole-genome sequencing"[tiab] OR "whole genome sequencing"[tiab])'
T2 = '("single-cell RNA"[tiab] OR "single cell RNA"[tiab] OR scRNA*[tiab] OR snRNA*[tiab] OR multiome[tiab] OR scATAC*[tiab]) AND ("copy number"[tiab] OR "copy-number"[tiab] OR inferCNV[tiab] OR CopyKAT[tiab] OR Numbat[tiab] OR SCEVAN[tiab] OR aneuploid*[tiab] OR subclon*[tiab])'
T3 = '("M-FISH"[tiab] OR "multicolor FISH"[tiab] OR "multicolour FISH"[tiab] OR "multiplex FISH"[tiab] OR "multiplex interphase FISH"[tiab] OR "spectral karyotyp*"[tiab] OR "G-banding"[tiab]) AND (karyotyp*[tiab] OR aneuploid*[tiab] OR "chromosomal instability"[tiab])'
TIME = '(longitudinal[tiab] OR serial[tiab] OR "time series"[tiab] OR "time-series"[tiab] OR "time course"[tiab] OR "time point*"[tiab] OR timepoint*[tiab] OR passag*[tiab] OR "long-term culture"[tiab] OR "experimental evolution"[tiab] OR "in vitro evolution"[tiab] OR "clonal outgrowth"[tiab] OR "pre-treatment"[tiab] OR "post-treatment"[tiab] OR "before and after"[tiab] OR neoadjuvant[tiab] OR relapse*[tiab] OR recurren*[tiab] OR "drug holiday"[tiab] OR resistan*[tiab])'
S = '(organoid*[tiab] OR tumoroid*[tiab] OR PDO[tiab] OR PDOs[tiab] OR "3D culture"[tiab])'
F = '(cancer OR tumor OR tumour OR neoplas* OR carcinoma OR leukemi* OR lymphoma OR myeloma OR "chromosomal instability") NOT review[pt] NOT comment[pt]'
Q = {'PM-T1': (f'({T1}) AND {TIME} AND {S} AND {F}', '2010/01/01'),
     'PM-T2': (f'({T2}) AND {TIME} AND {S} AND {F}', '2010/01/01'),
     'PM-T3': (f'({T3}) AND {TIME} AND {S} AND {F}', '1996/01/01')}
E = 'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/'
def get(url, data=None):
    for i in range(4):
        try:
            return urllib.request.urlopen(urllib.request.Request(url, data=data), timeout=60).read()
        except Exception as e:
            time.sleep(2)
    raise
res = {}
for k,(q,mind) in Q.items():
    p = urllib.parse.urlencode({'db':'pubmed','term':q,'retmax':2000,'retmode':'json','sort':'relevance','datetype':'pdat','mindate':mind,'maxdate':'2026/12/05'})
    j = json.loads(get(E+'esearch.fcgi', p.encode()))
    ids = j['esearchresult']['idlist']
    recs = []
    for i in range(0, len(ids), 200):
        x = get(E+'efetch.fcgi', urllib.parse.urlencode({'db':'pubmed','id':','.join(ids[i:i+200]),'retmode':'xml'}).encode())
        root = ET.fromstring(x)
        by = {}
        for a in root.findall('.//PubmedArticle'):
            pmid = a.findtext('.//PMID')
            t = ''.join(a.find('.//ArticleTitle').itertext()) if a.find('.//ArticleTitle') is not None else ''
            ab = ' '.join(''.join(e.itertext()) for e in a.findall('.//AbstractText'))
            doi = ''
            for aid in a.findall('./PubmedData/ArticleIdList/ArticleId'):
                if aid.get('IdType')=='doi': doi = aid.text
            yr = a.findtext('.//PubDate/Year') or a.findtext('.//PubDate/MedlineDate') or ''
            by[pmid] = dict(pmid=pmid, title=t, abstract=ab, doi=doi, year=yr)
        recs += [by.get(i_, {'pmid':i_}) for i_ in ids[i:i+200]]
        time.sleep(0.4)
    res[k] = dict(query=q, mindate=mind, count=j['esearchresult']['count'], records=recs)
    print(k, j['esearchresult']['count'])
json.dump(res, open(OUT,'w'), indent=1)
