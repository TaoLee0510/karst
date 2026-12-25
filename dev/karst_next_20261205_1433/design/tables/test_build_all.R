# Builds the landscape of every condition at one calibration seed and evaluates it (a test of kn_build_landscape).
#   RVSIM_LIB=... Rscript design/tables/test_build_all.R [SEED]
source(file.path(normalizePath("."), "R", "kn_task_common.R"))
S <- as.integer(commandArgs(TRUE)[1]); if (is.na(S)) S <- 160501L
cond <- utils::read.delim(file.path(KN_STUDY, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE, colClasses = c(scale_value = "character"))
k0 <- rep(2L, 22); k <- rbind(k0, rv_one_step(k0)[1:5, ])
res <- do.call(rbind, lapply(seq_len(nrow(cond)), function(i) {
  x <- kn_build_landscape(cond[i, ], S, cond)
  f <- rv_fitness(x, k, 0L); info <- kn_landscape_info(x)
  data.frame(condition_id = cond$condition_id[i], family = info$family, attempt = info$attempt, f_founder = f[1], f_range = diff(range(f)),
             ok = is.finite(f[1]) && all(is.finite(f)), stringsAsFactors = FALSE)
}))
print(res, digits = 4)
cat(sprintf("%d of %d conditions built and evaluated\n", sum(res$ok), nrow(res)))
stopifnot(all(res$ok))
