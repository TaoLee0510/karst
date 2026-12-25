source("/Users/4482173/Documents/GitHub/karst/benchmark/sparse_two_timepoint/landscape.R")
drv_w <- c(rep(0.4,3), rep(0.8,3), rep(1.2,3), rep(1.6,3), rep(0.2,3))
si_w  <- c(rep(0.2,5), rep(0.4,5), rep(0.8,5), rep(1.6,5))[1:15]
cen <- function(seed, w) { set.seed(seed); stt_generate_centroids(rep(2L,22L), 10L, w) }
set.seed(7); base <- rep(2L,22)
one <- do.call(rbind, lapply(1:22, function(c) rbind(replace(base,c,1L), replace(base,c,3L))))
far <- matrix(sample(1:8, 22*500, TRUE), ncol=22); K <- rbind(base, one, far)
same <- sapply(1:15, function(i){ s<-93000L+i; cor(stt_grf_fitness(K,cen(s,drv_w[i]),drv_w[i]), stt_grf_fitness(K,cen(s,si_w[i]),si_w[i])) })
# unrelated: drv seed i against si seed from 94000 range (another seed) with same wavelength pairing
unrel <- sapply(1:15, function(i){ cor(stt_grf_fitness(K,cen(93000L+i,drv_w[i]),drv_w[i]), stt_grf_fitness(K,cen(194000L+i,si_w[i]),si_w[i])) })
# first draws identical? compare the first candidate draw
first_equal <- sapply(1:15, function(i){ set.seed(93000L+i); a<-matrix(sample((-10):20,220,TRUE),10,byrow=TRUE); set.seed(93000L+i); b<-matrix(sample((-10):20,220,TRUE),10,byrow=TRUE); identical(a,b)})
accepted_first <- sapply(1:15, function(i){ s<-93000L+i; set.seed(s); a<-matrix(sample((-10):20,220,TRUE),10,byrow=TRUE); c(drv=stt_grf_fitness(matrix(2L,1,22),a,drv_w[i])>0.4, si=stt_grf_fitness(matrix(2L,1,22),a,si_w[i])>0.4)})
cat("same seed  : median", round(median(same),3), "range", round(range(same),3), "\n")
cat("unrelated  : median", round(median(unrel),3), "range", round(range(unrel),3), "\n")
cat("first draw accepted in both studies:", sum(accepted_first["drv",] & accepted_first["si",]), "of 15\n")
