# W0.3 check 1: seeds 95001-95015 against the register's derivations.
new_ls <- 95001:95015
derive <- function(ls, patients = 1:8, scen = 1:14) {
  key <- ls %% 100000L
  abm <- as.numeric(ls) * 100 + rep(patients, each = length(ls))
  ds <- as.numeric(outer(outer(key * 1000L, 20L * patients, "+"), scen, "+"))
  list(landscape = ls, key = key, abm = abm, dataset = unique(c(ds, ds + 1, ds + 2)))
}
bases <- c(61000, 62000, 63000, 64000, 71000, 82000, seq(93000, 99000, 1000), seq(100000, 104000, 1000),
           111000, 112000, 131000, 141000, 151000)
hist_ls <- unique(c(71001:71015, 82001:82500, as.vector(outer(bases, 0:999, "+")),
                    276001:276100, 287001:287500, 333001:333040))
h <- derive(hist_ls)
# full-width variant: base+0:999 not just the used ones; also the narrower 'actually used' set
used_ls <- unique(c(71001:71015, 82001:82500, 61000+1:48, 62000+1:48, 63000+1:48, 64001:64012,
   93000+1:15, 94000+1:200, 95001:95028, 96001:96028, 97001:97200, 99001:99024,
   111001:111012, 112001:112012, 131001:131020, 141001:141010, 276001:276100, 287001:287300, 333001:333040))
u <- derive(used_ls)
n <- derive(new_ls, patients = 1L, scen = c(1:8, 11L, 14L))
r <- function(h) c(landscape = length(intersect(n$landscape, h$landscape)), key = length(intersect(n$key, h$key)),
  abm = length(intersect(n$abm, h$abm)), dataset = length(intersect(n$dataset, h$dataset)),
  cross_abm_dataset = length(intersect(n$abm, h$dataset)) + length(intersect(n$dataset, h$abm)),
  sealed_98000 = sum(new_ls %/% 1000 == 98))
out <- rbind(data.frame(basis = "register bases +0:999", check = names(r(h)), collisions = r(h)),
             data.frame(basis = "narrow (index ranges actually used)", check = names(r(u)), collisions = r(u)))
write.table(out, "w03/seed_check.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(out, row.names = FALSE)
cat("colliding landscape seeds (narrow):", intersect(new_ls, u$landscape), "\n")
