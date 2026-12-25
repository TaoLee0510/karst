e <- read.delim("/private/tmp/claude-107865/s/229659456413/scratchpad/prelim/analysis/main/favoured_edges.tsv", stringsAsFactors = FALSE)
d <- read.delim("/private/tmp/claude-107865/s/229659456413/scratchpad/prelim/analysis/main/datasets.tsv", stringsAsFactors = FALSE)
d <- d[d$role == "driver" & d$arm %in% c("A1","A2","A3") & d$depth_label == "main" & d$timepoint_label %in% c("T15","T50","T85") & d$visibility_c1 == "visible", ]
e <- e[e$dataset_id %in% d$dataset_id & e$favoured & e$driver_index == 1, ]
cls <- function(lab, s, dropped) ifelse(lab %in% s$karyotype[s$major], "M", ifelse(lab %in% s$karyotype, "N", ifelse(lab %in% dropped, "O", "U")))
out <- list()
for (id in unique(e$dataset_id)) {
  x <- e[e$dataset_id == id, ]
  for (ft in c("karst_default", "karst_known")) {
    ex <- readRDS(file.path("results/step1/fits", ft, paste0(id, ".rds")))$extract
    cl <- paste0(cls(x$lo, ex$states, ex$dropped), cls(x$hi, ex$states, ex$dropped))
    dp <- if (ft == "karst_default") x$dp_karst_default else x$dp_karst_known
    ok <- is.finite(dp)
    a <- aggregate(cbind(num = dp * x$dr_driver, den = x$dr_driver^2, n = 1)[ok, , drop = FALSE], list(class = cl[ok]), sum)
    a$dataset_id <- id; a$fit <- ft; out[[length(out) + 1]] <- a
  }
}
r <- do.call(rbind, out); r <- merge(r, d[, c("dataset_id","landscape_id","timing","arm")], by = "dataset_id")
r$grp <- ifelse(r$class == "MM", "1 major-major", ifelse(r$class %in% c("MN","NM","NN"), "2 in domain, one end not major", ifelse(grepl("O", r$class), "4 an end observed outside domain", "3 an end unseen outside domain")))
write.table(r, "/private/tmp/claude-107865/s/229659456413/scratchpad/diag4.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
g <- aggregate(cbind(num, den, n) ~ grp + fit + timing + arm + landscape_id, r, sum); g$rec <- g$num / g$den
tot <- aggregate(den ~ fit + timing + arm + landscape_id, r, sum); names(tot)[5] <- "den_all"; g <- merge(g, tot); g$w <- g$den / g$den_all
m <- aggregate(cbind(rec, w, n) ~ grp + fit + timing + arm, g, median)
m$rec <- round(m$rec, 2); m$w <- round(m$w, 2); options(width = 200)
print(m[order(m$timing, m$arm, m$fit, m$grp), ], row.names = FALSE)
