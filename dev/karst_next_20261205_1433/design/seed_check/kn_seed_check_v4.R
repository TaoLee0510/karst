# C5a-V4: the rate draw, the counts and the collision check of the new population keys
# (design/DESIGN.md version 4: sections 1, 4, 6.2, 6.3, 8.1).
#
#   Rscript design/seed_check/kn_seed_check_v4.R        (cwd: the study folder)
#
# Reads design/seed_check/out/ (version 3.1, unchanged): base_seeds.tsv, conditions_listing.tsv,
# t0_draw.tsv; and the pop_seed column of the two pilot tables. Writes design/seed_check/out_v4/:
#   rate_draw.tsv        one row per base seed: slot, literature level, T0, ABM-alfak, r1 control
#   rate_lacking.tsv     per block: the level that the last group of each half lacks
#   rate_table.tsv       base seeds and ABM-Karst populations per level and split
#   rate_by_t0.tsv       base seeds per level, T0 and split
#   rate_by_group.tsv    distinct base seeds per landscape group (DESIGN.md 4), level and split
#   pop_seed_check.tsv   the collision check; pop_seed_hits.tsv lists every hit
#   counts_v4.tsv        populations and data sets of version 4
#   properties.tsv       the properties the draw must have
# kn_seed_check.R (version 3.1) and its outputs are not changed: two manifests hash them.
suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))
src <- file.path("design", "seed_check", "out"); out <- file.path("design", "seed_check", "out_v4")
dir.create(out, showWarnings = FALSE)
tsv <- function(x, name) utils::write.table(x, file.path(out, name), sep = "\t", quote = FALSE, row.names = FALSE)
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE)
kn_seed <- function(key) {                                     # DEFINITION.md section 10
  h <- vapply(enc2utf8(paste0("karst_next|", key)), digest::digest, "", algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)
  as.integer((strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647)
}
stopifnot(kn_seed("ls|160001|0|J") == 575436360L, kn_seed("drv|160001|iso") == 86145781L)   # DEFINITION.md Example E
LIT <- c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, lit4 = 0.01)
ACTIVE <- c(30L, 60L)
slots <- rd(file.path(src, "base_seeds.tsv")); cond <- rd(file.path(src, "conditions_listing.tsv")); t0 <- rd(file.path(src, "t0_draw.tsv"))
stopifnot(nrow(slots) == 720L, nrow(cond) == 75L, sum(cond$extra_rates) == 23L)

# ---- the rate draw (DESIGN.md 4.2) ------------------------------------------------------------
perm <- function(key, n) { set.seed(kn_seed(key)); sample.int(n) }
lacking <- function(block_id) perm(sprintf("rate|%s|lack", block_id), 4L)[1:2]   # development, sealed
draw_half <- function(block_id, half) {                        # 15 level numbers, in slot order
  lack <- lacking(block_id)[match(half, c("development", "sealed"))]
  rest <- setdiff(1:4, lack)                                   # increasing
  c(unlist(lapply(1:3, function(g) perm(sprintf("rate|%s|%s|%d", block_id, half, g), 4L))),
    rest[perm(sprintf("rate|%s|%s|4", block_id, half), 3L)])
}
slots$rate_id <- NA_character_
for (b in unique(slots$block_id)) for (h in unique(slots$split[slots$block_id == b])) {
  i <- which(slots$block_id == b & slots$split == h); i <- i[order(slots$slot[i])]
  stopifnot(identical(slots$slot[i], if (h == "development") 1:15 else 16:30))
  slots$rate_id[i] <- names(LIT)[draw_half(b, h)]
}
slots$beta <- unname(LIT[slots$rate_id])
p <- strsplit(t0$permutation[match(slots$base_seed, t0$base_seed)], ";")
slots$t0 <- vapply(p, function(x) { x <- as.integer(x); x[x %in% ACTIVE][1L] }, 1L)
slots$r1_control <- slots$block_id %in% cond$block[cond$extra_rates]
tsv(slots[, c("block", "block_id", "slot", "replicate", "split", "base_seed", "abm_alfak", "rate_id", "beta", "r1_control", "t0")], "rate_draw.tsv")
bl <- unique(slots[, c("block", "block_id")]); lk <- t(vapply(bl$block_id, lacking, integer(2)))
two <- bl$block_id %in% slots$block_id[slots$split == "development"]
tsv(data.frame(bl, development_lacks = ifelse(two, paste0("lit", lk[, 1]), NA), sealed_lacks = paste0("lit", lk[, 2])), "rate_lacking.tsv")

