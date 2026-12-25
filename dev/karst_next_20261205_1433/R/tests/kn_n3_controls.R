# Synthetic N2 P0 only. No study tables, fit readers, site work or input arguments.
source("R/kn_boot_guard.R")
library(digest)
source("R/kn_split_guard.R")
source("R/kn_run2_lib.R")
source("R/kn_measures.R")
source("R/kn_n2_integrals.R")
stopifnot(!length(commandArgs(TRUE)))
tmp <- tempfile("P0_")
stopifnot(dir.create(tmp))
for(e in .KSG_TABLES) {
  d <- data.frame(split=c("development","dummy"),id=c("fixture_ok","fixture_reject"))
  names(d)[2] <- e[["id"]]
  write.table(d,file.path(tmp,e[["file"]]),sep="\t",row.names=FALSE,quote=FALSE)
}
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),
                 allowed=c(KN_ALLOWED,tmp),strict=TRUE)
kn_split_guard_start(tables_dir=tmp)
kn_run2_assert_guard()
options(digits=12,width=220)
cat("P0",R.version.string,"digest",as.character(packageVersion("digest")),"\n")
print(RNGkind())
check <- function(x,y,tol=1e-7) {
  if(length(x)!=length(y) || !all(is.finite(c(x,y))) ||
      max(abs(x-y)/pmax(1,abs(y)))>tol) {
    print(list(actual=x,reference=y)); stop("P0 deterministic check")
  }
}
bad <- function(f) stopifnot(inherits(try(f(),silent=TRUE),"try-error"))
quad <- function(f,a,b) integrate(f,a,b,rel.tol=1e-12,abs.tol=1e-13,subdivisions=500)$value
# Closed-form target derivatives, checked against separate finite differences.
mixture <- function(p,m,s) {
  l <- function(x) log(2.7)+n2_rows(do.call(cbind,lapply(seq_along(p),function(k)
    log(p[k])+dnorm(x[,1],m[k],s[k],log=TRUE))))
  f <- function(x) {
    a <- log(p)+dnorm(x,m,s,log=TRUE); total <- n2_lse(a)
    w <- exp(a-total); g <- (x-m)/s^2
    list(J=-log(2.7)-total,g=sum(w*g),H=matrix(sum(w/s^2)-sum(w*g^2)+sum(w*g)^2))
  }
  list(fn=f,logtarget=l,y=n2_normal(p,m,s),mass=2.7)
}
V <- matrix(c(1,.6,.6,2),2)
mu <- c(.4,-.2)
check(det(V),1.64)
gaussian <- list(fn=function(x) {
  g <- solve(V,x-mu)
  list(J=log(2*pi)+.5*log(det(V))+.5*sum(g*(x-mu))-log(2.7),g=g,H=solve(V))
},logtarget=function(x) log(2.7)+dnorm(x[,1],.4,1,log=TRUE)+
    dnorm(x[,2],-.2+.6*(x[,1]-.4),sqrt(1.64),log=TRUE),
  mass=2.7,y=n2_normal(1,.4,1))
eps <- 1e-7
density4 <- function(x) exp(-x^4/4-eps*x^2/2)
q4 <- function(b) {
  mass <- 2*quad(density4,0,b)
  u <- uniroot(function(x) quad(density4,0,x)/mass-.475,c(0,5),tol=1e-13)$root
  c(mass=2.7*mass,mean=0,variance=2*quad(function(x) x^2*density4(x),0,b)/mass,positive=.5,lo=-u,hi=u)
}
ref4 <- q4(8); check(ref4,q4(16),1e-10)
quartic <- list(fn=function(x) list(J=x^4/4+eps*x^2/2-log(2.7),g=x^3+eps*x,H=matrix(3*x^2+eps)),
                logtarget=function(x) log(2.7)-x[,1]^4/4-eps*x[,1]^2/2,
                mass=unname(ref4[1]),y=ref4[-1])
