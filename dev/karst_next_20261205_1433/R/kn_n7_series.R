# Worker roles are computational lanes under the common N7 lock.
s7_lane<-function(){
 a<-as.integer(Sys.getenv("KN7_LANE"))
 stopifnot(a%in%c(0,1,2,3,5,6,7))
 a
}
s7_joint<-function(B,a,n){
 t<-clock_n2()
 D<-lapply(1:4,function(i)s7_draw(B,a,n,i))
 W<-s7_join(D)
 old<-lapply(c(D,list(W)),function(v)s6_stat(B,v))
 raw<-do.call(cbind,lapply(old,"[[","F"))
 draw<-clock_n2()-t
 H<-s7_common(B,D,B$key,"main",a,n,TRUE)
 ctime<-H$price
 local<-0
 if(a==5){
    for(i in 1:4){
      zz<-z7_local(B,D[[i]])
      local<-local+zz["cpu"]
      cat("LOCAL7",D[[i]]$key,unname(zz),"\n")
    }
 }
 Q<-n5_join(B,D)
 for(i in 1:5){
    key<-paste("main",B$key,a,n,i,sep=":")
    cat("FIT7",key,Q$M[,i],raw[,i],"\n")
 }
 cat("PRICE7",B$key,a,n,draw,ctime,local,Q$cpu,H$hash,"\n")
}
s7_cases<-function(p){
 B<-s6_setup(n4_pairs(n4_search(n4_make(p,"B1"),FALSE)))
 a<-s7_lane()
 cat("SETUP7",B$key,a,clock_n2(),n1_hash(B$A),"\n")
 for(n in c(256L,1024L,4096L))s7_joint(B,a,n)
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
fixed_n7<-function(B,at,loc,zz){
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
  arm<-s7_lane()
  cat("FSETUP7",B$key,loc,arm,clock_n2(),"\n")
  for(n in c(256L,1024L,4096L)){
    tic<-clock_n2();phase<-paste0("fixed",loc)
    D<-lapply(1:4,function(i)s7_draw(B,arm,n,i,phase))
    draw<-clock_n2()-tic
    H<-s7_common(B,D,B$key,phase,arm,n,FALSE)
    for(i in 1:4){
    V<-D[[i]]
    set.seed(km_seed(paste("N7depth",V$key,sep="|")))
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
    pass<-1/sum(w^2)>=max(100,.05*n)&&max(w)<=.01&&ce>=50
    cat("FIXED7",V$key,pass,V$logE,1/sum(w^2),max(w),n4_ancestral(w,V$id)[2],ce,loss,equal,delta,sum(w*(apply(R,1,max)<.5)),mass,"\n")
    cat("FFIT7",V$key,n4_vec(w,V$F),"\n")
    }
    cat("FPRICE7",B$key,loc,arm,n,draw,H$price,clock_n2()-tic,H$hash,"\n")
  }
}
s7_fixed<-function(p){
  B<-n4_make(p,"B1");C<-B$C;a<-C$a
  Z<-n3_scales(C,list(a))$B[1:7,]
  A<-n3_discover(C,a)
  for(loc in 2:3){
    zz<-Z[loc,]
    dest<-n3_track(C,list(a),zz,paste0("carrier",loc))
    A<-n3_join(c(n3_track(C,A,zz,paste0("multi",loc)),n3_discover(C,dest[[1]])))
    fixed_n7(B,A,loc,zz)
  }
}


