# P0 assessment, local synthetic points only.
source("R/kn_boot_guard.R")
source("log/N1_20261215/independent/init.R")
source("log/N2R_20261215/figure_input.R")
kn_run2_assert_guard()
folder<-"report/REP_OL1d_N2R_fig"
stopifnot(dir.exists(folder),!length(commandArgs(TRUE)))
a<-points_table
subset1<-function(what) {
  f<-a[a$target==what,]
  f[order(f$states,f$family=="B1"),]
}
fix<-subset1("fixed")
integ<-subset1("integrated")
stopifnot(nrow(fix)==8,identical(fix$states,integ$states),identical(fix$family,integ$family))
blue<-"#126684"; orange<-"#BF491F"; ink<-"#162E41"; grey<-"#476070"
render<-function(){
  par(mar=rep(0,4),family="sans",lend=1)
  plot.new()
  plot.window(c(0,100),c(0,100),xaxs="i",yaxs="i")
  text(4,95,"KARST    /    O-L1d-N2R     +     P0   SYNTHETIC TESTS",adj=0,cex=.85,col=blue,font=2)
  text(4,88.7,"Does one sampling distribution cover all scales?",adj=0,cex=1.88,col=ink,font=2)
  text(4,83.1,"Each row uses the same latent draws at fixed and integrated scales. Each target has eight streams of 16,384 draws.",adj=0,col=grey,cex=.99)
  points(4.6,77,pch=16,col=blue,cex=1.3);text(6.1,77,"Fixed scales",adj=0,col=ink,cex=.97)
  points(21,77,pch=18,col=orange,cex=1.48);text(22.5,77,"Integrated scales",adj=0,col=ink,cex=.97)
  segments(42,77,45,77,lty=2,col=grey,lwd=1.4);text(46.1,77,"Threshold for each stream",adj=0,col=ink,cex=.97)
  y<-c(62,56.8,50,44.8,38,32.8,26,20.8)
  text(4,70,"States",adj=0,col=ink,font=2)
  text(11,70,"Prior",adj=0,col=ink,font=2)
  text(21,70,"Median effective sample size",adj=0,col=ink,font=2)
  text(63,70,"Largest single weight",adj=0,col=ink,font=2)
  for(i in c(1,5))rect(3,y[i+1]-2.6,97,y[i]+2.6,col="#F0F5F7",border=NA)
  text(4,y,fix$states,adj=0,col=ink,font=2)
  text(11,y,ifelse(fix$family=="B1","B1","Control"),adj=0,col=grey)
  panel<-function(x1,x2,ll,tt,labs,threshold,a,b){
    x<-function(v)x1+(x2-x1)*(log10(v)-log10(ll[1]))/diff(log10(ll))
    for(t in tt)segments(x(t),17.5,x(t),65,col="#D4DDE1")
    segments(x(threshold),17.5,x(threshold),65,lty=2,col=grey,lwd=1.5)
    segments(x(a),y,x(b),y,col="#9EACB2",lwd=2)
    points(x(a),y,col=blue,pch=16,cex=1.28)
    points(x(b),y,col=orange,pch=18,cex=1.58)
    text(x(tt),15,labs,col=grey,cex=.9)
  }
  panel(21,55,c(1,10000),10^(0:4),c("1","10","100","1,000","10,000"),819.2,fix$medianESS,integ$medianESS)
  panel(63,95,c(.001,1),10^(-3:0),c("0.1%","1%","10%","100%"),.01,fix$worstWeight,integ$worstWeight)
  text(21,10.9,"Higher is better    /    minimum 819.2",col=grey,adj=0,cex=.88)
  text(63,10.9,"Lower is better    /    maximum 1%",col=grey,adj=0,cex=.88)
  segments(4,7.8,96,7.8,col="#BAC8D0")
  text(4,4.2,paste0("Both criteria met    |    Fixed ",sum(fix$eligible),"/64     |     Integrated ",sum(integ$eligible),
    "/64.    Logarithmic axes.    One proposal center per fit."),adj=0,col=ink,cex=.92)
}
for(ext in c("pdf","png")){
  file<-file.path(folder,paste0("T10_weights.",ext))
  stopifnot(!file.exists(file))
  if(ext=="pdf")pdf(file,width=11,height=7,pointsize=11,useDingbats=FALSE) else
    ragg::agg_png(file,width=11,height=7,units="in",res=160,pointsize=11,background="white")
  render()
  dev.off()
  cat(file,"\n")
}
kn_run2_assert_guard()
