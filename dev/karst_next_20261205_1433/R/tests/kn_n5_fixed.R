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
# At a fixed scale triplet both q0 and the target are densities in the
# latent coordinates only. Include the original z priors in log evidence.
n4_z<-function(n)matrix(zz,3,n)
n4_logq<-function(B,x,z)B$Q$ld-.5*B$d*log(2*pi)-.5*colSums((B$Q$U%*%(x-B$x))^2)
fixed_n5<-function(B,at,loc){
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
  for(arm in 4:5)for(i in 1:4){
    n<-4096L;V<-n5_smc(B,n,arm,i,paste0("fixed",loc))
    X<-matrix(b$S$u0,length(b$u),n);X[-C$it,]<-V$X
    ld<-log(rgamma(n,sum(B$t$y1)))
    X[C$it,]<-X[C$it,]+ld-vapply(seq_len(n),function(j){
      v<-b$X;v[b$z]<-zz;v[b$u]<-X[,j]
      n2_lse(b$env$report(v)$log_intensity1)
    },0)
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
    pass<-V$ess>=.05*n&&V$top<=.01&&ce>=50
    cat("FIXED5",V$key,V$seed,pass,V$logE,V$ess,V$top,V$anc[2],ce,loss,equal,delta,sum(w*(apply(R,1,max)<.5)),mass,"\n")
  }
}
for(p in c(3L,8L)){
  B<-n4_make(p,"B1");C<-B$C;a<-C$a
  Z<-n3_scales(C,list(a))$B[1:7,]
  A<-n3_discover(C,a)
  for(loc in 2:3){
    zz<-Z[loc,]
    dest<-n3_track(C,list(a),zz,paste0("carrier",loc))
    A<-n3_join(c(n3_track(C,A,zz,paste0("multi",loc)),n3_discover(C,dest[[1]])))
    fixed_n5(B,A,loc)
  }
}
kn_run2_assert_guard()
cat("END FIXED\n")

