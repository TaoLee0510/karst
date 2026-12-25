source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
kn_run2_assert_guard()
options(digits=11,width=200)
cat("T10 cost and collapse diagnostic only. Four nested doses, no certification.\n")
for(p in c(3L,8L,18L,22L)){
  tab<-r_tab(p,knots=2049L)
  cat("LABEL",p,tab$n,tab$checked,tab$max_error,"\n")
  stopifnot(tab$max_error<1e-7)
  order<-c(112,172,234,476)[match(p,c(3L,8L,18L,22L))]
  rule<-list(r_rule(order),r_rule(order+48L))
  for(k in c("control","B1")){
    b<-r_sparse_fit(p,k)
    id<-r_T10_check(b)
    r_overview(b,id,list(tab,tab),rule,extended=TRUE)
  }
}
cat("T10 price diagnostics complete\n")
