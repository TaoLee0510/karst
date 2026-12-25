source("R/tests/kn_n11_dense_init.R")
source("R/kn_n11_dense_pilot.R")
source("R/kn_n4_smc.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n8_path.R")
source("R/kn_n8_pilot.R")
source("R/kn_n9_partition.R")
source("R/kn_n11_alloc.R")
kn_run2_assert_guard()
options(digits=16)
root<-"log/N11_20261216/train11";sErr<-0;sCounts<-splitCount<-fallback<-0L
for(file in list.files(root,"[.]rds$",full.names=TRUE)){
 P<-readRDS(file);key<-basename(file);d<-if(grepl("32",key))32L else 12L
 B<-list(n=d,fixed=!startsWith(key,"main"),z=rep(log(.01),3),hp=c(.1,.05,.15,.7),
    kp=c(dbinom(0:2,d,.05),pbinom(2,d,.05,lower.tail=FALSE)))
 g<-e8_grid(B)
 for(n in c(256L,1024L,4096L))for(C in 0:4){
   D<-c11_design(B,P,n,C);x<-D$T
   stopifnot(sum(x$count)==n)
   for(j in 1:nrow(g)){
    E<-P$eff[[j]];y<-x[x$J==j,];ids<-y$code[y$code>=0]
    need<-function(z)if(z["eta"]==0)1e7 else min(1e7,ceiling(50/z["eta"]))
    for(kk in seq_along(E$selected))stopifnot(E$selected[[kk]]["need"]==need(E$selected[[kk]]))
    possible<-vapply(0:length(E$ids),function(p){
        floor<-vapply(c(E$selected[seq_len(p)],E$rest[p+1L]),need,0)
        sum(pmax(4,floor))<=sum(y$count)
    },TRUE)
    len<-if(C%in%c(1,2,4)&&any(possible))max(which(possible))-1L else 0L
    stopifnot(identical(as.numeric(ids),as.numeric(head(E$ids,len))),all(y$count>=4L))
    if(len>0){
      splitCount<-splitCount+1L;stopifnot(all(y$count>=y$need))
    }else if(C%in%c(1,2,4)&&length(E$ids))fallback<-fallback+1L
    count<-if(g$k[j]==4)3:d else g$k[j]-1L
    bits<-vapply(ids,function(a)sum((a%/%2^(0:(d-1)))%%2),0)
    f<-function(k)(.05^k)*(.95^(d-k))
    prob<-c(f(bits),sum((choose(d,count)-tabulate(match(bits,count),length(count)))*f(count)))
    sErr<-max(sErr,abs(y$m-prob*(if(B$fixed)1 else B$hp[g$h[j]])))
   }
   sCounts<-sCounts+1L
 }
}
truth<-read.delim("log/N11_20261216/numericTruth/reference.tsv")
dErr<-0;dsplit<-dCounts<-0L;dfall<-0L
for(a in d11_cases()){
 ref<-truth[truth$id==a$id & truth$t==1 & truth$K==-1,]
 mass<-as.numeric(ref[paste0("c",seq_len(a$nc)-1)])
 ids<-seq_len(a$nc);joint<-c(.11,.42,.31,.16)
 tr<-list(mass=mass,eff=.4+.4*(ids%%3)/2,ce=45+12*(ids%%2),pick=mass>.006,
   grid=rep(list(seq(0,1,length.out=9)),a$H),v=cbind(joint=joint),priority=sin(ids/3)+mass,varscale=.2+ids/12)
 for(n in c(256,1024,4096))for(B in c("B0","B31","B32","B33","B4"))for(C in 0:4){
  groups<-d11_layout(a,tr,n,B,C);cover<-numeric(a$nc);total<-0
  for(k in seq_len(a$H)){
   row<-Filter(function(o)o$k==k,groups)
   all<-which(a$K+1==k);sel<-all[tr$pick[all]]
   if(length(sel)==length(all))sel<-sel[order(tr$priority[sel],decreasing=TRUE)][-length(all)]
   slots<-sum(vapply(row,"[[",0,"u"))
   for(l in row){cover[l$ids]<-cover[l$ids]+l$lambda;total<-total+2*l$u}
   keys<-unique(vapply(row,function(o)paste(o$ids,collapse=","),""));caseSplit<-length(keys)>1
   if(caseSplit)dsplit<-dsplit+1L else if(length(all)>1&&C%in%c(1L,2L,4L))dfall<-dfall+1
   for(key in keys){
     h<-Filter(function(z)paste(z$ids,collapse=",")==key,row)
     g<-h[[1]]$ids;u<-sum(vapply(h,"[[",0,"u"));p<-mass[g]/sum(mass[g])
     predicted<-tr$eff[g]*p
     ep<-min(c(sum(predicted),predicted[tr$pick[g]]))
     m<-max(2,ceiling(ceiling(50/ep)/2))
     stopifnot(all(vapply(h,"[[",0,"u")>=2),h[[1]]$minimum==m,all(!caseSplit|u>=m))
     dErr<-max(dErr,abs(sum(vapply(h,"[[",0,"lambda"))-1),
               abs(vapply(h,"[[",0,"lambda")-vapply(h,"[[",0,"u")/u),
               abs(h[[1]]$predicted-2*u*ep))
   }
  }
  stopifnot(total==n);dErr<-max(dErr,abs(cover-1));dCounts<-dCounts+1L
 }
}
# T44 inverts the independent 160-bit mixture's first upper quantile, then
# replays residual-stratified uniforms on the artificial 512-founder cloud.
msg<-grep("^TAIL_ASSIGN T44 site 1 side 2 ",readLines("log/N11_20261216/numericTruth/run.log"),value=TRUE)
tok<-strsplit(msg," +")[[1]];s<-as.numeric(tail(tok,16))
m<-truth[truth$id=="T44"&truth$t==1&truth$K==-1,paste0("c",0:15)]
event<-.025*s/as.numeric(m);w<-c(.92,rep(.08/511,511))
set.seed(1813973443);n<-length(w);cnt<-floor(n*w);nleft<-n-sum(cnt)
r<-n*w-cnt;point<-(0:(nleft-1)+runif(nleft))/nleft
par<-c(rep(seq_len(n),cnt),vapply(point,function(z)which(cumsum(r)/sum(r)>z)[1],0L))
f<-event[ifelse(par==1L,2L,1L)];F<-as.numeric(tapply(f,par,sum))
res<-c(1/sum(w^2),sum(f)^2/sum(f^2),sum(F)^2/sum(F^2),max(F)/sum(F),sum(par==1))
arch<-scan(text=sub("^FORCED T44 [0-9]+ ","",grep("^FORCED T44 ",readLines("log/N11_20261216/denseTruth1/run.log"),value=TRUE)),quiet=TRUE)
cat("LAYOUT sparse",sCounts,"split",splitCount,"fallback",fallback,"prior error",sErr,
 "dense",dCounts,"split",dsplit,"fallback",dfall,"allocation error",dErr,"\n")
cat("FORCED44",res,"difference",max(abs(arch-res)),"\n")
stopifnot(max(sErr,dErr)<1e-9,max(abs(arch-res))<1e-7)
kn_run2_assert_guard()
