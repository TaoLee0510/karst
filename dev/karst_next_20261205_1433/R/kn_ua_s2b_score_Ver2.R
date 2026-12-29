# kn_ua_s2b_score_Ver2.R -- made from R/kn_ua_s2b_score.R (sha256 5aec35151a87079949a6dfdb575a246cb8f2e3aa87b60837f10ecaaf6007391a) by UA_2B.1f (briefs/UA_2B.1f_fix.md). Changed: S-6 all checks before the start; S-7 the start is taken with dir.create(); S-10 ua_sel_rate values; R-1; R-3; a switch that gives the tables as 2A-2 built them (check A2).
# kn_ua_s2b_score_Ver2.R -- the scorer of line UA, stage 2B (design/D_UA_STAGE2B_r3.md parts 3 to 6). A new file: the frozen scorer's functions make the comparisons and most tables; here are the
# guardrails of part 4, naming and verdict of part 5 (pure functions), the tables that the frozen scorer does not have, and the one scoring.
#
#   Rscript R/kn_ua_s2b_score_Ver2.R --root ROOT --tag uN [--outcomes FILE] [--restart]
# Screen: words, states and counts only. Exit codes: 0 done, 1 refused or a failed check, 3 an input is missing, 5 a guard refused a read.

KUB2B_STATES <- c("holds", "broken", "cannot be read")

# ---- part 4: the states, from numbers --------------------------------------------------------------------------------------------------------

kua2b_st_fb <- function(lo, n_base) if (!isTRUE(n_base >= KUB22$min_bases) || !is.finite(lo)) "cannot be read" else if (lo >= KUB22$fb_bound) "holds" else "broken"
kua2b_st_major <- function(a, b, n_base) if (!isTRUE(n_base >= KUB22$min_bases) || !is.finite(a) || !is.finite(b)) "cannot be read" else if (a <= KUB22$major_factor * b) "holds" else "broken"
kua2b_st_fd <- function(valid, missing, bad_fm, n_base)
  if (!isTRUE(n_base >= KUB22$min_bases) || valid <= 0) "cannot be read" else if (bad_fm || 100 * missing > KUB22$missing_percent * valid) "broken" else "holds"
kua2b_st_fdd <- function(hi, n_base) if (!isTRUE(n_base >= KUB22$min_bases) || !is.finite(hi)) "cannot be read" else if (hi < 0) "broken" else "holds"
kua2b_combine <- function(states) if ("broken" %in% states) "broken" else if ("cannot be read" %in% states) "cannot be read" else "holds"

kua2b_fd_counts <- function(W, set, arm) {
  x <- kub22_arm(W, set, "abm5", arm)
  list(valid = sum(x$valid), missing = sum(x$valid & !is.finite(x$ls)), bad = any(x$fm_ok %in% FALSE), n_base = length(unique(x$base[x$valid])))
}

