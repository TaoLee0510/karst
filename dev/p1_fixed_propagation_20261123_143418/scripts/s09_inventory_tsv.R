# Step 09 (local): the inventory tables of the delivery list, from results/inventory (no future count:
# targets.tsv lists target ids, days and pairing flags only; the counts stay in the TTR targets.rds).
#   Rscript scripts/s09_inventory_tsv.R   -> inventory/{origins,targets}.tsv
dir.create("inventory", showWarnings = FALSE)
O <- readRDS("results/inventory/origins.rds"); T <- readRDS("results/inventory/targets.rds")
utils::write.table(O, "inventory/origins.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(T, "inventory/targets.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
m <- O[O$set == "main", ]; t <- T[T$set == "main", ]
cat("main origins", nrow(m), "| with frozen landscape", sum(m$frozen_status == "ok"), "| eligible rows", sum(m$eligible_rows),
    "| historical scorable", sum(m$historical_scorable_rows), "| sources", length(unique(m$source[m$frozen_status == "ok"])), "\n")
cat("target rows", nrow(t), "| main_pair", sum(t$main_pair), "\n")
