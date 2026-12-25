# W0.1: survey 4.5, trend step of the driver chromosome at the reference copy number
# (dosage*dir + curvature*((ref+dir-centre)^2 - (ref-centre)^2)) over log m, and the true
# rate of the reference majors. Written after reading pilot/code (definition taken from class_level.R
# to check its numbers; the edge-based alternative is in tables.R).
DRV <- "/Users/4482173/Documents/GitHub/karst/dev/driver_landscape_20261204_1610"
mj <- read.delim("/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/w01/tables/t3_per_dataset.tsv")
rows <- list()
for (i in seq_len(nrow(mj))) {
  id <- mj$dataset_id[i]; m <- mj$method[i]
  d <- readRDS(file.path(DRV, "results/step1/datasets", paste0(id, ".rds")))
  e <- readRDS(file.path(DRV, "results/step1/fits", m, paste0(id, ".rds")))$extract
  c1 <- d$driver$chr; r <- d$driver$ref; dr <- d$driver$dir; co <- e$coefficients; xb <- e$centre[c1]
  b <- co$estimate[co$name == paste0("dosage_chr", c1)]; q <- co$estimate[co$name == paste0("curvature_chr", c1)]
  st <- e$states; k <- do.call(rbind, lapply(strsplit(st$karyotype, ".", fixed = TRUE), as.integer))
  ref0 <- st$major & dr * (k[, c1] - r) == 0; w <- st$count_t0 + st$count_t1
  tr <- d$nodes$truth_rate[match(st$karyotype, d$nodes$karyotype)]
  rows[[i]] <- data.frame(dataset_id = id, landscape_id = mj$landscape_id[i], timing = mj$timing[i], arm = mj$arm[i], method = m,
    rec_g = (b * dr + q * ((r + dr - xb)^2 - (r - xb)^2)) / log(d$driver$m),
    true_ref_rate = if (any(ref0)) sum(w[ref0] * tr[ref0]) / sum(w[ref0]) else NA)
}
x <- do.call(rbind, rows)
pl <- aggregate(cbind(rec_g, true_ref_rate) ~ landscape_id + timing + arm + method, x, mean)
o <- aggregate(cbind(rec_g, true_ref_rate) ~ timing + arm + method, pl, median)
write.table(o, "/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/w01/tables/T45_trend_step_at_ref.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(format(o[order(o$method, o$timing, o$arm), ], digits = 3))
