# independent re-implementation of the draw: R's set.seed scrambling, MT19937, rejection sampling
import hashlib,csv,math
def seed(k): return int(hashlib.sha256(("karst_next|"+k).encode()).hexdigest()[:8],16)%2147483647
class MT:
    def __init__(s,sd):
        sd&=0xffffffff
        for _ in range(50): sd=(69069*sd+1)&0xffffffff
        v=[]
        for _ in range(625): sd=(69069*sd+1)&0xffffffff; v.append(sd)
        s.mt=v[1:]; s.i=624
    def u32(s):
        if s.i>=624:
            m=s.mt
            for k in range(624):
                y=(m[k]&0x80000000)|(m[(k+1)%624]&0x7fffffff); m[k]=m[(k+397)%624]^(y>>1)^(0x9908b0df if y&1 else 0)
            s.i=0
        y=s.mt[s.i]; s.i+=1
        y^=y>>11; y^=(y<<7)&0x9d2c5680; y^=(y<<15)&0xefc60000; y^=y>>18; return y
    def unif(s): return min(max(s.u32()*2.3283064365386963e-10,2.328306437080797e-10),1-2.328306437080797e-10)
    def idx(s,n):
        b=math.ceil(math.log2(n))
        while True:
            v=0;k=0
            while k<=b: v=65536*v+int(math.floor(s.unif()*65536)); k+=16
            if b<64: v&=(1<<b)-1
            if v<n: return v
def perm(key,n):
    r=MT(seed(key)); x=list(range(1,n+1)); out=[];m=n
    for _ in range(n):
        j=r.idx(m) if m>1 else r.idx(1); out.append(x[j]); m-=1; x[j]=x[m]
    return out
rows=list(csv.DictReader(open("design/seed_check/out_v4/rate_draw.tsv"),delimiter="\t")); bad=0
for r in rows:
    h=r["split"]; b=r["block_id"]; pos=int(r["slot"])-(1 if h=="development" else 16); g,i=divmod(pos,4)
    if g<3: lv=perm(f"rate|{b}|{h}|{g+1}",4)[i]
    else:
        lack=perm(f"rate|{b}|lack",4)[0 if h=="development" else 1]; rest=[x for x in (1,2,3,4) if x!=lack]; lv=rest[perm(f"rate|{b}|{h}|4",3)[i]-1]
    bad+= r["rate_id"]!=f"lit{lv}"
print("python re-draw:",len(rows),"base seeds,",bad,"different")
print("example G-w0p2:",perm("rate|G-w0p2|lack",4),seed("rate|G-w0p2|lack"),[r["rate_id"] for r in rows[:15]])
