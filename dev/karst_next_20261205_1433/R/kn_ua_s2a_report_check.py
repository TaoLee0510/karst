#!/usr/bin/env python3
# Number check (UA_2A.8c): reads every Markdown table of the stage 2A-1 report and note
# and compares each number and word with the score (S) and check-sheet (Z) tables. Read only.
import csv, re, sys, hashlib, os
S='results_local/ua/ua_s2a_20261225/score/'; Z='results_local/ua/ua_s2a_20261225/zsheet/'
def rd(f): return list(csv.DictReader(open(f),delimiter='\t'))
T={n:rd(S+n+'.tsv') for n in ['ua_beside_bins','ua_beside_design','ua_counts','ua_diff','ua_fig2d','ua_fig2d_by_day','ua_levels','ua_lost','ua_ls','ua_per_major','ua_start_share','ua_w1','ua_guardrails','ua_v3','ua_failures','ua_v2_ls_w1']}
kh=rd(S+'kh/ua_kh.tsv'); zs=rd(Z+'ua_z_shares.tsv'); zsd=rd(Z+'ua_z_sd.tsv')
def one(rows,**k):
    r=[x for x in rows if all(x[a]==b for a,b in k.items())]
    if not r: raise KeyError(str(k))
    return r[0]
SET={'Own landscapes':'pilot_own_pool3','Coupled landscapes':'pilot_cpl_old15','Controls A':'pilot_bg-G','Controls B':'pilot_bg-MG'}
ARM={'Default KARST':'K0',"KARST at the model's level":'K0m','First form':'F1a-m','Second form':'F1b-m','Third form':'F1c-m',
 "First form at default KARST's level":'F1a-g0',"Second form at default KARST's level":'F1b-g0',"Third form at default KARST's level":'F1c-g0',
 'Neutral':'N',"Neutral at default KARST's level":'N-g0',"Neutral at the model's level":'N-gm',"Neutral at model's level":'N-gm','True landscape':'T'}
KIND={'Frequent karyotypes':'majors','Other karyotypes with cells, inside the fit':'domain_with_cells','Karyotypes without cells, inside the fit':'domain_without_cells','Karyotypes with cells that the fit left out':'dropped','Karyotypes without cells, outside the fit':'outside_without_cells','All':'all'}
NUM=re.compile(r'[-+]?\d+(?:\.\d+)?')
def norm(s): return s.replace('−','-').replace('**','').strip()
def words(r): return r
bad=[]; cnt={}
def fail(ln,col,txt,exp): bad.append((ln,col,txt,exp))
def chk(tab,ln,col,cell,exp,words=None):
    """exp: list of floats (or None) in print order"""
    c=norm(cell); found=NUM.findall(c)
    cnt.setdefault(tab,[0,0])
    if len(found)!=len(exp):
        cnt[tab][1]+=1; fail(ln,col,cell,'count %s'%exp); return
    for f,e in zip(found,exp):
        cnt[tab][0]+=1
        d=len(f.split('.')[1]) if '.' in f else 0
        if e is None or abs(float(f)-float(e))>0.5*10**-d+1e-9:
            cnt[tab][1]+=1; fail(ln,col,cell,[round(float(x),d+2) if x is not None else None for x in exp])
def wchk(tab,ln,col,got,exp):
    cnt.setdefault(tab,[0,0]); cnt.setdefault(tab+' words',[0,0]); cnt[tab+' words'][0]+=1
    if got!=exp: cnt[tab+' words'][1]+=1; fail(ln,col,got,exp)
def v3(r,a='value',b='lo',c='hi'):
    f=lambda x: None if x in('NA','') else float(x)
    return [f(r[a]),f(r[b]),f(r[c])]
def diff(s,e,a,ref): return one(T['ua_diff'],set=s,engine=e,arm=a,ref=ref)
def D(s,e,a,ref): return v3(diff(s,e,a,ref),'D','lo','hi')
def fig(s,e,a,ref): return v3(one(T['ua_fig2d'],set=s,engine=e,arm=a,ref=ref),'estimate','ci_low','ci_high')
def wordof(cell):
    c=norm(cell)
    m=re.search(r'\]\s*(.*)$',c); return m.group(1).strip() if m else ''
