# The entry script installs the strict guard first. Only deterministic, in-memory
# toy counts enter these tests. Both libraries are checked in separate sessions.
argv <- commandArgs(TRUE)
task <- match.arg(argv[1],c("scalar","fit","oracle","off","warning","old_active","new_active","controls","historical","c2"))
out <- normalizePath(argv[2],mustWork=TRUE)
stopifnot(startsWith(out,paste0(normalizePath("log"),"/")),length(argv)==3L,grepl("^[a-f0-9]{64}$",argv[3]))
oracle <- identical(task,"oracle")
old_active <- task=="old_active"
r1 <- !oracle && !old_active
current <- if(oracle) "lib_d2_oracle" else if(old_active) "lib_d2d_l1" else "lib_d2d_l1r1"
platform <- Sys.info()[["sysname"]]
lib <- switch(platform, Darwin=file.path("build",if(oracle)"d2" else "d2d",current),
              Linux=current,stop("Unsupported validation platform"))
if(platform=="Linux") stopifnot(identical(normalizePath("."),
  "/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_main"))
stopifnot(identical(normalizePath(lib,mustWork=TRUE),file.path(normalizePath("."),lib)))
.libPaths(c(normalizePath(lib),.libPaths()))
library(karst,lib.loc=lib)
library(TMB)
library(Matrix)
library(digest)
source("R/kn_d2_lib.R")
source("R/kn_d2_oracle.R")
source("R/kn_measures.R")
source("R/copied/multimode/mm_engine.R")
source("R/kn_d5_modes.R")
source("R/tests/ol1d_validation/reference.R")
source("R/kn_run2_lib.R")
source("R/kn_run2_truth_lib.R")
source("R/kn_e2_lib.R")
source("R/kn_e2_fit.R")
source("R/kn_d2_fit.R")
source("R/tests/ol1d_validation/toy.R")
source("R/tests/ol1d_validation_R1/fit_math.R")
source("R/kn_split_guard.R")
kn_split_guard_start()
stopifnot(kn_split_guard_active())
if(task!="scalar") invisible(list2env(toy_fixture(),envir=globalenv()))
ns <- asNamespace("karst")
pkg <- utils::packageDescription("karst",lib.loc=lib)
record <- read.delim(file.path(lib,if(oracle)"D2_BUILD.tsv" else "D2D_BUILD.tsv"),
                     colClasses="character",stringsAsFactors=FALSE)
stopifnot(identical(names(record),c("item","value")),!anyNA(record),
          !anyDuplicated(record$item),!anyDuplicated(names(pkg)))
d2_order <- "2d3aa918d6b4972e16c956b606f3c27426cd4b483c4e806c5aec733e5a18e6ef"
expected <- c(build=if(oracle)"oracle" else if(r1)"l1r1" else "l1",
   export_tree_sha256="2b3d1371e9a4292a59102a2df47f545cff08c0db2e2329e9611058c80960e3b9",
   source_tree_sha256=if(oracle)"95125a52e1496922ae3808c609efad8951d5824e5ef97b0b4cabdc2a729781ec" else if(r1)
      "e777f9ac3290f6bbd7147bd4b6c5536bef826a958d5e779c761cc03b3c044d11" else
      "092925cb11a49a4eed4585ed07c024dcd671abb7c38e8fea6721b8ae03dd97f6",
   order_sha256=if(oracle)d2_order else if(r1)
      "9ebc24f67f3613768f41807eb1a2cf56386277b3eddfe22f92b26be733baa7b4" else
      "c6470029f549f676e0bba12ad7907642292d7f313138840f1fb7245b0021ddc3")
fields <- c("Build","ExportTreeSha256","SourceTreeSha256","OrderSha256")
if(!oracle) {
  expected <- c(expected,d2_order_sha256=d2_order)
  fields <- c(fields,"D2OrderSha256")
}
fields <- paste0(if(oracle)"KnD2" else "KnD2d",fields)
record_value <- setNames(record$value,record$item)
hash <- kn_d2_build_sha256()
pkgdir <- file.path(lib,"karst")
component_hash <- vapply(KD2$build_files,function(x)
  digest(file=file.path(pkgdir,x),algo="sha256"),"")
stopifnot(identical(unname(record_value[names(expected)]),unname(expected)),
          identical(vapply(fields,function(x)pkg[[x,exact=TRUE]],"",USE.NAMES=FALSE),unname(expected)),
          identical(pkg[["Version",exact=TRUE]],"1.1.4"),
          identical(unname(record_value[paste0("file_sha256:",KD2$build_files)]),unname(component_hash)),
          identical(normalizePath(getLoadedDLLs()[["karst"]][["path"]]),
                    file.path(normalizePath(lib),"karst/libs/karst.so")),
          identical(unname(record_value["build_sha256"]),hash),
          identical(as.character(getRversion()),"4.4.2"))
expected_build <- if(r1)argv[3] else if(oracle && platform=="Darwin")
  "fb7fc7f05abfcd8ea4e750c058130d1f60f31f59fafa2e62e81b8c775014dbbf" else if(oracle)
  "60a7f35f1f04be466a03c39cd57f9fa80653a081dd1b13af4f5342f7da100738" else if(platform=="Darwin")
  "466f2164aa28a7d5a000f3cb91be119af680a5fa6f17aa48b3b6105efeeaca39" else
  "13ac85b7cb5cfa2b06601ddeca1f8a40b7a8a86bde9bb3dd28a4383b4986223a"
stopifnot(identical(hash,expected_build))
cat("Actual DLL",component_hash[["libs/karst.so"]],"\n")
cat("Verified",normalizePath(lib),"build",hash,"\n")
print(sessionInfo())
save_table <- function(x,name) {
  path <- file.path(out,paste0(name,".tsv"))
  stopifnot(!file.exists(path))
  write.table(x,path,sep="\t",quote=FALSE,row.names=FALSE,na="NA")
}
options(digits=17)
