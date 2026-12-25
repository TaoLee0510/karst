import json,urllib.parse,subprocess,csv,io,collections
from util import getj,get
q='("single cell"[All Fields] OR "single-cell"[All Fields] OR "single nucleus"[All Fields]) AND "wgs"[Strategy] AND "Homo sapiens"[Organism] AND (passage[All Fields] OR longitudinal[All Fields] OR "time point"[All Fields] OR serial[All Fields] OR organoid[All Fields] OR xenograft[All Fields])'
r=getj('https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?'+urllib.parse.urlencode({'db':'sra','term':q,'retmax':0,'retmode':'json','usehistory':'y'}))
we=r['esearchresult']['webenv'];qk=r['esearchresult']['querykey'];n=int(r['esearchresult']['count'])
agg=collections.Counter();info={}
for s in range(0,n,10000):
    t=get('https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?'+urllib.parse.urlencode({'db':'sra','query_key':qk,'WebEnv':we,'rettype':'runinfo','retmode':'text','retstart':s,'retmax':10000}))
    for row in csv.DictReader(io.StringIO(t)):
        if row.get('Run')=='Run' or not row.get('BioProject'): continue
        bp=row['BioProject'];agg[bp]+=1
        info.setdefault(bp,{'study':row.get('SRAStudy'),'center':row.get('CenterName'),'sample_eg':row.get('SampleName'),'lib':row.get('LibraryName')})
    print(s,len(agg),flush=True)
json.dump({'query':q,'count':n,'bioprojects':{k:dict(info[k],runs=v) for k,v in agg.items()}},open('sra.json','w'))
