# Fixed-scale N9 family. A local binding changes only the fixed log SD in the
# reused Gaussian templates. No global model constant is mutated.
d10_bind <- function(f,a) {
  environment(f) <- list2env(list(d4_m=log(a$sigma)),parent=environment(f))
  f
}
d10_cases <- function(held=FALSE) {
  make <- function(id,y,rho,sigma=.01) {
    a <- d9_cases()[[if(length(y)==4)2 else 1]]
    a$id <- paste0("T",id,if(held)"_held" else "")
    a$y <- y; a$rho <- rho; a$sigma <- sigma; a$held <- held
    a$band <- findInterval(log(a$sigma),d4_breaks,rightmost.closed=TRUE)
    a$tab$b <- a$band
    a
  }
  if(held)list(make(39,c(.091,-.158,.162,-.157),0),make(40,c(.113,-.127,.112,-.136),.12),
    make(41,c(.164,-.158),.04),make(42,c(.092,-.049,.161,-.157),0,.00017)) else
    list(make(39,c(.09,-.16,.16,-.16),0),make(40,c(.11,-.131,.115,-.133),.10),
      make(41,c(.16,-.165),.05),make(42,c(.089,-.047,.159,-.159),0,.00015))
}
d10_kernel <- function(a,t=1)d10_bind(d9_kernel,a)(a,t)
d10_draw <- function(a,h,ids,n,code=NULL)d10_bind(d9_draw,a)(a,h,ids,n,code)
d10_refs <- function(a)lapply(d9_times,function(t) {
  h <- d10_kernel(a,t)
  z <- d4_norm(h$L+t*log(2.7))
  r <- list(L=z$log,A=z$w,P=d7_tab(a$K+1,z$w,a$H),x=log(a$sigma),b=a$band,W=matrix(z$w,1))
  other <- d10_bind(d6_ref,a)(a,t)
  if(t==1)r$obs <- d9_law(h,z$w)
  err <- max(abs(c(other$L-r$L,other$alloc-r$A,other$obs-r$obs)))
  if(!t)err <- max(err,abs(z$w-a$prior),abs(z$log),abs(r$P-a$tab$p))
  stopifnot(err<1e-7,all(z$w>0),abs(sum(r$P)-1)<1e-10)
  cat("REF",a$id,t,err,r$L,"K",r$P,"A",r$A,"obs",r$obs,"\n")
  r
})
d10_stats <- function(v,id) {
  stopifnot(length(v)==length(id),min(v)>=0,all(is.finite(v)),sum(v)>0)
  w <- c(rowsum(v,id,reorder=FALSE))/sum(v)
  c(ess=1/sum(w*w),top=max(w))
}
