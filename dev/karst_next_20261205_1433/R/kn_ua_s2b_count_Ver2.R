# kn_ua_s2b_count_Ver2.R -- line UA, step 2B.0: which stored records exist for the data sets of stage 2B. Existence and counts only: it reads the inventory of step 0.2 (made 2026-12-25) through the
# split guard and prints numbers of data sets and bases. No score, no distance, no truth value and no start share is printed.
#   Rscript R/kn_ua_s2b_count.R        (one core, seconds)
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
})
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R", "kn_ua_lib_Ver2.R")) source(file.path(KN_STUDY, "R", f))
kl2g_guard(KN_STUDY)
inv <- file.path(KN_STUDY, "results_hpc", "ua", "ua_s0_20261225", "inventory")
x <- kl2g_read_table(file.path(inv, "ua_inventory_datasets.tsv"))
miss <- kl2g_read_table(file.path(inv, "ua_missing_rows.tsv"))
sp <- kl2g_read_plain(file.path(KN_STUDY, "design", "tables", "ua_split_bases.tsv"))
pil <- kl2g_read_table(file.path(KN_STUDY, "design", "tables", "ua_pilot_360.tsv"))
yes <- function(v) v %in% c("TRUE", TRUE)
x$half <- sp$ua_half[match(paste(ifelse(x$ua_group == "own_r1", "pool3", x$ua_group), x$base_seed), paste(sp$group, sp$base_seed))]
x$half[is.na(x$half)] <- "-"
x$pilot_set <- x$dataset_id %in% pil$dataset_id
x$el <- yes(x$oracle_K0_unit_day)   # Ver2: the frozen definition (Amendment 1, point 2): a stored score unit with status ok
cat("columns:", paste(names(x), collapse = " "), "\n\n")
cat("## data sets, with a default-KARST forecast at the true rate (eligible), and their bases, by group and half\n")
g <- interaction(x$ua_group, x$half, drop = TRUE)
out <- do.call(rbind, lapply(split(x, g), function(d) { e <- d[d$el, ]
  data.frame(group = d$ua_group[1L], half = d$half[1L], sets = nrow(d), bases = length(unique(d$base_seed)), eligible = nrow(e), e_bases = length(unique(e$base_seed)), of_pilot_table = sum(e$pilot_set),
             K0_def = sum(yes(e$default_K0_done)), K0_def_day = sum(yes(e$default_K0_day)), N_true = sum(yes(e$oracle_N_done)), N_def = sum(yes(e$default_N_done)), T_true = sum(yes(e$oracle_T_done)),
             runs5 = sum(e$oracle_K0_runs %in% c("5", 5)), stringsAsFactors = FALSE) }))
rownames(out) <- NULL; print(out, row.names = FALSE)
cat("\n## eligible data sets by base (groups of stage 2B)\n")
k <- x[x$el & x$ua_group %in% c("pool3", "bg-G", "bg-MG", "stageC_old", "own_r1"), ]
b <- as.data.frame(table(group = k$ua_group, half = k$half, rate = k$rate_id, base = k$base_seed), stringsAsFactors = FALSE)
b <- b[b$Freq > 0, ]
b <- b[order(b$group, b$half, b$rate, b$base), ]
for (i in unique(paste(b$group, b$half, b$rate))) { z <- b[paste(b$group, b$half, b$rate) == i, ]; cat(i, ":", paste(paste0(z$base, "=", z$Freq), collapse = " "), "\n") }
cat("\n## missing rows of the inventory among the eligible data sets (member, arm, reason)\n")
m <- miss[miss$dataset_id %in% x$dataset_id[x$el], ]
m$group <- x$ua_group[match(m$dataset_id, x$dataset_id)]; m$half <- x$half[match(m$dataset_id, x$dataset_id)]
if (nrow(m)) { z <- as.data.frame(table(m$group, m$half, m$member, m$arm, m$reason), stringsAsFactors = FALSE); print(z[z$Freq > 0, ], row.names = FALSE) } else cat("none\n")
cat("\n## stored fits by source, form and arm (inventory summary)\n")
print(kl2g_read_plain(file.path(inv, "ua_fit_objects.tsv")), row.names = FALSE)