# Every row of part 4 for both configurations. Wt: true-rate frame; Wd: default-rate frame (arms arm+default).
kua2b_guardrails <- function(Wt, Wd, n_boot, cache) {
  out <- list()
  add <- function(C, id, set, value, bound, n_base, n_units, state, hangs = "-")
    out[[length(out) + 1L]] <<- data.frame(C = C, id = id, set = set, value = value, bound = bound, n_base = as.integer(n_base), n_units = as.integer(n_units), state = state, hangs = hangs, stringsAsFactors = FALSE)
  for (C in KUB2B$C) {
    for (s in KUB22$bg_sets) {
      r <- kub22_compare(Wt, s, "abm5", C, "K0", n_boot, cache)
      add(C, "F-b log score C-K0, lower end", s, r$lo, KUB22$fb_bound, r$n_base, r$n_units, kua2b_st_fb(r$lo, r$n_base))
    }
    for (s in KUB22$main_sets) {
      p <- kub22_major_pair(Wt, s, "abm5", C, "K0")
      add(C, "error at frequent karyotypes", s, p$a, KUB22$major_factor * p$b, p$n_base, p$n_units, kua2b_st_major(p$a, p$b, p$n_base))
    }
    for (s in KUB22$sets) {
      n <- kua2b_fd_counts(Wt, s, C)
      add(C, "F-d records without a score or failing fm_check_run", s, if (n$valid) n$missing / n$valid else NA_real_, KUB22$missing_percent / 100, n$n_base, n$valid,
          kua2b_st_fd(n$valid, n$missing, n$bad, n$n_base))
    }
    for (s in KUB22$main_sets) {
      r <- kub22_compare(Wd, s, "abm5", paste0(C, "+default"), "K0+default", n_boot, cache)
      add(C, "F-d default rate, C-K0 upper end", s, r$hi, 0, r$n_base, r$n_units, kua2b_st_fdd(r$hi, r$n_base))
    }
  }
  # 4.2: the signal rule, on the units of both configurations, K0, N and T
  for (s in KUB22$main_sets) {
    g <- kub22_rule52(Wt, s, "abm5", KUB2B$C, n_boot)
    for (C in KUB2B$C) {
      x <- if (is.null(g)) NULL else g[g$C == C, , drop = FALSE]
      if (is.null(x) || !nrow(x)) add(C, "4.2 selection signal", s, NA_real_, 0, 0L, 0L, "cannot be read")
      else add(C, "4.2 selection signal", s, x$minus_N_lo, 0, x$n_base, x$n_units, x$state, x$hangs)
    }
  }
  do.call(rbind, out)
}

# ---- part 5: naming and verdict, pure ------------------------------------------------------------------------------------------------------------

# words: word of C2 - C1 on the two main sets; g2: combined state of the guardrails of C2. Returns list(named "C1"|"C2"|"nothing", step, both_on_page).
kua2b_name <- function(words, g2) {
  r <- function(named, step, both = "no") list(named = named, step = step, both_on_page = both)
  if (any(words == "not read")) return(r("nothing", 1L))
  stepup <- any(words == "better") && all(words %in% c("better", "ahead"))
  if (!stepup) return(r("C1", 2L, if (any(words == "better")) "yes" else "no"))
  if (g2 == "broken") return(r("C1", 3L))
  if (g2 == "cannot be read") return(r("nothing", 4L))
  r("C2", 5L)
}
# words: word of C - K0 on the two main sets (named); guard: rows of one configuration (id, set, state). Returns list(verdict, reasons).
kua2b_judge <- function(words, guard) {
  notbetter <- words[words != "not read" & words != "better"]
  unread_w <- words[words == "not read"]
  broken <- guard[guard$state == "broken", , drop = FALSE]
  unread <- guard[guard$state == "cannot be read", , drop = FALSE]
  lab <- function(x, what) if (nrow(x)) paste(what, x$id, "on", x$set) else character(0)
  reasons <- c(if (length(notbetter)) sprintf("C - K0 on %s is '%s', not 'better'", names(notbetter), notbetter),
               lab(broken, "guardrail broken:"), lab(unread, "guardrail cannot be read:"),
               if (length(unread_w)) sprintf("C - K0 on %s is not read", names(unread_w)))
  verdict <- if (length(notbetter) || nrow(broken)) "not verified" else if (nrow(unread) || length(unread_w)) "not verified, not readable" else "verified on development data"
  list(verdict = verdict, reasons = reasons)
}

kua2b_position <- function(r) if (!is.finite(r$lo) || !is.finite(r$hi)) "not read" else if (r$lo > 0) "above" else if (r$hi < 0) "below" else "not shown to differ"

