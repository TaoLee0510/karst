#!/usr/bin/env python3
# Number check of version 2 (UA_2A.8c): reuses the readers of the version 1 check; adds section 4,
# appendix B11 and the new note rows. Read only.
import csv, re, hashlib
src=open('R/kn_ua_s2a_report_check.py').read().split("check_report('report/REP_UA_stage2A1_Ver1.md')")[0]
exec(src)
X='results_local/ua/ua_s2a_20261225/x1_start_jump/'
bd=rd(X+'x1_by_day.tsv'); xd=rd(X+'x1_diff.tsv'); js=rd(X+'x1_jump_share.tsv')
REP='report/REP_UA_stage2A1_Ver2.md'; NOTE='report/NOTE_UA_G2A1_Ver2.md'
COL={'Default KARST':'K0','Day-0 distance alone':'jump_alone',"KARST at the model's level":'K0m','The same, own start':'K0m_own_start',
 'First form':'F1a_m','Second form':'F1b_m','Third form':'F1c_m','Neutral':'N','True landscape':'T'}
DN={'Day-0 distance alone':'jump',"KARST at the model's level, own start":'own','Default KARST':'K0','Neutral':'N','First form':'F1a-m','Second form':'F1b-m','Third form':'F1c-m'}
def xdiff(s,a,b): return v3(one(xd,set=s,a=a,b=b),'estimate','ci_low','ci_high')
def share(s,d):
    x=one(js,set=s,horizon=d); return [100*float(x[k]) for k in ('median_share','share_q25','share_q75')], x
def new4(h,rows,key):
    if h[:2]==['Set','Forecast day'] and h[2].startswith('Day-0'):
        for ln,r in rows:
            s=SET[r[0]]
            if r[1] in ('11','26','70'):
                chk(key,ln,2,r[2],share(s,r[1])[0]); y=one(bd,set=s,horizon=r[1])
                for c in range(3,len(h)): chk(key,ln,c,r[c],[float(y[COL[h[c]]])])
            else:
                base='default' in r[1]
                for c in range(3,len(h)):
                    n=h[c]; cell=r[c]
                    if not cell: continue
                    if (base and n=='Default KARST') or (not base and n=='The same, own start'): chk(key,ln,c,cell,[0]); continue
                    if base:
                        if n=='Day-0 distance alone': ex=xdiff(s,'jump','K0')
                        elif n=="KARST at the model's level": ex=xdiff(s,'pred0_K0m','K0')
                        elif n=='The same, own start': ex=xdiff(s,'own','K0')
                        else: ex=fig(s,'abm5',ARM[n],'K0')   # score table S
                    else: ex=xdiff(s,ARM[n],'own')
                    chk(key,ln,c,cell,ex)
        return True
    if h[:3]==['Set','Forecast day','Data sets']:
        for ln,r in rows:
            s=SET[r[0]]; sh,x=share(s,r[1]); y=one(bd,set=s,horizon=r[1])
            chk(key,ln,2,r[2],[float(x['n_units']),float(x['n_with_jump'])]); chk(key,ln,3,r[3],sh)
            for c in range(4,len(h)): chk(key,ln,c,r[c],[float(y[COL[h[c]]])])
        print(key,'B11 day rows',len(rows),'of',len(bd)); return True
    if h[:3]==['Set','Signal of','Minus']:
        seen=set()
        for ln,r in rows:
            s=SET[r[0]]; a=DN[r[1]]; b=DN[r[2]]
            if a=="K0m": pass
            if r[1]=="KARST at the model's level": a='pred0_K0m'
            x=one(xd,set=s,a=a,b=b); seen.add((s,a,b))
            chk(key,ln,3,r[3],[float(x['n_units'])]); chk(key,ln,4,r[4],[float(x['n_base'])]); chk(key,ln,5,r[5],xdiff(s,a,b))
        print(key,'B11 diff rows',len(rows),'of',len(xd),'not printed',{(x['set'],x['a'],x['b']) for x in xd}-seen); return True
    return False
DN["KARST at the model's level"]='K0m'
_t=tables
def tables_split(path):
    out=[]
    for t in _t(path):
        start,sec,eng,h,rows=t
        if not new4(h,rows,'L%d'%start): out.append(t)
    return out
tables=tables_split
check_report(REP)
# note
ladder={"KARST at the model's level minus default KARST":('K0m','K0'),'minus neutral (all equally fit, true level)':('K0m','N'),'minus the true landscape':('K0m','T'),
 "First form minus KARST at the model's level":('F1a-m','K0m'),'Second form, the same':('F1b-m','K0m'),'Third form, the same':('F1c-m','K0m'),
 'First form minus neutral':('F1a-m','N'),'Second form minus neutral':('F1b-m','N'),'Third form minus neutral':('F1c-m','N')}
for start,sec,eng,h,rows in _t(NOTE):
    if h[1]!='Own landscapes': continue
    key='N%d'%start
    for ln,r in rows:
        name=norm(r[0])
        for col,s in [(1,'pilot_own_pool3'),(2,'pilot_cpl_old15')]:
            if not name.startswith('Selection'):
                a,ref=ladder[name]; chk(key,ln,col,r[col],D(s,'abm5',a,ref))
                if ref!='T': wchk(key,ln,col,wordof(r[col]),W(diff(s,'abm5',a,ref)['word']))
            else:
                a='F1b-m' if 'second' in name else 'F1c-m' if 'third' in name else 'F1a-m'
                chk(key,ln,col,r[col],fig(s,'abm5',a,'K0'))
                wchk(key,ln,col,norm(r[col]).split()[-1],guard(a,s,'F-c Fig. 2d against the reference')['state'])
# every table row of version 1 must stand in version 2
for a,b in [('report/REP_UA_stage2A1_Ver1.md',REP),('report/NOTE_UA_G2A1_Ver1.md',NOTE)]:
    nb=set(open(b).read().split('\n'))
    for i,l in enumerate(open(a).read().split('\n'),1):
        if l.startswith('|') and l not in nb: print('ROW CHANGED',a.split('/')[1][:4],i,l[:90])
# numbers of version 1 lines must all still be there
tot=[sum(v[i] for k,v in cnt.items() if (' words' in k)==w) for w in (False,True) for i in (0,1)]
print('TOTAL',tot)
for k,v in cnt.items(): print(k,v)
print('BAD',len(bad))
for b in bad: print(b)
x=[r for r in kh if r['reading'].startswith('day') and r['nodes']=='added' and r['set'].startswith('pilot_bg') and r['arm'] in('F1b-m','F1c-m')]
print('controls added ratio by day',min(float(r['ratio']) for r in x),max(float(r['ratio']) for r in x))
for f in ['results_local/ua/ua_s2a_20261225/x1_start_jump/x1_by_day.tsv']: pass
