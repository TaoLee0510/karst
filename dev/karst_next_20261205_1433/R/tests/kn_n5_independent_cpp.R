source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
dyn.load(Sys.getenv("KN_N4_SO"))
options(digits=15,width=220)
stopifnot(!length(commandArgs(TRUE)))
ref <- strsplit(trimws(grep("^N5SPARSE_REF ",readLines("log/N5_20261216/numericSlices3/run.log"),value=TRUE))," +")
for(kind in c("control","B1")){
 B <- n4_make(3L,kind)
 for(row in Filter(function(x)x[2]==kind,ref)){
   X <- matrix(B$x); Z <- matrix(B$z); i <- as.integer(row[3]); Z[3]<-as.numeric(row[4])
   vals <- as.numeric(row[5:14])
   major <- seq_len(B$n)<=B$t$n_major
   W <- rowSums(B$C$b$S$y)*major; W<-W/sum(W)
   co <- 2*exp(B$t$log_self)-1
   g <- X[B$V$g]; A<-(1-W[i])*co[i]; shift<--sum((W*co*exp(g))[-i])
   trend <- c(B$D%*%X[B$V$coef])[i]
   r <- matrix(c(0,-.7,.4)*exp(Z[3]),3L,1L)
   lv <- .Call("n5_cond",X,Z,B$cfg,i,r)
   native <- vapply(r[,1],function(e){
     y <- B$C$b$X; y[B$C$b$u[-B$C$it]]<-X; y[B$C$b$z]<-Z
     y[B$C$b$u[-B$C$it][B$V$g[i]]]<-trend+e
     n3_exact_level(B$C,y)
   },0)
   offset <- native[1]-lv[4]
   stopifnot(max(abs(native-lv[4:6]-offset))<1e-7)
   for(fine in if(kind=="B1")c(1L,2L,-2L) else c(1L,2L)){
     val <- .Call("n5_rb",X,Z,B$cfg,i,1.,A,shift,fine)
     # Central left inverse for an atom also checked below.
     actual <- c(val[[2]][5]+offset,val[[1]][c(1:4,6)])
     expected <- vals[1:6]
     gap <- max(abs(actual-expected)/pmax(1,abs(expected)))
     cat("N5_CPP_CONDITIONAL",kind,i,fine,gap,abs(actual-expected),"\n")
     stopifnot(gap<1e-7)
     if(fine>0){
       pgap <- abs(val[[1]][7]-vals[10])
       cat("N5_CPP_BRANCH",kind,i,fine,pgap,"\n")
       stopifnot(pgap<1e-7)
     }
   }
   neg <- .Call("n5_rb",X,Z,B$cfg,i,1.,-A,-shift,2L)[[1]]
   nr <- c(-vals[2],vals[3],1-vals[4],-vals[6],-vals[5])
   atom <- .Call("n5_rb",X,Z,B$cfg,i,1.,0.,0.,2L)[[1]]
   stopifnot(max(abs(neg[c(1:4,6)]-nr))<1e-7,max(abs(atom[1:6]))<1e-7)
   sym <- .Call("n5_rb",cbind(X,X),cbind(Z,Z),B$cfg,i,c(.5,.5),c(A,-A),c(shift,-shift),2L)[[1]]
   stopifnot(max(abs(c(sym[1],sym[2]-(vals[3]+vals[2]^2),sym[3]-.5,sym[4]+sym[6])))<1e-7)
 }
}
kn_run2_assert_guard()
