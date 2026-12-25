# Sparse feasibility probe. Estimate the restricted one-centre proposal at
# the signed synthetic mode only. No certification of unknown mode coverage.
r_sparse_z4 <- function(r,kind,g){
  q<-colSums(r*r)
  z<-g$z
  v<-exp(2*z)
  if(kind=="control"){
    mat<-r_norm(z,nrow(r),0)+log(g$w)-outer(.5/v,q)
  }else{
    stopifnot(kind=="B1")
    # Evaluate the ratio of the two Gaussian components, one residual at a time.
    a<-r_prior(z)+log(g$w)+nrow(r)*(log(.05)-.5*log(2*pi*(v+.35^2)))
    mat<-a-outer(.5/(v+.35^2),q)
    b<-log(19)+.5*log1p(.35^2/v)
    c0<-.5*(1/v-1/(v+.35^2))
    for(k in seq_len(nrow(r)))mat<-mat+log1p(exp(b-outer(c0,r[k,]^2)))
  }
  base<-apply(mat,2,max)
  base+log(colSums(exp(sweep(mat,2,base))))
}
r_overview<-function(b,id,tabs,rules,N=1024L,extended=FALSE){
  S<-b$S; x<-b$X; n<-S$n; t<-S$rb$tmb_data
  u<-b$u; z0<-x[b$z]; e<-b$env
  it<-which(names(x)[u]=="theta1"); d<-length(u)-1L; theta<-u[it]; Y<-sum(t$y1)
  stopifnot(Y>0,all(t$weight==1),N==1024L)
  gidx<-which(names(x)[u]=="g"); cidx<-which(names(x)[u]=="coef")
  H<-id$H; prec<-H[it,it]; half<-id$ld-.5*log(prec)
  if(n<=32){
    schur<-as.matrix(H[-it,-it])-tcrossprod(as.numeric(H[-it,it]))/prec
    stopifnot(abs(as.numeric(determinant(schur,logarithm=TRUE)$modulus)/2-half)<1e-7)
  }
  g<-rules[[1L]]
  check<-rules[[2L]]
  cat("CASE",n,b$kind,"dimension",d,"rule",length(g$z),"validation",length(check$z),"\n")
  block<-function(seed,validation){
    set.seed(seed)
    tail<-if(validation).25 else .1
    nu<-if(validation)5 else 7
    Z<-matrix(rnorm(N*(d+1)),d+1L,N)
    heavy<-runif(N)<tail
    Z[,heavy]<-sweep(Z[,heavy,drop=FALSE],2,sqrt(rchisq(sum(heavy),nu)/nu),"/")
    U<-as.matrix(Matrix::t(id$P)%*%Matrix::solve(Matrix::t(id$L),Z))
    # Drop the conditional depth direction analytically in the proposal.
    HH<-as.matrix(H%*%U)
    delta<-colSums(HH*U)-HH[it,]^2/prec
    stopifnot(all(delta>=0))
    if(n<=32)stopifnot(max(abs(delta-colSums(U[-it,]*(schur%*%U[-it,]))))<1e-6)
    a<-log(1-tail)+half-.5*d*log(2*pi)-delta/2
    c0<-log(tail)+half+lgamma((nu+d)/2)-lgamma(nu/2)-d/2*log(nu*pi)-(nu+d)/2*log1p(delta/nu)
    q<-pmax(a,c0)+log1p(exp(-abs(a-c0)))
    U<-x[u]+U
    U[it,]<-x[theta]
    base<-vapply(seq_len(N),function(i){
      a<-x; a[u]<-U[,i]
      A<-e$report(a)$log_intensity1
      # Log Gamma density of log depth at fixed theta. Rate*depth = sum(exp A).
      lmu<-max(A)+log(sum(exp(A-max(A))))
      # Translate to the conditional log-depth mode, avoiding subtraction
      # of two unbounded log likelihood terms. No draw or weight is clipped.
      old<-a
      a[theta]<-a[theta]+log(Y)-lmu
      ans<--as.numeric(e$f(a,order=0L))-(Y*log(Y)-Y-lgamma(Y))
      if(i<=2L || abs(lmu-log(Y))>9) {
        check_a<-a; check_a[theta]<-a[theta]+.3
        lp<-Y*(log(Y)+.3)-Y*exp(.3)-lgamma(Y)
        again<--as.numeric(e$f(check_a,order=0L))-lp
        ref<-lgamma(Y)+sum(t$y1*(A-lmu)-lgamma(t$y1+1))
        A2<-e$report(a)$log_intensity1
        soft<-sum(t$y1*A2-exp(A2)-lgamma(t$y1+1))-(Y*log(Y)-Y-lgamma(Y))
        # Original N2 deterministic convention. Preserve both absolute errors.
        # A 1e-7 absolute check is below a double spacing at |J| near 1e10.
        if(!is.finite(ans) || !is.finite(again))stop("unverified target at extreme draw")
        stopifnot(abs(ref-soft)<1e-7,abs(again-ans)/max(1,abs(ans))<1e-12)
        if(abs(lmu-log(Y))>9) {
          naive<- -as.numeric(e$f(old,order=0L))-(Y*lmu-exp(lmu)-lgamma(Y))
          cat("DEPTH",seed,i,"logTotal",lmu,"naive",naive,"stable",ans,
              "shiftGap",abs(again-ans),"softmaxGap",abs(soft-ref),"\n")
        }
      }
      ans
    },0)-q
    coef<-U[cidx,,drop=FALSE]
    G<-U[gidx,,drop=FALSE]
    R<-G-as.matrix(t$design%*%coef)
    correction<-numeric(N)
    fall<-0L
    for(j in 1:2){
      Q<-colSums(coef[t$coef_group==j,,drop=FALSE]^2)
      tab<-tabs[[j]]
      stopifnot(sum(t$coef_group==j)==tab$n)
      fall<-fall+sum(Q>tab$limit)
      correction<-correction+tab$f(Q)-r_norm(z0[j],tab$n,Q)
    }
    blocks<-split(seq_len(N),ceiling(seq_len(N)/128))
    int4<-unlist(lapply(blocks,function(i)r_sparse_z4(R[,i,drop=FALSE],b$kind,g)),use.names=FALSE)
    anchor<-r_sparse_z4(R,b$kind,list(z=z0[3],w=1))
    test<-c(1:4,order(int4-anchor,decreasing=TRUE)[1:4])
    alt<-r_sparse_z4(R[,test,drop=FALSE],b$kind,check)
    exact<-vapply(test,function(i)r_adapt(function(z)r_resid(z,R[,i],b$kind)),0)
    gap<-max(abs(c(alt-exact,int4[test]-exact)))
    lw<-base+correction+int4-anchor
    stopifnot(all(is.finite(lw)),all(is.finite(base)),gap<1e-7)
    F<-n2_relative_draws(t(G),t$log_self,seq_len(n)<=S$n_major,rowSums(S$y))
    stopifnot(max(abs(F[1,]-mm_relative(S,U[,1])))<1e-9)
    if(extended) {
      obs<-rowSums(S$y)>0
      return(list(fixed=base,integrated=lw,F=F[,obs,drop=FALSE],gap=gap,fall=fall))
    }
    for(nn in c(256L,N)){
      ii<-seq_len(nn)
      for(type in c("fixed","integrated")){
        mass<-r_gauss_weights(if(type=="fixed")base[ii] else lw[ii])
        w<-mass$w
        M<-c(crossprod(w,t(R[,ii,drop=FALSE])))
        vv<-c(crossprod(w,t((R[,ii,drop=FALSE]-M)^2)))
        mu<-c(crossprod(w,F[ii,,drop=FALSE]))
        obs<-rowSums(S$y)>0
        stopifnot(all(is.finite(vv)),min(vv)>0)
        cat("PROBE",n,b$kind,as.integer(validation),seed,nn,type,"logF",mass$logF-log(nn),
         "ESS",1/sum(w*w),"maxw",max(w),"maxFitness",max(abs(mu[obs])),
         "M",max(abs(M)/sqrt(vv)),"Z4gap",gap,"tableFallback",fall,"\n")
      }
    }
  }
  for(val in c(FALSE,TRUE))for(i in 1:4){
    seed<-km_seed(paste(b$key,"depth",val,i,sep="|"))
    if(!extended){
      elapsed<-system.time(block(seed,val))
      cat("PRICE",n,b$kind,as.integer(val),i,N,sum(elapsed[1:2]),elapsed[3],"\n")
    }else{
      # Keep the original 1024-point stream. Append independent blocks nested
      # exactly across doses, reporting failures as failures, with no truncation.
      seeds<-c(seed,vapply(2:16,function(j)km_seed(paste(b$key,"depth",val,i,"new",j,sep="|")),0))
      stopifnot(!anyDuplicated(seeds))
      cat("EXTSEEDS",n,b$kind,as.integer(val),i,seeds,"\n")
      elapsed<-system.time({
        chunks<-lapply(seeds,block,validation=val)
        fit<-do.call(rbind,lapply(chunks,"[[","F"))
        for(type in c("fixed","integrated")){
          weights<-unlist(lapply(chunks,"[[",type))
          for(nn in c(256,1024,4096,16384)){
            a<-r_gauss_weights(weights[1:nn]); w<-a$w
            summary<-apply(fit[1:nn,,drop=FALSE],2,function(v)r_vector(w,v)[-2])
            cat("NEST",n,b$kind,as.integer(val),i,type,nn,a$logF-log(nn),1/sum(w^2),max(w),
                max(vapply(chunks,"[[",0,"gap")),sum(vapply(chunks,"[[",0,"fall")),c(summary),"\n")
          }
        }
      })
      cat("COST",n,b$kind,as.integer(val),i,sum(elapsed[1:2]),elapsed[3],"\n")
    }
  }
}

