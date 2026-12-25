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
cases <- list(Gaussian=gaussian,symmetric=mixture(c(.5,.5),c(-3,3),c(1,1)),
              asymmetric=mixture(c(.8,.2),c(-2,2),c(.7,1.2)),
              overlap09=mixture(c(.5,.5),c(-.9,.9),c(1,1)),
              overlap11=mixture(c(.5,.5),c(-1.1,1.1),c(1,1)),
              quartic=quartic,weak=mixture(1,0,1/sqrt(eps)))
check(c(cases$symmetric$y[2],cases$asymmetric$y[1:2],cases$weak$y[2]),c(10,-1.2,3.24,1e7))
check(cases$overlap09$fn(0)$H,.19)
stopifnot(cases$overlap11$fn(0)$H<0)
# A single low-dimensional bank has four fixed directions and independent fresh draws.
make <- function(a,key,id,m) {
  seed <- n2_seed(key,1,id,"bank")
  first <- rbind(rep(-3,m),rep(3,m),rep(0,m),rep(.5,m),matrix(rnorm(36*m),36,m))
  extra <- n2_seed(key,1,id,"extra")
  starts <- rbind(first,matrix(rnorm(40*m),40,m)*rep(c(1,3),20))
  list(runs=lapply(1:80,function(i)n2_start(a$fn,starts[i,])),seed=c(seed,extra))
}
coordinates <- function(bank) vapply(bank$modes,function(x)x$x[1],0)
match_mass <- function(b,all) {
  p <- numeric(length(all$p))
  for(k in seq_along(b$p)) {
    idx <- which(vapply(all$modes,function(x) as.logical(n2_match(x,b$modes[[k]])["merge"]),TRUE))
    stopifnot(length(idx)==1); p[idx] <- p[idx]+b$p[k]
  }
  p
}
describe <- function(b) n2_normal(b$p,coordinates(b),
     vapply(b$modes,function(a)sqrt(solve(a$H)[1,1]),0))
