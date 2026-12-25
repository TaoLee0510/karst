# New draws for each complete temperature ladder. Position is fastest.
d10_thermal <- function(a,k,v,grid,anchor,burn=96L,keep=192L) {
  ids <- which(a$K==k-1); m <- length(grid); d <- a$d
  chains <- 8L; N <- m*chains; row <- seq_len(N); at <- rep(seq_len(m),chains)
  t <- grid[at]
  H <- lapply(grid,function(x)d10_kernel(a,x))
  field <- function(f)do.call(rbind,lapply(H,"[[",f))
  MU <- field("M"); SD <- field("S")
  CV <- do.call(rbind,lapply(H,function(h)do.call(cbind,h$B)))
  lp <- matrix(unlist(lapply(H,"[[","L")),m,byrow=TRUE)
  ch <- d10_kernel(a,0)
  covar <- a$sigma^2+.35^2*a$bits
  make <- function(z) {
    p <- z+(at-1)*a$nc
    u <- matrix(rnorm(N*d),N)
    for(i in seq(1,d,2)) {
      b <- CV[p,(i+1)/2]
      u[,i+1] <- (b*u[,i]+sqrt(SD[p,i+1]^2-b^2)*u[,i+1])/SD[p,i+1]
    }
    MU[p,,drop=FALSE]+SD[p,,drop=FALSE]*u
  }
  ell <- function(e)d7_ell(a,list(e=e))
  seed <- n2_seed("N10",a$id,"thermal",k,v)
  starts <- d10_draw(a,ch,ids,N)
  z <- d7_codes(starts$z); e <- starts$e; L <- ell(e)
  label <- matrix(0L,keep,N); resp <- values <- matrix(0,keep,N)
  history <- matrix(0L,keep,N)
  walker <- row; swaps <- moves <- nonlocal <- flips <- 0
  bank <- a$bank[[1]]
  pairs <- combn(d,2)
  for(s in seq_len(burn+keep)) {
    # Global reference proposal, followed by symmetric exchange of two sites.
    y <- d10_draw(a,ch,ids,N); l <- ell(y$e)
    accept <- log(runif(N))<t*(l-L)
    z[accept] <- d7_codes(y$z)[accept]; e[accept,] <- y$e[accept,]; L[accept] <- l[accept]
    ij <- pairs[,1+(s-1)%%ncol(pairs)]; map <- a$bits
    map[,ij] <- map[,rev(ij)]
    y <- e; y[,ij] <- y[,rev(ij)]
    l <- ell(y); dest <- d7_codes(map)[z]
    accept <- dest%in%ids & log(runif(N))<t*(l-L)
    flips <- flips+sum(accept & dest!=z)
    z[accept] <- dest[accept]
    if(v>=2) {
      # Uniform supported label and conditional physical draw proposed jointly.
      # Conditional normal densities cancel after marginalization.
      dest <- ids[sample.int(length(ids),N,TRUE)]
      accept <- log(runif(N)) < lp[cbind(at,dest)]-lp[cbind(at,z)]
      nonlocal <- nonlocal+sum(accept & dest!=z)
      z[accept] <- dest[accept]
    }
    e <- make(z); L <- ell(e)
    if(v>=2) {
      x <- e[,1]; y <- e; y[,1] <- d4_mixdraw(bank,N)
      r <- sqrt(covar[z,1]); l <- ell(y)
      lr <- dnorm(y[,1],0,r,log=TRUE)-dnorm(x,0,r,log=TRUE)+d4_mixlog(bank,x)-d4_mixlog(bank,y[,1])
      accept <- log(runif(N))<lr+t*(l-L)
      e[accept,1] <- y[accept,1]; L[accept] <- l[accept]
    }
    if(v>0) {
      ix <- which(at%%2==s%%2 & at<m)
      yes <- log(runif(length(ix)))<z10_ratio(t[ix],t[ix+1],L[ix],L[ix+1])
      swaps <- swaps+sum(yes); moves <- moves+length(ix)
      ix <- ix[yes]; zidx <- row
      zidx[ix] <- ix+1L; zidx[ix+1] <- ix
      L <- L[zidx]; z <- z[zidx]; e <- e[zidx,,drop=FALSE]; walker <- walker[zidx]
    }
    if(s>burn) {
      u <- s-burn; label[u,] <- z; values[u,] <- L; resp[u,] <- e[,1]
      history[u,walker] <- at
    }
  }
  stopifnot(all(label%in%ids))
  J <- lapply(seq_len(m),function(i)which(at==i))
  batch <- function(ix)lapply(J,function(j)values[,j[ix],drop=FALSE])
  h <- z10_est(grid,batch(1:4),batch(5:8),log(a$tab$p[k]))
  trips <- vapply(seq_len(chains),function(j)z10_cycle(history[,(j-1)*m+seq_len(m),drop=FALSE]),numeric(3))
  entry <- function(X) {
    g <- z10_diag(X)
    c(if(is.finite(g["rhat"]))g["rhat"] else Inf,if(is.finite(g["ess"]))g["ess"] else 0)
  }
  cuts <- d9_parts(d10_kernel(a),anchor)
  stats <- t(vapply(seq_len(m),function(i) {
    ix <- J[[i]]; M <- label[,ix,drop=FALSE]
    D <- list(entry(values[,ix]),entry(resp[,ix]),entry(1*(resp[,ix]>a$y[1]/2)))
    # Fixed scale and structurally constant labels/tails carry no mixing test.
    if(length(ids)>1)for(g in ids)D[[length(D)+1]] <- entry(1*(M==g))
    variable <- 0
    for(j in seq_len(ncol(cuts)))if(diff(range(cuts[ids,j]))>0) {
      variable <- variable+1
      D[[length(D)+1]] <- entry(matrix(cuts[M,j],keep))
    }
    U <- do.call(rbind,D)
    c(max(U[,1]),min(U[,2]),length(ids),variable)
  },numeric(4)))
  maxR <- max(stats[,1]); minE <- min(stats[,2])
  cat("THERM",a$id,k,v,seed,"t",grid,"RhatESS",c(t(stats)),"nodeMean",h$nodes$mean,
      "trips",c(trips),"MCSE",h$mcse,"\n")
  data.frame(id=a$id,k,v,nodes=m,forward=h$logZ,bridge=h$bridge,reverse=h$reverse,TI=h$TI,
    gap=h$gap,overlap=h$overlap,mcse=unname(h$mcse["forward"]),spread=h$ladder_spread,
    rhat=maxR,ess=minE,movement=flips,linked=nonlocal,swaps=swaps,attempt=moves,
    up=sum(trips[1,]),down=sum(trips[2,]),returns=sum(trips[3,]),valid=h$valid,
    pass=h$valid&&minE>=100&&maxR<=1.01&&max(h$nodes$ladder_range)<=.01&&
         max(h$nodes$forward_bridge)<=.01&&(v==0||all(trips[3,]>0)))
}
