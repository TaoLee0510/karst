# P2 confirmation seeds: collision check against the own benchmark's landscape
# table (snapshot config.R: dev 71001-71015, heldout 82001-82500) and every seed
# base the handoff (dev/HANDOFF_1.1.3.md section 11.2) lists as used, under each
# derivation the generator applies:
#   landscape seed (set.seed for the centroids), seed %% 100000 (the derived key),
#   ABM seed landscape_seed * 100 + patient (patients 1-8),
#   dataset seed key * 1000 + 20 * patient + scenario (1-14), and + 1, + 2
#   (restart and shift draws).
#   Rscript scripts/p2_seed_check.R [FIRST]     (default 276001; run in the run folder)
first <- if (length(commandArgs(TRUE))) as.integer(commandArgs(TRUE)[[1]]) else 276001L
new <- first + 0:99
derive <- function(ls, patients = 1:8, scen = 1:14) {
  key <- ls %% 100000L
  abm <- as.numeric(ls) * 100 + rep(patients, each = length(ls))
  ds <- as.numeric(outer(outer(key * 1000L, 20L * patients, "+"), scen, "+"))
  list(landscape = ls, key = key, abm = abm, dataset = unique(c(ds, ds + 1, ds + 2)))
}
bases <- c(61000, 62000, 63000, 64000, 71000, 82000, seq(93000, 99000, 1000), seq(100000, 104000, 1000),
           111000, 112000, 131000, 141000, 151000)
hist_ls <- unique(c(71001:71015, 82001:82500, as.vector(outer(bases, 0:999, "+"))))
h <- derive(hist_ls); n <- derive(new, patients = 1L, scen = c(1:8, 11L, 14L))
coll <- c(landscape = length(intersect(n$landscape, h$landscape)), key = length(intersect(n$key, h$key)),
          abm = length(intersect(n$abm, h$abm)), dataset = length(intersect(n$dataset, h$dataset)),
          cross_abm_dataset = length(intersect(n$abm, h$dataset)) + length(intersect(n$dataset, h$abm)),
          sealed_98000 = sum(new %/% 1000 == 98 | (new %% 100000) %/% 1000 == 98))
print(coll)
res <- data.frame(first_seed = first, last_seed = max(new), check = names(coll), collisions = as.integer(coll))
dir.create("p2/freeze", recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, "p2/freeze/seed_check.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat(if (all(coll == 0)) "no collision\n" else "COLLISION\n")
