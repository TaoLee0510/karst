# kn_trj_added_check_cmp.R -- step 7.2 of line TRJ: compare my three tables (ac_*.tsv in MINE) with the three tables of the step 7.1 author (in THEIRS).
#   Rscript R/kn_trj_added_check_cmp.R OUT MINE THEIRS      (all three under trj_local/; OUT never overwritten)
# Neither side has a split column; no table with a split column is read here. Rows are matched by the file key (column `key`).
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest) })
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
a <- commandArgs(trailingOnly = TRUE)
if (length(a) == 1L) a <- c(a, "trj_local/step7_2/ac4", "trj_local/step7_2/theirs")
if (length(a) != 3L) stop("usage: OUT [MINE THEIRS]", call. = FALSE)
odir <- file.path(KN_STUDY, a[[1L]]); mine <- file.path(KN_STUDY, a[[2L]]); theirs <- file.path(KN_STUDY, a[[3L]])
if (!grepl("^trj_local/step7_2/", a[[1L]]) || dir.exists(odir)) stop("bad OUT", call. = FALSE)
kn_split_guard_start()
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
logl <- character(0); say <- function(...) { s <- paste0(...); logl <<- c(logl, s); cat(s, "\n", sep = "") }
rdt <- function(p) utils::read.delim(p, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = character(0), check.names = FALSE)
isna <- function(x) is.na(x) | x == "NA" | x == "" | x == "NaN"
PL <- c("M-G controls" = "Random, one length scale", "M-G global" = "Random, mixed length scales, same mixture everywhere", "M-G patchy" = "Random, mixed length scales in patches",
  "M-G variants" = "Three variants of the patchy landscape", "M-F" = "Structured landscapes", "M-D" = "Landscapes with drivers", "N-flat" = "Flat landscape",
  "M-F:A" = "Structured: additive optimum", "M-F:E" = "Structured: pairwise epistasis", "M-F:D" = "Structured: dosage balance", "M-F:P" = "Structured: competing peaks",
  "M-F:K" = "Structured: multistate NK", "M-D:chr" = "Drivers: chromosome event", "M-D:ctx" = "Drivers: context-dependent event", "M-D:iso" = "Drivers: isolated karyotypes")
