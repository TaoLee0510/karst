# Truth validity with no 1% filter: largest f x 0.1 over ALL clones (timeline column phi_all) in every finished literature-rate pilot
# population, up to day 312 = END(60) and over the whole run. Timelines only; sealed-only pilot rows (MF-S-P4-g, MX-GK): flag only.
SIDE <- Sys.getenv("SL_SIDE"); OLD <- Sys.getenv("SL_OLD")
f <- c(Sys.glob(file.path(OLD, "results", c("pilot_rate_lit", "pilot_rate_probe"), "*", "*.rds")), Sys.glob(file.path(SIDE, "pilot_rate_lit", "abm_alfak", "*.rds")))
f <- f[file.exists(paste0(f, ".run.tsv"))]
f <- f[!(grepl("abm_alfak__.*__lit4[.]rds$", f) & startsWith(f, paste0(OLD, "/")))]   # ABM-alfak lit4: the fast copies
stopifnot(!anyDuplicated(basename(f)))
one <- function(p) { x <- readRDS(p); t <- x$timeline; z <- strsplit(sub("[.]rds$", "", basename(p)), "__")[[1]]
  data.frame(generator = z[1], condition = z[2], seed = z[3], rate = z[4], phi312 = max(t$phi_all[t$day <= 312], na.rm = TRUE), phi_run = max(t$phi_all, na.rm = TRUE)) }
r <- parallel::mclapply(f, one, mc.cores = 12L, mc.preschedule = FALSE)
stopifnot(all(vapply(r, is.data.frame, NA))); r <- do.call(rbind, r)
cat("populations", nrow(r), "\n"); print(table(r$generator, r$rate))
cat("populations with phi_all > 1: by day 312", sum(r$phi312 > 1), "; whole run", sum(r$phi_run > 1), "\n")
s <- r$condition %in% c("MF-S-P4-g", "MX-GK")
cat("sealed-only rows among them: by day 312", sum(r$phi312[s] > 1), "; whole run", sum(r$phi_run[s] > 1), "\n")
a <- aggregate(cbind(phi312, phi_run) ~ rate + condition, r[!s, ], max); print(a[order(a$rate, a$condition), ], row.names = FALSE)
