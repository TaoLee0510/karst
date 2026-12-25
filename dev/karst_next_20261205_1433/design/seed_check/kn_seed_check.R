# C5a: the condition matrix, the pairing blocks, the base seeds and the seed
# collision check of design/DESIGN.md (sections 1, 2, 3, 4 and 6).
#
#   Rscript design/seed_check/kn_seed_check.R        (cwd: the study folder)
#
# Reads nothing. Writes design/seed_check/out/:
#   conditions_listing.tsv   the 75 conditions with block, set, sealed-only flag, extra rates
#   blocks_listing.tsv       the 28 pairing blocks
#   base_seeds.tsv           one row per base landscape (block x slot): replicate, seed, split,
#                            replaced_from, abm_alfak (TRUE: ABM-alfak runs it too)
#   register_check.tsv       the register's six checks (derivations of the copied w03 script)
#   derived_check.tsv        checks of the SHA-256 seeds derived from the design keys
#   counts.tsv               conditions, base landscapes, landscapes, populations, data sets
#   t0_draw.tsv              per base seed: the permutation of the eight possible first-time-point
#                            days (key t0|S) and the day drawn from the six starting candidates
#                            (DESIGN.md section 8); t0_table.tsv: base seeds per day and split
#   kn_seed_check.log        this script's printed output (written by the caller with tee)
# These listings are check outputs. The design tables themselves are made by C5b
# from DESIGN.md; C5b's tables must reproduce these listings.
#
# The register's derivations (function derive, the vectors bases, hist_ls and
# used_ls) are copied unchanged from
#   dev/beyond_prior_20261205_0433/w03/seed_check.R
#   sha256 c1eda4950139132d1035df9a6841a8408d1e8d0206e4d0232de73218bb95ef1a
# (kept beside this file as seed_check_w03_copy.R). Only the new seed range and
# the output differ.
suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))
out <- file.path("design", "seed_check", "out")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
tsv <- function(x, name) utils::write.table(x, file.path(out, name), sep = "\t", quote = FALSE, row.names = FALSE)

# ---- kn_seed (DEFINITION.md section 10) --------------------------------------
kn_seed <- function(key) {
  h <- vapply(enc2utf8(paste0("karst_next|", key)), digest::digest, "", algo = "sha256", serialize = FALSE,
              USE.NAMES = FALSE)
  v <- strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)
  as.integer(v %% 2147483647)
}
# the examples of DEFINITION.md section 12, Example E
ex <- c("ls|160001|0|J" = 575436360L, "ls|160001|0|levels" = 588804910L, "ls|160001|0|comp|1" = 2008053222L,
        "ls|160001|0|amp" = 1120558845L, "ls|160001|0|gate|1" = 1960479034L, "ls|160001|0|height" = 486908192L,
        "drv|160001|order" = 1127446570L, "drv|160001|iso" = 86145781L)
stopifnot(identical(kn_seed(names(ex)), unname(ex)))
cat("kn_seed reproduces the 8 values of DEFINITION.md Example E\n")

# ---- conditions (DESIGN.md section 2) ----------------------------------------
cond <- list()
add <- function(id, set, block, spec, sealed_only = FALSE, extra_rates = FALSE)
  cond[[length(cond) + 1L]] <<- data.frame(condition_id = id, set = set, block = block, specification = spec,
                                           sealed_only = sealed_only, extra_rates = extra_rates, stringsAsFactors = FALSE)
tag <- function(x) gsub(".", "p", as.character(x), fixed = TRUE)
# M-G controls
for (w in c(0.2, 0.4, 0.8, 1.6))
  add(paste0("G-w", tag(w)), "M-G controls", paste0("G-w", tag(w)), sprintf("existing family 0, wavelength %s", w),
      extra_rates = w == 0.8)
