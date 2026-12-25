source("R/tests/kn_n8_dense_init.R")
d8_write(do.call(rbind,lapply(d8_cases(),function(a)
  do.call(rbind,lapply(d8_refs(a),"[[","out")))),"truth.tsv")
kn_run2_assert_guard()
