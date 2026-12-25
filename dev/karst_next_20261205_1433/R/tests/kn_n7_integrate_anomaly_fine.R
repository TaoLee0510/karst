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
# Numerical sensitivity only. Recreate one exterior without changing the path.
options(digits=16,width=250)
B<-s6_setup(n4_pairs(n4_search(n4_make(3L,"B1"),FALSE)))
V<-s7_draw(B,5L,1024L,2L)
i<-929L;loc<-c(1L,B$pair[1]);X<-V$X[,i];z<-V$z[,i];rr<-B$V$g[loc]
stopifnot(V$w[i]==0,V$id[i]==900L,loc[2]==2L)
tr<-c(B$D[loc,,drop=FALSE]%*%X[B$V$coef])
s<-exp(z[3]);sc<-c(s,sqrt(s*s+.35^2));prior<-log(c(.95,.05))
cat("RECONSTRUCTED",i,V$id[i],V$w[i],"label",as.integer(V$b[,i]),"scales",sc,"tr",tr,"g",X[rr],"\n")
# At fixed shared values, all normalized log-intensity contributions
# are nonpositive and each balance normal is bounded by its peak.
upper<-B$cfgH
fed<-upper[[12]]>0
upper[[3]][]<-0;upper[[1]][7]<-0
upper[[5]][fed]<-X[B$V$zeta][fed]
upper[[6]][fed]<-upper[[1]][1]
upper[[12]][]<-0
U<-.Call("n4_level",matrix(X),matrix(z),upper)
cat("H_UPPER",U,"fed",sum(fed),"\n")
lse<-function(v){m<-max(v);m+log(sum(exp(v-m)))}
rule<-function(l,n,radius,shift){
 # Separate physical windows under the narrow and wide branch scales.
 # The window where the narrow branch can compensate for the fixed
 # exterior lies tens of standard deviations from its prior center.
 br<-if(l==1L)c(-radius,-42,-36,-30,-24,-18,-14,-10,-8,-6,-4,-2,0,2,4,6,8,
                 seq(10,38,.5),39,40,42,44,radius) else
              c(-radius,-20,-14,-10,-8,-6,-5,-4,-3,-2,-1.5,-1,-.5,seq(0,1.4,.1),
                seq(1.5,3.3,.04),3.4,3.5,3.75,4,4.5,5,6,8,10,14,20,radius)
 d<-diff(br)
 h<-2:(length(br)-1L)
 br[h]<-br[h]+shift*pmin(d[-length(d)],d[-1])
 half<-diff(br)/2
 k<-seq_len(n-1L);J<-matrix(0,n,n);J[cbind(k,k+1L)]<-k/sqrt(4*k*k-1)
 Q<-eigen(J+t(J),symmetric=TRUE)
 x<-c(outer(Q$values,half)+rep(br[-1]-half,each=n))
 w<-log(c(outer(2*Q$vectors[1,]^2,half)))+dnorm(x,log=TRUE)
 stopifnot(all(diff(br)>0),abs(sum(exp(w))-1)<1e-8)
 list(x=x,l=w,N=length(x))
}
calls<-0
direct<-function(j,grid,rad){
 a<-1L+j%%2L;b<-1L+j%/%2L;A<-grid[[a]];D<-grid[[b]]
 m<-A$N*D$N;ans<-numeric(ceiling(m/4096))
 top<- -Inf
 for(h in seq_along(ans)){
   if(h%%64==1L && clock_n2()>150)return(NULL)
   k<-(4096L*(h-1L)+1L):min(4096L*h,m)
   ia<-(k-1L)%%A$N+1L;ib<-(k-1L)%/%A$N+1L
   Y<-matrix(X,length(X),length(k));Z<-matrix(z,3L,length(k))
   Y[rr[1],]<-tr[1]+sc[a]*A$x[ia];Y[rr[2],]<-tr[2]+sc[b]*D$x[ib]
   logH<-.Call("n4_level",Y,Z,B$cfgH)
   stopifnot(all(is.finite(logH)),max(logH)<=U+1e-7)
   g<-logH+dnorm(A$x[ia],log=TRUE)+dnorm(D$x[ib],log=TRUE)
   if(max(g)>top){top<-max(g);at<-which.max(g);peak<-c(A$x[ia[at]],D$x[ib[at]])}
   ans[h]<-lse(logH+A$l[ia]+D$l[ib])
 }
 calls<<-calls+m
 lp<-prior[a]+prior[b]
 L<-lp+lse(ans)
 tail<-U+lp+log(2)+lse(pnorm(-rad[c(a,b)],log.p=TRUE))
 cat("BRANCH",j,"logmass",L,"peak_grid",peak,"log_tail_bound",tail,"log_tail_over_estimate",tail-L,
     "calls",calls,"cpu",clock_n2(),"\n")
 L
}
prev<-c(-679.5372801445267,-396.5137588249071,-254.9054592030962,-49.2570322406339)
for(q in list(c(12,48,30,0),c(18,52,32,.29),c(26,56,33,-.22),c(36,60,34,.14))){
 rad<-q[2:3]
 grid<-lapply(1:2,function(l)rule(l,q[1],rad[l],q[4]))
 cat("GRID",q,"points",grid[[1]]$N,grid[[2]]$N,"\n")
 L<-numeric()
 for(j in 0:3){
    x<-direct(j,grid,rad)
    if(is.null(x))break
    L<-c(L,x)
 }
 if(length(L)<4)break
 dp<-max(abs(exp(L-lse(L))-exp(prev-lse(prev))))
 dl<-max(abs(L-prev))
 cat("FINE",q,"L",L,"P",exp(L-lse(L)),"log_change",L-prev,"maxima",dl,dp,"\n")
 if(q[1]>=26 && dl<1e-8)break
 prev<-L
}
kn_run2_assert_guard()
cat("END anomaly12Fine cpu",clock_n2(),"\n")