check_fn <- function(a,m) {
  x <- seq_len(m)/3; delta <- diag(1e-4,m)
  f <- a$fn(x); l <- function(y) -a$logtarget(matrix(y,nrow=1))
  check(l(x),f$J)
  check(apply(delta,2,function(d) (l(x+d)-l(x-d))/2e-4),f$g)
  check(sapply(1:m,function(j) (a$fn(x+delta[,j])$g-a$fn(x-delta[,j])$g)/2e-4),f$H)
}
compare <- function(out,truth) {
  a <- out$pooled
  v <- lapply(a,n2_vector)
  nf <- 1+length(a[[1]]$p)
  print(c(n=out$n,gap=out$gap,repSpread=out$spread,cross=out$cross,
          evidenceWeightsCross=max(abs(v[[1]]-v[[2]])[1:nf]),allESSchecks=out$good,streak=out$streak))
  print(cbind(out$metrics,consecutive=out$series))
  for(i in 1:2) {
    run <- out$replicates[[i]]
    print(do.call(rbind,lapply(run,function(r)
      c(logF=r$logF,p=r$p,ess=r$ess,maxw=r$maxw,essMode=r$component,
        r$obs[1,],overlap=r$overlap,check=r$ok))))
    print(c(estimator=i,logF=a[[i]]$logF,p=a[[i]]$p,equal=a[[i]]$equal,
            overlap=a[[i]]$overlap,a[[i]]$variance,
            truth_error=max(abs(a[[i]]$obs[1,-2]-truth$y[-2])),
            logF_error=a[[i]]$logF-log(truth$mass)))
  }
}
exercise <- function(name) {
  kn_run2_assert_guard()
  a <- cases[[name]]
  m <- if(name=="Gaussian") 2 else 1
  check_fn(a,m)
  key <- km_seed(paste("OL1d","N2","P0",name,sep="|"))
  A <- make(a,key,"A",m); B <- make(a,key,"B",m)
  cat("\nCase",name,"key",key,"seeds",A$seed,B$seed,"\n")
  stopifnot(!anyDuplicated(c(A$seed,B$seed)))
  bank <- n2_bank(a$fn,c(A$runs,B$runs))
  want <- if(name %in% c("symmetric","asymmetric","overlap11")) 2 else 1
  stopifnot(length(bank$p)==want)
  for(n in c(4,8,16,40,80)) for(id in c("A","B")) {
    b <- n2_bank(a$fn,(if(id=="A") A else B)$runs[1:n])
    pm <- match_mass(b,bank)
    cat(id,n,"modes",length(b$p),"failed",b$fail,"logFgap",b$logF-bank$logF,
        "max matched gap",max(abs(pm-bank$p)),"missing mass",sum(bank$p[pm==0]),
        "mean gap",describe(b)[1]-describe(bank)[1],"\n")
  }
  for(d in list(rev(A$runs),c(B$runs,B$runs))) {
    test <- n2_bank(a$fn,d)
    check(test$logF,bank$logF); check(match_mass(test,bank),bank$p)
  }
  print(c(exact=log(a$mass),a$y))
  print(c(M0=bank$M0,M1=bank$logF,weak=bank$weak,strong_logF=bank$logF_strong,
          p=bank$p,describe(bank)))
  print(do.call(rbind,lapply(bank$modes,function(b)
    c(x=b$x,J=b$J,half=b$half,lambda=b$lambda,L=b$L))))
  if(name %in% c("Gaussian","weak")) {
    check(bank$logF,log(a$mass)); check(describe(bank),a$y)
    check(solve(bank$modes[[1]]$H),if(m==2) V else 1e7)
  }
  if(name=="overlap11") {
    check(sort(coordinates(bank)),c(-1,1)*.7369215116)
    stopifnot(any(vapply(bank$paths,function(p)p$barrier>0 && !p$checks["merge"],TRUE)))
  }
  if(name=="symmetric") {
    omit <- n2_bank(a$fn,rep(A$runs[1],80))
    check(sort(match_mass(omit,bank)),c(0,1))
    check(bank$logF-omit$logF,log(2))
    cat("Deliberate omission, matched mass lost",sum(bank$p[match_mass(omit,bank)==0]),"\n")
    stopifnot(!n2_steps(n2_bank(a$fn,list(NULL)),a$logtarget,key)$available)
    bad(function() n2_stream(bank,function(x) rep(NA_real_,nrow(x)),key,1,"bad",1,FALSE,256))
  }
  if(m==1) for(v in c(FALSE,TRUE)) {
    scale <- if(bank$weak>0) sqrt(1e7) else 1
    check(quad(function(x) scale*exp(n2_q(matrix(x*scale),bank,v)$logq),-Inf,Inf),1)
  }
  if(m==2) for(v in c(FALSE,TRUE)) {
    nu <- if(v) 5 else 7
    tail <- if(v) .25 else .1
    x <- rbind(mu,mu+c(.7,-1),mu+c(-3,4))
    d <- mahalanobis(x,mu,V)
    check(exp(n2_q(x,bank,v)$logq),((1-tail)*exp(-d/2)+tail*(1+d/nu)^(-(nu+2)/2))/
            (2*pi*sqrt(det(V))))
  }
  # Integrate the common soft allocation against the exact target, independent of sampling.
  truthP <- if(want==1) 1 else vapply(1:want,function(k) quad(function(x) {
    q <- n2_q(matrix(x),bank)
    q$resp[,k]*exp(a$logtarget(matrix(x)))/a$mass
  },-Inf,Inf),0)
  check(sum(truthP),1)
  print(c(exact_partition=truthP))
  ans <- n2_steps(bank,a$logtarget,key)
  print(ans$seeds)
  for(step in ans$steps) compare(step,a)
  last <- ans$steps[[4]]$pooled
  trueObs <- rbind(a$y)
  if(m==2) trueObs <- rbind(trueObs,n2_normal(1,-.2,sqrt(2)),n2_normal(1,.6,sqrt(1.8)))
  exact <- max(vapply(last,function(s) max(abs(c(s$logF-log(a$mass),
                s$p-truthP,s$obs[,-2]-trueObs[,-2]))),0))
  print(c(last_streaks=ans$steps[[4]]$series))
  print(c(logCorrection=vapply(last,function(s)s$logF-bank$logF,0),
          weightTruthGap=vapply(last,function(s)max(abs(s$p-truthP)),0)))
  cat("P0 M2",name,"log F truth/M1/primary/check",log(a$mass),bank$logF,
      last[[1]]$logF,last[[2]]$logF,"converged",ans$passed && exact<=.01,
      "max truth gap",exact,"\n")
  if(m==2) {
    check(n2_normal(1,mu[1]-mu[2],sqrt(1+2-2*.6))[2],1.8)
    print(last[[1]]$obs)
  }
}
kn_run2_assert_guard()
for(name in names(cases)) exercise(name)