add("N-flat", "M-G controls", "N-flat", "existing family 4", extra_rates = TRUE)
# M-G global
for (J in 2:4) add(sprintf("MG-J%d-global", J), "M-G global", sprintf("J%dP4", J),
                   sprintf("J = %d, discrete wavelengths, gate global, eta 0.5, c 1", J), extra_rates = J == 3L)
# M-G patchy: Latin fraction (iJ - iL) mod 3 == 0 gets the extra rates
for (J in 2:4) for (L in c(2, 4, 8)) for (b in c("g", "s"))
  add(sprintf("MG-J%d-P%d-%s", J, L, b), "M-G patchy", sprintf("J%dP%d", J, L),
      sprintf("J = %d, discrete wavelengths, softmax gate at patch %d, tau %s, eta 0.5, c 1", J, L, if (b == "g") "0.3" else "0.1"),
      extra_rates = ((J - 2L) - match(L, c(2, 4, 8)) + 1L) %% 3L == 0L)
# M-G variants
add("MG-cont-P4-g", "M-G variants", "cont", "J drawn from 2:6, continuous wavelengths, softmax gate at patch 4, tau 0.3, eta 0.5, c 1")
add("MG-J3-P4-g-eqh", "M-G variants", "J3P4", "as MG-J3-P4-g with eta 0 (amplitudes kept)", extra_rates = TRUE)
add("MG-J3-P4-g-match", "M-G variants", "J3P4", "as MG-J3-P4-g with the matched-strength c")
# M-F
mf <- list(A = c("A:3@1.6", "A:8@0.4"), E = c("E:10@1.6", "E:40@0.4"), D = c("D:weak@0.8", "D:strong@0.8"),
           P = c("P:near@1.6", "P:far@0.4"), K = c("K:k1", "K:k4"), T = c("T:4@1.6", "T:12@0.4"),
           S = c("S:disjoint", "S:shared"))
for (f in names(mf)) {
  so <- f %in% c("T", "S")
  add(sprintf("MF-%s-c1", f), "M-F", paste0("MF-", f), paste("existing constructor,", mf[[f]][1]), so)
  add(sprintf("MF-%s-c2", f), "M-F", paste0("MF-", f), paste("existing constructor,", mf[[f]][2]), so)
  add(sprintf("MF-%s-P4-g", f), "M-F", paste0("MF-", f),
      sprintf("components %s and %s, softmax gate at patch 4, tau 0.3, eta 0.5, c 1", mf[[f]][1], mf[[f]][2]), so, TRUE)
  add(sprintf("MF-%s-P4-s", f), "M-F", paste0("MF-", f),
      sprintf("components %s and %s, softmax gate at patch 4, tau 0.1, eta 0.5, c 1", mf[[f]][1], mf[[f]][2]), so)
}
# M-D: fraction (b + k + e) mod 3 == 0 gets the extra rates
bgs <- c("G0p8", "J3P4g"); kinds <- c("chr", "ctx", "iso"); effs <- c("x1p3", "x2")
for (b in 1:2) for (k in 1:3) for (e in 1:2)
  add(sprintf("MD-%s-%s-%s", bgs[b], kinds[k], effs[e]), "M-D", c("G-w0p8", "J3P4")[b],
      sprintf("driver layer on %s: %s event, multiplier %s", c("G-w0p8", "MG-J3-P4-g")[b],
              c("chromosome", "context", "isolated")[k], c("1.3", "2")[e]),
      extra_rates = ((b - 1L) + (k - 1L) + (e - 1L)) %% 3L == 0L)
# M-X: all pairs of four fixed specifications, lower family code first
mx <- c(G = "G:0.4", T = "T:12@0.4", K = "K:k4", S = "S:shared")
pairs <- utils::combn(names(mx), 2L)
for (i in seq_len(ncol(pairs))) {
  p <- pairs[, i]
  add(paste0("MX-", p[1], p[2]), "M-X", paste0("MX-", p[1], p[2]),
      sprintf("components %s and %s, softmax gate at patch 4, tau 0.3, eta 0.5, c 1", mx[[p[1]]], mx[[p[2]]]),
      TRUE, extra_rates = i %in% c(1L, ncol(pairs)))
}
cond <- do.call(rbind, cond)
cond$index <- seq_len(nrow(cond))
stopifnot(nrow(cond) == 75L, !anyDuplicated(cond$condition_id),
          identical(as.integer(table(factor(cond$set, levels = unique(cond$set)))), c(5L, 3L, 18L, 3L, 28L, 12L, 6L)),
          sum(cond$sealed_only) == 14L)