# The words, the case of part 5, the named configuration, the verdict with all reasons, and the lines of the first page, as rows item, set, value.
kua2b_decision <- function(Wt, Wd, guard, n_boot, cache) {
  out <- list()
  add <- function(item, set, value) out[[length(out) + 1L]] <<- data.frame(item = item, set = set, value = as.character(value), stringsAsFactors = FALSE)
  word <- function(W, a, b) stats::setNames(vapply(KUB22$main_sets, function(s) kub22_compare(W, s, "abm5", a, b, n_boot, cache)$word, ""), KUB22$main_sets)
  w21 <- word(Wt, KUB2B$C[2L], KUB2B$C[1L])
  for (s in names(w21)) add("word C2-C1", s, w21[[s]])
  wk <- list(); state <- list()
  for (i in 1:2) {
    C <- KUB2B$C[i]; wk[[C]] <- word(Wt, C, "K0"); state[[C]] <- kua2b_combine(guard$state[guard$C == C])
    for (s in KUB22$main_sets) add(sprintf("word C%d-K0", i), s, wk[[C]][[s]])
    add(sprintf("guardrails C%d", i), "-", state[[C]])
  }
  n <- kua2b_name(w21, state[[2L]])
  add("naming step", "-", n$step); add("named", "-", n$named); add("both words of C2-C1 on the first page", "-", n$both_on_page)
  if (n$named == "nothing") { add("verdict", "-", "nothing is named; Tao decides"); return(do.call(rbind, out)) }
  C <- KUB2B$C[c(C1 = 1L, C2 = 2L)[[n$named]]]
  j <- kua2b_judge(wk[[C]], guard[guard$C == C, ])
  add("verdict", "-", j$verdict)
  for (x in j$reasons) add("reason", "-", x)
  for (s in KUB22$main_sets) {
    add("against neutral, true rate", s, kua2b_position(kub22_compare(Wt, s, "abm5", C, "N", n_boot, cache)))
    add("against neutral, default rate", s, kua2b_position(kub22_compare(Wd, s, "abm5", paste0(C, "+default"), "N+default", n_boot, cache)))
    add("word C-K0, default rate", s, kub22_compare(Wd, s, "abm5", paste0(C, "+default"), "K0+default", n_boot, cache)$word)
  }
  add("F-d default rate of the named", "-", kua2b_combine(guard$state[guard$C == C & startsWith(guard$id, "F-d default")]))
  do.call(rbind, out)
}

# ---- the tables that the frozen scorer does not have -------------------------------------------------------------------------------------------

