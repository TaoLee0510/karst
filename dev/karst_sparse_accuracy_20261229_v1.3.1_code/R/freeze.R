# freeze.R -- the sample lists of the study, fixed before any score (plan 2.2 and 2.4). Input: the families (manifest/lineage), the register (manifest/census) and the
# input facts of every development data set (checks/facts: usable, cells, domain size). No fit and no score enters; "used before" is the only history a list carries.
#
# Rule of every choice, in this order: the slot's constraints; then the most distinct families (a maximum matching of slots to families, family used least so far first);
# then the simulator that the panel has less of; then the smallest sha256 of "acc131|E|" and the sorted ids.
ua_acc_e_hash <- function(ids) ua_acc_sha256_text(paste0("acc131|E|", paste(sort(ids, method = "radix"), collapse = "|")))

# slots: one row per place, with its constraints. cand: list, one data frame per slot: unit (one id, or a complete quintet as one unit), family, generator, hash.
# used: earlier uses of a family, by name. Returns the chosen row of every slot. Rounds: in one round a family serves one slot; later rounds only fill what is left.
ua_acc_choose <- function(cand, used = integer(0)) {
  n <- length(cand); out <- vector("list", n); if (any(vapply(cand, nrow, 1L) == 0L)) ua_acc_stop(paste("no data set meets the constraints of slot", which(vapply(cand, nrow, 1L) == 0L)[1L]))
  prior <- function(f) { v <- used[f]; v[is.na(v)] <- 0L; unname(v) }; gen <- c(abm_karst = 0L, abm_alfak = 0L); taken <- character(0); left <- seq_len(n); fam <- rep(NA_character_, n)
  while (length(left)) {
    list_of <- lapply(left, function(i) { x <- cand[[i]]; x <- x[!x$unit %in% taken, ]; f <- tapply(x$hash, x$family, min); f <- names(f)[order(prior(names(f)), unname(f), method = "radix")]; f })
    if (all(lengths(list_of) == 0L)) ua_acc_stop("fewer data sets than slots"); owner <- list(); match_of <- rep(NA_character_, length(left))
    try_slot <- function(s, seen) { for (f in list_of[[s]]) if (!exists(f, envir = seen, inherits = FALSE)) { assign(f, TRUE, envir = seen); o <- owner[[f]]; if (is.null(o) || try_slot(o, seen)) { owner[[f]] <<- s; match_of[s] <<- f; return(TRUE) } }; FALSE }
    for (s in order(lengths(list_of))) try_slot(s, new.env()); done <- which(!is.na(match_of)); fam[left[done]] <- match_of[done]
    for (s in done) { i <- left[s]; x <- cand[[i]]; x <- x[x$family == match_of[s] & !x$unit %in% taken, ]; x <- x[order(gen[x$generator], x$hash, method = "radix"), ][1L, ]; gen[x$generator] <- gen[x$generator] + 1L; taken <- c(taken, x$unit); out[[i]] <- x; used[x$family] <- prior(x$family) + 1L }
    left <- left[-done] }
  list(rows = do.call(rbind, out), used = used)
}
ua_acc_facts <- function(run) { f <- sort(Sys.glob(file.path(run, "checks", "facts", "part*.rds"))); x <- do.call(rbind, lapply(f, function(p) { r <- readRDS(p); if (r$status != "ok") ua_acc_stop("a part of the facts is not complete"); r$value })); if (anyDuplicated(x$dataset_id)) ua_acc_stop("a data set appears twice in the facts"); x }

