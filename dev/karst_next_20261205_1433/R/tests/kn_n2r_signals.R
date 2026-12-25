# P0 only. The ten decisions retain their N2 rules. Illustrative probes
# never receive a reference, posterior component mass, or risk label.
source("R/kn_boot_guard.R")
source("log/N1_20261215/independent/init.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_sampling.R")
source("R/kn_n2_restart.R")
kn_run2_assert_guard()
options(digits=12)
fn<-function(x){
  r<-x-c(0,10); v<-c(1,.36)
  ll<-log(c(.97,.03))+dnorm(r,0,sqrt(v),log=TRUE)
  ww<-exp(ll-n2_lse(ll))
  d<-r/v
  list(J=-log(2.7)-n2_lse(ll),g=sum(ww*d),H=matrix(sum(ww/v)-sum(ww*d^2)+sum(ww*d)^2))
}
target<-function(x)log(2.7)+n2_rows(cbind(log(.97)+dnorm(x[,1],log=TRUE),
                                  log(.03)+dnorm(x[,1],10,.6,log=TRUE)))
# Six clean displaced-scale probe records and clean history record from the N2 policy harness.
# Their unit costs are symbolic. Only the mode experiment below is timed.
history<-list(cpu=0,expected=1L,other=data.frame(delta=10,movement=0,flip=FALSE))
scales<-list(cpu=0,base_limit=FALSE,displaced=data.frame(key=c(-3L,-2L,-1L,1L,2L,3L),
    delta=.1,qualified=TRUE,eigen=.1,boundary=FALSE,budget=FALSE,movement=0))
key<-paste("hidden",digest::digest(numeric(),algo="sha256"))
for(id in c("A","B","wide","omit")){
  # Charge only the first eight optimizations, matching the original start RNG.
  n2_seed("N2R",key,id,"bank")
  starts<-switch(id,wide=runif(8,-16,16),omit=runif(8,-2,2),c(-3,3,0,.5,rnorm(4)))
  before<-sum(proc.time()[1:2])
  runs<-lapply(starts,function(x)n2_start(fn,x))
  bank<-n2_bank(fn,runs)
  time<-sum(proc.time()[1:2])-before
  cen<-bank$modes[[1]]$x
  radius<-qnorm(.975)/sqrt(bank$modes[[1]]$H[1,1])
  m<-list(cpu=time,complete=bank$available && bank$fail==0,distinct=length(bank$p)>1L,
    sign=FALSE,rank=FALSE,states=data.frame(mean=cen,lo=cen-radius,hi=cen+radius))
  calls<-vapply(1:10,function(i)n2_request(i,list(trigger=FALSE,cpu=0),history,scales,m)$trigger,TRUE)
  stopifnot(identical(which(calls),if(id=="wide")8:10 else integer()))
  prop<-nr_proposal(bank,nr_profile(fn,bank,id),"A",FALSE)
  before<-sum(proc.time()[1:2])
  est<-t(vapply(1:4,function(r) {
    d<-nr_sample(list(logtarget=target,d=1L),prop,bank,"RQ",256,paste("signal",id,r))
    ans<-n2_draws(list(d),256)
    c(ans$logF,ans$ess,ans$maxw,ans$obs[1,4:5])
  },numeric(5)))
  time2<-sum(proc.time()[1:2])-before
  cat("SIGNAL",id,"distinct",m$distinct,"dispatch",paste(which(calls),collapse=","),
      "E1flag",any(est[,2]<100|est[,3]>.01),"E2flag",max(apply(est[,4:5],2,function(x)diff(range(x))))>.01,
      "paid search and draw CPU",time,time2,"\n")
  print(est)
}
kn_run2_assert_guard()