# The classes of part 3 of the data sets of one set: list(class -> dataset ids). `info`: dataset_id, set, coupled, group, rate_id, level, event.
kua2b_classes <- function(info, set) {
  x <- info[info$set == set, , drop = FALSE]
  if (!nrow(x)) return(list())
  cl <- if (all(x$coupled == "no")) list(x$group, paste0(x$group, ":", x$rate_id)) else list(paste0(x$level, ":event_", x$event))
  out <- list()
  for (v in cl) out <- c(out, split(x$dataset_id, v))
  out[order(names(out), method = "radix")]
}
kua2b_by_landscape <- function(Wt, Wd, info, n_boot, cache) {
  out <- list()
  for (rate in c("true", "default")) {
    W <- if (rate == "true") Wt else Wd
    suf <- if (rate == "true") "" else "+default"
    for (s in KUB22$main_sets) for (cl in names(kua2b_classes(info, s))) {
      ids <- kua2b_classes(info, s)[[cl]]
      for (p in list(c(KUB2B$C[1L], "K0"), c(KUB2B$C[2L], "K0"), c(KUB2B$C[2L], KUB2B$C[1L]), c(KUB2B$C[1L], "N"), c(KUB2B$C[2L], "N"))) {
        a <- paste0(p[1L], suf); b <- paste0(p[2L], suf)
        r <- kub22_compare(W, s, "abm5", a, b, n_boot, cache, keep = function(y) y$dataset_id %in% ids, tag = paste0("|land:", cl))
        x <- kub22_common(W, s, "abm5", kub22_refs(W, s, "abm5", a, b))[[a]]
        out[[length(out) + 1L]] <- data.frame(set = s, rate = rate, class = cl, arm = a, ref = b, n_data_sets = length(unique(x$dataset_id[x$dataset_id %in% ids])), r[, c("n_units", "n_base", "D", "lo", "hi")],
                                              stringsAsFactors = FALSE)
      }
    }
  }
  kub22_bind(out)
}
# F-b and C - N on the held-out and on the pilot control bases apart. Set names all_bg-G:heldout and so on.
kua2b_controls_by_half <- function(Wt, info, n_boot, cache) {
  out <- list()
  for (s in KUB22$bg_sets) for (h in c("heldout", "pilot")) {
    ids <- info$dataset_id[info$set == s & info$ua_half == h]
    name <- paste0(s, ":", h)
    W <- Wt[Wt$set == s & Wt$dataset_id %in% ids, , drop = FALSE]
    if (!nrow(W)) next
    W$set <- name
    for (C in KUB2B$C) for (b in c("K0", "N")) {
      r <- kub22_compare(W, name, "abm5", C, b, n_boot, cache)
      out[[length(out) + 1L]] <- data.frame(set = name, arm = C, ref = b, n_data_sets = length(unique(W$dataset_id)), r[, c("n_units", "n_base", "D", "lo", "hi")], stringsAsFactors = FALSE)
    }
  }
  kub22_bind(out)
}
# C1, C2 and K0 minus alfak (both builds), both rates. W holds the alfak rows (arms Am, Ad and Am+default, Ad+default). Units: valid truth and a finite score of the two sides, K0 and N.
kua2b_alfak_table <- function(W, n_boot, cache) {
  W <- W[!grepl("^T", W$arm), , drop = FALSE]                                   # T is not asked for here
  out <- list()
  for (suf in c("", "+default")) for (s in KUB22$sets) for (arm in c(KUB2B$C, "K0")) for (build in KUB2B$alfak) {
    a <- paste0(arm, suf); b <- paste0(build, suf)
    x <- kub22_arm(W, s, "abm5", b)
    if (!nrow(x) || !nrow(kub22_arm(W, s, "abm5", a))) next
    r <- kub22_compare(W, s, "abm5", a, b, n_boot, cache)
    u <- kub22_common(W, s, "abm5", kub22_refs(W, s, "abm5", a, b))[[a]]
    valid <- x[x$valid, , drop = FALSE]
    none <- setdiff(unique(valid$dataset_id), unique(valid$dataset_id[is.finite(valid$ls)]))
    out[[length(out) + 1L]] <- data.frame(set = s, arm = a, ref = b, n_data_sets = length(unique(u$dataset_id)), r[, c("n_units", "n_base", "D", "lo", "hi")], n_without_alfak = length(none), stringsAsFactors = FALSE)
  }
  kub22_bind(out)
}
# alfak's rows: the frame rows of K0 (K0+default) with the score of the stored unit record of line L2d. `members_of(dataset_id, rate)`: the members table of the stored record of that rate.
kua2b_alfak_rows <- function(W, members_of) {
  out <- list()
  for (suf in c("", "+default")) {
    base <- W[W$arm == paste0("K0", suf) & W$engine == "abm5", , drop = FALSE]
    for (d in unique(base$dataset_id)) {
      m <- members_of(d, if (suf == "") "true" else "default")
      for (build in KUB2B$alfak) {
        x <- base[base$dataset_id == d, , drop = FALSE]
        y <- m[m$member == build, , drop = FALSE]
        y <- y[match(x$horizon, as.numeric(y$horizon)), , drop = FALSE]
        x$arm <- paste0(build, suf)
        x$ls <- ifelse(y$status %in% "ok" & is.finite(as.numeric(y$log_score)), as.numeric(y$log_score), NA_real_)
        x$fm_ok <- NA
        out[[length(out) + 1L]] <- x
      }
    }
  }
  do.call(rbind, out)
}
kua2b_stored_members <- function(study, info) {
  function(d, rate) {
    r <- info[info$dataset_id == d, ]
    s <- kus_stored_unit(study, r$unit_label, r$rate_id, r$unit_row_id, r$unit_sha)
    want <- if (rate == "true") c("oracle", "both") else c("default", "both")
    hit <- Filter(function(z) as.character(z$arm) %in% want, s$record$records)
    if (!length(hit)) return(data.frame(member = character(0), horizon = numeric(0), status = character(0), log_score = numeric(0)))
    hit[[1L]]$members
  }
}

