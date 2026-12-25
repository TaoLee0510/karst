t10_labels<-function(B,D,W,key,rule){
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
 # Preserve all reference codes, including subthreshold rows.
 code<-H[[1]]$labs[,1]
 stopifnot(all(vapply(H,function(x)all(x$labs[,1]==code),TRUE)))
 mass<-vapply(H,function(x)x$labs[,2],numeric(length(code)))
 ss<-vapply(H,function(x)x$labs[,3],numeric(length(code)))
 es<-mass^2/pmax(ss,1e-300)
 list(code=code,mass=mass,ess=es)
}
# Pilot-selected exact label diagnostics, including noncyclic triples for d=32.
t10_exact<-function(B,P,D,W,key){
 n<-length(D[[1]]$w);N<-4*n
 M<-matrix(0,N,5)
 for(i in 1:4)M[(i-1L)*n+seq_len(n),i]<-D[[i]]$w
 M[,5]<-W$w
 code<-P$labels$code
 U<-p9_decode(code,B$n)
 x<-W$X;z<-W$z
 r<-x[B$V$g,,drop=FALSE]-B$D%*%x[B$V$coef,,drop=FALSE]
 v<-exp(2*z[3,])
 o<-sweep(sweep(r*r,2,.5*(1/v-1/(v+.35^2)),"*"),2,log(.05/.95)+.5*log(v/(v+.35^2)),"+")
 lp<-crossprod(1*U,plogis(o,log.p=TRUE))+crossprod(1*(!U),plogis(-o,log.p=TRUE))
 stopifnot(max(lp)<=1e-12)
 Q<-exp(lp)
 K<-s7_K(s7_DP(plogis(o)))
 A<-outer(pmin(4L,1L+colSums(U)),1:4,"==")
 R<-K-crossprod(A*1,Q)
 stopifnot(min(R)>= -1e-10)
 R[R<0]<-0
 T<-rbind(Q,R)
 stopifnot(max(abs(colSums(T)-1))<1e-7)
 p<-T%*%M;q<-(T*T)%*%(M*M)
 obs<-p9_code(W$b)
 raw<-vapply(code,function(u)colSums(M[obs==u,,drop=FALSE]),numeric(5))
 ess<-p*p/pmax(q,1e-300)
 for(i in 1:5){
    es<-p[,i]^2/pmax(q[,i],1e-300)
    cat("EXACT9",key,i,min(es[p[,i]>=.01]),sum(p[seq_along(code),i][raw[i,]==0]),"\n")
    for(l in seq_along(code))cat("CODE9",key,i,code[l],p[l,i],es[l],raw[i,l],"\n")
    cat("REST9",key,i,tail(p[,i],4),"\n")
 }
 list(code=code,mass=p[seq_along(code),,drop=FALSE],ess=ess[seq_along(code),,drop=FALSE])
}
# For 32 states the last built-in code is an aggregate complement.
# Replace it by the monitored extra codes and complement from the K check.
t10_protection<-function(B,l,x,anchor,key){
 take<-l$code<2^B$n
 match1<-match(x$code,l$code)
 both<-!is.na(match1)
 stopifnot(max(abs(l$mass[match1[both],,drop=FALSE]-x$mass[both,,drop=FALSE]))<1e-7)
 ids<-c(l$code[take],x$code[!both]);E<-rbind(l$ess[take,],x$ess[!both,,drop=FALSE])
 P<-rbind(l$mass[take,],x$mass[!both,,drop=FALSE])
 stopifnot(!anyDuplicated(ids),all(colSums(P)<=1+1e-7),B$n==32||length(ids)==4096L)
 if(is.null(anchor))anchor<-list(ids=ids,P=P,E=E)
 stopifnot(identical(anchor$ids,ids))
 material<-apply(pmax(P,anchor$P),1,max)>=.01
 min_a<-apply(anchor$E[,1:4],1,min);min_c<-apply(E[,1:4],1,min)
 pass<-material & min_a>=50
 weak<-material & min_a<50
 lost<-pass & min_c<50
 worse<-weak & min_c<.8*min_a
 # Stream-by-stream flags are reported alongside the minimum-over-streams test.
 A<-anchor$E[,1:4];Y<-E[,1:4]
 paired<-material & A>=50 & Y<50
 cat("PROTECT10",key,length(ids),sum(material),sum(pass),sum(lost),sum(weak),sum(worse),sum(paired),max(1-colSums(P)),"\n")
 for(q in which(material|ids%in%c(16,2^26))){
   cat("WATCH10",key,ids[q],as.integer(material[q]),P[q,],E[q,1:4],min_a[q],min_c[q],as.integer(lost[q]),as.integer(worse[q]),sum(paired[q,]),"\n")
 }
 list(ids=ids,P=P,E=E)
}
