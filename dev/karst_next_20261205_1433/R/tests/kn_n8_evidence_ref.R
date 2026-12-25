source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
source("R/kn_n8_evidence.R")
options(digits=15,width=250)
stopifnot(nzchar(Sys.getenv("KN8_DIR")),!length(commandArgs(TRUE)))
mass<-log(.071)
grid<-c(0,.1,.25,.5,.75,.90,.95,.99,1)
t<-z8_grid(grid)
stopifnot(identical(t[seq.int(1L,length(t),2L)],grid))
q<-c(.05,.2,.4,.35)
l<-c(-6,-1.5,.5,2.1)
truth<-mass+log(vapply(t,function(u)sum(q*exp(l*u)),0))
make<-function(u,flip=FALSE) {
 p<-q*exp(l*u);p<-p/sum(p)
 if(flip)return(list(L=c(rev(l),l),w=c(.37*rev(p),.63*p)))
 list(L=c(l,1e6),w=c(p,0))
}
A<-lapply(t,make);B<-lapply(t,make,TRUE)
for(shift in list(NULL,0,900,-900,c(-800,800))){
 h<-if(is.null(shift))NULL else diff(truth)+shift
 z<-z8_evidence(t,A,B,mass,h,coarse=grid)
 e<-max(abs(c(z$forward-truth,z$bridge-truth,z$reverse-truth)))
 cat("FINITE",if(is.null(h))"free" else shift,"max",e,"summary",z$summary,"\n")
 stopifnot(e<1e-11,z$valid,is.finite(z$gap),abs(sum(z$steps$ti_gap,na.rm=TRUE)-z$gap)<1e-11,
    abs(sum(z$nodes$mean*z$nodes$ti_weight)+mass-z$ti[length(t)])<1e-11,
    max(z$steps$overlap)<=1+1e-12,all(z$steps$ess_a>=1-1e-12),
    all(z$steps$ess_b>=1-1e-12),length(z$summary)==12)
}
# Adding a common log tilt translates every cumulative estimate by t times that constant.
add<-function(v){v$L<-v$L+1234;v}
d<-z8_evidence(t,lapply(A,add),lapply(B,add),mass)
stopifnot(max(abs(d$bridge-truth-t*1234))<1e-10,abs(z$gap-d$gap)<1e-10)
const<-function(h)list(L=h,w=1)
bad<-z8_evidence(c(0,1),replicate(2,const(-2000),FALSE),replicate(2,const(2000),FALSE),0)
cat("SEPARATED",bad$summary,"log overlap",bad$steps$log_overlap,"\n")
stopifnot(!bad$valid,bad$steps$overlap==0,is.finite(bad$steps$log_overlap),is.na(bad$gap))
fail<-function(expr)inherits(try(force(expr),silent=TRUE),"try-error")
stopifnot(fail(z8_evidence(t[-1],A,B,mass)),fail(z8_evidence(t,A,B,mass,pilot=1)),
          fail(z8_node(list(L=c(1,2),w=c(.5,.3)))),fail(z8_node(list(L=c(1,2),w=c(1.1,-.1)))),
          fail(z8_node(list(L=c(1,Inf),w=c(1,0)))))
# Exact expectations isolate TI mesh error without sampling. Under a unit normal
# prior L=1-k X^2/2, so the power posterior has variance 1/(1+k t).
# Single-node means are synthetic TI inputs only. Other ratios are not scored.
for(k in c(1e3,1e6)){
 ref<-mass+1-log1p(k)/2
 err<-Inf
 for(level in 1:10){
    a<-z8_grid(grid,level)
    v<-lapply(1-k/(2*(1+k*a)),const)
    g<-z8_evidence(a,v,v,mass)
    fine<-tail(g$ti,1);coarse<-tail(g$ti_coarse,1)
    e<-abs(fine-ref)
    uniform<-seq(0,1,length.out=length(a))
    m<-1-k/(2*(1+k*uniform))
    u<-mass+sum(diff(uniform)*(m[-1]+m[-length(m)])/2)
    cat("TI_NORMAL",k,level,length(a),"actual",e,"coarse",abs(coarse-ref),
        "fine_minus_coarse",g$gap,"uniform",abs(u-ref),"\n")
    stopifnot(e<err,abs(fine-coarse-g$gap)<1e-11)
    err<-e
 }
 stopifnot(err<.005,abs(g$gap)<.005)
}
# A finite model with two levels tests a sharp t=0 layer jointly with the
# bounded ratio. A reverse exponential average can lose underflowed support.
for(level in c(1L,3L,5L,7L,9L,10L)){
 a<-z8_grid(grid,level);k<-1e5
 v<-lapply(a,function(u){p<-c(.3,.7*exp(-k*u));list(L=c(0,-k),w=p/sum(p))})
 z<-z8_evidence(a,v,v,mass)
 ref<-mass+log(.3+.7*exp(-k*a))
 cat("TI_ATOMS",level,max(abs(z$bridge-ref)),max(abs(z$forward-ref)),
     tail(z$ti-ref,1),z$gap,min(z$steps$overlap),"\n")
 stopifnot(max(abs(z$bridge-ref))<1e-9,max(abs(z$forward-ref))<1e-9)
}
stopifnot(abs(z$gap)<.005,abs(tail(z$ti-ref,1))<.005)
kn_run2_assert_guard()
cat("END evidence reference\n")
