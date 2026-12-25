source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n9_evidence.R")
kn_run2_assert_guard()
options(digits=16)
M<-function(x)mpfr(x,192L)
lse<-function(x){u<-max(x);u+log(sum(exp(x-u)))}
meanexp<-function(x)lse(x)-log(M(length(x)))
nperm<-function(x,nc,offset,seed){
 # Each chain represents the prescribed atom histogram. Batch dimensions and
 # ordering differ; the exact empirical means still equal the target integral.
 set.seed(seed)
 do.call(cbind,lapply(seq_len(nc),function(i)sample(rep(x,offset),length(x)*offset,replace=FALSE)))
}
t<-seq(0,1,length.out=5);ratio<-c(1L,2L,3L);init<-c(2L,7L,1L)
E<-4*log(ratio)-31.7
A<-B<-list()
for(i in seq_along(t)){
 mass<-init*ratio^(i-1L)
 pop<-rep(E,mass)
 A[[i]]<-nperm(pop,4L,3L,170L+i);B[[i]]<-nperm(pop,3L,5L,210L+i)
}
run<-function(offset,p0) {
 a<-lapply(A,function(x)x+offset);b<-lapply(B,function(x)x+offset)
 res<-z9_est(t,a,b,log(p0))
 Z<-do.call(c,lapply(t,function(tt)sum(M(init)/sum(init)*exp(M(tt)*M(E+offset)))))
 truth<-as.numeric(log(M(p0)*Z))
 stopifnot(res$valid)
 fd<-vapply(seq_len(length(t)-1),function(i)as.numeric(meanexp(M(c(a[[i]]))*(t[i+1]-t[i]))),0)
 rv<-vapply(seq_len(length(t)-1),function(i)-as.numeric(meanexp(-M(c(b[[i+1]]))*(t[i+1]-t[i]))),0)
 # Direct integral of the overlap at the exact ratio, using both arrays.
 ov<-vapply(seq_along(fd),function(i){
  dx<-M(diff(t)[i])*M(c(a[[i]]));dy<-M(diff(t)[i])*M(c(b[[i+1]]))
  v<-log(Z[i+1]/Z[i]);as.numeric(mean(1/(1+exp(v-dx)))+mean(1/(1+exp(dy-v))))
 },0)
 d<-max(abs(c(res$logZ-tail(truth,1),res$bridge-tail(truth,1),res$reverse-tail(truth,1),
       res$edges$forward-fd,res$edges$reverse-rv,res$edges$bridge-diff(truth),res$edges$overlap-ov)))
 # TI integrates the node means. This identity is distinct from its grid error.
 der<-vapply(t,function(tt){
  wt<-M(init)*exp(M(tt)*M(E+offset))
  as.numeric(sum(wt*M(E+offset))/sum(wt))
 },0)
 ti<-log(p0)+sum(diff(t)*(head(der,-1)+tail(der,-1))/2)
 stopifnot(abs(res$TI-ti)<1e-8,d<1e-8)
 cat("STONE_EXACT",offset,p0,"max",d,"TI quadrature error",ti-tail(truth,1),"\n")
}
for(offset in c(0,1000,-1000))for(q in c(.0007,.72))run(offset,q)
# The integral of independent N(t*sigma^2,sigma) node means is known.
g<-c(0,.0001,.001,.01,.1,.25,.5,.75,.9,.95,.99,1)
v<-.64;ct<-4.3
standard<-qnorm(((1:1024)-.5)/1024)
generate<-function(tt,rev=FALSE){q<-if(rev)-standard else standard
 cbind(tt*v+q*sqrt(v)+ct,tt*v+rev(q)*sqrt(v)+ct)}
ga<-lapply(g,generate);gb<-lapply(g,generate,rev=TRUE)
fit<-z9_est(g,ga,gb,log(.21))
target<-log(.21)+ct+v/2
stopifnot(abs(fit$TI-target)<1e-10,abs(fit$logZ-target)<.001)
cat("GAUSSIAN logZ bias",fit$logZ-target,"TI bias",fit$TI-target,"\n")
A0<-rep(list(matrix(-2000,12,3)),2);B0<-rep(list(matrix(2000,16,2)),2)
sep<-z9_est(c(0,1),A0,B0)
stopifnot(!sep$valid,sep$overlap==0,abs(sep$bridge)<1e-8)
cat("SEPARATED bridge",sep$bridge,"overlap",sep$overlap,"valid",sep$valid,"\n")
stuck<-lapply(A,function(x)matrix(rep(seq(-3,3,length.out=4),each=nrow(x)),ncol=4))
zz<-z9_est(t,stuck,stuck)
stopifnot(!zz$mixed)
cat("STUCK mixed",zz$mixed,"max_rhat",zz$max_rhat,"\n")
for(n in c(1L,5L,13L)){
 refined<-z9_refine(g,rep_len(c(.2,2,80,400),length(g)),n)
 stopifnot(length(refined)==length(g)+n,all(diff(refined)>0),all(g%in%refined))
}
kn_run2_assert_guard()