# ua_by_rate, the signal: the point value only (mean over the three days of the rank correlations, if all three can be computed). Read by no rule.
kua2b_sel_rate <- function(W, t) {
  for (i in seq_len(nrow(t))) {
    x <- kub22_common(W, t$set[i], t$engine[i], kub22_refs(W, t$set[i], t$engine[i], t$arm[i], t$ref[i]))
    k <- x[[t$arm[i]]]$rate_id == t$rate_id[i]
    u <- kub22_own_units(lapply(x, function(y) y[k, , drop = FALSE]), t$arm[i], t$ref[i])
    u <- u[is.finite(u$b1) & is.finite(u$p1) & is.finite(u$b2) & is.finite(u$p2), , drop = FALSE]
    d <- vapply(KUB22$days, function(h) { y <- u[u$horizon == h, ]; if (nrow(y) < 2L) NA_real_ else fm_spearman(y$b1, y$p1) - fm_spearman(y$b2, y$p2) }, 0)
    t$estimate[i] <- if (all(is.finite(d))) mean(d) else NA_real_
  }
  t$lo <- NA_real_; t$hi <- NA_real_; t$status <- "value only"
  t
}

# ---- all tables ------------------------------------------------------------------------------------------------------------------------------------

# W: true and default rows of the frame (column fit); Walf: W with alfak rows added (NULL: no alfak table); recs: the unit records; info: one row per data set. Returns the named list of tables.
# as_2a2 (check A2 only): the default-rate tables whole, no set filter and no values by rate, as the scorer of 2A-2 wrote them.
kua2b_score_core <- function(W, Walf, recs, info, n_boot, cache = ka4s_new_cache(), as_2a2 = FALSE) {
  Wt <- W[W$fit == "true", , drop = FALSE]; Wd <- W[W$fit == "default", , drop = FALSE]
  files <- kub22_tables_of(Wt, n_boot, cache)
  fd <- kub22_tables_of(Wd, n_boot, cache)
  for (n in if (as_2a2) union(names(files), names(fd)) else c("ua_ls", "ua_w1", "ua_start_share")) files[[n]] <- kub22_bind(Filter(Negate(is.null), list(files[[n]], fd[[n]])))
  # the default rate: no true landscape, so the pairs are C1, C2 against K0 and N, C2 - C1 and K0 - N
  pairs <- list(c(KUB2B$C[1L], "K0"), c(KUB2B$C[2L], "K0"), c(KUB2B$C[1L], "N"), c(KUB2B$C[2L], "N"), c(KUB2B$C[2L], KUB2B$C[1L]), c("K0", "N"))
  dd <- list(); dh <- list()
  for (s in KUB22$sets) for (p in pairs) {
    a <- paste0(p[1L], "+default"); b <- paste0(p[2L], "+default")
    if (!nrow(kub22_arm(Wd, s, "abm5", a)) || !nrow(kub22_arm(Wd, s, "abm5", b))) next
    dd[[length(dd) + 1L]] <- kub22_compare(Wd, s, "abm5", a, b, n_boot, cache)
    for (h in KUB22$days) dh[[length(dh) + 1L]] <- cbind(kub22_compare(Wd, s, "abm5", a, b, n_boot, cache, keep = function(y) y$horizon == h, tag = paste0("|day", h)), horizon = h)
  }
  files$ua_diff <- kub22_bind(c(list(files$ua_diff), dd))
  files$ua_diff_by_day <- kub22_bind(c(list(files$ua_diff_by_day), dh))
  if (!as_2a2) {
    for (n in c("ua_by_rate", "ua_sel_rate")) if (!is.null(files[[n]])) files[[n]] <- files[[n]][files[[n]]$set == KUB22$main_sets[1L], , drop = FALSE]
    if (!is.null(files$ua_sel_rate)) files$ua_sel_rate <- kua2b_sel_rate(Wt, files$ua_sel_rate)
  }
  R <- kub22_readings(Wt, KUB2B$C, n_boot)
  files$ua_sel <- kub22_bind(list(files$ua_sel, R$sel))
  files$ua_d_i <- R$di
  files$ua_guard52 <- R$guard52
  files$ua_guardrails <- kua2b_guardrails(Wt, Wd, n_boot, cache)
  files$ua_decision <- kua2b_decision(Wt, Wd, files$ua_guardrails, n_boot, cache)
  files$ua_by_landscape <- kua2b_by_landscape(Wt, Wd, info, n_boot, cache)
  files$ua_controls_by_half <- kua2b_controls_by_half(Wt, info, n_boot, cache)
  if (!is.null(Walf)) files$ua_alfak <- kua2b_alfak_table(Walf, n_boot, cache)
  state <- kub22_bind(lapply(recs, function(r) cbind(dataset_id = r$dataset_id, set = r$pilot_set, r$state, stringsAsFactors = FALSE)))
  state$failed <- !(state$completed %in% TRUE & state$run_status %in% c("ok", "partial"))
  files$ua_counts <- kub22_counts(state)
  files$ua_failures <- kub22_bind(lapply(split(state, list(state$arm, state$engine), drop = TRUE), function(x)
    data.frame(arm = x$arm[1L], engine = x$engine[1L], n_planned = nrow(x), n_failed = sum(x$failed), n_not_positive = sum(x$failed & x$message %in% KUA2$not_positive),
               above_5pct = if (100 * sum(x$failed) > KUB22$max_fail_percent * nrow(x)) "yes" else "no", stringsAsFactors = FALSE)))
  files$ua_close_pairs <- kub22_close(W)
  files$ua_no_distance <- kub22_no_distance(W)
  files$`kh/ua_kh` <- kub22_kh_table(recs, W, n_boot)
  files
}

