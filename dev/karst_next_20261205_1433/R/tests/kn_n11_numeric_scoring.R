source("R/tests/kn_n11_dense_init.R")
source("R/kn_n11_dense_pilot.R")
source("R/kn_n11_dense_screen.R")
source("R/kn_n11_dense_score.R")
kn_run2_assert_guard()
options(digits=16)
ref<-read.delim("log/N11_20261216/numericTruth/reference.tsv")
err<-shape<-0;flags<-integer(3)
for(a in d11_cases()){
 # Derive Gaussian moments after each exact label from the original physical
 # covariance. Epistemic region masses are replaced before CDF inversion.
 p<-c(.03,.45,.27,.25);n<-a$nc
 dv<-.05^2*kronecker(diag(2),matrix(c(1,a$rho,a$rho,1),2))
 m<-v<-matrix(0,n,a$d)
 for(i in 1:n){
   prior<-diag(a$sigma^2+.35^2*a$bits[i,]);V<-solve(solve(prior)+solve(dv))
   m[i,]<-V%*%solve(dv,a$y);v[i,]<-diag(V)
 }
 input<-ref[ref$id==a$id&ref$t==1&ref$K==-1,];w0<-as.numeric(input[paste0("c",0:15)])
 ef<-numeric(4*8)
 for(r in 1:4){
   w<-w0*exp(sin(seq_len(n)*r*.9));w<-w/sum(w)
   parent<-tapply(w,a$K,sum)
   p1<-w*p[a$K+1]/as.numeric(parent[a$K+1])
   obs<-d11_fixed(a,list(P=as.numeric(parent),A=w),p,d10_kernel(a))
   independent<-unlist(lapply(c(.025,.975),function(prob)sapply(1:a$d,function(j){
      lo<-min(m[,j]-10*sqrt(v[,j]));hi<-max(m[,j]+10*sqrt(v[,j]))
      expm1(uniroot(function(y)sum(p1*pnorm(y,m[,j],sqrt(v[,j])))-prob,c(lo,hi),tol=1e-14)$root)
   })))
   ef[(r-1)*8+1:8]<-obs;err<-max(err,abs(independent-obs))
 }
 shape<-max(shape,d11_range(matrix(ef,4,byrow=TRUE)))
 # Construct exact threshold and just-below-threshold cases in all streams.
 eff<-matrix(rep(c(50,49,44,65,32,51,10,75),8),4,n)
 out<-matrix(rep(c(49.999,39.2,35.19,50,51,10,8,60,52,39.199,49,49,30,51,7.999,60),4),4,n)
 keep<-seq_len(n)%%3!=0
 direct<-numeric(3)
 for(j in which(keep))for(r in 1:4){
   if(eff[r,j]>=50&&out[r,j]<50)direct[1]<-direct[1]+1
   if(eff[r,j]<50&&out[r,j]<.8*eff[r,j])direct[2]<-direct[2]+1
   if(eff[r,j]<50&&out[r,j]>=50)direct[3]<-direct[3]+1
 }
 stopifnot(all(d11_loss(list(ce=out),list(ce=eff),keep,a$id,0,1)==direct))
 flags<-flags+direct
}
cat("SCORING max fixed-mass endpoint",err,"positive fixed-mass shape range",shape,"paired loss,weak,improve",flags,"\n")
stopifnot(err<1e-8,shape>.01,min(flags)>0)
kn_run2_assert_guard()