source("R/kn_n2r_sampling.R")
source("R/kn_n2r_error.R")
cat("N2R synthetic sampling gpt-6.3-astra high\n")
rot <- matrix(c(.6,.8,-.8,.6),2)
check(crossprod(rot),diag(2))
rotated <- list(fn=function(x) {
  y <- c(crossprod(rot,x)); u <- y[1]
  list(J=u^4/4+eps*u^2/2-dnorm(y[2],log=TRUE)-log(2.7),
       g=c(rot%*%c(u^3+eps*u,y[2])),H=rot%*%diag(c(3*u^2+eps,1))%*%t(rot))
},logtarget=function(x) {
  y <- x%*%rot
  log(2.7)-y[,1]^4/4-eps*y[,1]^2/2+dnorm(y[,2],log=TRUE)
},mass=quartic$mass)
check(eigen(rotated$fn(c(0,0))$H,symmetric=TRUE)$values,c(1,eps),1e-12)
check(c(sum(rot[1,]^2),det(rot)),c(1,1))
cases <- list(Gaussian=gaussian,symmetric=mixture(c(.5,.5),c(-3,3),c(1,1)),
  asymmetric=mixture(c(.8,.2),c(-2,2),c(.7,1.2)),
  overlap09=mixture(c(.5,.5),c(-.9,.9),c(1,1)),
  overlap11=mixture(c(.5,.5),c(-1.1,1.1),c(1,1)),
  quartic=quartic,weak=mixture(1,0,1/sqrt(eps)))
for(j in 1:3) {
  centers <- rbind(c(-4,-4,-4),c(-5,-3,-2),c(-4,-4,0))[j,]
  z <- n2_clip(centers)
  v <- local({
    raw <- mixture(1,log(c(1,4,16)[j])+mean(z),.5)
    shift <- log(c(1,2,.5)[j])+sum(dnorm(z,centers,.6,log=TRUE))
    list(fn=function(x){o <- raw$fn(x);o$J <- o$J-shift;o},
         logtarget=function(x)raw$logtarget(x)+shift,mass=2.7*exp(shift),y=raw$y,z=z)
  })
  cases[[paste0("history",j)]] <- v
}
cases$rotated <- rotated
cases$hidden <- mixture(c(.97,.03),c(0,10),c(1,.6))
check(cases$hidden$y[1:2],c(.3,3.8908))
check(n2_normal(c(.1,.9),c(0,3),c(0,0))[4:5],c(0,3))
for(rule in c("STR","RQ")) {
  n2_seed("N2R","prefix",rule)
  u <- nr_uniform(rule,16384,2)
  for(n in c(256,1024,4096,16384)) for(i in 1:2)
    if(rule=="STR") stopifnot(!anyDuplicated(floor(n*u[1:n,i])))
}
rot_ref <- function(n) {
  # Compute a second answer by positive quadrature and direct Gaussian aggregation.
  l <- n2_legendre(n)
  u <- 12*l$u-6
  w <- 12*l$w*density4(u)
  check(sum(w)*2.7,quartic$mass,1e-10)
  t(apply(rbind(rot,rot[1,]-rot[2,]),1,function(r) {
    v <- n2_normal(w,r[1]*u,rep(abs(r[2]),n))
    check(v[1:3],c(0,r[1]^2*ref4[3]+r[2]^2,.5),1e-10)
    for(k in c(4,5)) check(quad(function(x)
      density4(x)*pnorm(v[k],r[1]*x,abs(r[2])),-8,8)/sum(w),
      if(k==4) .025 else .975,1e-10)
    v[1] <- 0
    v
  }))
}
rotY <- rot_ref(192)
check(rotY,rot_ref(256),1e-10)
nr_truth <- function(a,b,id) {
  truth <- if(id=="rotated") rotY else if(id=="Gaussian")
    rbind(a$y,n2_normal(1,-.2,sqrt(2)),n2_normal(1,.6,sqrt(1.8))) else rbind(a$y)
  p <- 1
  if(a$d==1) {
    # Independent reference integration split on a fixed symmetric grid.
    s <- if(id=="weak") 1/sqrt(eps) else 1
    cuts <- c(-Inf,seq(-16,16,2),Inf)
    I <- function(f) sum(vapply(seq_len(length(cuts)-1L),function(i)
      quad(function(t)f(t*s)*s*exp(a$logtarget(matrix(t*s)))/a$mass,
           cuts[i],cuts[i+1]),0))
    check(I(function(x)1),1)
    check(I(identity),a$y[1])
    check(I(function(x)(x-a$y[1])^2),a$y[2])
    for(k in 3:5) {
      t <- if(k==3) 0 else a$y[k]
      breaks <- sort(unique(c(cuts[cuts<t/s],t/s)))
      val <- sum(vapply(seq_len(length(breaks)-1L),function(i)
        quad(function(u)s*exp(a$logtarget(matrix(s*u)))/a$mass,breaks[i],breaks[i+1]),0))
      check(val,if(k==3) 1-a$y[3] else if(k==4) .025 else .975)
    }
    p <- vapply(seq_along(b$p),function(k)I(function(x)
      n2_q(matrix(x),b)$resp[,k]),0)
    check(sum(p),1)
  }
  list(logF=log(a$mass),p=p,obs=truth)
}