# The unit records of both rates of a label, with every check that needs no score: records present, planned forecasts present or declared in `o` (--outcomes), and the tie of the records to their
# inputs. collect: a new forecast that is absent is listed (the check before the scoring writes that list) instead of stopping.
kua2b_gather <- function(study, root, tag, o = NULL, collect = FALSE) {
  A <- kua2b_allowed(root)
  man_sha <- kn_run2_sha256(kub22_manifest_file(root, "main"))
  units <- kub22_table(root, kub22_units_table("main")); unitsd <- kub22_table(root, kub22_units_table("default"))
  if (!setequal(units$dataset_id, A$ids) || !setequal(unitsd$dataset_id, A$ids)) kua2b_stop("the units tables do not hold the data sets of the label")
  kua2b_no_old(c(unlist(units), unlist(unitsd)))
  ctx <- list(study = study, root = root, in_root = root, unit_hash = kub22_code_hash(study, "units"), manifest_sha = man_sha, fc_hash = kub22_fc_hash(study))
  recs <- list(); ufiles <- character(0); absent <- list()
  for (mode in c("main", "default")) {
    u <- if (mode == "main") units else unitsd
    f <- vapply(seq_len(nrow(u)), function(i) kub22_units_file(root, tag, u$rate_id[i], u$dataset_id[i], mode), "")
    gone <- f[!(file.exists(f) & file.exists(paste0(f, ".run.tsv")))]
    if (length(gone)) kl2g_missing(sprintf("refused before any record is read: %d of %d unit records are absent", length(gone), length(f)))
    planned <- kub22_planned(ctx, u)
    there <- file.exists(planned$file) & file.exists(paste0(planned$file, ".run.tsv"))
    name <- kub22_arm_name(planned$arm, planned$fit)
    declared <- rep(FALSE, nrow(planned))
    if (!is.null(o)) declared <- paste(planned$dataset_id, name, planned$engine) %in% paste(o$dataset_id, o$arm, o$engine)
    if (any(declared & there)) kua2b_stop("the outcomes file names a record that is there")
    if (collect) {
      new <- !there & planned$source == "new"
      if (any(new)) absent[[mode]] <- data.frame(dataset_id = planned$dataset_id[new], arm = name[new], engine = planned$engine[new], outcome = "absent", stringsAsFactors = FALSE)
      declared <- declared | new
    }
    if (any(!there & !declared)) kl2g_missing(sprintf("refused before any record is read: %d planned records are absent", sum(!there & !declared)))
    r <- lapply(f, function(x) kua2_read_done(x)$rec)
    ctx$mode <- mode
    kub22_tie(r, u, planned, ctx)
    recs <- c(recs, r); ufiles <- c(ufiles, f)
  }
  list(recs = recs, ufiles = ufiles, units = units, man_sha = man_sha, absent = kub22_bind(absent), n_absent = sum(vapply(absent, nrow, 0L)))
}

