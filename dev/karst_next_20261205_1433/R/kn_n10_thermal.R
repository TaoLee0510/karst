# N10. All local and swap transitions stay inside a single parent reference.
z10_ratio <- function(beta_i,beta_j,L_i,L_j) (beta_i-beta_j)*(L_j-L_i)

# Each row records a permutation of positions by physical walker.
# An endpoint departure is counted on arrival at the opposite endpoint.
# Consecutive trips 1 -> m -> 1 -> m give one complete return.
z10_cycle <- function(path) {
  m <- ncol(path)
  stopifnot(m>1L,nrow(path)>0L,all(is.finite(path)),all(path>=1 & path<=m))
  v <- vapply(seq_len(m),function(j) {
    p <- path[,j]
    z <- rle(p[p==1L|p==m])$values
    d <- diff(z)
    c(sum(d>0),sum(d<0),length(d)%/%2L)
  },numeric(3))
  setNames(rowSums(v),c("up","down","returns"))
}

z10_diag <- function(x) z9_diag(x,iid=FALSE)

# The point estimates, edge equations and power-scale quadrature use N9.
# A column is one independent replica ladder across *all* temperatures.
# Sum delta influences over the ladder before estimating any variance.
z10_est <- function(t,A,B,log_mass=0) {
  z <- z9_est(t,A,B,log_mass)
  na <- ncol(A[[1L]])
  nb <- ncol(B[[1L]])
  stopifnot(na>=2L,nb>=2L,all(vapply(A,ncol,1L)==na),all(vapply(B,ncol,1L)==nb))
  m <- length(t)
  dt <- diff(t)
  Fa <- Ba <- numeric(na)
  Rb <- Bb <- numeric(nb)
  LA <- matrix(log_mass,na,m)
  LB <- matrix(log_mass,nb,m)
  den <- z$edges$slope
  for(j in seq_len(m-1L)) {
    u <- A[[j]]*dt[j]
    v <- B[[j+1L]]*dt[j]
    LA[,j+1L] <- LA[,j]+apply(u,2,z9_lmean)
    LB[,j+1L] <- LB[,j]+apply(B[[j]]*dt[j],2,z9_lmean)
    Fa <- Fa+colMeans(exp(u-z$edges$forward[j]))-1
    Rb <- Rb+1-colMeans(exp(z$edges$reverse[j]-v))
    # The derivative in the bridge equation is negative.
    if (den[j]>0) {
      a <- colMeans(plogis(u-z$edges$bridge[j]))
      b <- colMeans(plogis(z$edges$bridge[j]-v))
      Ba <- Ba+(a-mean(a))/den[j]
      Bb <- Bb-(b-mean(b))/den[j]
    } else {
      Ba[] <- Bb[] <- NA_real_
    }
  }
  X <- vapply(A,colMeans,numeric(na))
  Ta <- drop(X%*%z$nodes$weight)
  Ga <- drop(X%*%(z$nodes$weight-z$nodes$coarse_weight))
  va <- function(x) var(x)/length(x)
  z$mcse <- sqrt(c(forward=va(Fa),bridge=va(Ba)+va(Bb),reverse=va(Rb),TI=va(Ta),
                   gap=if(m>2L)va(Ga) else NA_real_,
                   forward_bridge=va(Fa-Ba)+va(Bb),forward_TI=va(Fa-Ta)))
  # Remove integrated MCSEs that assume independent temperatures.
  z$bridge_mcse <- z$reverse_mcse <- z$TI_mcse <- z$gap_mcse <- NULL
  z$edges$TI_mcse <- sqrt(vapply(seq_len(m-1L),function(j)
                      va((X[,j]+X[,j+1L])*dt[j]/2),0))
  z$ladder <- LA[,m]
  z$ladder_B <- LB[,m]
  z$nodes$ladder_range <- apply(rbind(LA,LB),2,function(a)diff(range(a)))
  z$nodes$forward_bridge <- abs(z$nodes$logZ-z$nodes$bridge)
  z$ladder_spread <- z$nodes$ladder_range[m]
  z$mixed <- isTRUE(z$mixed)&&isTRUE(z$min_ess>=100)
  z
}

