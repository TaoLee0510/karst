d11_screened <- function(A,ce,T) A>=.01 | apply(T,1,max)>=.01 | (A>=.001 & ce<50)
d11_train <- function(a) {
  tr <- d10_train(a)
  start <- d4_clock(); E <- d10_old(a)
  tr$ker <- d10_kernel(a)
  tr$anchor <- d9_law(tr$ker,tr$mass)
  tr$cut <- d9_parts(tr$ker,tr$anchor)
  tr$tail <- apply(tr$parts,1,max)
  tr$P <- d7_tab(a$K+1,tr$mass,a$H)
  tr$eff <- tr$varscale <- tr$weak <- tr$ce <- numeric(a$nc)
  tr$cov <- tr$danger <- vector("list",a$H)
  for(k in seq_len(a$H)) {
    ids <- which(a$K==k-1)
    s <- lapply(1:4,function(j)E$d8_one(a,"N11local",k,128,j,1,tr$grid[[k]],swap=TRUE))
    h <- d7_merge(lapply(s,function(x)x$levels[[8]]))
    p <- d10_cond(a,h)
    # Covariance for fixed label proposals, measured in prior innovations.
    U <- h$g$e/sqrt(a$sigma^2+.35^2*h$g$z)
    U <- sweep(U,2,colSums(h$W*U))
    tr$cov[[k]] <- .9*crossprod(U,h$W*U)+.1*diag(a$d)
    # Positive prior floors allow all labels to enter a pilot-independent path.
    ce <- apply(p$W[,ids,drop=FALSE],2,d4_ess)
    tr$ce[ids] <- ce
    tr$eff[ids] <- .8*pmin(1,ce/pmax(1,512*p$A[ids]))
    tr$weak[ids] <- tr$mass[ids]*sqrt(50/pmax(1,ce))
    tr$pick[ids] <- tr$pick[ids]|(tr$mass[ids]>=.001 & ce<50)
    z <- vapply(s,function(x) {
      m <- d10_cond(a,x$levels[[8]])
      exp(m$L)*m$A[ids]
    },numeric(length(ids)))
    dim(z) <- c(length(ids),4)
    tr$varscale[ids] <- .01+apply(z,1,sd)/pmax(rowMeans(z),1e-300)
    risk <- Reduce("|",lapply(s,function(x)x$diag[,"pre"]<32 | x$diag[,"max"]>.1))
    tr$danger[[k]] <- risk | tr$grid[[k]][-1]>=.25
    cat("LOCAL",a$id,k,"eff",tr$eff[ids],"ce",ce,"cost",length(risk),
        "stages",which(tr$danger[[k]]),"cov",tr$cov[[k]],"\n")
  }
  tr$extra <- tr$extra+d4_clock()-start
  tr
}
d11_layout <- function(a,tr,n,B,C) {
  parent <- d8_equip(n,tr$v[,"joint"])/2
  tab <- list()
  for(k in seq_len(a$H)) {
    ids <- which(a$K==k-1); u <- parent[k]
    mass <- tr$mass[ids]
    chosen <- ids[tr$pick[ids]]
    chosen <- chosen[order(tr$priority[chosen],decreasing=TRUE)]
    if(length(chosen)==length(ids))chosen <- head(chosen,-1L)
    if(!C%in%c(1,2,4))chosen <- integer()
    # Predicted ESS per particle includes competition inside each remainder.
    within <- function(g) {
      p <- tr$mass[g]
      if(sum(p)<=0)p[] <- 1
      p <- p/sum(p)
      eff <- tr$eff[g]*p
      ok <- tr$pick[g]
      min(c(sum(eff),eff[ok]))
    }
    repeat {
      rest <- setdiff(ids,chosen)
      G <- c(as.list(chosen),list(rest))
      eps <- vapply(G,within,0)
      floors <- pmax(2,ceiling(ceiling(50/eps)/2))
      if(!length(chosen)||sum(floors)<=u)break
      chosen <- head(chosen,-1L)
    }
    target <- C==3
    if(length(chosen)) {
      p <- vapply(G,function(g)sum(tr$mass[g]),0)
      cost <- (length(tr$grid[[k]])-1)*(1+lengths(G)/length(ids))
      risk <- vapply(G,function(g)sum(tr$mass[g]*tr$varscale[g]),0)/sqrt(cost)
      first <- d10_blocks(u,p,floors); second <- d10_blocks(u,risk,floors)
      size <- if(C==2||(C==4&&min(eps*second)>min(eps*first)))second else first
      stopifnot(all(size>=floors))
    } else {
      size <- u
      if(C==4)target <- any(tr$pick[ids]&tr$ce[ids]<50)
    }
    f <- switch(B,B31=.1,B32=.2,B33=.3,B4=.2,0)
    for(j in seq_along(G)) {
      g <- G[[j]]; v <- size[j]
      # Independent paths estimate the whole subintegral, retaining actual shares.
      nt <- if(f>0 && v>=4)min(v-2,max(2,round(v*f))) else 0
      nc <- if(target && v-nt>=4)min(v-nt-2,max(2,round(v*.2))) else 0
      h <- c(base=v-nt-nc,tail=nt,code=nc)
      for(name in names(h)[h>0])tab[[length(tab)+1L]] <- list(
        ids=g,k=k,u=h[[name]],kind=name,lambda=h[[name]]/v,minimum=floors[j],
        predicted=2*v*eps[j],split=length(G)>1,selected=j<length(G))
    }
  }
  cover <- Reduce("+",lapply(tab,function(x)x$lambda*(seq_len(a$nc)%in%x$ids)))
  stopifnot(sum(vapply(tab,"[[",0,"u"))*2==n,all(vapply(tab,"[[",0,"u")>=2),
            max(abs(cover-1))<1e-12)
  tab
}
