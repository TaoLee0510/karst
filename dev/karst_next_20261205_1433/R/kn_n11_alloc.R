# Precision constraints on the selected codes and their exact complement.
c11_design<-function(B,P,n,carm=0L){
 g<-e8_grid(B);base<-2L*e8_allocate(P,n,"joint");m<-nrow(g)
 keys<-parts<-target<-vector("list",m)
 for(j in seq_len(m)){
   E<-P$eff[[j]];s<-base[j];lim<-length(E$ids)
   if(!carm%in%c(1L,2L,4L))lim<-0
   repeat{
      mat<-do.call(rbind,c(E$selected[seq_len(lim)],E$rest[lim+1L]))
      need<-pmax(4L,mat[,"need"])
      if(!lim||sum(need)<=s)break
      lim<-lim-1L
   }
   ids<-head(E$ids,lim)
   keys[[j]]<-ids
   targeted<-carm==3L||(carm==4L&&lim==0&&s>=20)
   target[[j]]<-if(targeted)E$ids else numeric()
   if(!lim)count<-s else{
      # Pilot variance surrogates for evidence, assignment and endpoint variation.
      prob<-mat[,"mass"];risk<-mat[,"risk"];eta<-mat[,"eta"]
      price<-length(P$grid[[j]])*P$reps[j]+8*(1+as.numeric(seq_along(need)==length(need)))
      a<-sqrt((prob^2+prob*(1-prob)+risk^2+1e-8)/(eta*price))
      count<-need+e8_round(if(carm==1)rep(1,length(a)) else a,s-sum(need))
   }
   prior<-p9_mass(B$n,g$k[j],ids)*g$m[j]/B$kp[g$k[j]]
   stopifnot(all(prior>0),sum(count)==s,min(count)>=4,lim==0||all(count>=need))
   parts[[j]]<-data.frame(J=j,idx=seq_along(count),code=c(ids,-1),m=prior,count=count,
     target=2L,R=2L,k=g$k[j],h=g$h[j],base=s,need=need,eff=mat[,"eta"],
     wanted=length(E$ids),tilted=length(target[[j]]))
 }
 h<-do.call(rbind,parts);h$group<-seq_len(nrow(h))
 stopifnot(sum(h$count)==n,max(abs(rowsum(h$m,h$J)[,1]-g$m))<1e-11)
 list(T=h,keys=keys,targets=target)
}
c11_start<-function(B,P,n,u,D,r,aux){
 Z<-f11_start(B,n,u,D$keys,aux)
 ids<-D$targets[[u$J]]
 if(r==1L||!length(ids))return(Z)
 stopifnot(u$code<0,!length(D$keys[[u$J]]))
 # Second path has full support. Change labels independently of standardized innovations.
 V<-Z$V;E<-V$E/s6_sd(V$Z,V$b)
 b<-V$b;draw<-runif(n)<.5
 if(any(draw))b[,draw]<-p9_decode(ids[sample.int(length(ids),sum(draw),replace=TRUE)],B$n)
 V<-s6_eval(B,V$X[B$ix,,drop=FALSE],V$Z,E*s6_sd(V$Z,b),b)
 p<-p9_mass(B$n,u$k,ids)[seq_along(ids)]/B$kp[u$k]
 ind<-match(p9_code(b),ids)
 ratio<- -log(.5+.5*ifelse(is.na(ind),0,1/(length(ids)*p[ind])))
 a<-Z$logratio+ratio;v<-e8_log(a)
 stopifnot(all(is.finite(v$lw)),max(ratio)<=log(2)+1e-9)
 list(V=V,lw=v$lw,l=v$l-log(n),logratio=a,branch=Z$branch)
}
