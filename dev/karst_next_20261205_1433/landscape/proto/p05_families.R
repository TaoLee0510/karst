# p05: components of the other families (A, E, D, P, T, K, S) and their
# same-family mixtures. Truth only. The existing constructors and the existing
# compiled evaluator (landscape_eval.cpp, copied to a temporary folder and
# compiled there) are used unchanged.
#
#   Rscript landscape/proto/p05_families.R [N_LANDSCAPES]     (cwd: the karst repository)
#
# Writes landscape/proto/out/p05_targets_4w.tsv, p05_levels.tsv (pure levels),
# p05_mixtures.tsv and p05_mixture_summary.tsv (the J = 2 mixture of each
# family's two levels, patch 4).
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
args <- commandArgs(trailingOnly = TRUE)
n_land <- if (length(args)) as.integer(args[[1L]]) else 10L
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
kn_load_eval()
k0 <- rep(2L, 22L)
fam_dir <- file.path(kn_repo(), "benchmark", "benchmark_rc", "Code", "expansion", "families")
params <- list(K = rv_read_family_params(file.path(fam_dir, "params", "nk.tsv")),
               S = rv_read_family_params(file.path(fam_dir, "params", "subunit.tsv")))
targets_4w <- do.call(rbind, lapply(c(0.2, 0.4, 0.8, 1.6), function(w) rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))
write.table(data.frame(lapply(targets_4w, function(v) if (is.double(v)) sprintf("%.17g", v) else v)),
            file.path(out, "p05_targets_4w.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(targets_4w, digits = 10)

levels <- c("A:3@0.8", "A:8@0.8", "A:3@1.6", "A:8@0.4", "E:10@0.8", "E:40@0.8", "D:weak@0.8", "D:strong@0.8",
            "P:near@0.8", "P:far@0.8", "T:4@0.8", "T:12@0.8", "K:k1", "K:k4", "S:disjoint", "S:shared")
bounds <- function(cp) list(lo = as.integer(pmax(1L, cp$min_cn, na.rm = TRUE)), hi = as.integer(pmin(8L, cp$max_cn, na.rm = TRUE)))

lev_rows <- list()
for (spec in levels) for (i in seq_len(n_land)) {
  S <- 160000L + i
  cp <- kn_component(spec, kn_seed(paste("proto|p05|level", spec, S, sep = "|")), 22L, targets_4w, params)
  b <- bounds(cp)
  f1 <- cp$fit(rbind(k0, rv_one_step(k0)))
  kn_set_seed(paste("proto|p05|levelpts", spec, S, sep = "|"))
  pts <- kn_omega(100L, 8L, k0, b$lo, b$hi)
  lr <- kn_local_rug(cp$fit, pts, b$lo, b$hi, keep_effects = TRUE)
  lev_rows[[length(lev_rows) + 1L]] <- data.frame(spec = spec, S = S, founder_fitness = f1[1L],
    founder_sd_44 = stats::sd(f1[-1L] - f1[1L]), lethal_monosomies = sum(b$lo > 1L),
    local_rug_median = stats::median(lr$s, na.rm = TRUE), local_rug_q10 = stats::quantile(lr$s, 0.1, na.rm = TRUE, names = FALSE),
    local_rug_q90 = stats::quantile(lr$s, 0.9, na.rm = TRUE, names = FALSE),
    share_zero_effect = mean(abs(lr$effects) <= 1e-12), share_f_le0_omega8 = mean(lr$f0 <= 0), stringsAsFactors = FALSE)
}
lev <- do.call(rbind, lev_rows)
lev_sum <- do.call(rbind, lapply(split(lev, factor(lev$spec, levels = levels)), function(d)
  data.frame(spec = d$spec[1L], n = nrow(d), founder_fitness = stats::median(d$founder_fitness),
             founder_sd_44 = stats::median(d$founder_sd_44), lethal_monosomies = stats::median(d$lethal_monosomies),
             local_rug_median = stats::median(d$local_rug_median), local_rug_q10 = stats::median(d$local_rug_q10),
             local_rug_q90 = stats::median(d$local_rug_q90), share_zero_effect = stats::median(d$share_zero_effect),
             share_f_le0_omega8 = stats::median(d$share_f_le0_omega8))))
num <- vapply(lev_sum, is.double, logical(1)); lev_sum[num] <- lapply(lev_sum[num], function(v) signif(v, 4))
write.table(lev_sum, file.path(out, "p05_levels.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(lev_sum, row.names = FALSE)

# Same-family mixtures: J = 2, the two existing levels, patch 4 (gate
# wavelength 0.51), sharp (tau 0.1) and gradual (tau 0.3), heights on.
pairs <- list(A = c("A:3@0.8", "A:8@0.8"), A_strength = c("A:3@1.6", "A:8@0.4"), E = c("E:10@0.8", "E:40@0.8"),
              D = c("D:weak@0.8", "D:strong@0.8"), P = c("P:near@0.8", "P:far@0.8"), T = c("T:4@0.8", "T:12@0.8"),
              K = c("K:k1", "K:k4"), S = c("S:disjoint", "S:shared"))
mix_rows <- list()
for (fam in names(pairs)) for (b in c("sharp", "gradual")) for (i in seq_len(n_land)) {
  S <- 160000L + i
  spec <- list(components = pairs[[fam]], gate = "softmax", lambda_g = 0.51, tau = c(sharp = 0.1, gradual = 0.3)[[b]],
               eta = KN$eta, amp_sd = KN$amp_sd, c = 1)
  mx <- tryCatch(kn_mix_new(spec, S, targets_4w = targets_4w, params = params), error = function(e) NULL)
  if (is.null(mx)) {
    mix_rows[[length(mix_rows) + 1L]] <- data.frame(family = fam, boundary = b, S = S, attempt = NA, dead_share = NA,
      founder_fitness = NA, founder_sd = NA, lethal_monosomies = NA, vb_r4 = NA, share_r4 = NA, kurtosis = NA,
      peaks_distinct = NA, peak_sd_distinct = NA, half_distance = NA)
    next
  }
  fit <- kn_mix_fit(mx)
  key <- function(m) paste("proto|p05|mix", fam, b, S, m, sep = "|")
  kn_set_seed(key("patch4")); p4 <- kn_patchiness(fit, k0, mx$lo, mx$hi, 4L, M = 100L, m = 4L, W = 16L, floor_s = 1e-6)
  kn_set_seed(key("tails")); t <- kn_tails(fit, k0, mx$lo, mx$hi, n = 100L, W = 16L)
  kn_set_seed(key("peaks")); pk <- kn_peaks(fit, k0, mx$lo, mx$hi, n = 60L, W = 16L, max_steps = 200L)
  kn_set_seed(key("agree")); a <- kn_agreement(mx, n = 200L)
  mix_rows[[length(mix_rows) + 1L]] <- data.frame(family = fam, boundary = b, S = S, attempt = mx$attempt,
    dead_share = mx$founder_dead_share, founder_fitness = fit(matrix(k0, nrow = 1L)), founder_sd = kn_founder_sd(fit, k0),
    lethal_monosomies = sum(mx$lo > 1L), vb_r4 = p4[["v_between"]], share_r4 = p4[["share"]], kurtosis = t[["kurtosis"]],
    peaks_distinct = pk$n_distinct, peak_sd_distinct = pk$peak_sd_distinct,
    half_distance = kn_half_distance(a$s, a$agree, a$chance))
  cat(fam, b, S, "\n")
}
mixt <- do.call(rbind, mix_rows)
numc <- vapply(mixt, is.double, logical(1)); mixt_out <- mixt; mixt_out[numc] <- lapply(mixt_out[numc], function(v) signif(v, 5))
write.table(mixt_out, file.path(out, "p05_mixtures.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
med <- function(v) stats::median(v, na.rm = TRUE)
ms <- do.call(rbind, lapply(split(mixt, list(mixt$family, mixt$boundary), drop = TRUE), function(d)
  data.frame(family = d$family[1L], boundary = d$boundary[1L], n = nrow(d), failed = sum(is.na(d$attempt)),
             rejected_draws = sum(d$attempt, na.rm = TRUE), dead_share = med(d$dead_share), founder_sd = med(d$founder_sd),
             lethal_monosomies = med(d$lethal_monosomies), vb_r4 = med(d$vb_r4), share_r4 = med(d$share_r4),
             kurtosis = med(d$kurtosis), peaks_distinct = med(d$peaks_distinct), peak_sd_distinct = med(d$peak_sd_distinct),
             half_distance = med(d$half_distance))))
numc <- vapply(ms, is.double, logical(1)); ms[numc] <- lapply(ms[numc], function(v) signif(v, 4))
write.table(ms, file.path(out, "p05_mixture_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(ms, row.names = FALSE)
cat("p05 done\n")