# ---- blocks and base seeds (DESIGN.md section 3) ------------------------------
block_ids <- c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6", "N-flat",
               as.vector(t(outer(2:4, c(2, 4, 8), function(J, L) sprintf("J%dP%d", J, L)))),
               "cont", paste0("MF-", names(mf)), paste0("MX-", pairs[1, ], pairs[2, ]))
stopifnot(setequal(block_ids, cond$block), length(block_ids) == 28L)
blocks <- data.frame(block = seq_along(block_ids), block_id = block_ids, stringsAsFactors = FALSE)
blocks$sealed_only <- vapply(blocks$block_id, function(b) all(cond$sealed_only[cond$block == b]), logical(1))
stopifnot(vapply(blocks$block_id, function(b) length(unique(cond$sealed_only[cond$block == b])) == 1L, logical(1)))
blocks$n_conditions <- as.integer(table(factor(cond$block, levels = block_ids)))
blocks$conditions <- vapply(block_ids, function(b) paste(cond$condition_id[cond$block == b], collapse = ";"), "")
BASE <- 165000L
seed_of <- function(block, r) BASE + 100L * (block - 1L) + r
# slots 1-15 development, 16-30 sealed; reserves 31-40 (development) and 41-50 (sealed).
# A slot keeps its number when its base seed is replaced by a reserve replicate.
slots <- do.call(rbind, lapply(seq_len(nrow(blocks)), function(i) {
  r <- if (blocks$sealed_only[i]) 16:30 else 1:30
  data.frame(block = blocks$block[i], block_id = blocks$block_id[i], slot = r, replicate = r,
             split = ifelse(r <= 15L, "development", "sealed"), stringsAsFactors = FALSE)
}))
slots$base_seed <- seed_of(slots$block, slots$replicate)
slots$replaced_from <- NA_integer_

# ---- the register (copied derivations) -----------------------------------------
derive <- function(ls, patients = 1:8, scen = 1:14) {
  key <- ls %% 100000L
  abm <- as.numeric(ls) * 100 + rep(patients, each = length(ls))
  ds <- as.numeric(outer(outer(key * 1000L, 20L * patients, "+"), scen, "+"))
  list(landscape = ls, key = key, abm = abm, dataset = unique(c(ds, ds + 1, ds + 2)))
}
bases <- c(61000, 62000, 63000, 64000, 71000, 82000, seq(93000, 99000, 1000), seq(100000, 104000, 1000),
           111000, 112000, 131000, 141000, 151000)
hist_ls <- unique(c(71001:71015, 82001:82500, as.vector(outer(bases, 0:999, "+")),
                    276001:276100, 287001:287500, 333001:333040))
used_ls <- unique(c(71001:71015, 82001:82500, 61000+1:48, 62000+1:48, 63000+1:48, 64001:64012,
   93000+1:15, 94000+1:200, 95001:95028, 96001:96028, 97001:97200, 99001:99024,
   111001:111012, 112001:112012, 131001:131020, 141001:141010, 276001:276100, 287001:287300, 333001:333040))
