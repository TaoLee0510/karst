source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
options(digits=16)
root<-"log/N8_20261216"
a<-read.delim(file.path(root,"denseTruth1","truth.tsv"),check.names=FALSE)
stopifnot(identical(sort(unique(a$id)),paste0("T",31:34)))
ind<-readLines(file.path(root,"numericDense","run.log"))
splitline<-function(z)strsplit(trimws(z)," +")[[1]]
cell<-lapply(grep("^CELL8 ",ind,value=TRUE),splitline)
obs<-lapply(grep("^FIT8 ",ind,value=TRUE),splitline)
key<-function(id,t,k,b)paste(id,as.numeric(t),as.integer(k),as.integer(b),sep="|")
names(cell)<-vapply(cell,function(v)key(v[2],v[3],v[4],if(v[4]=="-1")-1 else v[5]),"")
names(obs)<-vapply(obs,function(v)key(v[2],1,v[3],if(v[3]=="-1")-1 else v[4]),"")
stopifnot(nrow(a)==length(cell),!anyDuplicated(names(cell)))
err<-c(L=0,P=0,allocation=0,allocationRel=0,fitness=0,regionalMassSum=0)
for(i in seq_len(nrow(a))){
 r<-a[i,];idx<-key(r$id,r$t,r$K,r$b);v<-cell[[idx]]
 stopifnot(length(v)>0)
 m<-as.numeric(v[(match("A",v)+1):length(v)])
 ell<-as.numeric(v[7]);p<-as.numeric(v[9]);ref<-as.numeric(r[paste0("c",0:(length(m)-1))])
 del<-abs(m-ref);nz<-ref>0
 err[1:4]<-pmax(err[1:4],c(abs(ell-r$L),abs(p-r$P),max(del),max(0,del[nz]/ref[nz])))
 if(r$t==1){
   d<-as.integer(log2(length(m)))
   fields<-unlist(lapply(1:d,function(j)paste0("obs",j,"_",c("mean","var","sign","lo","hi"))))
   values<-c(t(matrix(as.numeric(tail(obs[[idx]],-4L)),d,5)))
   err[5]<-max(err[5],abs(values-as.numeric(r[fields])))
 }
}
M<-function(x)mpfr(x,160L)
for(id in unique(a$id))for(t in unique(a$t)){
 sub<-a[a$id==id & a$t==t,];r<-sub[sub$K>=0,];pooled<-sub[sub$K<0,]
 p<-exp(M(r$L)-M(pooled$L))
 err[6]<-max(err[6],abs(as.numeric(sum(p)-1)),abs(as.numeric(p)-r$P))
}
cat("ARCHIVE8 rows",nrow(a),"endpointVectors",length(obs),"maximum",paste(names(err),format(err,digits=8),collapse=" "), "\n")
for(id in unique(a$id)){
 s<-a[a$id==id & a$t==1 & a$K>=0,]
 stopifnot(nrow(s)==c(T31=4L,T32=4L,T33=3L,T34=12L)[[id]])
 cat("END8",id,"cells",nrow(s),"P range",range(s$P),"logZ range",range(s$L),"\n")
}
stopifnot(max(err)<1e-7)
kn_run2_assert_guard()