# Retain the N9 sweep. Add a joint Gaussian shared/local pCN step.
# At t=1, cycle through the N6 single, linked and reciprocal bank MH moves.
# Every third sweep includes the exact additional step for that endpoint.
z10_chain <- function(B,P,grid,draws,seed,exchange,id) {
  set.seed(seed)
  g <- e8_grid(B)
  stopifnot(B$ref==2L,length(B$base)==1L,length(grid)==nrow(g))
  K <- 4L
  I <- rep(seq_len(nrow(g)),lengths(grid))
  nt <- length(I)
  n <- K*nt
  node <- rep(seq_len(nt),each=K)
  tower <- rep(seq_len(K),nt)
  jj <- I[node]
  tau <- rep(unlist(grid,use.names=FALSE),each=K)
  k <- g$k[jj]
  h <- g$h[jj]
  pos <- rep(sequence(lengths(grid)),each=K)
  fin <- which(tau==1)
  lower <- which(tau<1)
  upper <- lower+K
  stopifnot(all(jj[lower]==jj[upper]),all(tower[lower]==tower[upper]),
            all(tau[lower]<tau[upper]),all(tau[fin]==1))
  V <- e8_pack(lapply(seq_len(nrow(g)),function(j)
               s6_start(B,K*lengths(grid)[j],g$k[j],g$h[j])))
  burn <- 2L*draws
  track <- matrix(0L,draws+1L,n)
  swap <- attempt <- integer(n)
  L <- H <- Z1 <- Z2 <- Z3 <- code <- mode <- matrix(0,draws,n)
  site <- which(B$obs)
  F <- array(0,c(draws,n,length(site)))
  act <- c("shared","scale","joint","pcn","swap","focus","fine","joint_pcn",
           "one","pair","bank")
  moves <- matrix(0,length(act),4L,dimnames=list(act,c("attempt","accepted","label","veto")))
  update <- function(name,a,b,ok,veto=0) {
    moves[name,] <<- moves[name,]+c(ncol(a$X),ok,sum(colSums(a$b!=b$b)>0),veto)
    b
  }
  id0 <- seq_len(n)
  walker <- id0
  for(iter in seq_len(burn+draws)) {
    # These six transitions match e8_step with one sweep.
    for(kind in c("shared",if(!B$fixed)"scale","joint","pcn","swap","focus")) {
      res <- switch(kind,
              joint=e8_refresh(B,V,tau,k),
              pcn=e8_pcn(B,V,tau),
              focus=e8_refresh(B,V,tau,k,P$focus),
              s6_update(B,V,tau,kind,k,h,"silent",rep(1/n,n)))
      V <- update(kind,V,res$V,res$n)
    }
    r <- .08
    E <- sqrt(1-r^2)*V$E+r*s6_sd(V$Z,V$b)*rnorm(B$n*n)
    Y <- s6_eval(B,V$X[B$ix,,drop=FALSE],V$Z,E,V$b)
    ok <- log(runif(n))<pmin(0,tau*(Y$L-V$L))
    V <- update("fine",V,s6_merge(V,Y,ok),sum(ok))
    # The reference conditional on scales is a single Gaussian in shared
    # coordinates, independent of the standardized residual innovations.
    S <- V$X[B$ix,,drop=FALSE]
    mu <- B$base[[1L]]$m*s6_scale(B,V$Z)
    a <- .22
    W <- mu+sqrt(1-a*a)*(S-mu)+a*(s6_shared(B,V$Z)-mu)
    E <- sqrt(1-a*a)*V$E+a*s6_sd(V$Z,V$b)*rnorm(B$n*n)
    Y <- s6_eval(B,W,V$Z,E,V$b)
    ok <- log(runif(n))<pmin(0,tau*(Y$L-V$L))
    V <- update("joint_pcn",V,s6_merge(V,Y,ok),sum(ok))
    kind <- c("one","pair","bank")[1L+(iter-1L)%%3L]
    if(kind!="bank" || length(B$A)>1L) {
      A <- s6_sub(V,fin)
      Y <- s6_update(B,A,1,kind,k[fin],h[fin],id,rep(1/length(fin),length(fin)))
      V <- e8_put(V,update(kind,A,Y$V,Y$n,Y$veto),fin)
    }
    # Odd and even substeps are products of disjoint reciprocal swaps.
    # Record each half step for round trips, including visits between sweeps.
    if(iter==burn+1L) {
      walker <- id0
      track[1L,] <- pos
    }
    if(exchange) {
      pick <- id0
      l <- lower[pos[lower]%%2L==iter%%2L]
      u <- l+K
      loga <- z10_ratio(tau[l],tau[u],V$L[l],V$L[u])
      ok <- log(runif(length(l)))<pmin(0,loga)
      pick[l[ok]] <- u[ok]
      pick[u[ok]] <- l[ok]
      V <- s6_sub(V,pick)
      walker <- walker[pick]
      if(iter>burn) {
        attempt[l] <- attempt[l]+1L
        swap[l] <- swap[l]+ok
      }
    }
    if(iter>burn) {
      r0 <- iter-burn
      track[r0+1L,walker] <- pos
      L[r0,] <- V$L
      H[r0,] <- V$L+V$q
      Z1[r0,] <- V$Z[1,]
      Z2[r0,] <- V$Z[2,]
      Z3[r0,] <- V$Z[3,]
      code[r0,] <- p9_code(V$b)
      F[r0,,] <- n4_fx(B,V$X)
      X <- n4_transform(B,V$X,V$Z,1,TRUE)$x
      score <- vapply(B$A,function(a)a$ld-.5*colSums((a$U%*%(X-a$x))^2),numeric(n))
      mode[r0,] <- max.col(score,ties.method="first")
      stopifnot(all(s6_k(V$b)==k),B$fixed||all(n4_band(V$Z)==h))
    }
  }
  stopifnot(all(is.finite(c(L,H,F))),all(jj==jj[walker]),all(tower==tower[walker]))
  cols <- split(id0,node)
  cycles <- lapply(seq_len(nrow(g)),function(j) {
    ix <- which(jj==j)
    t(vapply(seq_len(K),function(p) {
      Y <- track[,ix[tower[ix]==p],drop=FALSE]
      stopifnot(all(abs(diff(Y))<=1))
      z10_cycle(Y)
    },numeric(3)))
  })
  list(L=lapply(cols,function(ix)L[,ix,drop=FALSE]),H=H,Z1=Z1,Z2=Z2,Z3=Z3,
       code=code,F=F,mode=mode,track=track,cycles=cycles,cols=cols,
       swap=matrix(swap,nrow=K),attempt=matrix(attempt,nrow=K),moves=moves,burn=burn)
}

