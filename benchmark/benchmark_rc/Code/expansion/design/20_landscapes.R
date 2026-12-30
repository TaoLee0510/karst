# Part E, step E3 (second half): build the landscape objects of the expansion
# design with the E1 constructors (Code/review/sim/landscape/landscape.R).
#
#   Rscript expansion/design/20_landscapes.R [--force]      (cwd ROUND_HOME)
#
# Reads  BENCH_HOME/Results/expansion/design/landscapes.tsv (10_conditions.R)
#        BENCH_HOME/Results/expansion/families/family_targets_4w.tsv (families/targets.R)
#        BENCH_HOME/Code/expansion/families/params/{nk,subunit}.tsv
# Writes BENCH_HOME/Results/expansion/design/landscapes/<landscape_id>.rds, each object
#          carrying landscape_id, condition_id, landscape_seed and design_sha256 (the
#          sha256 of landscapes.tsv), which every consumer checks
#        BENCH_HOME/Results/expansion/design/landscapes_built.tsv (exploration replicates)
#          and landscapes_built_sealed.tsv (sealed replicates; written, not read before
#          the sealed split is opened): per landscape the founder's fitness, the sd of
#          its 44 one-step effects, the strength ratio, the viable share of the one-step
#          neighbours, the md5 of the object (+ .prov.tsv)
# Constructors:
#   G         rv_landscape_new("G", wavelength, seed)            (as U0)
#   A E D P T rv_landscape_at_strength(family, level, seed, targets_4w, reference wavelength)
#   N         rv_landscape_new("N", "flat", seed, targets 0.8 row)
#   K S       rv_landscape_new(family, level, seed, NULL, params = params/<nk|subunit>.tsv)
# Runs on the prebuilt simulators only (RVSIM_LIB). Refuses to overwrite
# unless --force and no expansion population exists.
args <- commandArgs(trailingOnly = TRUE)
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
out <- P$landscapes
if (length(list.files(file.path(P$populations, c("abm_alfak", "abm_karst")), pattern = "[.]rds$", recursive = TRUE)))
  stop("Expansion populations exist: the landscapes are frozen.", call. = FALSE)
if (dir.exists(out) && length(list.files(out)) && !("--force" %in% args))
  stop("The expansion landscapes exist; use --force to rebuild them.", call. = FALSE)
ex_require_rvsim()
source(file.path(P$home, "sim", "sim_api.R"))
rv_load_simulators()
for (f in c("rv_landscape_at_strength", "rv_read_family_params"))
  if (!exists(f, mode = "function")) stop(f, "() is missing: the E1 families are not installed", call. = FALSE)

design_file <- file.path(P$design, "landscapes.tsv")
targets_file <- file.path(P$families, "family_targets_4w.tsv")
param_files <- c(K = file.path(P$params, "nk.tsv"), S = file.path(P$params, "subunit.tsv"))
design_sha <- unname(ex_sha256(design_file))
land <- utils::read.delim(design_file, stringsAsFactors = FALSE,
                          colClasses = c(level = "character", strength = "character", wavelength = "character",
                                         reference_grf_wavelength = "character"))
targets_4w <- utils::read.delim(targets_file)
stopifnot(nrow(targets_4w) == 4L, setequal(targets_4w$wavelength, c(0.2, 0.4, 0.8, 1.6)))
t08 <- targets_4w[targets_4w$wavelength == 0.8, , drop = FALSE]
params <- lapply(param_files, rv_read_family_params)
if (dir.exists(out)) unlink(out, recursive = TRUE)
dir.create(out, recursive = TRUE)

founder <- rep(2L, 22L)
steps <- rv_one_step(founder)
build <- function(r) {
  switch(r$family,
         G = rv_landscape_new("G", r$wavelength, r$landscape_seed, NULL),
         A = , E = , D = , P = , T = rv_landscape_at_strength(r$family, r$level, r$landscape_seed, targets_4w,
                                                             as.numeric(r$reference_grf_wavelength)),
         N = rv_landscape_new("N", "flat", r$landscape_seed, t08),
         K = , S = rv_landscape_new(r$family, r$level, r$landscape_seed, NULL, params = params[[r$family]]),
         stop("Unknown family ", r$family, call. = FALSE))
}
rows <- vector("list", nrow(land))
for (i in seq_len(nrow(land))) {
  r <- land[i, ]
  x <- build(r)
  x$landscape_id <- r$landscape_id
  x$condition_id <- r$condition_id
  x$landscape_seed <- r$landscape_seed
  x$design_sha256 <- design_sha
  f <- rv_fitness(x, rbind(founder, steps))
  ok <- rv_viable(x, steps)
  file <- file.path(out, paste0(r$landscape_id, ".rds"))
  tmp <- paste0(file, ".tmp", Sys.getpid())
  saveRDS(x, tmp)
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  rows[[i]] <- data.frame(landscape_id = r$landscape_id, condition_id = r$condition_id, family = r$family,
                          split = r$split, landscape_seed = r$landscape_seed,
                          founder_fitness = f[1L], one_step_sd = stats::sd(f[-1L] - f[1L]),
                          strength_ratio = if (is.null(x$strength_ratio)) NA_real_ else x$strength_ratio,
                          viable_one_step = mean(ok), md5 = unname(tools::md5sum(file)), stringsAsFactors = FALSE)
}
built <- do.call(rbind, rows)
stopifnot(nrow(built) == nrow(land), all(is.finite(built$founder_fitness)), all(built$founder_fitness > 0))
inputs <- c(design_file, targets_file, param_files)
for (sp in c("explore", "sealed")) {
  name <- if (sp == "explore") "landscapes_built.tsv" else "landscapes_built_sealed.tsv"
  ex_write_tsv(built[built$split == sp, ], file.path(P$design, name))
  ex_prov(file.path(P$design, name), inputs)
}
# exploration replicates only on screen
s <- stats::aggregate(cbind(founder_fitness, one_step_sd, viable_one_step) ~ condition_id,
                      built[built$split == "explore", ], stats::median)
print(s, digits = 4)
cat(sprintf("built %d landscapes (%d explore, %d sealed)\n", nrow(built), sum(built$split == "explore"),
            sum(built$split == "sealed")))
