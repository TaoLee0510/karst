# N2 P0. Dense synthetic kernels only. Each row of x is one draw.
n2_lse <- function(x) {
  stopifnot(length(x)>0L, all(is.finite(x)))
  max(x)+log(sum(exp(x-max(x))))
}
n2_rows <- function(x) {
  stopifnot(is.matrix(x), all(is.finite(x)))
  a <- Reduce(pmax, as.data.frame(x))
  a+log(rowSums(exp(x-a)))
}
n2_mass <- function(w) {
  stopifnot(all(is.finite(w)), all(w>=0), sum(w)>0, is.finite(sum(w)))
  w/sum(w)
}
n2_seed <- function(...) {
  s <- km_seed(paste("OL1d","N2",...,sep="|"))
  set.seed(s,kind="Mersenne-Twister",normal.kind="Inversion",sample.kind="Rejection")
  s
}
n2_var <- function(w,m,v,h,z) {
  n <- length(w)
  stopifnot(all(lengths(list(m,v,h,z))==n),!anyNA(h),!anyNA(z),
            all(is.finite(c(m,v))),all(v>=0))
  ok <- w>0
  w <- n2_mass(w)[ok]
  m <- m[ok]; v <- v[ok]; h <- h[ok]; z <- z[ok]
  avg <- function(i) ave(w*m,i,FUN=sum)/ave(w,i,FUN=sum)
  hz <- avg(interaction(h,z,drop=TRUE)); a <- avg(h)
  mu <- sum(w*m)
  parts <- c(within=sum(w*v),mode=sum(w*(m-hz)^2),scale=sum(w*(hz-a)^2),
             history=sum(w*(a-mu)^2))
  total <- sum(w*(v+(m-mu)^2))
  stopifnot(abs(sum(parts)-total)<=1e-10*max(1,total))
  c(mean=mu,variance=total,sd=sqrt(total),parts)
}
# Mixtures include point masses. Use the left inverse of the aggregate CDF.
n2_normal <- function(w,m,sd) {
  w <- n2_mass(w)
  stopifnot(all(sd>=0),all(is.finite(c(m,sd))),length(w)==length(m),length(sd)==length(w))
  cdf <- function(x) sum(w*pnorm(x,m,sd))
  q <- function(p) {
    lo <- min(m-10*sd); hi <- max(m+10*sd)
    for (i in 1:60) {
      mid <- (lo+hi)/2
      if (cdf(mid)<p) lo <- mid else hi <- mid
    }
    hi
  }
  mu <- sum(w*m)
  c(mean=mu,variance=sum(w*(sd^2+(m-mu)^2)),positive=1-cdf(0),
    lo=q(.025),hi=q(.975))
}
n2_mode <- function(fn,x) {
  for (i in 1:100) {
    a <- fn(x)
    if (!all(is.finite(c(x,a$J,a$g,a$H)))) return(NULL)
    if (all(a$g==0)) break
    u <- tryCatch(chol(a$H),error=function(e) NULL)
    d <- if(is.null(u)) a$g else backsolve(u,forwardsolve(t(u),a$g))
    if (max(abs(a$g))<1e-12 && max(abs(d))<1e-11) break
    for (k in 0:40) {
      y <- x-d*2^-k
      if (fn(y)$J<=a$J+1e-14) break
    }
    if (k==40) return(NULL)
    x <- y
  }
  a <- fn(x)
  lambda <- min(eigen(a$H,symmetric=TRUE,only.values=TRUE)$values)
  if (!is.finite(lambda) || lambda<=0 || max(abs(a$g))>=1e-6) return(NULL)
  half <- sum(log(diag(chol(a$H))))
  check <- determinant(a$H,logarithm=TRUE)
  stopifnot(check$sign==1, abs(2*half-as.numeric(check$modulus))<=1e-8)
  c(a,list(x=x,lambda=lambda,half=half,L=a$J+half-length(x)*log(2*pi)/2))
}
n2_start <- function(fn,x) {
  a <- n2_mode(fn,x)
  if (is.null(a)) return(NULL)
  b <- n2_mode(fn,a$x)
  if (is.null(b) || max(abs(a$x-b$x))>=.001 ||
      max(abs(c(a$J-b$J,a$half-b$half,a$L-b$L)))>.001) return(NULL)
  a
}
n2_match <- function(a,b) {
  d <- a$x-b$x
  d2 <- max(sum(d*(a$H%*%d)),sum(d*(b$H%*%d)))
  close <- max(abs(d))<.001
  c(merge=close && d2<=1e-4 && abs(a$J-b$J)<=.001 && abs(a$half-b$half)<=.001,
    inspect=close || d2<=16,d2=d2)
}
n2_bank <- function(fn,starts) {
  ids <- which(lengths(starts)>0)
  if (!length(ids)) return(list(available=FALSE,fail=length(starts)))
  ids <- ids[order(vapply(starts[ids],function(a) a$J,0),ids)]
  modes <- paths <- list()
  labels <- rep(NA_integer_,length(starts))
  for(i in ids) {
    a <- starts[[i]]
    merged <- FALSE
    for(j in seq_along(modes)) {
      b <- modes[[j]]; checks <- n2_match(a,b)
      if(checks["inspect"]) {
        at <- function(t) a$x+t*(b$x-a$x)
        mid <- n2_mode(fn,at(.5))
        barrier <- max(vapply(c(.25,.5,.75),function(t) fn(at(t))$J,0))-max(a$J,b$J)
        dest <- if(is.null(mid)) "unresolved" else if(n2_match(mid,b)["merge"]) "rep" else
          if(n2_match(mid,a)["merge"]) "start" else "other"
        paths[[length(paths)+1L]] <- list(start=i,rep=j,checks=checks,barrier=barrier,dest=dest)
      }
      if(checks["merge"]) {merged <- TRUE; break}
    }
    if(!merged) { j <- length(modes)+1L; modes[[j]] <- a }
    labels[i] <- j
  }
  lm <- -vapply(modes,function(a) a$L,0)
  weak <- vapply(modes,function(a) a$lambda<.002,TRUE)
  logF <- n2_lse(lm); p <- exp(lm-logF)
  list(available=TRUE,modes=modes,labels=labels,paths=paths,fail=sum(is.na(labels)),
       M0=lm[1],logF=logF,p=p,weak=sum(p[weak]),
       logF_strong=if(all(weak)) NA_real_ else n2_lse(lm[!weak]))
}
# Normalized full proposal. The t parameter is a scale precision.
n2_q <- function(x,bank,independent=FALSE) {
  K <- length(bank$p); m <- ncol(x)
  mix <- if(independent) rep(1/K,K) else .8*bank$p+.2/K
  nu <- if(independent) 5 else 7
  tail <- if(independent) .25 else .1
  gauss <- heavy <- matrix(NA_real_,nrow(x),K)
  for(k in 1:K) {
    a <- bank$modes[[k]]
    y <- sweep(x,2,a$x)
    d <- rowSums((y%*%a$H)*y)
    gauss[,k] <- a$half-m*log(2*pi)/2-d/2
    heavy[,k] <- a$half+lgamma((nu+m)/2)-lgamma(nu/2)-m*log(nu*pi)/2-
      (nu+m)/2*log1p(d/nu)
  }
  add <- function(x,w) sweep(x,2,log(w),"+")
  soft <- function(x) exp(x-n2_rows(x))
  list(logq=n2_rows(cbind(add(gauss,(1-tail)*mix),add(heavy,tail*mix))),
       resp=soft(add(gauss,bank$p)),equal=soft(gauss))
}
n2_stream <- function(bank,logtarget,key,j,z,rep,independent,n=16384L) {
  K <- length(bank$p); m <- length(bank$modes[[1]]$x)
  mix <- if(independent) rep(1/K,K) else .8*bank$p+.2/K
  seed <- n2_seed(key,j,if(independent) "equal5" else "mix7","P0",z,rep)
  k <- sample.int(K,n,replace=TRUE,prob=mix)
  nu <- if(independent) 5 else 7
  tail <- runif(n)<(if(independent) .25 else .1)
  w <- matrix(rnorm(n*m),n,m)
  w[tail,] <- w[tail,,drop=FALSE]/sqrt(rchisq(sum(tail),nu)/nu)
  x <- matrix(NA_real_,n,m)
  for(i in 1:K) if(any(k==i)) {
    a <- bank$modes[[i]]
    x[k==i,] <- sweep(t(backsolve(chol(a$H),t(w[k==i,,drop=FALSE]))),2,a$x,"+")
  }
  q <- n2_q(x,bank,independent)
  logw <- logtarget(x)-q$logq
  stopifnot(length(logw)==n,all(is.finite(logw)),max(abs(rowSums(q$resp)-1))<1e-9)
  list(x=x,logw=logw,resp=q$resp,equal=q$equal,seed=seed)
}
n2_draws <- function(draws,n) {
  slice <- function(k) do.call(rbind,lapply(draws,function(d) as.matrix(d[[k]])[seq_len(n),,drop=FALSE]))
  x <- slice("x"); lw <- c(slice("logw")); r <- slice("resp")
  logsum <- n2_lse(lw); w <- exp(lw-logsum); wk <- w*r
  p <- colSums(wk)
  ess <- function(v) if(sum(v)==0) 0 else 1/sum((v/sum(v))^2)
  ce <- apply(wk,2,ess)
  obj <- function(v) {
    ord <- order(v); cw <- cumsum(w[ord])
    q <- function(u) v[ord[which(cw>=u)[1]]]
    mu <- sum(w*v)
    c(mean=mu,variance=sum(w*(v-mu)^2),positive=sum(w[v>0]),lo=q(.025),hi=q(.975))
  }
  out <- t(apply(x,2,obj))
  if (ncol(x)==2) out <- rbind(out,pair=obj(x[,1]-x[,2]))
  # Soft labels are fixed across primary and validation estimators.
  use <- p>0; wk <- wk[,use,drop=FALSE]
  mu <- colSums(wk*x[,1])/p[use]
  va <- colSums(wk*sweep(matrix(x[,1],nrow(x),length(mu)),2,mu)^2)/p[use]
  dec <- n2_var(p[use],mu,va,rep(1,length(mu)),rep(1,length(mu)))
  stopifnot(abs(dec["variance"]-out[1,"variance"])<=1e-8*max(1,out[1,"variance"]))
  list(logF=logsum-log(length(lw)),p=p,equal=colSums(w*slice("equal")),
       ess=ess(w),maxw=max(w),component=ce,overlap=sum(w*(1-Reduce(pmax,as.data.frame(r)))),
       obs=out,variance=dec,ok=ess(w)>=max(100,.05*length(w)) && max(w)<=.01 && all(ce[p>=.01]>=50))
}
n2_vector <- function(a) c(logF=a$logF,setNames(a$p,paste0("p",seq_along(a$p))),
                            c(a$obs[,c("mean","positive","lo","hi"),drop=FALSE]))
