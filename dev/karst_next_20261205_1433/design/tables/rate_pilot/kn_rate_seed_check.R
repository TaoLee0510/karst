# Seed check of the literature-rate pilot (design/RATE_PILOT.md 3.2; procedure of DESIGN.md 6.3). The 52 new population seeds
# kn_seed("pop|S|generator|lit_i") are compared, as integers, with
#   (1) each other (52 distinct keys, 52 distinct values),
#   (2) every population seed of the design tables and of the existing pilot tables (design/tables/*.tsv, pop_seed),
#   (3) the landscape-building, driver, first-day and population seeds derived for the 720 design base seeds and the 10 pilot base seeds
#       (the key list of design/seed_check/kn_seed_check.R `derived()`, attempts 0-9, J_MAX 6),
#   (4) the register's landscape seeds (old_landscape, hist_ls) and later ranges, and the register's ABM seeds (landscape x 100 + patient)
#       and data-set seeds (derive() of the copied register check),
#   (5) the design base seeds 165001-170999 and the calibration seeds 160001-160200.
# The vectors of the register are copied unchanged from design/seed_check/kn_seed_check.R lines 128-150 (hash of that file in the manifest).
# Writes <out>/seed_check.tsv. Returns the number of hits (a hit is reported to the main session, nothing is redrawn).
kt_rate_seed_check <- function(study, out_dir, cond) {
  new <- do.call(rbind, lapply(names(KT$rates_lit), function(r) rbind(
    data.frame(S = KT$pilot_seeds, generator = "abm_karst", rate_id = r, stringsAsFactors = FALSE),
    data.frame(S = KT$pilot_seeds[1:3], generator = "abm_alfak", rate_id = r, stringsAsFactors = FALSE))))
  new$key <- sprintf("pop|%d|%s|%s", new$S, new$generator, new$rate_id); new$seed <- kn_seed(new$key)
  stopifnot(nrow(new) == 52L)
  derive <- function(ls, patients = 1:8, scen = 1:14) {
    key <- ls %% 100000L; abm <- as.numeric(ls) * 100 + rep(patients, each = length(ls))
    ds <- as.numeric(outer(outer(key * 1000L, 20L * patients, "+"), scen, "+"))
    list(landscape = ls, key = key, abm = abm, dataset = unique(c(ds, ds + 1, ds + 2))) }
  bases <- c(61000, 62000, 63000, 64000, 71000, 82000, seq(93000, 99000, 1000), seq(100000, 104000, 1000), 111000, 112000, 131000, 141000, 151000)
  hist_ls <- unique(c(71001:71015, 82001:82500, as.vector(outer(bases, 0:999, "+")), 276001:276100, 287001:287500, 333001:333040))
  later_ls <- c(105001:105015, 160001:160999, 910001:949999, 3000000:3999999, 20261201:20261400)
  old_landscape <- unique(c(hist_ls, 105001:105015, 160001:160999, 910001:919999, as.vector(outer(3000000L + 10L * 1:570, 0:9, "+")), 20261201:20261400))
  h <- derive(hist_ls)
  bs <- utils::read.delim(file.path(study, "design", "tables", "base_seeds.tsv"))$base_seed
  S <- c(bs, KT$pilot_seeds)
  g <- expand.grid(S = S, t = 0:9)
  ls_keys <- function(stream) sprintf("ls|%d|%d|%s", g$S, g$t, stream)
  keys <- c(ls_keys("J"), ls_keys("levels"), ls_keys("amp"), ls_keys("height"),
            unlist(lapply(1:6, function(j) c(ls_keys(paste0("comp|", j)), ls_keys(paste0("gate|", j))))),
            sprintf("drv|%d|order", S), sprintf("drv|%d|ctx|%d", rep(S, 2L), rep(1:2, each = length(S))), sprintf("drv|%d|iso", S), sprintf("t0|%d", S),
            as.vector(outer(S, as.vector(outer(c("abm_karst", "abm_alfak"), c("r1", "r4", "r16"), paste, sep = "|")), function(s, x) sprintf("pop|%d|%s", s, x))))
  derived <- kn_seed(keys)
  tabs <- list.files(file.path(study, "design", "tables"), pattern = "[.]tsv$", full.names = TRUE)
  popseeds <- unique(unlist(lapply(tabs, function(f) { x <- tryCatch(utils::read.delim(f, nrows = 1L), error = function(e) NULL)
    if (!is.null(x) && "pop_seed" %in% names(x)) utils::read.delim(f)$pop_seed else NULL })))
  chk <- function(what, vals) data.frame(check = what, n_compared = length(vals), hits = sum(new$seed %in% vals), stringsAsFactors = FALSE)
  res <- rbind(
    data.frame(check = "52 keys, distinct", n_compared = nrow(new), hits = nrow(new) - length(unique(new$key)), stringsAsFactors = FALSE),
    data.frame(check = "52 seeds, distinct", n_compared = nrow(new), hits = nrow(new) - length(unique(new$seed)), stringsAsFactors = FALSE),
    chk("population seeds of the design and pilot tables", popseeds),
    chk("derived seeds of the 730 base seeds (landscape, driver, T0, population r1/r4/r16)", derived),
    chk("register landscape seeds (hist_ls)", hist_ls), chk("old landscape seeds incl. later ranges", old_landscape), chk("later ranges (the integers)", later_ls),
    chk("register ABM seeds (landscape x 100 + patient)", h$abm), chk("register data-set seeds", h$dataset),
    chk("design base seeds 165001-170999", 165001:170999), chk("calibration seeds 160001-160200", 160001:160200))
  kt_write_tsv(res, file.path(out_dir, "seed_check.tsv"))
  sum(res$hits)
}
