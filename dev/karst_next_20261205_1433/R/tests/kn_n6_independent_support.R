source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
source("R/kn_n6_smc.R")
source("R/kn_n4_smc.R")
options(digits=16)
P <- function(x)mpfr(x,160L)
# A finite analogue with nontrivial shared interactions, branch and residual
# choices. Independent row-stochastic kernels need not be exact conditionals.
x <- expand.grid(first=0:3,second=0:3,background=0:1)
count <- (x$first%/%2)+(x$second%/%2)+x$background
K <- pmin(count,3)
S <- nrow(x)
energy <- P((x$first+2*x$second-x$background)^2)/16-P(x$first*x$second)/7
prior <- P(19)^(3-count)/P(20)^3/4
score <- function(t)prior*exp(P(t)*energy)
select <- function(i,m) {
 idx <- x$background==x$background[i]
 if(m==1L)idx <- idx & x$second==x$second[i]
 which(idx)
}
kernel <- function(i,m,t) {
 ix <- select(i,m)
 e <- P(x$first[ix]-x$second[i])^2/5
 if(m==2L)e <- e+P(x$second[ix]-x$first[i])/8
 q <- exp(-P(t)*e)+P(".02")
 out <- P(rep(0,S))
 out[ix] <- q/sum(q)
 out
}
for(m in 1:2) {
 t <- ".25"; tn <- ".75"
 A <- score(t); B <- score(tn)
 forward <- lapply(1:S,kernel,m=m,t=tn)
 reverse <- lapply(1:S,kernel,m=m,t=t)
 total <- raw <- P(0); maxBalance <- P(0)
 for(i in 1:S)for(j in select(i,m)) {
    f<-forward[[i]][j];r<-reverse[[j]][i]
    total<-total+A[i]/sum(A)*f*B[j]*r/(A[i]*f)
    raw<-raw+A[i]/sum(A)*f*B[j]/A[i]
    # Count-restricted MH rejects proposals leaving the class. Inside it,
    # verify stationary forward and reverse probability flow pointwise.
    if(K[i]==K[j]) {
      qij <- reverse[[i]][j];qji <- reverse[[j]][i]
      ab <- A[j]*qji/(A[i]*qij)
      maxBalance <- max(maxBalance,abs(A[i]*qij*min(P(1),ab)-A[j]*qji*min(P(1),1/ab)))
    }
 }
 gap <- abs(total-sum(B)/sum(A))
 cat("FINITE",m,"corrected",as.numeric(gap),"uncorrected",as.numeric(abs(raw-sum(B)/sum(A))),
       "restrictedBalance",as.numeric(maxBalance),"\n")
 stopifnot(gap<P("1e-38"),maxBalance<P("1e-38"),abs(raw-sum(B)/sum(A))>P(".001"))
}
# Actually exercise the SMC implementation's within-class normalisation and
# recombination, on a fully enumerated count-by-scale grid at equal N per class.
N <- 32L
gm <- vapply(0:3,function(k)as.numeric(sum(prior[K==k])),0)
pScale <- c(.01,.09,.3,.6)
g <- expand.grid(k=0:3,h=1:4);g$m <- gm[g$k+1]*pScale[g$h]
obs <- matrix(seq_len(N*nrow(g)),N)
L <- log1p((sin(obs*2/N)+1)^2+.025*rep(g$k,each=N)*rep(g$h,each=N))
lw <- rep(-log(N),length(obs))
le <- log(g$m)
for(tt in c(.1,.25,.5,.75,.9,.95,.99,1)) {
 d <- s6_norm(lw+c(tt*L),g)
 got <- s6_w(d$lw,le+d$inc,g)
 target <- P(rep(g$m,each=N))/N*exp(P(tt)*P(c(L)))
 err <- max(abs(P(got)-target/sum(target)))
 e <- abs(P(n4_lse(le+d$inc))-log(sum(target)))
 cat("CROSS",tt,"weight",as.numeric(err),"logZ",as.numeric(e),"\n")
 stopifnot(err<P("1e-14"),e<P("1e-14"))
}
kn_run2_assert_guard()
