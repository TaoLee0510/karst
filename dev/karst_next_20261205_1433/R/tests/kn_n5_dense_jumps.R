source("R/kn_boot_guard.R")
source("R/tests/kn_n5_dense_init.R")
source("R/kn_n5_dense_sampler.R")
a <- subset(d5_cases(),id=="T21_1")
f <- d5_fit(a); ref <- d5_ref(a)
# Independent detailed balance check in the physical measure.
k <- f$k; b <- f$b
n2_seed("N5","flux")
e <- matrix(rnorm(4*96,.03,.07),96)
z <- matrix(runif(length(e)),96)<d4_broad(e)
joint <- function(e,z,t) {
  lr <- rowSums(matrix(d5_logr(e,z),nrow(e)))
  q <- rowSums(dnorm(e,rep(b$m,each=nrow(e)),rep(b$s,each=nrow(e)),log=TRUE))
  j <- rowSums(matrix(log(ifelse(z,.05,.95))+dnorm(e,0,d4_sd[1+z],log=TRUE),nrow(e)))+log(2.7)
  S <- .05^2*matrix(c(1,a$p,a$p,1),2)
  for(i in c(1,3)) {
    u <- sweep(e[,i:(i+1)],2,k$y[i:(i+1)])
    j <- j-log(2*pi)-.5*(log(det(S))+rowSums(u*(u%*%solve(S))))
  }
  t*j+(1-t)*(q+lr)
}
for(t in c(0,.25,.5,.75,.9,1))for(kind in c("A","B","C","D")) {
  h <- d5_propose(e,z,f,kind,t)
  if(is.null(h))next
  delta <- joint(h$e,h$z,t)-joint(e,z,t)
  x <- d5_level(h$e,k,b)-d5_level(e,k,b)
  logratio <- (t-as.integer(kind %in% c("B","C")))*x+h$ratio
  reverse <- switch(kind,A=joint(e,z,0)-joint(h$e,h$z,0),
    B=,C=joint(e,z,1)-joint(h$e,h$z,1),
    D=h$ratio+joint(e,z,0)-joint(h$e,h$z,0))
  gap <- max(abs(delta+reverse-logratio))
  cat("FLUX",t,kind,gap,"\n");stopifnot(gap<1e-7)
}
for(m in c(1,2,4))for(jump in c("A","BB","C","D","BBCD")) {
  start <- d4_clock()
  s <- sapply(1:4,function(r) {
    o <- d5_run(a,f,4,256,r,"Jscreen",jump,m)
    c(o$logF-ref$logF,d4_ess(o$w),max(o$w),o$anc,
     max(abs(colSums(o$w*d4_broad(o$x))-ref$p[1:4])))
  })
  cat("SCREEN",m,jump,"cpu",d4_clock()-start,"errors_ESS_weight_anc_mass",s,"\n")
}
kn_run2_assert_guard()
