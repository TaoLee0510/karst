# p07: the isolated-karyotype hash (DEFINITION.md section 6c). Published test
# values of the one-at-a-time hash; uniformity; independence between the two
# salts and between neighbouring karyotypes, for three layouts of the bytes.
# No landscape is evaluated.
#   Rscript landscape/proto/p07_hash.R     (cwd: the karst repository)
# Writes landscape/proto/out/p07_hash.tsv
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
hx <- function(v) paste0(sprintf("%04x", v %/% 65536), sprintf("%04x", v %% 65536))
stopifnot(hx(kn_oaat(as.integer(charToRaw("a")))) == "ca2e9442",
          hx(kn_oaat(as.integer(charToRaw("The quick brown fox jumps over the lazy dog")))) == "519e91f5")
cat("published test values reproduced\n")
k0 <- rep(2L, 22L)
kn_set_seed("proto|p07|points")
K <- unique(kn_omega(60000L, 16L, k0, rep(1L, 22L), rep(8L, 22L)))
seed <- 123456789
sb <- c(seed %% 256, (seed %/% 256) %% 256, (seed %/% 65536) %% 256, (seed %/% 16777216) %% 256)
layouts <- list(
  `salt last, no zero bytes` = function(k, salt) c(sb, k, salt),
  `salt first, no zero bytes` = function(k, salt) c(salt, sb, k),
  `salt first, 4 zero bytes (the definition)` = function(k, salt) c(salt, sb, k, 0, 0, 0, 0))
stopifnot(identical(layouts[[3L]](k0, 1), kn_iso_bytes(seed, k0, 1)))
rows <- list()
for (name in names(layouts)) {
  h <- function(M, salt) apply(M, 1L, function(k) kn_oaat(layouts[[name]](k, salt)))
  h1 <- h(K, 1); h2 <- h(K, 2)
  row <- data.frame(layout = name, n = nrow(K), ks_p_uniform = stats::ks.test(h1 / 2^32, "punif")$p.value,
                    share_below_0.005 = mean(h1 < kn_iso_threshold(0.005)), cor_salts = stats::cor(h1, h2),
                    share_up_among_affected_0.05 = mean(h2[h1 < kn_iso_threshold(0.05)] < 2^31))
  for (c in c(1L, 11L, 22L)) {
    nb <- K; ok <- nb[, c] < 8L; nb[ok, c] <- nb[ok, c] + 1L
    hn <- h(nb[ok, , drop = FALSE], 1)
    row[[paste0("cor_neighbour_chr", c)]] <- stats::cor(h1[ok], hn)
  }
  rows[[length(rows) + 1L]] <- row
}
tab <- do.call(rbind, rows)
print(format(tab, digits = 3), row.names = FALSE)
write.table(format(tab, digits = 4), file.path(out, "p07_hash.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
