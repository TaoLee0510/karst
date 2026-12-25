source("R/tests/kn_n8_dense_init.R")
source("R/kn_n8_evidence.R")
source("R/kn_n8_dense_paths.R")
screen <- function(a) {
  a <- d6_fit(a)
  R <- d8_ref(a,1)
  H <- expand.grid(k=seq_len(a$H),quality=c(.90,.95,.98,.995),sweeps=c(1,3,5))
  do.call(rbind,lapply(seq_len(nrow(H)),function(j) {
    q <- H[j,]; k <- q$k; key <- paste0("learn_",q$quality,"_",q$sweeps)
    start <- d4_clock()
    pilot <- d8_one(a,key,k,64,1,1,threshold=q$quality,sweeps=q$sweeps)
    ptime <- d4_clock()-start
    h <- d8_two(a,paste0("evaluate_",key),k,128,1,pilot$grid,sweeps=q$sweeps,verbose=FALSE)
    cpu <- d4_clock()-start
    est <- h$levels[[8]]
    exact <- R$L+log(R$P[k])
    cat("A1",a$id,key,k,pilot$seed,pilot$grid,"error",est$L-exact,"cpu",cpu,"\n")
    data.frame(id=a$id,q,steps=length(pilot$grid)-1,exact,L=est$L,
        ess=d4_ess(est$W),pilot=ptime,cpu,as.list(h$ev))
  }))
}
out <- do.call(rbind,lapply(d8_cases(),screen))
d8_write(out,"a1.tsv")
print(aggregate(cbind(steps,cpu,abs(L-exact),abs(bridge-exact),overlap)~quality+sweeps,out,mean))
kn_run2_assert_guard()
