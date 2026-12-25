source("R/tests/kn_n10_dense_init.R")
source("R/kn_n10_dense_pilot.R")
# The installed GMP binary emits an R patch-version notice during load.
options(warn=1)
source("log/N2_20261215/independent/init.R")
options(warn=2)
kn_run2_assert_guard()
options(digits=16)
ref <- read.delim("log/N10_20261216/numericTruth/reference.tsv")
nLayout <- 0;err <- 0;minSlack <- Inf
for(a in d10_cases()){
 nc <- a$nc;H <- a$H
 rr <- subset(ref,id==a$id & t==1 & K==-1)
 mass <- as.numeric(rr[1,paste0("c",0:(nc-1L))])
 parts <- outer(mass,seq_len(2*a$d),function(x,j)(.04+x)^(.15*j))
 parts <- sweep(parts,2,colSums(parts),"/")
 W <- sapply(seq_len(nc),function(j){v<-seq_len(61)^(.02*j);mass[j]*v/sum(v)})
 A <- sapply(1:4,function(j){v<-(seq_len(H)+.38*j)^(j-2);v/sum(v)})
 tr <- list(alloc=A,mass=mass,parts=parts,W=W,pick=rep(TRUE,nc),priority=rev(mass))
 for(B in 0:6)for(A in 0:3)for(m in c(2,4))for(n in c(256,1024)){
   v <- d10_layout(a,tr,n,A,B,m)
   stopifnot(sum(vapply(v$tab,"[[",0,"u"))*m==n)
   M <- matrix(0,H,nc)
   for(k in seq_len(H)){
     hh <- Filter(function(x)x$k==k,v$tab);ids <- which(a$K==k-1);nt <- v$N[k]
     for(g in hh){
       M[k,g$ids] <- M[k,g$ids]+g$lambda
       stopifnot(g$u>=2,all(g$ids%in%ids),abs(g$p-sum(a$prior[g$ids]))<1e-13)
       if(g$rem&&B%in%2:4){
         total <- colSums(parts[ids,,drop=FALSE]);conditional <- colSums(parts[g$ids,,drop=FALSE])/total
         w <- rowSums(W[,g$ids,drop=FALSE]);e <- sum(w)^2/sum(w*w)
         f <- c(.7,.85,.7+.2*min(1,max(sum(mass[g$ids])/sum(mass[ids]),conditional,1-e/50)))[B-1]
         minSlack <- min(minSlack,g$u/nt-f)
         stopifnot(abs(f-g$floor)<1e-13,g$u+1e-10>=nt*f)
       }
     }
     if(B>=5&&nt>=6){
       f <- c(.75,.5)[B-4]
       whole <- Filter(function(g)g$path=="whole",hh)
       split <- Filter(function(g)g$path!="whole",hh)
       stopifnot(length(whole)==1L,identical(whole[[1]]$ids,ids),whole[[1]]$lambda==f,
                 all(vapply(split,"[[",0,"lambda")==1-f),
                 identical(sort(unlist(lapply(split,"[[","ids"))),ids))
     }
   }
   err <- max(err,abs(M-t(outer(a$K,0:(H-1),"=="))))
   nLayout <- nLayout+1L
 }
 # Multiprecision direct branch-density normalization with a mixed set of
 # exact and remainder children, including narrow-scale T42 residuals far out.
 sets <- unlist(lapply(split(seq_len(nc),a$K),function(v)if(length(v)>1)list(head(v,1),tail(v,-1)) else list(v)),recursive=FALSE)
 sub <- rep(seq_along(sets),each=3)
 code <- vapply(sub,function(j)sets[[j]][1],0L)
 b <- a$bits[code,,drop=FALSE]
 set.seed(195+nc);e <- matrix(rnorm(length(b)),nrow(b))*sqrt(a$sigma^2+.35^2*b)
 w <- seq_along(code)/sum(seq_along(code))
 v <- d10_cond(a,list(g=list(z=b,x=rep(log(a$sigma),length(w)),e=e),groups=sets,sub=sub,W=w,L=0))
 direct <- matrix(0,length(w),nc)
 for(i in seq_along(w)){
   ids <- sets[[sub[i]]]
   logp <- do.call(c,lapply(ids,function(j){
     z <- a$bits[j,];s <- sqrt(mpfr(as.character(a$sigma),128)^2+mpfr(".35",128)^2*z)
     sum(-log(s)-mpfr(e[i,],128)^2/(2*s^2)+log(mpfr(ifelse(z,".05",".95"),128)))
   }))
   p <- exp(logp-max(logp));direct[i,ids]<-as.numeric(p/sum(p))*w[i]
 }
 err <- max(err,abs(direct-v$W))
}
rec <- readLines("log/N10_20261216/numericTruth/run.log")
tok <- strsplit(grep("^TAIL_ASSIGN T39 site 1 side 2 ",rec,value=TRUE)," +")[[1]]
alloc <- scan(text=paste(tok[(match("alloc",tok)+1):length(tok)],collapse=" "),quiet=TRUE)
v <- rep(alloc/256,each=256);id <- seq_along(v);id[rep((0:15)%%2==1,each=256)] <- 0L
f <- tapply(v,id,sum)
control <- c(sum(v)^2/sum(v*v),sum(f)^2/sum(f*f),max(f)/sum(f))
arch <- readLines("log/N10_20261216/denseTruth1/run.log")
plant <- scan(text=sub("^PLANTED T39 ","",grep("^PLANTED T39 ",arch,value=TRUE)),quiet=TRUE)
stopifnot(max(abs(control-plant))<1e-7,err<1e-10)
cat("DENSE_CONTROL layouts",nLayout,"mask/coverage error",err,"minimum floor slack",minSlack,
    "T39 planted particle ESS, founder ESS, top",control,"\n")
kn_run2_assert_guard()
