source("R/kn_boot_guard.R")
source("R/tests/kn_n7_ancestor.R")
kn_run2_assert_guard()
options(digits=16)
M<-function(x)Rmpfr::mpfr(x,160L)
w<-V$w
keep<-colSums(V$b)==0
idx<-V$id[keep];wk<-M(w[keep]);wk<-wk/sum(wk)
founders<-do.call(c,lapply(unique(idx),function(i)sum(wk[idx==i])))
single<-1/sum(wk^2);found<-1/sum(founders^2)
cat("HISTORICAL_K0",length(wk),length(founders),as.numeric(single),as.numeric(found),
     as.numeric(max(founders)),as.numeric(sum(M(w[keep]))),"\n")
stopifnot(abs(as.numeric(single)-255.90)<.015,abs(as.numeric(found)-1.067)<.001)
# The shifted quadrature nodes are in branch-standardized u. The density in
# du is the standard normal with the branch Bernoulli probability.
one <- function(n,extent){
 i<-1:(n-1);J<-matrix(0,n,n);J[cbind(i,i+1)]<-i/sqrt(4*i*i-1)
 g<-eigen(J+t(J),symmetric=TRUE)
 half<-c(0,.025,.05,.1,.2,.35,.5,.75,1,1.5,2,3,5,8,extent)
 cuts<-sort(unique(c(-half,half)))
 x<-w<-numeric()
 for(k in 1:(length(cuts)-1)){
  delta<-diff(cuts)[k]/2;u<-cuts[k]+delta*(1+g$values)
  x<-c(x,u);w<-c(w,log(2*delta*g$vectors[1,]^2)+dnorm(u,log=TRUE))
 }
 list(x=x,w=w)
}
pairInt<-function(B,x,z,N,rad){
 loc<-c(1L,B$pair[1]);whole<-B$V$g[loc]
 trend<-c(B$D%*%x[B$V$coef]);e<-x[B$V$g]-trend
 s<-exp(z[3]);sc<-c(s,sqrt(.35^2+s^2));q<-one(N,rad)
 pk<-log(c(.95,.05));u<-q$x
 # Demonstrate agreement with the original TMB tape at the fixed exterior.
 bb<-B$C$b;f<-bb$X;f[bb$u[-B$C$it]]<-x;f[bb$z]<-z
 a<-bb$env$report(f)$log_intensity1; total<-sum(B$t$y1)
 f[bb$u[B$C$it]]<-f[bb$u[B$C$it]]+log(total)-max(a)-log(sum(exp(a-max(a))))
 lp<--bb$env$f(f,order=0L)-total*log(total)+total+lgamma(total)
 n<-M(e)/M(s);b<-M(e)/M(sc[2])
 mix<-sum(log(M(".95")/M(s)*exp(-n^2/2)+M(".05")/M(sc[2])*exp(-b^2/2))-
     log(2*Rmpfr::Const("pi",160L))/2)
 anchor<-.Call("n4_level",matrix(x),matrix(z),B$cfgH)
 stopifnot(abs((lp-as.numeric(mix))-anchor)/max(1,abs(anchor))<1e-7)
 evaluate<-function(a,b=NULL){
  lt<-if(is.null(b))q$w+pk[a] else c(outer(q$w,q$w,"+"))+pk[a]+pk[b]
  d<-if(is.null(b))length(u) else length(u)^2
  out<-numeric(d)
  for(first in seq.int(1,d,by=512)){
   ix<-first:min(d,first+511L);X<-matrix(x,length(x),length(ix))
   X[whole[1],]<-trend[loc[1]]+sc[a]*u[(ix-1)%%length(u)+1]
   if(!is.null(b))X[whole[2],]<-trend[loc[2]]+sc[b]*u[(ix-1)%/%length(u)+1]
   out[ix]<-.Call("n4_level",X,matrix(z,3,length(ix)),B$cfgH)+lt[ix]
  }
  hi<-max(out);hi+log(sum(exp(out-hi)))
 }
 norm<-function(l){v<-exp(M(l)-max(M(l)));v/sum(v)}
 a<-norm(vapply(1:2,evaluate,0)); b<-norm(vapply(0:3,function(k)evaluate(1+k%%2,1+k%/%2),0))
 lr<-log(M(".05")/M(".95")*M(s)/M(sc[2]))+(n^2-(M(e)/M(sc[2]))^2)/2
 narrow<-exp(-(lr+abs(lr))/2)/(1+exp(-abs(lr)))
 c(d1_i=as.numeric(a[2]),d1_K0=as.numeric(a[1]*prod(narrow[-loc[1]])),
   d2_i=as.numeric(b[2]+b[4]),d2_j=as.numeric(b[3]+b[4]),d2_11=as.numeric(b[4]),
   d2_K0=as.numeric(b[1]*prod(narrow[-loc])))
}
for(s in c(exp(B$z[3]),.0001,.1)){
 z<-B$z;z[3]<-log(s)
 # Arrays in B use the N4 physical parameter order.
 coarse<-pairInt(B,B$x,z,14L,12)
 fine<-pairInt(B,B$x,z,22L,16)
 gap<-max(abs(coarse-fine))
 cat("LOCAL_TRUTH",s,"p",fine,"refinement",gap,"\n")
 stopifnot(gap<1e-7)
}
kn_run2_assert_guard()
