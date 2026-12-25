# A second independent pilot selects subregions, populations and temperature grids.
s9_read<-function(B)readRDS(file.path("log/N8_20261216/sparsePilot",paste0(e8_key(B),".rds")))
s9_file<-function(B)file.path("log/N9_20261216/train",paste0(e8_key(B),".rds"))
s9_train<-function(B){
 tic<-clock_n2();p<-s9_read(B);key<-p$key;g<-e8_grid(B);m<-nrow(g)
 H<-lapply(1:4,function(i)e8_path(B,rep(512L%/%m,m),paste("N9train",key,i,sep=":"),grid=p$grid,reps=p$reps,focus=p$focus))
 D<-lapply(H,"[[","W");W<-s7_join(D);J<-e8_regions(B,W);codes<-p9_code(W$b);w<-W$w
 h<-s7_alloc(B,W)$labs
 cover<-h[,2]>=.01|(h[,2]>=.001 & h[,2]^2/pmax(h[,3],1e-300)<50)
 raw<-sort(unique(codes));I<-match(codes,raw)
 ss<-function(x)drop(rowsum(x,I,reorder=TRUE))
 pm<-ss(w);ef<-pm^2/pmax(ss(w^2),1e-300)
 frac<-numeric(length(pm))
 for(j in which(B$obs)){
   z<-n8_curve(B,W$X,W$z,j,matrix(w,ncol=1),as.integer(W$b[j,]))
   for(l in 1:2){
     stopifnot(abs(sum(w*z[[4]][,l])-.025)<1e-7)
     frac<-pmax(frac,ss(w*z[[4]][,l])/.025)
   }
 }
 cand<-sort(unique(c(h[cover & h[,1]<2^B$n,1],raw[frac>=.01|pm>=.01|(pm>=.001 & ef<50)])))
 cand<-cand[cand>0]
 # Exact probabilities for pilot-selected exterior labels, summed after recombination.
 id<-match(cand,raw);mass<-pm[id];risk<-frac[id];ess<-ef[id]
 risk[is.na(risk)]<-0;mass[is.na(mass)]<-0;ess[is.na(ess)]<-0
 lab<-match(cand,h[,1]);mass<-pmax(mass,ifelse(is.na(lab),0,h[lab,2]))
 counts<-pmin(4,1+colSums(p9_decode(cand,B$n)))
 d<-data.frame(code=cand,count=counts,mass=mass,risk=risk,ess=ess)
 d<-d[order(-d$risk,-d$mass,d$code),]
 cat("CAND9",key,nrow(d),"\n")
 for(i in seq_len(nrow(d)))cat("LABEL9",key,unlist(d[i,]),"\n")
 p$labels<-d;p$keys<-p$refine<-vector("list",m);p$pop<-integer(m)
 for(j in 1:m){
   cells<-which(J==j)
   pool<-lapply(D,function(v){ix<-which(e8_regions(B,v)==j);s7_anc(v$w[ix],v$id[ix])})
   top<-max(vapply(pool,function(a)a[4],0));anc<-min(vapply(pool,function(a)a[3],0))
   le<-vapply(H,function(u)u$le[j],0);rel<-sd(exp(le-max(le)))/mean(exp(le-max(le)))
   r<-if(top>.25||anc<10)8L else if(top<=.1&&rel<=.05)2L else 4L
   v<-d[d$count==g$k[j],]
   cw<-vapply(v$code,function(x)sum(w[cells][codes[cells]==x]),0)
   v<-v[order(-v$risk,-cw,-v$mass,v$code),]
   p$keys[[j]]<-v$code
   va<-rowMeans(sapply(H,function(z)vapply(z$L[[j]],function(l){
       mu<-sum(l$L*l$w);sum(l$w*(l$L-mu)^2)},0)))
   p$refine[[j]]<-z9_refine(p$grid[[j]],va,max(6L,length(va)%/%2L))
   p$pop[j]<-r
   cat("RISK9",key,j,top,anc,rel,r,length(v$code),length(p$grid[[j]]),length(p$refine[[j]]),"\n")
 }
 p$pilot9<-clock_n2()-tic
 saveRDS(p,file.path(Sys.getenv("KN9_DIR"),paste0(key,".rds")))
 cat("SAVE9",key,p$cost,p$pilot9,n1_hash(p),"\n")
}
