# p02c: does a larger patchiness sample (M = 400 neighbourhoods instead of 150)
# lower the controls' 95th percentile and raise the pass rate of Q1?
# Same landscapes as p02 (base seeds 160001-160015), radius 2 and 4 only.
#   Rscript landscape/proto/p02c_patchiness_size.R     (cwd: the karst repository)
# Writes landscape/proto/out/p02c_patchiness_size.tsv
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
k0 <- rep(2L, 22L); lo <- rep(1L, 22L); hi <- rep(8L, 22L)
base <- list(gate = "softmax", eta = KN$eta, amp_sd = KN$amp_sd, c = 1)
conds <- list(patchy_J3_p2_gradual = utils::modifyList(base, list(J = 3L, patch = 2L, boundary = "gradual")),
              patchy_J3_p4_gradual = utils::modifyList(base, list(J = 3L, patch = 4L, boundary = "gradual")),
              patchy_J3_p4_sharp = utils::modifyList(base, list(J = 3L, patch = 4L, boundary = "sharp")),
              patchy_J2_p4_gradual = utils::modifyList(base, list(J = 2L, patch = 4L, boundary = "gradual")),
              global_J3 = utils::modifyList(base, list(J = 3L, gate = "global")))
rows <- list()
one <- function(cond, S, fit, lo, hi) for (M in c(150L, 400L)) for (r in c(2L, 4L)) {
  kn_set_seed(paste("proto|p02c", cond, S, M, r, sep = "|"))
  p <- kn_patchiness(fit, k0, lo, hi, r, M = M, m = 4L, W = 16L)
  rows[[length(rows) + 1L]] <<- data.frame(condition = cond, S = S, M = M, r = r, vb = p[["v_between"]], share = p[["share"]])
}
for (w in KN$grf_levels) for (i in 1:15) {
  S <- 160000L + i
  x <- rv_landscape_grf(kn_seed(paste("proto|p02|control", w, S, sep = "|")), w)
  one(sprintf("control_G%s", w), S, function(K) kn_grf(K, x$centroids, x$lambda), lo, hi)
}
for (cond in names(conds)) for (i in 1:15) {
  S <- 160000L + i
  mx <- kn_mix_new(conds[[cond]], S)
  one(cond, S, kn_mix_fit(mx), mx$lo, mx$hi)
}
tab <- do.call(rbind, rows)
ctrl <- tab[grepl("^control", tab$condition), ]
thr <- aggregate(vb ~ M + r, ctrl, function(v) quantile(v, 0.95, names = FALSE))
names(thr)[3] <- "control_q95"
res <- merge(tab[!grepl("^control", tab$condition), ], thr)
sm <- aggregate(cbind(pass = vb > control_q95, vb = vb) ~ condition + M + r, res, mean)
sm <- merge(sm, thr)
sm <- sm[order(sm$condition, sm$r, sm$M), ]
print(sm, digits = 3, row.names = FALSE)
write.table(format(sm, digits = 4), file.path(out, "p02c_patchiness_size.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
