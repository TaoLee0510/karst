# export_tables.R -- writes the tables inside tables/g0_v2.rds (stage P0-tab) and tables/g0_more.rds (stage P0-more, names with "more_") as TSV files into report/tables_g0/, with a list of their hashes. Computes nothing.
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({ run <- Sys.getenv("RUN"); ua_acc_boot(packages = "digest", writes = "report"); d <- file.path(run, "report", "tables_g0"); L <- NULL
  for (n in c("g0_v2", "g0_more")) { f <- file.path(run, "tables", paste0(n, ".rds")); if (!file.exists(f)) ua_acc_stop(paste("missing:", basename(f)), "missing_input"); o <- readRDS(f); if (!identical(o$status, "ok")) ua_acc_stop("the tables were not finished"); v <- o$value; if (n == "g0_more") names(v) <- paste0("more_", names(v))
    h <- vapply(names(v), function(k) ua_acc_write_tsv(v[[k]], file.path(d, paste0(k, ".tsv")), overwrite = TRUE), ""); L <- rbind(L, data.frame(table = names(h), rows = vapply(v, nrow, 1L), sha256 = unname(h), source = paste0("tables/", n, ".rds"), source_sha256 = ua_acc_sha256(f), stringsAsFactors = FALSE)) }
  ua_acc_write_tsv(L, file.path(d, "TABLES.tsv"), overwrite = TRUE); cat(nrow(L), "tables written\n") })