# The labelled cells, pinned; NULL if every record holds its truth validity.
kua2b_cells <- function(recs, study, cells_file = NULL) {
  if (!any(vapply(recs, function(r) is.null(r$truth_valid) || anyNA(r$truth_valid), NA))) return(NULL)
  cf <- kl2g_abs(if (is.null(cells_file)) KL2G$truth_cells else cells_file, study)
  if (!identical(kn_run2_sha256(cf), KL2G$truth_cells_sha256)) kua2b_stop("the cells file is not the pinned one (sha256)")
  kl2g_read_plain(cf)
}

# The frame of the unit records of both rates.
kua2b_frame_of <- function(recs, study, cells_file = NULL) kub22_frame(recs, kua2b_cells(recs, study, cells_file))

kua2b_info <- function(units) data.frame(dataset_id = units$dataset_id, set = units$pilot_set, ua_half = units$ua_half, coupled = units$coupled, group = units$group, rate_id = units$rate_id,
                                         level = units$level, event = units$event, unit_label = units$unit_label, unit_row_id = units$unit_row_id, unit_sha = units$unit_sha, stringsAsFactors = FALSE)

# ---- the one scoring -----------------------------------------------------------------------------------------------------------------------------

# Main mode: log/ua_s2b_scoring_started.txt is written first and refuses every later scoring. --restart: once, for the same label and code, after a scoring that left no complete manifest (spec 7).
kua2b_started <- function(study, root, code_sha, restart) {
  f <- file.path(study, KUB2B$started); lock <- sub("\\.txt$", ".lock", f)
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  line <- sprintf("label %s time %s code_list %s", basename(root), format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), code_sha)
  if (!restart) {
    if (file.exists(f) || !dir.create(lock, showWarnings = FALSE)) kua2b_stop("refused: the scoring has been started before; a second scoring is not made (spec 7)")   # one winner
    writeLines(line, f); return(invisible(TRUE))
  }
  if (!file.exists(f)) kua2b_stop("refused: --restart without an earlier start")
  l <- readLines(f, warn = FALSE)
  if (length(l) != 1L || !grepl(sprintf("label %s ", basename(root)), l[1L], fixed = TRUE) || !grepl(code_sha, l[1L], fixed = TRUE) ||
      any(file.exists(file.path(root, c("score_s2b", "score_s2b.partial", "score_s2b.partial2"), "ua_manifest.tsv"))) || !dir.create(paste0(lock, ".restart"), showWarnings = FALSE))
    kua2b_stop("refused: a restart is for one crashed scoring of the same label and code without a complete manifest, once")
  writeLines(c(l, paste("restart", line)), f)
  invisible(TRUE)
}

