# N11 pilot. All geometry, proxy thresholds and risk estimates precede scoring.
a11_white<-function(B,X,Z,b){
 stopifnot(B$ref==2L,length(B$base)==1L)
 Q<-B$base[[1]]
 S<-Q$U%*%(X[B$ix,,drop=FALSE]/s6_scale(B,Z)-Q$m)
 r<-X[B$V$g,,drop=FALSE]-B$D%*%X[B$V$coef,,drop=FALSE]
 rbind(S,r/s6_sd(Z,b))
}
a11_eval<-function(B,u,Z,b){
 Q<-B$base[[1]];i<-seq_along(B$ix)
 S<-(Q$m+backsolve(Q$U,u[i,,drop=FALSE]))*s6_scale(B,Z)
 s6_eval(B,S,Z,u[-i,,drop=FALSE]*s6_sd(Z,b),b)
}
a11_train<-function(B){
 t0<-clock_n2();key<-e8_key(B);g<-e8_grid(B);m<-nrow(g)
 P<-readRDS(file.path("log/N10_20261216/train10",paste0(key,".rds")))
 stopifnot(identical(P$key,key))
 H<-lapply(1:4,function(i)e8_path(B,rep(1024L%/%m,m),paste("train11",key,i,sep=":"),grid=P$grid,reps=P$reps,focus=P$focus))
 W<-s7_join(lapply(H,"[[","W"));J<-e8_regions(B,W);code<-p9_code(W$b)
 X<-a11_white(B,W$X,W$z,W$b);n<-ncol(X);w<-W$w;idx<-rep(1:4,each=1024)
 V<-a11_eval(B,X,W$z,W$b)
 gap<-max(abs(W$X-V$X));stopifnot(gap<1e-7)
 sites<-which(B$obs);d<-length(B$ix);e<-d+sites;F<-matrix(0,n,6)
 for(a in seq_along(sites)){
   j<-sites[a];cv<-n8_curve(B,W$X,W$z,j,matrix(w),as.integer(W$b[j,]))
   F[,2*a-1:0]<-cv[[4]]
 }
 stopifnot(max(abs(drop(w%*%F)-.025))<1e-7)
 cv<-function(X,w){w<-w/sum(w);D<-X-drop(X%*%w);tcrossprod(sweep(D,2,sqrt(w),"*"))}
 V<-cv(X,w);C<-abs(cov2cor(V));diag(C)<-0
 P$blocks<-list()
 for(i in seq_along(e)){
    j<-e[i];assoc<-setdiff((d+1L):nrow(X),j)
    link<-assoc[order(-C[j,assoc])[1:2]]
    glob<-order(-C[j,seq_len(d)])[1:min(d,4)]
    P$blocks<-c(P$blocks,list(j,c(j,link),unique(c(glob,e,j,link))))
 }
 P$geom<-P$eff<-vector("list",m);P$hot<-logical(m)
 for(j in 1:m){
   I<-which(J==j);cj<-code[I];wj<-w[I];D<-cv(X[,I,drop=FALSE],wj)
   P$geom[[j]]<-lapply(P$blocks,function(k)chol(.8*D[k,k,drop=FALSE]+.2*diag(length(k))))
   tv<-F[I,,drop=FALSE]*wj
   share<-colSums(tv)/.025;agg<-apply(tv,2,function(v)s7_anc(v,W$id[I])[3:4])
   P$hot[j]<-any(share>=.01 & (agg[1,]<30|agg[2,]>.10))||max(share)>=.15
   ids<-head(P$keys[[j]],3)
   # Minimum efficiency over pilots that actually represent this stratum.
   # Missing exact labels in more than two pilots prevent explicit splitting.
   rate<-function(take,kind){
      y<-vapply(1:4,function(i){
        l<-take & idx[I]==i
        if(sum(l)<2)return(NA_real_)
        s7_anc(wj[l],W$id[I][l])[3]/sum(l)
      },0)
      h<-sum(is.finite(y))
      eta<-if(h<2)0 else .85*min(y,na.rm=TRUE)
      mass<-sum(wj[take])/sum(wj);risk<-max(colSums(tv[take,,drop=FALSE])/.025)
      need<-if(eta<=0)1e7 else min(1e7,ceiling(50/eta))
      z<-c(eta=eta,need=need,mass=mass,risk=risk)
      cat("EFF11",key,j,kind,h,z,"\n")
      z
   }
   explicit<-lapply(ids,function(u)rate(cj==u,u))
   rest<-lapply(0:length(ids),function(l)rate(!cj%in%head(ids,l),-1-l))
   P$eff[[j]]<-list(ids=ids,selected=explicit,rest=rest)
   cat("RISK11",key,j,as.integer(P$hot[j]),share,agg[1,],agg[2,],"\n")
 }
 P$pilot11<-clock_n2()-t0
 cat("PLAN11",key,n1_hash(P),P$cost,P$pilot9,P$pilot10,P$pilot11,gap,sum(P$hot),"\n")
 saveRDS(P,file.path(Sys.getenv("KN11_DIR"),paste0(key,".rds")))
}
