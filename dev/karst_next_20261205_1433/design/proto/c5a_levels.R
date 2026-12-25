# C5a prototype: do the component levels chosen in design/DESIGN.md section 2
# work with the definition? Truth only (landscapes drawn and evaluated; no
# population, no fit, no real data). Calibration seeds 160001-160010 only
# (never a design landscape). Uses C1's prototype library and the existing
# constructors, unchanged.
#
#   Rscript design/proto/c5a_levels.R      (cwd: the study folder)
#
# Writes design/proto/out/c5a_levels.tsv    pure levels: founder one-step SD, local ruggedness,
#                                           share of points within 8 steps with f <= 0
#        design/proto/out/c5a_mixtures.tsv  mixtures (M-F at two strengths, M-X pairs): attempts
#                                           used by the reject rule, share of the founder's
#                                           neighbours with f <= 0, founder one-step SD
STUDY <- normalizePath(getwd())
source(file.path(STUDY, "R", "kn_guard.R"))
kn_guard_install(sealed = file.path(STUDY, "isolation", "SEALED.tsv"),
                 allowed = c(STUDY, file.path(dirname(dirname(STUDY)), "benchmark", "benchmark_rc", "Code")))
source(file.path("landscape", "proto", "kn_proto_lib.R"))
out <- file.path("design", "proto", "out")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
kn_load_eval()
k0 <- rep(2L, 22L)
fam_dir <- file.path(kn_repo(), "benchmark", "benchmark_rc", "Code", "expansion", "families")
params <- list(K = rv_read_family_params(file.path(fam_dir, "params", "nk.tsv")),
               S = rv_read_family_params(file.path(fam_dir, "params", "subunit.tsv")))
targets_4w <- do.call(rbind, lapply(c(0.2, 0.4, 0.8, 1.6), function(w) rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))
seeds <- 160001:160010
bounds <- function(cp) list(lo = as.integer(pmax(1L, cp$min_cn, na.rm = TRUE)), hi = as.integer(pmin(8L, cp$max_cn, na.rm = TRUE)))
med <- function(v) stats::median(v, na.rm = TRUE)

# ---- pure levels -----------------------------------------------------------------
levels <- c("A:3@1.6", "A:8@0.4", "E:10@1.6", "E:40@0.4", "P:near@1.6", "P:far@0.4", "T:4@1.6", "T:12@0.4",
            "D:weak@0.8", "D:strong@0.8", "K:k1", "K:k4", "S:disjoint", "S:shared", "G:0.4")
lev <- do.call(rbind, lapply(levels, function(spec) do.call(rbind, lapply(seeds, function(S) {
  cp <- kn_component(spec, kn_seed(paste("proto|c5a|level", spec, S, sep = "|")), 22L, targets_4w, params)
  b <- bounds(cp)
  f1 <- cp$fit(rbind(k0, rv_one_step(k0)))
  kn_set_seed(paste("proto|c5a|levelpts", spec, S, sep = "|"))
  pts <- kn_omega(100L, 8L, k0, b$lo, b$hi)
  lr <- kn_local_rug(cp$fit, pts, b$lo, b$hi, keep_effects = TRUE)
  nb <- kn_neighbours(matrix(k0, nrow = 1L), b$lo, b$hi)
  data.frame(spec = spec, S = S, founder_fitness = f1[1L], founder_sd_44 = stats::sd(f1[-1L] - f1[1L]),
             founder_dead_share = mean(cp$fit(nb$K) <= 0), local_rug_median = med(lr$s),
             share_f_le0_omega8 = mean(lr$f0 <= 0), max_f_omega8 = max(lr$f0))
}))))
lev_sum <- do.call(rbind, lapply(split(lev, factor(lev$spec, levels = levels)), function(d)
  data.frame(spec = d$spec[1L], n = nrow(d), founder_fitness = med(d$founder_fitness), founder_sd_44 = med(d$founder_sd_44),
             founder_dead_share_max = max(d$founder_dead_share), local_rug_median = med(d$local_rug_median),
             share_f_le0_omega8 = med(d$share_f_le0_omega8), max_f_omega8 = max(d$max_f_omega8))))
