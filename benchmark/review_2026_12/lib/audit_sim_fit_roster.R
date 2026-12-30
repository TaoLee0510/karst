# Check build and settings of stored fits before reusing their outputs.
# Rscript lib/audit_sim_fit_roster.R FIT_ROSTER OUTPUT_TSV
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
roster <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE)
beta_label <- vapply(roster$beta, format, character(1), scientific = TRUE)
dir <- file.path(roster$out_root, roster$set, sprintf("%s__b%s", roster$method, beta_label), roster$dataset_id)
run <- file.path(dir, "run.Rds")
existing <- which(file.exists(run))
text <- function(x) if (length(x) == 1L) as.character(x) else NA_character_
rows <- lapply(existing, function(i) {
  r <- readRDS(run[i])
  row <- roster[i, ]
  fit <- r$settings
  kalib <- text(r$build$karst$path)
  alib <- text(r$build$alfakR$path)
  flavour <- text(r$build$alfak_flavour)
  minobs <- as.numeric(strsplit(as.character(row$minobs), ";", fixed = TRUE)[[1L]])
  kalib_ok <- !is.na(kalib) && grepl("/karst_50e5889/karst$", kalib)
  alib_ok <- if (row$method == "alfak_main") {
    !is.na(alib) && grepl("/alfak_main_4ad82b0/alfakR$", alib) && identical(flavour, "main")
  } else {
    identical(flavour, "dev") && !is.na(alib) && !grepl("/alfak_main_4ad82b0/alfakR$", alib)
  }
  nboot_ok <- row$method != "alfak_dev" || identical(r$status, "failed") ||
    isTRUE(r$nboot == if (startsWith(sub(".*__", "", row$dataset_id), "P-")) 500 else 45)
  consistent <- identical(r$method, row$method) && identical(fit$dataset_id, row$dataset_id) &&
    isTRUE(all.equal(fit$pm, row$beta)) && isTRUE(all.equal(fit$minobs, minobs)) && kalib_ok && alib_ok && nboot_ok
  data.frame(dataset_id = row$dataset_id, method = row$method, beta = row$beta, minobs = row$minobs,
             status = text(r$status), karst_library = kalib, alfak_library = alib, flavour = flavour, nboot = text(r$nboot),
             saved = text(r$build$time), verified = consistent, stringsAsFactors = FALSE)
})
tab <- do.call(rbind, rows)
if (!NROW(tab)) stop("no stored fit run records to audit")
dir.create(dirname(args[[2L]]), recursive = TRUE, showWarnings = FALSE)
utils::write.table(tab, args[[2L]], sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
print(with(tab, table(method, status, verified)))
cat("Audited", nrow(tab), "of", nrow(roster), "planned fits\n")
if (!all(tab$verified)) stop(sum(!tab$verified), " fit records differ from the planned settings or build")
