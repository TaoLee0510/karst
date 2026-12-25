source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=16, width=200)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
C <- n3_build(3L, "control")
roots <- n3_discover(C, C$a)
stopifnot(length(roots) == 1L)
Q <- list(n3_kernel(C, roots[[1L]]))
draw <- n3_draw(Q, 1, 3072, 1175969602, TRUE)
b <- C$b
x <- b$X
x[b$u[-C$it]] <- draw$X[,219]
t <- b$S$rb$tmb_data
rep0 <- b$env$report(x)
# Native dynamics supply the log intensities. Independent arithmetic below
# uses raw MPFR rates, which retain values outside IEEE double range.
verify_level <- function(bits) {
  M <- function(a) Rmpfr::mpfr(as.numeric(a), bits)
  half_log_2pi <- log(2 * Rmpfr::Const("pi", bits))/2
  gaussian <- function(x, mu, sd) {
    if (!length(x)) return(M(0))
    -sum(half_log_2pi + log(sd) + ((x-mu)/sd)^2/2)
  }
  eta <- M(x[names(x) == "zeta"])
  y0 <- M(t$y0)
  y1 <- M(t$y1)
  N <- sum(y1)
  rate <- exp(M(rep0$log_intensity1))
  total <- sum(rate)
  # Integrate the final count rates against the log-depth measure.
  norm <- N/total
  centered <- rate*norm
  cond <- sum(y1*log(centered) - centered - lgamma(y1+1))
  depth <- N*log(N)-N-lgamma(N)
  log_count <- cond-depth+sum(y0*eta-exp(eta)-lgamma(y0+1))
  group <- t$coef_group
  beta <- M(x[names(x)=="coef"])
  scales <- M(x[b$z])
  fixed <- log(M(.01))
  sigma <- c(M(t$intercept_sd), exp(scales[1:2]), exp(fixed), M(t$shell_sd))
  mean <- M(ifelse(group==0,t$intercept_mean,0))
  prior <- gaussian(beta, mean, sigma[group+1L]) +
    gaussian(c(scales, fixed), fixed, M(1.5))
  trend <- lapply(seq_len(nrow(t$design)), function(i)
    sum(M(as.numeric(t$design[i,]))*beta))
  residual <- M(x[names(x)=="g"]) - do.call(c, unname(as.list(trend)))
  prior <- prior + gaussian(residual,M(0),exp(scales[3]))
  fed <- t$balance==1 & seq_along(eta)>t$n_major & t$zeta_override==0 &
    ((seq_along(eta)-1L) %in% t$edge_to[t$edge_from<t$n_major])
  prior <- prior+gaussian(eta[!fed],M(t$zeta_prior_mean[!fed]),M(t$zeta_prior_sd[!fed])) +
    gaussian(M(rep0$balance_residual[fed]),M(t$balance_offset[fed]),M(t$balance_sd))
  if(t$level_free==1 && t$balance==1)
    prior <- prior+gaussian(M(x[names(x)=="balance_level"]),M(0),M(t$level_sd))
  as.numeric(c(min(log(centered)), log(total), log_count+prior))
}
first <- verify_level(128L)
second <- verify_level(224L)
line <- grep("^LOGCOUNT3 .*control 219 ", readLines("log/N3_20261215/small2/run.log"), value=TRUE)
fields <- strsplit(trimws(line)," +")[[1]]
expected <- as.numeric(fields[c(4,5,7)])
stopifnot(length(line)==1L, identical(fields[6],"-Inf"))
cat("INDEPENDENT low logTotal fixedLogTarget", second, "logged", expected,
    "precisionGap", max(abs(first-second)), "absDifferences", abs(second-expected),"\n")
stopifnot(all(abs(second-expected)/pmax(1,abs(expected))<1e-7),max(abs(first-second))<1e-9)
kn_run2_assert_guard()
