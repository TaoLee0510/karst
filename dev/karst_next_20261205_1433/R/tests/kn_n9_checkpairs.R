source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=12,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
stopifnot(nzchar(Sys.getenv("KN_N4_SO")))
dyn.load(Sys.getenv("KN_N4_SO"))
source("R/kn_n4_modes.R")
source("R/kn_n4_smc.R")
stopifnot(is.loaded("n5_cond"))
source("R/kn_n5_cdf.R")
source("R/kn_n5_moves.R")
source("R/kn_n5_bridge.R")
source("R/kn_n5_series.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n6_series.R")
source("R/kn_n7_path.R")
source("R/kn_n7_alloc.R")
source("R/kn_n7_integrate.R")
stopifnot(is.loaded("n7_label"))
source("R/kn_n7_series.R")
source("R/kn_n8_cdf.R")
source("R/kn_n8_path.R")
source("R/kn_n8_evidence.R")
options(digits=16,width=260)
source("R/kn_n8_pilot.R")
source("R/kn_n8_draw.R")
source("R/kn_n8_measure.R")
source("R/kn_n8_series.R")

root<-"log/N9_20261216"
old<-"log/N8_20261216"
np<-0L;na<-0L;nc<-0L
eq<-function(x,y) isTRUE(all.equal(as.vector(x),as.vector(y),tolerance=0))
A<-B<-C<-D<-0
for(ph in c("main","fixed2","fixed3"))for(dd in c(12,32))for(n in c(256L,1024L,4096L)){
  key<-paste0(ph,"_",dd,"_B1")
  get9<-function(j)readRDS(file.path(root,"main9",paste0(key,"_",j,"_",n,".rds")))
  a<-get9(1L)
  prev<-readRDS(file.path(old,paste0(if(ph=="main")"joint" else "fixed",dd),paste0("sample_",ph,"_",dd,"_6_",n,".rds")))
  stopifnot(eq(prev$id,a$id),eq(2^(0:(dd-1))%*%prev$b,a$code),eq(prev$fit$weights$J,a$J))
  mm<-prev$fit$weights$M
  A<-max(A,abs(a$w-mm[,ncol(mm)]))
  for(s in 1:3){
    z<-prev$fit$curves[[s]]$fit
    B<-max(B,abs(a$curves[[s]]$fit[1:6,c(1:4,17)]-z[1:6,c(1:4,ncol(z))]))
  }
  na<-na+1L
  Z<-lapply(1:4,function(i)readRDS(file.path(root,"power9",paste0(key,"_",n,"_",i,".rds")))$L)
  for(j in 1:3){
    h<-get9(c(1,3,5)[j]);q<-get9(c(4,6,7)[j])
    for(f in c("id","G","J","code"))stopifnot(eq(h[[f]],q[[f]]))
    for(s in 1:3)stopifnot(eq(h$curves[[s]]$mask,q$curves[[s]]$mask))
    stopifnot(length(h$w)==4*n)
    for(i in 1:4){
       ii<-(i-1L)*n+seq_len(n)
       mol<-Z[[i]]
       for(k in 1:8){
          col<-mol[,k]
          D<-max(D,abs(c(n4_lse(col),exp(col-n4_lse(col)))-q$start[[i]][c(1,10+seq_along(col)-1),k]))
          nc<-nc+1L
       }
       for(l in seq_len(nrow(mol))){
          jj<-ii[h$J[ii]==l]
          stopifnot(length(jj)>0)
          u<-h$w[jj];v<-q$w[jj]
          C<-max(C,abs(u/sum(u)-v/sum(v)))
       }
    }
    np<-np+1L
  }
}
cat("RECHECK9",na,np,nc,A,B,C,D,"\n")
stopifnot(na==18L,np==54L,nc==1728L,max(A,B,C,D)<1e-7)
kn_run2_assert_guard()
cat("END9 checkpairs\n")
