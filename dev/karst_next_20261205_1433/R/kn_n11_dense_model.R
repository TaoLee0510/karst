d11_cases <- function(held=FALSE) {
  make <- function(id,y,rho,sigma=.01) {
    a <- d10_cases()[[1]]
    a$id <- paste0("T",id,if(held)"_held" else "")
    a$y <- y; a$rho <- rho; a$sigma <- sigma; a$held <- held
    a$band <- findInterval(log(a$sigma),d4_breaks,rightmost.closed=TRUE)
    a$tab$b <- a$band
    a
  }
  if(held)list(make(43,c(.139,-.124,.111,-.108),.90),make(44,c(.083,-.177,.156,-.169),0),
    make(45,c(.114,-.132,.112,-.129),.09),make(46,c(.089,-.049,.161,-.158),.40,.00017)) else
    list(make(43,c(.142,-.123,.108,-.109),.92),make(44,c(.081,-.180,.157,-.166),0),
      make(45,c(.111,-.130,.114,-.131),.08),make(46,c(.091,-.047,.159,-.160),.42,.00015))
}
d11_q <- function(w,root) {
  f <- match(root,unique(root))
  p <- c(rowsum(w,f,reorder=FALSE))
  v <- w/pmax(p[f],.Machine$double.xmin)
  q <- .5*w+.5*v/sum(v)
  stopifnot(abs(sum(q)-1)<1e-10,all(q[w>0]>0))
  q
}
d11_weights <- function(w,q,idx) {
  z <- w[idx]/(length(idx)*q[idx])
  stopifnot(all(is.finite(z)),all(z>0))
  list(W=z/sum(z),dL=log(sum(z)))
}
d11_law <- function(a,ids,v) {
  p <- a$prior[ids]; base <- p/sum(p)
  h <- v[ids]; h <- if(sum(h)>0)h/sum(h) else base
  q <- .5*base+.5*h
  list(q=q,ratio=base/q,mass=sum(p))
}
