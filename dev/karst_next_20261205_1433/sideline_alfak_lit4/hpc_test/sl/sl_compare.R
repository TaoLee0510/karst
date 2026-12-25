# SL4 step 2a: compare identity_U.rds (unpatched) with identity_B.rds (patch B): identical() of the result, equal serialized bytes, same warnings and printed text.
SIDE <- Sys.getenv("SL_SIDE")
U <- readRDS(file.path(SIDE, "identity", "identity_U.rds")); B <- readRDS(file.path(SIDE, "identity", "identity_B.rds"))
stopifnot(identical(names(U$settings), names(B$settings)))
rows <- lapply(names(U$settings), function(n) {
  u <- U$settings[[n]]; b <- B$settings[[n]]
  r <- u$result
  data.frame(setting = n, seed = u$seed, error_in_U = inherits(r, "sl_error"), records = if (inherits(r, "sl_error")) NA else length(r),
             largest_record = if (inherits(r, "sl_error")) NA else max(0, lengths(r)), thinnings = if (inherits(r, "sl_error")) NA else NROW(attr(r, "passages")),
             identical_result = identical(u$result, b$result), identical_bytes = identical(serialize(u$result, NULL), serialize(b$result, NULL)),
             identical_warnings = identical(u$warnings, b$warnings), identical_printed = identical(u$printed, b$printed),
             seconds_U = round(u$seconds, 2), seconds_B = round(b$seconds, 2), stringsAsFactors = FALSE) })
d <- do.call(rbind, rows)
write.table(d, file.path(SIDE, "identity", "identity_compare.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(d[, c("setting", "records", "largest_record", "thinnings", "identical_result", "identical_bytes", "identical_warnings", "identical_printed", "seconds_U", "seconds_B")], row.names = FALSE, right = FALSE)
n29 <- 29L; ok <- d$identical_result & d$identical_bytes & d$identical_warnings & d$identical_printed
cat("settings:", nrow(d), " identical (all four):", sum(ok), "\n")
cat("first 29 (SL2's):", sum(ok[1:n29]), "of", n29, "; extras:", sum(ok[-(1:n29)]), "of", nrow(d) - n29, "\n")
cat("errors raised by U in settings:", sum(d$error_in_U), "\n")
cat("sum seconds U", sum(d$seconds_U), " B", sum(d$seconds_B), "; peak MB U", round(U$peak_mb), " B", round(B$peak_mb), "\n")
