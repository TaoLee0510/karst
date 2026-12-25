import re,sys
t=open(sys.argv[1]).read()
for pat in sys.argv[2:]:
    for m in re.finditer(pat,t,flags=re.I):
        a=max(0,m.start()-250);b=min(len(t),m.end()+250)
        print('['+pat+'@'+str(m.start())+']',t[a:b].replace('\n',' '));print()