n2_steps <- function(bank,logtarget,key,j=1,z=numeric()) {
  if (!isTRUE(bank$available)) return(list(available=FALSE,passed=FALSE))
  z <- digest::digest(as.double(z),algo="sha256")
  out <- list(); prev <- NULL; streak <- 0L
  size <- c(1,length(bank$p)); series <- integer(5)
  streams <- lapply(c(FALSE,TRUE),function(v) lapply(1:4,function(r)
    n2_stream(bank,logtarget,key,j,z,r,v)))
  seeds <- unlist(lapply(streams,function(d) vapply(d,function(a)a$seed,0)))
  stopifnot(!anyDuplicated(seeds))
  for(n in c(256,1024,4096,16384)) {
    runs <- lapply(streams,function(d) lapply(d,function(a) n2_draws(list(a),n)))
    pooled <- lapply(streams,n2_draws,n=n)
    current <- sapply(pooled,n2_vector)
    b <- rep(c("logF","weights","mean","sign","interval"),
             c(size,rep(nrow(pooled[[1]]$obs),2),2*nrow(pooled[[1]]$obs)))
    worst <- function(v) vapply(unique(b),function(k)max(abs(v[b==k])),0)
    ref <- if(is.null(prev)) rep(Inf,nrow(current)) else apply(abs(current-prev),1,max)
    reps <- sapply(runs,function(v) apply(sapply(v,n2_vector),1,function(x)diff(range(x))))
    metrics <- cbind(refine=worst(ref),spreadA=worst(reps[,1]),spreadB=worst(reps[,2]),
                     method=worst(current[,1]-current[,2]))
    gap <- max(ref); spread <- apply(reps,2,max); cross <- max(metrics[,4])
    good <- all(vapply(c(runs[[1]],runs[[2]]),function(a)a$ok,TRUE))
    series <- ifelse(good & apply(metrics,1,max)<=.01,series+1L,0L)
    streak <- min(series)
    out[[as.character(n)]] <- list(n=n,replicates=runs,pooled=pooled,gap=gap,
                   spread=spread,cross=cross,good=good,streak=streak,
                   metrics=metrics,series=series)
    prev <- current
  }
  list(available=TRUE,steps=out,seeds=seeds,passed=streak>=2)
}
# Box scale sensitivities and independent history priors.
n2_box <- log(c(.0001,.5))
n2_clip <- function(x) pmax(pmin(x,n2_box[2]),n2_box[1])
n2_history <- function(h,logE,type) {
  n <- length(h)
  stopifnot(n>0,all(is.finite(h)),all(h>0),all(diff(h)>0),length(logE)==n)
  t <- log(h)
  p <- switch(type,H0=rep(1,n),H1=rep(1/n,n),
              H2=if(n==1) 1 else n2_mass(diff(c(t[1],(t[-1]+t[-n])/2,t[n]))),
              stop("unknown history rule"))
  ok <- is.finite(logE)
  if(!any(ok)) return(list(complete=FALSE,available=FALSE,bounds=c(0,1)))
  if(type=="H0") p <- as.numeric(seq_along(h)==which.max(ifelse(ok,logE,-Inf)))
  present <- ok & p>0
  lw <- log(p[present])+logE[present]
  total <- n2_lse(lw); prob <- rep(NA_real_,n); prob[ok] <- 0
  prob[present] <- exp(lw-total)
  list(complete=all(ok),available=TRUE,bounds=if(all(ok)) c(0,0) else c(0,1),
       prior=p,p=prob,logF=total,conditional=!all(ok))
}
n2_compass <- function(f,z,caps=c(150,300)) {
  z <- n2_clip(z); val <- f(z); step <- .25; count <- 1L; out <- list()
  for (cap in caps) {
    while(count<cap && step>=.001) {
      old <- val
      for(i in 1:3) for(sign in c(-1,1)) {
        y <- z; y[i] <- n2_clip(z[i]+sign*step)
        if (identical(y,z)) next
        a <- f(y); count <- count+1L
        stopifnot(is.finite(a))
        if(a<val-1e-10) {z <- y; val <- a}
      }
      if(val==old) step <- step/2
    }
    pg <- sapply(c(.001,.0005),function(d) {
      g <- apply(diag(d,3),2,function(e) (f(n2_clip(z+e))-f(n2_clip(z-e)))/
                    sum(n2_clip(z+e)-n2_clip(z-e)))
      max(abs(z-n2_clip(z-g)))
    })
    out[[as.character(cap)]] <- list(z=z,value=val,pg=pg,evals=count,
                      budget=step>=.001,ok=all(pg<=.05) && abs(f(z)-val)<=.001)
  }
  out
}
n2_boxprob <- function(m,s) pnorm(n2_box[2],m,s)-pnorm(n2_box[1],m,s)
# Quadratic inward stencil. This P0 Gaussian integral requires diagonal curvature.
n2_laplace <- function(f,z,d) {
  n <- length(z)
  dx <- diag(ifelse(z+2*d<=n2_box[2],d,-d),n)
  stopifnot(all(z+2*dx>=n2_box[1]),all(z+2*dx<=n2_box[2]))
  val <- f(z); a <- apply(dx,2,function(e) f(z+e))
  b <- apply(dx,2,function(e) f(z+2*e))
  g <- (-3*val+4*a-b)/(2*diag(dx)); A <- diag((val-2*a+b)/d^2)
  for(i in 2:n) for(j in 1:(i-1)) A[i,j] <- A[j,i] <-
    (f(z+dx[,i]+dx[,j])-a[i]-a[j]+val)/(dx[i,i]*dx[j,j])
  if(max(abs(A-diag(diag(A))))>1e-7 || min(diag(A))<=0) stop("unsupported P0 curvature")
  s <- 1/sqrt(diag(A)); center <- z-g/diag(A); prob <- n2_boxprob(center,s)
  list(A=A,center=center,s=s,prob=prob,logF=-val+sum((g*s)^2)/2+
         n*log(2*pi)/2+sum(log(s))+sum(log(prob)))
}
n2_legendre <- function(n) {
  k <- 1:(n-1); a <- matrix(0,n,n)
  a[cbind(k,k+1)] <- k/sqrt(4*k^2-1)
  e <- eigen(a+t(a),symmetric=TRUE)
  list(u=(1+e$values)/2,w=e$vectors[1,]^2)
}
n2_transform <- function(u,center,s,frac) {
  stopifnot(all(u>=0),all(u<=1),frac>0,frac<=1)
  a <- n2_box[1]; b <- n2_box[2]
  if (!is.finite(s)) return(list(z=a+u*(b-a),q=rep(1/(b-a),length(u))))
  s <- min(2,max(.1,s)); prob <- n2_boxprob(center,s)
  stopifnot(prob>0)
  lo <- a; hi <- b
  for(k in 1:55) {
    z <- (lo+hi)/2
    F <- frac*(z-a)/(b-a)+(1-frac)*(pnorm(z,center,s)-pnorm(a,center,s))/prob
    lo <- ifelse(F<=u,z,lo); hi <- ifelse(F>u,z,hi)
  }
  list(z=z,q=frac/(b-a)+(1-frac)*dnorm(z,center,s)/prob)
}
n2_halton <- function(n,key,j,r) {
  u <- sapply(c(2,3,5),function(b) {
    v <- seq_len(n); x <- 0; base <- b
    while(any(v>0)) {x <- x+(v%%b)/base; v <- v%/%b; base <- base*b}
    x
  })
  seed <- n2_seed(key,j,"Z2","Halton",r)
  list(u=sweep(u,2,runif(3),"+")%%1,seed=seed)
}
# Node callback returns log F and the conditional normal mean and SD.
n2_rule <- function(fun,center,s,n,halton=NULL) {
  if(is.null(halton)) {
    q <- n2_legendre(n)
    ids <- as.matrix(expand.grid(rep(list(1:n),3)))
    u <- matrix(q$u[ids],ncol=3); w <- apply(matrix(q$w[ids],ncol=3),1,prod)
  } else {
    u <- halton[seq_len(n),,drop=FALSE]
    w <- rep(1/n,n)
  }
  z <- u
  for(i in 1:3) {
    t <- n2_transform(u[,i],center[i],s[i],if(is.null(halton)) .2 else .5)
    z[,i] <- t$z; w <- w/t$q
  }
  val <- fun(z)
  stopifnot(length(val$logF)==nrow(z),all(is.finite(val$logF)))
  lw <- val$logF+log(w); logF <- n2_lse(lw)
  list(logF=logF,w=exp(lw-logF),m=val$m,sd=val$sd,nodes=z)
}
n2_aggregate <- function(h,rules,type) {
  a <- n2_history(h,vapply(rules,function(t)t$logF,0),type)
  stopifnot(a$complete)
  w <- unlist(Map(function(t,p)t$w*p,rules,a$p),use.names=FALSE)
  m <- unlist(lapply(rules,function(t)t$m),use.names=FALSE)
  sd <- unlist(lapply(rules,function(t)t$sd),use.names=FALSE)
  dec <- n2_var(w,m,sd^2,rep(h,vapply(rules,function(t)length(t$w),0)),seq_along(w))
  obs <- n2_normal(w,m,sd)
  stopifnot(max(abs(dec[1:2]-obs[1:2]))<1e-8)
  list(logF=a$logF,p=a$p,obs=rbind(obs),variance=dec)
}