# Above is the verbatim artificial setup from kn_n2r_sampling.R, through nr_truth.
# T1-T8 have no moving latent modes at fixed history as z varies. Invariant
# pairs reuse exactly the same result. T6 has its own factor-rejection test.
clock3 <- function() sum(proc.time()[1:2])
control3 <- function(id) {
  a <- cases[[id]]
  a$d <- if(id %in% c("Gaussian","rotated")) 2L else 1L
  solvebank <- function(tag,expanded) {
    cpu <- clock3()
    key <- paste("N3",id,tag,sep="_")
    if(!expanded) u <- nr_search(a$fn,a$d,tag,key) else {
      seed <- n2_seed("N3",id,tag,"hybrid")
      v <- matrix(rnorm(80*a$d),80,a$d)
      v <- v/sqrt(rowSums(v^2))
      r <- c(.5,1,2,4,8,8,16,16,rep(c(.5,1,2,4,8,16),12))
      for(j in seq(1,79,2))v[j+1,] <- -v[j,]
      v <- v*r
      v[seq(12,80,4),] <- runif(18*a$d,-16,16)
      u <- lapply(1:80,function(i)n2_start(a$fn,v[i,]))
      cat("HYBRID",id,tag,seed,n1(v),"\n")
    }
    list(hits=u,cpu=clock3()-cpu)
  }
  n1 <- function(v) digest::digest(v,algo="sha256")
  b <- lapply(c(FALSE,TRUE),function(x)lapply(c("A","B"),solvebank,expanded=x))
  raw <- function(v)do.call(c,lapply(v,"[[","hits"))
  sol <- lapply(b,function(x)n2_bank(a$fn,raw(x)))
  qs <- lapply(1:2,function(i){
    z <- sol[[i]]
    pr <- nr_profile(a$fn,z,id)
    lapply(c(FALSE,TRUE),function(val)nr_proposal(z,pr,"A",val))
  })
  cat("CONTROL_FREEZE",id,n1(qs),"\n")
  challenge <- solvebank("C",TRUE)
  full <- n2_bank(a$fn,c(raw(b[[1]]),raw(b[[2]]),challenge$hits))
  truth <- nr_truth(a,full,id)
  miss <- function(z) {
    found <- vapply(full$modes,function(m)any(vapply(z$modes,function(k)n2_match(k,m)["merge"]>0,TRUE)),TRUE)
    sum(truth$p[!found])
  }
  for(i in 1:2) {
    bit <- c("00","01")[i]
    for(j in 1:3) {
      x <- if(j==3)challenge else b[[i]][[j]]
      if(i==1 && j==3)next
      for(k in c(4,8,16,40,80)){
        z <- n2_bank(a$fn,x$hits[1:k])
        cat("RECOVERY",id,bit,LETTERS[j],k,z$fail,if(z$available)miss(z) else NA,"\n")
      }
    }
    price <- sum(vapply(b[[i]],"[[",0,"cpu"))
    key <- paste("N3",id,bit,sep="_")
    tm <- clock3()
    d <- nr_eval(a,full,qs[[i]],"RQ",key,truth)
    cat("CTRL",id,bit,price,clock3()-tm,miss(sol[[i]]),d$pass[nrow(d)],d$nGood[nrow(d)],d$endErr[nrow(d)],"\n")
  }
}
invisible(lapply(names(cases),control3))
kn_run2_assert_guard()
cat("P0 control combination done\n")
