import re,sys
d=sys.argv[1]; sheet=sys.argv[2]
ss=[re.sub(r'<[^>]+>','',x) for x in re.findall(r'<si>(.*?)</si>',open(f'{d}/xl/sharedStrings.xml').read(),re.S)]
x=open(f'{d}/xl/worksheets/{sheet}.xml').read()
rows=[]
for r in re.findall(r'<row[^>]*>(.*?)</row>',x,re.S):
    cells=[]
    for c in re.finditer(r'<c r="([A-Z]+)\d+"([^>]*?)(?:/>|>(.*?)</c>)',r,re.S):
        col,attr,body=c.groups(); v=re.search(r'<v>(.*?)</v>',body or ''); v=v.group(1) if v else ''
        if 't="s"' in attr and v: v=ss[int(v)]
        cells.append((col,v))
    rows.append(cells)
for r in rows[:int(sys.argv[3])]: print(r)
print('nrows',len(rows))
