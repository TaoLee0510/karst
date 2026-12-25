# Weighted diagnostics and explicitly disjoint restricted normalizers.
d6_mass <- function(a,g,w,ref) {
  code <- 1+c(g$z%*%2^(0:(a$d-1)))
  A <- matrix(0,2^a$d,2)
  bycode <- rowsum(cbind(w,w*w),code,reorder=FALSE)
  A[unique(code),] <- bycode
  R <- cbind(g$z,outer(pmin(3,rowSums(g$z)),0:3,"=="))
  if(a$free)R <- cbind(R,outer(findInterval(g$x,d4_breaks),1:4,"=="))
  R <- cbind(R,as.numeric(!code %in% ref$idx))
  ix <- ref$idx
  P <- rbind(cbind(colSums(w*R),colSums((w*R)^2)),A[ix,,drop=FALSE])
  P <- P[c(seq_len(ncol(R)-1),ncol(R)+seq_along(ix),ncol(R)),,drop=FALSE]
  p <- P[,1]; ce <- p*p/pmax(P[,2],1e-300)
  stopifnot(length(p)==length(ref$p),abs(sum(A[,1])-1)<1e-8)
  weak <- ref$alloc<.01
  list(p=p,ce=ce,A=A[,1],omitted=sum(ref$alloc[A[,1]==0]),
       rel=if(any(weak))max(abs(A[weak,1]/ref$alloc[weak]-1)) else 0)
}
d6_sample <- function(a,ref,phase,arm,n,r,A=1,B=if(arm==1)0 else 3,D=if(arm==5)3 else 0) {
  seed <- n2_seed("N6","dense",a$id,phase,arm,n,r,A,B,D)
  base <- arm==0
  cell <- d6_cells(a,arm,n)
  g <- d6_start(a,cell,A,base)
  L <- log(cell$tab$p); lw <- -log(cell$sizes[cell$index])
  roots <- seq_len(n); t <- 0; step <- 0; last <- changed <- returned <- rep(FALSE,n)
  first <- rep(NA_real_,n); records <- list()
  initial <- g$z
  times <- d6_schedule
  if(arm==6)times <- sort(c(times,(times+c(0,head(times,-1)))/2))
  cat("BEGIN",a$id,phase,arm,n,r,A,B,D,seed,"sizes",cell$sizes,"prior",exp(L),"\n")
  for(u in times) {
    step <- step+1
    ell <- d6_ll(a,g,A,base)
    before <- g
    inc <- (u-t)*ell
    if(D) {
      move <- d6_D(a,g,t,u,ell,D,step)
      inc <- move$inc;g <- move$g
    }
    ess <- cess <- loginc <- mw <- numeric(cell$h)
    reset <- rep(FALSE,cell$h)
    for(j in seq_len(cell$h)) {
      i <- cell$ix[[j]]
      tmp <- d4_norm(lw[i]+inc[i])
      loginc[j] <- tmp$log
      cess[j] <- length(i)*exp(2*tmp$log-n2_lse(lw[i]+2*inc[i]))
      lw[i] <- lw[i]+inc[i]-tmp$log
      ess[j] <- d4_ess(tmp$w); mw[j] <- max(tmp$w)
      reset[j] <- arm!=6 && u<1 && ess[j]<length(i)/2
    }
    L <- L+loginc
    Z <- n2_lse(L)
    W <- exp(lw+L[cell$index]-Z)
    pre <- c(d4_ess(W),max(W),sum(W[last]),sum(last))
    ix <- seq_len(n)
    for(j in which(reset)) {
      i <- cell$ix[[j]]
      ix[i] <- i[d4_systematic(exp(lw[i]))];lw[i] <- -log(length(i))
    }
    sub <- function(g)list(z=g$z[ix,,drop=FALSE],e=g$e[ix,,drop=FALSE],x=g$x[ix])
    if(any(reset)) {
      g <- sub(g); before <- sub(before)
      initial <- initial[ix,,drop=FALSE]
      roots <- roots[ix]; last <- last[ix]; changed <- changed[ix]; returned <- returned[ix]
      first <- first[ix]
    }
    W <- exp(lw+L[cell$index]-Z)
    survived <- c(sum(W[last]),sum(last),length(unique(roots[last])))
    checkpoint <- u %in% d6_times
    update <- d6_move(a,g,u,cell,A,B,base,checkpoint)
    g <- update$g
    flip <- g$z!=before$z
    up <- sum(flip & g$z==1); down <- sum(flip & g$z==0)
    old <- abs(before$e)>.05; new <- abs(g$e)>.05
    last <- rowSums(flip)>0
    first[last & !changed] <- u
    changed <- changed | last
    returned <- returned | (changed & rowSums(g$z!=initial)==0)
    anc <- d4_ess(rowsum(W,roots,reorder=FALSE))
    cat("STEP",a$id,arm,n,r,u,"Z",Z,"loginc",loginc,"cellLogZ",L,"cess",cess,"ess",ess,
        "top",mw,"resets",as.integer(reset),"before",pre,"survival",survived,
        "accepted",update$acc,"labelUpDown",up,down,"physicalUpDown",sum(!old & new),sum(old & !new),
        "newWeight",sum(W[last]),"first",sum(first==u,na.rm=TRUE),"returns",sum(returned),
        "founders",length(unique(roots)),anc,"\n")
    if(checkpoint) {
      j <- match(u,d6_times); q <- ref[[j]]
      h <- d6_mass(a,g,W,q)
      stopifnot(abs(sum(W)-1)<1e-8)
      cat("LEVEL",a$id,arm,n,r,u,"Z",Z,"p",h$p,"ce",h$ce,"omitted",h$omitted,
          "maxWeakRelative",h$rel,"error",Z-q$L,max(abs(h$p-q$p)),"\n")
      records[[j]] <- list(L=Z,p=h$p,A=h$A,omitted=h$omitted)
    }
    t <- u
  }
  active <- h$p>=.01 | q$p>=.01
  valid <- d4_ess(W)>=max(100,n*.05) && max(W)<=.01 && all(h$ce[active]>=50) &&
    anc>=max(100,n*.05)
  cat("TERMINAL",a$id,arm,n,r,valid,d4_ess(W),max(W),anc,min(h$ce[active]),
      "firstTimes",table(factor(first,levels=times)),"sha256",
      digest::digest(list(g,W,roots),algo="sha256"),"\n")
  list(z=g$z,x=g$x,W=W,levels=records,valid=valid,anc=anc)
}
d6_fitobs <- function(a,z,x,w) {
  obs <- matrix(0,a$d,5)
  for(i in seq(1,a$d,2)) {
    code <- 1+z[,i]+2*z[,i+1]
    g <- d6_pair(a,i,1,if(a$free)x else d4_m)
    if(a$free) {
      ww <- w
      at <- function(field)unlist(lapply(g$h,"[[",field))[seq_along(x)+length(x)*(code-1)]
    } else {
      ww <- vapply(1:4,function(k)sum(w[code==k]),0)
      at <- function(field)unlist(lapply(g$h,"[[",field))
    }
    for(j in 1:2)obs[i+j-1,] <- d5_obs(ww,at(paste0("m",j)),sqrt(at(paste0("v",j))))
  }
  obs
}