# seed ranges used after the register was written (named in allowed documents):
#   105001-105015  beyond-the-prior study (PLAN_Ver4.md)
#   160001-160999  this study's calibration, prototypes, examples and pilot (DEFINITION.md section 10)
#   910001-949999  review round (Code/review/sim/design/10_design.R, 11_design_low_rate.R), full width
#   3000000-3999999 expansion (Code/expansion/design/10_conditions.R), full width
#   20261201-20261400 GRF targets of the families (rv_family_targets, seed + i)
later_ls <- c(105001:105015, 160001:160999, 910001:949999, 3000000:3999999, 20261201:20261400)
# old integer seeds that were passed to a landscape constructor (for the derived-seed check):
# the register's landscape seeds at full base width, and the later landscape seeds
old_landscape <- unique(c(hist_ls, 105001:105015, 160001:160999, 910001:919999,
                          as.vector(outer(3000000L + 10L * 1:570, 0:9, "+")), 20261201:20261400))

register_check <- function(new_ls, label) {
  n <- derive(new_ls)
  one <- function(h, basis) {
    r <- c(landscape = length(intersect(n$landscape, h$landscape)), key = length(intersect(n$key, h$key)),
           abm = length(intersect(n$abm, h$abm)), dataset = length(intersect(n$dataset, h$dataset)),
           cross_abm_dataset = length(intersect(n$abm, h$dataset)) + length(intersect(n$dataset, h$abm)),
           sealed_98000 = sum(new_ls %/% 1000 == 98))
    data.frame(new_seeds = label, n_new = length(new_ls), basis = basis, check = names(r), collisions = unname(r))
  }
  # The later ranges do not use the register's derivations (key = seed %% 100000, ABM seed =
  # seed x 100 + patient, data-set seed = key x 1000 + ...): their ABM and observation seeds are
  # their own formulas or identity-keyed. Only the integer itself is compared with them.
  rbind(one(derive(hist_ls), "register bases +0:999"), one(derive(used_ls), "narrow (index ranges actually used)"),
        data.frame(new_seeds = label, n_new = length(new_ls), basis = "ranges used after the register (the integer itself)",
                   check = "landscape", collisions = length(intersect(new_ls, later_ls))))
}

