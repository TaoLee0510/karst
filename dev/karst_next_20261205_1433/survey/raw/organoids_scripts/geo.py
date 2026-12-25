import json, sys, subprocess, urllib.parse, time
def fetch(u): return subprocess.run(['curl','-s','-m','120',u],capture_output=True,check=True).stdout
E='https://eutils.ncbi.nlm.nih.gov/entrez/eutils/'
G1='("single cell"[All Fields] OR "single-cell"[All Fields] OR "single nucleus"[All Fields]) AND ("copy number"[All Fields] OR CNV[All Fields] OR "whole genome"[All Fields] OR karyotype[All Fields]) AND (longitudinal[All Fields] OR passage[All Fields] OR "time course"[All Fields] OR "time point"[All Fields] OR serial[All Fields] OR treatment[All Fields]) AND "Homo sapiens"[Organism] AND "gse"[Entry Type]'
G2='("single cell RNA"[All Fields] OR scRNA-seq[All Fields] OR snRNA-seq[All Fields] OR multiome[All Fields]) AND ("copy number"[All Fields] OR CNV[All Fields] OR "whole genome"[All Fields] OR karyotype[All Fields]) AND (longitudinal[All Fields] OR passage[All Fields] OR "time course"[All Fields] OR "time point"[All Fields] OR serial[All Fields] OR treatment[All Fields]) AND "Homo sapiens"[Organism] AND "gse"[Entry Type]'
ORG=' AND (organoid[All Fields] OR organoids[All Fields] OR tumoroid[All Fields] OR tumoroids[All Fields] OR PDO[All Fields] OR PDOs[All Fields] OR "3D culture"[All Fields])'
Q={'GEO-1':G1,'GEO-2':G2,'GEO-1org':G1+ORG,'GEO-2org':G2+ORG}
res={}
for k,q in Q.items():
    j=json.loads(fetch(E+'esearch.fcgi?'+urllib.parse.urlencode({'db':'gds','term':q,'retmax':5000,'retmode':'json'})))
    ids=j['esearchresult']['idlist']; recs=[]
    for i in range(0,len(ids),300):
        s=json.loads(fetch(E+'esummary.fcgi?'+urllib.parse.urlencode({'db':'gds','id':','.join(ids[i:i+300]),'retmode':'json'})))
        for u in s['result'].get('uids',[]):
            r=s['result'][u]; recs.append(dict(acc=r.get('accession'),title=r.get('title'),summary=r.get('summary','')[:1200],gdstype=r.get('gdstype'),pubmed=r.get('pubmedids'),n=r.get('n_samples'),date=r.get('pdat')))
        time.sleep(0.4)
    res[k]=dict(query=q,count=j['esearchresult']['count'],records=recs); print(k,j['esearchresult']['count'],len(recs))
json.dump(res,open(sys.argv[1],'w'),indent=1)
