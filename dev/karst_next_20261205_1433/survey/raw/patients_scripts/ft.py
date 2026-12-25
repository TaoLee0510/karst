import sys,subprocess,re,html
for pmc in sys.argv[1:]:
    x=subprocess.run(['curl','-s','--max-time','60',f'https://www.ebi.ac.uk/europepmc/webservices/rest/{pmc}/fullTextXML'],capture_output=True).stdout.decode('utf8','ignore')
    x=re.sub(r'<(p|title|sec|caption|td|tr|table-wrap|label)[^>]*>',r'\n',x)
    t=html.unescape(re.sub(r'<[^>]+>','',x))
    t=re.sub(r'\n\s*\n+','\n',t)
    open(f'ft/{pmc}.txt','w').write(t); print(pmc,len(t))
