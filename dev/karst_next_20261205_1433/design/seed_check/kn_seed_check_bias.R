# kn_seed_check_bias.R -- the collision check of the new keys of the biased-sampling arm (BIAS_ARM.md 7.2, checks K1 to K6; package S, step S6, part 2).
#
#   Rscript design/seed_check/kn_seed_check_bias.R        (cwd: the study folder)
#
# Writes design/seed_check/out_bias/ (checks.tsv and the detail tables) and its log kn_seed_check_bias.log. The outputs of out/ and out_v4/ are not written.
# Reads: DEFINITION.md's Example E (typed below, with its source), design/tables/{populations,datasets,observation_designs,pilot_populations_ext}.tsv, design/tables/rate_pilot/pilot_rate_lit.tsv,
# design/seed_check/out/base_seeds.tsv, and the text of the code files for the key prefixes of K2. No population, no data set, no result.
# K3 DECIDES: any equal seed inside one population stops the work (nothing is replaced without a ruling, DESIGN.md 6.3). K4 is reported only.
Sys.setenv(KN_STUDY = normalizePath(".")); source(file.path(normalizePath("."), "R", "kn_boot_guard.R"))
study <- normalizePath("."); source(file.path(study, "R", "kn_tables_lib.R")); source(file.path(study, "R", "kn_bias_lib.R"))
out <- file.path(study, "design", "seed_check", "out_bias"); dir.create(out, showWarnings = FALSE)
sink(file.path(out, "kn_seed_check_bias.log"), split = TRUE)
options(width = 200)
tsv <- function(x, name) utils::write.table(x, file.path(out, name), sep = "\t", quote = FALSE, row.names = FALSE)
rd <- function(f, ...) utils::read.delim(file.path(study, f), stringsAsFactors = FALSE, ...)
checks <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { checks[nrow(checks) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
# the seed of a key for many keys at once: the same arithmetic as kn_seed (R/kn_tables_lib.R), the SHA-256 vectorised
seeds <- function(key) { h <- kb_sha256_text(paste0("karst_next|", key)); as.integer((strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647) }

# ---- K1: kn_seed reproduces the 8 values of DEFINITION.md Example E ------------------------------------------------------------------------
ex <- data.frame(key = c("ls|160001|0|J", "ls|160001|0|levels", "ls|160001|0|comp|1", "ls|160001|0|amp", "ls|160001|0|gate|1", "ls|160001|0|height", "drv|160001|order", "drv|160001|iso"),
                 seed = c(575436360L, 588804910L, 2008053222L, 1120558845L, 1960479034L, 486908192L, 1127446570L, 86145781L))   # landscape/DEFINITION.md, Example E
chk("K1 kn_seed reproduces the 8 values of DEFINITION.md Example E", identical(vapply(ex$key, kn_seed, 1L, USE.NAMES = FALSE), ex$seed) && identical(seeds(ex$key), ex$seed))

# ---- K2: the first field of every new key against the first fields of all existing keys -----------------------------------------------------------------
new_first <- c("bias_z", "obs_bias", "obs_bias_sub"); reserved_first <- c("bias_z2", "bias_field", "bias_field2"); deliberate <- "replay_pick"
design_6_2 <- c("ls", "levels", "comp", "amp", "gate", "height", "drv", "qual", "t0", "rate", "pop", "obs", "obs_sub", "pilot_obs", "fit", "fc", "boot")   # DESIGN.md 6.2
audit_found <- c("replay_pick", "patchiness", "expansion_qualify", "cor", "gate", "comp", "901_1")                                                          # BIAS_ARM.md 7.2, K2
dirs <- file.path(study, c("R", "landscape/code/sim", "design/tables", "design/seed_check"))
files <- unlist(lapply(dirs, list.files, pattern = "[.](R|r|sh|py|cpp|h|tsv|md)$", recursive = TRUE, full.names = TRUE))
mine <- files[grepl("bias", basename(files))]                       # the files of this arm (every one has "bias" in its name) hold the new keys
files <- files[!(files %in% mine) & !grepl("/out_bias/", files, fixed = TRUE)]
found <- unlist(lapply(files, function(f) { l <- tryCatch(readLines(f, warn = FALSE), error = function(e) character(0))
  m <- regmatches(l, gregexpr("[\"']([A-Za-z0-9_]+)[|]", l)); sub("^[\"']", "", sub("[|]$", "", unlist(m))) }))
ex_first <- sort(unique(c(design_6_2, audit_found, found)))
k2 <- data.frame(first_field = c(new_first, reserved_first, deliberate), kind = c(rep("new", 3), rep("reserved", 3), "deliberate"), stringsAsFactors = FALSE)
k2$in_existing <- k2$first_field %in% ex_first
tsv(data.frame(first_field = ex_first, from = ifelse(ex_first %in% design_6_2, "DESIGN.md 6.2", ifelse(ex_first %in% audit_found, "audit", "grep of the code"))), "k2_existing_first_fields.tsv"); tsv(k2, "k2_new_first_fields.tsv")
cat(sprintf("K2: %d files grepped; %d distinct first fields of existing keys (DESIGN.md 6.2: %d; audit: %d; found by the grep: %d)\n", length(files), length(ex_first), length(design_6_2), length(audit_found), length(unique(found))))
cat("existing first fields:", paste(ex_first, collapse = " "), "\n")
print(k2, row.names = FALSE)
chk("K2 no new or reserved first field is shared with an existing key; replay_pick is the one deliberate use of an existing prefix", !any(k2$in_existing[k2$kind != "deliberate"]) && k2$in_existing[k2$kind == "deliberate"],
    sprintf("shared: %s", paste(k2$first_field[k2$in_existing & k2$kind != "deliberate"], collapse = ",")))
chk("K2 the text replay_pick|datasets_bias is a key no existing code uses (no existing file writes it)", !any(vapply(files, function(f) any(grepl("replay_pick|datasets_bias", readLines(f, warn = FALSE), fixed = TRUE)), TRUE)))

# ---- the seeds ----------------------------------------------------------------------------------------------------------------------------------------------------------------
pops <- rd("design/tables/populations.tsv"); ds <- rd("design/tables/datasets.tsv", colClasses = c(train_days = "character", target_days = "character")); des <- rd("design/tables/observation_designs.tsv")
D <- sort(unique(des$depth)); stopifnot(length(D) == 3L, nrow(pops) == 3560L)
dk <- function(x) format(x, scientific = FALSE, trim = TRUE)
days_of <- split(ds, ds$population_id); lv <- KB$levels$level
new_keys <- function(P, t0) c(sprintf("obs_bias|%s|%s|%d|%s", P, dk(t0), D[3], lv), sprintf("obs_bias_sub|%s|%s|%d|%s", P, dk(t0), D[2], lv), sprintf("obs_bias_sub|%s|%s|%d|%s", P, dk(t0), D[1], lv))
fair_keys <- function(P, days) c(sprintf("obs|%s|%s|%d", P, dk(days), D[3]), sprintf("obs_sub|%s|%s|%d", P, dk(days), D[2]), sprintf("obs_sub|%s|%s|%d", P, dk(days), D[1]))
rows <- lapply(seq_len(nrow(pops)), function(i) {
  P <- pops$population_id[i]; d <- days_of[[P]]; days <- sort(unique(as.numeric(unlist(strsplit(c(d$train_days, d$target_days), ";", fixed = TRUE)))))
  list(nk = new_keys(P, pops$t0[i]), fk = fair_keys(P, days))
})
nk <- unlist(lapply(rows, `[[`, "nk")); nk_pop <- rep(seq_along(rows), vapply(rows, function(r) length(r$nk), 1L))
fk <- unlist(lapply(rows, `[[`, "fk")); fk_pop <- rep(seq_along(rows), vapply(rows, function(r) length(r$fk), 1L))
ns <- seeds(nk); fs <- seeds(fk)
cat(sprintf("new seeds %d (%d per population); fair observation seeds %d (%.1f per population)\n", length(ns), length(rows[[1]]$nk), length(fs), length(fs) / nrow(pops)))

# ---- K3: within each population, the 12 new seeds against each other and against the population's own fair seeds ------------------------------------
eq_new <- 0L; eq_fair <- 0L; hits <- list()
idx_n <- split(seq_along(ns), nk_pop); idx_f <- split(seq_along(fs), fk_pop)
for (i in seq_along(rows)) {
  a <- ns[idx_n[[as.character(i)]]]; b <- fs[idx_f[[as.character(i)]]]
  eq_new <- eq_new + sum(duplicated(a)); h <- a %in% b; eq_fair <- eq_fair + sum(h)
  if (any(h) || anyDuplicated(a)) hits[[length(hits) + 1L]] <- data.frame(population_id = pops$population_id[i], n_equal_within_new = sum(duplicated(a)), n_new_equal_fair = sum(h))
}
tsv(if (length(hits)) do.call(rbind, hits) else data.frame(population_id = character(0), n_equal_within_new = integer(0), n_new_equal_fair = integer(0)), "k3_hits.tsv")
chk("K3 within each population: 0 equal pairs among its 12 new seeds, and between them and its own obs / obs_sub seeds on every training and target day, all three depths", eq_new == 0L && eq_fair == 0L,
    sprintf("%d populations, %d equal pairs inside the new seeds, %d new seeds equal to an own fair seed", nrow(pops), eq_new, eq_fair))

# ---- K4: reported only ---------------------------------------------------------------------------------------------------------------------------------------------------
N <- length(ns); rep1 <- function(what, n_compared, hits, note = "") data.frame(what = what, n_compared = n_compared, hits = hits, expected_by_chance = signif(N * as.numeric(n_compared) / 2147483647, 2), note = note)
other <- fs %in% ns   # a fair seed of any population equal to a new seed; the hit counts only a different population
oth_hits <- 0L; if (any(other)) { ii <- which(other); for (j in ii) { m <- which(ns == fs[j]); oth_hits <- oth_hits + sum(nk_pop[m] != fk_pop[j]) } }
S <- rd("design/seed_check/out/base_seeds.tsv")$base_seed
g <- expand.grid(S = S, t = 0:9); lsk <- function(stream) sprintf("ls|%d|%d|%s", g$S, g$t, stream)
build <- seeds(c(lsk("height"), unlist(lapply(1:6, function(j) c(lsk(paste0("comp|", j)), lsk(paste0("gate|", j)))))))
pil <- unique(c(rd("design/tables/pilot_populations_ext.tsv")$pop_seed, rd("design/tables/rate_pilot/pilot_rate_lit.tsv")$pop_seed))
k4 <- rbind(
  rep1("each other: the new seeds that occur more than once among all new seeds", N, sum(duplicated(ns)), "pairs of different populations share a 31-bit seed by chance; two populations drawn with one seed are different populations"),
  rep1("all fair observation seeds of OTHER populations", length(fs), oth_hits),
  rep1("design base seeds 165001-170999", 5999, sum(ns %in% 165001:170999)), rep1("calibration and pilot base seeds 160001-160999", 999, sum(ns %in% 160001:160999)),
  rep1("the population seeds (distinct values among the 3,560 populations: one per base seed, generator and rate)", length(unique(pops$pop_seed)), sum(ns %in% pops$pop_seed)), rep1("population seeds of the pilots", length(pil), sum(ns %in% pil)),
  rep1("landscape-building seeds of the design (component, gate, height; attempts 0-9)", length(unique(build)), sum(ns %in% build)))
tsv(k4, "k4_reported.tsv"); cat("K4 (reported only):\n"); print(k4, row.names = FALSE, right = FALSE)
chk("K4 reported (no verdict): the table is written", file.exists(file.path(out, "k4_reported.tsv")))

# ---- K5: the score on a truth-free set -----------------------------------------------------------------------------------------------------------------------------------
F <- rep(2L, 22L); nb <- c(list(F), unlist(lapply(1:22, function(c) lapply(c(1L, 3L), function(v) { x <- F; x[c] <- v; x })), recursive = FALSE))
labs <- vapply(nb, paste, "", collapse = "."); stopifnot(length(labs) == 45L, all(grepl("^[0-9]+([.][0-9]+){21}$", labs)))
Z <- vapply(S, function(s) kb_score(s, labs), numeric(45L))      # 45 x 720
z <- as.vector(Z)
ks <- unname(stats::ks.test(z, "pnorm")$statistic)
r_nb <- stats::cor(rep(Z[1L, ], each = 44L), as.vector(Z[-1L, ]))             # founder against each of its 44 one-step neighbours, same base seed
r_seed <- stats::cor(as.vector(Z[, -ncol(Z)]), as.vector(Z[, -1L]))           # the same karyotype under two base seeds (consecutive in the table)
k5 <- data.frame(item = c("n_scores", "mean", "sd", "ks_distance", "cor_one_step_neighbours", "cor_two_base_seeds_same_karyotype"), value = c(length(z), mean(z), stats::sd(z), ks, r_nb, r_seed))
tsv(k5, "k5_stats.tsv"); print(k5, row.names = FALSE)
chk("K5 the score of the founder and its 44 neighbours for 720 base seeds: mean within +-0.02, SD within 0.98-1.02, KS distance <= 0.01, both correlations within +-0.02",
    abs(mean(z)) <= 0.02 && stats::sd(z) >= 0.98 && stats::sd(z) <= 1.02 && ks <= 0.01 && abs(r_nb) <= 0.02 && abs(r_seed) <= 0.02,
    sprintf("n %d mean %.4f sd %.4f KS %.4f r_nb %.4f r_seed %.4f", length(z), mean(z), stats::sd(z), ks, r_nb, r_seed))

# ---- K6: the six keys of Appendix C ----------------------------------------------------------------------------------------------------------------------------------------
Fl <- paste(rep(2, 22), collapse = "."); Gl <- paste(c(3, rep(2, 21)), collapse = "."); Hl <- paste(c(rep(2, 21), 1), collapse = ".")
want <- c(-1.646558225696, -0.800707879091, -0.808351781994, -0.266908678771, 0.962358809956, 0.926342450234)
got <- c(kb_score(165001L, c(Fl, Gl, Hl)), kb_score(165002L, c(Fl, Gl, Hl)))
chk("K6 the scores of the six keys of Appendix C equal to 1e-12", all(abs(got - want) < 1e-12), sprintf("max diff %.2e", max(abs(got - want))))
seed_want <- c(`obs_bias|abm_karst__G-w0p2__S165001__lit1|60|640|s0p5` = 1053863480L, `obs_bias|abm_karst__G-w0p2__S165001__lit1|60|640|s1` = 937127873L, `obs_bias|abm_karst__G-w0p2__S165001__lit1|60|640|s2` = 402013078L,
               `obs_bias|abm_karst__G-w0p2__S165001__lit1|60|640|miss` = 1845559163L, `obs_bias_sub|abm_karst__G-w0p2__S165001__lit1|60|220|s2` = 227904563L, `obs_bias_sub|abm_karst__G-w0p2__S165001__lit1|60|65|s2` = 332696443L,
               `obs|abm_karst__G-w0p2__S165001__lit1|60|640` = 1142519050L, `obs_sub|abm_karst__G-w0p2__S165001__lit1|60|220` = 1812323171L)
chk("K6 the 8 seeds of the table 'Seeds of the population abm_karst__G-w0p2__S165001__lit1 (T0 = 60)' of Appendix C", identical(unname(seeds(names(seed_want))), unname(seed_want)))
tsv(checks, "checks.tsv")
cat(sprintf("\n%d of %d checks pass\n", sum(checks$ok), nrow(checks)))
sink()
if (!all(checks$ok)) quit(status = 1L)