kua2b_score <- function(study, root, tag, outcomes = NULL, restart = FALSE, n_boot = KUS$n_boot, cells_file = NULL) {
  root <- kua2b_root(study, root)
  run <- kua2b_start(study, root)
  if (!grepl("^u[0-9]+$", tag)) kua2b_stop("--tag must be u followed by digits")
  A <- kua2b_allowed(root)
  if (!identical(A$mode, run)) kua2b_stop("refused: the tables of this label were made in another mode")
  out <- file.path(root, "score_s2b"); tmp <- paste0(out, if (restart) ".partial2" else ".partial")
  if (file.exists(out) || file.exists(tmp) || (!restart && file.exists(paste0(out, ".partial2")))) kua2b_stop("refused: the data sets are scored once; a score folder (or an unfinished one) exists in this label")
  G <- kua2b_gather(study, root, tag, if (is.null(outcomes)) NULL else kl2g_read_plain(kl2g_abs(outcomes, study)))     # every check that needs no value, before the start is taken
  cells <- kua2b_cells(G$recs, study, cells_file)
  if (run == "main") kua2b_started(study, root, kua2b_code_check(study), restart)
  man_sha <- G$man_sha; units <- G$units; recs <- G$recs; ufiles <- G$ufiles
  W <- kub22_frame(recs, cells)
  info <- kua2b_info(units)
  Walf <- rbind(W, kua2b_alfak_rows(W, kua2b_stored_members(study, info)))
  files <- kua2b_score_core(W, Walf, recs, info, n_boot)
  dir.create(file.path(tmp, "kh"), recursive = TRUE, showWarnings = FALSE)
  for (n in names(files)) { f <- file.path(tmp, paste0(n, ".tsv")); kua2_assert_out(f, root); kn_run2_write_tsv(files[[n]], f) }
  g <- files$ua_guardrails; dec <- files$ua_decision
  sheet <- c(sprintf("UA stage 2B: scoring of the label %s", basename(root)), sprintf("data sets %d", nrow(units)), "",
             "## decision", sprintf("%s %s: %s", dec$item, dec$set, dec$value), "",
             "## guardrails", sprintf("%s %s %s: %s", g$C, g$id, g$set, g$state), "",
             "## failures (planned, failed)", with(files$ua_failures, sprintf("%s %s: %d, %d", arm, engine, n_planned, n_failed)), "",
             "## hashes", sprintf("code list %s", kua2b_code_check(study)), sprintf("spec sha256 %s", KUB2B$spec_sha256), sprintf("manifest of the tables %s", man_sha))
  writeLines(sheet, file.path(tmp, "ua_sheet.txt"))
  written <- c(paste0(names(files), ".tsv"), "ua_sheet.txt")
  kn_run2_write_tsv(data.frame(role = c(rep("output", length(written)), rep("unit_record", length(ufiles))), file = c(written, substring(ufiles, nchar(root) + 2L)),
                               sha256 = c(vapply(file.path(tmp, written), kn_run2_sha256, ""), vapply(ufiles, kn_run2_sha256, "")), stringsAsFactors = FALSE), file.path(tmp, "ua_manifest.tsv"))
  if (!file.rename(tmp, out)) kua2b_stop("the partial score folder could not be renamed")
  cat(paste(sheet, collapse = "\n"), "\n", sep = "")
  cat(sprintf("scored %d data sets; %d tables in %s\n", nrow(units), length(files), out))
  invisible(list(files = files, out = out))
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2b_score_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_s2b_lib_Ver2.R"))
  kua2b_load(KN_STUDY)
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(k) { i <- match(k, args); if (is.na(i)) return(NULL); if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
  if (is.null(opt("--root")) || is.null(opt("--tag")) || any(startsWith(args, "--") & !(args %in% c("--root", "--tag", "--outcomes", "--restart"))))
    stop("usage: kn_ua_s2b_score_Ver2.R --root ROOT --tag uN [--outcomes FILE] [--restart]", call. = FALSE)
  r <- tryCatch({
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    kua2b_score(KN_STUDY, opt("--root"), opt("--tag"), outcomes = opt("--outcomes"), restart = "--restart" %in% args)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_s2b_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
