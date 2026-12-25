# K2 (PLAN.md 7.4): the C++ fitness equals the independent R reference (abs <= 1e-12) on 10,000
# karyotypes for every kind of mixture and driver event; plus the worked examples of
# DEFINITION.md section 12 (K2_examples.R).
#   Part B here: C3's reference landscape/ref/kn_ref.R, run in its own process (K2_ref_run.R).
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/landscape/checks/common.R")
source(file.path(KN_STUDY, "landscape", "checks", "K2_conditions.R"))
conds <- k2_conditions()
g <- function(x, d) if (is.null(x)) d else x
mine_spec <- function(cond) {
  s <- cond$spec
  kn_spec_mixture(components = s[["components"]], J = s[["J"]], J_set = s[["J_set"]], continuous = isTRUE(s[["continuous"]]),
                  gate = g(s[["gate"]], "softmax"), patch = g(s[["patch"]], 4), tau = s[["tau"]], amplitudes = g(s[["amp"]], TRUE),
                  eta = g(s[["eta"]], 0.5), scale = g(s[["c"]], 1))
}
mine_background <- function(bg, S) if (bg == "control_grf08") kn_control_grf(S, 0.8) else
  kn_landscape(kn_spec_mixture(J = 3, patch = 4, boundary = "gradual"), S)
mine_object <- function(cond) {
  if (cond$kind == "M") return(kn_landscape(mine_spec(cond), cond$S))
  bg <- mine_background(cond$background, cond$S)
  kinds <- if (cond$driver_kind == "isolated") character(0) else rep(cond$driver_kind, cond$E)
  kn_driver(bg, cond$S, kinds = kinds, effect = cond$m, iso = cond$driver_kind == "isolated")
}
walk <- function(n, seed, max_steps = 16L) {
  set.seed(seed)
  K <- matrix(2L, n, 22L)
  t <- sample.int(max_steps + 1L, n, replace = TRUE) - 1L
  for (s in seq_len(max_steps)) {
    act <- which(t >= s)
    chr <- sample.int(22L, length(act), replace = TRUE)
    new <- K[cbind(act, chr)] + sample(c(-1L, 1L), length(act), replace = TRUE)
    new[new < 1L | new > 8L] <- K[cbind(act, chr)][new < 1L | new > 8L] + 0L   # stay
    K[cbind(act, chr)] <- new
  }
  K
}
objs <- list(); inputs <- list(conditions = conds, K = list())
for (cond in conds) {
  obj <- mine_object(cond)
  n <- if (cond$kind == "V" && cond$driver_kind == "isolated") 50000L else 10000L
  K <- walk(n, kn_seed(paste0("k2|", cond$id)))
  if (cond$kind == "V" && length(obj$drv_chr)) {   # make the favoured states occur often
    pick <- sample.int(n, n %/% 3L)
    for (e in seq_along(obj$drv_chr)) K[pick, obj$drv_chr[e]] <- 2L + obj$drv_dir[e]
  }
  objs[[cond$id]] <- obj
  inputs$K[[cond$id]] <- K
}
saveRDS(inputs, file.path(KN_OUT, "K2_inputs.rds"))
system2("Rscript", file.path(KN_STUDY, "landscape", "checks", "K2_ref_run.R"), stdout = file.path(KN_OUT, "K2_ref_run.log"), stderr = file.path(KN_OUT, "K2_ref_run.log"))
ref <- readRDS(file.path(KN_OUT, "K2_ref.rds"))
rows <- list()
for (cond in conds) {
  id <- cond$id; K <- inputs$K[[id]]
  f <- rv_fitness(objs[[id]], K, 0L)
  r <- ref[[id]]
  if (!is.null(r$error)) { kn_check(paste("K2 B", id), FALSE, paste("reference error:", r$error)); next }
  d <- max(abs(f - r$f))
  att <- if (cond$kind == "M") objs[[id]]$attempt else NA
  same_att <- if (cond$kind == "M" && !is.null(r$attempt)) identical(as.integer(att), as.integer(r$attempt)) else TRUE
  kn_check(paste("K2 B", id), d <= 1e-12 && same_att, sprintf("%d karyotypes, max |C++ - reference| = %.3g, attempt %s", nrow(K), d, format(att)))
  rows[[id]] <- data.frame(id = id, n = nrow(K), max_abs_diff = d, attempt = att)
}
utils::write.table(do.call(rbind, rows), file.path(KN_OUT, "K2_partB.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
saveRDS(kn_results, file.path(KN_OUT, "K2_partB_results.rds"))
kn_write_results("K2_partB")
