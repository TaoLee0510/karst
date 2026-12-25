# Joint influence pilot and independent founder and allocation screen.
d9_kernel <- function(a,t=1) {
  H <- lapply(seq(1,a$d,2),function(i)d6_pair(a,i,t,d4_m)$h)
  M <- S <- a$bits*0; L <- rep(0,a$nc); B <- list()
  for(k in seq_along(H)) {
    i <- 2*k-1
    j <- 1+a$bits[,i]+2*a$bits[,i+1]
    val <- function(f)vapply(H[[k]],"[[",0,f)[j]
    L <- L+val("lp")
    M[,i] <- val("m1"); M[,i+1] <- val("m2")
    S[,i] <- sqrt(val("v1")); S[,i+1] <- sqrt(val("v2"))
    B[[k]] <- val("cov")/S[,i]
  }
  list(L=L,M=M,S=S,B=B)
}
d9_law <- function(h,x) t(vapply(seq_len(ncol(h$M)),function(j)
  d5_obs(x,h$M[,j],h$S[,j]),numeric(5)))
d9_parts <- function(h,obs) {
  do.call(cbind,lapply(seq_len(ncol(h$M)),function(i) {
    cbind(pnorm(log1p(obs[i,4]),h$M[,i],h$S[,i]),
          pnorm(log1p(obs[i,5]),h$M[,i],h$S[,i],lower.tail=FALSE))
  }))
}
d9_train <- function(a) {
  train <- d8_train(a)
  start <- d4_clock()
  policy <- vector("list",a$H); pop <- integer(a$H)
  for(k in seq_len(a$H)) {
    tmp <- lapply(1:4,function(i)d8_one(a,"N9-risk",k,64,i,1,train$grid[[k]],swap=TRUE)$levels[[8]])
    anc <- vapply(tmp,function(x)d7_ancestor(x$W,x$root),numeric(3))
    ell <- vapply(tmp,"[[",0,"L")
    cv <- sd(exp(ell-max(ell)))/mean(exp(ell-max(ell)))
    pop[k] <- if(max(anc[2,])>.25||min(anc[1,])<10)8 else if(max(anc[2,])<=.1&&cv<=.05)2 else 4
    cat("PILOTRISK",a$id,k,min(anc[1,]),max(anc[2,]),cv,pop[k],"\n")
    policy[[k]] <- list(levels=rep(list(d7_merge(tmp)),8))
  }
  s <- d8_join(policy)[[8]]
  h <- d8_cond(a,s,1,6)
  ker <- d9_kernel(a)
  Q <- d9_law(ker,h$A)
  contrib <- d9_parts(ker,Q)*h$A/.025
  stopifnot(max(abs(colSums(contrib)-1))<1e-7)
  E <- apply(h$W,2,d4_ess)
  tau <- apply(contrib,1,max)
  pick <- h$A>=.01 | tau>=.01 | (h$A>=.001 & E<50)
  cat("PILOTSEL",a$id,"A",h$A,"tail",tau,"ESS",E,"pick",pick,"\n")
  train$pop <- pop; train$mass <- h$A; train$pick <- pick
  train$extra <- d4_clock()-start
  train
}
d9_layout <- function(a,tr,n,A=0,B=FALSE) {
  # The floor and exact integer increments constrain total costs.
  P <- if(A==3)tr$pop else rep(c(2,4,8)[A+1],a$H)
  groups <- list(); parent <- integer(); risk <- numeric()
  for(k in seq_len(a$H)) {
    ids <- which(a$K==k-1)
    chosen <- if(B)ids[tr$pick[ids]] else integer()
    left <- setdiff(ids,chosen)
    sub <- c(as.list(chosen),if(length(left))list(left))
    p <- vapply(sub,function(z)sum(tr$mass[z]),0)
    p <- p/sum(p)
    groups <- c(groups,sub)
    parent <- c(parent,rep(k,length(sub)))
    risk <- c(risk,tr$v[k,"joint"]*(.25/length(p)+.75*p))
  }
  prior <- vapply(groups,function(ids)sum(a$prior[ids]),0)
  stopifnot(identical(sort(as.integer(unlist(groups))),seq_len(a$nc)),
    max(abs(d7_tab(parent,prior,a$H)-a$tab$p))<1e-12)
  m <- P[parent]
  if(sum(2*m)>n)stop("Infeasible two-particle floor")
  if(!B && !A)size <- d8_equip(n,tr$v[,"joint"]) else {
    size <- 2*m
    ideal <- n*(.25/length(m)+.75*risk/sum(risk))
    # Allocate whole population blocks in order of relative shortfall.
    while(sum(size)<n) {
      ix <- which(m<=n-sum(size))
      stopifnot(length(ix)>0)
      j <- ix[which.max(ideal[ix]/(size[ix]+.5*m[ix]))]
      add <- min(m[j]*max(1,floor((ideal[j]-size[j])/m[j])),m[j]*floor((n-sum(size))/m[j]))
      size[j] <- size[j]+add
    }
  }
  stopifnot(sum(size)==n,all(size%%m==0),all(size>=2*m))
  list(group=groups,k=parent,m=m,prior=prior,size=size)
}
