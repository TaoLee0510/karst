# Replay the N3 A/B carrier and challenger without editing the frozen search.
n4_search<-function(B,full=TRUE){
  C<-B$C;a<-C$a;tm<-clock_n2()
  many<-list(n3_discover(C,a))
  if(full){
    Z<-n3_scales(C,list(a))$B[1:7,]
    for(i in 2:7){
      dest<-n3_track(C,list(a),Z[i,],paste0("carrier",i))
      stopifnot(length(dest)==1)
      tracked<-n3_track(C,many[[i-1]],Z[i,],paste0("multi",i))
      many[[i]]<-n3_join(c(tracked,n3_discover(C,dest[[1]])))
      for(v in many[[i]]){
        back<-n3_track(C,list(v),Z[i-1,],paste0("reverse",i))
        cat("N4REVERSE",B$key,i,length(n3_join(c(many[[i-1]],back)))-length(many[[i-1]]),"\n")
      }
    }
  }
  B$A<-lapply(many[[1]],function(a)n3_kernel(C,a))
  B$allQ<-lapply(do.call(c,many),function(a)n3_kernel(C,a))
  B$search<-clock_n2()-tm
  cat("BANKFREEZE",B$key,lengths(many),n1_hash(B$allQ),B$search,"\n")
  if(full){
    for(i in seq_along(many)){
      at<-many[[i]]
      extra<-n3_search(C,at[[1]],"D","C")
      whole<-n3_join(c(at,extra$modes))
      missing<-vapply(whole,function(h)!any(vapply(at,function(v)n3_equal(v,h)[1]==1,TRUE)),TRUE)
      U<-do.call(cbind,lapply(whole,function(h)h$u[-C$it]))
      Zmat<-matrix(at[[1]]$z,3,length(whole))
      W<-n4_resp(B,U,Zmat)
      F<-n4_fx(B,U)
      for(j in seq_along(whole)){
        cat("MODE4",B$key,i,j,missing[j],at[[1]]$z[3],whole[[j]]$J,whole[[j]]$half,whole[[j]]$eig,
          sum(W[,j]),sum(W[,j]>.5),paste(as.integer(W[,j]>.5),collapse=""),F[j,],"\n")
      }
      cat("UNION4",B$key,i,at[[1]]$z[3],length(at),length(whole),sum(missing),
          nrow(unique(t(W>.5))),max(apply(F,2,function(y)diff(range(y)))),"\n")
    }
  }
  B
}
# State-independent pair selection from the correlation of residuals under
# the local covariance. Its reverse selection probability is identical.
n4_pairs<-function(B){
  A<-diag(B$d)[B$V$g,,drop=FALSE];A[,B$V$coef]<- -B$D
  R<-cov2cor(A%*%chol2inv(B$Q$U)%*%t(A))
  diag(R)<-0
  pair<-max.col(abs(R),ties.method="first")
  stopifnot(all(pair!=seq_len(B$n)))
  cat("PAIRS",B$key,pair,range(abs(R[cbind(seq_len(B$n),pair)])),"\n")
  B$pair<-pair
  B
}
n4_global_lq<-function(Q,x){
  L<-vapply(Q,function(g)g$ld-.5*colSums((g$U%*%(x-g$x))^2),numeric(ncol(x)))
  n2_rows(L)-log(length(Q))-.5*nrow(x)*log(2*pi)
}
n4_switch<-function(B,x,z,a,kind){
  n<-ncol(x);y<-x
  if(kind=="bank"){
    Q<-B$A;ix<-sample.int(length(Q),n,TRUE)
    for(k in unique(ix)){
      j<-ix==k
      y[,j]<-Q[[k]]$x+backsolve(Q[[k]]$U,matrix(rnorm(B$d*sum(j)),B$d))
    }
    return(list(y=y,D=n4_global_lq(Q,x)-n4_global_lq(Q,y)))
  }
  stopifnot(B$k=="B1",kind%in%c("one","pair"))
  u<-n4_scale(B,z,a)[3,]
  # The proposal on original residuals has allocation .5/.5 for exploration.
  # The model allocation remains .95/.05. The density scale cancels at fixed z.
  sd1<-exp(z[3,]);sd2<-sqrt(sd1^2+.35^2)
  logg<-function(v){
    p<-dnorm(v,0,sd1,log=TRUE);q<-dnorm(v,0,sd2,log=TRUE)
    pmax(p,q)+log1p(exp(-abs(p-q)))-log(2)
  }
  trend<-B$D%*%x[B$V$coef,,drop=FALSE];j<-sample.int(B$n,n,TRUE)
  D<-numeric(n)
  for(k in seq_len(if(kind=="one")1L else 2L)){
    if(k==2L)j<-B$pair[j]
    I<-cbind(B$V$g[j],seq_len(n));T<-trend[cbind(j,seq_len(n))]
    old<-(x[I]-T)*exp(u)
    new<-rnorm(n,0,ifelse(runif(n)<.5,sd1,sd2))
    y[I]<-T+new*exp(-u)
    D<-D+logg(old)-logg(new)
  }
  list(y=y,D=D)
}
