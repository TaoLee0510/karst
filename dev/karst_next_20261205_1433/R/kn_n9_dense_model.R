d9_cases <- function(held=FALSE) {
  make <- function(id,y,rho) {
    d <- length(y)
    a <- d8_cases()[[if(d==2)3 else 1]]
    a$id <- paste0("T",id,if(held)"_held" else "")
    a$y <- y; a$rho <- rho; a$held <- held
    a$nc <- 2^d
    a$prior <- .05^rowSums(a$bits)*.95^(d-rowSums(a$bits))
    stopifnot(abs(sum(a$prior)-1)<1e-12)
    a
  }
  if(held)list(make(35,c(.159,-.163),0),make(36,c(.106,-.151,.157,-.176),.16),
    make(37,c(.092,-.048),0),make(38,c(.305,-.345),.76)) else
    list(make(35,c(.161,-.161),0),make(36,c(.11,-.14,.16,-.18),.22),
         make(37,c(.089,-.044),0),make(38,c(.32,-.36),.80))
}
d9_times <- c(0,.0001,.001,.01,d6_times)
d9_refs <- function(a)lapply(d9_times,function(t) {
  r <- d8_ref(a,t)
  v <- d6_ref(a,t)
  err <- max(abs(c(r$L-v$L,r$obs-v$obs,r$A-v$alloc)))
  if(!t)err <- max(err,abs(r$A-a$prior),abs(r$L))
  stopifnot(err<1e-7)
  cat("REF",a$id,t,err,r$L,"K",r$P,"A",r$A,"obs",r$obs,"\n")
  r
})