# ---- derived seeds ---------------------------------------------------------------
T_MAX <- 9L      # attempts 0..9 are checked; a landscape that needs more stops the builder (DESIGN.md 6)
J_MAX <- 6L
derived <- function(S) {
  g <- expand.grid(S = S, t = 0:T_MAX, stringsAsFactors = FALSE)
  ls_keys <- function(stream) sprintf("ls|%d|%d|%s", g$S, g$t, stream)
  k <- rbind(
    data.frame(kind = "J", S = g$S, key = ls_keys("J")),
    data.frame(kind = "levels", S = g$S, key = ls_keys("levels")),
    data.frame(kind = "amp", S = g$S, key = ls_keys("amp")),
    data.frame(kind = "height", S = g$S, key = ls_keys("height")),
    do.call(rbind, lapply(seq_len(J_MAX), function(j) data.frame(kind = "comp", S = g$S, key = ls_keys(paste0("comp|", j))))),
    do.call(rbind, lapply(seq_len(J_MAX), function(j) data.frame(kind = "gate", S = g$S, key = ls_keys(paste0("gate|", j))))),
    data.frame(kind = "drv_order", S = S, key = sprintf("drv|%d|order", S)),
    data.frame(kind = "drv_ctx", S = rep(S, 2L), key = sprintf("drv|%d|ctx|%d", rep(S, 2L), rep(1:2, each = length(S)))),
    data.frame(kind = "drv_iso", S = S, key = sprintf("drv|%d|iso", S)),
    data.frame(kind = "t0", S = S, key = sprintf("t0|%d", S)),
    do.call(rbind, lapply(c("abm_karst", "abm_alfak"), function(sim) do.call(rbind, lapply(c("r1", "r4", "r16"), function(rate)
      data.frame(kind = "pop", S = S, key = sprintf("pop|%d|%s|%s", S, sim, rate)))))))
  k$seed <- kn_seed(k$key)
  k
}
# base seeds to replace: any landscape-building seed (comp, comp + 1 for E and T, gate, height)
# that equals an old landscape seed, or a duplicate among the landscape-building seeds
reasons <- list()
bad_seeds <- function(d) {
  lb <- d[d$kind %in% c("comp", "gate", "height"), ]
  a <- lb[lb$seed %in% old_landscape, ]
  b <- lb[lb$kind == "comp" & (lb$seed + 1L) %in% old_landscape, ]
  dup <- unique(lb$seed[duplicated(lb$seed)])
  cdup <- do.call(rbind, lapply(dup, function(s) { x <- lb[lb$seed == s, ]; x$other <- paste(x$key, collapse = " = "); x[x$S == max(x$S), ][1L, ] }))
  rs <- rbind(if (nrow(a)) data.frame(base_seed = a$S, key = a$key, seed = a$seed, reason = "equals an old landscape seed"),
              if (nrow(b)) data.frame(base_seed = b$S, key = b$key, seed = b$seed, reason = "seed + 1 equals an old landscape seed"),
              if (length(dup)) data.frame(base_seed = cdup$S, key = cdup$other, seed = cdup$seed,
                                          reason = "two landscape-building keys give the same seed (the larger base seed is replaced)"))
  if (!is.null(rs)) reasons[[length(reasons) + 1L]] <<- rs
  sort(unique(rs$base_seed))
}
repeat {
  d <- derived(slots$base_seed)
  bad <- bad_seeds(d)
  if (!length(bad)) break
  for (S in bad) {
    i <- which(slots$base_seed == S)
    reserve <- if (slots$split[i] == "development") 31:40 else 41:50
    taken <- slots$replicate[slots$block == slots$block[i]]
    r_new <- setdiff(reserve, taken)[1L]
    if (is.na(r_new)) stop("no reserve replicate left in block ", slots$block_id[i], call. = FALSE)
    cat(sprintf("base seed %d (block %s, replicate %d) replaced by replicate %d\n", S, slots$block_id[i], slots$replicate[i], r_new))
    slots$replaced_from[i] <- S
    slots$replicate[i] <- r_new
    slots$base_seed[i] <- seed_of(slots$block[i], r_new)
  }
}
stopifnot(!anyDuplicated(slots$base_seed), all(slots$base_seed >= 165001L & slots$base_seed <= 170999L),
          nrow(slots) == 720L)

lb <- d[d$kind %in% c("comp", "gate", "height"), ]
dup_within <- function(x) sum(duplicated(x))
derived_check <- rbind(
  data.frame(check = "keys hashed (attempts 0-9, components and gates 1-6, driver, first day, population)", value = nrow(d)),
  data.frame(check = "component seeds equal to an old landscape seed", value = sum(d$seed[d$kind == "comp"] %in% old_landscape)),
  data.frame(check = "component seeds + 1 equal to an old landscape seed (E, T use seed + 1)",
             value = sum((d$seed[d$kind == "comp"] + 1L) %in% old_landscape)),
  data.frame(check = "gate or height seeds equal to an old landscape seed", value = sum(d$seed[d$kind %in% c("gate", "height")] %in% old_landscape)),
  data.frame(check = "duplicates among component, gate and height seeds", value = dup_within(lb$seed)),
  data.frame(check = "duplicates among all derived seeds (any kind)", value = dup_within(d$seed)),
  data.frame(check = "duplicates among population seeds", value = dup_within(d$seed[d$kind == "pop"])),
  data.frame(check = "derived seeds equal to a design base seed", value = sum(d$seed %in% slots$base_seed)),
  data.frame(check = "derived seeds equal to 0", value = sum(d$seed == 0L)),
  data.frame(check = "old landscape seeds compared (count)", value = length(old_landscape)),
  data.frame(check = "base seeds replaced by a reserve", value = sum(!is.na(slots$replaced_from))))
# duplicates of any kind, listed (a duplicate between two kinds is harmless unless both build a landscape)
dups <- d[d$seed %in% d$seed[duplicated(d$seed)], ]
dups <- dups[order(dups$seed), ]
tsv(dups, "derived_duplicates.tsv")

