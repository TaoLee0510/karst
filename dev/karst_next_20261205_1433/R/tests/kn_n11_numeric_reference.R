source("R/kn_boot_guard.R")
source("R/tests/kn_n6_independent_dense.R")
kn_run2_assert_guard()
options(digits=16)
cfg<-list(T43=list(y=c(".142","-.123",".108","-.109"),rho=".92",sigma=".01",band=4),
 T44=list(y=c(".081","-.18",".157","-.166"),rho="0",sigma=".01",band=4),
 T45=list(y=c(".111","-.13",".114","-.131"),rho=".08",sigma=".01",band=4),
 T46=list(y=c(".091","-.047",".159","-.16"),rho=".42",sigma=".00015",band=1))
times<-c(0,.0001,.001,.01,.1,.25,.5,.75,.9,.95,.99,1)
d11_ind<-function(id,tt){
 a<-cfg[[id]];t<-M(as.character(tt));d<-length(a$y)
 bits0<-sapply(seq_len(d),function(j)floor(0:(2^d-1)/2^(j-1))%%2)
 K<-pmin(rowSums(bits0),3);js<-seq(1,d,2);cm<-sapply(js,function(j)1+bits0[,j]+2*bits0[,j+1])
 factors<-lapply(js,function(j){
   if(tt==0)return(list(w=lapply(c(".9025",".0475",".0475",".0025"),M)))
   pair(M(a$y[j:(j+1)]),M(a$sigma),M(a$rho),t)
 })
 weights<-rep(M("2.7")^t,nrow(bits0))
 for(j in seq_along(js))weights<-weights*do.call(c,factors[[j]]$w)[cm[,j]]
 total<-sum(weights)
 if(tt==1){
  mu<-lapply(1:d,function(i){j<-(i+1L)%/%2L;k<-1+(i-1L)%%2L
        do.call(c,factors[[j]]$mu[[k]])[cm[,j]]})
  var<-lapply(1:d,function(i){j<-(i+1L)%/%2L;k<-1+(i-1L)%%2L
        do.call(c,factors[[j]]$s2[[k]])[cm[,j]]})
 }
 rows<-lapply(c(-1,sort(unique(K))),function(k){
  ix<-if(k<0)rep(TRUE,length(K)) else K==k
  z<-sum(weights[ix]);w<-weights/z;w[!ix]<-0;P<-z/total
  fields<-setNames(numeric(16),paste0("c",0:15));fields[seq_along(w)]<-as.numeric(w)
  vals<-setNames(rep(NA_real_,20),paste0("obs",rep(1:4,each=5),"_",rep(c("mean","var","sign","lo","hi"),4)))
  if(tt==1)for(i in 1:d)vals[(5*(i-1)+1):(5*i)]<-mixobs(w[ix],mu[[i]][ix],var[[i]][ix])
  data.frame(id,t=tt,K=k,b=if(k==-1)-1 else a$band,L=as.numeric(log(z)),P=as.numeric(P),as.list(fields),as.list(vals))
 })
 if(tt==1){
  w<-weights/total; Q<-matrix(as.numeric(rows[[1]][7+16L-1L+seq_len(5*d)]),ncol=5,byrow=TRUE)
  for(i in 1:d)for(s in 1:2){
    u<-(M(log1p(Q[i,3+s]))-mu[[i]])/sqrt(var[[i]])
    p<-w*Phi(if(s==1)u else -u)
    stopifnot(abs(as.numeric(sum(p))-.025)<1e-8)
    j<-which.max(p)
    cat("TAIL_ASSIGN",id,"site",i,"side",s,"code",j-1L,"posterior",as.numeric(w[j]),
        "tailshare",as.numeric(p[j]/sum(p)),"alloc",as.numeric(p/sum(p)),"\n")
  }
 }
 do.call(rbind,rows)
}
rows<-do.call(rbind,unlist(lapply(names(cfg),function(id)lapply(times,function(t)d11_ind(id,t))),recursive=FALSE))
write.table(rows,file.path(Sys.getenv("KN11_DIR"),"reference.tsv"),sep="\t",row.names=FALSE,quote=FALSE,na="NA")
cat("REFERENCE",nrow(rows),"rows; per-family endpoint logZ",rows$L[rows$t==1&rows$K==-1],"\n")
kn_run2_assert_guard()