num <- vapply(lev_sum, is.double, logical(1)); lev_sum[num] <- lapply(lev_sum[num], function(v) signif(v, 4))
utils::write.table(lev_sum, file.path(out, "c5a_levels.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(lev_sum, row.names = FALSE)

# ---- mixtures -----------------------------------------------------------------------
pairs <- list("MF-A" = c("A:3@1.6", "A:8@0.4"), "MF-E" = c("E:10@1.6", "E:40@0.4"), "MF-P" = c("P:near@1.6", "P:far@0.4"),
              "MF-T" = c("T:4@1.6", "T:12@0.4"), "MF-D" = c("D:weak@0.8", "D:strong@0.8"), "MF-K" = c("K:k1", "K:k4"),
              "MF-S" = c("S:disjoint", "S:shared"),
              "MX-GT" = c("G:0.4", "T:12@0.4"), "MX-GK" = c("G:0.4", "K:k4"), "MX-GS" = c("G:0.4", "S:shared"),
              "MX-TK" = c("T:12@0.4", "K:k4"), "MX-TS" = c("T:12@0.4", "S:shared"), "MX-KS" = c("K:k4", "S:shared"))
mix <- do.call(rbind, lapply(names(pairs), function(id) do.call(rbind, lapply(c("gradual", "sharp"), function(b) {
  if (grepl("^MX", id) && b == "sharp") return(NULL)
  do.call(rbind, lapply(seeds, function(S) {
    spec <- list(components = pairs[[id]], gate = "softmax", lambda_g = 0.51, tau = c(sharp = 0.1, gradual = 0.3)[[b]],
                 eta = KN$eta, amp_sd = KN$amp_sd, c = 1)
    mx <- tryCatch(kn_mix_new(spec, S, targets_4w = targets_4w, params = params), error = function(e) NULL)
    if (is.null(mx)) return(data.frame(id = id, boundary = b, S = S, attempt = NA, dead_share = NA, founder_fitness = NA,
                                       founder_sd = NA, lethal_monosomies = NA, share_f_le0_omega8 = NA))
    fit <- kn_mix_fit(mx)
    kn_set_seed(paste("proto|c5a|mixpts", id, b, S, sep = "|"))
    pts <- kn_omega(100L, 8L, k0, mx$lo, mx$hi)
    data.frame(id = id, boundary = b, S = S, attempt = mx$attempt, dead_share = mx$founder_dead_share,
               founder_fitness = fit(matrix(k0, nrow = 1L)), founder_sd = kn_founder_sd(fit, k0),
               lethal_monosomies = sum(mx$lo > 1L), share_f_le0_omega8 = mean(fit(pts) <= 0))
  }))
}))))
ms <- do.call(rbind, lapply(split(mix, list(mix$id, mix$boundary), drop = TRUE), function(d)
  data.frame(id = d$id[1L], boundary = d$boundary[1L], components = paste(pairs[[d$id[1L]]], collapse = " + "), n = nrow(d),
             failed = sum(is.na(d$attempt)), rejected_draws = sum(d$attempt, na.rm = TRUE), max_attempt = max(d$attempt, na.rm = TRUE),
             dead_share_max = max(d$dead_share, na.rm = TRUE), founder_sd = med(d$founder_sd),
             lethal_monosomies = med(d$lethal_monosomies), share_f_le0_omega8 = med(d$share_f_le0_omega8))))
ms <- ms[order(match(ms$id, names(pairs)), ms$boundary), ]
num <- vapply(ms, is.double, logical(1)); ms[num] <- lapply(ms[num], function(v) signif(v, 4))
utils::write.table(ms, file.path(out, "c5a_mixtures.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(ms, row.names = FALSE)
cat("c5a_levels done\n")
