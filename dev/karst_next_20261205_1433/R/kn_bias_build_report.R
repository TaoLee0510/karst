# kn_bias_build_report.R -- the checks B1 to B3 after the build, DEVELOPMENT half only (BIAS_ARM.md 11).
#   Rscript R/kn_bias_build_report.R TABLE [--split development]
# Reads the result files of the named split (never a sealed one: the script refuses it) and writes <KN_OUT>/bias_report/<stem>_B1.tsv, _B2.tsv, _B3.tsv.
#   B1  status table by level, rate and generator: built, no candidate, extinct.
#   B2  per strength level, over its development data sets: the cells of day T0 against their expectation depth x q (e_bias). Per first time point the karyotypes with an expected
#       count below 5 are pooled into ONE rest cell (O = depth - sum of the kept counts, E = depth - sum of the kept expectations); the rest cell is kept as a cell of its own when its
#       E is at least 5, else it is merged into the kept cell with the smallest E. X = sum over cells of (O - E)^2 / E and df = sum over first time points of (cells - 1); a first time point
#       with no kept karyotype is left out. Reported with the chi-square range (0.1% and 99.9%); "not evaluable" when df < 1. (Summing over the kept karyotypes alone is wrong: its mean is
#       the sum of (1 - q), not the number of cells minus one.) The two designs of a population share the biased first time point at a strength level (C6), so each distinct first time
#       point (population x level) counts once.
#   B3  the number of affected karyotypes by level, rate and generator, and the number of base seeds they come from.

# one first time point: e = expected counts (depth x q) and o = observed counts of the stored karyotypes (the unstored ones all have E < 5). Returns c(X, df); df 0 when nothing is kept.
kb_b2_cells <- function(e, o, depth) {
  k <- e >= 5
  if (!any(k)) return(c(x = 0, df = 0))
  ek <- e[k]; ok <- o[k]
  e_rest <- depth - sum(ek); o_rest <- depth - sum(ok)
  if (e_rest >= 5) { ek <- c(ek, e_rest); ok <- c(ok, o_rest) }
  else { j <- which.min(ek); ek[j] <- ek[j] + e_rest; ok[j] <- ok[j] + o_rest }
  c(x = sum((ok - ek)^2 / ek), df = length(ek) - 1)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  split <- if ("--split" %in% args) args[match("--split", args) + 1L] else "development"
  args <- args[!(args %in% c("--split", split))]
  if (length(args) != 1L) stop("usage: kn_bias_build_report.R TABLE [--split development]", call. = FALSE)
  if (identical(split, "sealed")) stop("the build report reads the development half only (BIAS_ARM.md 9)", call. = FALSE)
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_tables_v4.R"))
  table_file <- file.path(KN_STUDY, args[[1L]]); tab <- utils::read.delim(table_file, stringsAsFactors = FALSE)
  stem <- paste0(kt_dry_prefix(dirname(table_file)), sub("[.]tsv$", "", basename(table_file)))
  tab <- tab[tab$split == split, ]
  rows <- lapply(seq_len(nrow(tab)), function(i) {
    f <- file.path(KN_OUT, stem, split, tab$generator[i], paste0(tab$bias_dataset_id[i], ".rds"))
    if (!file.exists(f) || !file.exists(paste0(f, ".run.tsv"))) return(NULL)
    x <- readRDS(f); b <- x$bias; lab <- b$labels
    list(id = tab$bias_dataset_id[i], population_id = tab$population_id[i], level = tab$bias_level[i], rate = tab$rate_id[i], generator = tab$generator[i], base_seed = tab$base_seed[i], status = b$status,
         n_aff = if (identical(b$status, "built")) b$n_affected else NA_integer_,
         x2 = if (identical(b$status, "built") && b$kind == "strength") kb_b2_cells(lab$e_bias, lab$count_t0, x$depth) else c(x = NA_real_, df = NA_real_))
  })
  rows <- rows[!vapply(rows, is.null, TRUE)]
  if (!length(rows)) { cat("no finished result file in split", split, "\n"); quit(status = 1L) }
  d <- data.frame(population_id = vapply(rows, `[[`, "", "population_id"), level = vapply(rows, `[[`, "", "level"), rate = vapply(rows, `[[`, "", "rate"), generator = vapply(rows, `[[`, "", "generator"), base_seed = vapply(rows, `[[`, 1, "base_seed"),
                  status = vapply(rows, `[[`, "", "status"), n_aff = vapply(rows, `[[`, 1, "n_aff"), x2 = vapply(rows, function(r) r$x2[["x"]], 1), df = vapply(rows, function(r) r$x2[["df"]], 1), stringsAsFactors = FALSE)
  od <- file.path(KN_OUT, "bias_report"); dir.create(od, showWarnings = FALSE, recursive = TRUE)
  b1 <- as.data.frame(table(level = d$level, rate = d$rate, generator = d$generator, status = factor(d$status, c("built", "no_candidate", "extinct"))), responseName = "n_data_sets")
  b1 <- b1[b1$n_data_sets > 0, ]; kt_write_tsv(b1, file.path(od, paste0(stem, "_B1.tsv")))
  s <- d[d$level != "miss" & d$status == "built", ]
  s <- s[!duplicated(paste(s$population_id, s$level)), ]   # the two designs of a population share the biased first time point at a strength level (C6): each distinct first time point counts once
  b2 <- do.call(rbind, lapply(split(s, s$level), function(z) { df <- sum(z$df); X <- sum(z$x2); ev <- df >= 1
    data.frame(level = z$level[1L], n_first_time_points = nrow(z), n_left_out = sum(z$df == 0), df = df, chisq = X, lo_0.1pct = if (ev) stats::qchisq(0.001, df) else NA_real_, hi_99.9pct = if (ev) stats::qchisq(0.999, df) else NA_real_,
               inside = if (ev) X >= stats::qchisq(0.001, df) && X <= stats::qchisq(0.999, df) else NA, note = if (ev) "" else "not evaluable (df < 1)", stringsAsFactors = FALSE) }))
  kt_write_tsv(b2, file.path(od, paste0(stem, "_B2.tsv")))
  a <- d[d$status == "built", ]
  b3 <- do.call(rbind, lapply(split(a, paste(a$level, a$rate, a$generator)), function(z) data.frame(level = z$level[1L], rate = z$rate[1L], generator = z$generator[1L], n_built = nrow(z),
          n_affected = sum(z$n_aff), data_sets_with_affected = sum(z$n_aff > 0), base_seeds_with_affected = length(unique(z$base_seed[z$n_aff > 0])))))
  kt_write_tsv(b3, file.path(od, paste0(stem, "_B3.tsv")))
  cat(sprintf("%d result files of split %s\n\nB1\n", nrow(d), split)); print(b1, row.names = FALSE); cat("\nB2\n"); print(b2, row.names = FALSE); cat("\nB3\n"); print(b3, row.names = FALSE)
}
