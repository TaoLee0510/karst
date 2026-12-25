# Diagnostics computed on frozen paths. Fixed and joint cases stay separate.
e8_regions<-function(B,V)match(s6_k(V$b)+4L*(n4_band(V$z)-1L),e8_grid(B)$num)
e8_weights<-function(B,D,W,regional){
 n<-length(D[[1]]$w);N<-4*n;w<-W$w
 M<-matrix(0,N,4)
 for(i in 1:4)M[(i-1L)*n+1:n,i]<-D[[i]]$w
 J<-e8_regions(B,W);m<-nrow(e8_grid(B))
 stopifnot(all(J>0))
 A<-outer(J,1:m,"==")
 p<-crossprod(A,M);p0<-drop(crossprod(A,w))
 if(regional){
   stopifnot(min(p)>0,min(p0)>0)
   for(i in 1:4)stopifnot(max(abs(log(p[,i])+D[[i]]$logE-D[[i]]$regional))<1e-7)
   # Hold masses at pooled values. Then hold all conditional laws at
   # pooled values and vary the regional masses across runs.
   L<-M*p0[J]/p[J,];G<-w*p[J,]/p0[J]
   M<-cbind(M,L,G)
 }
 M<-cbind(M,w)
 stopifnot(max(abs(colSums(M)-1))<1e-7)
 list(M=M,J=J,p=p,p0=p0)
}
e8_fit<-function(B,D,W,regional,key,P=NULL,verify=FALSE){
 tic<-clock_n2();A<-e8_weights(B,D,W,regional);M<-A$M
 G<-ncol(M);n<-length(D[[1]]$w);J<-A$J;m<-length(A$p0)
 ii<-split(seq_along(J),rep(1:4,each=n))
 s<-0L;res<-list();sites<-which(B$obs)
 for(j in sites){
   s<-s+1L;mask<-if(regional)e8_allow(W,j) else rep(2L,length(J))
   y<-W$F[,s]
   at<-if(is.null(P))numeric() else P$tailpts[s,]
   h<-n8_curve(B,W$X,W$z,j,M,mask,at)
   gap<-NA_real_
   if(verify){
      hi<-n8_curve(B,W$X,W$z,j,M,mask,at,2L)
      gap<-max(abs(h[[1]][c(1,3,4,6),]-hi[[1]][c(1,3,4,6),]))
   }
   stopifnot(all(is.finite(h[[1]])),max(abs(drop(W$w%*%h[[4]])-.025))<1e-7)
   cats<-matrix(0,5,6)
   for(i in c(1:4,G)){
      q<-h[[1]][1:6,i]
      u<-if(i==G)seq_along(J) else ii[[i]]
      i5<-if(i==G)5L else i
      w<-M[u,i];z<-if(i==G)h[[4]] else h[[5]][u,,drop=FALSE]
      z[w==0,]<-0
      stopifnot(all(is.finite(z)),max(abs(c(w%*%z)-.025))<1e-7)
      ess<-apply(z,2,function(p)e8_ess(w*p))
      anc<-apply(z,2,function(p)s7_anc(w*p,W$id[u])[3])
      emp<-r_vector(w,y[u])
      et<-c(e8_ess(w*(y[u]<=emp[4])),e8_ess(w*(y[u]>=emp[5])))
      cats[i5,]<-q
      cat("FIT8",key,j,i5,q,ess,anc,emp,et,gap,"\n")
      if(regional&&i<=4)cat("COUNTER8",key,j,i,h[[1]][c(4,6),4+i],h[[1]][c(4,6),8+i],"\n")
   }
   for(l in 1:2){
      p<-h[[4]][,l]
      for(r in seq_len(m)){
         u<-which(J==r)
         v<-W$w[u]*p[u]
         cat("TAIL8",key,j,l,r,A$p0[r],sum(v),e8_ess(v),s7_anc(v,W$id[u])[3],"\n")
      }
   }
   res[[s]]<-list(j=j,mask=mask,at=at,grid=h[[3]],pooled=h[[4]],individual=h[[5]],fit=h[[1]])
 }
 list(weights=A,curves=res,cost=clock_n2()-tic)
}
e8_labels<-function(B,D,W,key,rule){
 H<-lapply(c(D,list(W)),function(v)s7_alloc(B,v))
 U<-H[[5]]$labs
 weak<-U[,2]<.01
 for(i in 1:5){
   v<-if(i==5)W else D[[i]]
   T<-H[[i]];x<-T$raw;r<-T$rb;L<-T$labs
   stat<-if(rule=="direct")x else r
   hard<-x[15:30]
   g<-e8_grid(B);J<-e8_regions(B,v)
   W0<-outer(J,seq_len(nrow(g)),"==")*v$w
   ss<-colSums(W0)
   ce<-min((ss^2/colSums(W0^2))[ss>=.01])
   stopifnot(max(abs(ss-hard[g$num]))<1e-7)
   e<-if(rule=="direct")4L else 2L
   lab<-L[,e]
   cat("STAT8",key,i,stat[1:6],ce,stat[7:30],stat[30+seq_len(B$n)],tail(stat,B$n+1L),sum(lab[weak]),"\n")
   cat("LABEL8",key,i,lab,"\n")
   cat("RAW8",key,i,x[6],r[6],x[7:30],r[7:30],sum(L[L[,4]==0,2]),max(abs(L[,2]-L[,4])),"\n")
   cat("CLASS8",key,i,ss,ss^2/colSums(W0^2),"\n")
   # Identify the category producing the minimum ESS.
   R<-n4_resp(B,v$X,v$z);Q<-s7_DP(R)
   Hh<-n4_band(v$z);K<-s7_K(Q)
   if(rule=="direct"){
     R<-v$b;Q<-t(outer(colSums(v$b),0:B$n,"=="));K<-s7_K(Q)
   }
   M<-rbind(K,t(outer(Hh,1:4,"==")),do.call(rbind,lapply(1:4,function(l)t(t(K)*(Hh==l)))),R,1-R,Q)
   M<-t(M)*v$w
   p<-c(colSums(M),lab)
   ef<-p^2/c(colSums(M*M),L[,e+1L]);ef[p<.01]<-Inf
   winner<-which.min(ef)
   cat("MIN8",key,i,winner,p[winner],ef[winner],ncol(M),"\n")
   if(i<5){
     cat("ISLAND8",key,i,v$island,"\n")
     for(j in seq_len(8))cat("CP8",key,i,e8_stops[j],v$C[,j],"\n")
   }
 }
}
e8_challenge<-function(B){
 C<-B$C;at<-B$challenge$at
 challenger<-n3_search(C,at[[1]],"D","C")
 union<-n3_join(c(at,challenger$modes))
 miss<-vapply(union,function(a)!any(vapply(at,function(v)n3_equal(v,a)[1]==1,TRUE)),TRUE)
 stopifnot(sum(miss)>0)
 lp<- -vapply(union,"[[",0,"L");lp<-lp-n2_lse(lp)
 cat("FIXEDUNION",B$key,B$challenge$loc,length(at),length(union),sum(miss),"\n")
 list(union=union,miss=miss,lp=lp)
}
e8_fixed<-function(B,D,F,key){
 C<-B$C;b<-C$b;zz<-B$z;miss<-F$miss;union<-F$union;lp<-F$lp;n<-length(D[[1]]$w)
 for(i in 1:4){
    V<-D[[i]]
    set.seed(km_seed(paste("N7depth",if(is.null(V$anchor))V$key else V$anchor,sep="|")))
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

    cat("FIX8",key,i,as.integer(pass),gap,ce,loss,equal,delta,mass,"\n")
 }
}
