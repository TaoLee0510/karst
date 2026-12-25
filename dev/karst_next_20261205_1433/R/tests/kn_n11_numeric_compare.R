source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
options(digits=16)
base<-"log/N11_20261216"
a<-read.delim(file.path(base,"numericTruth","reference.tsv"),check.names=FALSE)
b<-read.delim(file.path(base,"denseTruth1","truth.tsv"),check.names=FALSE)
stopifnot(identical(names(a),names(b)),!anyDuplicated(b[c("id","t","K","b")]),identical(sort(unique(b$id)),paste0("T",43:46)))
key<-function(h)paste(h$id,h$t,h$K,h$b)
ix<-match(key(b),key(a));stopifnot(!anyNA(ix),nrow(a)==nrow(b),nrow(a)==240L)
a<-a[ix,]
fitness<-as.matrix(a[grep("^obs",names(a))])-as.matrix(b[grep("^obs",names(b))])
A<-as.matrix(a[grep("^c[0-9]+$",names(a))]);B<-as.matrix(b[grep("^c[0-9]+$",names(b))])
stopifnot(identical(is.na(a),is.na(b))||identical(unname(is.na(as.matrix(a))),unname(is.na(as.matrix(b)))),
          all((A==0)==(B==0)))
del<-abs(A-B);pos<-B>0
metrics<-c(logZ=max(abs(a$L-b$L)),mass=max(abs(a$P-b$P)),assignment=max(del),assignmentRel=max(del[pos]/B[pos]),
 fitness=max(abs(fitness),na.rm=TRUE),massRel=max(abs(a$P/b$P-1)))
# Test implied absolute individual assignment normalizers against both
# the pooled normalizer and the independently normalized parent evidence.
massError<-0
for(id in unique(b$id))for(tt in unique(b$t)){
 q<-b$id==id&b$t==tt
 global<-which(q&b$K==-1)
 for(row in which(q&b$K>=0)){
   yes<-B[row,]>0
   delta<-b$L[row]+log(B[row,yes])-a$L[global]-log(A[global,yes])
   massError<-max(massError,abs(delta))
 }
}
cat("ARCHIVE11",nrow(b),"rows",sum(b$t==1),"endpoints",paste(names(metrics),format(metrics,digits=10),collapse="; "),
   "impliedAssignmentLogZ",massError,"\n")
for(id in unique(b$id)){
 i<-which(b$id==id&b$t==1&b$K==-1);pos<-which(B[i,]>0);w<-B[i,pos]
 cat("ENDPOINT",id,"P range",range(w),"rareCodes",pos[w>=.001&w<=.05]-1,"rareSum",sum(w[w>=.001&w<=.05]),"\n")
}
s<-b[b$id=="T46"&b$K==-1,];cat("T46_EARLY","t",head(s$t,5),"L",head(s$L,5),"\n")
stopifnot(max(metrics)<1e-7,massError<1e-7)
kn_run2_assert_guard()
