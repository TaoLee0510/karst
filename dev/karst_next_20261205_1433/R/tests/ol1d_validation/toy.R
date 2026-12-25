# Called after guarded initialization; identical time-point counts and beta enter
# the direct calls and the inherited E2 or D2 forwarding functions.
toy_fixture <- function() {
  Y <- matrix(c(55,45,0,45,55,1),3L,2L,dimnames=list(c("2.2.2","3.2.2","2.1.2"),c("0","11")))
  beta <- .00049
  dom <- kn_d2_domain(Y,11,beta)
  stopifnot(length(dom$labels)==12L,dom$reference==1L,
            all(dom$total[1:2]==100),dom$labels[1]=="2.2.2")
  b7 <- kn_d2_frame_B7b(dom,c("2.2.2"=5500,"3.2.2"=4500),100)$frame
  expected_b7 <- data.frame(karyotype=dom$labels,mean=log(c(55,45,rep(.005,10))),
                            sd=c(.1,.1,rep(1,10)))
  stopifnot(isTRUE(all.equal(b7,expected_b7,tolerance=1e-15)))
  list(Y=Y,beta=beta,dom=dom,b7=b7)
}
new_key <- function(cross) paste0("OL1d|validation|tie|",if(cross)"B7b" else "plain")
arguments <- function(cross,k=NULL,frame="empty",n=16L) {
  args <- if(cross)list(initial_prior_override=b7) else list()
  if(!is.null(k)) {
    labels <- switch(frame,empty=character(),singleton=dom$labels[1],full=TRUE)
    args$ol1d <- list(setting=k,labels=labels)
    if(startsWith(k,"C")) args$ol1d$order <- n
  }
  args
}
direct <- function(cross,args,key=new_key(cross)) {
  set.seed(kn_run2_seed(key))
  do.call(karst::fit_sparse_joint,c(list(Y,dt=11,beta=beta),args))
}
fingerprint <- function(x) digest(x,algo="sha256",serializeVersion=2)
numeric_fit <- function(f) {f$diagnostics$seconds <- NULL; f}
wrapped <- function(cross,args,key=new_key(cross)) {
  input <- list(train=list(counts=Y),beta=beta,seed_key=key,seed=kn_run2_seed(key))
  if(!length(args)) kn_e2_run_karst(input,NULL) else kn_d2_e2_karst(input,NULL,args)
}
outputs <- function(f,key) {
  a <- as_alfak(f,minobs=10L,nboot=500L,n0=5e4,nb=2e6,correct_efflux=TRUE,
                first_time=0,xval=FALSE,seed=kn_e2_subseed(key,"as_alfak"))
  p <- predict(f,c(dom$labels,"3.3.3"))
  pmap <- predict(f,as.character(a$landscape$k))
  list(fit=fingerprint(numeric_fit(f)),prediction=fingerprint(p),map=fingerprint(a$landscape),
       draws=fingerprint(a$bootstrap_res),
       wrapper_map=data.frame(k=as.character(a$landscape$k),mean=as.numeric(a$landscape$mean),
           in_domain=as.logical(pmap$in_domain)[match(a$landscape$k,pmap$karyotype)]))
}
