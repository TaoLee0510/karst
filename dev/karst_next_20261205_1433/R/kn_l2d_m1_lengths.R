# Stage M1, step M1.4 (line L2d): GRCh38 autosome lengths and the five W-rule weights.
# Input: NCBI GRCh38.p14 assembly report (design/tables/source/). Run from the study folder.
# r = weight ratio w(L_max)/w(L_min) before normalisation (wlen: rho; wlenrev: 1/rho).
src_name <- "GCF_000001405.40_GRCh38.p14_assembly_report.txt"
src <- file.path("design/tables/source", src_name)
stopifnot(file.exists(src))
src_sha <- system2("shasum", c("-a", "256", src), stdout = TRUE)
src_sha <- strsplit(src_sha, " ")[[1]][1]

lines <- readLines(src, warn = FALSE)
hdr <- sub("^#\\s*", "", lines[grepl("^#", lines)])
hdr <- hdr[length(hdr)]
cols <- strsplit(hdr, "\t")[[1]]
body <- lines[!grepl("^#", lines) & nzchar(lines)]
tab <- do.call(rbind, strsplit(body, "\t", fixed = TRUE))
colnames(tab) <- cols
keep <- tab[, "Sequence-Role"] == "assembled-molecule" &
  tab[, "Assigned-Molecule"] %in% as.character(1:22)
a <- tab[keep, , drop = FALSE]
a <- a[order(as.integer(a[, "Assigned-Molecule"])), , drop = FALSE]
stopifnot(nrow(a) == 22, identical(as.integer(a[, "Assigned-Molecule"]), 1:22))

chr <- 1:22
L <- as.numeric(a[, "Sequence-Length"])
lengths_df <- data.frame(chr = chr, length_bp = as.integer(L),
  refseq_accn = a[, "RefSeq-Accn"], source_file = src_name, source_sha256 = src_sha,
  stringsAsFactors = FALSE)
dir.create("design/tables", showWarnings = FALSE, recursive = TRUE)
lengths_file <- "design/tables/l2d_m1_lengths.tsv"
write.table(lengths_df, lengths_file, sep = "\t", quote = FALSE, row.names = FALSE)
lengths_sha <- strsplit(system2("shasum", c("-a", "256", lengths_file), stdout = TRUE), " ")[[1]][1]

Lmin <- min(L); Lmax <- max(L); rho <- Lmax / Lmin
u <- (L - Lmin) / (Lmax - Lmin)
raw <- list(
  wuni    = list(r = 1,       rule = "W-uni",        w = rep(1, 22)),
  wlin3   = list(r = 3,       rule = "W-lin(3)",     w = 1 + 2 * u),
  wlen    = list(r = rho,     rule = "W-len",        w = L),
  wlin3rev = list(r = 1/3,    rule = "W-lin(1/3)",   w = 1 - (2/3) * u),
  wlenrev = list(r = 1/rho,   rule = "W-lin(1/rho)", w = 1 + (1/rho - 1) * u)
)
fmt <- function(x) sprintf("%.17g", x)
rows <- lapply(names(raw), function(id) {
  x <- raw[[id]]
  w <- x$w / mean(x$w)
  data.frame(rule_id = id, rule = x$rule, r = fmt(x$r), chr = chr,
    length_bp = as.integer(L), u = fmt(u), w = fmt(w), stringsAsFactors = FALSE)
})
weights_df <- do.call(rbind, rows)
weights_file <- "design/tables/l2d_m1_weights.tsv"
write.table(weights_df, weights_file, sep = "\t", quote = FALSE, row.names = FALSE)
weights_sha <- strsplit(system2("shasum", c("-a", "256", weights_file), stdout = TRUE), " ")[[1]][1]

# W4 checks
chk <- character(0)
add <- function(msg, ok) chk <<- c(chk, sprintf("[%s] %s", if (ok) "PASS" else "FAIL", msg))
W <- lapply(names(raw), function(id) as.numeric(weights_df$w[weights_df$rule_id == id]))
names(W) <- names(raw)
for (id in names(W)) {
  w <- W[[id]]
  add(sprintf("%s: 22 finite positive weights", id), length(w) == 22 && all(is.finite(w)) && all(w > 0))
  add(sprintf("%s: |mean(w) - 1| < 1e-14 (value %.3g)", id, abs(mean(w) - 1)), abs(mean(w) - 1) < 1e-14)
}
add("wuni: exactly 1", all(W$wuni == 1))
lin_rho <- 1 + (rho - 1) * u
lin_rho <- lin_rho / mean(lin_rho)
dif <- max(abs(W$wlen - lin_rho))
add(sprintf("wlen equals W-lin(rho) within 1e-14 (max diff %.3g)", dif), dif < 1e-14)
add(sprintf("max w = %s (beta * w < 1 holds for any beta < %s)", format(max(unlist(W)), digits = 6),
  format(1 / max(unlist(W)), digits = 6)), all(is.finite(unlist(W))))
cat("Source sha256:", src_sha, "\n")
cat(sprintf("rho = %s ; L_min = %d (%s) ; L_max = %d (%s)\n", format(rho, digits = 10),
  as.integer(Lmin), chr[which.min(L)], as.integer(Lmax), chr[which.max(L)]))
cat("Weights vs rate note section 2.4: not compared here (step M1.4 reports; needs the note, not read)\n")
cat(chk, sep = "\n")
writeLines(c(sprintf("source_sha256 %s", src_sha), sprintf("lengths_sha256 %s", lengths_sha),
  sprintf("weights_sha256 %s", weights_sha), chk), "design/tables/l2d_m1_weights_checks.txt")
cat("lengths_sha256", lengths_sha, "\nweights_sha256", weights_sha, "\n")