# ---- register checks ---------------------------------------------------------------
PILOT <- 160501:160510
reg <- rbind(register_check(slots$base_seed, "design base seeds in use (720)"),
             register_check(as.integer(unique(as.vector(outer(165000L + 100L * (0:27), 1:50, "+")))),
                            "design base seeds with reserves (28 blocks x 50)"),
             register_check(165001:170999, "whole range 165001-170999"))
# the pilot seeds lie inside this study's own range 160001-160999 by design; they must be outside
# the calibration seeds 160001-160200 and collide with nothing else
pil <- register_check(PILOT, "pilot base seeds 160501-160510")
pil_extra <- data.frame(new_seeds = "pilot base seeds 160501-160510", n_new = length(PILOT),
                        basis = c("calibration seeds 160001-160200", "ranges used after the register, without 160001-160999",
                                  "design base seeds with reserves"),
                        check = "landscape", collisions = c(length(intersect(PILOT, 160001:160200)),
                                                           length(intersect(PILOT, setdiff(later_ls, 160001:160999))),
                                                           length(intersect(PILOT, 165001:170999))))
reg <- rbind(reg, pil[!grepl("^ranges used after", pil$basis), ], pil_extra)
reasons <- if (length(reasons)) do.call(rbind, reasons) else data.frame(base_seed = integer(0), key = character(0), seed = integer(0), reason = character(0))
tsv(reasons, "replaced_reasons.tsv")
tsv(reg, "register_check.tsv")
tsv(derived_check, "derived_check.tsv")
tsv(cond[, c("index", "condition_id", "set", "block", "specification", "sealed_only", "extra_rates")], "conditions_listing.tsv")
tsv(blocks, "blocks_listing.tsv")
# ABM-alfak runs the first five slots of each half (slots 1-5 and 16-20); a replacement takes
# the place of the replicate it replaces
slots$abm_alfak <- slots$slot %in% c(1:5, 16:20)
stopifnot(all(tapply(slots$abm_alfak, list(slots$block, slots$split), sum) %in% c(5L, NA)))
tsv(slots, "base_seeds.tsv")

# ---- the day of the first time point (DESIGN.md section 8) -------------------------
# One permutation of the eight possible days per base seed; T0 is the first day of the
# permutation that is in the active candidate set. Starting set: the six days below.
T0_ALL <- c(30L, 60L, 120L, 240L, 480L, 960L, 1920L, 3840L)      # 30 x 2^k, k = 0..7
T0_START <- c(60L, 120L, 240L, 480L, 960L, 1920L)
t0_perm <- function(S) { set.seed(kn_seed(sprintf("t0|%d", S))); sample(T0_ALL) }
perms <- lapply(slots$base_seed, t0_perm)
t0 <- data.frame(block_id = slots$block_id, replicate = slots$replicate, split = slots$split, base_seed = slots$base_seed,
                 t0_seed = kn_seed(sprintf("t0|%d", slots$base_seed)),
                 permutation = vapply(perms, paste, "", collapse = ";"),
                 t0_start_set = vapply(perms, function(p) p[p %in% T0_START][1L], 1L), stringsAsFactors = FALSE)
tsv(t0, "t0_draw.tsv")
t0_tab <- as.data.frame(table(day = factor(t0$t0_start_set, levels = T0_START), split = t0$split), responseName = "base_seeds")
tsv(t0_tab, "t0_table.tsv")
cat("\n== first-time-point day drawn from the six starting candidates (base seeds) ==\n")
print(table(day = factor(t0$t0_start_set, levels = T0_START), split = t0$split))
dev_by_block <- table(t0$block_id[t0$split == "development"], factor(t0$t0_start_set[t0$split == "development"], levels = T0_START))
cat(sprintf("development base seeds per block and day: min %d, max %d; blocks with a day missing: %d of %d\n",
            min(dev_by_block), max(dev_by_block), sum(rowSums(dev_by_block == 0L) > 0L), nrow(dev_by_block)))