ua_acc_freeze <- function(run) {
  u <- ua_acc_read_tsv(file.path(run, "manifest", "lineage", "units.tsv")); C <- ua_acc_read_tsv(file.path(run, "manifest", "census", "conditions.tsv")); fa <- ua_acc_facts(run); de <- ua_acc_designs()
  if (!setequal(fa$dataset_id, u$dataset_id[!u$reserved])) ua_acc_stop("the facts do not cover the development data sets"); u <- cbind(u, fa[match(u$dataset_id, fa$dataset_id), setdiff(names(fa), "dataset_id")]); u$use <- C$use[match(u$condition_id, C$condition_id)]
  u$interval_id <- de$interval_id[match(u$design_id, de$design_id)]; u$depth_id <- de$depth_id[match(u$design_id, de$design_id)]
  # why a data set cannot enter the lists; the first reason that holds
  u$excluded <- ifelse(u$reserved, "reserved by line UA for its test on hold", ifelse(u$rate_id == "lit4", "rate lit4: shown with the stress rates only", ifelse(!u$exists %in% TRUE, "no data set file", ifelse(!u$usable %in% TRUE, "no cells on a training day", ifelse(!u$scored_fit %in% TRUE, "truth not valid on a training day", NA)))))
  ok <- u[is.na(u$excluded), ]; ok$kind <- ifelse(grepl("^MD-", ok$condition_id), sub(".*-(chr|ctx|iso)-.*", "\\1", ok$condition_id), NA); ok$hash <- vapply(ok$dataset_id, ua_acc_e_hash, "", USE.NAMES = FALSE)
  as_cand <- function(x) data.frame(unit = x$dataset_id, family = x$family_id, generator = x$generator, hash = x$hash, stringsAsFactors = FALSE)
  quint <- function(design) { x <- ok[ok$ua_group %in% "stageC_old" & ok$event %in% "no" & ok$design_id == design, ]; s <- split(x, paste(x$family_id, x$generator)); s <- s[vapply(s, function(q) setequal(q$level, c("str", "m0p50", "m0p25", "p0p00", "p0p25")) && nrow(q) == 5L, NA)]
    do.call(rbind, lapply(s, function(q) data.frame(unit = paste(sort(q$dataset_id, method = "radix"), collapse = ","), family = q$family_id[1L], generator = q$generator[1L], hash = ua_acc_e_hash(q$dataset_id), stringsAsFactors = FALSE))) }
  t2 <- de$design_id[de$n_tp == 2L]; rates <- names(UA_ACC_RATES); kinds <- c("chr", "ctx", "iso"); cyc <- function(i, n) (i - 1L) %% n + 1L; used <- integer(0); E <- list()
  put <- function(panel, slots, cand) { r <- ua_acc_choose(cand, used); used <<- r$used; x <- cbind(panel = panel, slots, r$rows); E[[panel]] <<- x }
  # B: six complete groups of five levels
  b <- c("T2-i1-d1", "T2-i2-d2", "T2-i3-d1", "T2-i1-d3", "T2-i2-d1", "T2-i3-d3"); put("B", data.frame(slot = seq_along(b), design_id = b, rate_id = "lit2", want = "five levels, no event"), lapply(b, quint))
  # A: four rates by nine cells, the kind of driver in turn
  g <- expand.grid(cell = seq_along(t2), rate = seq_along(rates)); g$kind <- kinds[cyc(g$cell + g$rate - 1L, 3L)]; own <- ok[ok$ua_group %in% c("pool3", "own_r1"), ]
  put("A", data.frame(slot = seq_len(nrow(g)), design_id = t2[g$cell], rate_id = rates[g$rate], want = g$kind), lapply(seq_len(nrow(g)), function(i) as_cand(own[own$kind %in% g$kind[i] & own$design_id == t2[g$cell[i]] & own$rate_id == rates[g$rate[i]], ])))
  # C1, C2: the two backgrounds, rates in turn, the second one step later
  for (p in 1:2) { r <- rates[cyc(seq_along(t2) + p - 1L, 4L)]; cn <- c("G-w0p8", "MG-J3-P4-g")[p]; x <- ok[ok$ua_group %in% c("bg-G", "bg-MG", "own_r1") & ok$condition_id == cn, ]
    put(paste0("C", p), data.frame(slot = seq_along(t2), design_id = t2, rate_id = r, want = cn), lapply(seq_along(t2), function(i) as_cand(x[x$design_id == t2[i] & x$rate_id == r[i], ]))) }
  # TRJ: patchy and structured, three rates, two data sets each: the first with two time points, the second with four (cases A and B of line TRJ)
  g <- expand.grid(two = 1:2, rate = rates[-1L], set = c("M-G patchy", "M-F"), stringsAsFactors = FALSE); g$design <- c("T2-i2-d2", "S4-d2")[g$two]
  put("TRJ", data.frame(slot = seq_len(nrow(g)), design_id = g$design, rate_id = g$rate, want = g$set), lapply(seq_len(nrow(g)), function(i) as_cand(ok[ok$set == g$set[i] & ok$rate_id == g$rate[i] & ok$design_id == g$design[i], ])))
  long <- function(L) do.call(rbind, lapply(L, function(x) do.call(rbind, lapply(seq_len(nrow(x)), function(i) { id <- strsplit(x$unit[i], ",", fixed = TRUE)[[1L]]; k <- match(id, u$dataset_id); data.frame(panel = x$panel[i], slot = x$slot[i], want = x$want[i], choice_sha256 = x$hash[i], u[k, c("dataset_id", "family_id", "population_id", "condition_id", "level", "generator", "rate_id", "design_id", "pilot", "targets_ok", "targets", "days", "cells", "karyotypes", "majors", "domain", "off_hinge", "counts_sha256", "file_sha256", "root")], stringsAsFactors = FALSE) }))))
  e <- long(E); rownames(e) <- NULL
  # twelve optimiser stress sets, none of them in E: four of A (one with the fewest cells, the short interval and the highest rate; one with majors on one side of the hinge), one group of B, one C1, one C2, the largest domain
  inE <- e$dataset_id; free <- function(x) as_cand(x[!x$dataset_id %in% inE, ]); a <- function(k, d, r, off = NA) { x <- own[own$kind %in% k & own$design_id == d & own$rate_id == r, ]; free(if (is.na(off)) x else x[x$off_hinge %in% off, ]) }; s <- list(); E2 <- E; E <- list()
  put("stress-A", data.frame(slot = 1:4, design_id = c("T2-i1-d1", "T2-i3-d3", "T2-i2-d1", "T2-i2-d2"), rate_id = c("lit3", "lit3", "lit1", "lit2"), want = c("chr, few cells, short interval", "iso, majors on one side of the hinge", "ctx, few cells", "chr")), list(a("chr", "T2-i1-d1", "lit3"), a("iso", "T2-i3-d3", "lit3", TRUE), a("ctx", "T2-i2-d1", "lit1"), a("chr", "T2-i2-d2", "lit2")))
  q <- quint("T2-i2-d2"); q <- q[!vapply(strsplit(q$unit, ","), function(v) any(v %in% inE), NA), ]; put("stress-B", data.frame(slot = 1L, design_id = "T2-i2-d2", rate_id = "lit2", want = "five levels, no event"), list(q))
  put("stress-C1", data.frame(slot = 1L, design_id = "T2-i1-d2", rate_id = "lit1", want = "G-w0p8"), list(free(ok[ok$condition_id == "G-w0p8" & ok$ua_group %in% "bg-G" & ok$design_id == "T2-i1-d2" & ok$rate_id == "lit1", ])))
  put("stress-C2", data.frame(slot = 1L, design_id = "T2-i3-d2", rate_id = "lit2", want = "MG-J3-P4-g"), list(free(ok[ok$condition_id == "MG-J3-P4-g" & ok$ua_group %in% "bg-MG" & ok$design_id == "T2-i3-d2" & ok$rate_id == "lit2", ])))
  x <- ok[ok$use != "none" & ok$design_id %in% t2 & !ok$dataset_id %in% inE & ok$rate_id != "r1", ]; x <- x[x$domain == max(x$domain), ]; put("stress-domain", data.frame(slot = 1L, design_id = x$design_id[1L], rate_id = x$rate_id[1L], want = "the largest domain of a two-point set"), list(free(x)))
  st <- long(E); rownames(st) <- NULL
  # D: every used data set of the main groups that can enter, the 338 of the old pilot first; and what is missing per cell for 20 families
  m <- u[u$ua_group %in% c("pool3", "bg-G", "bg-MG", "own_r1", "stageC_old", "twin"), ]; m$panel <- ifelse(m$ua_group == "pool3" | m$ua_group == "own_r1" & grepl("^MD-", m$condition_id), "A", ifelse(m$ua_group %in% "stageC_old" & m$event %in% "no", "B", ifelse(m$condition_id == "G-w0p8", "C1", ifelse(m$condition_id == "MG-J3-P4-g", "C2", "shown apart: coupled with event, hinge twin"))))
  m$in_E <- m$dataset_id %in% e$dataset_id; D <- m[order(!m$pilot, m$panel, m$dataset_id, method = "radix"), c("dataset_id", "family_id", "population_id", "condition_id", "level", "event", "generator", "rate_id", "design_id", "panel", "pilot", "in_E", "excluded", "targets_ok", "targets", "domain", "counts_sha256", "root")]
  p <- D[D$panel %in% c("A", "B", "C1", "C2") & is.na(D$excluded), ]; k <- expand.grid(design_id = t2, rate_id = rates, panel = c("A", "B", "C1", "C2"), stringsAsFactors = FALSE); k <- k[k$panel != "B" | k$rate_id == "lit2", 3:1]
  k$families <- vapply(seq_len(nrow(k)), function(i) length(unique(p$family_id[p$panel == k$panel[i] & p$rate_id == k$rate_id[i] & p$design_id == k$design_id[i]])), 1L); k$wanted <- ifelse(k$panel %in% c("A", "B") & k$rate_id != "r1", 20L, 6L); k$new_families <- pmax(0L, k$wanted - k$families)
  # X: rows of the all-landscape comparison before the choice of a candidate: 12 families in every cell
  X <- ua_acc_x_rows(C, u, de)
  list(E = e, stress = st, D = D, D_cells = k, X_cells = X, eligibility = u[c("dataset_id", "family_id", "condition_id", "generator", "rate_id", "design_id", "ua_group", "use", "exists", "usable", "scored_fit", "targets_ok", "targets", "reason", "excluded")])
}
ua_acc_x_rows <- function(C, u, de) {
  c0 <- C[grepl("X", C$use), ]; g <- do.call(rbind, lapply(seq_len(nrow(c0)), function(i) expand.grid(condition_id = c0$condition_id[i], rate_id = strsplit(c0$rates[i], ";")[[1L]], generator = strsplit(c0$generators[i], ";")[[1L]], design_id = de$design_id, stringsAsFactors = FALSE)))
  v <- u[is.na(u$excluded), ]; n <- tapply(v$family_id, paste(v$condition_id, v$rate_id, v$generator, v$design_id), function(f) length(unique(f))); g$families_now <- as.integer(n[paste(g$condition_id, g$rate_id, g$generator, g$design_id)]); g$families_now[is.na(g$families_now)] <- 0L
  g$planned <- 12L; g$to_make <- pmax(0L, g$planned - g$families_now); g$note <- C$note[match(g$condition_id, C$condition_id)]; g
}
