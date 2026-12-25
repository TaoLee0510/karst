source("R/kn_boot_guard.R")
source("R/tests/kn_n7_ancestor.R")
source("R/kn_n7_integrate.R")
kn_run2_assert_guard()
options(digits=16)
lines<-grep("^LOCAL_TRUTH ",readLines("log/N7_20261216/numericLocal2/run.log"),value=TRUE)
stopifnot(length(lines)==3)
fields<-c("d1_i","d1_K0","d2_i","d2_j","d2_11","d2_K0")
for(line in lines){
 u<-strsplit(trimws(line)," +")[[1]]
 s<-as.numeric(u[2]);expected<-as.numeric(u[4:9])
 z<-B$z;z[3]<-log(s)
 U<-list(X=matrix(B$x),z=matrix(z),w=1,b=matrix(FALSE,B$n,1))
 got<-z7_local(B,U)
 delta<-unname(got[fields])-expected
 cat("SPARSE_POSTERIOR",s,"max",max(abs(delta)),"delta",delta,"productionRefinement",got["d2_gap"],"order",got["order"],"\n")
 stopifnot(all(is.finite(delta)),max(abs(delta))<1e-7)
}
kn_run2_assert_guard()
