# Synthetic P0 only. No fits or timing records.
source("R/kn_boot_guard.R")
source("log/N1_20261215/independent/init.R")
source("R/kn_n2_restart.R")
kn_run2_assert_guard()
grid <- n2_policies()
h <- list(cpu=.1,expected=2L,other=data.frame(delta=c(3,7),movement=c(0,.01),flip=FALSE))
z <- list(cpu=1,base_limit=FALSE,displaced=data.frame(key=c(-3L,-2L,-1L,1L,2L,3L),
  delta= -.001,qualified=TRUE,eigen=.002,boundary=FALSE,budget=FALSE,movement=.01))
m <- list(cpu=2,complete=TRUE,distinct=FALSE,sign=FALSE,rank=FALSE,
  states=data.frame(mean=c(.01,.2),lo=c(-.01,.1),hi=c(.03,.3)))
r0 <- list(cpu=3,trigger=FALSE)
tick <- function(i) n2_request(i,r0,h,z,m)
flags <- setNames(rep(FALSE,10),c("failure","weak","boundary","budget","distinct","switched","movement","flip","rank","rival"))
call <- list(cpu=5,flags=flags)
full <- list(cpu=12,available=TRUE)
stopifnot(length(unique(grid$policy))==10,
  identical(which(vapply(1:10,function(i)tick(i)$trigger,TRUE)),c(4L,7L,10L)),
  n2_dispatch(tick(1))$method=="S0",n2_dispatch(tick(4),call)$method=="two paths",
  n2_dispatch(tick(10),call)$cpu==11.1)
h$other$delta[1]<-NA_real_
stopifnot(tick(2)$trigger)
h$other$delta[1]<-8
z$displaced$qualified[1]<-NA
stopifnot(!tick(4)$trigger,tick(5)$trigger)
z$displaced$qualified[1]<-TRUE
z$displaced$delta[6]<- -.00101
stopifnot(!tick(4)$trigger,tick(5)$trigger)
z$displaced$delta[6]<-0
m$states$mean[1]<-.01001
stopifnot(!tick(7)$trigger,tick(8)$trigger)
r0$trigger<-TRUE
for(j in seq_along(flags)){
  a <- call
  a$flags[j]<-TRUE
  stopifnot(n2_dispatch(tick(1),a)$method=="R",n2_dispatch(tick(8),a)$method=="unavailable",
            n2_dispatch(tick(8),a,full)$method=="N2-7",n2_dispatch(tick(8),a,full)$cpu==23.1)
}
# Each synthetic fold has a control plus two competing fits.
f <- rep(1:12,each=3L*10L)
x <- data.frame(unit=rep(1:36,each=10L),control=3L*f-2L,fold=f,policy=rep(grid$policy,36),
  trigger=FALSE,risk=FALSE,cpu=rep(1:10,36))
v <- n2_choose(x)
stopifnot(all(v$policy=="R0"),sum(v$n)==36L,sum(v$cpu)==36L)
x$risk[x$unit==3L & x$policy=="R0"]<-TRUE
v <- n2_choose(x)
stopifnot(v$policy[1]=="R0",all(v$policy[-1]=="R-H/1"),v$known_miss[1]==1L)
x$risk[x$unit==2L & x$policy=="R0"]<-NA
v <- n2_choose(x)
stopifnot(v$policy[1]=="R0",v$possible_error[1]==2L,v$possible_miss[1]==2L,v$unknown[1]==1L)
x$risk[x$fold==1L]<-TRUE
v <- n2_choose(x)
stopifnot(all(is.na(v$policy[-1])),all(v$possible_miss[-1]==3L),all(v$unknown[-1]==3L))
x$control[x$unit==1L]<-4L
stopifnot(inherits(try(n2_choose(x),silent=TRUE),"try-error"))
kn_run2_assert_guard()
cat("PASS synthetic trigger thresholds, missing probes, ten escalations, ten policies, 12 grouped folds, no eligible policy, leakage refusal and uncertainty bounds.\n")
