source("R/kn_boot_guard.R")
source("log/N1_20261215/independent/init.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
kn_run2_assert_guard()
options(digits=12,width=220)
cat("R3 scalar and conditional validation",R.version.string,"\n")
mix<-function(x,z) -.5*((x-sum(z)/3)/.5)^2
z<-rep(-4,3); a<-c(.25,0,0); b<-c(0,.25,0)
mixed<-(mix(-4,z+a+b)-mix(-4,z+a)-mix(-4,z+b)+mix(-4,z))/.25^2
stopifnot(abs(mixed+4/9)<1e-12)
cat("T6 mixed log derivative",mixed,"reject fixed-x factorization\n")
for(n in c(20L,32L,48L,64L)) {
  rr<-r_t6(n)
  cat("T6 order",n,"logError",tail(rr,1),"change",if(n==20)NA else max(abs(rr-prev)),"\n")
  prev<-rr
}
print(matrix(rr[4:27],nrow=3,byrow=TRUE))
stopifnot(tail(rr,1)<1e-9)
cat("T9A adaptive normal factors\n")
z0<-r_cond(0)
print(z0)
t<-system.time(tables<-lapply(2:3,r_tab))
print(t)
for(tab in tables) {
  cat("Table",tab$n,"knots",tab$knots,"checked",tab$checked,"maximum absolute log error",tab$max_error,"\n")
  stopifnot(tab$max_error<1e-7)
}
for(n in c(32L,48L,64L,80L)) {
  tr<-system.time(v<-r_xyz(n))
  cat("T9 direct 3D",n,"CPU",sum(tr[1:2]),"fixed error",abs(v[1]-z0),
    "change",if(n==32L) NA else max(abs(v-old)),"\n")
  print(v)
  old<-v
}
stopifnot(abs(v[1]-z0)<1e-7)
# Deterministic integration in x with scalar conditional integration in z.
# Split panels, including near rapid changes. Reconstruct scale means from z | x.
compare<-function(n,tabs) {
  g<-r_rule(96)
  cut<-c(-12,-4,-2,-1,0,1,2,4,12)
  q<-lapply(seq_len(length(cut)-1),function(i)r_rule(n,cut[i],cut[i+1]))
  x<-unlist(lapply(q,"[[","z")); dx<-unlist(lapply(q,"[[","w"))
  y<-r_cond(x,tabs)+dnorm(x,log=TRUE)
  w<-r_gauss_weights(log(dx)+y)
  means<-vapply(r_t9,function(r)sum(w$w*vapply(r_Q(r,x),function(Q)r_zbar(r,Q,g),0)),0)
  out<-c(w$logF,sum(w$w*x),sum(w$w*(x-sum(w$w*x))^2),sum(w$w[x>0]),means)
  c(out,gap=max(abs(out-unname(v[c(2:5,12:14)]))))
}
for(n in c(12L,20L,32L))for(btab in 0:1) {
  t<-system.time(y<-compare(n,if(btab)tables else NULL))
  cat("T9 restored",n,"table",btab,"CPU",sum(t[1:2]),"logF/mean/var/p/zmeans/maxerr",y,"\n")
}
stopifnot(tail(y,1)<1e-7, abs(v[4]-sum(v[8:11]))<1e-10)
# Shared latent integration, independent stratified normal and t proposals.
# Full density over x. Nested shifted base-2 sequences. Direct group 4 quadrature.
r_batch4<-function(x,g){
  r<-r_t9[[3]];q<-r_Q(r,x)
  v<-r_norm(g$z,length(r),0)+log(g$w)
  t<-exp(-2*g$z)*.5
  unlist(lapply(split(q,ceiling(seq_along(q)/512)),function(b){
    a<-v-outer(t,b)
    c0<-apply(a,2,max)
    c0+log(colSums(exp(sweep(a,2,c0))))
  }),use.names=FALSE)
}
xx<-seq(-10,10,length.out=101)
for(n in c(48,72,96)) {
  g<-r_rule(n)
  gap<-max(abs(r_batch4(xx,g)-vapply(r_Q(r_t9[[3]],xx),function(q)r_direct(4,q),0)))
  cat("T9 direct residual",n,"gap",gap,"\n")
}
stopifnot(gap<1e-7)
seq2<-0
for(i in 1:14)seq2<-c(seq2,seq2+2^(-i))
# Compare Q2 across independent random shifts. Conditional z means checked separately above.
out<-list()
for(kind in 1:2)for(j in 1:4) {
  seed<-km_seed(paste("N2R","T9",kind,j,sep="|"));set.seed(seed)
  u<-(seq2+runif(1))%%1
  x<-if(kind==1) qnorm(u) else qt(u,df=7)
  q<-if(kind==1) dnorm(x,log=TRUE) else dt(x,7,log=TRUE)
  lw<-dnorm(x,log=TRUE)-q+r_prior(r_m)+tables[[1]]$f(r_Q(r_t9[[1]],x))+
      tables[[2]]$f(r_Q(r_t9[[2]],x))+r_batch4(x,g)
  for(n in c(256L,1024L,4096L,16384L)){
    a<-r_gauss_weights(lw[1:n])
    s<-c(a$logF-log(n),r_vector(a$w,x[1:n]))
    out[[length(out)+1L]]<-c(n,kind,j,seed,1/sum(a$w^2),max(a$w),s)
  }
}
dd<-do.call(rbind,out)
print(dd)
for(n in sort(unique(dd[,1]))) {
  sub<-dd[dd[,1]==n,]
  err<-sweep(sub[,7:12],2,v[2:7])
  cat("T9 shared n",n,"min ESS",min(sub[,5]),"maxw",max(sub[,6]),"worst abs err",apply(abs(err),2,max),
    "range",apply(err,2,function(a)diff(range(a))),"\n")
}
cat("R3 conditional checks complete\n")
kn_run2_assert_guard()
