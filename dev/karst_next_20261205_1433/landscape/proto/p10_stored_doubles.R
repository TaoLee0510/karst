# p10: how doubles survive being stored as text (DEFINITION.md section 13b,
# point 1, after C3's question Q1). The four reference rows are recomputed with
# rv_family_targets(n = 200, wavelength = w, seed = 20261201); each double is
# written as 17-significant-digit decimal text and as hexadecimal ("%a") and
# read back with R's parser. No landscape of the design is drawn.
#   Rscript landscape/proto/p10_stored_doubles.R     (cwd: the karst repository)
# Writes landscape/proto/out/p10_stored_doubles.tsv
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
targets <- do.call(rbind, lapply(c(0.2, 0.4, 0.8, 1.6), function(w) rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))
rows <- list()
for (i in seq_len(nrow(targets))) for (col in c("founder_fitness", "one_step_sd", "one_step_abs")) {
  v <- targets[[col]][i]
  dec <- sprintf("%.17g", v); hex <- sprintf("%a", v)
  back_dec <- as.numeric(dec); back_hex <- as.numeric(hex)
  rows[[length(rows) + 1L]] <- data.frame(wavelength = targets$wavelength[i], quantity = col, decimal_17 = dec, hexadecimal = hex,
    decimal_reads_back_exactly = identical(back_dec, v), decimal_error_ulp = (back_dec - v) / 2^(floor(log2(abs(v))) - 52),
    hexadecimal_reads_back_exactly = identical(back_hex, v), stringsAsFactors = FALSE)
}
tab <- do.call(rbind, rows)
print(tab, row.names = FALSE)
cat(sprintf("decimal text read back exactly: %d of %d; hexadecimal: %d of %d\n", sum(tab$decimal_reads_back_exactly), nrow(tab),
            sum(tab$hexadecimal_reads_back_exactly), nrow(tab)))
# the same through a file, as a design table would be read
f <- tempfile(fileext = ".tsv")
utils::write.table(tab[, c("wavelength", "quantity", "decimal_17", "hexadecimal")], f, sep = "\t", quote = FALSE, row.names = FALSE)
rd <- utils::read.delim(f, colClasses = c(decimal_17 = "numeric", hexadecimal = "character"))
v_all <- unlist(lapply(seq_len(nrow(targets)), function(i) unlist(targets[i, c("founder_fitness", "one_step_sd", "one_step_abs")])))
cat(sprintf("through read.delim: decimal column exact in %d of %d; hexadecimal column (as.numeric of the text) exact in %d of %d\n",
            sum(rd$decimal_17 == v_all), nrow(rd), sum(as.numeric(rd$hexadecimal) == v_all), nrow(rd)))
# RDS
g <- tempfile(fileext = ".rds"); saveRDS(targets, g)
cat("RDS round trip identical:", identical(readRDS(g), targets), "\n")
utils::write.table(tab, file.path(out, "p10_stored_doubles.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
