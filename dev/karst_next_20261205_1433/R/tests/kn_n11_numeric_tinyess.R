source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/tests/kn_n11_dense_init.R")
source("R/kn_n11_dense_stable.R")
source("R/kn_n11_dense_pilot.R")
source("R/kn_n11_dense_moves.R")
kn_run2_assert_guard()
options(digits=16)
calc<-function(w){u<-mpfr(w,192L);if(!length(w)||max(w)==0)0 else as.numeric(sum(u)^2/sum(u*u))}
e<-0
for(x in list(numeric(),numeric(100),c(4.9406564584124654e-324,0,0),
  c(4.9406564584124654e-324,9.8813129168249309e-324,0),c(8.83e-174,4e-176,2.2e-178),
  c(1.74e-318,3.4e-319,9.8e-322),1e-120*c(1,0,.67,0,.8),1.01e-120*c(.87,1,0,.53),
  .9999e-120*c(1,.21,0),c(1,0,.2,3e-303))){
  e<-max(e,abs(d4_ess(x)-calc(x)),abs(d11_ess(x)-calc(x)))
}
a<-d10_fit(d11_cases()[[4]]);stopifnot(a$id=="T46")
tr<-d11_train(a)
pix<-list(c("B33",7,3),c("B4",8,1))
old<-readLines("log/N11_20261216/denseB1/run.log")
found<-0;R<-0
for(s in pix){
 key<-s[1];idx<-as.integer(s[2]);stream<-as.integer(s[3])
 Y<-d11_stream(a,tr,"pilotB",idx,1024,stream,0L,key,0L)
 g<-d10_cond(a,Y[[8]])
 raw<-apply(g$W,2,d11_ess_original);actual<-apply(g$W,2,d4_ess)
 expected<-apply(g$W,2,calc)
 selected<-which(is.nan(raw))
 p<-grep(paste("^SCREEN T46",key,stream,"K"),old,value=TRUE);stopifnot(length(p)==1)
 tok<-strsplit(trimws(p)," +")[[1]];prior<-as.numeric(tok[match("A",tok)+1:16])
 R<-max(R,abs(prior-g$A))
 for(j in selected){
    cat("REPLAY_TINY",key,stream,"code",j-1L,"mass",g$A[j],"peak",max(g$W[,j]),
        "positive atoms",sum(g$W[,j]>0),"ESS",actual[j],"mpfr",expected[j],"\n")
 }
 stopifnot(length(selected)>=1);found<-found+length(selected);e<-max(e,abs(actual-expected))
}
cat("TINY_ESS",found,"prior NaN columns; MPFR max",e,"archived probability error",R,"\n")
stopifnot(e<1e-9,R<1e-12)
kn_run2_assert_guard()
