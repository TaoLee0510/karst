# kn_l2d_gap_recompute_extra.R -- plan L2d-GAP step 3.2, part B: what the comparison needs from my side and the frozen program R/kn_l2d_gap_recompute_Ver2.R does not write.
# A new file; the program is sourced unchanged and its functions and rules are used. Writes new files into the run's folder and never overwrites:
#   units.tsv (parts a, b, c and the gap of every counted unit), noform.tsv (share of units lacking the form), and re-arrangements of the run's own tables
#   (set_words, cmp_words, compare_counts, losses_nz, member_losses_nz). Prints row counts only.
#   Rscript R/kn_l2d_gap_recompute_extra.R --label DIR --tag uN --mine OUT
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_gap_recompute_Ver2.R"))

argv <- commandArgs(trailingOnly = TRUE)
o <- as.list(stats::setNames(argv[c(2L, 4L, 6L)], sub("^--", "", argv[c(1L, 3L, 5L)])))
if (length(argv) != 6L || is.null(o$label) || is.null(o$tag) || is.null(o$mine)) gr_stop("usage: --label DIR --tag uN --mine OUT")
kl2g_guard(KN_STUDY); kn_split_guard_start()

cells <- file.path(KN_STUDY, KL2G$truth_cells)
if (!identical(kn_run2_sha256(cells), KL2G$truth_cells_sha256)) gr_stop("the cells file is not the one of the plan")
invalid <- gr_invalid_own(kl2g_read_plain(cells))
tab <- kl2g_read_table(file.path(o$label, "tables", "tasks_l2d_gap_units.tsv"))
u <- do.call(rbind, lapply(seq_len(nrow(tab)), function(i) {
  f <- file.path(o$label, paste0("units_", o$tag), tab$rate_id[i], paste0(tab$dataset_id[i], "__l2d_gap_units.rds"))
  if (!identical(kn_run2_sha256(f), kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "result_sha256"))) gr_stop("a unit record differs from its run record: ", basename(f))
  gr_units_of_record(readRDS(f), invalid)
}))
x <- u[u$counted, ]
units <- data.frame(main_set = x$main_set, dataset_id = x$dataset_id, base = x$base, horizon = as.integer(x$horizon), rate_id = x$rate_id, level = x$level, event = x$event,
                    seeds = x$seeds, generator = x$generator, a = x$T - x$Tstart, b = x$Tstart - x$Tmap, c = x$Tmap - x$K, gap = x$T - x$K, stringsAsFactors = FALSE)

noform <- list()
for (s in intersect(KL2G$sets, unique(u$main_set))) {
  y <- u[u$main_set == s, , drop = FALSE]
  r <- gr_readings(s, y)
  for (rd in names(r)) {
    z <- y[r[[rd]], , drop = FALSE]
    base <- z$valid & is.finite(z$K)
    share <- vapply(names(GR$cmp), function(nm) if (nm %in% names(GR$form) && sum(base)) sum(base & !is.finite(z[[GR$form[[nm]]]])) / sum(base) else NA_real_, 0)
    noform[[paste(s, rd)]] <- data.frame(set = s, reading = rd, comparison = names(GR$cmp), share = unname(share), stringsAsFactors = FALSE)
  }
}
noform <- do.call(rbind, noform)

mine <- function(f) gr_read_tsv(file.path(o$mine, paste0(f, ".tsv")))
w <- mine("words"); sp <- mine("gap_split"); lo <- mine("losses")
set_words <- w[w$quantity == "set_word", c("set", "reading", "word")]
keys <- unique(sp[, c("set", "reading")])
cmp_words <- do.call(rbind, lapply(names(GR$cmp), function(nm) {
  z <- w[w$quantity == nm, ]
  data.frame(keys, comparison = nm, word = z$word[match(paste(keys$set, keys$reading), paste(z$set, z$reading))], stringsAsFactors = FALSE)
}))
one <- function(q) sp$value[sp$quantity == q][match(paste(keys$set, keys$reading), paste(sp$set, sp$reading)[sp$quantity == q])]
compare_counts <- data.frame(keys, n_units = one("n_units"), n_base = one("n_base"), stringsAsFactors = FALSE)
losses_nz <- lo[lo$cause %in% c("truth_invalid", "not_scored", "score_lacking", "counted") & as.numeric(lo$n) > 0, ]
m <- lo[startsWith(lo$cause, "lack:") & as.numeric(lo$n) > 0, ]
member_losses_nz <- data.frame(set = m$set, member = sub("^lack:", "", m$cause), n = m$n, stringsAsFactors = FALSE)

res <- list(units = units, noform = noform, set_words = set_words, cmp_words = cmp_words, compare_counts = compare_counts, losses_nz = losses_nz, member_losses_nz = member_losses_nz)
for (nm in names(res)) { gr_write(res[[nm]], file.path(o$mine, paste0(nm, ".tsv"))); cat(sprintf("  %s: %d rows\n", nm, nrow(res[[nm]]))) }
