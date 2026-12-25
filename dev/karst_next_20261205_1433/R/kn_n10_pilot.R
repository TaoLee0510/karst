# Independent N10 pilots. Pilot choices do not read scored outcomes.
t10_pilot<-function(B){
 tic<-clock_n2()
 key<-e8_key(B);g<-e8_grid(B);m<-nrow(g)
 P<-readRDS(file.path("log/N9_20261216/train",paste0(key,".rds")))
 stopifnot(P$key==key)
 H<-lapply(1:4,function(i)e8_path(B,rep(512L%/%m,m),paste("n10pilot",key,i,sep=":"),grid=P$grid,reps=P$reps,focus=P$focus))
 D<-lapply(H,"[[","W");W<-s7_join(D);w<-W$w
 J<-e8_regions(B,W);codes<-p9_code(W$b);u<-rep(1:4,each=512)
 tail<-matrix(0,length(w),6);q<-0L
 # The joint tail-by-label pilot holds the particle's label fixed.
 for(j in which(B$obs)){
   h<-n8_curve(B,W$X,W$z,j,matrix(w,ncol=1),as.integer(W$b[j,]))
   tail[,q+1:2]<-h[[4]];q<-q+2L
 }
 stopifnot(max(abs(drop(w%*%tail)-.025))<1e-7)
 raw<-sort(unique(codes));ix<-match(codes,raw)
 ss<-function(v)as.numeric(rowsum(v,ix,reorder=TRUE))
 pm<-ss(w);ne<-pm^2/pmax(ss(w^2),1e-300)
 tf<-apply(apply(tail*w/.025,2,ss),1,max)
 lab<-s7_alloc(B,W)$labs
 keep<-lab[,2]>=.01|(lab[,2]>=.001 & lab[,2]^2/pmax(lab[,3],1e-300)<50)
 prev<-P$labels
 v<-sort(unique(c(prev$code,raw[pm>=.01|tf>=.01|(pm>=.001 & ne<50)],lab[keep & lab[,1]<2^B$n,1])))
 v<-v[v>0]
 nz<-function(a){a[is.na(a)]<-0;a}
 mass<-pmax(nz(pm[match(v,raw)]),nz(lab[match(v,lab[,1]),2]),nz(prev$mass[match(v,prev$code)]))
 risk<-pmax(nz(tf[match(v,raw)]),nz(prev$risk[match(v,prev$code)]))
 P$labels<-data.frame(code=v,count=pmin(4,1+colSums(p9_decode(v,B$n))),mass=mass,risk=risk)
 stopifnot(all(c(16,if(B$n==32)2^26)%in%v))
 P$remainder<-vector("list",m)
 A<-matrix(0,m,3)
 for(j in seq_len(m)){
   I<-J==j;ids<-W$id[I];cw<-w[I];wc<-cw/sum(cw);T<-tail[I,,drop=FALSE]
   frac<-colSums(T*cw)/.025
   a<-apply(T*cw,2,function(l)s7_anc(l,ids))
   # Worst ancestry deficit among locally material tails.
   deficit<-ifelse(frac>=.01,pmax(1,10/pmax(a[3,],1),a[4,]/.25),1)
   z<-vapply(H,function(h)h$le[j],0);z<-exp(z-max(z));sdz<-sd(z)/mean(z)
   unit<-sqrt((length(P$grid[[j]])-1)*P$reps[j]+3*length(e8_stops))
   A[j,]<-c(max(frac),max(deficit)-1,
            (sqrt(max(frac*deficit))+sqrt(sum(cw))*sdz)/unit)
   cat("TRAIN10",key,j,sum(cw),sdz,unit,A[j,],frac,a[3,],a[4,],"\n")
   d<-P$labels[P$labels$count==g$k[j],]
   local<-vapply(d$code,function(z)sum(cw[codes[I]==z]),0)
   P$keys[[j]]<-d$code[order(-d$risk,-local,-d$mass,d$code)]
   U<-numeric(1+min(5,length(P$keys[[j]])))
   for(b in seq_along(U)){
     rest<-!(codes[I]%in%head(P$keys[[j]],b-1L))
     rel<-sum(wc[rest]);rt<-max(colSums((T*wc)[rest,,drop=FALSE])/pmax(1e-300,colSums(T*wc)))
     eff<-e8_ess(wc[rest]);deficit<-max(0,1-eff/50)
     U[b]<-.70+.20*(.4*rel+.4*rt+.2*deficit)
     cat("REST10",key,j,b-1L,rel,rt,eff,U[b],"\n")
   }
   P$remainder[[j]]<-U
 }
 P$allocation<-apply(A+1e-8,2,function(x)x/sum(x))
 stopifnot(max(abs(colSums(P$allocation)-1))<1e-10)
 P$pilot10<-clock_n2()-tic
 saveRDS(P,file.path(Sys.getenv("KN10_DIR"),paste0(key,".rds")))
 cat("PLAN10",key,n1_hash(P),P$cost,P$pilot9,P$pilot10,nrow(P$labels),"\n")
}
