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
# Supplemental terminal allocation logging only, after reassembly. No RNG here.
s6_original<-s6_run
s6_run<-function(B,...){
  V<-s6_original(B,...)
  w<-V$w
  lab<-c(2^(0:(B$n-1))%*%V$b)
  M<-rowsum(cbind(w,w*w,rep(1,length(w))),lab,reorder=FALSE)
  stopifnot(abs(sum(M[,1])-1)<1e-9)
  cat("ALLOC6",V$key,nrow(M),as.vector(rbind(as.numeric(rownames(M)),t(M))),"\n")
  # Recombine the conditional probabilities exactly for K=0,1,2,3+.
  r<-n4_resp(B,V$X,V$z)
  P<-rbind(rep(1,length(w)),matrix(0,3,length(w)))
  for(j in seq_len(B$n)){
    x<-r[j,];P<-rbind(P[1,]*(1-x),P[2,]*(1-x)+P[1,]*x,
                       P[3,]*(1-x)+P[2,]*x,P[4,]+P[3,]*x)
  }
  stopifnot(max(abs(colSums(P)-1))<1e-9)
  cat("RBK6",V$key,c(P%*%w),"\n")
  V
}
s6_depth<-function(B,U){
  t<-B$t;dt<-t$dt
  g<-U[B$V$g,,drop=FALSE];eta<-U[B$V$zeta,,drop=FALSE]
  net<-exp(g)*B$cfg[[4]]
  M<-eta+net*dt
  for(l in seq_along(t$edge_from)){
    i<-1L+t$edge_from[l];j<-1L+t$edge_to[l]
    a<-net[j,];b<-net[i,]
    gap<-sqrt(((a-b)*dt)^2+1e-12)
    phi<-(.5*a+.5*b)*dt+.5*gap+log(dt)+log(-expm1(-gap)/gap)
    y<-log(2)+t$edge_log_prob[l]+g[i,]+eta[i,]+phi
    x<-M[j,];M[j,]<-pmax(x,y)+log1p(exp(-abs(x-y)))
  }
  n2_rows(t(M))-net[t$reference+1L,]*dt
}
fixed_n6<-function(B,at,loc){
  C<-B$C;b<-C$b
  B$z<-zz;B$A<-lapply(at,function(v)n3_kernel(C,v));B$Q<-B$A[[1]];B$x<-B$Q$x
  B$P<-P<-crossprod(B$Q$U)
  B$block<-lapply(B$block,function(bl){
    i<-bl$i;list(i=i,U=chol(P[i,i,drop=FALSE]),A=solve(P[i,i,drop=FALSE],P[i,,drop=FALSE]))
  })
  B<-n4_pairs(B);B$mask<-n5_mask(B,B$A)
  cat("FIXEDFROZEN",B$key,loc,n1_hash(B$A),"\n")
  challenger<-n3_search(C,at[[1]],"D","C")
  union<-n3_join(c(at,challenger$modes))
  miss<-vapply(union,function(a)!any(vapply(at,function(v)n3_equal(v,a)[1]==1,TRUE)),TRUE)
  stopifnot(sum(miss)>0)
  lp<- -vapply(union,"[[",0,"L");lp<-lp-n2_lse(lp)
  cat("FIXEDUNION",B$key,loc,length(at),length(union),sum(miss),"\n")
  B<-s6_setup(B,2L,TRUE)
  active<-c(2L,3L,5L,6L,1L)
  for(n in c(256L,1024L,4096L,16384L)){
   ok<-logical(6)
   for(arm in active){
    tic<-clock_n2();P<-logical(4);E<-numeric(4)
    for(i in 1:4){
    V<-s6_run(B,arm,n,i,paste0("fixed",loc))
    X<-matrix(b$S$u0,length(b$u),n);X[-C$it,]<-V$X
    ld<-log(rgamma(n,sum(B$t$y1)))
    f<-s6_depth(B,V$X)
    ix<-unique(c(1:4,which.max(f),which.min(f),which.max(V$w)))
    oracle<-vapply(ix,function(j){
      v<-b$X;v[b$z]<-zz;v[b$u]<-X[,j]
      n2_lse(b$env$report(v)$log_intensity1)
    },0)
    gap<-max(abs(oracle-X[C$it,ix]-f[ix]))
    stopifnot(is.finite(gap),gap<1e-7)
    cat("DEPTH6",V$key,length(ix),gap,"\n")
    X[C$it,]<-ld-f
    J<-vapply(union,function(v){
      u<-X-v$u;v$half-.5*colSums(u*(v$H%*%u))
    },numeric(n))
    A<-sweep(J,2,lp,"+")
    R<-exp(A-n2_rows(A));R0<-exp(J-n2_rows(J))
    stopifnot(max(abs(rowSums(R)-1))<1e-7)
    w<-V$w;U<-w*R; mass<-colSums(U)
    ce<-min((mass^2/colSums(U^2))[mass>=.01])
    keep<-w*rowSums(R[,!miss,drop=FALSE])
    loss<-sum(mass[miss]); equal<-sum(w*rowSums(R0[,miss,drop=FALSE]))
    delta<-if(sum(keep)>0)apply(abs(matrix(n4_vec(w,V$F)-n4_vec(keep/sum(keep),V$F),5)),1,max) else rep(Inf,5)
    pass<-V$ess>=max(100,.05*n)&&V$top<=.01&&ce>=50
    P[i]<-pass&&loss<=.01;E[i]<-V$logE
    cat("FIXED6",V$key,V$seed,pass,V$logE,V$ess,V$top,V$anc[2],ce,loss,equal,delta,sum(w*(apply(R,1,max)<.5)),mass,"\n")
    }
    ok[arm]<-all(P)&&diff(range(E))<=.005
    cat("FIXTIME6",B$key,loc,arm,n,clock_n2()-tic,ok[arm],"\n")
   }
   if(n==4096L){
     if(!all(ok[c(2,6)]))break
     active<-active[ok[active]]
   }
  }
}
for(p in c(8L)){
  B<-n4_make(p,"B1");C<-B$C;a<-C$a
  Z<-n3_scales(C,list(a))$B[1:7,]
  A<-n3_discover(C,a)
  for(loc in 2:3){
    zz<-Z[loc,]
    dest<-n3_track(C,list(a),zz,paste0("carrier",loc))
    A<-n3_join(c(n3_track(C,A,zz,paste0("multi",loc)),n3_discover(C,dest[[1]])))
    fixed_n6(B,A,loc)
  }
}

kn_run2_assert_guard()
cat("END fixed32\n")