def W(w): return 'not decided (not known)' if w=='not decided' else w
def nbase(s): return float(one(T['ua_diff'],set=s,engine='abm5',arm='K0m',ref='K0')['n_base'])
def ndata(s): return float(one(T['ua_counts'],set=s,arm='K0',engine='abm5',status='ok')['n'])
# ---- parse tables
def tables(path):
    L=open(path).read().split('\n'); out=[]; i=0; sec=''; eng=''
    while i<len(L):
        if L[i].startswith('#'): sec=L[i]
        if L[i].startswith('### B1.'): eng='abm5'
        if L[i].startswith('### B2.'): eng='det'
        if L[i].startswith('**Simulation'): eng='abm5'
        if L[i].startswith('**Propagator'): eng='det'
        if L[i].startswith('**Map values**'): eng='map'
        if L[i].startswith('**Values the engine'): eng='clamp'
        if L[i].startswith('|'):
            hdr=[x.strip() for x in L[i].strip('|').split('|')]; rows=[]; j=i+2
            while j<len(L) and L[j].startswith('|'):
                rows.append((j+1,[x.strip() for x in L[j].strip('|').split('|')])); j+=1
            out.append((i+1,sec,eng,hdr,rows)); i=j
        else: i+=1
    return out
def guard(arm,s,idstr): return one(T['ua_guardrails'],arm=arm,set=s,id=idstr)
def pct(x): return None if x in('NA','') else 100*float(x)
def check_report(path):
    for start,sec,eng,h,rows in tables(path):
        key='L%d'%start
        if h[:3]==['Set','Bases','Data sets']:
            for ln,r in rows:
                s=SET[r[0]]; chk(key,ln,1,r[1],[nbase(s)]); chk(key,ln,2,r[2],[ndata(s)])
                for col,(a,ref) in enumerate([('K0m','K0'),('K0m','N'),('K0m','T')],3):
                    chk(key,ln,col,r[col],D(s,'abm5',a,ref))
                    w=diff(s,'abm5',a,ref)['word']
                    if ref!='T': wchk(key,ln,col,wordof(r[col]),W(w))
        elif h[:2]==['Set','Form']:
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]+' form']
                for col,ref in [(2,'K0m'),(3,'N')]:
                    chk(key,ln,col,r[col],D(s,'abm5',a,ref)); wchk(key,ln,col,wordof(r[col]),W(diff(s,'abm5',a,ref)['word']))
                chk(key,ln,4,r[4],fig(s,'abm5',a,'K0'))
                wchk(key,ln,4,wordof(r[4]),'line '+('broken' if guard(a,s,'F-c Fig. 2d against the reference')['state']=='broken' else 'holds'))
        elif h[1].startswith('Training interval, days'):
            IV={'11':'i1','26':'i2','70':'i3'}
            for ln,r in rows:
                s=SET[r[0]]; iv=IV[r[1]]
                def q(n,f=float):
                    x=[one(T['ua_levels'],set=s,design_id='T2-%s-d%d'%(iv,d),quantity=n) for d in (1,2,3)]
                    return x,[f(y['value']) for y in x]
                x,_=q('ratio_g0'); nb=[float(y['n_base']) for y in x]
                def rng(v,cell,col):
                    n=NUM.findall(norm(cell).replace(' to ',' '))
                    chk(key,ln,col,norm(cell).replace(' to ',' '),[min(v),max(v)] if len(n)==2 else [max(v)])
                    if len(n)==1:
                        d=len(n[0].split('.')[1]) if '.' in n[0] else 0
                        if round(min(v),d)!=round(max(v),d): fail(ln,col,cell,[min(v),max(v)])
                rng(nb,r[2],2)
                rng(q('ratio_g0')[1],r[3],3); rng(q('ratio_m')[1],r[4],4)
                rng(q('node_le0_g0',pct)[1],r[5],5); rng(q('cell_gt1_m',pct)[1],r[6],6)
        elif h[1].startswith('Neutral at default'):
            for ln,r in rows:
                s=SET[r[0]]
                for col,a in [(1,'N-g0'),(2,'N-gm')]:
                    chk(key,ln,col,r[col],D(s,'det',a,'N')); wchk(key,ln,col,wordof(r[col]),W(diff(s,'det',a,'N')['word']))
        elif h[0]=='Step' and 'Tested' in h:
            arms=['K0m','F1a-m','F1b-m','F1c-m']
            for (ln,r),a in zip(rows,arms):
                ref='K0' if a=='K0m' else 'K0m'
                for col,s in [(2,'pilot_own_pool3'),(3,'pilot_cpl_old15')]:
                    chk(key,ln,col,r[col],D(s,'abm5',a,ref)); wchk(key,ln,col,wordof(r[col]),diff(s,'abm5',a,ref)['word'])
        elif h[1]=='Guardrail':
            arms=['K0m','F1a-m','F1b-m','F1c-m']
            for ln,r in rows:
                g=r[1]
                for col,a in enumerate(arms,2):
                    if r[0]=='All four':
                        vals=[guard(a,s,'F-d missing units and fm_check_run') for s in SET.values()]
                        chk(key,ln,col,r[col],[100*max(float(v['value']) for v in vals)]); st=[v['state'] for v in vals]
                        wchk(key,ln,col,r[col].split()[-1].strip('*'),'holds' if set(st)=={'holds'} else 'broken'); continue
                    if r[0].startswith('Controls'): v=guard(a,SET[r[0]],'F-b log score')
                    elif 'against neutral' in g: v=guard(a,SET[r[0]],'F-c Fig. 2d above N')
                    elif 'against default' in g: v=guard(a,SET[r[0]],'F-c Fig. 2d against the reference')
                    else: v=guard(a,SET[r[0]],'F-c per-major error')
                    ex=[float(v['value'])]+([float(v['bound'])] if 'frequent' in g else [])
                    chk(key,ln,col,r[col],ex); wchk(key,ln,col,norm(r[col]).split()[-1],v['state'])
        elif h[1]=='Forecast day' and 'Neutral' in h:
            arms=['K0','K0m','F1a-m','F1b-m','F1c-m','N','T']
            for ln,r in rows:
                s=SET[r[0]]
                for col,a in enumerate(arms,2):
                    vs=set(float(x['rho_a']) for x in T['ua_fig2d_by_day'] if x['set']==s and x['engine']=='abm5' and x['arm']==a and x['horizon']==r[1])
                    if max(vs)-min(vs)>1e-9: print('rho_a varies',s,a,vs)
                    chk(key,ln,col,r[col],[min(vs)])
        elif h[1]=='Forecast' and h[2].startswith('Log score minus default'):
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]]
                for col,ref,f in [(2,'K0',D),(3,'N',D),(4,'K0',fig),(5,'N',fig)]:
                    if a==ref: chk(key,ln,col,r[col],[0]); continue
                    chk(key,ln,col,r[col],f(s,'abm5',a,ref))
                    if f is D: wchk(key,ln,col,wordof(r[col]),W(diff(s,'abm5',a,ref)['word']))
                    elif wordof(r[col]): fail(ln,col,r[col],'unexpected word')
                chk(key,ln,6,r[6],v3(one(T['ua_w1'],set=s,engine='abm5',arm=a)))
                pm=[x for x in T['ua_per_major'] if x['set']==s and x['engine']=='abm5' and x['arm']==a]
                vs=[float(x['arm_median']) for x in pm]
                if not vs: vs=[float(x['ref_median']) for x in T['ua_per_major'] if x['set']==s and x['engine']=='abm5' and x['ref']==a]
                if max(vs)-min(vs)>1e-9: print('per-major varies by ref',s,a,vs)
                chk(key,ln,7,r[7],[vs[0]])
        elif h[:3]==['Set','Training interval','Depth 1']:
            IV={'11':'i1','26':'i2','70':'i3'}
            for ln,r in rows:
                s=SET[r[0]]; iv=IV[r[1].split()[0]]
                for d in (1,2,3):
                    x=[one(T['ua_beside_design'],set=s,engine='abm5',arm=a,ref='K0',design_id='T2-%s-d%d'%(iv,d)) for a in ['K0m','F1a-m','F1b-m','F1c-m']]
                    vals=[float(y['value']) for y in x]; lo,hi=min(vals[1:]),max(vals[1:])
                    cell=r[1+d].replace(' to ',' ')
                    n=NUM.findall(norm(cell))
                    ex=[vals[0],lo,hi] if len(n)==4 else [vals[0],hi]
                    if len(n)==3 and ' to ' not in r[1+d]:
                        if '%.2f'%lo!='%.2f'%hi: fail(ln,d+1,r[1+d],[vals[0],lo,hi])
                    chk(key,ln,d+1,cell,ex+[float(x[0]['n_base'])])
        elif h[1]=='Forecast day' and h[2]=='Units':
            cols=[('K0','map','all'),('K0','clamp','all'),('K0m','map','all'),('F1a-m','map','all'),('F1b-m','map','all'),('F1c-m','map','all'),('F1b-m','map','added'),('F1c-m','map','added')]
            for ln,r in rows:
                s=SET[r[0]]
                g=lambda a,v,n: one(kh,set=s,arm=a,reading='day'+r[1],version=v,nodes=n)
                chk(key,ln,2,r[2],[float(g('K0','map','all')['n_units'])])
                for col,(a,v,n) in enumerate(cols,3): chk(key,ln,col,r[col],[float(g(a,v,n)['ratio'])])
        elif h[0]=='Kind of karyotype':
            for ln,r in rows:
                for col,(s,p) in enumerate([('pilot_own_pool3','cells'),('pilot_own_pool3','node'),('pilot_cpl_old15','cells'),('pilot_cpl_old15','node')],1):
                    x=one(zs,set=s,denominator='s_floor',stratum=KIND[r[0]])
                    if r[col]=='no cells':
                        wchk(key,ln,col,'no cells','no cells' if x[p+'_w0'] in ('NA','') else x[p+'_w0']); continue
                    chk(key,ln,col,r[col],[pct(x[p+'_w0']),pct(x[p+'_mid']),pct(x[p+'_hi'])])
        elif h[0]=='Step':
            arms=[('K0m','K0'),('F1a-m','K0m'),('F1b-m','K0m'),('F1c-m','K0m')]
            for (ln,r),(a,ref) in zip(rows,arms):
                for col,s in [(1,'pilot_own_pool3'),(2,'pilot_cpl_old15')]:
                    x=one(T['ua_v3'],set=s,arm=a,ref=ref)
                    chk(key,ln,col,r[col],v3(x,'abm_D','abm_lo','abm_hi')+[float(x['det_D'])])
        elif h==['Name in this report','Code']: pass
        elif 'Log score difference' in h:
            seen=set()
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]]; ref=ARM[r[2]]; x=diff(s,eng,a,ref); seen.add((s,a,ref))
                chk(key,ln,3,r[3],[float(x['n_units'])]); chk(key,ln,4,r[4],[float(x['n_base'])])
                chk(key,ln,5,r[5],v3(x,'D','lo','hi'))
                chk(key,ln,6,r[6],[0] if (ref=='T' and len(NUM.findall(r[6]))==1) else v3(x,'gamma','g_lo','g_hi'))
                wchk(key,ln,7,r[7],W(x['word']))
            src={(x['set'],x['arm'],x['ref']) for x in T['ua_diff'] if x['engine']==eng}
            print(key,sec,eng,'ua_diff rows not printed:',len(src-seen),sorted(src-seen)[:20],'dups',len(rows)-len(seen))
        elif 'Selection signal, difference' in h:
            seen=set()
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]]; ref=ARM[r[2]]; seen.add((s,a,ref))
                x=one(T['ua_fig2d'],set=s,engine=eng,arm=a,ref=ref)
                chk(key,ln,3,r[3],[float(x['n_units'])]); chk(key,ln,4,r[4],[float(x['n_base'])])
                chk(key,ln,5,r[5],fig(s,eng,a,ref))
                for col,day in [(6,'11'),(7,'26'),(8,'70')]:
                    y=one(T['ua_fig2d_by_day'],set=s,engine=eng,arm=a,ref=ref,horizon=day)
                    chk(key,ln,col,r[col],[float(y['rho_a']),float(y['diff'])])
            src={(x['set'],x['arm'],x['ref']) for x in T['ua_fig2d'] if x['engine']==eng}
            print(key,sec,eng,'fig2d rows not printed:',len(src-seen),sorted(src-seen)[:20],'dups',len(rows)-len(seen))
        elif h[:4]==['Set','Forecast','Units','Bases']:
            seen=set()
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]]; seen.add((s,a)); x=one(T['ua_ls'],set=s,engine=eng,arm=a)
                chk(key,ln,2,r[2],[float(x['n_units'])]); chk(key,ln,3,r[3],[float(x['n_base'])])
                chk(key,ln,4,r[4],v3(x)); chk(key,ln,5,r[5],v3(one(T['ua_w1'],set=s,engine=eng,arm=a)))
                chk(key,ln,6,r[6],[100*y for y in v3(one(T['ua_start_share'],set=s,engine=eng,arm=a))])
            src={(x['set'],x['arm']) for x in T['ua_ls'] if x['engine']==eng}
            print(key,sec,eng,'ls rows not printed:',len(src-seen),sorted(src-seen))
        elif 'Its error' in h:
            seen=set()
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]]; ref=ARM[r[2]]; seen.add((s,a,ref)); x=one(T['ua_per_major'],set=s,engine=eng,arm=a,ref=ref)
                for col,n in [(3,'n_units'),(4,'arm_median'),(5,'ref_median'),(6,'ratio'),(7,'n_data_sets_without_major')]:
                    chk(key,ln,col,r[col],[float(x[n])])
            src={(x['set'],x['arm'],x['ref']) for x in T['ua_per_major'] if x['engine']==eng}
            print(key,sec,eng,'per_major rows not printed:',len(src-seen),sorted(src-seen)[:10])
        elif '11 d, depth 1' in h:
            seen=set()
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]]; ref=ARM[r[2]]; seen.add((s,a,ref))
                for col,n in enumerate(['T2-i%d-d%d'%(i,d) for i in (1,2,3) for d in (1,2,3)],3):
                    x=one(T['ua_beside_design'],set=s,engine=eng,arm=a,ref=ref,design_id=n); ex=v3(x)
                    k=len(NUM.findall(norm(r[col])))
                    if k==1:
                        chk(key,ln,col,r[col],[ex[0]])
                        if ex[1] is not None: fail(ln,col,r[col],'interval exists %s'%ex)
                    else: chk(key,ln,col,r[col],ex)
                    if x['n_base'] and int(x['n_base'])<6 and k==3: fail(ln,col,r[col],'interval with <6 bases')
            src={(x['set'],x['arm'],x['ref']) for x in T['ua_beside_design'] if x['engine']==eng}
            print(key,sec,eng,'design rows not printed:',len(src-seen),sorted(src-seen)[:10])
        elif h[:3]==['Set','Forecast','Below 1']:
            seen=set()
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]]; seen.add((s,a))
                for col,b in [(2,'below1'),(3,'1to3'),(4,'above3')]:
                    x=one(T['ua_beside_bins'],set=s,engine=eng,arm=a,bin=b); ex=v3(x)
                    if len(NUM.findall(norm(r[col])))==1: chk(key,ln,col,r[col],[ex[0]])
                    else: chk(key,ln,col,r[col],ex)
            src={(x['set'],x['arm']) for x in T['ua_beside_bins'] if x['engine']==eng}
            print(key,sec,eng,'bins rows not printed:',len(src-seen),sorted(src-seen))
        elif h[1]=='Design':
            for ln,r in rows:
                s=SET[r[0]]; m=NUM.findall(r[1]); d='T2-i%s-d%s'%({'11':1,'26':2,'70':3}[m[0]],m[1])
                q=lambda n: one(T['ua_levels'],set=s,design_id=d,quantity=n)
                x=q('ratio_g0'); chk(key,ln,2,r[2],[float(x['n_data_sets'])]); chk(key,ln,3,r[3],[float(x['n_base'])])
                for col,n,f in [(4,'ratio_g0',float),(5,'ratio_m',float),(6,'node_le0_g0',pct),(7,'cell_le0_g0',pct),(8,'cell_gt1_g0',pct),(9,'cell_gt1_m',pct)]:
                    chk(key,ln,col,r[col],[f(q(n)['value'])])
        elif h[:2]==['Forecast','Way']:
            for ln,r in rows:
                x=one(T['ua_failures'],arm=ARM[r[0]],engine={'simulation':'abm5','propagator':'det'}[r[1]])
                chk(key,ln,2,r[2],[float(x['n_planned'])]); chk(key,ln,3,r[3],[float(x['n_failed'])])
        elif h[:3]==['Set','Forecast','Day 11, %']:
            seen=set()
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]]; seen.add((s,a))
                for col,d in [(2,'11'),(3,'26'),(4,'70')]:
                    x=one(T['ua_lost'],set=s,arm=a,horizon=d,engine='det'); chk(key,ln,col,r[col],[100*y for y in v3(x)])
            src={(x['set'],x['arm']) for x in T['ua_lost']}
            print(key,'lost rows not printed:',len(src-seen),sorted(src-seen))
        elif h[1]=='Standard deviation':
            for ln,r in rows:
                s=SET[r[0]]; den={'with the floor (primary)':'s_floor',"the model's own":'s_model','calibrated':'s_cal'}[r[1]]
                x=one(zs,set=s,denominator=den,stratum=KIND[r[2]])
                chk(key,ln,3,r[3],[float(x['n_data_sets_cells']),float(x['n_data_sets_node'])])
                chk(key,ln,4,r[4],[float(x['n_base_cells']),float(x['n_base_node'])])
                for col,p in [(5,'cells'),(6,'node')]:
                    if r[col]=='no cells': wchk(key,ln,col,'no cells','no cells' if x[p+'_w0'] in('NA','') else x[p+'_w0'])
                    else: chk(key,ln,col,r[col],[pct(x[p+'_w0']),pct(x[p+'_mid']),pct(x[p+'_hi'])])
            print(key,'z share rows',len(rows),'of',len(zs))
        elif h[:3]==['Set','Kind','Bases']:
            for ln,r in rows:
                x=one(zsd,set=SET[r[0]],stratum=KIND[r[1]])
                for col,n in [(2,'n_base'),(3,'sd_delta'),(4,'s_model')]: chk(key,ln,col,r[col],[float(x[n])])
        elif h[:3]==['Set','Forecast','Karyotypes']:
            seen=set()
            for ln,r in rows:
                s=SET[r[0]]; a=ARM[r[1]]; n=r[2]; seen.add((s,a,n))
                for col,rdg in enumerate(['day11','day26','day70','bin:below1','bin:1to3','bin:above3'],3):
                    x=one(kh,set=s,arm=a,reading=rdg,version=eng,nodes=n)
                    f=lambda k: None if x[k] in('NA','') else float(x[k])
                    ex=[f('Kh')]+([f('Kh_lo'),f('Kh_hi')] if f('Kh_lo') is not None else [])+[f('Kh_eq'),f('ratio'),f('n_units'),f('n_units_few')]
                    chk(key,ln,col,r[col],ex)
            src={(x['set'],x['arm'],x['nodes']) for x in kh if x['version']==eng}
            print(key,eng,'kh rows not printed:',len(src-seen),sorted(src-seen)[:40])
        elif h==['File','sha256']:
            for ln,r in rows:
                p=r[0].strip('`'); w=r[1].strip('`')
                g=hashlib.sha256(open(p,'rb').read()).hexdigest()
                cnt.setdefault(key,[0,0]); cnt[key][0]+=1
                if g!=w: cnt[key][1]+=1; fail(ln,1,w,g+' '+p)
        else: print('UNHANDLED',start,h)
