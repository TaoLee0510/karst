# part 5: rows U (and the loss counts that the four tables allow)
source("R/kn_l2d_s6_recompute_lib.R")
mc <- readRDS(file.path(RC_OUT, "parts", "mycell.rds")); w <- readRDS(file.path(RC_OUT, "parts", "mywords.rds"))
sr <- rc_read("l2d_s6_rows.tsv"); fits <- rc_read("l2d_s6_fits.tsv")
fits[, fkey := form_key]
fl <- c(avg = "in_avg", avg_core = "in_avg_core", evt = "in_evt", bkg = "in_bkg", hng = "in_hng")
FR <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form")
setkeyv(w, c(FR, "ratio", "scale"))
fmtn <- function(x) format(signif(x, 4), digits = 4, trim = TRUE)
sent <- function(row, F, wCu, wCi, ci, plan_text) {
  nm <- F
  cost_tail <- if (plan_text) (switch(F, U3 = "uncoupling at every major", U2 = "uncoupling", "the form")) else "uncoupling"
  other <- if (plan_text) "The pilot does not fix the cost of" else "Stage 4 does not fix the cost of"
  if (row == "open_counts") return("Too little to tell.")
  if (row == "open") return(paste0("Too little to tell. ", other, " ", nm, " within the tolerance."))
  if (row == "none") {
    if (wCi == "none") return(paste0("No material difference. On accuracy U0 stays. ", nm, " is within the tolerance at sides without data and at sides with data: it could be taken for another reason at no measured cost."))
    return(paste0("No material difference at sides without data: ", nm, " is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is ",
                  fmtn(ci[1]), " [", fmtn(ci[2]), ", ", fmtn(ci[3]), "]. On accuracy U0 stays. ", nm, " could be taken for another reason at no measured cost at sides without data."))
  }
  where_c <- c(if (wCu == "cost") "sides without data", if (wCi == "cost") "sides with data")
  where_h <- c(if (wCu == "help") "sides without data", if (wCi == "help") "sides with data")
  oth <- function(sd) if (sd == "cost" || sd == "help") NULL else NULL
  if (row == "cost") { ow <- if (wCu == "cost" && wCi != "cost") wCi else if (wCi == "cost" && wCu != "cost") wCu else "cost"
    return(paste0(nm, " costs. On these simulations ", cost_tail, " has a material price at ", paste(where_c, collapse = " and "), ". The other ratio: ", ow, ".")) }
  if (row == "help") { ow <- if (wCu == "help" && wCi != "help") wCi else if (wCi == "help" && wCu != "help") wCu else "help"
    return(paste0(nm, " helps at ", paste(where_h, collapse = " and "), " on these simulations. The other ratio: ", ow, ". This is a property of how these landscapes were built.")) }
  if (row == "mixed") return(paste0(nm, " costs at ", paste(where_c, collapse = " and "), " and helps at ", paste(where_h, collapse = " and "), " on these simulations."))
  NA_character_
}
out <- list()
for (i in seq_len(nrow(sr))) {
  s <- sr[i]; F <- s$form
  # planned fits of the cell
  k <- fits$fkey == F & fits[[fl[[s$stratum_set]]]] & fits$arm == s$arm
  if (s$rate_set != "lit1-3") k <- k & fits$rate_id == s$rate_set
  if (s$split_by == "group") k <- k & fits$group == s$level
  ff <- fits[k]
  n_planned <- nrow(ff); n_err <- sum(ff$status == "error"); n_not_complete <- sum(ff$file_state %in% c("started", "absent"))
  n_failed_final <- sum(!(ff$status %in% c("ok", "error")) & !(ff$file_state %in% c("started", "absent")))
  share_failed <- if (n_planned > 0) (n_err + n_failed_final) / n_planned else NA_real_
  cu <- mc[stratum_set == s$stratum_set & arm == s$arm & rate_set == s$rate_set & unit_set == s$unit_set & split_by == s$split_by & level == s$level & form == F & measure == "Cu"]
  ci <- mc[stratum_set == s$stratum_set & arm == s$arm & rate_set == s$rate_set & unit_set == s$unit_set & split_by == s$split_by & level == s$level & form == F & measure == "Ci"]
  nbCu <- if (nrow(cu)) cu$n_base else 0L; nbCi <- if (nrow(ci)) ci$n_base else 0L
  n1 <- if (nrow(cu)) cu$n_units else 0L
  ww <- function(r) { z <- w[.(s$stratum_set, s$arm, s$rate_set, s$unit_set, s$split_by, s$level, F, r, "raw")]; if (nrow(z) == 0 || is.na(z$word)) "open" else z$word }
  wCu <- ww("Cu"); wCi <- ww("Ci")
  cim <- if (nrow(ci)) c(ci$median, ci$lo, ci$hi) else rep(NA_real_, 3)
  strict <- s$rule == "strict"
  if (n_not_complete > 0) { row <- "not_readable"; ok <- NA_character_
  } else if (!is.na(share_failed) && share_failed > 0.05) { row <- "fail"; ok <- NA_character_
  } else if (nbCu < 10 || nbCi < 10 || n1 < 200) { row <- "open"; ok <- "counts"
  } else {
    cst <- (wCu == "cost" || wCi == "cost"); hlp <- (wCu == "help" || wCi == "help")
    if (cst && !hlp) row <- "cost" else if (hlp && !cst) row <- "help" else if (cst && hlp) row <- "mixed"
    else if (wCu == "none" && (if (strict) wCi == "none" else wCi %in% c("none", "open"))) row <- "none" else row <- "open"
    ok <- if (row == "open") "other" else NA_character_
  }
  key <- if (row == "open" && identical(ok, "counts")) "open_counts" else row
  out[[i]] <- data.table(i = i, n_planned = n_planned, n_error_recorded = n_err, n_failed_final = n_failed_final, n_not_complete = n_not_complete,
    share_failed = share_failed,
    n_lost_other_form = 0L, common_loss_share = if (n1 > 0 || n_planned > 0) 0 else NA_real_, pair_loss_share = if (n_planned > 0) 0 else NA_real_, pair_loss_above_5pct = FALSE, n_base_Cu = if (nbCu == 0) NA_integer_ else nbCu, n_base_Ci = if (nbCi == 0) NA_integer_ else nbCi,
    n_one_sided = n1, word_Cu = wCu, word_Ci = wCi, row = row, open_kind = ok,
    sentence_plan = sent(key, F, wCu, wCi, cim, TRUE), sentence_s4 = sent(key, F, wCu, wCi, cim, FALSE),
    main = (s$reading == "main" && s$rule == "in force" && s$unit_set == "common" && F != "U2"))
}
my <- cbind(sr[, .(reading, form, rule, unit_set, stratum_set, arm, rate_set, split_by, level)], rbindlist(out))
saveRDS(my, file.path(RC_OUT, "parts", "myrows.rds"))
cmp <- function(a, b) !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b))
res <- data.table(col = c("n_planned", "n_error_recorded", "n_failed_final", "n_not_complete", "share_failed", "n_base_Cu", "n_base_Ci", "n_one_sided", "word_Cu", "word_Ci", "row", "open_kind", "n_lost_other_form", "common_loss_share", "pair_loss_share", "pair_loss_above_5pct", "main", "sentence(stage-4 wording)", "sentence(plan 6.4 wording)"),
  differ = c(sum(cmp(my$n_planned, sr$n_planned)), sum(cmp(my$n_error_recorded, sr$n_error_recorded)), sum(cmp(my$n_failed_final, sr$n_failed_final)), sum(cmp(my$n_not_complete, sr$n_not_complete)),
    sum(cmp(my$share_failed, sr$share_failed)), sum(cmp(my$n_base_Cu, sr$n_base_Cu)), sum(cmp(my$n_base_Ci, sr$n_base_Ci)), sum(cmp(my$n_one_sided, sr$n_one_sided)),
    sum(cmp(my$word_Cu, sr$word_Cu)), sum(cmp(my$word_Ci, sr$word_Ci)), sum(cmp(my$row, sr$row)), sum(cmp(my$open_kind, sr$open_kind)), sum(cmp(my$n_lost_other_form, sr$n_lost_other_form)), sum(cmp(my$common_loss_share, sr$common_loss_share)), sum(cmp(my$pair_loss_share, sr$pair_loss_share)), sum(cmp(my$pair_loss_above_5pct, sr$pair_loss_above_5pct)), sum(cmp(my$main, sr$main)),
    sum(cmp(my$sentence_s4, trimws(sr$sentence))), sum(cmp(my$sentence_plan, trimws(sr$sentence)))), n = nrow(sr))
print(res); fwrite(res, file.path(RC_OUT, "parts", "rows_compare_summary.tsv"), sep = "\t")
bad <- which(cmp(my$sentence_s4, trimws(sr$sentence)))
if (length(bad)) { cat("first sentence differences (stage-4 wording):\n"); for (j in bad[1:min(3, length(bad))]) cat(" mine:", my$sentence_s4[j], "\n stored:", sr$sentence[j], "\n") }
badp <- which(cmp(my$sentence_plan, trimws(sr$sentence))); print(table(sr$row[badp], sr$form[badp]))
