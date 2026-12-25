# Run with Rscript --vanilla R/kn_ol1c_criteria_plot.R from the study root.
# Final reviewed summaries only. No fit or data set files.
source("R/kn_boot_guard.R")
suppressPackageStartupMessages(library(digest))
suppressPackageStartupMessages(library(grid))
suppressPackageStartupMessages(library(ragg))
source("R/kn_split_guard.R")
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"), allowed=KN_ALLOWED, strict=TRUE)
invisible(kn_split_guard_start(tables_dir=file.path(KN_STUDY,"design/tables")))
stopifnot(kn_split_guard_active())
f <- "results_local/ol1c_20261214/tables.rds"
stopifnot(digest(file=f,algo="sha256")=="435641a43a29231cac673fe575cc7bb405cd6711cf21ff62a1243f36bc93f46b")
t <- readRDS(f)[c("l1b_check","cells")]
stopifnot(kn_split_guard_active())
t <- lapply(t, function(z) {
  if ("split" %in% names(z)) z <- kn_dev_rows(z)
  z <- z[z$rate_set=="lit1-3" & z$decides & z$group=="iso",]
  ids <- c("item1","item2","item3","item3_act")
  stopifnot(nrow(z)==4L, setequal(z$item,ids))
  z[match(ids,z$item),]
})
stopifnot(all(t[[1]]$archive_match), identical(as.character(t[[2]]$status),c("fail","fail","pass","pass")))
folder <- "report/OL1c_fig"
if (!dir.exists(folder)) dir.create(folder)
ink <- "#142E43"; grey <- "#455E70"; rule <- "#D4E0E5"
cols <- c("#8B4F94","#00776D")
X <- function(x) x/1100
Y <- function(y) 1-y/726
txt <- function(x,y,a,s=11,cl=ink,b=FALSE,h=0)
  grid.text(a,X(x),Y(y),just=c(h,.5),gp=gpar(fontfamily="Arial",fontsize=s,col=cl,fontface=if (b) "bold" else "plain"))
seg <- function(x,y,u,v,c=rule,l=1,lt=1)
  grid.segments(X(x),Y(y),X(u),Y(v),gp=gpar(lwd=l,col=c,lty=lt,lineend="butt"))
pt <- function(x,y,j)
  grid.points(unit(X(x),"npc"),unit(Y(y),"npc"),pch=c(16,15)[j],size=unit(3.35,"mm"),gp=gpar(col=cols[j]))
draw <- function() {
  grid.newpage()
  txt(30,32,"O-L1c reduced the error penalty and the recovery gain",19,ink,TRUE)
  txt(31,65,"Isolated karyotypes    /    lit1–3 pooled    /    540 development data sets",11,grey)
  for(j in 1:2) {
    x <- c(846,964)[j]
    pt(x,64,j)
    txt(x+14,64,c("O-L1b","O-L1c")[j],11,cols[j],TRUE)
  }
  seg(30,91,1070,91)
  lab <- c("Plain vs default","Additional gain over B7b","All eligible pairs","Widening active")
  th <- c("≥ 0.10 and lower CI > 0","≥ 0.05","≤ 1.02","≤ 1.02")
  for(k in 1:2) {
    base <- c(124,384)[k]
    txt(31,base,c("Large-edge recovery gain","Observed-state RMSE ratio")[k],13,ink,TRUE)
    txt(308,base,c("Higher is better","Lower is better")[k],10,grey)
    txt(852,base,"Median  [95% CI]",10,grey,TRUE,.5)
    txt(1058,base,"Pairs",10,grey,TRUE,1)
    xx <- if (k==1) c(-.02,0,.05,.10,.15,.20) else c(.9,1,1.2,1.4,1.6,1.8,2)
    scale <- function(v) 310+395*(v-min(xx))/diff(range(xx))
    for (val in xx) {
      q <- scale(val)
      seg(q,base+24,q,base+178,if (val==k-1) "#738F9D" else "#E0EAED",if(val==k-1) 1.5 else 1)
      if (val!=xx[1]) txt(q,base+197,formatC(val,format="f",digits=if (k==1) 2 else 1),10,grey,FALSE,.5)
    }
    for(r in 1:2) {
      i <- r+2*(k-1)
      y <- base + c(60,142)[r]
      txt(31,y-12,lab[i],11.5,ink,TRUE)
      txt(31,y+15,paste("Pass if",th[i]),10,grey)
      a <- scale(t[[2]]$threshold[i])
      seg(a,y-34,a,y+34,"#B56319",1.7,2)
      for (j in 1:2) {
        z <- t[[j]][i,]
        yl <- y+c(-14,14)[j]
        v <- unlist(z[c("ci_low","median","ci_high")])
        stopifnot(all(v>=min(xx)),all(v<=max(xx)))
        w <- scale(v)
        seg(w[1],yl,w[3],yl,cols[j],2.5)
        for (u in w[c(1,3)]) seg(u,yl-5,u,yl+5,cols[j],1.6)
        pt(w[2],yl,j)
        txt(852,yl,sprintf("%.3f  [%.3f, %.3f]",v[2],v[1],v[3]),11,cols[j],j==2,.5)
        txt(1058,yl,z$n_datasets,11,cols[j],j==2,1)
      }
    }
    seg(30,base+228,1070,base+228)
  }
  seg(31,637,58,637,"#B56319",1.7,2)
  txt(68,637,"Median threshold",10,ink,TRUE)
  seg(243,637,272,637,"#738F9D",1.5)
  txt(282,637,"No change from control",10,ink,TRUE)
  txt(31,669,"Medians of within-landscape paired means. Intervals use 10,000 whole-landscape bootstrap samples.",10.5,grey)
  txt(31,695,"Active sets differ. O-L1c keeps the usual prior on the most-counted karyotype, so 76 sets lose their only widened state.",10.5,grey)
}
path <- file.path(folder,"criteria.png")
stopifnot(!file.exists(path))
agg_png(path, width=2200, height=1452, units="px", res=180,background="white")
draw()
invisible(dev.off())
preview <- "log/OL1c_20261214/criteria_preview.png"
stopifnot(!file.exists(preview))
agg_png(preview,width=1100,height=726,units="px",res=90,background="white")
draw()
invisible(dev.off())
