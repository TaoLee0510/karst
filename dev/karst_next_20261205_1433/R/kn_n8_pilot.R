# Sparse evidence and tail pilots. Pilots are separate from all scored streams.
e8_case<-function(p,loc=0L){
 if(!loc)return(s6_setup(n4_pairs(n4_search(n4_make(p,"B1"),FALSE))))
 B<-n4_make(p,"B1");C<-B$C;a<-C$a;Z<-n3_scales(C,list(a))$B[1:7,]
 at<-n3_discover(C,a)
 for(r in 2:loc){
   zz<-Z[r,]
   dest<-n3_track(C,list(a),zz,paste0("carrier",r))
   at<-n3_join(c(n3_track(C,at,zz,paste0("multi",r)),n3_discover(C,dest[[1]])))
 }
 B$z<-zz;B$A<-lapply(at,function(v)n3_kernel(C,v));B$Q<-B$A[[1]];B$x<-B$Q$x
 B$P<-P<-crossprod(B$Q$U)
 B$block<-lapply(B$block,function(bl){
    i<-bl$i;list(i=i,U=chol(P[i,i,drop=FALSE]),A=solve(P[i,i,drop=FALSE],P[i,,drop=FALSE]))
 })
 B<-n4_pairs(B);B$mask<-n5_mask(B,B$A)
 cat("FIXEDFROZEN",B$key,loc,n1_hash(B$A),"\n")
 # Challenge centers are never supplied to the samplers.
 B$challenge<-list(at=at,loc=loc)
 s6_setup(B,2L,TRUE)
}
e8_key<-function(B)paste0(if(B$fixed)paste0("fixed",B$challenge$loc) else "main","_",B$key)
e8_ess<-function(v)if(sum(v)>0)sum(v)^2/sum(v*v) else 0
e8_allow<-function(W,j){
 k<-s6_k(W$b)
 ifelse(k<4L|colSums(W$b)-W$b[j,]<3L,as.integer(W$b[j,]),2L)
}
e8_round<-function(x,N){
 x<-N*x/sum(x)
 a<-floor(x)
 r<-N-sum(a)
 if(r>0){j<-order(x-a,decreasing=TRUE)[seq_len(r)];a[j]<-a[j]+1L}
 as.integer(a)
}
e8_plan<-function(B){
 start<-clock_n2();g<-e8_grid(B);m<-nrow(g)
 cnt<-rep(512L%/%m,m)
 key<-e8_key(B)
 a<-e8_path(B,cnt,paste0(key,"_initial"),cess=.90)
 hard<-a$ess<.25*cnt
 reps<-ifelse(hard,3L,1L)
 r<-e8_path(B,cnt,paste0(key,"_freeze"),cess=ifelse(hard,.95,.90),reps=reps)
 # Fixed grids include every checkpoint. The most difficult pilot cell
 # determines the common grid for the equal crossed-region control.
 grid<-r$t
 sel<-which.max(lengths(grid))
 common<-grid[[sel]]
 d<-lapply(1:4,function(i)e8_path(B,cnt,paste0(key,"_train_",i),grid=grid,reps=reps))
 dW<-lapply(d,"[[","W");W<-s7_join(dW)
 lev<-do.call(cbind,lapply(d,"[[","le"))
 ref<-max(lev);z<-exp(lev-ref);p<-rowMeans(z)/sum(rowMeans(z))
 # Cost proxy counts common and extra update sweeps at the same dimension.
 unit<-sqrt((lengths(grid)-1)*reps+3*length(e8_stops))
 ev<-apply(z,1,sd)/pmax(rowMeans(z),1e-250)
 evidence<-p*pmax(ev,.02)/unit
 count<-s6_k(W$b)+4*(n4_band(W$z)-1)
 reg<-match(count,g$num)
 stopifnot(!anyNA(reg))
 ix<-split(seq_along(reg),rep(1:4,each=sum(cnt))+4L*(reg-1L))
 # Each regional tail contribution is Zc*(Fc(q)-p), preserving
 # the covariance between estimated regional mass and estimated CDF.
 slope<-NULL;loss<-rep(0,m)
 probs<-matrix(0,B$n,4)
 tailpts<-NULL
 for(j in which(B$obs)){
    h<-n8_curve(B,W$X,W$z,j,matrix(W$w),e8_allow(W,j))
    v<-h[[4]]
    q<-h[[1]][c(4,6),1]
    tailpts<-rbind(tailpts,q)
    for(l in 1:2){
       y<-W$F[,match(j,which(B$obs))]
       den<-max(.001,sum(W$w[abs(y-q[l])<=.01])/.02)
       fc<-matrix(vapply(ix,function(i)sum(W$w[i]*v[i,l])/sum(W$w[i]),0),nrow=m,byrow=TRUE)
       vals<-z*(fc-.025)/sum(rowMeans(z))
       loss<-loss+(apply(vals,1,sd)/den)^2
       cat("PILOTQ8",key,j,l,q[l],den,fc,"\n")
    }
 }
 tailrisk<-(sqrt(loss)+1e-9)/unit
 U<-n4_resp(B,W$X,W$z)
 ess<-apply(U,1,function(y)e8_ess(W$w*y))
 focus<-1/sqrt(pmax(1,ess))
 focus<-.25/B$n+.75*focus/sum(focus)
 ne<-vapply(1:m,function(j)e8_ess(W$w[reg==j]),0)
 risk<-sqrt(pmax(p,1e-6))*sqrt(50/pmax(ne,1))/unit
 norm<-function(v)v/sum(v)
 joint<-.35*norm(evidence)+.35*norm(tailrisk)+.30*norm(risk)
 policy<-cbind(equal=rep(1/m,m),mass=p,Z=norm(evidence),tail=norm(tailrisk),joint=joint)
 stopifnot(all(is.finite(policy)),max(abs(colSums(policy)-1))<1e-9)
 for(j in seq_len(m)){
    cat("TRAIN8",key,j,g$num[j],g$m[j],a$ess[j],r$ess[j],r$steps[j],reps[j],ev[j],ne[j],policy[j,],"\n")
    cat("FROZEN8",key,j,grid[[j]],"\n")
 }
 cat("SITES8",key,focus,ess,"\n")
 list(key=key,grid=grid,common=common,reps=reps,policy=policy,focus=focus,train=lev,tailpts=tailpts,cost=clock_n2()-start)
}
e8_allocate<-function(P,n,policy){
 # Two independent populations, each with its own prior allocation.
 m<-length(P$grid);N<-n%/%2L
 floor<-max(2L,N%/%(4L*m))
 v<-floor+e8_round(P$policy[,policy],N-floor*m)
 stopifnot(sum(v)==N,min(v)>=2)
 v
}
