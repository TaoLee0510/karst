source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
options(digits=16)
stopifnot(!length(commandArgs(TRUE)))
bits <- 192L
M <- function(x) mpfr(x,bits)
Phi <- function(x) erfc(-x/sqrt(M(2)))/2
phi <- function(x) exp(-x*x/2)/sqrt(2*Const("pi",bits))
N <- M(qnorm(.975))
for(j in 1:3)N <- N-(Phi(N)-M(".975"))/phi(N)
E <- log(M("2.7"))
emit <- function(id,logZ,p,obs){
 cat("N5REF",id,"logF",as.numeric(logZ),"p",as.numeric(p),"obs",as.numeric(obs),"\n")
}
groups <- list()
for(i in 1:4){
 d <- c(16,32,64,128)[i]
 mu <- M("-.25")+M(".60")*(0:(d-1))/(d-1)
 s <- M(".15")
 a <- exp(mu+s^2/2)
 obs <- c(a-1,a^2*expm1(s^2),Phi(mu/s),expm1(mu-s*N),expm1(mu+s*N))
 emit(paste0("T19_",i),E,1,obs)
}
# Truncated standard-normal quadrature on unit panels.
quad <- function(n,limit) {
 t <- M(cos(pi*((1:n)-.25)/(n+.5)))
 for(i in 1:6) {
  a <- M(rep(1,n)); b <- t
  for(k in 2:n){c0 <- ((2*k-1)*t*b-(k-1)*a)/k; a <- b; b <- c0}
  der <- n*(a-t*b)/(1-t*t); t <- t-b/der
 }
 coef <- 1/((1-t*t)*der^2)
 lo <- seq(-limit,limit-1)
 x <- do.call(c,lapply(lo,function(l)M(l)+(1+t)/2))
 list(x=x,w=do.call(c,rep(list(coef),length(lo)))*phi(x))
}
invert <- function(f,p,b=c(-6,6))uniroot(function(t)as.numeric(f(M(t))-M(p)),b,tol=3e-13)$root
d20 <- function(c1,g) {
 s <- M(".15"); rho <- M(".4"); c2 <- M(".35")
 a <- M(".10"); b <- M("-.08")
 avg1 <- exp(a+s*s/2); avg2 <- exp(b+s*s/2)
 mu <- c1*avg1-c2*avg2
 var <- (c1^2*avg1^2+c2^2*avg2^2)*expm1(s^2)-2*c1*c2*avg1*avg2*expm1(s*s*rho)
 e1 <- exp(a+s*g$x)
 pred <- b+rho*s*g$x
 cdf <- function(t){
  cut <- (c1*e1-t)/c2
  positive <- cut>0
  out <- M(rep(1,length(cut)))
  out[positive] <- Phi((pred[positive]-log(cut[positive]))/(s*sqrt(1-rho^2)))
  sum(g$w*out)
 }
 q <- c(invert(cdf,".025"),invert(cdf,".975"))
 pos <- as.numeric(1-cdf(M(0)))
 c(as.numeric(c(mu/4,-3*mu/4,var/16,9*var/16)),pos,1-pos,
   q[1]/4,-3*q[2]/4,q[2]/4,-3*q[1]/4)
}
g1 <- quad(16,10); g2 <- quad(24,12)
for(i in 1:3){
 c1 <- M(c(".8","-.8","0")[i])
 a <- d20(c1,g1); b <- d20(c1,g2)
 stopifnot(max(abs(a-b))<1e-9)
 emit(paste0("T20_",i),E,1,b)
}
# Independent bivariate Gaussian convolution in probability space.
# Category order (00,10,01,11) puts residual 1 at the lowest bit.
blocks <- function(y1,y2) {
 obsvar <- M(".05")^2; off <- M(".35")*obsvar
 prior <- c(M(".01")^2,M(".01")^2+M(".35")^2)
 u <- c(1,2,1,2); v <- c(1,1,2,2)
 pu <- prior[u]; pv <- prior[v]
 xx <- pu+obsvar; yy <- pv+obsvar
 det <- xx*yy-off^2
 invu <- (yy*y1-off*y2)/det; invv <- (xx*y2-off*y1)/det
 base <- exp(-(y1*invu+y2*invv)/2)/(2*Const("pi",bits)*sqrt(det))
 label <- M(c(".95",".05"))
 mass <- base*label[u]*label[v]
 list(raw=mass,w=mass/sum(mass),mu=list(pu*invu,pv*invv),
      var=list(pu*(1-pu*yy/det),pv*(1-pv*xx/det)))
}
lnmix <- function(w,m,s2) {
 m1 <- sum(w*exp(m+s2/2)); m2 <- sum(w*exp(2*m+2*s2))
 cdf <- function(x)sum(w*Phi((x-m)/sqrt(s2)))
 bracket <- range(as.numeric(c(m-11*sqrt(s2),m+11*sqrt(s2))))
 c(as.numeric(m1-1),as.numeric(m2-m1^2),as.numeric(1-cdf(M(0))),
   expm1(invert(cdf,".025",bracket)),expm1(invert(cdf,".975",bracket)))
}
b1 <- blocks(M(".12"),M("-.14")); b2 <- blocks(M(".16"),M("-.18"))
for(i in 1:4) {
 d <- c(4,8,12,16)[i]; weights <- M(1); obs <- marg <- list()
 for(j in seq_len(d/2)){
  b <- if(j%%2) b1 else b2
  weights <- do.call(c,lapply(1:4,function(k)weights*b$raw[k]))
  for(k in 1:2)obs[[2*j-2+k]] <- lnmix(b$w,b$mu[[k]],b$var[[k]])
 }
 Z <- sum(weights); w <- weights/Z; ids <- 0:(length(w)-1)
 for(j in 1:d) marg[[j]] <- sum(w[bitwAnd(ids,bitwShiftL(1L,j-1L))>0])
 joint <- sum(w[bitwAnd(ids,3L)==3L])
 active <- w>=M(".01")
 emit(paste0("T21_",i),E+log(Z),c(do.call(c,marg),joint,w[active],sum(w[!active])),do.call(rbind,obs))
 cat("ENUM_INDEPENDENT",d,length(w),as.numeric(sum(w)),sum(active),as.numeric(sum(w[active])),as.numeric(sum(w[!active])),as.numeric(min(w)),as.numeric(max(w)),"\n")
 product <- rep(list(b1$w,b2$w),d/4)
 # Independently decode each binary allocation rather than expanding blocks.
 decoded <- M(rep(1,length(w)))
 for(j in seq_along(product))decoded <- decoded*product[[j]][1L+bitwAnd(bitwShiftR(ids,2*(j-1L)),3L)]
 stopifnot(as.numeric(max(abs(w-decoded)))<1e-44,as.numeric(abs(1-sum(w)))<1e-44)
}
bounds <- log(M(c(".0001",".0002",".001",".01",".5")))
prior <- Phi((bounds-log(M(".01")))/M("1.5"))
reg <- diff(prior)/sum(diff(prior)); s <- M(".16")
for(i in 1:5) {
 p <- M(c(".001",".01",".05",".1",".25")[i])
 mass <- c(p,(1-p)*reg[-1]/sum(reg[-1]))
 f1 <- lnmix(c(p,1-p),c(3*s,M(0)),c(s*s,s*s))
 f2 <- lnmix(M(1),M(0),s*s)
 emit(paste0("T22_",i),E,mass,rbind(f1,f2))
}
kn_run2_assert_guard()
