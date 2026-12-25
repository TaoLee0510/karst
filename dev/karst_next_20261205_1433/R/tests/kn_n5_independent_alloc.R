source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
source("R/kn_n2_integrals.R")
source("R/kn_n4_dense_model.R")
source("R/kn_n5_dense_model.R")
stopifnot(!length(commandArgs(TRUE)))
M <- function(x)mpfr(x,192L)
arch <- readLines("log/N5_20261216/denseTruth2/run.log")
for(i in 1:4) {
 d <- 4L*i
 y <- rep(c(.12,-.14,.16,-.18),length.out=d)
 z <- as.matrix(expand.grid(rep(list(0:1),d)))
 w <- rep(1,nrow(z)); proof<-M(rep(1,nrow(z)))
 for(j in seq(1,d,2)){
   group <- 1+z[,j]+2*z[,j+1L]
   b <- d5_pair(y[j:(j+1)],.35)
   w <- w*b$p[group]
   # Re-evaluate the bivariate normal as a marginal and a conditional
   # density, independently of the dense determinant implementation.
   label <- expand.grid(a=0:1,b=0:1)
   prior <- M(c(".95",".05"))
   v <- M(".01")^2 + M(".35")^2*(0:1)
   vy <- v+M(".05")^2
   first <- M(y[j]); second<-M(y[j+1]); off <- M(".35")*M(".05")^2
   x <- vy[1+label$a]; yy <- vy[1+label$b]
   conditional <- yy-off^2/x
   weight <- prior[1+label$a]*prior[1+label$b]*
      exp(-first^2/(2*x)-(second-off*first/x)^2/(2*conditional))/sqrt(x*conditional)
   proof <- proof*(weight/sum(weight))[group]
 }
 line <- strsplit(trimws(grep(paste0("^ENUM T21_",i," "),arch,value=TRUE))," +")[[1]]
 hash <- digest::digest(list(z,w),algo="sha256")
 stopifnot(hash==tail(line,1))
 gap <- max(abs(as.numeric(proof)-w))
 cat("N5_ALL_CHECKED",d,length(w),sum(w>=.01),gap,hash,"\n")
 stopifnot(gap<1e-12)
}
# N5 T22 uses the very same T18 target/reference evaluator in the N4 chart.
J <- matrix(0,36,36); s <- 1:35; J[cbind(s,s+1)]<-sqrt(s)
Q <- eigen(J+t(J),symmetric=TRUE)
for(p in c(.001,.01,.05,.10,.25)){
 priorCDF <- function(z)erfc(-(z-log(M(".01")))/(sqrt(M(2))*M("1.5")))/2
 pz <- priorCDF(log(M(c(".0001",".0002",".001",".01",".5"))))
 edge<-as.numeric((pz-pz[1])/(pz[5]-pz[1]))
 mass <- vapply(1:4,function(j){
   U<-cbind(Q$values,0,mean(edge[j:(j+1L)]))
   ell <- d4_ell(U,list(type=18,d=2,p=p),list(),1)
   as.numeric(sum(M(Q$vectors[1,]^2)*exp(M(ell))))*diff(edge)[j]
 },0)
 cat("N5_T22_IMPLEMENTED",p,sum(mass),mass[1]/sum(mass),"\n")
 stopifnot(abs(sum(mass)-2.7)<1e-10,abs(mass[1]/sum(mass)-p)<1e-12)
}
kn_run2_assert_guard()
