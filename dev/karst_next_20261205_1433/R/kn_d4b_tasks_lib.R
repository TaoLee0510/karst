# kn_d4b_tasks_lib.R -- the task table of step 1.9 (the O-L1b fit array) and the pilot rule of step 1.8 (PLAN_Ver6 11.4;
# design/D1b_OL1B.md 5; ruling 2 of log/D2b_A.md: step 1.5 writes the maker, 1.6 audits it, 1.7 runs it).
#
# Pure functions on rows already taken through the split guard (no read, no write). Rows are made by RUN-2's own builders
# (R/kn_run2_lib.R: kn_run2_rows, kn_run2_finish), so the table has the columns and the row format the runner
# (R/kn_run2_task.R) reads: one fit per row, ids <dataset_id>__fit__karst__<arm>__O-L1b / __O-L1b_B7b, arm "oracle" (r1:
# "both"), beta_fit = the population's own rate, seed key fit|<dataset_id>|karst|<variant>, purpose "D2b", split kept.
# Needs, sourced by the caller: R/kn_run2_lib.R, R/kn_measures.R (km_group_of).

KD4BK <- list(
  version = "D4b-tasks Ver1",
  purpose = "D2b",                                                       # ruling 2 of log/D2b_A.md: kn_run2_rows(..., "fit", "D2b", ...)
  variants = c("O-L1b", "O-L1b+B7b"),
  groups = c("chr", "ctx", "iso"),                                       # note 2: where O-L1b is defined
  rates = c("lit1", "lit2", "lit3", "r1"),                               # note 5: main lit1-3 and r1; never lit4
  # note 5, the counts the table must reproduce (data sets per group and rate; base landscapes per group, main and r1)
  n_datasets = rbind(chr = c(lit1 = 198L, lit2 = 162L, lit3 = 180L, r1 = 180L),
                     ctx = c(lit1 = 198L, lit2 = 162L, lit3 = 180L, r1 = 180L),
                     iso = c(lit1 = 198L, lit2 = 162L, lit3 = 180L, r1 = 360L)),
  n_base_main = c(chr = 23L, ctx = 23L, iso = 23L),
  n_base_r1 = c(chr = 15L, ctx = 15L, iso = 30L),
  n_fits = 4680L, n_fits_main = 3240L, n_fits_r1 = 1440L, n_datasets_all = 2340L,
  pilot_per_cell = 2L                                                    # data sets per group x rate x generator (both variants each)
)

# The data sets of step 1.9: development (the caller's rows), two time points, group chr, ctx or iso, rate lit1-3 or r1.
kd4b_task_datasets <- function(ds) {
  g <- km_group_of(ds$condition_id)
  ds[ds$n_tp == 2L & g %in% KD4BK$groups & ds$rate_id %in% KD4BK$rates, , drop = FALSE]
}

# The task table: both variants on every data set of kd4b_task_datasets, through RUN-2's builders.
kd4b_task_table <- function(ds) {
  d <- kd4b_task_datasets(ds)
  if (!nrow(d)) stop("no data set of step 1.9 among the rows given", call. = FALSE)
  kn_run2_finish(lapply(KD4BK$variants, function(v) kn_run2_rows(d, "fit", KD4BK$purpose, "karst", "oracle", v)))
}

