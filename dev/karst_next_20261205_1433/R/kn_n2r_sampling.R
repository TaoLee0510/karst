# Dense artificial targets only. No verification values enter the proposal API.
nr_search <- function(fn,d,id,key) {
  s <- n2_seed("N2R",key,id,"bank")
  x <- switch(id,
    wide=matrix(runif(80*d,-16,16),80,d),
    omit=matrix(runif(80*d,-2,2),80,d),
    rbind(matrix(rep(c(-3,3,0,.5),d),4,d),matrix(rnorm(36*d),36,d),
          matrix(rnorm(40*d),40,d)*rep(c(1,3),20)))
  a <- lapply(seq_len(nrow(x)),function(i)n2_start(fn,x[i,]))
  cat("START",key,id,s,"failed",which(!lengths(a)),"coordinates",c(x),"\n")
  a
}

nr_profile <- function(fn,b,key) lapply(seq_along(b$p),function(k) {
  a <- b$modes[[k]]
  eg <- eigen(a$H,symmetric=TRUE)
  root <- eg$vectors
  sigma <- 1/sqrt(eg$values)
  # Put the weakest axis first, including on the original Hessian proposal.
  ord <- rev(seq_along(sigma))
  root <- root[,ord,drop=FALSE]
  sigma <- sigma[ord]
  adjusted <- sigma
  for(i in which(sigma>1/sqrt(.002))) {
    widths <- c()
    for(s in c(-1,1)) for(r in c(.5,2,4.5)) {
      loss <- function(t) fn(a$x+s*t*root[,i])$J-a$J-r
      h <- .125
      while(loss(h)<0 && h<2^24) h <- h*2
      t <- if(loss(h)>=0) uniroot(loss,c(0,h),tol=1e-11)$root else NA_real_
      cat("PROFILE",key,k,i,s,r,"bracket",0,h,"radius",t,"gap",loss(t),"\n")
      stopifnot(is.finite(t),abs(loss(t))<1e-7)
      widths <- c(widths,t/sqrt(2*r))
    }
    adjusted[i] <- median(widths)
  }
  list(center=a$x,axes=root,sigma=sigma,profile=adjusted)
})

nr_proposal <- function(b,profiles,arm,validation) {
  K <- length(b$p)
  prob <- if(validation) rep(1/K,K) else .8*b$p+.2/K
  nu <- if(validation) 5 else 7
  tail <- if(validation) .25 else .10
  multi <- arm %in% c("B","C")
  scale <- if(multi) c(.7,1,1.7,2) else c(1,1)
  mix <- if(multi) c(c(.2,.6,.2)*(1-tail),tail) else c(1-tail,tail)
  a <- list()
  for(k in seq_len(K)) for(i in seq_along(scale)) {
    p <- profiles[[k]]
    sd <- if(arm=="0") p$sigma else p$profile
    a[[length(a)+1L]] <- list(k=k,m=p$center,R=p$axes,s=sd*scale[i],
      nu=if(i==length(scale)) nu else Inf,prob=prob[k]*mix[i])
  }
  a
}

nr_prob <- function(q) n2_mass(vapply(q,function(z)z$prob,0))
nr_logq <- function(x,q,margin=FALSE) {
  # Projection along the first eigenvector, only for one-mode Q1 cases.
  p <- nr_prob(q)
  stopifnot(all(p>0),!margin || all(vapply(q,function(g)
    isTRUE(all.equal(g$R,q[[1]]$R)),TRUE)))
  tab <- matrix(0,nrow(x),length(q))
  for(i in seq_along(q)) {
    g <- q[[i]]
    y <- sweep(x,2,g$m)%*%g$R
    s <- g$s
    if(margin) { y <- y[,1,drop=FALSE]; s <- s[1] }
    D <- rowSums(sweep(y,2,s,"/")^2)
    d <- length(s); nu <- g$nu
    tab[,i] <- log(p[i])-sum(log(s))+
      if(is.infinite(nu)) -d*log(2*pi)/2-D/2 else
      lgamma((nu+d)/2)-lgamma(nu/2)-d*log(nu*pi)/2-(nu+d)/2*log1p(D/nu)
  }
  n2_rows(tab)
}

