# X in physical coordinates. Fix the observed major weights throughout.
n8_curve<-function(B,X,Z,j,w,allow,at=numeric(),fine=1L){
  u<-B$C$b$S$weight[j]
  a<-rep((1-u)*(2*exp(B$t$log_self[j])-1),ncol(X))
  G<-X[B$V$g,,drop=FALSE]
  weight<-B$C$b$S$weight;weight[j]<-0
  b<- -c(weight%*%((2*exp(B$t$log_self)-1)*exp(G)))
  v<-.Call("n8_rb",X,Z,B$cfg,as.integer(j),w,a,b,as.integer(fine),as.integer(allow),as.numeric(at))
  ok<-if(B$k=="D2")3:5 else 1:5
  stopifnot(all(is.finite(v[[1]][c(ok,6:8),])),all(is.finite(v[[2]][ok,])),B$k=="D2"||all(v[[1]][2,]>= -1e-10),
      all(v[[1]][3,]>= -1e-10),all(v[[1]][3,]<=1+1e-10))
  v
}
