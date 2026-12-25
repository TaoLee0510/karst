source("R/kn_boot_guard.R")
source("R/tests/kn_n6_independent_auxiliary.R")
source("R/kn_n7_path.R")
kn_run2_assert_guard()
options(digits=15)
set.seed(772133L)
n<-7L
V<-s6_start(B,n);lab<-matrix(FALSE,B$n,n)
site<-2L;others<-(1:B$n)[-site]
lab[site,c(2,3,5,7)]<-TRUE
# Exact K classes and both sides of the K>=3 boundary.
lab[site,2]<-FALSE
lab[others[1:2],4:5]<-TRUE;lab[others[1:3],6:7]<-TRUE
K<-c(0,1,2,3,4,4,4)
V<-s6_eval(B,V$X[B$ix,,drop=FALSE],V$Z,V$E,lab)
maxG<-maxP<-0
for(ti in list(c(0,.10),c(.25,.5),c(.75,.75),c(.99,1))){
 t<-ti[1];tn<-ti[2];out<-s7_transport(B,V,t,tn,K,site);Y<-out$Y
 trueF<-trueR<-numeric(n)
 for(i in 1:n){
   outcount<-sum(V$b[-site,i])
   feasible<-which(vapply(0:1,function(v)K[i]==0 || min(3,outcount+v)==K[i]-1,TRUE))-1
   stopifnot(as.integer(Y$b[site,i]) %in% feasible)
   proposal<-function(src,dst,temp){
    g<-guide(src,i,site,temp); b<-dst$b[site,i];lr<-qval(g,b,dst$E[site,i])
    lk<-ifelse(feasible==1,g$p,1-g$p)
    lr-log(sum(lk))
   }
   trueF[i]<-proposal(V,Y,tn);trueR[i]<-proposal(Y,V,t)
 }
 direct<-vapply(seq_len(n),function(i)state(Y,i,tn)-state(V,i,t),0)+trueR-trueF
 err<-max(abs(direct-out$logA)/pmax(1,abs(direct)))
 ep<-max(abs(c(out$f-trueF,out$r-trueR)))
 maxG<-max(maxG,err);maxP<-max(maxP,ep)
 cat("RESTRICTED_D3",t,tn,err,ep,"\n")
 stopifnot(err<1e-7,ep<1e-7)
}
# Compare polynomial coefficients with disjoint explicit binary enumeration.
for(d in c(4,8,12,16,32)){
 p<-cbind(seq(.001,.99,length.out=d),rep(.42,d),rep(c(0,.5,1,1e-100),length.out=d))
 q<-s7_DP(p)
 for(i in seq_len(ncol(p))){
  if(d<=16) {
   ids<-0:(2^d-1);kk<-integer(length(ids));wt<-rep(1,length(ids))
   for(j in seq_len(d)){b<-bitwAnd(ids,bitwShiftL(1L,j-1))!=0
    kk<-kk+b;wt<-wt*ifelse(b,p[j,i],1-p[j,i])}
   ref<-vapply(0:d,function(k)sum(wt[kk==k]),0)
  } else {
   # Direct inversion of the polynomial on a 64th complex root-of-unity grid,
   # all magnitudes bounded by one. This avoids the production recurrence.
   nodes<-exp(2*pi*1i*(0:63)/64)
   y<-vapply(nodes,function(v)prod((1-p[,i])+p[,i]*v),0i)
   ref<-Re(fft(y)/64)[1:(d+1)]
  }
  stopifnot(max(abs(q[,i]-ref))<1e-12)
 }
}
cat("SPARSE_DP four enumerated sizes and 32-point count law extremes passed\n")
E<-new.env(parent=.GlobalEnv);fx<-s7_index;environment(fx)<-E
perms<-function(v)if(length(v)==1)list(v) else unlist(lapply(v,function(j)lapply(perms(setdiff(v,j)),function(o)c(j,o))),recursive=FALSE)
for(w in list(c(0,1,5,10)/16,c(4,4,4,4)/16,c(0,0,0,1),c(1,2,3,10)/16))
 for(method in 0:2)for(o in perms(1:4)){
 E$sample.int<-function(n)o; ct<-integer(4)
 for(u in ((1:64)-.5)/64){
  E$runif<-function(n)rep(u,n);ct<-ct+tabulate(fx(w,method),4)
 }
 stopifnot(all(ct==256*w))
}
w<-c(.03,.17,.12,0,.2,.48);i<-c(1,1,4,8,1,7);mask<-c(FALSE,TRUE,TRUE,TRUE,FALSE,TRUE)
for(g in list(rep(TRUE,6),mask)){m<-M(w[g]);id<-i[g]
 grouped<-do.call(c,lapply(unique(id),function(j)sum(m[id==j])))
 pp<-grouped/sum(grouped)
 a<-s7_anc(w[g],id)
 stopifnot(max(abs(a-as.numeric(c(sum(m),M(sum(pp>0)),1/sum(pp*pp),max(pp)))))<1e-12)
}
cat("SPARSE_RESETS exact expectations across 24 orderings; sparse founder grouping passed\n")
kn_run2_assert_guard()
