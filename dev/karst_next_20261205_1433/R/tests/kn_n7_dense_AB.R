source("R/kn_boot_guard.R")
source("R/tests/kn_n7_dense_init.R")
source("R/kn_n7_dense_cond.R")
source("R/kn_n7_dense_moves.R")
configs <- c(lapply(0:3,function(x)d7_config(2,rule=x)),lapply(c(1,5),function(x)d7_config(2,sweeps=x)),
             lapply(2:3,function(x)d7_config(2,method=x)),
             lapply(c(.3,.7),function(x)d7_config(2,trigger=x)),
             lapply(c(4,8,16),function(x)d7_config(2,islands=x)))
for(a in d7_cases()[1:2]) {
  a <- d6_fit(a)
  q <- d7_reference(a,1)
  for(k in if(a$tilt>0)c(1,3,11) else seq_along(configs))for(r in 1:4) {
    h <- d7_stream(a,"AB",configs[[k]],256,r,raw=k==3 && r==1)[[8]]
    err <- d7_measure(a,h$g,h$W,q,1)
    cat("AB",a$id,k,r,h$L-q$L,err$gap,d4_ess(h$W),d7_ancestor(h$W,h$root),
        max(h$island),err$omitted,"\n")
  }
}
kn_run2_assert_guard()
