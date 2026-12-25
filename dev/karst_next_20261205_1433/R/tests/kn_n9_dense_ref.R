source("R/tests/kn_n9_dense_init.R")
d8_write(do.call(rbind,lapply(d9_cases(),function(a)
  do.call(rbind,Map(function(t,r)d8_export(a,t,r),d9_times,d9_refs(a))))),"truth.tsv")
kn_run2_assert_guard()
