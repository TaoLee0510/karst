source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
stopifnot(task=="controls",kn_split_guard_active())
n <- 2049L
X <- matrix(rep(c(1,1,-1,0),each=n),n)
b <- c(1,1,1,0)
x <- list(labels=paste0("fixture",seq_len(n)),selected=rep(TRUE,n),X=X,b=b,g=rep(1,n),sigma=.025)
a <- list(e=rep(0,n),selected=x$selected,stat=cbind(rep(1600,n),rep(0,n),rep(0,n)))
e <- x$g-as.numeric(X%*%b)
p <- ncol(X); m <- 2*p+1
gamma <- m/(2^53-m)
bound <- 2*gamma*(1+3)*(1+4*gamma)
rows <- list()
test <- function(name,expected,xx=x,aa=a,ee=e) {
  val <- ns$ol1d_storage_ok(xx,aa,ee)
  rows[[name]] <<- data.frame(test=name,expected=expected,observed=val)
  stopifnot(identical(val,expected))
}
test("base",TRUE)
for(sign in c(-1,1)) for(factor in c(.5,1,1+2^-20,100)) {
  stopifnot(kn_split_guard_active())
  aa <- a; aa$e[n] <- sign*factor*bound
  test(paste("signed",sign,factor),factor<=1,aa=aa)
}
z <- x;z$g[] <- 0;z$X[] <- 0
test("zero-exact",TRUE,z)
aa <- a; aa$e[n] <- .Machine$double.xmin
test("zero-one-bad",FALSE,z,aa)
for(fault in c("integer_e","wrong_length","attribute_e","bad_dim","nonfinite_x","nonfinite_g",
 "bad_coef","subnormal","overflow","underflow","bad_stat_dim","bad_stat_other","negative_q",
 "zero_q","invalid_scale","mask_type","mask_order","mask_names","duplicate_label")) {
  stopifnot(kn_split_guard_active())
  xx <- x; aa <- a
  switch(fault,integer_e={aa$e<-as.integer(aa$e)},wrong_length={aa$e<-aa$e[-n]},
    attribute_e={names(aa$e)<-xx$labels},bad_dim={xx$X<-t(xx$X)},
    nonfinite_x={xx$X[n,1]<-Inf},nonfinite_g={xx$g[n]<-NaN},bad_coef={xx$b[1]<-NA_real_},
    subnormal={aa$e[n]<-.Machine$double.xmin/2},overflow={xx$b[1]<-1e308;xx$X[n,1]<-1e308},
    underflow={xx$b[1]<-1e-200;xx$X[n,1]<-1e-200},bad_stat_dim={aa$stat<-t(aa$stat)},
    bad_stat_other={aa$stat[n,3]<-Inf},negative_q={aa$stat[n,1]<--1},
    zero_q={aa$stat[n,1]<-0},invalid_scale={xx$sigma<-Inf},
    mask_type={aa$selected<-as.integer(aa$selected)},mask_order={aa$selected[n]<-FALSE},
    mask_names={names(aa$selected)<-xx$labels},duplicate_label={xx$labels[n]<-xx$labels[1]})
  test(fault,FALSE,xx,aa)
}
f <- direct(FALSE,arguments(FALSE,"A1","singleton"))
base <- ns$ol1d_summary(f)
for(plant in c("order_labels","stale_g","stale_b","stale_e","stale_q")) {
  stopifnot(kn_split_guard_active())
  y <- f
  switch(plant,order_labels={y$summary$karyotype<-rev(y$summary$karyotype)},
    stale_g={y$posterior$g[1]<-y$posterior$g[1]+1e-5;y$summary$log_birth_mean<-y$posterior$g},
    stale_b={y$posterior$coef[1]<-y$posterior$coef[1]+1e-5;y$trend$coefficients<-y$posterior$coef},
    stale_e={y$diagnostics$ol1d$e[1]<-y$diagnostics$ol1d$e[1]+1e-5},
    stale_q={y$diagnostics$ol1d$stat[1,1]<-2*y$diagnostics$ol1d$stat[1,1]})
  out0 <- tryCatch(ns$ol1d_summary(y),error=function(e) {
    if(!conditionMessage(e) %in% c("Inconsistent O-L1d domain or latent coordinates.",
      "O-L1d diagnostics disagree with the stored mode."))stop(e)
    conditionMessage(e)
  })
  if(plant=="stale_q") {
    r <- ns$sparse_joint_rebuild(y); u <- r$objective$env$par
    q <- r$objective$report(u)$ol1d_stat[1,1]
    analytic <- 1/(base$sigma[1]^2+.1^2)
    stopifnot(is.data.frame(out0),scaled(q,analytic)<1e-7,scaled(out0$q[1],q)>.1,
              scaled(out0$q[1],analytic)>.1)
  } else stopifnot(is.character(out0))
  rows[[plant]]<-data.frame(test=plant,expected=plant=="stale_q",observed=is.data.frame(out0))
}
save_table(do.call(rbind,rows),"planted")
cat("PASS",length(rows),"boundary, invalid-arithmetic and real-call controls\n")
