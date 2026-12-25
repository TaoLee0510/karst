# The sampler uses the N4 reference in innovation coordinates.
d5_fit <- function(a) {
  k <- d5_config(a)
  old <- a
  old$type <- a$type-4
  if(a$type<=20) {
    old$type <- 15; old$p <- k$rho
    b <- d4_fit(old); b$ar$mu[] <- 0
  } else if(a$type==22)b <- d4_fit(old) else {
    # Marginal working banks are proposals. All acceptances include correlation.
    groups <- lapply(1:4,function(i)d4_bank(d4_bfun(k$y[i]),paste(a$id,i),.01,.4))
    g <- rep(groups,length.out=a$d)
    b <- list(m=vapply(g,function(h)h$m[1],0),s=vapply(g,function(h)h$s[1],0),b=g)
    k$pair <- lapply(seq(1,a$d,2),function(i)d5_pair(k$y[i:(i+1)],k$rho))
    k$allow <- which(vapply(g,function(h)length(h$m)>1,TRUE))
  }
  list(k=k,b=b,old=old)
}
d5_logprior <- function(x)d4_add(log(.95)+dnorm(x,0,d4_sd[1],log=TRUE),
                    log(.05)+dnorm(x,0,d4_sd[2],log=TRUE))
d5_logr <- function(x,z)log(ifelse(z,.05,.95))+
    dnorm(x,0,d4_sd[1+z],log=TRUE)-d5_logprior(x)
