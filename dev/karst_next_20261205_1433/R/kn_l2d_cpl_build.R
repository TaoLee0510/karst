# L2d, stage C, step C.3: build the patched simulators and landscape library in folders of their own.
#
#   Rscript R/kn_l2d_cpl_build.R [--reference] CODE_DEST LIB_DEST
#
#   --reference  the same build WITHOUT the patch: the study's own code and simulators, built by the same builder into
#                folders of their own (lib_l2d_cpl_ref_*). It is the reference side of the old-path gate (R/kn_l2d_cpl_gate_old.R);
#                the study's own library is never touched.
#   CODE_DEST  new folder (lib_l2d_cpl_code): the study's landscape code copied and patched (R/kn_l2d_cpl_patch_lib.R)
#   LIB_DEST   new folder (lib_l2d_cpl_rvsim): the installed library `rvsim`, built from CODE_DEST with the study's own
#              builder (landscape/code/build_lib.R LIB HOME), so that rv_load_simulators() can check the library against
#              the sources of CODE_DEST (inst/sources.tsv)
# Refuses to overwrite either folder. Writes CODE_DEST/BUILD.tsv (sha256 of the patch, the code copy's tables, the
# library's sources.tsv and this script). Never touches the study's own library or landscape code.
# The patch adds the family and nothing else is changed; the old-path gates (R/kn_l2d_cpl_gate_old.R) test that.
args <- commandArgs(trailingOnly = TRUE)
reference <- "--reference" %in% args
args <- setdiff(args, "--reference")
if (length(args) != 2L) stop("usage: Rscript R/kn_l2d_cpl_build.R [--reference] CODE_DEST LIB_DEST", call. = FALSE)
study <- Sys.getenv("KN_STUDY", "")
if (!nzchar(study)) stop("Set KN_STUDY to the study folder.", call. = FALSE)
study <- normalizePath(study, mustWork = TRUE)
code_dest <- normalizePath(args[[1L]], mustWork = FALSE); lib_dest <- normalizePath(args[[2L]], mustWork = FALSE)
if (file.exists(code_dest) || file.exists(lib_dest)) stop("Refusing to overwrite: ", if (file.exists(code_dest)) code_dest else lib_dest, " exists.", call. = FALSE)
source(file.path(study, "R", "kn_l2d_cpl_patch_lib.R"))

made <- kn_cpl_make_code(code_dest, study = study, patch_file = if (reference) NULL else file.path(study, "R", "kn_l2d_cpl_landscape.patch"))
cat("code copy written:", code_dest, if (reference) "(reference: no patch)" else "(patched)", "\n")
if (!reference) print(made$patched)

# the study's own builder, run in a fresh process with the copy as ROUND_HOME (build_lib.R: LIBRARY HOME)
builder <- file.path(study, "landscape", "code", "build_lib.R")
env <- c(paste0("KN_STUDY=", study), paste0("KN_ALLOW=", paste(c(code_dest, dirname(lib_dest)), collapse = ":")))
status <- system2(file.path(R.home("bin"), "Rscript"), c(shQuote(builder), shQuote(lib_dest), shQuote(code_dest)), env = env)
if (!identical(status, 0L)) stop("The library build failed (exit ", status, ").", call. = FALSE)

ns <- loadNamespace("rvsim", lib.loc = lib_dest)
need <- c(if (!reference) "rv_cpl_parts_cpp", "rv_landscape_fitness_cpp", "rv_landscape_parts_cpp", "rv_landscape_viable_cpp", "rv_abm_alfak_cpp", "rv_abm_karst_cpp")
miss <- setdiff(need, getNamespaceExports(ns))
if (length(miss)) stop("The built library lacks: ", paste(miss, collapse = ", "), call. = FALSE)
if (reference && "rv_cpl_parts_cpp" %in% getNamespaceExports(ns)) stop("The reference library must not hold the new function.", call. = FALSE)
cat("library built:", lib_dest, "; exports checked:", paste(need, collapse = ", "), "\n")

src_tsv <- file.path(lib_dest, "rvsim", "sources.tsv")
b <- data.frame(item = c("patch", "R/kn_l2d_cpl_patch_lib.R", "R/kn_l2d_cpl_build.R", "SOURCES_ORIGINAL.tsv", "SOURCES_PATCHED.tsv", "library sources.tsv"),
                path = c("R/kn_l2d_cpl_landscape.patch", "R/kn_l2d_cpl_patch_lib.R", "R/kn_l2d_cpl_build.R",
                         file.path(code_dest, "SOURCES_ORIGINAL.tsv"), file.path(code_dest, "SOURCES_PATCHED.tsv"), src_tsv),
                stringsAsFactors = FALSE)
if (reference) b <- b[!b$item %in% c("patch", "SOURCES_PATCHED.tsv"), , drop = FALSE]
b$sha256 <- kn_cpl_sha256_file(ifelse(startsWith(b$path, "/"), b$path, file.path(study, b$path)))
b$path <- ifelse(startsWith(b$path, "/"), basename(b$path), b$path)
utils::write.table(b, file.path(code_dest, "BUILD.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(b)
cat("build done\n")
