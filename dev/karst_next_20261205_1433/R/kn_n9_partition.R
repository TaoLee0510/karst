# Disjoint exact labels and complementary support in the B1 reference.
p9_decode<-function(x,d)outer(2^(0:(d-1)),x,function(a,b)floor(b/a)%%2)==1
p9_code<-function(b)as.numeric(2^(0:(nrow(b)-1))%*%b)
p9_mass<-function(d,k,selected){
 stopifnot(k%in%1:4,d>=3,d<=32,all(is.finite(selected)),all(selected>=0 & selected<2^d & selected==floor(selected)),!anyDuplicated(selected))
 kk<-if(k==4L)3:d else k-1L
 r<-colSums(p9_decode(selected,d))
 stopifnot(all(r%in%kk))
 count<-round(choose(d,kk))-tabulate(match(r,kk),length(kk))
 stopifnot(all(count>=0))
 v<-exp((d-r)*log(.95)+r*log(.05))
 rest<-sum(count*exp((d-kk)*log(.95)+kk*log(.05)))
 stopifnot(abs(sum(v)+rest-sum(dbinom(kk,d,.05)))<1e-12)
 c(v,rest)
}
p9_child<-function(code,groups,keys){
 idx<-integer(length(groups))
 for(g in unique(groups)){
   ix<-which(groups==g)
   idx[ix]<-match(code[ix],keys[[g]],nomatch=length(keys[[g]])+1L)
 }
 idx
}
p9_allow<-function(b,j,groups,keys){
 bit<-as.integer(b[j,]);x<-p9_code(b)
 y<-x+(1-2*bit)*2^(j-1L)
 either<-colSums(b)-bit>=3 & p9_child(x,groups,keys)==p9_child(y,groups,keys)
 bit[either]<-2L
 bit
}
p9_weights<-function(J,G,M,w){
 stopifnot(is.matrix(M),nrow(M)==length(J),length(J)==length(G),length(w)==length(J),
    all(J>0),all(G>0),all(M>=0),all(w>=0),max(abs(colSums(M)-1))<1e-8,abs(sum(w)-1)<1e-8)
 stopifnot(all(vapply(split(J,G),function(x)length(unique(x))==1L,TRUE)))
 sums<-function(index){
   i<-match(index,unique(index))
   rowsum(cbind(M,w),i,reorder=FALSE)[i,,drop=FALSE]
 }
 p<-sums(J);g<-sums(G);last<-ncol(p)
 stopifnot(min(p)>0,min(g)>0)
 pi<-p[,-last,drop=FALSE]/p[,last]
 gi<-g[,-last,drop=FALSE]/g[,last]
 z<-list(mass=w*pi,assign=w*gi/pi,shape=M/gi)
 stopifnot(max(abs(colSums(do.call(cbind,z))-1))<1e-7)
 z
}
