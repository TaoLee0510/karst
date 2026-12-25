d9_stream <- function(a,tr,arm,n,r,phase,A,B,target=TRUE,power=FALSE) {
  key <- paste("N9",phase,arm,n,sep="_")
  if(arm==0)return(d7_stream(a,key,d7_config(3),n,r))
  if(arm==8) {
    sizes <- d8_equip(n,rep(1,a$H))
    return(d8_join(lapply(seq_len(a$H),function(k)
      d8_two(a,key,k,sizes[k],r,z8_grid(d6_schedule,1),ais=TRUE,verbose=FALSE))))
  }
  l <- d9_layout(a,tr,n,A,B)
  if(r==1)cat("LAYOUT",a$id,key,"counts",l$size,"pop",l$m,"prior",l$prior,
        "codes",vapply(l$group,function(z)paste(z-1,collapse="-"),""),"\n")
  valid <- TRUE
  paths <- lapply(seq_along(l$k),function(i) {
    k <- l$k[i]; m <- l$m[i]; u <- l$size[i]/m
    ids <- l$group[[i]]
    if(power) {
      h <- d9_power(a,key,ids,u,r,m,tr$C[[1+B]]$grid[[i]],detail=r==1&&n==4096)
      if(!h$stat$valid)valid <<- FALSE
      P <- h$paths
    } else P <- lapply(seq_len(m),function(j) {
      if(B || !target)return(d9_pathB(a,tr,key,k,ids,u,r,j,tr$grid[[k]],target))
      d8_one(a,key,k,u,r,j,tr$grid[[k]],swap=TRUE)$levels
    })
    Z <- vapply(P,function(h)h[[8]]$L,0)
    pop <- d7_pool(Z); z <- exp(Z-max(Z))
    b <- vapply(P,function(h)d7_ancestor(h[[8]]$W,h[[8]]$root),numeric(3))
    cat("POP",a$id,key,r,k,i,m,u,pop$L,sd(z)/mean(z)/sqrt(m),max(pop$w),d4_ess(pop$w),
      min(b[1,]),max(b[2,]),"range",range(Z),"\n")
    P
  })
  out <- d9_merge(a,paths,l$group)
  attr(out,"valid") <- valid
  stopifnot(length(out[[8]]$W)==n,abs(sum(out[[8]]$W)-1)<1e-10)
  out
}
