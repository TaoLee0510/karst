source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/tests/kn_n11_dense_init.R")
source("R/kn_n11_dense_stable.R")
source("R/kn_n11_dense_pilot.R")
source("R/kn_n11_dense_moves.R")
kn_run2_assert_guard()
options(digits=16)
M<-function(x)mpfr(x,192L)
a<-d10_fit(d11_cases()[[4]])
tr<-d11_train(a)
for(spec in list(c("B33",7,3),c("B4",8,1))){
 method<-spec[1];r<-as.integer(spec[3])
 complete<-d11_stream(a,tr,"pilotB",as.integer(spec[2]),1024,r,0L,method,0L)
 s<-complete[[8]];h<-d10_cond(a,s)
 issue<-which(is.nan(apply(h$W,2,d11_ess_original)))
 stopifnot(length(issue)>=1L)
 N<-length(s$W);nc<-a$nc
 e<-lapply(1:a$d,function(j)M(s$g$e[,j]))
 # Shared constants cancel during within-support normalization. Keep the
 # Gaussian scale and each Bernoulli mass inside its original density.
 logmass<-lapply(1:nc,function(k){
   b<-a$bits[k,];sd<-sqrt(M(".00015")^2+M(".35")^2*b)
   lp<-rep(sum(log(M(ifelse(b,".05",".95")))-log(sd)),N)
   for(j in 1:a$d)lp<-lp-e[[j]]^2/(2*sd[j]^2)
   eligible<-vapply(s$groups,function(group)k%in%group,TRUE)[s$sub]
   lp[!eligible]<-M(-Inf)
   lp
 })
 peak<-Reduce(pmax,logmass);den<-Reduce("+",lapply(logmass,function(l)exp(l-peak)))
 represented<-M(s$W)
 for(j in issue){
    unrestricted<-represented*exp(logmass[[j]]-peak)/den
    total<-sum(unrestricted);fullEss<-as.numeric(total^2/sum(unrestricted^2))
    representedEss<-d11_ess(h$W[,j])
    cat("RAW_ESS",method,r,"code",j-1L,"pre-round mass",format(total,digits=13),
      "pre-round ESS",fullEss,"represented ESS",representedEss,"difference",abs(fullEss-representedEss),
      "positive source/represented",sum(unrestricted>0),sum(h$W[,j]>0),"\n")
    stopifnot(is.finite(fullEss),fullEss>=1,abs(fullEss-representedEss)<1e-7)
 }
}
kn_run2_assert_guard()