f <- factor(slots$rate_id, names(LIT)); bh <- paste(slots$block_id, slots$split)
n_bh <- table(bh, f); n_b <- table(slots$block_id, f); al <- slots$abm_alfak; n_al <- table(bh[al], f[al])
first4 <- slots$slot %in% c(1:4, 16:19)
props <- data.frame(property = c("block x half: every level 3 or 4 times, exactly one level 3 times",
  "two-half block: every level 7 or 8 times", "slots 1-4 and 16-19: every level exactly once",
  "ABM-alfak (5 slots of a half): every level at least once, one level twice", "T0 is 30 or 60 for every base seed"),
  ok = c(all(n_bh %in% 3:4) && all(rowSums(n_bh == 3L) == 1L), all(n_b[bl$block_id[two], ] %in% 7:8), all(table(bh[first4], f[first4]) == 1L),
         all(n_al %in% 1:2) && all(rowSums(n_al == 2L) == 1L), all(slots$t0 %in% ACTIVE)))
tsv(props, "properties.tsv")

# ---- counts --------------------------------------------------------------------------------------
cl <- cond[, c("condition_id", "set", "block", "extra_rates")]; names(cl)[3] <- "block_id"
L <- merge(cl, slots, by = "block_id")   # landscapes: condition x base seed
stopifnot(nrow(L) == 2040L)
pops <- rbind(data.frame(L, generator = "abm_karst"), data.frame(L[L$abm_alfak, ], generator = "abm_alfak"))
ctl <- pops[pops$extra_rates, ]; ctl$rate_id <- "r1"
dev <- function(x) sum(x$split == "development"); nm <- nrow(pops); nr <- nrow(ctl); nd <- dev(pops) + dev(ctl)
tsv(data.frame(item = c("base landscapes", "populations at lit1-lit4", "populations at lit1-lit4, development", "conditions with the r1 control",
  "of these with a development half", "base seeds with an r1 control population", "of these development", "r1 control populations", "r1 control populations, development",
  "populations, all", "populations, development", "data sets, all (11 designs)", "data sets, development",
  "baseline fits of stage 2 (3 methods, development)", "forecast units of stage 2 (development data sets x 6 methods x 3 horizons)",
  "oracle fits (5 variants x 2 initial states x 9 designs), development lit populations, upper limit", "the same on the development r1 controls"),
  value = c(nrow(slots), nm, dev(pops), sum(cond$extra_rates), sum(cond$extra_rates & !cond$sealed_only), sum(slots$r1_control), dev(slots[slots$r1_control, ]),
            nr, dev(ctl), nm + nr, nd, 11L * (nm + nr), 11L * nd, 33L * nd, 198L * nd, 90L * dev(pops), 90L * dev(ctl))), "counts_v4.tsv")
tab <- as.data.frame(table(rate_id = f, split = slots$split), responseName = "base_seeds")
for (g in c("abm_karst", "abm_alfak")) { x <- pops[pops$generator == g, ]
  tab[[paste0("populations_", g)]] <- as.vector(table(factor(x$rate_id, names(LIT)), x$split)) }
tsv(tab, "rate_table.tsv")
tsv(as.data.frame(table(rate_id = f, t0 = slots$t0, split = slots$split), responseName = "base_seeds"), "rate_by_t0.tsv")
grp <- c("M-G controls" = "controls", "M-G global" = "controls", "M-G patchy" = "patchy", "M-G variants" = "patchy", "M-D" = "driver", "M-F" = "other families", "M-X" = "other families")
both <- rbind(pops, ctl); both <- both[both$generator == "abm_karst", ]
both$group <- factor(grp[both$set], c("controls", "patchy", "driver", "other families"))
u <- unique(both[, c("group", "rate_id", "split", "base_seed")])
tsv(as.data.frame(table(group = u$group, rate_id = factor(u$rate_id, c(names(LIT), "r1")), split = u$split), responseName = "base_seeds"), "rate_by_group.tsv")

# ---- collision check of pop|S|generator|lit1..4 -----------------------------------------------------
k <- expand.grid(S = slots$base_seed, generator = c("abm_karst", "abm_alfak"), rate_id = names(LIT), stringsAsFactors = FALSE)
k$key <- sprintf("pop|%d|%s|%s", k$S, k$generator, k$rate_id); k$seed <- kn_seed(k$key)
m <- match(k$S, slots$base_seed)
k$in_use <- k$rate_id == slots$rate_id[m] & (k$generator == "abm_karst" | slots$abm_alfak[m])
stopifnot(nrow(k) == 5760L, sum(k$in_use) == 720L + sum(slots$abm_alfak))
# register vectors: copied unchanged from kn_seed_check.R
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
later_ls <- c(105001:105015, 160001:160999, 910001:949999, 3000000:3999999, 20261201:20261400)
old_landscape <- unique(c(hist_ls, 105001:105015, 160001:160999, 910001:919999,
                          as.vector(outer(3000000L + 10L * 1:570, 0:9, "+")), 20261201:20261400))