# Fixture 6. The inner x integral is analytic at every z. Keep failed stochastic
# checks at the profile points separate from this exact inner calculation.
times <- c(1,4,16); factors <- c(1,2,.5)
centers <- rbind(c(-4,-4,-4),c(-5,-3,-2),c(-4,-4,0))
s <- .6
key6 <- km_seed("OL1d|N2|P0|history")
model6 <- function(j) {
  force(j)
  function(z) list(logF=log(2.7*factors[j])+rowSums(dnorm(sweep(z,2,centers[j,]),0,s,log=TRUE)),
                   m=log(times[j])+rowMeans(z),sd=rep(.5,nrow(z)))
}
lo <- n2_box[1]; hi <- n2_box[2]
trunc <- function(center,scale) {
  a <- (lo-center)/scale; b <- (hi-center)/scale; p <- pnorm(b)-pnorm(a)
  k <- (dnorm(a)-dnorm(b))/p
  list(m=center+scale*k,v=scale^2*(1+(a*dnorm(a)-b*dnorm(b))/p-k^2),prob=p)
}
# Separate CDF benchmark. Sum coordinates 1 and 2 as normals. Their difference
# is independent. The conditional allowed difference interval changes at lo+hi.
analytic6 <- function(j,center,scale,logF,n) {
  check(scale,rep(scale[1],3))
  t <- trunc(center,scale)
  l <- n2_legendre(n)
  u <- c(2*lo,lo+hi,2*hi)
  total <- c(u[1]+(hi-lo)*l$u,u[2]+(hi-lo)*l$u)
  r <- pmin(total-2*lo,2*hi-total)
  diffmu <- center[1]-center[2]
  sd <- sqrt(2)*scale[1]
  pair <- rep(l$w,2)*(hi-lo)*dnorm(total,sum(center[1:2]),sd)*
    (pnorm(r,diffmu,sd)-pnorm(-r,diffmu,sd))
  z3 <- lo+(hi-lo)*l$u
  third <- l$w*(hi-lo)*dnorm(z3,center[3],scale[3])
  w <- c(outer(pair,third))
  m <- c(log(times[j])+outer(total,z3,"+")/3)
  check(sum(w),prod(t$prob),1e-8)
  obs <- n2_normal(w,m,rep(.5,length(w)))
  check(obs[1:2],c(log(times[j])+mean(t$m),.25+sum(t$v)/9),1e-8)
  list(logF=logF,w=n2_mass(w),m=m,sd=rep(.5,length(w)),obs=obs)
}
targets <- lapply(1:3,function(j) {
  kn_run2_assert_guard()
  f <- model6(j)
  obj <- function(z) -f(matrix(z,nrow=1))$logF
  mode <- n2_clip(centers[j,])
  logE <- log(2.7*factors[j])+sum(log(n2_boxprob(centers[j,],s)))
  ref <- function(n) analytic6(j,centers[j,],rep(s,3),logE,n)
  exact <- ref(80)
  check(exact$obs,ref(40)$obs,1e-10)
  cat("History",j,"Z2 analytic target\n")
  print(c(logE=logE,exact$obs))
  # Independent, direct three-coordinate check of the CDF at the target values.
  for (n in c(32,64)) {
    q <- n2_legendre(n); z <- lo+q$u*(hi-lo)
    w <- sapply(centers[j,],function(m) q$w*(hi-lo)*dnorm(z,m,s))
    w <- c(outer(outer(w[,1],w[,2]),w[,3]))
    m <- log(times[j])+c(outer(outer(z,z,"+"),z,"+"))/3
    check(2.7*factors[j]*sum(w),exp(logE))
    check(sapply(c(0,exact$obs[4:5]),function(x) sum(n2_mass(w)*pnorm(x,m,.5))),
          c(1-exact$obs[3],.025,.975))
  }
  starts <- list(mode,rep(log(.01),3),rep(log(.005),3),rep(log(.02),3))
  paths <- lapply(starts,function(z) n2_compass(obj,z))
  for(p in paths) for(a in p) print(c(j=j,z=a$z,L=a$value,evals=a$evals,
                                      pg=a$pg,budget=a$budget,ok=a$ok))
  choose <- function(i) {
    v <- vapply(paths,function(p) if(p[[i]]$ok) p[[i]]$value else Inf,0)
    stopifnot(any(is.finite(v)))
    paths[[which.min(v)]][[i]]
  }
  opt <- choose(2)
  check(choose(1)$z,opt$z)
  check(opt$z,mode); check(opt$value,obj(mode))
  if(j==3) stopifnot(opt$z[3]==hi)
  approx <- lapply(c(.01,.005),function(d) n2_laplace(obj,opt$z,d))
  for (a in approx) {
    check(a$A,diag(1/s^2,3)); check(a$center,centers[j,])
    check(a$logF,logE)
    check(analytic6(j,a$center,a$s,a$logF,40)$obs,exact$obs)
    print(c(Z1=a$logF,prob=a$prob))
  }
  # Distinct validation at each profile optimum. Retain all target constants.
  profile <- f(matrix(opt$z,1))
  inner <- mixture(1,profile$m,.5)
  shift <- profile$logF-log(2.7)
  fn <- function(x) {v <- inner$fn(x); v$J <- v$J-shift; v}
  bank <- n2_bank(fn,list(n2_start(fn,0),n2_start(fn,profile$m)))
  check(bank$logF,profile$logF); check(describe(bank),inner$y)
  sampling <- n2_steps(bank,function(x)inner$logtarget(x)+shift,key6,j,opt$z)
  print(sampling$seeds)
  for(step in sampling$steps) compare(step,list(y=inner$y,mass=exp(profile$logF)))
  print(c(last_streaks=sampling$steps[[4]]$series))
  cat("P0 conditional M2",j,"passes",sampling$passed,"\n")
  list(exact=exact,Z0=c(profile,list(w=1)),opt=opt$z,s=approx[[1]]$s)
})
rules <- c("H0","H1","H2")
get_log <- function(x) vapply(x,function(t) t$logF,0)
ref6 <- lapply(targets,function(t)t$exact)
E <- exp(get_log(ref6))
summary6 <- function(x,show=FALSE) {
  h <- lapply(rules,function(t) n2_aggregate(times,x,t))
  if(show) for(j in 1:3) {
    a <- h[[j]]
    cat(rules[j],"\n")
    print(c(logF=a$logF,h=a$p,a$variance,a$obs[1,3:5]))
  }
  individual <- unlist(lapply(x,function(a)c(a$logF,n2_normal(a$w,a$m,a$sd)[-2])))
  c(individual,unlist(lapply(h,n2_vector)))
}
cat("Analytic integrated summaries\n")
target <- summary6(ref6,TRUE)
cat("Z0 profile sensitivities\n")
invisible(summary6(lapply(targets,function(t)t$Z0),TRUE))
check(n2_history(times,log(E),"H0")$p,c(0,1,0))
check(n2_history(times,log(E),"H1")$p,E/sum(E))
h2 <- n2_history(times,log(E),"H2")
check(h2$prior,c(.25,.5,.25)); check(h2$p,E*c(1,2,1)/sum(E*c(1,2,1)))
check(n2_history(c(1,2,16),rep(0,3),"H2")$p,c(1,4,3)/8)
check(n2_history(times,rep(0,3),"H0")$p,c(1,0,0))
for(rule in rules) {
  single <- n2_history(1,log(E[1]),rule)
  check(single$p,1); check(single$logF,log(E[1]))
  missing <- n2_history(times,c(log(E[1]),NA,log(E[3])),rule)
  stopifnot(!missing$complete,missing$conditional,is.na(missing$p[2]),
            !n2_history(times,rep(NA_real_,3),rule)$available)
  check(missing$bounds,c(0,1)); check(sum(missing$p[-2]),1)
  print(c(rule,"missing history 2","conditional weights",missing$p))
}
# Outer validation uses fresh independent shifts per history and replicate.
halton <- lapply(1:3,function(j) lapply(1:4,function(r)n2_halton(1024,key6,j,r)))
seeds <- unlist(lapply(halton,function(v)vapply(v,function(a)a$seed,0)))
stopifnot(!anyDuplicated(seeds))
print(seeds)
integrate6 <- function(n,rep=NULL) lapply(1:3,function(j) {
  a <- targets[[j]]
  n2_rule(model6(j),a$opt,a$s,n,if(is.null(rep)) NULL else halton[[j]][[rep]]$u)
})
# The first 15 fields are one log evidence and four observables per history.
# Each of three summaries then has log evidence, three weights and four observables.
idx <- c(1,6,11,16,24,32)
gap6 <- function(d) c(log=max(abs(d[idx])),output=max(abs(d[-idx])))
good6 <- function(d) all(gap6(d)<=c(.005,.01))
tensor <- NULL; streak <- 0
for(n in c(3,5,7,9,13)) {
  kn_run2_assert_guard()
  v <- summary6(integrate6(n),n==13)
  d <- if(is.null(tensor)) rep(Inf,length(v)) else v-tensor
  streak <- if(good6(d)) streak+1 else 0
  print(c(order=n,gap=gap6(d),error=gap6(v-target),streak=streak))
  tensor <- v
}
previous <- NULL
for(n in c(64,256,1024)) {
  kn_run2_assert_guard()
  x <- sapply(1:4,function(r)summary6(integrate6(n,r)))
  v <- rowMeans(x)
  spread <- apply(x,1,function(x)diff(range(x)))
  d <- if(is.null(previous)) v*0+Inf else v-previous
  print(c(Halton=n,gap=gap6(d),spread=gap6(spread),cross=gap6(v-tensor),error=gap6(v-target)))
  halok <- good6(d) && good6(spread) && good6(v-tensor)
  previous <- v
}
cat("P0 Z2 converged",streak>=2 && halok && good6(tensor-target) && good6(v-target),"\n")

