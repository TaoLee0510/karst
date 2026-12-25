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
source("R/kn_n9_partition.R")
source("R/kn_n10_mix.R")
kn_run2_assert_guard()
options(digits=16)
B <- e8_case(3L)
n <- 96L
set.seed(100934)
V <- s6_start(B,n)
# Insert positive examples from all four count and scale regions.
Z <- V$Z
for(i in 1:n){
 k <- (i-1)%%4+1;h <- (i%/%4)%%4+1
 Z[3,i] <- qnorm(B$cuts[h]+(.01+.98*(i%%13)/12)*(B$cuts[h+1]-B$cuts[h]),r_m,1.5)
}
b <- matrix(FALSE,B$n,n)
for(i in 1:n){
 count <- (i-1)%%4
 if(count) b[1+((i+seq_len(count))%%B$n),i] <- TRUE
}
V <- s6_eval(B,s6_shared(B,Z),Z,matrix(rnorm(B$n*n),B$n)*s6_sd(Z,b),b)
k <- s6_k(b);h <- n4_band(Z);J <- k+4*(h-1)
keys <- lapply(1:16,function(j){
  vals <- sort(unique(p9_code(b[,J==j,drop=FALSE])))
  if(length(vals)>1L)head(vals,1L) else numeric()
})
info <- list(restricted=TRUE,j=J,keys=keys,idx=p9_child(p9_code(b),J,keys))
sdPhysical <- function(Z,b) sqrt(exp(2*matrix(Z[3,],nrow(b),ncol(b),byrow=TRUE))+.35^2*b)
labelled <- function(a) colSums(dnorm(a$E,0,sdPhysical(a$Z,a$b),log=TRUE)+ifelse(a$b,log(.05),log(.95)))
mix <- function(a){
 z <- matrix(a$Z[3,],nrow(a$b),ncol(a$b),byrow=TRUE)
 l <- log(.95)+dnorm(a$E,0,exp(z),log=TRUE)
 r <- log(.05)+dnorm(a$E,0,sqrt(exp(2*z)+.35^2),log=TRUE)
 mx <- pmax(l,r)
 colSums(mx+log(exp(l-mx)+exp(r-mx)))
}
H <- function(a).Call("n4_level",a$X,a$Z,B$cfg)-mix(a)
ref <- function(a){
 f <- s6_scale(B,a$Z);base <- B$base[[1]]
 std <- base$U%*%(a$X[B$ix,,drop=FALSE]/f-base$m)
 colSums(dnorm(std,log=TRUE)-log(f))+sum(log(diag(base$U)))+
   colSums(dnorm(a$Z,r_m,1.5,log=TRUE))-3*B$logbox
}
env <- new.env(parent=.GlobalEnv)
env$s6_eval <- function(...){env$Y <- s6_eval(...);env$Y}
env$sample.int <- function(...){env$j <- sample.int(...);env$j}
env$sample <- function(...){env$r <- sample(...);env$r}
env$runif <- function(...){env$last <- runif(...);env$last}
move <- t10_move;environment(move) <- env
reflect <- function(x,y){
 s <- sapply(-2:2,function(k) as.integer(abs(y+2*k-x)<.2)+as.integer(abs(-y+2*k-x)<.2))
 rowSums(s)/.4
}
qs <- function(x,y,kind){
 sx <- sdPhysical(x$Z,x$b);sy <- sdPhysical(y$Z,y$b)
 if(kind=="linked"){
   site <- cbind(env$j,1:n);adj <- cbind(B$pair[env$j],1:n)
   return(dnorm(y$E[site],.65*x$E[site]/sx[site]*sy[site],sqrt(1-.65^2)*sy[site],log=TRUE)+
     dnorm(y$E[adj],.65*x$E[adj]/sx[adj]*sy[adj],sqrt(1-.65^2)*sy[adj],log=TRUE))
 }
 delta <- if(kind=="scale")rep(.08,n) else env$r
 a <- matrix(sqrt(1-delta^2),B$n,n,byrow=TRUE)
 b <- matrix(delta,B$n,n,byrow=TRUE)
 val <- colSums(dnorm(y$E,a*x$E/sx*sy,b*sy,log=TRUE))
 if(kind=="scale"){
   lo <- B$cuts[h];span <- B$cuts[h+1]-lo
   p <- (pnorm(x$Z[3,],r_m,1.5)-lo)/span
   q <- (pnorm(y$Z[3,],r_m,1.5)-lo)/span
   return(val+log(reflect(p,q)/span)+dnorm(y$Z[3,],r_m,1.5,log=TRUE))
 }
 U <- B$base[[1]]$U;m <- B$base[[1]]$m
 f <- s6_scale(B,x$Z)
 inn <- sweep(y$X[B$ix,,drop=FALSE]/f-m,2,1,"*")-sweep(x$X[B$ix,,drop=FALSE]/f-m,2,sqrt(1-delta^2),"*")
 std <- sweep(U%*%inn,2,delta,"/")
 val+colSums(dnorm(std,log=TRUE)-log(f))+sum(log(diag(U)))-nrow(U)*log(delta)
}
for(kind in c("linked","shared","scale"))for(t in c(0,.37,1)){
 out <- move(B,V,t,k,h,info,kind);Y <- env$Y
 full <- function(v)ref(v)+labelled(v)+t*(H(v)-ref(v))
 detailed <- full(Y)-full(V)+qs(Y,V,kind)-qs(V,Y,kind)
 impl <- t*(Y$L-V$L)
 valid <- s6_k(Y$b)==k&n4_band(Y$Z)==h&p9_child(p9_code(Y$b),J,keys)==info$idx
 ok <- log(env$last)<pmin(0,detailed)&valid
 expected <- s6_merge(V,Y,ok)
 err <- max(abs(impl-detailed)/pmax(1,abs(detailed)))
 stopifnot(all(is.finite(detailed)),err<1e-7,identical(out$V,expected),sum(ok)==out$stat[2])
 cat("SPARSE_MOVE",kind,t,"scaledErr",err,"accepted",sum(ok),"veto",sum(!valid),"\n")
}
kn_run2_assert_guard()
