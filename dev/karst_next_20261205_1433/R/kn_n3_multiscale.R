# N3. Artificial R1 fixtures only. Each kernel is a density on u without theta1.
n3_key <- function(b,...)paste("N3",b$key,...,sep="|")
n3_context <- function(b){
  C<-new.env(parent=emptyenv())
  C$count<-c(points=0L,inner=0L,verification=0L)
  C$b<-b
  C$P<-n1_problem(b$S$fit,b$S$fit,11,b$seed)
  C$obj<-n1_tape(C$P)
  C$replay<-n1_tape(C$P)
  C$z<-b$X[b$z]; C$it<-which(b$S$names=="theta1")
  C$rule<-if(b$kind=="C1")r_C1(b$S$rb$tmb_data$residual_scale_value[1])
  C
}
n3_matrix <- function(C,a) {
  x<-C$b$X; x[C$b$z]<-a$z; x[C$b$u]<-a$u
  H<-as.matrix(d2dx_detach(C$b$env$spHess(x,random=TRUE)))
  stopifnot(abs(sum(log(diag(chol(H))))-a$half)<1e-6,abs(a$det_gap)<1e-6)
  H
}
n3_equal <- function(a,b) {
  d<-a$u-b$u
  D<-max(sum(d*(a$H%*%d)),sum(d*(b$H%*%d)))
  c(merge=max(abs(d))<.001 && D<=1e-4 && max(abs(c(a$J-b$J,a$half-b$half)))<=.001,
    inf=max(abs(d)),D2=D,J=abs(a$J-b$J),det=abs(a$half-b$half))
}
n3_fit <- function(C,z,u,verify=FALSE){
  a<-n1_search(C,if(verify)C$replay else C$obj,z,u,full=FALSE,verify=verify)
  if(!isTRUE(a$inner))return(NULL)
  a$H<-n3_matrix(C,a)
  a
}
n3_qual <- function(C,a){
  if(is.null(a))return(NULL)
  v<-n3_fit(C,a$z,a$u,TRUE)
  if(is.null(v)||!n3_equal(a,v)[1]||abs(a$L-v$L)>.001)return(NULL)
  a$eig<-min(eigen(a$H,symmetric=TRUE,only.values=TRUE)$values)
  if(!isTRUE(a$eig>0))return(NULL)
  a
}
n3_prior <- function(C,z){
  b<-C$b; t<-b$S$rb$tmb_data; n<-b$S$n
  x<-b$X; nm<-names(x); x[b$z]<-z
  sd<-c(t$intercept_sd,exp(z[1:2]),.01,t$shell_sd)
  coef<-rnorm(length(t$coef_group),ifelse(t$coef_group==0,t$intercept_mean,0),sd[t$coef_group+1L])
  x[nm=="coef"]<-coef
  s<-exp(z[3])
  r<-switch(b$kind,control=rnorm(n,0,s),B1=rnorm(n,0,sqrt(s^2+.35^2*rbinom(n,1,.05))),
    A2=rnorm(n,0,sqrt(s^2+.2^2)),D2=s*rt(n,6),
    C1=rnorm(n,0,sqrt(s^2+sample(C$rule$add,n,replace=TRUE,prob=C$rule$w))))
  x[nm=="g"]<-as.numeric(t$design%*%coef)+r
  if(any(nm=="balance_level"))x[nm=="balance_level"]<-rnorm(1,0,t$level_sd)
  x[nm=="zeta"]<-rnorm(n,t$zeta_prior_mean,t$zeta_prior_sd)
  fed<-(seq_len(n)-1L)%in%t$edge_to[t$edge_from<t$n_major] & seq_len(n)>t$n_major &
       t$zeta_override==0 & t$balance==1
  if(any(fed)){
    i<-which(nm=="zeta")[fed]
    x[i]<-x[i]-b$env$report(x)$balance_residual[fed]+t$balance_offset[fed]+rnorm(length(i),0,t$balance_sd)
  }
  # No proper depth prior. Restore log depth from the conditional Gamma.
  l<-b$env$report(x)$log_intensity1
  x[nm=="theta1"]<-x[nm=="theta1"]+log(rgamma(1,sum(t$y1)))-n2_lse(l)
  unname(x[b$u])
}
n3_starts <- function(C,a,method,bank){
  s<-C$b$S; d<-length(a$u)
  seed<-km_seed(n3_key(C$b,"bank",method,bank))
  set.seed(seed)
  if(method=="0"){
    first<-if(bank=="A")C$P$bank else mm_starts(s,seed)
    set.seed(km_seed(n3_key(C$b,"extra",bank)))
    W<-s$rb$solver$draw(40L)
    return(c(lapply(first$starts,"[[","u"),lapply(1:40,function(j)s$u0+(if(j%%2)1 else 3)*W[,j])))
  }
  eg<-eigen(a$H,symmetric=TRUE)
  ix<-rev(seq_len(d))
  root<-sweep(eg$vectors[,ix],2,sqrt(eg$values[ix]),"/")
  blocks<-split(seq_len(d),s$names)
  V<-chol2inv(chol(a$H))
  ray<-function(x,r) x*r/sqrt(sum(x*x))
  ans<-list()
  for(i in 1:80){
    ty<-if(method!="D")method else if(i<=4)"A" else if(i<=8)"B" else if(i<=16)c("A","B")[(i%%2)+1L] else c("A","B","B","C")[(i-1L)%%4L+1L]
    r<-c(.5,1,2,4,8,16)[1L+(i-1L)%%6L]
    if(ty=="A"){
      if((i-1L)%%4L<2L)v<-c(root%*%ray(rnorm(d),r)) else{
        ind<-blocks[[1L+((i-1L)%/%4L)%%length(blocks)]]
        v<-numeric(d);v[ind]<-c(t(chol(V[ind,ind,drop=FALSE]))%*%ray(rnorm(length(ind)),r))
      }
      ans[[i]]<-a$u+v
    }else if(ty=="B"){
      m<-min(d,if(i<=4)2L else if(i<=8)4L else if(i<=16)8L else 16L)
      if(i%%2==1L||is.null(last)){
        j<-((i-1L)%/%2L)%%m+1L
        u<-if(i<=32)as.numeric(seq_len(m)==j) else rnorm(m)
        last<-c(root[,1:m,drop=FALSE]%*%ray(u,c(.5,1,2,4,8,16)[1L+((i-1L)%/%2L)%%6L]))
        v<-last
      }else{v<- -last}
      ans[[i]]<-a$u+v
    }else ans[[i]]<-n3_prior(C,a$z)
  }
  ans
}
n3_search <- function(C,carrier,method,bank,n=80L) {
  tm<-clock_n2(); start<-n3_starts(C,carrier,method,bank)[seq_len(n)]
  z<-carrier$z; K<-C$b$key
  cat("BANK3",K,n1_z(z),method,bank,n,n1_hash(start),"\n")
  attempts<-lapply(start,function(u)n3_fit(C,z,u))
  ok<-which(lengths(attempts)>0)
  ids<-ok[order(vapply(attempts[ok],"[[",0,"J"),ok)]
  modes<-list(); label<-rep(NA_integer_,n); gaps<-numeric(); high<-0
  for(i in ids){
    v<-attempts[[i]]; k<-0L
    for(j in seq_along(modes)){
      h<-modes[[j]]
      dist<-n3_equal(v,h)
      if(dist["inf"]<.001||dist["D2"]<=16){
        line<-function(u){x<-C$b$X;x[C$b$u]<-u;x[C$b$z]<-z;C$b$env$f(x,order=0L)[1]}
        barrier<-max(vapply(c(.25,.5,.75),function(t)line(t*v$u+(1-t)*h$u),0))-max(v$J,h$J)
        mid<-n3_fit(C,z,(v$u+h$u)/2,TRUE)
        same<-!is.null(mid)&&n3_equal(mid,h)[1]==1
        high<-max(high,barrier)
        if(!same||!dist[1])cat("BORDER",K,method,bank,i,j,dist,barrier,same,"\n")
        if(dist[1] && same){k<-j;gaps<-c(gaps,dist["D2"]);break}
      }
    }
    if(!k){
      v<-n3_qual(C,v)
      if(is.null(v))next
      k<-length(modes)+1L;modes[[k]]<-v
      cat("ROOT3",K,method,bank,k,i,v$J,v$half,v$grad,v$eig,"\n")
    }
    label[i]<-k
  }
  for(dose in intersect(c(4,8,16,40,80),seq_len(n))){
    x<-label[1:dose]
    cat("SEARCH3",K,n1_z(z),method,bank,dose,sum(is.na(x)),length(unique(na.omit(x))),max(c(0,gaps)),high,clock_n2()-tm,"\n")
  }
  list(modes=modes,label=label,cpu=clock_n2()-tm)
}
n3_join <- function(modes){
  out<-list()
  for(a in modes[order(vapply(modes,"[[",0,"J"))]){
    if(!length(out)||!any(vapply(out,function(x)n3_equal(x,a)[1]==1,TRUE)))out<-c(out,list(a))
  }
  out
}
n3_pct <- function(f) {
  x<-seq(n2_box[1],n2_box[2],length.out=8193)
  a<-f(x); w<-exp(a-max(a))
  s<-c(0,cumsum(w[-1]+w[-length(w)]))
  function(p)approx(s/tail(s,1),x,p,ties="ordered",rule=2)$y
}
n3_z <- function(z,fun,key) {
  shift<-function(j,v){a<-z;a[j]<-v;a}
  combine<-function(L) {
    x<-do.call(rbind,L);x<-x[apply(x,1,function(v)all(is.finite(v)&v>=n2_box[1]&v<=n2_box[2])),,drop=FALSE]
    x[!duplicated(round(x,10)),,drop=FALSE]
  }
  A<-B<-list(z)
  for(h in c(2,4))for(j in 3:1)for(s in c(-1,1))A<-c(A,list(shift(j,z[j]+s*log(h))))
  set.seed(km_seed(key))
  H<-sapply(c(2,3,5),function(base){
    x<-1:32;y<-0;f<-1
    while(any(x>0)){f<-f/base;y<-y+(x%%base)*f;x<-floor(x/base)}
    (y+runif(1))%%1
  })
  joint<-dirs<-list()
  for(F in fun){
    for(p in list(c(.05,.95),c(.25,.75),.5))for(j in 3:1)for(v in F[[j]](p))B<-c(B,list(shift(j,v)))
    h<-sapply(1:3,function(j)F[[j]](H[,j]))
    eg<-eigen(cov(h),symmetric=TRUE)
    for(j in 1:3)for(s in c(-1,1))dirs<-c(dirs,list(colMeans(h)+s*eg$vectors[,j]*sqrt(eg$values[j])))
    joint<-c(joint,unname(split(h,row(h))))
  }
  A<-combine(A);B<-combine(B)
  C<-combine(c(list(z),dirs,joint))
  list(A=A,B=B,C=head(C,25))
}
n3_scales <- function(C,modes){
  b<-C$b;t<-b$S$rb$tmb_data
  F<-lapply(modes,function(a){
    beta<-a$u[b$S$names=="coef"]
    r<-a$u[b$S$names=="g"]-as.numeric(t$design%*%beta)
    f<-lapply(1:2,function(j){
      u<-beta[t$coef_group==j]
      n3_pct(function(z)r_norm(z,length(u),sum(u^2)))
    })
    c(f,list(n3_pct(function(z)r_resid(z,r,b$kind,C$rule))))
  })
  n3_z(C$z,F,n3_key(b,"Z3C"))
}
