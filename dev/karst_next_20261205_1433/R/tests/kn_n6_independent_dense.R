source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
options(digits=16)
stopifnot(!length(commandArgs(TRUE)))
bits <- 160L
M <- function(x) mpfr(x,bits)
piM <- Const("pi",bits)
phi <- function(x)exp(-x*x/2)/sqrt(2*piM)
Phi <- function(x)erfc(-x/sqrt(M(2)))/2
# Integrate the powered likelihood as a wider observation Gaussian times
# its temperature-dependent constant; condition the second count on the first.
pair <- function(y,sd,rho,t){
 v <- M(".05")^2
 p <- M(c(".95",".05"))
 a <- c(1,2,1,2); b<-c(1,1,2,2)
 k <- pp <- m1 <- s1 <- m2 <- s2 <- vector("list",4)
 for(i in 1:4){
   d1 <- sd^2+(a[i]-1)*M(".35")^2; d2 <- sd^2+(b[i]-1)*M(".35")^2
   vx <- d1+v/t; vy <- d2+v/t; bxy <- rho*v/t
   cy <- vy-bxy^2/vx
   # Integral of L^t relative to the normalized likelihood at covariance S/t.
   constant <- (1-t)*(log(2*piM*v)+log(1-rho*rho)/2)-log(t)
   mu2 <- y[2]-bxy*y[1]/vx
   lp <- constant+log(phi(y[1]/sqrt(vx))/sqrt(vx))+log(phi(mu2/sqrt(cy))/sqrt(cy))
   k[[i]] <- p[a[i]]*p[b[i]]*exp(lp)
   m1[[i]] <- d1*(y[1]/vx-bxy*mu2/(vx*cy))
   m2[[i]] <- d2*mu2/cy
   s1[[i]] <- d1*(1-d1*(1/vx+bxy^2/(vx^2*cy)))
   s2[[i]] <- d2*(1-d2/cy)
 }
 list(w=k,mu=list(m1,m2),s2=list(s1,s2))
}
mixobs <- function(w,mu,var){
 w<-w/sum(w)
 e<-sum(w*exp(mu+var/2)); vv<-sum(w*exp(2*mu+2*var))-e^2
 F <- function(x)as.numeric(sum(w*Phi((x-mu)/sqrt(var))))
 q <- function(p)expm1(uniroot(function(x)F(x)-p,range(as.numeric(c(mu-12*sqrt(var),mu+12*sqrt(var)))),tol=1e-13)$root)
 c(as.numeric(e-1),as.numeric(vv),1-F(M(0)),q(.025),q(.975))
}
shape <- function(d,types){
 ids <- 0:(2^d-1)
 tab <- sapply(seq_len(d/2),function(i)bitwAnd(bitwShiftR(ids,2L*i-2L),3L))
 tab <- matrix(tab,nrow=length(ids))
 key <- do.call(cbind,lapply(unique(types),function(g)
    sapply(0:3,function(h)rowSums(tab[,types==g,drop=FALSE]==h))))
 code <- apply(key,1,paste,collapse=","); first<-!duplicated(code)
 idx <- match(code,code[first])
 K <- rowSums(tab%%2+(tab%/%2))
 list(d=d,key=key[first,,drop=FALSE],idx=idx,mult=tabulate(idx),K=pmin(K[first],3L),tab=tab)
}
fixed <- function(id,d,ys,rho,types){
 spec <- shape(d,types)
 for(tt in c(.10,.25,.50,.75,.90,.95,.99,1)){
  t <- M(as.character(tt))
  groups <- lapply(ys,function(y)pair(M(y),M(".01"),M(rho),t))
  w1 <- do.call(c,lapply(groups,function(g)do.call(c,g$w)))
  # Only compute identical allocation weights once. Keep all binary indices.
  weight <- M(rep(1,nrow(spec$key)))
  for(j in seq_along(w1))weight <- weight*w1[j]^spec$key[,j]
  z <- sum(weight*spec$mult); w <- weight/z
  K <- do.call(c,lapply(0:3,function(h)sum((w*spec$mult)[spec$K==h])))
  strong <- as.numeric(w[spec$idx])>=.01
  broad <- do.call(c,lapply(types,function(h){
   v <- do.call(c,groups[[h]]$w); c(v[2]+v[4],v[3]+v[4])/sum(v)
  }))
  rest <- sum((w*spec$mult)[w<M(".01")])
  # Label order follows bit1 fastest, independent of compressed-weight order.
  mass<-c(broad,K,w[spec$idx[strong]],rest)
  cat("N6REF",id,tt,"logZ",as.numeric(t*log(M("2.7"))+log(z)),"p",as.numeric(mass),"\n")
  sel<-unique(c(0,1,2,3,as.integer((2^d-1)/3),2^d-1))
  cat("N6SELECT",id,tt,as.numeric(w[spec$idx[sel+1]]),"minMax",as.numeric(range(w)),
      "relevant",sum(strong),"weak",as.numeric(rest),"\n")
  # Direct exact probability for selected complete patterns.
  for(k in sel){
    q <- M(1)
    for(j in seq_along(types)){v <- do.call(c,groups[[types[j]]]$w)
         q<-q*v[1+spec$tab[k+1,j]]/sum(v)}
    stopifnot(as.numeric(abs(q-w[spec$idx[k+1]]))<1e-39)
  }
  if(tt==1){
   obs <- do.call(rbind,lapply(types,function(h){
     g <- groups[[h]]; b <- do.call(c,g$w)
     do.call(rbind,lapply(1:2,function(k)mixobs(b,do.call(c,g$mu[[k]]),do.call(c,g$s2[[k]]))))
   }))
   cat("N6OBS",id,as.numeric(obs),"\n")
  }
 }
}
if(sys.nframe()==0L){
fixed("T23_1",2,list(c(".09","-.14")),"0",1)
for(i in 1:4)fixed(paste0("T24_",i),4L*i,list(c(".12","-.14"),c(".16","-.18")),".35",rep(1:2,i))
fixed("T26_1",16,list(c(".16","-.16")),"0",rep(1,8))
}
# T25 requires integration over the full truncated log-scale domain. Split
# exactly at the four stratum boundaries, subdividing each width to <=.65.
bounds<-log(M(c(".0001",".0002",".001",".01",".5")))
truncnorm<-function(x,mu,s)phi((x-mu)/s)/(s*(Phi((bounds[5]-mu)/s)-Phi((bounds[1]-mu)/s)))
scale_reference <- function(x)truncnorm(x,log(M(".01")),M("1.5"))
scale_run <- function(n,emit){
 node <- M(cos(pi*((1:n)-.25)/(n+.5)))
 for(i in 1:5){a<-M(rep(1,n)); b<-node
  for(j in 2:n){v<-((2*j-1)*node*b-(j-1)*a)/j;a<-b;b<-v}
  der<-n*(a-node*b)/(1-node^2);node<-node-b/der
 }
 wt<-2/((1-node^2)*der^2)
 X<-W<-list(); bin<-integer()
 for(i in 1:4){
  m<-ceiling(as.numeric(bounds[i+1]-bounds[i])/.65)
  hh<-(bounds[i+1]-bounds[i])/(2*m)
  X[[i]]<-do.call(c,lapply(seq_len(m),function(j)bounds[i]+hh*(2*j-1+node)))
  W[[i]]<-do.call(c,rep(list(hh*wt),m))
  bin<-c(bin,rep(i,m*n))
 }
 X<-do.call(c,X); W<-do.call(c,W)
 q<-scale_reference(X)
 target<-(truncnorm(X,log(M(".00015")),M(".42"))+truncnorm(X,log(M(".02")),M(".62")))/2
 stopifnot(as.numeric(abs(sum(q*W)-1))<1e-12,as.numeric(abs(sum(target*W)-1))<1e-12)
 result<-list()
 for(tt in c(.10,.25,.5,.75,.9,.95,.99,1)){
  t<-M(as.character(tt))
  g<-pair(M(c(".12","-.14")),exp(X),M("-.25"),t)
  ww<-lapply(g$w,function(a)a*(target/q)^t*q*W)
  allocation<-do.call(c,lapply(ww,sum))
  Z<-sum(allocation); w<-allocation/Z
  byscale<-Reduce("+",ww)
  sm<-do.call(c,lapply(1:4,function(i)sum(byscale[bin==i])/Z))
  mass<-c(w[2]+w[4],w[3]+w[4],w[1],w[2]+w[3],w[4],M(0),sm,w[w>=M(".01")],sum(w[w<M(".01")]))
  logZ<-t*log(M("2.7"))+log(Z)
  result[[length(result)+1L]]<-as.numeric(c(logZ,mass))
  if(emit)cat("N6REF T25_1",tt,"logZ",as.numeric(logZ),"p",as.numeric(mass),"\n")
  if(emit)cat("N6SELECT T25_1",tt,as.numeric(w),"weak",as.numeric(sum(w[w<M(".01")])),"\n")
  if(tt==1 && emit){
    obs<-do.call(rbind,lapply(1:2,function(j)mixobs(do.call(c,ww),do.call(c,g$mu[[j]]),do.call(c,g$s2[[j]]))))
    cat("N6OBS T25_1",as.numeric(obs),"\n")
  }
 }
 unlist(result)
}
if(sys.nframe()==0L){
coarse<-scale_run(16L,FALSE);fine<-scale_run(24L,TRUE)
cat("N6SCALE_REFINEMENT",max(abs(coarse-fine)),"\n")
stopifnot(max(abs(coarse-fine))<1e-10)
}
kn_run2_assert_guard()
