# Step 05.3-05.4 (RED): same-population forks at the first common dilution of one origin.
#   Rscript scripts/s05_fork.R TASK_FILE ID          (task columns: set, traj_id)
# For K and N: the integer state of FB seed 1 after growth and before the first scheduled
# dilution (dump), copied for every branch.
# Instant sampling, 200 replicates each (seeds 2000001 + i):
#   binomial    each type kept with Binomial(n_i, r) (the native rule)
#   lowvar      systematic retention, canonical label order, one U
#   hyper_m     given the binomial replicate's survivor total m: multivariate hypergeometric draw of m cells
#   lowvar_m    systematic retention of m n_i / T (the same total m)
# per replicate: TV to the pre-dilution composition, |major frequency error| (majors: pre-dilution
# frequency >= 0.01), types lost by expected survivors r n_i (< 1, 1-10, > 10) against the binomial
# expectation sum (1 - r)^n_i, survivor total and its deviation from r T.
# Continuation, 20 paired seeds (3000001 + k): from each branch state (binomial rep k, lowvar rep k,
# no dilution) the native kernel without dilution for L = min(10, next scheduled event - step - 1)
# steps; frequencies at the end, TV between branches and to the no-dilution branch.
# Output RUN_RESULTS/bottleneck/forks/<set>/<id>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_kernels()
cfg <- jsonlite::fromJSON(file.path(run_code, "manifest", "config.json"))
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
out_file <- file.path(run_results, "bottleneck", "forks", task$set, paste0(task$traj_id, ".rds"))
if (file.exists(out_file)) quit(save = "no")
z <- readRDS(file.path(run_results, "inventory", "frozen", task$set, paste0(task$traj_id, ".rds")))
d <- readRDS(file.path(run_results, "predictions", "det", task$set, paste0(task$traj_id, ".rds")))
a <- cfg$abm; E <- z$E
if (!nrow(d$schedule)) { run_save_rds(list(status = "no_scheduled_event"), out_file); quit(save = "no") }
s1 <- d$schedule$step[1]; r <- d$schedule$r[1]
nxt <- if (nrow(d$schedule) > 1) d$schedule$step[2] else Inf
L <- as.integer(min(10, nxt - s1 - 1, max(d$record_steps) - s1))
tv <- function(p, q) { k <- union(names(p), names(q)); a1 <- p[k]; b1 <- q[k]; a1[is.na(a1)] <- 0; b1[is.na(b1)] <- 0; sum(abs(a1 - b1)) / 2 }
lowvar <- function(n, frac, U) { o <- order(names(n), method = "radix"); cum <- cumsum(frac * as.numeric(n[o]))
  s <- floor(cum + U) - c(floor(U), floor(cum + U)[-length(cum)]); out <- stats::setNames(s, names(n)[o]); out[out > 0] }
hyper <- function(n, m) { left <- sum(n); need <- m; out <- numeric(length(n))
  for (i in seq_along(n)) { if (need <= 0) break; left <- left - n[i]; out[i] <- stats::rhyper(1, n[i], left, need); need <- need - out[i] }
  stats::setNames(out, names(n))[out > 0] }
