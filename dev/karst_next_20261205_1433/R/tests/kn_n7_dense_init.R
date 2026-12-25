# Synthetic N2 P0 only. No study tables, fit readers, site work or input arguments.
source("R/kn_boot_guard.R")
library(digest)
source("R/kn_split_guard.R")
source("R/kn_run2_lib.R")
source("R/kn_measures.R")
source("R/kn_n2_integrals.R")
stopifnot(!length(commandArgs(TRUE)))
tmp <- tempfile("P0_")
stopifnot(dir.create(tmp))
for(e in .KSG_TABLES) {
  d <- data.frame(split=c("development","dummy"),id=c("fixture_ok","fixture_reject"))
  names(d)[2] <- e[["id"]]
  write.table(d,file.path(tmp,e[["file"]]),sep="\t",row.names=FALSE,quote=FALSE)
}
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),
                 allowed=c(KN_ALLOWED,tmp),strict=TRUE)
kn_split_guard_start(tables_dir=tmp)
kn_run2_assert_guard()
options(digits=12,width=220)
source("R/kn_n4_dense_model.R")
source("R/kn_n4_dense_sampler.R")
source("R/kn_n5_dense_model.R")
source("R/kn_n6_dense_model.R")
source("R/kn_n6_dense_moves.R")
source("R/kn_n7_dense_model.R")
cat("N7 synthetic dense gpt-6.3-astra high",R.version.string,"\n")
options(warn=2)
