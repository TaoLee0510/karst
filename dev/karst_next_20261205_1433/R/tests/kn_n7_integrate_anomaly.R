source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=12,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
stopifnot(nzchar(Sys.getenv("KN_N4_SO")))
dyn.load(Sys.getenv("KN_N4_SO"))
source("R/kn_n4_modes.R")
source("R/kn_n4_smc.R")
stopifnot(is.loaded("n5_cond"))
source("R/kn_n5_cdf.R")
source("R/kn_n5_moves.R")
source("R/kn_n5_bridge.R")
source("R/kn_n5_series.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n6_series.R")
source("R/kn_n7_path.R")
source("R/kn_n7_alloc.R")
source("R/kn_n7_integrate.R")
stopifnot(is.loaded("n7_label"))
source("R/kn_n7_series.R")
# Review only. Reproduce the sealed path, retain all official outputs and
# expose internal quadrature diagnostics on a private function copy.
options(digits=16,width=250)
B<-s6_setup(n4_pairs(n4_search(n4_make(3L,"B1"),FALSE)))
V<-s7_draw(B,5L,1024L,2L)
n<-length(V$w);w<-V$w/sum(V$w);loc<-c(1L,B$pair[1])
before<-n1_hash(V)
original<-z7_local(B,V)
cat("REPLAY",V$key,original,"\n")
stopifnot(before==n1_hash(V),original["failed"]==3,abs(original["d2_gap"]-.553516656925)<1e-10)
# Preserve all original computation up to its last return statement.
f<-z7_joint;bb<-body(f)
bb[[length(bb)]]<-quote(list(P=P,gap=gap,mass=mass,A=A,B2=B2,p=p,r=r,q=q,
   g1=(ap-am)/(2*da)-A,g2=(bp-bm)/(2*db)-B2,quad=quad))
body(f)<-bb
U<-f(B,V$X,V$z,loc)
fail<-which(U$gap>1e-7)
id<-(fail-1L)%%n+1L;lab<-(fail-1L)%/%n
I<-unique(id)
R<-n4_resp(B,V$X,V$z)
ext<-apply(1-R[-loc,,drop=FALSE],2,prod)
obs<-function(P,ix)cbind(first=P[,2]+P[,4],second=P[,3]+P[,4],both=P[,4],K0=P[,1]*ext[ix])
old<-obs(U$P,seq_len(n))
estimate<-c(crossprod(w,old))
stopifnot(length(fail)==3,max(abs(estimate-original[c("d2_i","d2_j","d2_11","d2_K0")]))<1e-12)
cat("BOUND",I,"total",sum(w[I]),"point",estimate,"\n")
for(h in seq_along(fail)){
 i<-id[h];k<-fail[h]
 cat("AFFECTED",i,"founder",V$id[i],"weight",w[i],"branch",c("00","10","01","11")[lab[h]+1L],
     "logmass",U$mass[k],"gap",U$gap[k],"center",U$A[k],U$B2[k],"gradient",U$g1[k],U$g2[k],
     "precision",U$p[k],U$q[k],U$r[k],"\n")
}
for(a in c(34L,52L,80L,112L,160L,224L))cat("ORDER",a,U$quad(a,fail),"\n")
# Independent composite Legendre rule under the standardized physical prior.
rule<-function(order,bound){
 k<-seq_len(order-1L);J<-matrix(0,order,order);J[cbind(k,k+1L)]<-k/sqrt(4*k*k-1)
 Q<-eigen(J+t(J),symmetric=TRUE)
 pos<-c(0,.05,.1,.2,.35,.5,.75,1,1.25,1.5,1.75,2,2.5,3,4,5,6,8,10,bound)
 cuts<-sort(unique(c(pos,-pos)));r<-diff(cuts)/2
 x<-c(outer(Q$values,r)+rep(cuts[-1]-r,each=order))
 l<-log(c(outer(2*Q$vectors[1,]^2,r)))+dnorm(x,log=TRUE)
 stopifnot(abs(sum(exp(l))-1)<1e-11)
 list(x=x,l=l)
}
lsum<-function(x){m<-max(x);m+log(sum(exp(x-m)))}
prob<-function(L)exp(L-lsum(L))
result<-matrix(0,length(I),4)
for(kk in seq_along(I)){
 i<-I[kk];X<-V$X[,i];z<-V$z[,i];rr<-B$V$g[loc]
 tr<-c(B$D[loc,,drop=FALSE]%*%X[B$V$coef]);s<-exp(z[3]);sc<-c(s,sqrt(s*s+.35^2))
 cat("EXTERIOR",i,"z",z,"tr",tr,"g",X[rr],"exterior K0",ext[i],"physical",X,"\n")
 pri<-log(c(.95,.05))
 actual<-U$mass[i+(0:3)*n]+c(outer(pri,pri,"+"))
 cat("SEALED_BRANCHES",i,actual,"p",U$P[i,],"\n")
 direct<-function(order,bound){
   Q<-rule(order,bound);N<-length(Q$x)
   vapply(0:3,function(l){
     a<-1L+l%%2L;b<-1L+l%/%2L
     ans<-numeric(N*N)
     for(h in seq.int(1L,N*N,by=4096L)){
        k<-h:min(h+4095L,N*N);aa<-(k-1L)%%N+1L;bb<-(k-1L)%/%N+1L
        Y<-matrix(X,length(X),length(k));Z<-matrix(z,3L,length(k))
        Y[rr[1],]<-tr[1]+sc[a]*Q$x[aa];Y[rr[2],]<-tr[2]+sc[b]*Q$x[bb]
        ans[k]<-.Call("n4_level",Y,Z,B$cfgH)+Q$l[aa]+Q$l[bb]
     }
     lsum(ans)+pri[a]+pri[b]
   },0)
 }
 prev<-actual
 for(q in list(c(12L,14L),c(20L,18L),c(30L,22L),c(42L,26L))){
   L<-direct(q[1],q[2]);dl<-max(abs(prev-L));dp<-max(abs(prob(prev)-prob(L)))
   cat("DIRECT",i,q,"mass",L,"p",prob(L),"gaps",dl,dp,"cpu",clock_n2(),"\n")
   if(q[1]>=30L&&dl<1e-8&&dp<1e-9)break
   if(clock_n2()>290)break
   prev<-L
 }
 cat("REVIEW",i,"mass_change",L-actual,"prob_change",prob(L)-U$P[i,],"final_gaps",dl,dp,"\n")
 result[kk,]<-prob(L)
}
fix<-obs(result,I)
shift<-c(crossprod(w[I],fix-old[I,,drop=FALSE]))
cat("IMPACT","new_per_particle",c(t(fix)),"delta_stream",shift,"sensitivity",estimate+shift,
    "worst_any_probability",sum(w[I]),"cpu",clock_n2(),"\n")
stopifnot(before==n1_hash(V),max(abs(shift))<=sum(w[I])+1e-15)
kn_run2_assert_guard()
cat("END anomaly12\n")
