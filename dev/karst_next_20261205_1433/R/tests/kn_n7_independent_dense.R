source("R/kn_boot_guard.R")
source("R/tests/kn_n6_independent_dense.R")
kn_run2_assert_guard()
options(digits=16)
fixed("T27_1",8,list(c(".16","-.19"),c(".18","-.17")),".5",c(1,2,1,2))
for(i in 1:4)fixed(paste0("T29_",i),i*4,list(c(".16","-.16")),".08",rep(1L,2*i))
times <- c(.1,.25,.5,.75,.9,.95,.99,1)
printrow <- function(id,t,L,w,bit,region=numeric(),obs=NULL){
 w<-w/sum(w)
 K<-pmin(3,rowSums(bit))
 broad<-do.call(c,lapply(seq_len(ncol(bit)),function(j)sum(w[bit[,j]])))
 count<-do.call(c,lapply(0:3,function(k)sum(w[K==k])))
 fields<-c(broad,count,region,w[w>=M(".01")],sum(w[w<M(".01")]))
 cat("N6REF",id,t,"logZ",as.numeric(L),"p",as.numeric(fields),"\n")
 cat("N7FULL",id,t,as.numeric(w),"\n")
 if(!is.null(obs))cat("N6OBS",id,as.numeric(obs),"\n")
}
makebits<-function(d)sapply(1:d,function(j)bitwAnd(0:(2^d-1),bitwShiftL(1L,j-1L))>0)
B<-makebits(4L)
for(tt in times){
 t<-M(as.character(tt))
 pp<-list(pair(M(c(".045","-.055")),M(".01"),M(0),t),
          pair(M(c(".05","-.06")),M(".01"),M(0),t))
 ij<-cbind(1+B[,1]+2*B[,2],1+B[,3]+2*B[,4])
 mass<-do.call(c,pp[[1]]$w)[ij[,1]]*do.call(c,pp[[2]]$w)[ij[,2]]
 mass[16]<-mass[16]*exp(19*t)
 obs<-if(tt==1)do.call(rbind,lapply(1:4,function(i){
   j<-(i+1)%/%2; k<-1+(i-1)%%2
   mixobs(mass,do.call(c,pp[[j]]$mu[[k]])[ij[,j]],do.call(c,pp[[j]]$s2[[k]])[ij[,j]])
 })) else NULL
 printrow("T28_1",tt,t*log(M("2.7"))+log(sum(mass)),mass,B,obs=obs)
}
# Isolate each scale band and use composite quadrature. The small eigenproblem
# constructs a Gauss rule independent of the generator's quadrature.
loggrid<-function(n){
 J<-matrix(0,n,n);i<-1:(n-1)
 J[cbind(i,i+1)]<-i/sqrt(4*i*i-1)
 rule<-eigen(J+t(J),symmetric=TRUE)
 xx<-ww<-list();band<-integer()
 for(k in 1:4){
   nsub<-ceiling(as.numeric(diff(bounds)[k])/.5)
   rad<-diff(bounds)[k]/(2*nsub)
   xx[[k]]<-do.call(c,lapply(1:nsub,function(j)bounds[k]+rad*(2*j-1+M(rule$values))))
   ww[[k]]<-do.call(c,rep(list(2*rad*M(rule$vectors[1,]^2)),nsub))
   band<-c(band,rep(k,n*nsub))
 }
 list(x=do.call(c,xx),w=do.call(c,ww),band=band)
}
T30<-function(n,emit){
 G<-loggrid(n);x<-G$x
 prior<-truncnorm(x,log(M(".01")),M("1.5"))
 post<-M(".4")*truncnorm(x,log(M(".00015")),M(".42"))+M(".6")*truncnorm(x,log(M(".02")),M(".62"))
 stopifnot(abs(sum(G$w*prior)-1)<1e-12,abs(sum(G$w*post)-1)<1e-12)
 result<-list()
 for(tt in times){
  t<-M(as.character(tt));g<-pair(M(c(".10","-.15")),exp(x),M("-.4"),t)
  joint<-lapply(g$w,function(b) b*exp(t*(log(post)-log(prior)))*prior*G$w)
  alloc<-do.call(c,lapply(joint,sum));Z<-sum(alloc)
  point<-Reduce("+",joint)
  region<-do.call(c,lapply(1:4,function(i)sum(point[G$band==i])))/Z
  L<-t*log(M("2.7"))+log(Z)
  obs<-if(tt==1 && emit)do.call(rbind,lapply(1:2,function(j)
       mixobs(do.call(c,joint),do.call(c,g$mu[[j]]),do.call(c,g$s2[[j]])))) else NULL
  if(emit)printrow("T30_1",tt,L,alloc,makebits(2),region,obs)
  result[[length(result)+1]]<-as.numeric(c(L,alloc/Z,region))
 }
 unlist(result)
}
coarse<-T30(12L,FALSE);fine<-T30(20L,TRUE)
err<-max(abs(coarse-fine))
cat("T30_REFINE",err,"\n")
stopifnot(err<1e-10)
kn_run2_assert_guard()
