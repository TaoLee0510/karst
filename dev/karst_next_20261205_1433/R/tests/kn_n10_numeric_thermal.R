source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n9_evidence.R")
source("R/kn_n10_thermal.R")
kn_run2_assert_guard()
options(digits=16)
mp <- function(x) mpfr(x,160L)
node <- c(0,.11,.36,.78,1)
prior <- mp(c(".01",".25",".74"))
energy <- mp(c("-11.33",".84","6.15"))
balance <- 0
for(i in 1:4)for(a in 1:3)for(b in 1:3){
  h <- function(x,y) prior[x]*prior[y]*exp(mp(node[i])*energy[x]+mp(node[i+1])*energy[y])
  s <- z10_ratio(node[i],node[i+1],as.numeric(energy[a]),as.numeric(energy[b]))
  l <- h(a,b)*exp(min(mp(0),mp(s)))
  r <- h(b,a)*exp(min(mp(0),mp(-s)))
  balance <- max(balance,abs(as.numeric(l/r-1)),abs(s-as.numeric(log(h(b,a)/h(a,b)))))
}
stopifnot(balance<1e-12)
# Physical walkers traverse the ladder according to independent adjacent swap attempts.
set.seed(997)
path <- matrix(0,81,5); path[1,] <- 1:5
for(i in 2:nrow(path)){
  from <- sample(1:4,1); path[i,] <- path[i-1,]
  who <- which(path[i,]%in%c(from,from+1L)); path[i,who] <- path[i,rev(who)]
}
count <- numeric(3)
for(j in 1:5){
  last <- NA_integer_; crossed <- FALSE
  for(pos in path[,j]){
    if(!pos%in%c(1,5))next
    if(!is.na(last)&&last!=pos){
      d <- if(pos==5)1 else 2
      count[d] <- count[d]+1
      if(crossed)count[3] <- count[3]+1
      crossed <- !crossed
    }
    last <- pos
  }
}
stopifnot(identical(as.numeric(z10_cycle(path)),count),count[3]>=1)
# Correlated temperatures within independent ladders, with unequal batch sizes.
make <- function(n,k,flip){
  native <- matrix(seq_len(n*k)/7,n,k)
  lapply(seq_along(node),function(i) (1+node[i])*sin(native+flip)+.07*native+
          cos(native/4+i/6)+rep((seq_len(k)-1.3)*.2,each=n)*i+flip)
}
A <- make(11,3,0); B <- make(13,5,.61)
normz <- -.803; d <- diff(node)
manual <- function(wa,wb){
  prop <- function(x,w)sum(colMeans(x)*w)
  F <- Br <- Rev <- TI <- numeric(4)
  mus <- sapply(A,prop,w=wa)
  for(i in 1:4){
    x <- A[[i]]*d[i]; y <- B[[i+1L]]*d[i]
    F[i] <- log(prop(exp(x),wa))
    Rev[i] <- -log(prop(exp(-y),wb))
    Br[i] <- uniroot(function(z) prop(plogis(x-z),wa)-prop(plogis(z-y),wb),range(c(x,y))+c(-3,3),tol=1e-14)$root
    TI[i] <- (mus[i]+mus[i+1])*d[i]/2
  }
  coarse <- sum(diff(node[c(1,3,5)])*(mus[c(1,3)]+mus[c(3,5)])/2)
  c(forward=normz+sum(F),bridge=normz+sum(Br),reverse=normz+sum(Rev),TI=normz+sum(TI),
    gap=sum(TI)-coarse,forward_bridge=sum(F-Br),forward_TI=sum(F-TI))
}
wA <- rep(1/3,3);wB <- rep(1/5,5)
se <- function(w,other,batch){
  est <- function(w) if(batch==1L)manual(w,other) else manual(other,w)
  g <- sapply(seq_along(w),function(i){
    v <- -w; v[i] <- v[i]+1
    (est(w+.00002*v)-est(w-.00002*v))/.00004
  })
  apply(g,1,var)/length(w)
}
ref <- manual(wA,wB); fit <- z10_est(node,A,B,normz)
expected <- sqrt(se(wA,wB,1L)+se(wB,wA,2L))
err <- max(abs(fit$mcse[names(expected)]-expected))
point <- max(abs(ref[1:5]-c(fit$logZ,fit$bridge,fit$reverse,fit$TI,fit$gap)))
cum <- function(x) sapply(1:ncol(x[[1]]),function(j)normz+sum(sapply(1:4,function(i)log(mean(exp(x[[i]][,j]*d[i]))))))
lr <- max(abs(c(cum(A)-fit$ladder,cum(B)-fit$ladder_B,diff(range(c(cum(A),cum(B))))-fit$ladder_spread)))
constant <- z10_diag(matrix(3,20,4))
stuck <- z10_diag(matrix(rep(1:4,each=20),20,4))
stopifnot(is.na(constant["rhat"]),is.infinite(stuck["rhat"]),point<1e-12,lr<1e-12,err<1e-7)
cat("THERMAL balance",balance,"up,down,returns",count,"point",point,"SE",err,"ladder",lr,"\n")
cat("MCSE independent",names(expected),as.numeric(expected),"\n")
kn_run2_assert_guard()
