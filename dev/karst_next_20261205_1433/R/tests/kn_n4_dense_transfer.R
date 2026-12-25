# Limited method transfer, no substitution for the existing regressions.
source("R/kn_boot_guard.R")
source("R/tests/kn_n4_dense_init.R")
source("R/kn_n3_restart.R")
source("R/kn_n3_multicenter.R")
kn_run2_assert_guard()
transfer <- function(id,fn,logtarget,ref,assignment=NULL,unit=1) {
  setup <- d4_clock()
  b <- d4_bank(fn,id,unit,20*unit)
  fit <- list(m=b$m[1],s=b$s[1],b=list(b))
  cat("TRANSFER_SETUP",id,d4_clock()-setup,"\n")
  a <- list(id=id,d=1L,type=1L,logtarget=logtarget,ref=ref,fit=fit,assignment=assignment)
  d4_compare(a,"transfer")
}
quartic <- function(x)list(J=x^4/4+1e-7*x^2/2-log(2.7),g=x^3+1e-7*x,H=matrix(3*x^2+1e-7))
f <- function(x)log(2.7)-x^4/4-1e-7*x^2/2
I <- function(t,k=0)integrate(function(x)x^k*exp(f(x)),0,t,rel.tol=1e-12)$value
Z <- 2*I(12)
hi <- uniroot(function(t)I(t)/Z-.475,c(0,6),tol=1e-11)$root
results <- list(transfer("T5quartic",quartic,f,
    list(logF=log(Z),p=1,obs=rbind(c(0,2*I(12,2)/Z,.5,-hi,hi)))))
s <- sqrt(1e7)
results[[2]] <- transfer("T5weak",function(x)list(J=-dnorm(x,0,s,log=TRUE)-log(2.7),
  g=x/s^2,H=matrix(1/s^2)),function(x)dnorm(x,0,s,log=TRUE)+log(2.7),
  list(logF=log(2.7),p=1,obs=rbind(d4_normal(0,s))),unit=s)
p <- c(.97,.03); m <- c(0,10); sd <- c(1,.6)
hidden <- function(x) {
  v <- log(p)+dnorm(x,m,sd,log=TRUE)
  w <- exp(v-n2_lse(v)); g <- (x-m)/sd^2
  list(J=-log(2.7)-n2_lse(v),g=sum(w*g),
       H=matrix(sum(w/sd^2)-w[1]*w[2]*diff(g)^2))
}
results[[3]] <- transfer("T8",hidden,function(x)log(2.7)+d4_add(log(.97)+dnorm(x,log=TRUE),
     log(.03)+dnorm(x,10,.6,log=TRUE)),list(logF=log(2.7),p=p,obs=rbind(n2_normal(p,m,sd))),
     function(x) {
       v <- plogis(log(.03/.97)+dnorm(x,10,.6,log=TRUE)-dnorm(x,log=TRUE))
       cbind(1-v,v)
     })
for(i in c(3,6,9)) {
  row <- n3_cases()[i,]
  model <- n3_model(row)
  ref <- n3_reference(row,model)
  results[[length(results)+1]] <- transfer(row$id,model$objective(0),function(x)n3_exact(row,x),
      ref,function(x)ref$part(x)$r)
}
tab <- do.call(rbind,results)
write.table(tab,"",sep="\t",quote=FALSE,row.names=FALSE)
cat("DENSE TRANSFER",nrow(tab),"rows",sum(tab$pass & tab$n==16384),"passes\n")
kn_run2_assert_guard()