nr_uniform <- function(rule,n,d) {
  # Each prefix has one jitter per dyadic stratum. Fill empty children
  # in a random order independently by axis at each subsequent doubling.
  latin <- function() {
    v <- (sample.int(256)-1+runif(256))/256
    while(length(v)<n) {
      m <- 2*length(v)
      missed <- setdiff(0:(m-1),floor(v*m))
      v <- c(v,(sample(missed)+runif(m/2))/m)
    }
    v
  }
  radical <- function(base) {
    k <- seq_len(n); v <- 0; f <- 1
    while(any(k>0)) {
      f <- f/base; v <- v+f*(k%%base)
      k <- k%/%base
    }
    (v+runif(1))%%1
  }
  u <- switch(rule,IID=matrix(runif(n*d),n,d),
    STR=vapply(seq_len(d),function(j) latin(),numeric(n)),
    RQ=vapply(c(2,3)[seq_len(d)],radical,numeric(n)))
  stopifnot(all(u>0 & u<1))
  u
}

nr_sample <- function(a,q,bank,rule,n,key) {
  seed <- n2_seed("N2R",key)
  u <- nr_uniform(rule,n,a$d)
  x <- u
  cuts <- c(0,cumsum(nr_prob(q)))
  cuts[length(cuts)] <- 1
  j <- findInterval(u[,1],cuts)
  for(i in seq_along(q)) {
    ix <- which(j==i)
    if(!length(ix)) next
    g <- q[[i]]
    v <- u[ix,,drop=FALSE]
    v[,1] <- (v[,1]-cuts[i])/diff(cuts)[i]
    if(is.infinite(g$nu)) y <- qnorm(v) else {
      y <- v
      y[,1] <- qt(v[,1],g$nu)
      if(a$d==2) y[,2] <- qt(v[,2],g$nu+1)*sqrt((g$nu+y[,1]^2)/(g$nu+1))
    }
    x[ix,] <- sweep(sweep(y,2,g$s,"*")%*%t(g$R),2,g$m,"+")
  }
  ref <- n2_q(x,bank)
  lw <- a$logtarget(x)-nr_logq(x,q)
  stopifnot(all(is.finite(lw)),max(abs(rowSums(ref$resp)-1))<1e-9)
  out <- list(x=x,logw=lw,resp=ref$resp,equal=ref$equal,seed=seed)
  if(a$d==2L) {
    # In the shared eigensystem the second coordinate has an exact conditional
    # Gaussian law. Evaluate the joint at conditional mean, divide by its
    # conditional density there, and use the full first-coordinate marginal q.
    stopifnot(length(bank$p)==1)
    p <- q[[1]]
    v <- p$R[,2]; mode <- bank$modes[[1]]
    sd <- 1/sqrt(sum(v*(mode$H%*%v)))
    y <- x-(sweep(x,2,mode$x)%*%v)%*%t(v)
    lm <- a$logtarget(y)-dnorm(0,0,sd,log=TRUE)-nr_logq(x,q,TRUE)
    stopifnot(all(is.finite(lm)))
    out$cond <- list(x=y,sd=sd*abs(c(v,v[1]-v[2])),logw=lm)
  }
  out
}

nr_freeze <- function(a,b,profiles,arm,validation,key) {
  q <- nr_proposal(b,profiles,arm,validation)
  if(arm=="C") {
    pilot <- nr_sample(a,q,b,"IID",2048,paste(key,"pilot"))
    w <- exp(pilot$logw-n2_lse(pilot$logw))
    cat("PILOT",key,pilot$seed,"ESS",1/sum(w^2),"hash",
        digest::digest(pilot,algo="sha256"),"\n")
    # Fit local scales with weighted soft assignments and a fixed defensive
    # remainder. Validation retains equal total mode weights and t5 tails.
    for(i in seq_along(q)) {
      g <- q[[i]]
      w1 <- w*pilot$resp[,g$k]
      if(sum(w1)^2>50*sum(w1^2)) {
        sd <- sqrt(colSums(n2_mass(w1)*(sweep(pilot$x,2,g$m)%*%g$R)^2))
        ratio <- sd/profiles[[g$k]]$profile
        q[[i]]$s <- g$s*pmax(.5,pmin(2,ratio))
      }
    }
  }
  cat("FROZEN",key,digest::digest(q,algo="sha256"),"p,nu,scales",
      unlist(lapply(q,function(g)c(g$prob,g$nu,g$s))),"\n")
  q
}
