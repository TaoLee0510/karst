source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
root <- "log/N5_20261216"
rows <- function(tag,part,name)strsplit(trimws(grep(paste0("^",name," "),
 readLines(file.path(root,tag,part)),value=TRUE))," +")
truth <- rows("denseTruth2","run.log","REFERENCE")
reference <- rows("numericDense","run.log","N5REF")
stopifnot(length(reference)==16,length(truth)==length(reference))
for(i in seq_along(truth)){
 a <- truth[[i]]; b <- reference[[i]]
 stopifnot(identical(a[2],b[2]),length(a)==length(b))
 take <- which(!(a %in% c("REFERENCE",a[2],"logF","p","obs")))
 x <- as.numeric(a[take]); y <- as.numeric(b[take])
 err <- max(abs(x-y)/pmax(1,abs(y)))
 cat("N5_REFERENCE_GAP",a[2],max(abs(x-y)),err,"\n");stopifnot(err<1e-7)
}
nonquad <- rows("numericNonquad","run.log","N5NONQUAD")[[2]]
v <- as.numeric(nonquad[c(4,6:10)])
for(s in rows("denseTruth2","run.log","ARBITRARY")){
 err <- max(abs(as.numeric(s[3:8])-v)/pmax(1,abs(v)))
 cat("N5_NONQUAD_GAP",s[2],err,"\n"); if(s[2]!="A")stopifnot(err<1e-7)
}
kn_run2_assert_guard()
