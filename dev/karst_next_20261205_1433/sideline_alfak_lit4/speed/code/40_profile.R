# Rscript 40_profile.R PKG LIB LANDSCAPE RATE END [norec]   step table into out/prof_*.rds and one summary row into out/profile.tsv
a <- commandArgs(TRUE); source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/sideline_alfak_lit4/speed/code/lib.R")
end <- as.numeric(a[5]); days <- if (length(a) > 5) numeric(0) else RD[RD <= end]
seed <- c(r1 = 11L, lit1 = 953138459L, lit2 = 2039347608L, lit3 = 1369226890L, lit4 = 1509647552L)[[a[4]]]  # pilot pop_seed of base seed 160501
tm <- system.time(r <- run_sim(get_sim(a[1], a[2]), L[[a[3]]], BETA[[a[4]]], seed, days, end))
p <- as.data.frame(t(attr(r, "prof"))); names(p) <- c("step","clones","cells","divisions","err_divisions","net_size","new_clones","buckets","longest_bucket","t_keys","t_divide","t_apply","t_erase","t_thin","t_record")
saveRDS(p, file.path(D, "out", sprintf("prof_%s.rds", paste(a, collapse = "_"))))
row <- data.frame(pkg = a[1], lib = a[2], landscape = a[3], rate = a[4], end = end, n_rec = length(days), elapsed = tm[[3]], clone_steps = sum(p$clones), divisions = sum(p$divisions), err_div = sum(p$err_divisions),
  max_clones = max(p$clones), last_clones = tail(p$clones, 1), longest_bucket = max(p$longest_bucket, na.rm = TRUE), t(round(colSums(p[, 10:15]), 2)))
f <- file.path(D, "out/profile.tsv"); write.table(row, f, sep = "\t", quote = FALSE, row.names = FALSE, append = file.exists(f), col.names = !file.exists(f)); print(row, digits = 4)
if (length(days)) { q <- p[p$step %in% as.integer(round(days * 10)), c("step", "clones", "t_record")]; print(q, row.names = FALSE) }
