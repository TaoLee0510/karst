# The chain behind the ABM-alfak library, checked against pinned SHA-256 values (called by hpc/alfak_source_gate.sh through the image's Rscript):
#   alfakR 4ad82b0's src/abm_core.cpp from the study's own tarball     = the original source, unchanged
#   + abm_alfak/extensions.patch                                        = the extended source (SL2's base)
#   + abm_alfak/speed_B.patch                                           = the patched source the library is built from (SL2's B, SL4's review)
# Also: the two patch files have their pinned hashes, and the library's sources.tsv (RVSIM_LIB) lists archive, patch and speed_patch
# with the md5 of the files in the code folder. Prints one line per check and exits 1 if any fails. Writes nothing but a temporary folder.
#   KN_STUDY=<study> RVSIM_LIB=<library> Rscript hpc/check_patched_source.R
study <- Sys.getenv("KN_STUDY", ""); if (!nzchar(study)) stop("set KN_STUDY", call. = FALSE)
home <- file.path(study, "landscape", "code"); Sys.setenv(ROUND_HOME = home)
source(file.path(home, "sim", "sim_api.R"))
sha <- function(f) digest::digest(f, algo = "sha256", file = TRUE)
PIN <- c(original = "19c941f229f280944d45700360efd10cf061f619e674cae1d37d4a05f59e81cc",
         extended = "083e5759fecf3184cebbaea4bf067bc3e3ca8cc4af238acff1e0138be602dbfb",
         patched = "d1d329e5fbab9ec47ff5def521958f06621ffbeb193567f3cb0fa777957dcaf6",
         extensions_patch = "25882de6d0d706a58ace384fb910af0f2ebf742dd5dd737fefde4a45cd78ab8a",
         speed_patch = "fd78f065b6e8d89127791df8df355d7dc1bf1c27cdc6f97aaa9118c454726d7d")
wd <- tempfile("chk_src_"); dir.create(wd); on.exit(unlink(wd, recursive = TRUE), add = TRUE)
utils::untar(file.path(home, "env", "src", "alfakR_4ad82b0.tar.gz"), files = "src/abm_core.cpp", exdir = wd)
x <- file.path(wd, "x.cpp"); invisible(file.copy(file.path(wd, "src", "abm_core.cpp"), x))
got <- c(original = sha(x))
rv_apply_patch(x, file.path(home, "sim", "abm_alfak", "extensions.patch")); got["extended"] <- sha(x)
rv_apply_patch(x, file.path(home, "sim", "abm_alfak", "speed_B.patch")); got["patched"] <- sha(x)
got["extensions_patch"] <- sha(file.path(home, "sim", "abm_alfak", "extensions.patch"))
got["speed_patch"] <- sha(file.path(home, "sim", "abm_alfak", "speed_B.patch"))
ok <- got[names(PIN)] == PIN
# the file rv_sim_sources() hands to the build is the same patched file
ok["build_source"] <- sha(rv_sim_sources(home, file.path(wd, "build"))$abm_alfak) == PIN[["patched"]]
# the library was built from these files
lib <- Sys.getenv("RVSIM_LIB", "")
if (nzchar(lib)) {
  built <- utils::read.delim(file.path(lib, "rvsim", "sources.tsv"), stringsAsFactors = FALSE)
  now <- rv_sim_source_hashes(home)
  ok["library_sources"] <- identical(built$file, now$file) && identical(built$md5, now$md5) && all(c("archive", "patch", "speed_patch") %in% built$file)
}
for (n in names(ok)) cat(sprintf("%-18s %s\n", n, if (ok[[n]]) "OK" else "DIFFERENT"))
if (!all(ok)) quit(status = 1L)
cat("patched source chain: OK\n")
