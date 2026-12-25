source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
source("R/kn_n2_integrals.R")
source("R/kn_n4_dense_model.R")
source("R/kn_n4_dense_sampler.R")
source("R/kn_n5_dense_model.R")
source("R/kn_n6_dense_model.R")
options(digits=16)
root <- "log/N6_20261216"
records <- new.env(parent=emptyenv())
key <- function(id,t,b,A) paste(id,as.numeric(t),as.logical(b),A)
splitline <- function(s) strsplit(trimws(s)," +")[[1]]
for(tag in c("numericDense","numericAlternate")) {
  b <- FALSE
  A <- 1
  for(line in readLines(file.path(root,tag,"run.log"))) {
    if(!grepl("^(ALT_BEGIN|N6REF|N6SELECT|N6OBS) ",line)) next
    u <- splitline(line)
    if(u[1]=="ALT_BEGIN") {
      b <- as.logical(as.integer(u[3]))
      A <- as.integer(u[4])
      next
    }
    k <- key(u[2],if(u[1]=="N6OBS") 1 else u[3],b,A)
    rec <- records[[k]]
    if(u[1]=="N6REF") {
      rec$L <- as.numeric(u[5])
      rec$p <- as.numeric(u[7:length(u)])
    }
    if(u[1]=="N6OBS") rec$obs <- as.numeric(u[3:length(u)])
    if(u[1]=="N6SELECT") {
      stopAt <- match(if("minMax" %in% u) "minMax" else "weak",u)
      rec$sel <- as.numeric(u[4:(stopAt-1)])
    }
    records[[k]] <- rec
  }
}
models <- lapply(d6_cases(FALSE),d6_fit)
names(models) <- vapply(models,"[[","","id")
truth <- readLines(file.path(root,"denseTruth1","run.log"))
rows <- which(grepl("^(REF|ALT) ",truth))
diffs <- matrix(0,length(rows),5,dimnames=list(NULL,c("logZ","allProb","selectedAbs","selectedRel","observables")))
total <- 0L
for(ii in seq_along(rows)) {
  i <- rows[ii]
  u <- splitline(truth[i]); e <- splitline(truth[i+1])
  stopifnot(e[1]=="ENUM",e[2]==u[2],e[3]==u[3])
  base <- as.logical(e[5]); A <- as.integer(e[7]); t <- as.numeric(u[3])
  k <- key(u[2],u[3],base,A); rec <- records[[k]]; a <- models[[u[2]]]
  r <- d6_ref(a,t,base,A)
  stopifnot(!is.null(rec),identical(digest::digest(r$alloc,algo="sha256"),tail(e,1)))
  stopAt <- match("obs",u)
  p <- as.numeric(u[7:(stopAt-1)])
  stopifnot(length(p)==length(rec$p),isTRUE(all.equal(length(r$p),length(p))))
  obs <- if(t==1) as.numeric(u[(stopAt+1):length(u)]) else numeric()
  stopifnot(length(obs)==length(rec$obs))
  sel <- unique(c(0L,1L,2L,3L,as.integer((2^a$d-1)/3),2^a$d-1L))
  actual <- r$alloc[sel+1]
  stopifnot(length(actual)==length(rec$sel))
  total <- total+length(sel)
  diffs[ii,] <- c(abs(rec$L-r$L),max(abs(rec$p-r$p)),max(abs(rec$sel-actual)),
                   max(abs(rec$sel/actual-1)),max(0,abs(rec$obs-c(r$obs))))
  # Also check the rounded human-readable fields and all archived threshold codes.
  idx <- (match("codes",e)+1):(match("sha256",e)-1)
  codes <- if(length(r$idx)) as.integer(e[idx]) else integer()
  stopifnot(identical(codes,as.integer(r$idx-1)),
            abs(rec$L-as.numeric(u[5]))<1e-9,max(abs(rec$p-p))<1e-10,max(0,abs(rec$obs-obs))<1e-9)
}
cat("VERIFIED",length(rows),"rows",length(ls(records)),"records",total,"selected probabilities\n")
for(n in colnames(diffs))cat(n,max(diffs[,n]),splitline(truth[rows[which.max(diffs[,n])]])[2:3],"\n")
stopifnot(length(rows)==128L,length(ls(records))==128L,max(diffs)<1e-8)
kn_run2_assert_guard()