res <- list()
for (me in c("K", "N")) {
  f <- file.path(run_results, "predictions", "FB", task$set, task$traj_id, me, "seed_01.rds")
  if (!file.exists(f)) next
  pr <- readRDS(f); st <- pr$dump
  if (is.null(st) || !length(st$counts) || st$step != s1) { res[[me]] <- list(status = "no_dump"); next }
  n <- st$counts[st$counts > 0]; Ttot <- sum(n); pre <- n / Ttot; maj <- names(pre)[pre >= 0.01]
  ex <- r * n; bin <- cut(ex, c(-Inf, 1, 10, Inf), labels = c("lt1", "1_10", "gt10"), right = FALSE)
  measure <- function(post, strat, rep) { q <- post / sum(post); lost <- !(names(n) %in% names(post))
    data.frame(method = me, strategy = strat, rep = rep, total = sum(post), dev_from_rT = sum(post) - r * Ttot, tv_to_pre = tv(q, pre),
               major_abs_err = if (length(maj)) mean(abs(ifelse(is.na(q[maj]), 0, q[maj]) - pre[maj])) else NA,
               lost_lt1 = sum(lost & bin == "lt1"), lost_1_10 = sum(lost & bin == "1_10"), lost_gt10 = sum(lost & bin == "gt10")) }
  inst <- list(); states <- list(binomial = list(), lowvar = list())
  for (i in 1:cfg$seeds$fork_instant_replicates) {
    set.seed(cfg$seeds$fork_instant_first + i)
    b <- stats::rbinom(length(n), n, r); names(b) <- names(n); b <- b[b > 0]
    U <- stats::runif(1); lv <- lowvar(n, r, U)
    m <- sum(b); hm <- hyper(n, m); lm <- lowvar(n, m / Ttot, stats::runif(1))
    inst[[length(inst) + 1L]] <- rbind(measure(b, "binomial", i), measure(lv, "lowvar", i), measure(hm, "hyper_m", i), measure(lm, "lowvar_m", i))
    if (i <= cfg$seeds$fork_continue_replicates) { states$binomial[[i]] <- b; states$lowvar[[i]] <- lv }
  }
  IN <- do.call(rbind, inst)
  expected_lost <- c(lt1 = sum((1 - r)^n[bin == "lt1"]), `1_10` = sum((1 - r)^n[bin == "1_10"]), gt10 = sum((1 - r)^n[bin == "gt10"]))
  types <- table(bin)
  # continuation
  fmap <- stats::setNames(as.list(if (me == "K") z$rates_K else rep(z$N_const, length(E))), E)
  cont <- list(); fin <- list()
  if (L >= 1) for (k in 1:cfg$seeds$fork_continue_replicates) {
    sd <- as.integer(cfg$seeds$fork_continue_first + k)
    for (br in c("binomial", "lowvar", "none")) {
      init <- if (br == "none") n else states[[br]][[k]]
      o <- fp_run_abm(as.list(init), fmap, a$beta, a$dt, L, a$max_pop, a$cull, L, sd, matrix(numeric(0), 0, 0), NA_real_,
                      2L, integer(0), numeric(0), 0L, 0L, TRUE, -1L, cfg$tech_cap)
      v <- o$records[[as.character(L)]]
      fin[[br]][[k]] <- if (length(v) && sum(v) > 0) v / sum(v) else numeric(0)
    }
    cont[[k]] <- data.frame(method = me, k = k, L_steps = L, tv_binomial_lowvar = tv(fin$binomial[[k]], fin$lowvar[[k]]),
                            tv_binomial_none = tv(fin$binomial[[k]], fin$none[[k]]), tv_lowvar_none = tv(fin$lowvar[[k]], fin$none[[k]]))
  }
  mixtv <- NA
  if (L >= 1) { mix <- function(lst) { k <- unique(unlist(lapply(lst, names))); acc <- stats::setNames(numeric(length(k)), k)
    for (v in lst) acc[names(v)] <- acc[names(v)] + v; acc / length(lst) }
    mixtv <- c(binomial_vs_lowvar = tv(mix(fin$binomial), mix(fin$lowvar)), binomial_vs_none = tv(mix(fin$binomial), mix(fin$none)),
               lowvar_vs_none = tv(mix(fin$lowvar), mix(fin$none))) }
  res[[me]] <- list(status = "ok", step = s1, r = r, total_pre = Ttot, types_pre = length(n), majors = length(maj), L_steps = L,
                    types_by_bin = types, expected_lost_binomial = expected_lost, instant = IN,
                    continuation = if (length(cont)) do.call(rbind, cont) else NULL, continuation_mixture_tv = mixtv)
}
run_save_rds(list(status = "ok", set = task$set, traj_id = task$traj_id, forks = res, peak_mb = peak_rss_mb()), out_file)
cat(task$traj_id, "fork step", s1, "r", r, "\n")
