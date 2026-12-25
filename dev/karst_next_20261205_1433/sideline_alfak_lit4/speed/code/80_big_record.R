# Unpatched (instrumented): time of one snapshot against the number of clones; N-flat lit4, pilot seed. Rscript 80_big_record.R LIB STEP...
a <- commandArgs(TRUE); source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/sideline_alfak_lit4/speed/code/lib.R")
for (s in as.integer(a[-1])) for (k in c("kprof", "kprofA")) {
  r <- run_sim(get_sim(k, a[1]), L[["N-flat"]], 0.01, 1509647552L, numeric(0), s / 10, rec = s); t <- attr(r, "prof")[15, s]; n <- length(r[[paste0("s", s)]])
  cat(sprintf("%s\t%s\t%d\t%d\t%.3f\t%.3g\n", k, a[1], s, n, t, t / n^2)); flush.console() }
