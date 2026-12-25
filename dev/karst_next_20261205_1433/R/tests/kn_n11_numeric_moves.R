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
source("R/kn_n8_cdf.R")
source("R/kn_n8_path.R")
source("R/kn_n8_evidence.R")
options(digits=16,width=260)
source("R/kn_n8_pilot.R")
source("R/kn_n8_draw.R")
source("R/kn_n8_measure.R")
source("R/kn_n8_series.R")
source("R/kn_n9_partition.R")
source("R/kn_n9_kernel.R")
source("R/kn_n11_train.R")
source("R/kn_n11_move.R")
source("R/kn_n11_founder.R")
source("R/kn_n11_alloc.R")
kn_run2_assert_guard()
options(digits=16)
B <- e8_case(3L)
P <- readRDS("log/N11_20261216/train11/main_12_B1.rds")
set.seed(1477);n<-54L
V <- s6_start(B,n);J<-s6_k(V$b)+4*(n4_band(V$Z)-1)
d<-length(B$ix);D<-B$base[[1]];f<-s6_scale(B,V$Z)
sd <- sqrt(matrix(exp(2*V$Z[3,]),B$n,n,byrow=TRUE)+.35^2*V$b)
U <- rbind(D$U%*%sweep(V$X[B$ix,,drop=FALSE]/f,1,D$m,"-"),V$E/sd)
make <- function(u,ii){
 s <- sweep(solve(D$U,u[seq_len(d),,drop=FALSE]),1,D$m,"+")*f[,ii,drop=FALSE]
 e <- u[-seq_len(d),,drop=FALSE]*sd[,ii,drop=FALSE];x <- matrix(0,B$d,length(ii))
 x[B$ix,] <- s;x[B$V$g,] <- B$D%*%x[B$V$coef,,drop=FALSE]+e
 z <- V$Z[,ii,drop=FALSE]
 sig <- exp(matrix(z[3,],B$n,length(ii),byrow=TRUE))
 l<-dnorm(e,0,sig,log=TRUE)+log(.95);r<-dnorm(e,0,sqrt(sig^2+.35^2),log=TRUE)+log(.05)
 mx<-pmax(l,r);mix<-colSums(mx+log(exp(l-mx)+exp(r-mx)))
 ref <- colSums(dnorm(u[seq_len(d),,drop=FALSE],log=TRUE)-log(f[,ii,drop=FALSE]))+
   D$ld+colSums(dnorm(z,r_m,1.5,log=TRUE))-3*B$logbox
 list(x=x,L=.Call("n4_level",x,z,B$cfg)-mix-ref)
}
i0<-seq_len(n);orig<-make(U,i0)
maxE<-max(abs(orig$L-V$L));maxR<-0;rejs<-0L;mhRej<-0L
for(block in c(1L,5L,9L))for(kind in 1:2)for(t in c(0,.37,1)){
  seed<-5021L+block+kind*50L+round(t*8);set.seed(seed)
  W<-a11_move(B,V,t,P,J,block,kind,"independent")
  set.seed(seed);pick<-P$blocks[[block]];dim<-length(pick);std<-matrix(rnorm(dim*n),dim)
  old<-U[pick,,drop=FALSE];xwant<-V$X
  if(kind==1L){
    y0<-orig$L*t+log(runif(n));theta<-runif(n,0,2*pi);center<-rbind(theta-2*pi,theta);ix<-i0
    while(length(ix)){
       u<-U[,ix,drop=FALSE]
       for(k in seq_along(ix)){i<-ix[k]
          u[pick,k]<-Re((old[,i]-1i*std[,i])*exp(1i*theta[i]))
       }
       v<-make(u,ix);good<-t*v$L>=y0[ix]
       if(any(good))xwant[,ix[good]]<-v$x[,good,drop=FALSE]
       ix<-ix[!good];rejs<-rejs+length(ix)
       for(i in ix){j<-if(theta[i]<0)1L else 2L;center[j,i]<-theta[i]}
       theta[ix]<-runif(length(ix),center[1,ix],center[2,ix])
    }
  }else{
    u<-U
    for(i in i0){L<-t(P$geom[[J[i]]][[block]]);u[pick,i]<-old[,i]+1.45/sqrt(dim)*drop(L%*%std[,i])}
    Y<-make(u,i0)
    # Conditioned on the same scale, label, region and exterior, the physical
    # proposal has identical forward and reverse Gaussian densities.
    raw<-t*(Y$L-orig$L)+colSums(dnorm(u,log=TRUE)-dnorm(U,log=TRUE))
    ok<-log(runif(n))<pmin(0,raw);mhRej<-mhRej+sum(!ok)
    if(any(ok))xwant[,ok]<-Y$x[,ok,drop=FALSE]
  }
  err<-max(abs(xwant-W$X));maxR<-max(err,maxR)
  stopifnot(err<1e-8,identical(W$Z,V$Z),identical(W$b,V$b))
}
cat("MOVES corrected log tilt",maxE,"physical error",maxR,"slice bracket rejections",rejs,"MH rejections",mhRej,"decisions",18*n,"\n")
stopifnot(rejs>0,mhRej>0,maxE<1e-7)
# Simultaneous auxiliary label and innovation proposals, tested inside one
# parent with four monitored codes. The two independent proposal components
# require a product of density ratios in the physical state.
grid<-e8_grid(B);j<-which(grid$k==2 & grid$h==3)
ids<-2^c(0,4,7,11);row<-list(code=-1L,J=j,k=2L,h=3L)
layout<-list(keys=rep(list(numeric()),16),targets=rep(list(numeric()),16))
layout$targets[[j]]<-ids;n<-384L;cg<-0;support<-integer()
for(aux in c(FALSE,TRUE))for(rank in 1:2){
 set.seed(22391+rank);Z<-c11_start(B,P,n,row,layout,rank,aux)
 code<-p9_code(Z$V$b);stopifnot(all(s6_k(Z$V$b)==2),all(n4_band(Z$V$Z)==3))
 U<-t(Z$V$E[which(B$obs),]/s6_sd(Z$V$Z,Z$V$b)[which(B$obs),])
 norm<-apply(U,1,function(x){means<-rbind(0*diag(3)[1,],1.5*diag(3),-1.5*diag(3))
   pr<-apply(means,1,function(m)prod(dnorm(x,m)))
   pr[1]/(sum(pr[-1])/12+pr[1]/2)})
 refLabel<-1/B$n
 qL<-if(rank==1)rep(refLabel,n) else .5*refLabel+.5*(code%in%ids)/length(ids)
 ratio<-refLabel/qL*if(aux)norm else 1
 cg<-max(cg,abs(log(ratio)-Z$logratio),abs(exp(Z$l+Z$lw)*n-ratio))
 support<-union(support,unique(code))
}
cat("COMBINED corrections",cg,"full-support singleton patterns observed",length(support),"\n")
stopifnot(cg<1e-10,length(support)==B$n)
kn_run2_assert_guard()
