# WP1, part C: one small worked example of what each method uses.
#
#   Rscript wp1_ledger/30_worked_example.R karst OUT   KARST: two time points,
#                                                      anchored, pairwise, state space
#   Rscript wp1_ledger/30_worked_example.R alfak OUT   alfak-dev or alfak-main (ALFAK=dev|main)
#   Rscript wp1_ledger/30_worked_example.R roles OUT   which counts enter which fit
#                                                      (tables and figure)
#   Rscript wp1_ledger/30_worked_example.R estimates OUT  fit means and standard deviations
#
# The example is constructed (4 chromosomes, 4 time points 15 days apart), so
# that every case occurs:
#   A 2.2.2.2  major at both ends
#   B 2.3.2.2  one step from A; abundant only in between (a sweep that rises
#              and falls): not a major under the end-point rule
#   C 3.3.2.2  one step from B, two from A: observed, outside the end-point
#              domain
#   D 2.2.2.3  one step from A, rising: major at the last time point
#   E 1.2.2.2  one step from A, never observed
#   F 2.2.1.2, H 3.2.2.2  rare neighbours of A
#   G 2.1.2.3  rare neighbour of D, seen late
#   I 2.3.2.3  neighbour of B and D, seen in between
#   J 4.4.2.2  three steps from A, one cell once
# Rules (doc/karst_workflow.md; validation/sparse_joint/series_methods/README.md):
# KARST majors: >= 1% of the cells at either time point that defines them and
# >= 3 cells over those time points; domain = majors + their one-step
# neighbours. Two time points: the ends. Anchored: majors and domain from the
# ends; time points in between enter for the majors only, weighted by
# 1 / max(1, dispersion). Pairwise: each consecutive pair has its own majors,
# domain and start; a time point in between ends one pair and starts the
# next. State space: each pair's domain, union; each time point once.
# alfak: frequent = at least minobs cells over all time points for alfak-dev
# (f93b2d2: rowSums >= minobs), more than minobs for alfak-main (4ad82b0:
# rowSums > minobs; no karyotype of this example has exactly 5 cells); their
# counts at every time point; the one-step neighbours of frequent karyotypes
# through their counts at every time point (zero when unobserved; a prior for
# unobserved ones); everything else only by kriging.
args <- commandArgs(trailingOnly = TRUE)
mode <- args[[1L]]; out <- args[[2L]]
dir.create(out, recursive = TRUE, showWarnings = FALSE)
counts <- rbind(
  `2.2.2.2` = c(600, 500, 400, 350), `2.3.2.2` = c(2, 150, 300, 4), `3.3.2.2` = c(0, 10, 40, 2),
  `2.2.2.3` = c(20, 40, 80, 200), `2.2.1.2` = c(2, 1, 0, 1), `3.2.2.2` = c(5, 3, 4, 2),
  `2.1.2.3` = c(0, 0, 1, 3), `2.3.2.3` = c(0, 2, 5, 3), `4.4.2.2` = c(0, 1, 0, 0))
colnames(counts) <- c("0", "15", "30", "45")
letters_k <- c(`2.2.2.2` = "A", `2.3.2.2` = "B", `3.3.2.2` = "C", `2.2.2.3` = "D", `1.2.2.2` = "E",
               `2.2.1.2` = "F", `3.2.2.2` = "H", `2.1.2.3` = "G", `2.3.2.3` = "I", `4.4.2.2` = "J")
times <- as.numeric(colnames(counts))
minobs <- 5

