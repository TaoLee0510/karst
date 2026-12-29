# cross_ua_m2_Ver2.R -- line UA, module M2, by the main session: the scorer's tables and the second program's tables on the same made-up numbers at full shape, before the opening (as check A5 of stage 2B).
# The made-up study is that of R/tests/test_ua_m2_full_Ver3.R (its lines before "read and score"). No real record is read. The two authors do not see each other's code; main reads both.
#   Rscript R/tests/cross_ua_m2_Ver2.R [SEED]       R_LIBS: a karst library and alfakR. One core.
options(warn = 1)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
A <- commandArgs(trailingOnly = TRUE); SEED <- if (length(A)) as.integer(A[1L]) else 7L
STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
l <- readLines(file.path(STUDY, "R", "tests", "test_ua_m2_full_Ver3.R"))
l <- l[seq_len(grep("^# ---- read and score", l) - 1L)]
l <- sub("^set.seed\\(7\\)$", sprintf("set.seed(%dL)", SEED), l)
l <- sub('c("pilot", "x")', 'c("pilot", "heldout")', l, fixed = TRUE)
i <- grep("^this <- |^KT_STUDY <- ", l); l[i] <- c("NULL", sprintf('KT_STUDY <- "%s"', STUDY))[seq_along(i)]
eval(parse(text = l), globalenv())
NB <- 400L; NSHOW <- as.integer(Sys.getenv("CROSS_SHOW", "12"))
M <- kum_map_gather(KT_STUDY, root, "u1")
F1 <- kum_score_tables(M, kub22_frame(recs), kua2b_info(units), n_boot = NB)
d1 <- file.path(TMP, "theirs"); d2 <- file.path(TMP, "mine"); dir.create(d1); dir.create(d2)
for (n in names(F1)) kn_run2_write_tsv(F1[[n]], file.path(d1, paste0(n, ".tsv")))
# the second program, functions only
S <- new.env(parent = globalenv())
sys.source(file.path(STUDY, "R", "kn_ua_m2_second_Ver2.R"), S)
for (f in S$UM$libs[4:5]) if (!grepl("split_guard", f)) sys.source(file.path(STUDY, f), globalenv())
S$UM$n_boot <- NB
meta <- M0; meta$tried <- meta$pop == "cpl" | (meta$status == "ok" & meta$st_u0_oracle == "ok" & meta$st_u0_default == "ok")
meta$interval <- I$interval; meta$event <- I$event
cnt <- C[C$rule == "four" & C$nodes == "study", ]
h <- H[H$dataset_id %in% meta$dataset_id[meta$tried], ]
F2 <- list()
F2$m2_map <- S$um_m2_map(cnt, meta); F2$m2_map_by <- S$um_m2_map_by(cnt, meta); F2$m2_changes <- S$um_m2_changes(CH, meta); F2$m2_guardrails <- S$um_m2_guardrails(D, h)
fm <- data.frame(dataset_id = I$dataset_id, set = I$set, base = I$base, rate_id = I$rate_id, group = I$group, level = I$level, event = I$event, half = I$ua_half, stringsAsFactors = FALSE)
cells <- S$um_cells_index(data.frame(condition_id = character(0), design_id = character(0), generator = character(0), rate_level = character(0), label = character(0), days_observed = numeric(0), stringsAsFactors = FALSE))
Ws <- lapply(stats::setNames(nm = c("true", "default")), function(rate) {
  r <- Filter(function(x) x$members$fit[1L] == rate, recs)
  long <- S$um_bind(lapply(r, S$um_unit_members, cells = cells))
  lapply(stats::setNames(nm = S$UM$sets), function(s) S$um_wide(long, fm, s))
})
F2$m2_fc <- S$um_m2_fc(Ws); F2$m2_fc_by <- S$um_m2_fc_by(Ws)
F2$m2_verdict <- S$um_verdict_table(S$um_verdict(F2$m2_map, F2$m2_guardrails, F2$m2_fc))
for (n in names(F2)) S$um_write(F2[[n]], file.path(d2, paste0(n, ".tsv")))
res <- do.call(rbind, lapply(names(S$UM_KEYS), function(n) S$um_compare_table(n, S$um_tsv(file.path(d2, paste0(n, ".tsv"))), S$um_tsv(file.path(d1, paste0(n, ".tsv"))))))
print(res, row.names = FALSE)
# made-up numbers: rows that stand on one side only and columns that differ may be shown
for (n in names(S$UM_KEYS)) {
  a <- S$um_tsv(file.path(d2, paste0(n, ".tsv"))); b <- S$um_tsv(file.path(d1, paste0(n, ".tsv"))); ka <- S$um_keys_of(n, a); kb <- S$um_keys_of(n, b)
  o <- setdiff(kb, ka); p <- setdiff(ka, kb)
  if (length(o)) cat("##", n, "only the scorer:", length(o), "\n  ", paste(head(o, NSHOW), collapse = "\n   "), "\n")
  if (length(p)) cat("##", n, "only the second program:", length(p), "\n  ", paste(head(p, NSHOW), collapse = "\n   "), "\n")
  k <- intersect(ka, kb); x <- a[match(k, ka), ]; y <- b[match(k, kb), ]
  for (cn in intersect(names(a), names(b))) {
    u <- suppressWarnings(as.numeric(x[[cn]])); v <- suppressWarnings(as.numeric(y[[cn]])); s <- x[[cn]]; t <- y[[cn]]; s[is.na(s)] <- ""; t[is.na(t)] <- ""
    bad <- if (all(is.na(u) == (s == "")) && all(is.na(v) == (t == ""))) (is.na(u) != is.na(v)) | (!is.na(u) & !is.na(v) & abs(u - v) > 1e-9) else s != t
    if (any(bad)) { j <- which(bad)[1L]; cat("   ", n, "column", cn, ":", sum(bad), "of", length(k), "differ; e.g.", k[j], ": second", x[[cn]][j], "scorer", y[[cn]][j], "\n") }
  }
}