check_report('report/REP_UA_stage2A1_Ver1.md')
for k,v in cnt.items(): print(k,v)
print('BAD',len(bad))
for b in bad[:150]: print(b)

# ---- note for gate G2A1
def check_note(path):
    ladder={'KARST at the model\'s level minus default KARST':('K0m','K0'),'minus neutral (all equally fit, true level)':('K0m','N'),
      'minus the true landscape':('K0m','T'),'First form minus KARST at the model\'s level':('F1a-m','K0m'),'Second form':('F1b-m','K0m'),'Third form':('F1c-m','K0m')}
    for start,sec,eng,h,rows in tables(path):
        key='N%d'%start
        if h[1]=='Own landscapes':
            sel=False
            for ln,r in rows:
                name=norm(r[0])
                if name.startswith('Selection signal'): sel=True
                for col,s in [(1,'pilot_own_pool3'),(2,'pilot_cpl_old15')]:
                    if not sel:
                        a,ref=ladder[name]; chk(key,ln,col,r[col],D(s,'abm5',a,ref))
                        if ref!='T': wchk(key,ln,col,wordof(r[col]),W(diff(s,'abm5',a,ref)['word']))
                    else:
                        a={'Selection':'F1a-m','Second':'F1b-m','Third':'F1c-m'}[name.split()[0]]
                        ex=fig(s,'abm5',a,'K0')
                        if name.startswith('Selection'): chk(key,ln,col,r[col],ex)
                        else: chk(key,ln,col,r[col],ex)
                        wchk(key,ln,col,norm(r[col]).split()[-1],guard(a,s,'F-c Fig. 2d against the reference')['state'])
check_note('report/NOTE_UA_G2A1_Ver1.md')
print('--- note');
for k,v in cnt.items():
    if k.startswith('N'): print(k,v)
print('BAD total',len(bad))
for b in bad: print(b)
