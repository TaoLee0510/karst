#!/bin/bash
# usage: ft.sh name doi
name=$1; doi=$2
j=$(curl -s -m 60 "https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=DOI:%22$doi%22&format=json&resultType=lite")
pmcid=$(echo "$j" | python3 -I -c "import json,sys;r=json.load(sys.stdin)['resultList']['result'];print(r[0].get('pmcid','') if r else '')")
pmid=$(echo "$j" | python3 -I -c "import json,sys;r=json.load(sys.stdin)['resultList']['result'];print(r[0].get('pmid','') if r else '')")
echo "$name doi=$doi pmid=$pmid pmcid=$pmcid"
if [ -n "$pmcid" ]; then curl -s -m 120 "https://www.ebi.ac.uk/europepmc/webservices/rest/$pmcid/fullTextXML" > ft/$name.xml; python3 -I -c "
import re,sys;s=open('ft/$name.xml').read();t=re.sub(r'<[^>]+>',' ',s);t=re.sub(r'\s+',' ',t);open('ft/$name.txt','w').write(t);print('chars',len(t))"; fi