# Additional controls for the measure, order and failure semantics.
check(n2_lse(c(1000,1000)),1000+log(2))
check(n2_normal(c(.7,.3),c(0,1),c(0,0))[3:5],c(.3,0,1))
id <- expand.grid(component=c(-1,1),node=c(-2,2),h=c(-3,3))
dec <- function(i) n2_var(rep(1,8),rowSums(id)[i],rep(.25,8),id$h[i],id$node[i])
check(dec(1:8)[4:7],c(.25,1,4,9)); check(dec(8:1),dec(1:8))
bad(function() n2_mass(c(1,-1)))
bad(function() n2_lse(c(0,NA_real_)))
bad(function() n2_history(c(1,1),c(0,0),"H2"))
bad(function() n2_rule(function(z)list(logF=rep(-Inf,nrow(z))),rep(-3,3),rep(.6,3),3))
check(n2_transform(c(.25,.75),-4,NA_real_,.2)$q,rep(1/(hi-lo),2))
for(frac in c(.2,.5)) {
  t <- n2_transform(c(.01,.2,.8,.99),hi,s,frac)
  check(frac*(t$z-lo)/(hi-lo)+(1-frac)*(pnorm(t$z,hi,s)-pnorm(lo,hi,s))/
          n2_boxprob(hi,s),c(.01,.2,.8,.99))
  check(quad(function(x)frac/(hi-lo)+(1-frac)*dnorm(x,hi,s)/n2_boxprob(hi,s),lo,hi),1)
}
# Flat log-depth integration and its normalized conditional density.
y <- c(4,3); rate <- c(.3,2); Y <- sum(y); S <- sum(rate)
joint <- function(t) dpois(y[1],rate[1]*exp(t))*dpois(y[2],rate[2]*exp(t))
mass <- gamma(Y)*prod((rate/S)^y/gamma(y+1))
check(quad(joint,-30,8),mass)
check(joint(-1:2),mass*dgamma(exp(-1:2),Y,rate=S)*exp(-1:2))
H <- matrix(c(3,.7,.7,1),2)
check(H[1,1]-H[1,2]^2/H[2,2],1/solve(H)[1,1])
kn_run2_assert_guard()
cat("P0 deterministic checks PASS. Stochastic and outer flags separate.\n")
print(proc.time())

