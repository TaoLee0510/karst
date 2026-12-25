# Standalone CPU includes its own launch-independent numerical preparation.
n3_build <- function(p,kind){
  tm<-clock_n2()
  b<-r_sparse_fit(p,kind)
  C<-n3_context(b)
  C$tab<-r_tab(p,knots=2049L)
  stopifnot(C$tab$max_error<1e-7)
  C$g<-r_rule(if(p==3L)144L else 208L)
  if(kind=="C1"){
    C$c1<-n3_c1(C$rule,C$g)
    C$c1a<-n3_c1(C$rule,list(z=C$z[3],w=1))
  }
  a<-n3_qual(C,n3_fit(C,C$z,b$S$u0))
  stopifnot(!is.null(a),abs(a$L-b$S$posterior_objective)<.001)
  C$a<-a
  C$base<-clock_n2()-tm
  C
}
n3_track <- function(C,prev,z,tag){
  # Track in both directions. Record nonreturns without inventing new labels.
  ans<-list()
  for(i in seq_along(prev)){
    a<-prev[[i]]
    v<-n3_qual(C,n3_fit(C,z,a$u))
    back<-if(!is.null(v))n3_qual(C,n3_fit(C,a$z,v$u))
    ok<-!is.null(back)&&n3_equal(back,a)[1]==1
    cat("TRANSPORT3",C$b$key,tag,i,!is.null(v),ok,"\n")
    if(!is.null(v))ans<-c(ans,list(v))
  }
  n3_join(ans)
}
n3_screen <- function(C) {
  b<-C$b; a<-C$a;tm<-clock_n2()
  Z<-n3_scales(C,list(a))
  zs<-clock_n2()-tm
  for(m in names(Z)){
    tm<-clock_n2()
    z<-Z[[m]]; Q<-list(n3_kernel(C,a))
    time<-0; prev<-list(a)
    for(i in seq_len(nrow(z))){
      if(i>1L){
        prev<-n3_track(C,if(length(prev))prev else list(a),z[i,],paste0(m,i))
        if(length(prev))Q<-c(Q,list(n3_kernel(C,prev[[1]])))
      }
      cat("LOCATION3",b$key,m,i,z[i,],length(Q),"\n")
      if(i%in%c(1,3,7,13,16,25)&&!(i==1&&m!="A")){
        price<-clock_n2()-tm+C$base+zs-time
        t<-clock_n2()
        n3_costed(C,Q,rep(1/length(Q),length(Q)),paste0(m,i),256,price,FALSE)
        time<-time+clock_n2()-t
      }
    }
  }
}
n3_discover <- function(C,a){
  all<-list(a)
  for(id in c("A","B")){
    fit<-n3_search(C,a,"D",id)
    all<-n3_join(c(all,fit$modes))
  }
  all
}
n3_audit <- function(C,all){
  # Challenge only. No challenge center enters a proposal.
  extra<-n3_search(C,all[[1]],"D","C")
  u<-n3_join(c(all,extra$modes))
  cat("CHALLENGE3",C$b$key,n1_z(all[[1]]$z),length(all),length(u),min(vapply(u,"[[",0,"eig")),"\n")
}
n3_main <- function(C,adapt=TRUE) {
  b<-C$b;a<-C$a
  tm<-clock_n2()
  S0<-list(n3_kernel(C,a))
  p0<-C$base+clock_n2()-tm
  tm<-clock_n2()
  Z<-n3_scales(C,list(a))$B[1:7,]
  single<-list(list(a))
  for(i in 2:7){
    u<-n3_track(C,list(a),Z[i,],paste0("single",i))
    if(!length(u))stop("unavailable single location")
    single[[i]]<-u
  }
  S2<-lapply(single,function(x)n3_kernel(C,x[[1]]))
  p2<-C$base+clock_n2()-tm
  tm<-clock_n2()
  many<-list(n3_discover(C,a))
  S1<-lapply(many[[1]],function(x)n3_kernel(C,x))
  p1<-C$base+clock_n2()-tm
  tm<-clock_n2()
  Zm<-n3_scales(C,many[[1]])$B
  cat("MULTIZ3",b$key,nrow(Zm),max(abs(Zm[1:7,]-Z)),n1_hash(Zm),"\n")
  for(i in 2:7){
    tracked<-n3_track(C,many[[i-1L]],Z[i,],paste0("multi",i))
    many[[i]]<-n3_join(c(tracked,n3_discover(C,single[[i]][[1]])))
    for(v in many[[i]]){
      ret<-n3_track(C,list(v),Z[i-1L,],paste0("reverse",i))
      cat("LINK3",b$key,i,length(n3_join(c(many[[i-1L]],ret)))-length(many[[i-1L]]),"\n")
    }
  }
  S3<-lapply(do.call(c,many),function(x)n3_kernel(C,x))
  p3<-p1+p2-C$base+clock_n2()-tm
  P<-list("00"=S0,"10"=S2,"01"=S1,"11"=S3)
  prices<-c("00"=p0,"10"=p2,"01"=p1,"11"=p3)
  prob<-lapply(P,function(q)rep(1/length(q),length(q)))
  if(adapt){
    tm<-clock_n2()
    lm<-vapply(S3,"[[",0,"logmass")
    # These are proposal allocations only. The estimated target is unchanged.
    prob$local<-.8*exp(lm-n2_lse(lm))+.2*prob[["11"]]
    P$local<-S3
    prices["local"]<-p3+clock_n2()-tm
    seed<-km_seed(n3_key(b,"independent-pilot"))
    pilot<-n3_draw(S3,prob[["11"]],2048,seed,FALSE)
    fit<-n3_target(C,pilot)
    w<-r_gauss_weights(fit$lw)$w
    prob$adapt<-.8*colSums(w*pilot$r)+.2*prob[["11"]]
    P$adapt<-S3
    cat("ADAPT3",b$key,seed,1/sum(w^2),prob$adapt,"\n")
    prices["adapt"]<-p3+clock_n2()-tm
  }
  cat("FROZEN3",b$key,n1_hash(list(P,prob)),lengths(many),"\n")
  tm<-clock_n2()
  for(i in seq_along(many))n3_audit(C,many[[i]])
  priceC<-clock_n2()-tm
  cat("COST_CHALLENGE3",b$key,priceC,"\n")
  for(id in names(P)){
    cat("MIX3",b$key,id,length(P[[id]]),prob[[id]],"\n")
    n3_costed(C,P[[id]],prob[[id]],id,16384,prices[id]+priceC)
  }
  cat("DONE3",b$key,"\n")
}
