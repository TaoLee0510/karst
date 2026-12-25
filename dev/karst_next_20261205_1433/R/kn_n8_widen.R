# Supplementary deterministic branch diagnostic. Never used to update particles.
r8_widen<-function(B,X,z,loc,code,orders=c(12L,20L,32L,48L,64L)){
 rr<-B$V$g[loc];tr<-c(B$D[loc,,drop=FALSE]%*%X[B$V$coef])
 b<-as.integer(c(code%%2,code%/%2));s<-sqrt(exp(2*z[3])+.35^2*b)
 lp<-sum(log(ifelse(b==1,.05,.95)))
 rad<-ifelse(b==1,36,60)
 f<-function(Y){
    v<-matrix(X,length(X),ncol(Y));v[rr,]<-tr+s*Y
    h<-.Call("n4_level",v,matrix(z,3,ncol(Y)),B$cfgH)
    stopifnot(all(is.finite(h)))
    h+colSums(dnorm(Y,log=TRUE))
 }
 neg<-function(x)-f(matrix(x,2))
 starts<-cbind(c(0,0),c(1,1),c(-2,2),pmin(.8*rad,pmax(-.8*rad,(X[rr]-tr)/s)),c(4,5))
 opt<-lapply(seq_len(ncol(starts)),function(j)optim(starts[,j],neg,method="L-BFGS-B",lower= -rad,upper=rad,
                   control=list(ndeps=c(1e-5,1e-5),factr=1e3,maxit=400)))
 best<-min(vapply(opt,"[[",0,"value"))
 tab<-do.call(cbind,lapply(opt,function(a)a$par))
 hit<-which.min(vapply(opt,"[[",0,"value"))
 q<-tab[,hit];H<-optimHess(q,neg,control=list(ndeps=c(.0001,.0001)))
 sig<-1/sqrt(pmax(diag(H),1))
 locs<-lapply(1:2,function(i){
    # Disjoint panels from every discovered center and prior support.
    x<-c(-rad[i],-32,-16,-8,-4,-2,0,2,4,8,16,32,rad[i])
    for(u in unique(round(tab[i,],3)))x<-c(x,u+sig[i]*c(-16,-8,-4,-2,-1,0,1,2,4,8,16))
    # Correlated ridges can be much longer than the diagonal curvature suggests.
    # Fill disjoint subpanels around the full marginal range of any fitted maximum.
    width<-max(1.8,min(5,11*sqrt(solve(H)[i,i])))
    extra<-seq(-width,width,length.out=1+ceiling(2*width/max(.04,3*sig[i])))
    x<-c(x,extra+q[i])
    x<-sort(unique(x[x>= -rad[i]&x<=rad[i]]))
    stopifnot(x[1]== -rad[i],tail(x,1)==rad[i])
    x
 })
 nodes<-function(br,n){
    k<-seq_len(n-1);J<-matrix(0,n,n);J[cbind(k,k+1)]<-k/sqrt(4*k*k-1)
    e<-eigen(J+t(J),symmetric=TRUE);h<-diff(br)/2
    x<-c(outer(e$values,h)+rep(br[-1]-h,each=n))
    list(x=x,w=log(c(outer(2*e$vectors[1,]^2,h))))
 }
 result<-NULL
 for(n in orders){
   a<-nodes(locs[[1]],n);d<-nodes(locs[[2]],n)
   nx<-length(a$x);ny<-length(d$x)
   out<-numeric(ceiling(nx*ny/4096))
   for(h in seq_along(out)){
     ii<-(4096*(h-1)+1):min(4096*h,nx*ny)
     x<-1+(ii-1)%%nx;y<-1+(ii-1)%/%nx
     out[h]<-n4_lse(f(rbind(a$x[x],d$x[y]))+a$w[x]+d$w[y])
   }
   val<-n4_lse(out)+lp
   result<-c(result,val)
   cat("WIDEN8",code,n,q,sig,nx*ny,val,if(length(result)>1)abs(diff(tail(result,2))) else NA,"\n")
   if(length(result)>=3&&abs(diff(tail(result,2)))<1e-8)break
 }
 list(value=val,gap=abs(diff(tail(result,2))),center=q)
}