# ---- counts (DESIGN.md section 1) -----------------------------------------------------
n_dev <- ifelse(cond$sealed_only, 0L, 15L); n_seal <- 15L
kar <- n_dev + n_seal                         # ABM-Karst landscapes per condition
alf <- vapply(cond$block, function(b) sum(slots$abm_alfak[slots$block_id == b]), 1L)  # ABM-alfak: slots 1-5 and 16-20
stopifnot(identical(as.integer(alf), ifelse(cond$sealed_only, 0L, 5L) + 5L))
pops_r1 <- sum(kar + alf)
pops_extra <- 2L * sum((kar + alf)[cond$extra_rates])
pops_dev <- sum(n_dev + ifelse(cond$sealed_only, 0L, 5L)) + 2L * sum((n_dev + ifelse(cond$sealed_only, 0L, 5L))[cond$extra_rates])
N_DESIGNS <- 11L
counts <- data.frame(
  item = c("conditions", "conditions with a development half", "conditions sealed only", "conditions with the extra rates",
           "pairing blocks", "base landscapes (base seeds)", "base landscapes, development", "base landscapes, sealed",
           "landscapes (condition x base seed), ABM-Karst", "landscapes used by ABM-alfak",
           "populations at rate x1", "populations at x4 and x16", "populations, all", "populations, development",
           "observation designs", "data sets, all", "data sets, development",
           "baseline fits of stage 2 (3 methods, development)", "forecast units of stage 2 (development data sets x 6 methods x 3 horizons)"),
  value = c(nrow(cond), sum(!cond$sealed_only), sum(cond$sealed_only), sum(cond$extra_rates),
            nrow(blocks), nrow(slots), sum(slots$split == "development"), sum(slots$split == "sealed"),
            sum(kar), sum(alf), pops_r1, pops_extra, pops_r1 + pops_extra, pops_dev,
            N_DESIGNS, N_DESIGNS * (pops_r1 + pops_extra), N_DESIGNS * pops_dev,
            3L * N_DESIGNS * pops_dev, 18L * N_DESIGNS * pops_dev))
tsv(counts, "counts.tsv")

cat("\n== conditions per set ==\n"); print(table(factor(cond$set, levels = unique(cond$set)), extra_rates = cond$extra_rates))
cat("\n== blocks ==\n"); print(blocks[, c("block", "block_id", "sealed_only", "n_conditions")], row.names = FALSE)
cat("\n== base seeds ==\n")
cat(sprintf("in use: %d (development %d, sealed %d); range %d-%d\n", nrow(slots), sum(slots$split == "development"),
            sum(slots$split == "sealed"), min(slots$base_seed), max(slots$base_seed)))
cat("\n== register checks (collisions) ==\n"); print(reg, row.names = FALSE, right = FALSE)
cat("\n== derived seeds ==\n"); print(derived_check, row.names = FALSE, right = FALSE)
cat("\nduplicated derived seeds (all kinds):\n"); if (nrow(dups)) print(dups, row.names = FALSE) else cat("none\n")
cat("\n== counts ==\n"); print(counts, row.names = FALSE, right = FALSE)
cat("\nconditions with the extra rates:\n"); cat(paste(cond$condition_id[cond$extra_rates], collapse = ", "), "\n")
cat("\nbase seeds replaced, with the reason:\n"); if (nrow(reasons)) print(reasons, row.names = FALSE, right = FALSE) else cat("none\n")
ok <- all(reg$collisions == 0L) && all(derived_check$value[2:5] == 0L) &&
  derived_check$value[derived_check$check == "derived seeds equal to a design base seed"] == 0L &&
  derived_check$value[derived_check$check == "duplicates among population seeds"] == 0L
cat(if (ok) "\nSEED CHECK: PASS (0 collisions in every register check; 0 hits and 0 duplicates among the landscape-building seeds of the final base seeds)\n" else "\nSEED CHECK: FAIL, see the tables\n")