if (mode == "karst") {
  utils::write.table(data.frame(karyotype = rownames(counts), letter = letters_k[rownames(counts)], counts,
                                check.names = FALSE), file.path(out, "counts.tsv"), sep = "\t", quote = FALSE,
                     row.names = FALSE)
  fits <- list(
    two = karst::fit_sparse_joint(counts[, c(1, 4)], dt = 45, beta = 5e-5),
    anchored = karst::fit_sparse_joint(counts, dt = diff(times), beta = 5e-5),
    pairwise = karst::fit_sparse_joint(counts, dt = diff(times), beta = 5e-5, series = "pairwise"),
    state_space = karst::fit_sparse_joint(counts, dt = diff(times), beta = 5e-5, series = "state_space"))
  saveRDS(fits, file.path(out, "karst_fits.rds"))
  est <- do.call(rbind, lapply(names(fits), function(m) {
    p <- stats::predict(fits[[m]], names(letters_k))
    data.frame(method = paste0("karst_", m), karyotype = p$karyotype, letter = letters_k[p$karyotype],
               fitness = p$relative_fitness, sd = p$relative_sd, sd_model = p$relative_sd_model)
  }))
  utils::write.table(est, file.path(out, "estimates_karst.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  diag <- do.call(rbind, lapply(names(fits), function(m) {
    d <- fits[[m]]$diagnostics
    s <- fits[[m]]$summary
    data.frame(method = paste0("karst_", m), n_states = d$n_states, n_major = d$n_major,
               majors = paste(letters_k[as.character(s$karyotype[s$major])], collapse = ""),
               domain_observed = paste(sort(letters_k[intersect(as.character(s$karyotype), rownames(counts))]), collapse = ""),
               domain_size = nrow(s),
               intermediate_weight = if (is.null(d$intermediate_weight)) NA else paste(signif(d$intermediate_weight, 3), collapse = ";"),
               dropped = if (is.null(d$dropped_samples)) "" else paste(unlist(d$dropped_samples), collapse = ";"),
               history = paste(d$history, collapse = ";"))
  }))
  utils::write.table(diag, file.path(out, "diagnostics_karst.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  print(diag)
} else if (mode == "alfak") {
  flavour <- Sys.getenv("ALFAK", "dev")
  yi <- list(x = data.frame(counts, check.names = FALSE), dt = 1)
  res <- list()
  for (design in c("two", "all")) {
    y <- yi
    if (design == "two") y$x <- y$x[, c(1, 4)]
    dir <- file.path(out, paste0("alfak_", flavour, "_", design))
    tt <- as.numeric(colnames(y$x))
    if (flavour == "dev") {
      alfakR::alfak(y, dir, passage_times = NULL, minobs = minobs, nboot = 500, n0 = 5e4, nb = 2e6, pm = 5e-5,
                    correct_efflux = TRUE)
    } else {
      alfakR::alfak(y, dir, tt, minobs = minobs, n0 = 5e4, nb = 2e6, pm = 5e-5)
    }
    ls <- readRDS(file.path(dir, "landscape.Rds"))
    k <- as.character(ls$k)
    res[[design]] <- data.frame(method = paste0("alfak_", flavour, "_", design), karyotype = k,
                                letter = ifelse(k %in% names(letters_k), letters_k[k], ""),
                                fitness = ls$mean, sd = ls$sd, fq = ls$fq, nn = ls$nn)
  }
  utils::write.table(do.call(rbind, res), file.path(out, paste0("estimates_alfak_", flavour, ".tsv")), sep = "\t",
                     quote = FALSE, row.names = FALSE)
} else if (mode == "estimates") {
  files <- file.path(out, paste0("estimates_", c("karst", "alfak_dev", "alfak_main"), ".tsv"))
  columns <- c("method", "letter", "fitness", "sd", "sd_model")
  observed <- do.call(rbind, lapply(files, function(file) {
    est <- utils::read.delim(file, stringsAsFactors = FALSE)
    if (!"sd_model" %in% names(est)) est$sd_model <- NA_real_
    est[nzchar(est$letter), columns]
  }))
  methods <- c(karst_two = "KARST, first and last", karst_anchored = "KARST anchored",
               karst_pairwise = "KARST pairwise", karst_state_space = "KARST state space",
               alfak_dev_two = "alfak-dev, first and last", alfak_dev_all = "alfak-dev, all time points",
               alfak_main_two = "alfak-main, first and last", alfak_main_all = "alfak-main, all time points")
  stopifnot(setequal(observed$method, names(methods)), !anyDuplicated(observed[c("method", "letter")]))
  key <- expand.grid(method = names(methods), letter = unname(letters_k), stringsAsFactors = FALSE)
  est <- merge(key, observed, by = c("method", "letter"), all.x = TRUE)
  est <- est[order(est$letter, match(est$method, names(methods))), ]
  est$scale <- ifelse(startsWith(est$method, "karst"), "KARST relative fitness", "alfakR exported fitness")
  est$method <- unname(methods[est$method])
  utils::write.table(est[c("letter", "method", "scale", "fitness", "sd", "sd_model")],
                     file.path(out, "estimates_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
} else if (mode == "roles") {
  # Roles of each count (karyotype x time point) per fit, from the rules
  # above and checked against the fits' own diagnostics.
  major_rule <- function(cols) {
    x <- counts[, cols, drop = FALSE]
    share <- sweep(x, 2, colSums(x), "/")
    rownames(x)[apply(share >= 0.01, 1, any) & rowSums(x) >= 3]
  }
  neighbours <- function(k) {
    m <- do.call(rbind, strsplit(k, ".", fixed = TRUE)); storage.mode(m) <- "integer"
    out <- character(0)
    for (i in seq_len(nrow(m))) for (c in seq_len(ncol(m))) for (s in c(-1L, 1L)) {
      x <- m[i, ]; x[c] <- x[c] + s
      if (all(x >= 1)) out <- c(out, paste(x, collapse = "."))
    }
    unique(out)
  }
  domain_of <- function(majors) union(majors, neighbours(majors))
  rows <- list()
  add <- function(method, k, tp, role) rows[[length(rows) + 1L]] <<- data.frame(method = method, karyotype = k,
    letter = letters_k[[k]], timepoint = tp, count = if (k %in% rownames(counts)) counts[k, tp] else 0, role = role)
  allk <- names(letters_k)
  diag <- utils::read.delim(file.path(out, "diagnostics_karst.tsv"), stringsAsFactors = FALSE)
  ends_major <- major_rule(c(1, 4)); ends_dom <- domain_of(ends_major)
  w <- diag$intermediate_weight[diag$method == "karst_anchored"]
  for (k in allk) for (j in seq_along(times)) {
    tp <- colnames(counts)[j]
    end <- j %in% c(1, 4)
    add("KARST, two time points", k, tp, if (!end) "not given" else if (k %in% ends_dom) "likelihood" else "left out (outside domain)")
    add("KARST anchored", k, tp, if (!(k %in% ends_dom)) "left out (outside domain)" else if (end) "likelihood" else
      if (k %in% ends_major) paste0("likelihood, weight ", w) else "left out (not a major)")
  }
  pair_doms <- lapply(1:3, function(p) domain_of(major_rule(c(p, p + 1))))
  for (k in allk) for (j in seq_along(times)) {
    tp <- colnames(counts)[j]
    pairs_in <- which(vapply(1:3, function(p) j %in% c(p, p + 1) && k %in% pair_doms[[p]], logical(1)))
    add("KARST pairwise", k, tp, if (!length(pairs_in)) "left out" else if (length(pairs_in) == 2) "likelihood twice (end of one pair, start of the next)" else "likelihood")
    add("KARST state space", k, tp, if (k %in% Reduce(union, pair_doms)) "likelihood once" else "left out")
  }
  for (fl in c("alfak-dev", "alfak-main")) for (k in allk) for (j in seq_along(times)) {
    fq <- rownames(counts)[if (fl == "alfak-dev") rowSums(counts) >= minobs else rowSums(counts) > minobs]
    nn <- setdiff(neighbours(fq), fq)
    add(paste0(fl, ", all time points"), k, colnames(counts)[j],
        if (k %in% fq) "frequent: frequencies at every time point" else if (k %in% nn) "neighbour: counts with influx from frequent parents" else "not in the fit (kriging only)")
  }
  roles <- do.call(rbind, rows)
  utils::write.table(roles, file.path(out, "roles.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  check <- data.frame(rule = c("end-point majors", "pair 1 majors", "pair 2 majors", "pair 3 majors", "alfak frequent (minobs 5)"),
                      karyotypes = c(paste(letters_k[ends_major], collapse = ""),
                                     vapply(1:3, function(p) paste(letters_k[major_rule(c(p, p + 1))], collapse = ""), ""),
                                     paste(letters_k[rownames(counts)[rowSums(counts) >= minobs]], collapse = "")),
                      fit_reports = c(diag$majors[diag$method == "karst_two"], NA, NA, NA, NA))
  utils::write.table(check, file.path(out, "rules_check.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  print(check)
  suppressPackageStartupMessages(library(ggplot2))
  roles$role_short <- sub(" \\(.*|:.*|, weight.*", "", roles$role)
  roles$role_short[grepl("weight", roles$role)] <- "likelihood, weighted"
  roles$label <- paste0(roles$letter, "\n", roles$count)
  roles$method <- factor(roles$method, levels = unique(roles$method))
  roles$letter <- factor(roles$letter, levels = rev(unname(letters_k)))
  g <- ggplot(roles, aes(timepoint, letter, fill = role_short)) + geom_tile(colour = "white") +
    geom_text(aes(label = count), size = 3) + facet_wrap(~method, nrow = 2) +
    labs(x = "time point (day)", y = "karyotype", fill = "what the count does") +
    theme_minimal(base_size = 10) + theme(legend.position = "bottom")
  dir.create(file.path(out, "figures"), showWarnings = FALSE)
  ggsave(file.path(out, "figures", "worked_example_roles.pdf"), g, width = 11, height = 6.2)
  ggsave(file.path(out, "figures", "worked_example_roles.png"), g, width = 11, height = 6.2, dpi = 150)
}
