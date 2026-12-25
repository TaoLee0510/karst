source("R/kn_boot_guard.R")
source("R/tests/kn_n6_independent_dense.R")
source("R/kn_n2_integrals.R")
source("R/kn_n4_dense_model.R")
source("R/kn_n4_dense_sampler.R")
source("R/kn_n5_dense_model.R")
source("R/kn_n6_dense_model.R")
source("R/kn_n7_dense_model.R")
kn_run2_assert_guard()
options(digits=16)
dir <- "log/N7_20261216"
lines<-readLines(file.path(dir,"numericDense","run.log"))
archive<-readLines(file.path(dir,"denseTruth1","run.log"))
tokens<-function(x)strsplit(trimws(x)," +")[[1]]
dictionary<-function(lines,tag,index){
 lines<-grep(paste0("^",tag," "),lines,value=TRUE)
 v<-lapply(lines,tokens)
 setNames(v,vapply(v,function(x)paste(x[2:index],collapse="|"),""))
}
ref<-dictionary(lines,"N6REF",3);obs<-dictionary(lines,"N6OBS",2)
allw<-dictionary(lines,"N7FULL",3)
record<-dictionary(archive,"ENUM",3)
worst<-c(logZ=0,probability=0,allocAbs=0,allocRel=0,fullK=0,obs=0)
nalloc<-0;nr<-0
for(a in d7_cases(FALSE)){
 B<-matrix(a$y,2)
 pairkey<-apply(B,2,paste,collapse=",")
 kind<-match(pairkey,unique(pairkey));Y<-lapply(which(!duplicated(pairkey)),function(i)as.character(B[,i]))
 maps<-shape(a$d,kind)
 K<-rowSums(maps$tab%%2+maps$tab%/%2)
 for(tt in d6_times){
   ix<-paste(a$id,tt,sep="|");r<-d7_reference(a,tt,show=FALSE)
   entry<-record[[ix]]
   stopifnot(identical(tail(entry,1),digest::digest(r$alloc,algo="sha256")))
   f<-ref[[ix]];logZ<-as.numeric(f[5]);mass<-as.numeric(tail(f,-6))
   if(a$id%in%c("T28_1","T30_1")){
      w<-as.numeric(tail(allw[[ix]],-3))
   } else {
      ww<-do.call(c,lapply(Y,function(y)do.call(c,pair(M(y),M(".01"),M(as.character(a$rho)),M(as.character(tt)))$w)))
      states<-M(rep(1,nrow(maps$key)))
      for(i in seq_along(ww))states<-states*ww[i]^maps$key[,i]
      w<-as.numeric(states[ maps$idx ]/sum(states*maps$mult))
   }
   law<-vapply(0:a$d,function(i)sum(w[K==i]),0)
   od<-if(tt==1)as.numeric(tail(obs[[a$id]],-2))-c(r$obs) else 0
   d<-c(abs(logZ-r$L),max(abs(mass-r$p)),max(abs(w-r$alloc)),max(abs(w/r$alloc-1)),max(abs(law-r$K)),max(abs(od)))
   stopifnot(length(mass)==length(r$p),length(w)==length(r$alloc))
   worst<-pmax(worst,d);nalloc<-nalloc+length(w);nr<-nr+1
 }
}
cat("N7_ARCHIVE",nr,nalloc,paste(names(worst),format(worst,digits=12),collapse="; "),"\n")
stopifnot(nr==56,max(worst)<1e-8)
# Integrate each offspring indicator over its uniform threshold intervals.
# Equal offsets across strata preserve each offspring's uniform marginal.
# A dyadic weight lattice makes this midpoint integral exact.
E<-new.env(parent=.GlobalEnv)
E$d4_systematic<-d4_systematic;environment(E$d4_systematic)<-E
F<-d7_resample;environment(F)<-E
perms<-function(v)if(!length(v))list(integer()) else unlist(lapply(v,function(x)lapply(perms(setdiff(v,x)),function(p)c(x,p))),recursive=FALSE)
for(w in list(c(0,1,5,10)/16,c(4,4,4,4)/16,c(0,0,0,1),c(1,2,3,10)/16)){
 n<-length(w)
 for(m in 1:3){
  orders<-if(m==1)perms(1:n) else list(1:n)
  for(o in orders){
   E$sample.int<-function(n) o
   counts<-integer(n)
   for(u in ((1:64)-.5)/64){
    E$runif<-function(n)rep(u,n)
    draws<-F(w,m)
    stopifnot(length(draws)==n,all(draws%in%1:n))
    counts<-counts+tabulate(draws,n)
   }
   stopifnot(all(counts==64*n*w))
  }
 }
}
cat("N7_RESETS exact expectations 4 weight configurations, 24 permutations for systematic, 64 offsets\n")
ids<-c(1,1,4,4,6,9,1); ww<-c(0,2,1,8,2,0,3)
for(s in list(1:7,c(1,3,6),3:7)){
 w<-ww[s];i<-ids[s];p<-do.call(c,lapply(unique(i),function(g)sum(M(w[i==g]))/sum(M(w))))
 expected<-as.numeric(c(1/sum(p*p),max(p),M(sum(p>0))))
 stopifnot(max(abs(expected-d7_ancestor(w,i)))<1e-13)
}
for(theta in list(c(1000,999,-5,-1000),c(-10000,-9999,-9998),c(0,0,0),c(-100000,0,1))){
 z<-exp(M(theta));m<-z/sum(z);logMean<-log(sum(z)/length(z))
 w<-d7_pool(theta);v<-seq_along(theta)^2
 stopifnot(abs(as.numeric(logMean)-w$L)<1e-10,max(abs(as.numeric(m)-w$w))<1e-11,
    abs(as.numeric(sum(m*v))-sum(w$w*v))<1e-10)
}
cat("N7_METRICS component founder ESS/max/share and extreme island evidence pooling passed\n")
kn_run2_assert_guard()