# Diagnostic panels use the retained samples at each *fixed* temperature.
# A nonstructural constant is unresolved. A mode is the highest-scoring
# frozen A/B Gaussian at this point in the N4 chart.
z10_panel <- function(B,P,X,i,j,codes) {
  at <- X$cols[[i]]
  L <- X$L[[i]]
  q <- dim(L)
  H <- X$H[,at,drop=FALSE]
  Z <- if(!B$fixed) cbind(log_scale1=c(X$Z1[,at]),log_scale2=c(X$Z2[,at]),
                           log_scale3=c(X$Z3[,at]))
  a <- c(X$code[,at])
  assignment <- outer(a,codes,"==")
  if(length(codes))colnames(assignment) <- paste0("code_",format(codes,scientific=FALSE,trim=TRUE))
  if(length(codes) && length(codes)<sum(choose(B$n,if(j==4L)3:B$n else j-1L)))
    assignment <- cbind(assignment,remainder=!(a%in%codes))
  M <- if(length(B$A)>1L) {
     m <- outer(c(X$mode[,at]),seq_along(B$A),"==")
     colnames(m) <- paste0("mode_",seq_along(B$A))
     m
  }
  sites <- which(B$obs)
  F <- matrix(X$F[,at,,drop=FALSE],prod(q))
  colnames(F) <- paste0("fitness_",sites)
  lo <- sweep(F,2,P$tailpts[,1],"<=")
  hi <- sweep(F,2,P$tailpts[,2],">=")
  colnames(lo) <- paste0("lower_",sites)
  colnames(hi) <- paste0("upper_",sites)
  panel <- cbind(tilt=c(L),logH=c(H),Z,F,lo,hi,M,assignment)
  stopifnot(all(is.finite(panel)),isTRUE(!anyDuplicated(colnames(panel))))
  diag <- matrix(NA_real_,ncol(panel),8L,dimnames=list(colnames(panel),
                    c("mean","rhat","ess","rho1","between","up","down","returns")))
  diag[,1] <- colMeans(panel)
  diag[,6:8] <- 0
  for(r in seq_len(ncol(panel))) {
    x <- matrix(panel[,r],q[1],q[2])
    if(all(x==x[1L]))next
    d <- z10_diag(x)
    diag[r,2:5] <- d[c("rhat","ess","rho1","between")]
    if(all(x==0|x==1)) {
      dx <- diff(x)
      diag[r,6:8] <- c(sum(dx>0),sum(dx<0),sum(colSums(abs(dx))%/%2L))
    }
  }
  diag
}

