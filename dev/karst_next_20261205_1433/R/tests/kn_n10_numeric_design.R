source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n4_smc.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n8_path.R")
source("R/kn_n8_pilot.R")
source("R/kn_n9_partition.R")
source("R/kn_n10_design.R")
kn_run2_assert_guard()
options(digits=16)
root <- "log/N10_20261216/train10"
train <- unlist(lapply(file.path(root,paste0("lane",0:5,".log")),readLines),use.names=FALSE)
tr <- read.table(text=grep("^TRAIN10 ",train,value=TRUE),stringsAsFactors=FALSE)
rest <- read.table(text=grep("^REST10 ",train,value=TRUE),stringsAsFactors=FALSE)
S <- rep(0,3); tests <- 0L
for(key in unique(tr[,2])){
 P <- readRDS(file.path(root,paste0(key,".rds"))); d <- if(grepl("32",key))32L else 12L
 B <- list(n=d,fixed=!startsWith(key,"main"),kp=c(dbinom(0:2,d,.05),pbinom(2,d,.05,lower.tail=FALSE)),hp=c(.13,.29,.36,.22),z=rep(log(.01),3))
 fil <- tr[tr[,2]==key,];fil <- fil[order(fil[,3]),]
 a <- as.matrix(fil[,10:15]); ne <- as.matrix(fil[,16:21]); top <- as.matrix(fil[,22:27])
 deficit <- 1+0*a
 for(i in 1:nrow(a))for(j in 1:ncol(a))if(a[i,j]>=.01)deficit[i,j]<-max(1,10/max(ne[i,j],1),top[i,j]/.25)
 score <- cbind(apply(a,1,max),apply(deficit,1,max)-1,
              (sqrt(apply(a*deficit,1,max))+sqrt(fil[,4])*fil[,5])/fil[,6])
 norm <- sweep(score+1e-8,2,colSums(score+1e-8),"/")
 S[1] <- max(S[1],abs(norm-P$allocation))
 h <- rest[rest[,2]==key,];for(i in 1:nrow(h)){
  j <- h[i,3];l <- h[i,4]+1
  f <- .70+.20*(.4*h[i,5]+.4*h[i,6]+.2*max(0,1-h[i,7]/50))
  S[2] <- max(S[2],abs(f-P$remainder[[j]][l]),abs(f-h[i,8]))
 }
 g <- e8_grid(B)
 for(n in c(256L,1024L,4096L))for(A in 0:3)for(b in 0:4)for(r in if(n==1024L)c(2L,4L) else 2L){
  D <- t10_design(B,P,n,A,b,r);x <- D$T
  stopifnot(sum(x$count)==n,all(x$count>=2*r))
  for(j in seq_len(nrow(g))){
    h <- x[x$J==j,];selected <- h$code[h$code>=0];k <- h$k[1];rem <- nrow(h)
    counts <- if(k==4L)3:d else k-1L
    ones <- vapply(selected,function(z)sum((floor(z/2^(0:(d-1)))%%2)>0),0L)
    scale <- if(B$fixed)1 else B$hp[h$h[1]]
    mass <- function(k) .05^k*.95^(d-k)
    expected <- c(mass(ones),sum((choose(d,counts)-tabulate(match(ones,counts),length(counts)))*mass(counts)))*scale
    S[3] <- max(S[3],abs(h$m-expected))
    want <- switch(as.character(b),"0"=1,"1"=0,"2"=.7,"3"=.85,"4"=P$remainder[[j]][rem])
    stopifnot(all(ones%in%counts),h$count[rem]>=ceiling(want*sum(h$count)),
              identical(as.numeric(selected),as.numeric(head(P$keys[[j]],rem-1))),
              sum(h$count)>=if(A)floor(.75*h$base[1]) else h$base[1])
  }
  tests <- tests+1L
 }
}
cat("SPARSE_DESIGN",tests,"layouts; risk, floor, probability",S,"\n")
stopifnot(max(S)<1e-12)
# Test the actual path mixer using deterministic inputs whose two paths have
# different parent normalizers, counts and conditional observables. Conditional
# recombination is compared against a direct sum of unnormalized atom weights.
B <- list();P <- list()
env <- new.env(parent=.GlobalEnv)
env$t10_design <- function(B,P,n,A,b) list(n=n,b=b)
env$s9_run <- function(B,P,D,key,flag){
 n <- D$n;rank <- as.integer(flag);J <- rep(1:3,length.out=n)
 id <- seq_len(n);base <- id/ave(id,J,FUN=sum)
 L <- lapply(1:8,function(t){
     l <- c(-140,4.9,1.1)+rank*c(-2,3,-4)+sin((1:3)*t)
     q <- rbind((1:3)/10+rank/7,rep(.3,3))
     list(L=l,Q=q)
 })
 list(J=J,id=id,pop=rep(1:2,length.out=n),base=base,key=key,
   X=matrix(id,1),z=matrix(rep(0,3*n),3),b=matrix(rep(FALSE,3*n),3),F=matrix(id,n),cp=L)
}
D <- t10_defensive;environment(D) <- env
E <- 0
for(f in c(.75,.5)){
 W <- D(B,P,256,"synthetic",f)
 stopifnot(all(table(W$id)==1),max(W$pop)==4)
 for(i in 1:8){
   aa <- W$separate[[1]]$cp[[i]];bb <- W$separate[[2]]$cp[[i]]
   ea<-f*exp(mpfr(aa$L,160));eb<-(1-f)*exp(mpfr(bb$L,160))
   z <- ea+eb;pa <- as.numeric(ea/z);pb <- as.numeric(eb/z)
   Q <- sweep(aa$Q,2,pa,"*")+sweep(bb$Q,2,pb,"*")
   E <- max(E,abs(W$cp[[i]]$Q-Q),abs(W$cp[[i]]$L-as.numeric(log(z))),abs(W$cp[[i]]$rho-rbind(pa,pb)))
 }
 A <- W$separate[[1]];B2 <- W$separate[[2]]
 ref <- c(A$base*pa[A$J],B2$base*pb[B2$J])
 E <- max(E,abs(W$base-ref))
}
cat("DEFENSIVE max",E,"\n");stopifnot(E<1e-12)
kn_run2_assert_guard()
