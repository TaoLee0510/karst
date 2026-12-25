# kn_l1e_infocheck2.R -- follow-up of kn_l1e_infocheck.R (agent OL1E_2_3_info_check): the columns p_self, net_model and info_class compared on the rows where the
# specification defines them (seen at both time points / eligible), and the builder's remaining row flags. Rscript R/kn_l1e_infocheck2.R --builder-label B --label NAME
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
a <- commandArgs(trailingOnly = TRUE); opt <- function(k) a[match(k, a) + 1L]
bl <- opt("--builder-label"); label <- opt("--label")
B <- kn_split_guard_start(file.path(KN_STUDY, "results", "run2", "l1e_toy", bl, "l1e_toy_states.tsv.gz"))
kn_run2_assert_guard()
M <- utils::read.delim(file.path(KN_STUDY, "results", "run2", "l1e_toy", label, "states_check.tsv.gz"), stringsAsFactors = FALSE, quote = "", comment.char = "")
k <- function(x) paste(x$dataset_id, x$label, sep = "\r")
m <- match(k(M), k(B)); stopifnot(!anyNA(m)); Y <- B[m, ]
out <- character(0); p <- function(...) { s <- sprintf(...); out <<- c(out, s); cat(s, "\n", sep = "") }
rel <- function(x, y) { x <- as.numeric(x); y <- as.numeric(y); d <- abs(x - y) / pmax(abs(y), 1e-300); d[is.na(x) & is.na(y)] <- 0; d[xor(is.na(x), is.na(y))] <- Inf; d }
both <- M$seen == "both"; el <- as.logical(M$eligible)
for (nm in c("p_self", "net_model")) for (sub in c("both", "eligible", "not_both")) {
  s <- switch(sub, both = both, eligible = el, not_both = !both); d <- rel(M[[nm]][s], Y[[nm]][s])
  p("%s on %s rows (%d): max rel diff %.3g; rows over 1e-9 %d; mine NA %d, builder NA %d", nm, sub, sum(s), max(d, 0), sum(d > 1e-9), sum(is.na(M[[nm]][s])), sum(is.na(Y[[nm]][s])))
}
d <- rel(M$net_model[both & !el], Y$net_model[both & !el]); p("net_model on both-but-not-eligible rows (the no_net states) (%d): builder NA %d", sum(both & !el), sum(is.na(Y$net_model[both & !el])))
p("info_class on seen-both rows: differ %d of %d; on all rows: builder values %s", sum(M$info_class[both] != Y$info_class[both]), sum(both), paste(names(table(Y$info_class)), table(Y$info_class), collapse = ", "))
cc <- M$c0 + M$c1; bc <- ifelse(cc == 0, "0", ifelse(cc == 1, "1", ifelse(cc <= 4, "2-4", ifelse(cc <= 19, "5-19", "20+"))))
p("builder info_class vs stage-1 class by c = c0 + c1 on all rows: differ %d of %d", sum(Y$info_class != bc), length(bc))
p("builder small_cell TRUE: %d (among eligible: %d), by cell: %s", sum(Y$small_cell %in% TRUE), sum(Y$small_cell %in% TRUE & el),
  paste(names(table(paste(ifelse(as.logical(Y$major), "major", "non_major"), Y$info_class)[Y$small_cell %in% TRUE])), collapse = ","))
p("builder in_domain all TRUE: %s; birth_rate all 1: %s; split values: %s", all(as.logical(Y$in_domain)), all(Y$birth_rate == 1), paste(unique(Y$split), collapse = ","))
w <- tapply(as.numeric(Y$w[el]), M$dataset_id[el], sum); p("builder: sum w per data set with eligible states: min %.12f max %.12f (%d data sets)", min(w), max(w), length(w))
writeLines(out, file.path(KN_STUDY, "results", "run2", "l1e_toy", label, "compare2.txt"))
