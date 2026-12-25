# Only the signed local N1 full replay. No new data access, paths or script dispatch.
stopifnot(identical(commandArgs(TRUE), c("read",
  "6f5f822e1c60a1b7c9b4a3fbec8cd36c8b09af2fbe4fe62b0774754fbe5abe91",
  "8db77d1e7c8a3111acd6a2cd24fef335ea25b078e2e08c44f8215de6350bcba0",
  "8872e89975360da9d1e7880745435a61b3883165e7b38c2bfce80ac3d02bebc1",
  "d7b80898ad057197a898b0a5d41fab298fc88fce991357c52be46b2b2f6d7888",
  "all",
  "3ec43bcc5ae92beb5d3e8273a7eafdcabfc7aff7579559b62dec59fc32023933")))
# This immutable driver starts with kn_boot_guard.R and ends with the split guard active.
source("R/kn_n1_run.R")
kn_run2_assert_guard()
stopifnot(reading, scope=="all",length(pack)==372L)
n2_cost <- function(rec) {
  kn_run2_assert_guard()
  a <- rec$payload
  id <- as.integer(a$meta$index)
  w <- a$tables$work
  h <- a$tables$history
  s <- h[h$strategy=="S0",]
  n <- nrow(s)
  stopifnot(n>0L, sum(s$chosen)==1L)
  data.frame(id=id, hist=n, fit=sum(!s$inner_failure), strategy=w$strategy, phase=w$phase,
     h=w$h, cap=w$cap, reason=w$reason, inner=w$inner, cpu=w$cpu, points=w$points)
}
kn_run2_assert_guard()
w2c <- do.call(rbind,lapply(pack,n2_cost))
p1 <- c(21L,268L,349L)
p2 <- c(270L,339L,301L,138L,294L,343L,350L,372L,360L,362L,357L,
       13L,20L,80L,240L,243L,311L,326L,249L,345L)
stopifnot(!anyDuplicated(c(p1,p2)), length(p2)==20L,identical(sort(unique(w2c$id)),1:372))
n2cost_report <- function(w) {
  kn_run2_assert_guard()
  g <- w[!duplicated(w$id),]
  detail <- function(x) {
    cpu <- sum(x$cpu); calls <- sum(x$inner); points <- sum(x$points)
    c(cpu_s=cpu,inner=calls,points=points,n=nrow(x),s_per_call=if(calls)cpu/calls else NA_real_,
      s_per_point=if(points)cpu/points else NA_real_)
  }
  print(c(inputs=nrow(g),hist=sum(g$hist),fit=sum(g$fit)))
  print(rbind(path2=detail(subset(w,phase=="path" & strategy=="S2" & cap==150L)),
    path3=detail(subset(w,phase=="path" & strategy=="S3" & cap==150L)),
    bank4=detail(subset(w,phase=="inner" & strategy=="S1")),
    extension=detail(subset(w,phase=="dose" & reason %in% c("S3_full","S1"))),
    cov=detail(subset(w,phase=="uncertainty")),native=detail(subset(w,phase=="native")),
    full3=detail(subset(w,phase=="total" & strategy=="S3")),
    wall_work=detail(subset(w,phase=="physical"))),digits=10)
}
cat("N2 workload audit from N1 signed timing records\n")
kn_run2_assert_guard()
for(block in list(P1=p1,P2=p2,P3=setdiff(1:372,c(p1,p2)),all=1:372)) {
  kn_run2_assert_guard()
  n2cost_report(w2c[w2c$id%in%block,])
}
stopifnot(abs(sum(w2c$cpu[w2c$phase=="total"&w2c$strategy=="S3"])-486570.594)<.01,
          abs(sum(w2c$cpu[w2c$phase=="physical"])-675275.691)<.01)
kn_run2_assert_guard()
cat("N2 COST CHECK OK\n")
