source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
source("R/kn_n2_integrals.R")
source("R/kn_n4_dense_model.R")
options(digits=15)
stopifnot(!length(commandArgs(TRUE)))
dir <- "log/N4_20261216"
read_tag <- function(log,tag)strsplit(grep(paste0("^",tag," "),log,value=TRUE)," +")
dense <- readLines(file.path(dir,"denseCompare2","run.log"))
runs <- read_tag(dense,"RUN")
paths <- read_tag(dense,"PATH")
stopifnot(length(runs)==length(paths),length(paths)>0)
err <- 0; resets <- 0
for(j in seq_along(paths)) {
  u <- runs[[j]]; s <- paths[[j]]
  stopifnot(identical(u[c(2,4,5,6)],s[2:5]))
  h <- matrix(as.numeric(s[-(1:6)]),6)
  n <- as.numeric(s[4]); a <- as.integer(s[3])
  reset <- as.integer(a %in% 2:4 & h[4,]<n/2 & h[1,]<1)
  stopifnot(identical(as.integer(h[6,]),reset),tail(h[1,],1)==1,all(diff(h[1,])>0))
  if(a==5)stopifnot(max(abs(h[1,]-(1:12/12)^2))<1e-10)
  if(a %in% 2:4)stopifnot(min(h[3,])>=.8*n-1e-6)
  err <- max(err,abs(as.numeric(u[10])-sum(h[2,])),abs(as.numeric(u[11])-tail(h[4,],1)))
  resets <- resets+sum(reset)
}
cat("DENSE_FLOW runs",length(runs),"resetSteps",resets,"maxError",err,"\n")
stopifnot(err<1e-7)
for(panel in c("small","medium")) {
 log <- readLines(file.path(dir,panel,"run.log"))
 stream <- read_tag(log,"STREAM4"); bridge <- read_tag(log,"BRIDGE4")
 all <- split(bridge,vapply(bridge,"[","",2))
 err <- 0; resets <- 0L
 for(u in stream) {
  path <- all[[u[2]]]
  h <- vapply(path,function(s)as.numeric(s[3:8]),numeric(6))
  t <- h[2,]; ss <- strsplit(u[2],":",fixed=TRUE)[[1]]
  arm <- as.integer(ss[2]); n <- as.integer(ss[3])
  expected <- arm %in% 2:4 & t<1 & h[5,]<n/2
  actual <- vapply(path,function(s)as.logical(s[9]),TRUE)
  stopifnot(identical(unname(actual),unname(expected)),tail(t,1)==1)
  if(arm==5)stopifnot(max(abs(t-(1:32/32)^3))<1e-10)
  err <- max(err,abs(sum(h[4,])-as.numeric(u[4])),abs(sum(h[3,])-1))
  resets <- resets+sum(expected)
 }
 cat("SPARSE_FLOW",panel,"streams",length(stream),"resetSteps",resets,"maxError",err,"\n")
 stopifnot(err<1e-7)
}
# Independent finite-state exact AIS expectation. q is also used as the
# independence move, so detailed balance for the new bridge is explicit.
M <- function(x)mpfr(x,192)
q <- M(c(".2",".8")); target <- M(c("2.4",".3")); ratio <- target/q
weighted <- q
temps <- M(c("0",".1",".4","1"))
for(j in 2:4){
  weighted <- weighted*ratio^(temps[j]-temps[j-1])
  g <- q*ratio^temps[j]
  a12 <- q[2]*min(M(1),ratio[2]^temps[j]/ratio[1]^temps[j])
  a21 <- q[1]*min(M(1),ratio[1]^temps[j]/ratio[2]^temps[j])
  stopifnot(as.numeric(abs(g[1]*a12-g[2]*a21))<1e-40)
  weighted <- c(weighted[1]*(1-a12)+weighted[2]*a21,weighted[2]*(1-a21)+weighted[1]*a12)
}
stopifnot(max(abs(as.numeric(weighted-target)))<1e-40)
cat("EXACT_AIS",as.numeric(sum(weighted)),as.numeric(weighted/sum(weighted)),"\n")
# Bracket all sign-changing roots in one coordinate. The density derivative
# points inward outside the segment between zero and y.
for(y0 in c(.12,-.14,.16,-.18)){
 y <- M(y0); sd <- sqrt(M(c(".0001",".1226"))); v <- M(".0025")
 fun <- function(x){
  one <- M(".95")*exp(-x^2/(2*sd[1]^2))/sd[1]
  two <- M(".05")*exp(-x^2/(2*sd[2]^2))/sd[2]
  (y-x)*(one+two)/v-x*(one/sd[1]^2+two/sd[2]^2)
 }
 nodes <- seq(min(0,y0),max(0,y0),length.out=1001)
 sgn <- sign(as.numeric(fun(M(nodes))))
 intervals <- which(diff(sgn)!=0)
 root <- vapply(intervals,function(j)uniroot(function(x)as.numeric(fun(M(x))),nodes[c(j,j+1)],tol=1e-14)$root,0)
 mode <- sgn[intervals]>0
 cat("T17_STATIONARY",y0,"modes",root[mode],"between",root[!mode],"\n")
 stopifnot(length(root)==3,sum(mode)==2)
}
kn_run2_assert_guard()