z10_fit <- function(B,P,method,n,i,stage="score",draws=as.integer(16*sqrt(n/256))) {
  tm <- clock_n2()
  grid <- switch(method,independent=P$grid,exchange=P$grid,refined=P$refine)
  g <- e8_grid(B)
  key <- paste("temp10",stage,P$key,method,n,i,sep=":")
  seed <- vapply(c("A","B"),function(b)km_seed(paste(key,b,sep=":")),0)
  stopifnot(length(unique(seed))==2L,all(lengths(grid)>2L),all(g$m>0))
  A <- z10_chain(B,P,grid,draws,seed[1L],method!="independent",paste0(key,":A"))
  D <- z10_chain(B,P,grid,draws,seed[2L],method!="independent",paste0(key,":B"))
  byParent <- split(seq_len(sum(lengths(grid))),rep(seq_len(nrow(g)),lengths(grid)))
  est <- lapply(seq_len(nrow(g)),function(j) {
    ix <- byParent[[j]]
    z <- z10_est(grid[[j]],A$L[ix],D$L[ix],log(g$m[j]))
    k <- g$k[j]
    codes <- unique(c(P$keys[[j]],if(k==2L)2^(intersect(c(5L,27L),1:B$n)-1L)))
    stopifnot(all(pmin(4L,1+colSums(p9_decode(codes,B$n)))==k))
    z$diag <- lapply(ix,function(a)list(A=z10_panel(B,P,A,a,k,codes),
                                       B=z10_panel(B,P,D,a,k,codes)))
    z$cycles <- rbind(A$cycles[[j]],D$cycles[[j]])
    z$swap <- rbind(A$swap[,ix[-length(ix)],drop=FALSE],D$swap[,ix[-length(ix)],drop=FALSE])
    z$attempt <- rbind(A$attempt[,ix[-length(ix)],drop=FALSE],D$attempt[,ix[-length(ix)],drop=FALSE])
    z$nodes$failed <- vapply(z$diag,function(M) {
      x <- rbind(M$A,M$B)
      sum(!is.finite(x[,2])|x[,2]>1.01|!is.finite(x[,3])|x[,3]<100)
    },0)
    z$nodes$unresolved <- vapply(z$diag,function(M) {
      x <- rbind(M$A,M$B)
      sum(!is.finite(x[,2])|!is.finite(x[,3]))
    },0)
    z$exclusions <- c(if(B$fixed)"all scales fixed by fixture",if(k==1L)"K=0 fixes all labels",
                      if(length(B$A)==1L)"only one frozen mode")
    z$labels <- codes
    z
  })
  cp <- function(field)t(vapply(est,function(q)
      q$nodes[[field]][match(e8_stops,q$nodes$t)],numeric(8)))
  L <- cp("logZ")
  bar <- cp("bridge")
  ti <- cp("TI")
  rev <- cp("reverse")
  stopifnot(all(is.finite(c(L,bar,ti,rev))))
  norms <- function(x) exp(sweep(x,2,apply(x,2,n4_lse),"-"))
  share <- norms(L)
  ta <- t(vapply(est,function(z) {
    d <- tail(z$diag,1)[[1L]]
    r <- grep("^(lower|upper)_",rownames(d$A))
    (d$A[r,1]+d$B[r,1])/2
  },numeric(2*sum(B$obs))))
  ta <- ta*share[,8]
  total <- colSums(ta)
  tailshare <- sweep(ta,2,pmax(1e-300,total),"/")
  # Conservative union across the fixed pilot, all common checkpoints and tails.
  material <- P$policy[,"mass"]>=.01 | apply(share,1,max)>=.01 |
              apply(tailshare,1,max)>=.01 | any(total==0)
  status <- do.call(rbind,lapply(seq_along(est),function(j) {
    z <- est[[j]]
    x <- do.call(rbind,lapply(z$diag,function(u)rbind(u$A,u$B)))
    trips <- colSums(z$cycles)
    gap <- max(z$nodes$forward_bridge)
    spread <- max(z$nodes$ladder_range)
    pass <- z$valid && all(z$nodes$failed==0) && gap<=.01 && spread<=.01 &&
            (method=="independent"||all(z$cycles[,3]>0))
    data.frame(parent=j,material=material[j],valid=z$valid,mixed=z$mixed,
       pass=pass,logZ=z$logZ,bridge=z$bridge,reverse=z$reverse,TI=z$TI,gap=z$gap,
       overlap=z$overlap,max_bar=gap,max_spread=spread,terminal_spread=z$ladder_spread,
       mcse=z$mcse[[1]],bridge_mcse=z$mcse[[2]],gap_mcse=z$mcse[[5]],
       min_ess=z$min_ess,max_rhat=z$max_rhat,failed=sum(z$nodes$failed),
       unresolved=sum(z$nodes$unresolved),nodes=nrow(z$nodes),
       failing_nodes=sum(z$nodes$failed>0),tests=nrow(x),
       up=trips[1],down=trips[2],returns=trips[3],
       attempts=sum(z$attempt),accepts=sum(z$swap),row.names=NULL)
  }))
  cost <- clock_n2()-tm
  cat("THERMAL10",key,seed,draws,A$burn,sum(lengths(grid)),sum(status$material),
      sum(status$valid),sum(status$mixed),sum(status$pass),cost,"\n")
  list(key=key,seed=seed,method=method,L=L,bar=bar,ti=ti,rev=rev,cost=cost,
       valid=all(status$valid),mixed=all(status$pass[material]),draws=draws,
       burn=A$burn,est=est,status=status,moves=list(A=A$moves,B=D$moves),
       tailshare=tailshare,tailtotal=total,share=share,
       A_L=A$L,B_L=D$L)
}
