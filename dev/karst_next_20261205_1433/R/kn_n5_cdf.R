# X in physical coordinates. Fix the observed major weights throughout.
n5_curve<-function(B,X,Z,j,w,fine=1L){
  u<-B$C$b$S$weight[j]
  a<-rep((1-u)*(2*exp(B$t$log_self[j])-1),ncol(X))
  G<-X[B$V$g,,drop=FALSE]
  weight<-B$C$b$S$weight;weight[j]<-0
  b<- -c(weight%*%((2*exp(B$t$log_self)-1)*exp(G)))
  v<-.Call("n5_rb",X,Z,B$cfg,as.integer(j),w,a,b,as.integer(fine))
  ok<-if(B$k=="D2")3:5 else 1:5
  stopifnot(all(is.finite(v[[1]][c(ok,6:8),])),all(is.finite(v[[2]][ok,])),B$k=="D2"||all(v[[1]][2,]>= -1e-10),
      all(v[[1]][3,]>= -1e-10),all(v[[1]][3,]<=1+1e-10))
  v
}
n5_rates<-function(B,X){
   G<-X[B$V$g,,drop=FALSE]
   (2*exp(B$t$log_self)-1)*exp(G)
}
n5_e<-function(B,X)X[B$V$g,,drop=FALSE]-B$D%*%X[B$V$coef,,drop=FALSE]
n5_join<-function(B,D){
  W<-n4_pool(D);n<-length(D[[1]]$w)
  ws<-matrix(0,n*4L,5L);ws[,5]<-W$w
  for(i in 1:4)ws[(i-1L)*n+1:n,i]<-D[[i]]$w
  tic<-clock_n2()
  res<-lapply(which(B$obs),function(j)n5_curve(B,W$X,W$z,j,ws))
  M<-do.call(rbind,lapply(res,function(v)v[[1]][c(1,2,3,4,6),,drop=FALSE]))
  med<-do.call(rbind,lapply(res,function(v)v[[1]][5,]))
  calls<-sum(vapply(res,function(v)v[[1]][8,1],0))
  list(M=M,med=med,evals=calls,cpu=clock_n2()-tic)
}
