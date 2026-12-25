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
# Common-draw replay. Use the frozen N3 allocation and N4 physical evaluator.
# Fixed-location challenge. Full coordinates including restored conditional depth.
# Do not mix conditional probabilities at different z without evidence weights.
fixed_c<-function(C,all,id){
  b<-C$b
  add<-n3_search(C,all[[1]],"D","C")
  union<-n3_join(c(all,add$modes))
  miss<-vapply(union,function(a)!any(vapply(all,function(v)n3_equal(v,a)[1]==1,TRUE)),TRUE)
  cat("CUNION",b$key,id,length(all),length(union),sum(miss),"\n")
  if(!any(miss))return(invisible(NULL))
  Q<-lapply(union,function(a)n3_kernel(C,a))
  logP<- -vapply(union,"[[",0,"L")
  logP<-logP-n2_lse(logP)
  P<-exp(logP); q<-.75*P+.25/length(P)
  t<-b$S$rb$tmb_data
  z<-all[[1]]$z
  Y<-sum(t$y1)
  S<-b$S
  a<-C$it
  old<-0L
  Save<-vector("list",8)
  for(n in c(256L,1024L,4096L)){
    check<-numeric()
    for(i in 8L){
      m<-n-old
      seed<-km_seed(n3_key(b,"challenge",id,n,i))
      draw<-n3_draw(Q,q,m,seed,i>4)
      X<-matrix(S$u0,length(b$u),m)
      X[-a,]<-draw$X
      ld<-log(rgamma(m,Y))
      L<-vapply(1:m,function(j){
        x<-b$X; x[b$z]<-z; x[b$u]<-X[,j]
        A<-b$env$report(x)$log_intensity1
        la<-n2_lse(A)
        X[a,j]<<-X[a,j]+ld[j]-la
        x[b$u[a]]<-X[a,j]
        if(min(A-la+ld[j])< -650)return(n3_exact_level(C,x))
        -as.numeric(b$env$f(x,order=0L))-Y*ld[j]+exp(ld[j])+lgamma(Y)
      },0)
      stopifnot(all(is.finite(L)))
      native<-L
      L<-n4_level(B,draw$X,matrix(z,3,m))
      deltaL<-max(abs(L-native)/pmax(1,abs(native)))
      deltaF<-max(abs(n4_fx(B,draw$X)-n2_relative_draws(t(X[S$names=="g",]),t$log_self,seq_len(S$n)<=t$n_major,rowSums(S$y))[,rowSums(S$y)>0,drop=FALSE]))
      stopifnot(deltaL<1e-7,deltaF<1e-7)
      cat("MATCH4",B$key,id,n,deltaL,max(abs(L-native)),deltaF,"\n")
      J<-vapply(union,function(v){
         u<-X-v$u
         v$half-.5*colSums(u*(v$H%*%u))
      },numeric(m))
      A<-sweep(J,2,logP,"+")
      R<-exp(A-n2_rows(A)); R0<-exp(J-n2_rows(J))
      stopifnot(max(abs(rowSums(R)-1))<1e-7)
      F<-n2_relative_draws(t(X[S$names=="g",]),t$log_self,seq_len(S$n)<=S$n_major,rowSums(S$y))
      F<-F[,rowSums(S$y)>0,drop=FALSE]
      W<-cbind(L-draw$q,rowSums(R[,miss,drop=FALSE]),rowSums(R0[,miss,drop=FALSE]),F,R)
      Save[[i]]<-W<-rbind(Save[[i]],W)
      w<-r_gauss_weights(W[,1])
      wt<-w$w
      lost<-sum(wt*W[,2])
      obs<-seq_len(ncol(F))+3L
      emp<-function(x)apply(W[,obs,drop=FALSE],2,function(v)r_vector(x,v))
      covered<-rowSums(W[,max(obs)+which(!miss),drop=FALSE])
      stopifnot(max(abs(covered+W[,2]-1))<1e-7)
      delta<-if(sum(wt*covered)>0)apply(abs(emp(wt)-emp(n2_mass(wt*covered))),1,max) else rep(Inf,5)
      cp<-wt*W[,-seq_len(max(obs)),drop=FALSE]
      mass<-colSums(cp)
      ce<-min((mass^2/colSums(cp^2))[mass>=.01])
      good<-1/sum(wt^2)>=max(100,n*.05)&&max(wt)<=.01&&ce>=50
      cat("CLOSS",S$n,id,n,i,seed,good,1/sum(wt^2),max(wt),ce,lost,sum(wt*W[,3]),delta,w$logF-log(n),"\n")
      check<-c(check,good)
    }
    old<-n
    if(n==4096L&&!all(check))break
  }
}
for(p in c(3L,8L)){
  B<-n4_make(p,"B1");C<-B$C
  Z<-n3_scales(C,list(C$a))$B[1:7,]
  many<-list(n3_discover(C,C$a))
  for(i in 2:3){
    s<-n3_track(C,list(C$a),Z[i,],paste0("single",i))
    u<-n3_track(C,many[[i-1L]],Z[i,],paste0("multi",i))
    many[[i]]<-n3_join(c(u,n3_discover(C,s[[1]])))
  }
  cat("CINPUT",p,lengths(many),"\n")
  for(i in 2:3)fixed_c(C,many[[i]],i)
}
kn_run2_assert_guard()
cat("END CHALLENGE\n")
