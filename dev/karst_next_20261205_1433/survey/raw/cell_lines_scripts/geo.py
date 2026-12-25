import json,urllib.parse
from util import getj,get
G1='("single cell"[All Fields] OR "single-cell"[All Fields] OR "single nucleus"[All Fields]) AND ("copy number"[All Fields] OR CNV[All Fields] OR "whole genome"[All Fields] OR karyotype[All Fields]) AND (longitudinal[All Fields] OR passage[All Fields] OR "time course"[All Fields] OR "time point"[All Fields] OR serial[All Fields] OR treatment[All Fields]) AND "Homo sapiens"[Organism] AND "gse"[Entry Type]'
G2='("single cell RNA" OR scRNA-seq OR snRNA-seq OR multiome) AND ("copy number"[All Fields] OR CNV[All Fields] OR "whole genome"[All Fields] OR karyotype[All Fields]) AND (longitudinal[All Fields] OR passage[All Fields] OR "time course"[All Fields] OR "time point"[All Fields] OR serial[All Fields] OR treatment[All Fields]) AND "Homo sapiens"[Organism] AND "gse"[Entry Type]'
S='("single cell"[All Fields] OR "single-cell"[All Fields] OR "single nucleus"[All Fields]) AND "wgs"[Strategy] AND "Homo sapiens"[Organism] AND (passage[All Fields] OR longitudinal[All Fields] OR "time point"[All Fields] OR serial[All Fields] OR organoid[All Fields] OR xenograft[All Fields])'
out={}
for k,db,q in [('GEO-T1','gds',G1),('GEO-T2','gds',G2)]:
    r=getj('https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?'+urllib.parse.urlencode({'db':db,'term':q,'retmax':5000,'retmode':'json'}))
    ids=r['esearchresult']['idlist'];print(k,r['esearchresult']['count'],len(ids))
    recs=[]
    for s in range(0,len(ids),200):
        sm=getj('https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi',urllib.parse.urlencode({'db':db,'id':','.join(ids[s:s+200]),'retmode':'json'}))
        for i in ids[s:s+200]:
            x=sm['result'].get(i,{})
            if db=='gds': recs.append({'id':i,'acc':x.get('accession'),'title':x.get('title',''),'summary':x.get('summary','')[:1500],'n':x.get('n_samples'),'pdat':x.get('pdat'),'pubmed':x.get('pubmedids')})
            else: recs.append({'id':i,'exp':x.get('expxml','')[:1500],'runs':x.get('runs','')[:200]})
    out[k]={'query':q,'count':r['esearchresult']['count'],'recs':recs}
json.dump(out,open('geo.json','w'))
