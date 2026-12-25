# Keep explicit label masses by count and scale. Report a second, unrestricted
# conditional responsibility estimate only after full recombination.
s6_stat<-function(B,V){
  w<-V$w;h<-n4_band(V$z);k<-s6_k(V$b)
  H<-sapply(1:4,function(j)h==j)
  K<-sapply(1:4,function(j)k==j)
  J<-outer(k+4*(h-1),1:16,"==")
  A<-cbind(K,H,J,t(V$b),t(!V$b))
  T<-w*A;p<-colSums(T)
  ce<-min((p^2/colSums(T*T))[p>=.01])
  R<-n4_resp(B,V$X,V$z)
  r<-c(R%*%w)
  stopifnot(max(abs(c(sum(p[1:4]),sum(p[5:8]),sum(p[9:24]))-1))<1e-7)
  list(stat=c(V$logE,1/sum(w*w),max(w),n4_ancestral(w,V$id),ce,p[1:(24+B$n)],r),F=n4_vec(w,V$F))
}
s6_joint<-function(B,a,n,phase="main",rb=TRUE){
  start<-clock_n2()
  D<-lapply(1:4,function(i)s6_run(B,a,n,i,phase))
  W<-n4_pool(D);W$b<-do.call(cbind,lapply(D,"[[","b"))
  U<-lapply(c(D,list(W)),function(v)s6_stat(B,v))
  M<-do.call(cbind,lapply(U,"[[","stat"))
  raw<-do.call(cbind,lapply(U,"[[","F"))
  draw<-clock_n2()-start
  cost<-0;F<-raw
  if(rb){
    Q<-n5_join(B,D)
    F<-Q$M;cost<-Q$cpu
  }
  for(i in 1:5){
    cat("EST6",phase,B$key,a,n,i,M[,i],F[,i],"\n")
    cat("EMP6",phase,B$key,a,n,i,raw[,i],"\n")
  }
  cat("PRICE6",phase,B$key,a,n,draw,cost,rb,n1_hash(list(W$X,W$b,W$z,W$w)),"\n")
  list(M=M,F=F,cost=draw+cost)
}
s6_health<-function(z,prev,ref,n){
  v<-rbind(z$M[c(1,7:nrow(z$M)),],z$F[which(seq_len(15)%%5!=2),])
  delta<-apply(v[,1:4],1,function(y)diff(range(y)))
  if(!is.null(prev))delta<-pmax(delta,abs(v[,5]-prev))
  r<-rbind(ref$M[c(1,7:nrow(ref$M)),],ref$F[which(seq_len(15)%%5!=2),])
  delta<-pmax(delta,abs(v[,5]-r[,5]))
  ok<-all(z$M[2,1:4]>=max(100,.05*n)&z$M[3,1:4]<=.01&z$M[6,1:4]>=50)
  list(pass=ok&&delta[1]<=.005&&max(delta[-1])<=.01,last=v[,5],errors=c(delta[1],max(delta[-1])))
}
s6_main<-function(B){
  t0<-clock_n2();B<-s6_setup(n4_pairs(n4_search(B,FALSE)))
  cat("SETUP6",B$key,B$total+clock_n2()-t0,"\n")
  active<-c(2L,4L,5L,6L,1L,3L)
  old<-vector("list",6L)
  for(n in c(256L,1024L,4096L,16384L)){
    U<-vector("list",6L);ok<-rep(FALSE,6)
    for(a in active)U[[a]]<-s6_joint(B,a,n)
    for(a in active){
      ref<-if(a==6)2 else 6
      d<-s6_health(U[[a]],old[[a]],U[[ref]],n)
      ok[a]<-d$pass;old[[a]]<-d$last
      cat("GATE6",B$key,a,n,ok[a],d$errors,"\n")
    }
    if(n==4096L){
      if(!all(ok[c(2,6)]))break
      active<-active[ok[active]]
    }
  }
}