# The checks of note 5 against the table (one row per item; status PASS / FAIL). A FAIL stops the maker (no table written).
kd4b_task_check <- function(tab) {
  g <- km_group_of(tab$condition_id)
  item <- character(0); plan <- integer(0); have <- integer(0)
  add <- function(i, p, h) { item <<- c(item, i); plan <<- c(plan, as.integer(p)); have <<- c(have, as.integer(h)) }
  add("fits", KD4BK$n_fits, nrow(tab))
  add("fits, main (lit1-3)", KD4BK$n_fits_main, sum(tab$rate_id != "r1"))
  add("fits, r1", KD4BK$n_fits_r1, sum(tab$rate_id == "r1"))
  add("data sets", KD4BK$n_datasets_all, length(unique(tab$dataset_id)))
  for (v in KD4BK$variants) add(paste("fits of", v), KD4BK$n_fits / 2L, sum(tab$variant == v))
  for (gr in KD4BK$groups) for (r in KD4BK$rates) {
    x <- tab[g %in% gr & tab$rate_id == r, , drop = FALSE]
    add(sprintf("data sets %s %s", gr, r), KD4BK$n_datasets[gr, r], length(unique(x$dataset_id)))
    for (v in KD4BK$variants) add(sprintf("fits %s %s %s", gr, r, v), KD4BK$n_datasets[gr, r], sum(x$variant == v))
  }
  for (gr in KD4BK$groups) {
    add(sprintf("base landscapes %s main", gr), KD4BK$n_base_main[[gr]], length(unique(tab$base_seed[g %in% gr & tab$rate_id != "r1"])))
    add(sprintf("base landscapes %s r1", gr), KD4BK$n_base_r1[[gr]], length(unique(tab$base_seed[g %in% gr & tab$rate_id == "r1"])))
  }
  # the row format: every data set has both variants once; arm, rate, seed key, id, purpose, split
  per <- table(factor(tab$dataset_id), factor(tab$variant, levels = KD4BK$variants))
  add("data sets without exactly one row of each variant", 0L, sum(apply(per, 1L, function(r) any(r != 1L))))
  add("rows outside chr, ctx, iso or lit1-3, r1, or not two time points", 0L,
      sum(!(g %in% KD4BK$groups) | !(tab$rate_id %in% KD4BK$rates) | tab$n_tp != 2L))
  add("rows whose arm is not oracle (lit1-3) / both (r1)", 0L, sum(tab$arm != ifelse(tab$rate_id == "r1", "both", "oracle")))
  add("rows whose beta_fit is not the own rate", 0L, sum(!(abs(tab$beta_fit - tab$beta_own) <= 1e-12 * tab$beta_own)))
  add("rows whose id or seed key is not RUN-2's", 0L,
      sum(tab$row_id != kn_run2_fit_id(tab$dataset_id, "karst", tab$arm, tab$variant) |
          tab$seed_key != kn_run2_fit_seed_key(tab$dataset_id, "karst", tab$variant)))
  add("rows of another kind, method or purpose, or not development", 0L,
      sum(tab$kind != "fit" | tab$method != "karst" | tab$purpose != KD4BK$purpose | tab$split != "development"))
  data.frame(item = item, plan = plan, table = have, status = ifelse(plan == have, "PASS", "FAIL"), stringsAsFactors = FALSE)
}

# The pilot of step 1.8 (PLAN_Ver6 11.4: about 100 O-L1b fits, with and without B7b, over rate levels and generators; rows
# of the production table, kept): per group x rate x generator, the data sets of the cell sorted by id (radix), permuted by
# sample.int after set.seed(kn_run2_seed("d4b_pilot|<group>|<rate>|<generator>")) (SHA-256 of the key; Mersenne-Twister,
# Inversion, Rejection; the caller's random state restored), the first KD4BK$pilot_per_cell taken, with both variants. With
# 3 groups x 4 rates x 2 generators that is 96 fits. Returns the rows of `tab` (task numbers of the production table).
kd4b_pilot <- function(tab, per_cell = KD4BK$pilot_per_cell) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE) else NULL
  kind <- RNGkind()
  on.exit({
    do.call(RNGkind, as.list(kind))
    if (had) assign(".Random.seed", old, envir = globalenv()) else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv())
  }, add = TRUE)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  g <- km_group_of(tab$condition_id)
  pick <- character(0); cells <- list()
  for (gr in KD4BK$groups) for (r in KD4BK$rates) for (gen in sort(unique(tab$generator), method = "radix")) {
    ids <- sort(unique(tab$dataset_id[g %in% gr & tab$rate_id == r & tab$generator == gen]), method = "radix")
    key <- paste("d4b_pilot", gr, r, gen, sep = "|")
    if (length(ids)) {
      set.seed(kn_run2_seed(key))
      take <- ids[sample.int(length(ids))][seq_len(min(per_cell, length(ids)))]
    } else take <- character(0)
    pick <- c(pick, take)
    cells[[length(cells) + 1L]] <- data.frame(group = gr, rate_id = r, generator = gen, n_datasets_cell = length(ids),
                                              n_taken = length(take), seed_key = key, stringsAsFactors = FALSE)
  }
  rows <- tab[tab$dataset_id %in% pick, , drop = FALSE]
  rows <- rows[order(rows$task), , drop = FALSE]
  attr(rows, "cells") <- do.call(rbind, cells)
  rows
}
