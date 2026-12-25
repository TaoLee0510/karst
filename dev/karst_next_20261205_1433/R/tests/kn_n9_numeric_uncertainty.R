source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n9_evidence.R")
kn_run2_assert_guard()
options(digits=16)
M<-function(x)mpfr(x,160L)
t<-c(0,.0001,.01,.5,.99,1)
A<-lapply(seq_along(t),function(j)matrix(cos(1:24*.3+j)+sin(1:24*1.2-j)+j*2.2,8,3))
B<-lapply(seq_along(t),function(j)matrix(cos(1:30*.52-j)*2+sin(1:30*.81+j)+j*1.8,15,2))
z<-z9_est(t,A,B,log(.25),iid=TRUE)
maxerr<-0
for(j in seq_along(diff(t))){
 x<-c(A[[j]])*diff(t)[j];y<-c(B[[j+1]])*diff(t)[j]
 a<-rep(1/length(x),length(x));b<-rep(1/length(y),length(y))
 compute<-function(a,b){
  p<-function(c)plogis(x-c);q<-function(c)plogis(c-y)
  R<-uniroot(function(c)sum(a*p(c))-sum(b*q(c)),range(c(x,y)),tol=1e-14)$root
  c(logR=R,overlap=sum(a*p(R))+sum(b*q(R)),forward=log(sum(a*exp(x))),reverse=-log(sum(b*exp(-y))))
 }
 # Perturb each sample's empirical mass against its own entire batch.
 h<-.00001
 influence<-function(w,i,d){w<-w*(1-d);w[i]<-w[i]+d;w}
 G<-sapply(seq_along(a),function(i)(compute(influence(a,i,h),b)-compute(influence(a,i,-h),b))/(2*h))
 H<-sapply(seq_along(b),function(i)(compute(a,influence(b,i,h))-compute(a,influence(b,i,-h)))/(2*h))
 err<-sqrt(rowSums(G*G)/(length(a)*(length(a)-1))+rowSums(H*H)/(length(b)*(length(b)-1)))
 expected<-as.numeric(z$edges[j,c("bridge_mcse","overlap_mcse","mcse","reverse_mcse")])
 maxerr<-max(maxerr,abs(err-expected))
}
sigma<-vapply(A,function(x)sd(c(x))/sqrt(length(x)),0)
dt<-diff(t);wf<-(c(0,dt)+c(dt,0))/2
idx<-unique(c(seq(1,length(t),2),length(t)));cc<-diff(t[idx]);wc<-numeric(length(t))
wc[idx]<-(c(0,cc)+c(cc,0))/2
maxerr<-max(maxerr,abs(sqrt(sum((wf*sigma)^2))-z$TI_mcse),abs(sqrt(sum(((wf-wc)*sigma)^2))-z$gap_mcse))
# Independently partition the original chain sequence into consecutive complete
# batches. Three variance estimates protect against chain-specific offsets.
x<-matrix(rep(c(-3,2,1,4),each=19)+sin(1:76/8),19,4)
d<-z9_diag(x)
s<-floor(sqrt(nrow(x)));k<-floor(nrow(x)/s);n<-length(x)
batch<-unlist(lapply(seq_len(ncol(x)),function(i)vapply(1:k,function(j)mean(x[(j-1)*s+seq_len(s),i]),0)))
upper<-max(var(c(x))/n,var(colMeans(x))/ncol(x),s*var(batch)/n)
ef<-min(n,var(c(x))/upper)
maxerr<-max(maxerr,abs(unname(d["ess"])-ef),abs(d["mcse"]-sqrt(upper)))
cat("UNCERTAINTY direct influence, TI common-node covariance and chain variance",maxerr,"sticky ESS",ef,"of",n,"\n")
stopifnot(maxerr<1e-7)
kn_run2_assert_guard()
