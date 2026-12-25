source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
source("R/kn_n2_integrals.R")
source("R/kn_n4_dense_model.R")
stopifnot(!length(commandArgs(TRUE)))
options(digits=16)
arch <- strsplit(trimws(readLines("log/N4_20261216/denseTruth1/run.log"))," +")
case_row <- function(type,i) {
 id <- paste0("T",type,"_",i)
 s <- Filter(function(x)identical(x[1:2],c("REFERENCE",id)),arch)[[1]]
 k <- match("obs",s)
 list(id=id,d=as.integer(s[3]),L=as.numeric(s[match("logF",s)+1]),
      p=as.numeric(s[(match("p",s)+1):(k-1)]),obs=as.numeric(s[-seq_len(k)]))
}
audit <- function(r,L,p,obs) {
 checked <- as.numeric(c(L,mpfr(as.numeric(p),bits),mpfr(as.numeric(obs),bits)))
 logrow <- c(r$L,r$p,r$obs)
 stopifnot(length(logrow)==length(checked))
 err <- max(abs(checked-logrow)/pmax(1,abs(checked)))
 cat("REFERENCE_CHECK",r$id,bits,err,"\n")
 stopifnot(is.finite(err),err<=1e-7)
}
M <- function(v)mpfr(v,bits)
Phi <- function(x) erfc(-x/sqrt(M(2)))/2
phi <- function(x) exp(-x*x/2)/sqrt(2*Const("pi",bits))
quant <- function(fn,p,bracket)uniroot(function(x)as.numeric(fn(M(x))-p),bracket,tol=1e-13)$root
mix <- function(w,mu,sd) {
 avg <- sum(w*mu)
 cdf <- function(q)sum(w*Phi((q-mu)/sd))
 bracket <- range(as.numeric(c(mu-12*sd,mu+12*sd)))
 c(as.numeric(avg),as.numeric(sum(w*(sd^2+(mu-avg)^2))),as.numeric(1-cdf(0)),
   quant(cdf,M(".025"),bracket),quant(cdf,M(".975"),bracket))
}
# Gauss-Legendre in z, with exact decimal bounds and MPFR weights.
gauss <- function(n) {
 x <- M(cos(pi*((1:n)-.25)/(n+.5)))
 for(i in 1:6){
  a <- M(rep(1,n)); b <- x
  for(k in 2:n){ nu <- ((2*k-1)*x*b-(k-1)*a)/k; a <- b; b <- nu }
  der <- n*(a-x*b)/(1-x*x)
  x <- x-b/der
 }
 list(x=x,w=2/((1-x*x)*der^2))
}
for(bits in c(128L,224L)) {
 L <- log(M("2.7"))
 N <- qnorm(.975)
 # Invert Phi with MPFR residual correction; use a single standardized inverse.
 for(i in 1:3)N <- N-(Phi(N)-M(".975"))/phi(N)
 for(i in 1:4) {
  r <- case_row(15,i); d <- r$d
  mu <- c(M("-.4")+M(".9")*(0:(d-1))/(d-1),M("-.9"))
  sd <- c(M(rep(1,d)),sqrt(2*(1-M(".7")^(d-1))))
  audit(r,L,1,c(mu,sd^2,Phi(mu/sd),mu-N*sd,mu+N*sd))
 }
 # Compute the evidence and allocation weights by dynamic binary expansion,
 # multiplying convolved likelihood factors in ordinary MPFR probability space.
 s2 <- c(M(".01")^2,M(".01")^2+M(".35")^2); v <- M(".05")^2
 y4 <- M(c(".12","-.14",".16","-.18"))
 for(i in 1:3) {
  r <- case_row(17,i); d <- r$d; weights <- M(1)
  probs <- means <- marg_summary <- list()
  for(j in 1:d) {
   y <- y4[1+(j-1)%%4]
   f <- M(c(".95",".05"))*phi(y/sqrt(s2+v))/sqrt(s2+v)
   weights <- c(weights*f[1],weights*f[2])
   probs[[j]] <- f/sum(f)
   means[[j]] <- y*s2/(s2+v)
   post_sd <- sqrt(s2*v/(s2+v))
   marg_summary[[j]] <- if(j<=4)mix(probs[[j]],means[[j]],post_sd) else marg_summary[[j-4]]
  }
  Z <- sum(weights); weights <- weights/Z
  indices <- 0:(2^d-1)
  bits_at <- function(j)bitwAnd(indices,bitwShiftL(1L,j-1))!=0
  marg <- do.call(c,lapply(1:d,function(j)sum(weights[bits_at(j)])))
  pair <- sum(weights[bits_at(1)&bits_at(2)])
  grid <- expand.grid(i=1:2,j=1:2)
  pp <- probs[[1]][grid$i]*probs[[2]][grid$j]
  contrast <- mix(pp,means[[1]][grid$i]-means[[2]][grid$j],sqrt(post_sd[grid$i]^2+post_sd[grid$j]^2))
  active <- weights>=M(".01")
  audit(r,L+log(Z),c(marg,pair,weights[active]),rbind(do.call(rbind,marg_summary),contrast))
  prod <- d4_ref(data.frame(id=r$id,type=17,d=d,held=FALSE))
  fullgap <- max(abs(prod$w-as.numeric(weights)))
  cat("ALL_ALLOCATIONS",d,bits,length(weights),sum(active),as.numeric(sum(weights[!active])),as.numeric(sum(weights[active])),as.numeric(log(Z)+L),fullgap,"\n")
  stopifnot(length(prod$w)==length(weights),fullgap<1e-12,
            as.numeric(abs(1-sum(weights)))<1e-29)
 }
 bounds <- log(M(c(".0001",".0002",".001",".01",".5")))
 center <- log(M(".01")); spread <- M("1.5")
 std <- (bounds-center)/spread
 lower <- Phi(std[-5]); upper <- Phi(std[-1]); Q <- upper-lower
 g <- gauss(if(bits==128L)24L else 40L)
 for(type in c(16L,18L)) for(i in seq_len(if(type==16)3L else 5L)) {
  r <- case_row(type,i); d <- r$d
  masses <- Q/sum(Q)
  if(type==18) {
   p <- M(c(".001",".01",".05",".10",".25")[i])
   masses <- c(p,(1-p)*Q[-1]/sum(Q[-1]))
  }
  # Exact first two moments conditional on each truncated normal interval.
  da <- phi(std[-5]); db <- phi(std[-1])
  m1 <- (da-db)/Q; m2 <- 1+(std[-5]*da-std[-1]*db)/Q
  ez <- center+spread*sum(masses*m1)
  vz <- spread^2*(sum(masses*m2)-sum(masses*m1)^2)
  zcdf <- function(q){
   whichbin <- findInterval(as.numeric(q),as.numeric(bounds),all.inside=TRUE)
   before <- if(whichbin==1)0 else sum(masses[seq_len(whichbin-1)])
   before+masses[whichbin]*(Phi((q-center)/spread)-lower[whichbin])/Q[whichbin]
  }
  zstat <- c(as.numeric(ez),as.numeric(vz),0,quant(zcdf,M(".025"),as.numeric(range(bounds))),
             quant(zcdf,M(".975"),as.numeric(range(bounds))))
  if(type==16) {
   nodes <- weights <- list()
   for(j in 1:4) {
    width <- (bounds[j+1]-bounds[j])/2
    nodes[[j]] <- bounds[j]+width*(1+g$x)
    weights[[j]] <- g$w*width*phi((nodes[[j]]-center)/spread)/(sum(Q)*spread)
   }
   w <- do.call(c,weights); u <- do.call(c,nodes)
   stopifnot(as.numeric(abs(sum(w)-1))<1e-12)
   first <- mix(w,M(0)*u,exp(u-center))
   second <- first
   second[c(1,4,5)] <- second[c(1,4,5)]/sqrt(d)
   second[2] <- second[2]/d
  } else {
   first <- mix(c(p,1-p),M(c(3,0)),M(c(1,1)))
   second <- c(0,1,.5,-as.numeric(N),as.numeric(N))
   cat("LOW_TAIL",r$id,bits,as.numeric(masses[1]),as.numeric(ez),first[3:5],"\n")
  }
  audit(r,L,masses,rbind(first,second,zstat))
 }
}
kn_run2_assert_guard()