h <- derive(hist_ls)
# the design's other keys, as in kn_seed_check.R derived(): attempts 0-9, components and gates 1-6
S <- slots$base_seed; g <- expand.grid(S = S, t = 0:9)
lsk <- function(stream) sprintf("ls|%d|%d|%s", g$S, g$t, stream)
build <- c(lsk("height"), unlist(lapply(1:6, function(j) c(lsk(paste0("comp|", j)), lsk(paste0("gate|", j))))))
other <- c(lsk("J"), lsk("levels"), lsk("amp"), sprintf("drv|%d|order", S), sprintf("drv|%d|ctx|%d", rep(S, 2L), rep(1:2, each = length(S))),
           sprintf("drv|%d|iso", S), sprintf("t0|%d", S))
oldpop <- as.vector(outer(S, as.vector(outer(c("abm_karst", "abm_alfak"), c("r1", "r4", "r16"), paste, sep = "|")), function(s, x) sprintf("pop|%d|%s", s, x)))
stopifnot(length(build) + length(other) + length(oldpop) == 123120L)
ratek <- c(sprintf("rate|%s|lack", bl$block_id), as.vector(outer(unique(bh), 1:4, function(x, y) sprintf("rate|%s|%d", sub(" ", "|", x), y))))
pilot <- unique(c(rd("design/tables/pilot_populations_ext.tsv")$pop_seed, rd("design/tables/rate_pilot/pilot_rate_lit.tsv")$pop_seed))
r1_seed <- kn_seed(oldpop[grepl("[|]r1$", oldpop)])
hits <- list()
chk <- function(kind, what, v) {
  i <- k$seed %in% v
  if (any(i)) hits[[length(hits) + 1L]] <<- data.frame(check = what, k[i, c("key", "seed", "in_use")])
  data.frame(kind = kind, check = what, n_compared = length(unique(v)), hits_all_5760 = sum(i), hits_in_use = sum(i & k$in_use),
             expected_by_chance = signif(as.numeric(nrow(k)) * length(unique(v)) / 2147483647, 2))
}
dup <- k$seed[duplicated(k$seed)]
res <- rbind(
  chk("decides (keys in use)", "each other (seeds that occur more than once)", dup),
  chk("decides (keys in use)", "population seeds r1 of the 720 base seeds", r1_seed),
  chk("decides (keys in use)", "population seeds of the pilots (r1, r4, r16, lit1-lit4)", pilot),
  chk("decides (keys in use)", "landscape-building seeds of the design (component, gate, height; attempts 0-9)", kn_seed(build)),
  chk("decides (keys in use)", "design base seeds 165001-170999", 165001:170999),
  chk("decides (keys in use)", "calibration and pilot base seeds 160001-160999", 160001:160999),
  chk("decides (keys in use)", "old landscape seeds", old_landscape),
  chk("reported", "population seeds r4 and r16 (no longer used)", kn_seed(oldpop[!grepl("[|]r1$", oldpop)])),
  chk("reported", "other design seeds (J, levels, amp, driver, t0)", kn_seed(other)),
  chk("reported", "seeds of the rate draw (rate keys)", kn_seed(ratek)),
  chk("reported", "register ABM seeds (landscape x 100 + patient)", h$abm),
  chk("reported", "register data-set seeds", h$dataset),
  chk("reported", "ranges used after the register, full width", later_ls))
stopifnot(!anyDuplicated(kn_seed(ratek)))
tsv(res, "pop_seed_check.tsv")
tsv(if (length(hits)) do.call(rbind, hits) else data.frame(check = character(0), key = character(0), seed = integer(0), in_use = logical(0)), "pop_seed_hits.tsv")
options(width = 200)
for (n in c("properties", "counts_v4", "rate_table", "rate_by_t0", "rate_by_group", "rate_lacking", "pop_seed_check", "pop_seed_hits")) {
  cat("\n==", n, "\n"); x <- rd(file.path(out, paste0(n, ".tsv"))); if (nrow(x)) print(x, row.names = FALSE, right = FALSE) else cat("none\n") }
# A key that is not in use seeds nothing, so the verdict is on the keys in use. The first version of this line asked for
# 0 hits among all 5,760 keys; that form is printed too (log/C5a_V4.md).
d <- res[res$kind == "decides (keys in use)", ]
cat(sprintf("\nRate draw: %s\nDeciding checks, the %d keys in use: %s\nDeciding checks, all 5,760 keys: %d hits\n", if (all(props$ok)) "PASS" else "FAIL",
            sum(k$in_use), if (all(d$hits_in_use == 0L)) "PASS (0 hits)" else "FAIL", sum(d$hits_all_5760)))