PR <- c(r1 = "5e-5", lit1 = "1.1e-4", lit2 = "4.9e-4", lit3 = "2.2e-3", lit4 = "1e-2")
PI <- c(A = "time points 1 and 2", B = "time points 1 to 4", C = "time points 1 and 4"); PA <- c(default = "5e-5", oracle = "true rate")
PM <- c(K = "KARST", "K-pw" = "KARST pairwise", "K-ss" = "KARST state-space", "A-dev" = "alfak-dev", "A-main" = "alfak-main", N = "flat-landscape forecast", T = "true-landscape forecast")
tabs <- c("ratio" = "ratio", "correlation" = "correlation", "same_populations" = "same_populations")
mine_f <- c(ratio = "ac_ratio.tsv", correlation = "ac_correlation.tsv", same_populations = "ac_same_populations.tsv")
their_f <- c(ratio = "trj_ratio.tsv", correlation = "trj_correlation.tsv", same_populations = "trj_same_populations.tsv")
res <- list(); verdict <- TRUE
for (tb in names(mine_f)) {
  M <- rdt(file.path(mine, mine_f[[tb]])); Tt <- rdt(file.path(theirs, their_f[[tb]]))
  rn <- c(median = "level", low = "level_low", high = "level_high", landscape_key = "type", rate_key = "rate_set", key_karst = if (tb == "same_populations") "key" else NA)   # names only; values untouched
  for (o in names(rn)) if (!is.na(rn[[o]]) && o %in% names(Tt) && !(rn[[o]] %in% names(Tt))) { names(Tt)[names(Tt) == o] <- rn[[o]]; say("   (renamed in theirs for the comparison: ", o, " -> ", rn[[o]], ")") }
  say("== ", tb, ": mine ", nrow(M), " rows x ", ncol(M), " columns; theirs ", nrow(Tt), " x ", ncol(Tt), "; sha256 theirs ", digest::digest(file = file.path(theirs, their_f[[tb]]), algo = "sha256"))
  say("   columns only mine: ", paste(setdiff(names(M), names(Tt)), collapse = " "))
  say("   columns only theirs: ", paste(setdiff(names(Tt), names(M)), collapse = " "))
  say("   columns of theirs: ", paste(names(Tt), collapse = " "))
  if (!"key" %in% names(Tt)) { say("   no `key` column in theirs: stop"); verdict <- FALSE; next }
  say("   duplicated keys: mine ", sum(duplicated(M$key)), ", theirs ", sum(duplicated(Tt$key)))
  mk <- setdiff(M$key, Tt$key); tk <- setdiff(Tt$key, M$key)
  say("   rows missing in theirs (mine only): ", length(mk), "; extra in theirs: ", length(tk), "; common: ", length(intersect(M$key, Tt$key)))
  if (length(mk)) writeLines(head(mk, 50), file.path(odir, paste0("keys_mine_only_", tb, ".txt")))
  if (length(tk)) writeLines(head(tk, 50), file.path(odir, paste0("keys_theirs_only_", tb, ".txt")))
  if (length(mk) || length(tk)) verdict <- FALSE
  m <- match(M$key, Tt$key); ok <- !is.na(m); Mi <- M[ok, , drop = FALSE]; Ti <- Tt[m[ok], , drop = FALSE]
  for (cn in intersect(names(M), names(Tt))) {
    x <- Mi[[cn]]; y <- Ti[[cn]]; nx <- isna(x); ny <- isna(y)
    numx <- suppressWarnings(as.numeric(x)); numy <- suppressWarnings(as.numeric(y))
    isnum <- cn != "key" && any(!nx) && !any(is.na(numx[!nx])) && !any(is.na(numy[!ny]))
    if (isnum && any(!nx)) {
      both <- !nx & !ny; dif <- abs(numx - numy)[both]; tol <- 1e-9 * pmax(1, abs(numy[both]))
      ndiff <- sum(nx != ny) + sum(dif > tol); mx <- if (length(dif)) max(dif) else 0
      bad <- which((nx != ny) | (both & abs(numx - numy) > 1e-9 * pmax(1, abs(numy))))
      kind <- "numeric"
    } else {
      sx <- ifelse(nx, "NA", trimws(x)); sy <- ifelse(ny, "NA", trimws(y)); bad <- which(sx != sy); ndiff <- length(bad); mx <- NA_real_; kind <- "text"
    }
    res[[length(res) + 1L]] <- data.frame(table = tb, column = cn, kind = kind, compared = nrow(Mi), different = ndiff, largest_diff = mx, stringsAsFactors = FALSE)
    if (ndiff > 0L) { verdict <- FALSE
      write.table(data.frame(key = Mi$key[bad], mine = Mi[[cn]][bad], theirs = Ti[[cn]][bad])[seq_len(min(30, length(bad))), ], file.path(odir, paste0("diff_", tb, "_", cn, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE) }
    say("   ", sprintf("%-26s", cn), kind, ": compared ", nrow(Mi), ", different ", ndiff, ", largest ", if (is.na(mx)) "-" else format(mx, digits = 4))
  }
  # plain names of their table against their own key, X6
  kp <- strsplit(Tt$key, "|", fixed = TRUE)
  if (tb %in% c("ratio", "correlation")) {
    mb <- vapply(kp, `[`, "", 3); cs <- vapply(kp, `[`, "", 4); ar <- vapply(kp, `[`, "", 5); ls <- vapply(kp, `[`, "", 6); rt <- vapply(kp, `[`, "", 7)
    exp <- list(landscape = unname(PL[ls]), missegregation_rate = unname(PR[rt]), input = unname(PI[cs]), assumed_rate = unname(PA[ar]), method = unname(PM[mb]))
  } else {
    mb <- vapply(kp, `[`, "", 3); cs <- vapply(kp, `[`, "", 4); ar <- vapply(kp, `[`, "", 5); ls <- vapply(kp, `[`, "", 6); rt <- vapply(kp, `[`, "", 7); pr <- vapply(kp, `[`, "", 10)
    alf <- ifelse(pr == "M-dev", "A-dev", "A-main")
    exp <- list(landscape = unname(PL[ls]), missegregation_rate = unname(PR[rt]), input = unname(PI[cs]), assumed_rate = unname(PA[ar]))
  }
  for (cn in names(exp)) { if (!cn %in% names(Tt)) { say("   plain name column `", cn, "` absent in theirs"); verdict <- FALSE; next }
    bad <- sum(trimws(Tt[[cn]]) != exp[[cn]] | is.na(exp[[cn]])); say("   plain names, ", cn, ": rows not as X6 says: ", bad, " of ", nrow(Tt)); if (bad > 0) verdict <- FALSE }
  if (tb == "same_populations") { for (cn in intersect(c("method", "method_alfak", "alfak"), names(Tt))) say("   column ", cn, " values: ", paste(sort(unique(Tt[[cn]])), collapse = " | ")) }
}
R <- do.call(rbind, res); utils::write.table(R, file.path(odir, "cmp_columns.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
say("VERDICT (rows, shared columns, plain names): ", if (verdict) "EQUAL" else "NOT EQUAL")
writeLines(logl, file.path(odir, "cmp_log.txt"))