d5_level <- function(e,k,b) {
  j <- seq(1,ncol(e),2)
  d <- sweep(e,2,k$y)
  r <- k$rho
  h <- rowSums(dnorm(d[,j,drop=FALSE],0,.05,log=TRUE)+
      dnorm(d[,j+1,drop=FALSE],r*d[,j,drop=FALSE],.05*sqrt(1-r*r),log=TRUE))
  log(2.7)+h+rowSums(d5_logprior(e)-dnorm(e,rep(b$m,each=nrow(e)),rep(b$s,each=nrow(e)),log=TRUE))
}
d5_single_at <- function(e,k,i) {
  j <- if(i%%2)i+1 else i-1
  y <- k$y[i]+k$rho*(e[,j]-k$y[j])
  h <- d5_single(y,.05*sqrt(1-k$rho^2))
  h$y <- y
  h
}
d5_propose <- function(e,z,f,kind,t) {
  k <- f$k; b <- f$b; n <- nrow(e); d <- ncol(e)
  ratio <- 0
  if(kind=="A") {
    z <- matrix(runif(n*d),n)<d4_broad(e)
  } else if(kind=="B") {
    i <- sample.int(d,1)
    h <- d5_single_at(e,k,i)
    z[,i] <- runif(n)<h$p
    l <- 1+z[,i]
    e[,i] <- h$y*h$b[l]+rnorm(n)*sqrt(h$v[l])
  } else if(kind=="C") {
    j <- sample.int(d/2,1)
    i <- (2*j-1):(2*j)
    h <- k$pair[[j]]
    l <- sample.int(4,n,TRUE,h$p)
    z[,i] <- h$z[l,]>0
    for(g in 1:4) {
      r <- which(l==g)
      if(length(r))e[r,i] <- sweep(matrix(rnorm(2*length(r)),ncol=2)%*%h$R[[g]],2,h$m[g,],"+")
    }
  } else if(kind=="D") {
    if(!length(k$allow))return(NULL)
    i <- k$allow[sample.int(length(k$allow),1)]
    h <- b$b[[i]]
    from <- sample.int(length(h$m),n,TRUE)
    to <- 1+(from-1+sample.int(length(h$m)-1,n,TRUE))%%length(h$m)
    x <- e[,i]; y <- h$m[to]+(x-h$m[from])*h$s[to]/h$s[from]
    lab <- d4_broad(h$m)>.5
    new <- xor(z[,i],xor(lab[from],lab[to]))
    ratio <- log(h$s[to]/h$s[from])+dnorm(y,b$m[i],b$s[i],log=TRUE)-
      dnorm(x,b$m[i],b$s[i],log=TRUE)+d5_logr(y,new)-d5_logr(x,z[,i])
    stopifnot(max(abs(x-(h$m[from]+(y-h$m[to])*h$s[from]/h$s[to])))<1e-9)
    e[,i] <- y; z[,i] <- new
  } else {
    u <- sweep(sweep(e,2,b$m),2,b$s,"/")
    if(kind=="P") {
      i <- sample.int(d,ceiling(d/3))
      u[,i] <- sqrt(.51)*u[,i,drop=FALSE]+.7*rnorm(n*length(i))
    } else {
      v <- d4_switch(f$old,b,n=n)
      ratio <- d4_switch(f$old,b,u=u)-d4_switch(f$old,b,u=v)
      u <- v
    }
    e <- d4_e(u,b); z <- matrix(runif(n*d),n)<d4_broad(e)
  }
  list(e=e,z=z,ratio=ratio)
}
d5_run <- function(a,f,arm,n,r,phase,jump="BBCD",mult=1) {
  if(a$type!=21) {
    o <- d4_sample(f$old,f$b,if(arm==5)5 else 4,n,r,phase=paste("N5",phase))
    o$x <- if(a$type==22)o$obs else sweep(.15*o$obs[,1:a$d,drop=FALSE],2,f$k$mu,"+")
    return(o)
  }
  seed <- n2_seed("N5",a$id,phase,arm,n,r,jump,mult)
  d <- a$d; k <- f$k; b <- f$b
  e <- d4_e(d4_init(a,n),b)
  ell <- d5_level(e,k,b)
  z <- matrix(runif(n*d),n)<d4_broad(e)
  origin <- z; changed <- returned <- z & FALSE
  logw <- rep(-log(n),n); w <- rep(1/n,n); roots <- seq_len(n)
  t <- 0; L <- 0; path <- list(); ancestry <- list()
  checks <- c(.25,.5,.75,.90,1)
  sched <- sort(unique(c(checks,((1:12)/12)^2)))
  keys <- c("P","S","A","B","C","D")
  attempts <- accepted <- up <- down <- setNames(integer(6),keys)
  pre <- NULL
  while(t<1) {
    i <- length(path)+1; stopifnot(i<=512)
    u <- if(arm==5)sched[i] else min(d4_next(w,ell,t),checks[checks>t])
    inc <- (u-t)*ell
    v <- d4_norm(logw+inc)
    cess <- n*exp(2*v$log-n2_lse(logw+2*inc))
    stopifnot(arm==5 || cess>=n*(.8-1e-7))
    logw <- logw+inc-v$log
    w <- v$w; L <- L+v$log; t <- u
    ess <- d4_ess(w)
    reset <- arm!=5 && t<1 && ess<n/2
    path[[i]] <- c(t,v$log,cess,ess,max(w),reset)
    if(reset) {
      ix <- d4_systematic(w)
      ancestry[[length(ancestry)+1]] <- ix
      roots <- roots[ix]; e <- e[ix,]; z <- z[ix,]; ell <- ell[ix]
      origin <- origin[ix,]; changed <- changed[ix,]; returned <- returned[ix,]
      w[] <- 1/n;logw[] <- -log(n)
    }
    if(t==1)pre <- c(L,colSums(w*expm1(e)),colSums(w*d4_broad(e)))
    moves <- if(reset)c("P","S") else if(arm==5)if(i%%2)"P" else "S"
    if(t %in% checks && arm!=0)moves <- c(moves,rep(strsplit(jump,"")[[1]],mult))
    for(kind in moves) {
      h <- d5_propose(e,z,f,kind,t)
      if(is.null(h))next
      value <- d5_level(h$e,k,b)
      lr <- (t-as.integer(kind %in% c("B","C")))*(value-ell)+h$ratio
      stopifnot(all(is.finite(lr)))
      ok <- log(runif(n))<lr
      attempts[kind] <- attempts[kind]+n
      accepted[kind] <- accepted[kind]+sum(ok)
      up[kind] <- up[kind]+sum(ok & !z & h$z)
      down[kind] <- down[kind]+sum(ok & z & !h$z)
      e[ok,] <- h$e[ok,]; z[ok,] <- h$z[ok,]; ell[ok] <- value[ok]
      changed <- changed | z!=origin
      returned <- returned | (changed & z==origin)
    }
  }
  H <- do.call(rbind,path)
  stopifnot(abs(sum(H[,2])-L)<1e-9,abs(sum(w)-1)<1e-9)
  anc <- d4_ess(rowsum(w,roots,reorder=FALSE))
  cat("PATH",a$id,arm,n,r,seed,jump,mult,"t_loginc_cess_ess_max_reset",c(t(H)),
      "hash",digest::digest(list(e,z,logw,ancestry),algo="sha256"),"\n")
  cat("JUMP",a$id,arm,n,r,jump,mult,"PSABCD",attempts,accepted,up,down,
      "returns",colSums(returned),"terminalBefore",pre,"after",L,colSums(w*expm1(e)),
      colSums(w*d4_broad(e)),"anc",length(unique(roots)),anc,"\n")
  list(x=e,logF=L,w=w,anc=anc,minESS=min(H[,4]),maxw=max(H[,5]))
}
