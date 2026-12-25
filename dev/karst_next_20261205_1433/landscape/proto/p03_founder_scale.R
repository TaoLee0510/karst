# p03: the founder rule's rejection rate and the matched-strength scale c on
# the 200 calibration draws (base seeds 160001-160200) of several mixture
# specifications. Truth only.
#
#   Rscript landscape/proto/p03_founder_scale.R     (cwd: the karst repository)
#
# Writes landscape/proto/out/p03_founder_scale.tsv (per specification) and
# p03_draws.tsv (per draw).
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
k0 <- rep(2L, 22L)
N <- 200L
sigma_ref <- rv_family_targets(n = 200L, wavelength = 0.8, seed = 20261201L)$one_step_sd
cat(sprintf("sigma_ref (GRF 0.8, n = 200, seed 20261201): %.17g\n", sigma_ref))

gl <- KN_GATE <- rbind(`2` = c(0.36, 0.51, 0.72), `3` = c(0.39, 0.55, 0.78), `4` = c(0.41, 0.59, 0.83),
                       `5` = c(0.43, 0.61, 0.87), `6` = c(0.45, 0.63, 0.90))
colnames(gl) <- c("2", "4", "8")
base <- list(gate = "softmax", eta = KN$eta, amp_sd = KN$amp_sd, c = 1)
specs <- list(
  patchy_J2_p4_gradual = utils::modifyList(base, list(J = 2L, tau = 0.3, lambda_g = gl["2", "4"])),
  patchy_J3_p4_gradual = utils::modifyList(base, list(J = 3L, tau = 0.3, lambda_g = gl["3", "4"])),
  patchy_J4_p4_gradual = utils::modifyList(base, list(J = 4L, tau = 0.3, lambda_g = gl["4", "4"])),
  patchy_J3_p4_sharp = utils::modifyList(base, list(J = 3L, tau = 0.1, lambda_g = gl["3", "4"])),
  patchy_J3_p2_gradual = utils::modifyList(base, list(J = 3L, tau = 0.3, lambda_g = gl["3", "2"])),
  global_J3 = utils::modifyList(base, list(J = 3L, gate = "global")),
  equal_J3_p4_gradual = utils::modifyList(base, list(J = 3L, tau = 0.3, lambda_g = gl["3", "4"], eta = 0, amp_sd = 0)))
# the variant with J drawn from 2..4 (probability 1/3 each): the gate wavelength follows the drawn J
draw_one <- function(name, S) {
  if (name == "patchy_Jdrawn_p4_gradual") {
    for (attempt in 0:(KN$max_attempts - 1L)) {
      kn_set_seed(paste("ls", S, attempt, "J", sep = "|"))
      J <- (2:4)[sample.int(3L, 1L)]
      spec <- utils::modifyList(base, list(J = J, tau = 0.3, lambda_g = gl[as.character(J), "4"]))
      mx <- kn_mix_draw(spec, S, attempt)
      dead <- kn_founder_dead_share(kn_mix_fit(mx), mx$k0, mx$lo, mx$hi)
      if (dead <= KN$reject_share) { mx$founder_dead_share <- dead; return(mx) }
    }
    stop("no accepted draw")
  }
  kn_mix_new(specs[[name]], S)
}
rows <- list()
for (name in c(names(specs), "patchy_Jdrawn_p4_gradual")) for (i in seq_len(N)) {
  S <- 160000L + i
  mx <- draw_one(name, S)
  rows[[length(rows) + 1L]] <- data.frame(spec = name, S = S, J = length(mx$comp), attempt = mx$attempt,
    dead_share = mx$founder_dead_share, founder_fitness = mx$f_founder, founder_sd = kn_founder_sd(kn_mix_fit(mx), k0),
    levels = paste(mx$comp_specs, collapse = ","), stringsAsFactors = FALSE)
}
draws <- do.call(rbind, rows)
d_out <- draws; d_out$founder_fitness <- sprintf("%.12g", d_out$founder_fitness); d_out$founder_sd <- sprintf("%.12g", d_out$founder_sd)
write.table(d_out, file.path(out, "p03_draws.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
tab <- do.call(rbind, lapply(split(draws, factor(draws$spec, levels = unique(draws$spec))), function(d)
  data.frame(spec = d$spec[1L], n = nrow(d), rejected_draws = sum(d$attempt), rejection_rate = sum(d$attempt) / (nrow(d) + sum(d$attempt)),
             max_attempt = max(d$attempt), dead_share_median = stats::median(d$dead_share), dead_share_q90 = stats::quantile(d$dead_share, 0.9, names = FALSE),
             founder_fitness_median = stats::median(d$founder_fitness), founder_sd_median = stats::median(d$founder_sd),
             founder_sd_q10 = stats::quantile(d$founder_sd, 0.1, names = FALSE), founder_sd_q90 = stats::quantile(d$founder_sd, 0.9, names = FALSE),
             c_matched = sigma_ref / stats::median(d$founder_sd))))
t_out <- tab; t_out$c_matched <- sprintf("%.12g", t_out$c_matched)
num <- vapply(t_out, is.double, logical(1)); t_out[num] <- lapply(t_out[num], function(v) signif(v, 4))
write.table(t_out, file.path(out, "p03_founder_scale.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(t_out, row.names = FALSE)
cat("p03 done\n")
