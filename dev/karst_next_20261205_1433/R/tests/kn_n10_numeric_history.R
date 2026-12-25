source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
options(digits=16)
base <- "log/N9_20261216"
file <- "main_32_B1_2_4096.rds"
readarm <- function(a) readRDS(file.path(base,"main9",sprintf("main_32_B1_%d_4096.rds",a)))
v <- readarm(2)
ix <- seq_len(4096)
u <- v$curves[[which(vapply(v$curves,function(g) g$j,0)==5)]]
m <- function(x) mpfr(x,160L)
w <- m(v$w[ix])/sum(m(v$w[ix]))
tail <- w*m(u$individual[ix,1])
group <- function(x) {
  values <- sort(unique(x))
  acc <- do.call(c,lapply(values,function(y) sum(tail[x==y])))
  share <- acc/sum(acc)
  c(id=values[which.max(share)],maximum=as.numeric(max(share)),ess=as.numeric(1/sum(share^2)))
}
f <- group(v$id[ix])
p <- group(v$J[ix])
desc <- which(v$id[ix]==f[1])
r <- read.delim(file.path(base,"trace9","trace.tsv"))
r <- subset(r,key==file&stream==1&site==5&side==1)
stopifnot(nrow(r)==1,length(desc)==19,all(v$J[ix][desc]==15),f[1]==3735,
          abs(as.numeric(sum(tail))-.025)<1e-7)
ref <- unlist(r[1,c("root","root_share","root_ess","parent","parent_share","root_weight","particle_ess")])
calc <- c(f,p[1:2],as.numeric(sum(w[desc])),as.numeric(sum(tail)^2/sum(tail^2)))
stopifnot(max(abs(calc-ref))<1e-9)
cat("FOUNDER",names(calc),calc,"descendants",length(desc),"parent",unique(v$J[ix][desc]),
    "tailMass",as.numeric(sum(tail)),"streamESS",as.numeric(1/sum(w^2)),"\n")
code <- c(16,67108864)
logs <- readLines(file.path(base,"main9","lane1.log"))
rr <- read.table(text=grep("^CODE9 main:32_B1:[135]:4096 [12345] (16|67108864) ",logs,value=TRUE),
       col.names=c("tag","key","stream","code","mass","ess","raw"),stringsAsFactors=FALSE)
table <- read.delim(file.path(base,"final","codes.tsv"))
for(a in c(1L,3L,5L)){
  ar <- readarm(a)
  for(id in code){
    rows <- subset(rr,key==sprintf("main:32_B1:%d:4096",a)&code==id)
    rows <- rows[order(rows$stream),]
    stopifnot(identical(rows$stream,1:5))
    expected <- subset(table,phase=="main"&case=="32_B1"&arm==a&N==4096&code==id)
    stream <- rep(1:4,each=4096)
    raw <- sapply(1:5,function(s){
       use <- if(s==5)rep(TRUE,length(stream)) else stream==s
       sum(ar$w[use&ar$code==id])/sum(ar$w[use])
    })
    material <- rows$stream<=4&rows$mass>=.01
    minimum <- min(rows$ess[rows$stream<5])
    stopifnot(nrow(expected)==1,
              max(abs(c(raw-rows$raw,minimum-expected$worst_ess,
                        min(rows$ess[material])-expected$ce,rows$mass[5]-expected$pooled)))<1e-10)
    cat("CODE",a,id,"streamESS",rows$ess[1:4],"minimum",minimum,"pooled",rows$mass[5],
        "raw reconstruction error",max(abs(raw-rows$raw)),"\n")
  }
}
kn_run2_assert_guard()
