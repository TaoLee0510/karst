source("R/tests/kn_n10_numeric_history.R")
kn_run2_assert_guard()
root10 <- "log/N10_20261216"
archive <- function(phase,cas,arm)readRDS(file.path(root10,"main10",sprintf("%s_%s_%d_4096.rds",phase,cas,arm)))
tr <- read.delim(file.path(root10,"final","anatomy.tsv"))
for(founder in c(1554L,2792L)){
 xi <- if(founder==1554L) list("main","12_B1",7L,5L) else list("fixed2","32_B1",2L,1L)
 v <- archive(xi[[1]],xi[[2]],xi[[3]])
 use <- 1:4096
 w <- mpfr(v$w[use],160L)/sum(mpfr(v$w[use],160L))
 u <- v$curves[[which(vapply(v$curves,function(x)x$j,0)==xi[[4]])]]
 mass <- w*mpfr(u$individual[use,1],160L)
 group <- function(ids){
   labels <- unique(ids)
   f <- do.call(c,lapply(labels,function(id)sum(mass[ids==id])))/sum(mass)
   c(top=as.numeric(max(f)),ess=as.numeric(1/sum(f^2)),index=labels[which.max(f)])
 }
 prod <- group(v$id[use]);part <- group(seq_along(w))
 reg <- group(v$J[use]);pr <- group(as.integer(interaction(v$G[use],v$pop[use],drop=TRUE)))
 cnt <- v$id[use]==founder
 ref <- subset(tr,phase==xi[[1]]&case==xi[[2]]&arm==xi[[3]]&N==4096&stream==1&site==xi[[4]]&side==1)
 gap <- max(abs(c(prod[c(1,2,3)]-unlist(ref[1,c("root_share","fe","founder")]),part[2]-ref$te,
    sum(cnt)-ref$descendants,as.numeric(sum(w[cnt]))-ref$weight,reg[1]-ref$region_share,pr[1]-ref$pop_share)))
 stopifnot(abs(as.numeric(sum(mass))-.025)<1e-8,gap<1e-9,prod[3]==founder)
 cat("FOUNDER10",founder,"site",xi[[4]],"region",unique(v$J[use][cnt]),"desc",sum(cnt),"weight",as.numeric(sum(w[cnt])),
     "tailShare",prod[1],"founderESS",prod[2],"particleESS",part[2],"childPopShare",pr[1],"difference",gap,"\n")
}
codes <- read.delim(file.path(root10,"final","codes.tsv"));children <- read.delim(file.path(root10,"final","children.tsv"))
allrows <- list()
for(cas in c("12_B1","32_B1"))for(ph in c("main","fixed2","fixed3")){
 orig <- archive(ph,cas,0L)$protection
 for(arm in c(0L,2L,4L,6L,7L)){
   v <- archive(ph,cas,arm)$protection
   stopifnot(identical(v$ids,orig$ids))
   ix <- v$ids[apply(cbind(v$P,orig$P),1,max)>=.01]
   a <- match(ix,v$ids);base <- orig$E[a,1:4,drop=FALSE];now <- v$E[a,1:4,drop=FALSE]
   F <- apply(base,1,min);Y <- apply(now,1,min)
   c <- codes[codes$case==cas&codes$phase==ph&codes$arm==arm&codes$N==4096&codes$material,]
   c <- c[match(ix,c$code),]
   stopifnot(identical(as.numeric(ix),as.numeric(c$code)))
   child <- children[children$phase==ph & children$case==cas & children$arm==arm & children$N==4096 & children$stream==1,]
   sc <- vapply(ix,function(z)sum(child$code==z),0L)
   cl <- ifelse(ix==0,"singleton",ifelse(sc==0,"none",ifelse(sc==(if(ph=="main")4 else 1),"all","partial")))
   stopifnot(all(cl==c$allocation),max(abs(c(c$base-F,c$now-Y)))<1e-8,
        identical(c$lost,F>=50&Y<50),identical(c$worse,F<50&Y<.8*F),
        all(c$paired==rowSums(base>=50&now<50)),all(c$weakpaired==rowSums(base<50&now<.8*base)))
   if(ph=="main" && arm%in%c(0,2,7))for(site in intersect(c(16,67108864),ix)){
      r<-match(site,ix);cat("PROBE10",cas,arm,site,F[r],Y[r],"change",Y[r]/F[r]-1,"\n")
   }
   if(arm!=0)allrows[[length(allrows)+1L]] <- data.frame(cl,adequate=F>=50,lost=F>=50&Y<50,weak=F<50,worse=F<50&Y<.8*F)
 }
}
s <- do.call(rbind,allrows)
for(cls in unique(s$cl)){
 t <- s[s$cl==cls,]
 cat("PROTECT10",cls,"count",nrow(t),"adequate",sum(t$adequate),"lost",sum(t$lost),"weak",sum(t$weak),"worse",sum(t$worse),"\n")
}
stopifnot(sum(s$adequate[s$cl=="none"])==72,sum(s$worse[s$cl=="none"])==56,
          sum(s$weak[s$cl=="none"])==307,sum(s$lost[s$cl%in%c("all","partial")])==40)
kn_run2_assert_guard()
