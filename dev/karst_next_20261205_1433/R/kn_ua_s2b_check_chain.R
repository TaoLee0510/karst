# kn_ua_s2b_check_chain.R -- check A1 of stage 2B: draws the pilot data sets of the chain, and compares the records of the chain under the test label with the stored records of 2A-1 and 2A-2.
# A new file. Reads records of 2A-1 and 2A-2 (main runs it).
#
#   Rscript R/kn_ua_s2b_check_chain.R draw --s2a2-root DIR --out FILE
#   Rscript R/kn_ua_s2b_check_chain.R compare --root ROOT --tag uN --s2a-root DIR --s2a2-root DIR --s2a2-tag uN

KUA2B_CHAIN_KEY <- "UA|2B|chain|"
KUA2B_CHAIN_N <- c(own = 5L, cpl = 5L, `bg-G` = 1L, `bg-MG` = 1L)

# The kinds of source of a data set: where the K0 record comes from; the default fit stored or refitted; the coupled default-rate fit in its other folder.
kua2b_kinds <- function(study, u, def) {
  lapply(seq_len(nrow(u)), function(i) {
    d <- u$dataset_id[i]
    f <- def[def$dataset_id == d & def$role == "fit_K0", ]
    fr <- kua2_read_fit(study, f$fit_root, u$rate_id[i], f$fit_id, d, f$fit_sha)$rec
    c(paste0("K0 record in ", u$k_root[i]), paste0("default fit ", if (is.null(fr$state$fit)) "refitted" else "stored"),
      if (u$coupled[i] == "yes" && !identical(f$fit_root, f$root)) "coupled default fit in another folder")
  })
}
# The draw of spec 7 A1 from a frame of the pilot data sets (dataset_id, ua_group) and their kinds.
kua2b_draw <- function(u, kinds) {
  h <- vapply(u$dataset_id, function(d) digest::digest(enc2utf8(paste0(KUA2B_CHAIN_KEY, d)), algo = "sha256", serialize = FALSE), "")
  o <- order(h, method = "radix")
  group <- ifelse(u$ua_group == "pool3", "own", ifelse(u$ua_group == "stageC_old", "cpl", u$ua_group))
  pick <- unlist(lapply(names(KUA2B_CHAIN_N), function(g) o[group[o] == g][seq_len(min(KUA2B_CHAIN_N[[g]], sum(group == g)))]))
  for (k in sort(unique(unlist(kinds)), method = "radix")) {
    has <- vapply(kinds, function(z) k %in% z, NA)
    if (!any(has[pick])) pick <- c(pick, o[has[o]][1L])
  }
  u$dataset_id[pick]
}

kua2b_same <- function(a, b) isTRUE(identical(a, b))

# Compares, prints equal or not and the count. Returns the number of places that differ.
kua2b_compare_chain <- function(study, root, tag, s2a_root, s2a2_root, s2a2_tag, rules = km_rules) {
  root <- kua2b_root(study, root)
  units <- kub22_table(root, kub22_units_table("main"))
  res <- list()
  add <- function(what, same) res[[length(res) + 1L]] <<- data.frame(what = what, same = isTRUE(same), stringsAsFactors = FALSE)
  for (i in seq_len(nrow(units))) {
    d <- units$dataset_id[i]; rate <- units$rate_id[i]
    for (fit in c("true", "default")) {
      f <- kua22_bundle_file(root, root, fit, rate, d)
      g <- if (fit == "true") kua2_bundle_file(s2a_root, rate, d) else kua22_bundle_file(s2a_root, s2a2_root, fit, rate, d)
      a <- kua2_read_done(f)$rec; b <- kua2_read_done(g)$rec
      add(paste("bundle nodes", fit), kua2b_same(a$nodes, b$nodes))
      draws <- function(r, x, which) { z <- readRDS(if (fit == "true") kua2_draws_file(x, rate, d) else kua22_draws_file(x, x, fit, rate, d)); z[c("nodes", "model", "cal")] }
      if (!is.null(a$nodes) && !is.null(b$nodes)) add(paste("bundle draws", fit), kua2b_same(draws(a, root), draws(b, if (fit == "true") s2a_root else s2a2_root)))
      for (arm in KUB2B$C) {
        x <- kua2_read_done(kua22_fc_file(root, arm, "abm5", rate, d, fit))$rec
        y <- kua2_read_done(if (fit == "true") kua2_fc_file(s2a_root, arm, "abm5", rate, d) else kua22_fc_file(s2a2_root, arm, "abm5", rate, d, fit))$rec
        add(paste("forecast", arm, fit), all(vapply(c("map", "x0", "start_share", "replicates", "q", "status"), function(n) kua2b_same(x[[n]], y[[n]]), NA)))
      }
    }
    for (mode in c("main", "default")) {
      x <- readRDS(kub22_units_file(root, tag, rate, d, mode))$members
      y <- readRDS(kub22_units_file(s2a2_root, s2a2_tag, rate, d, mode))$members
      j <- match(paste(x$member, x$horizon), paste(y$member, y$horizon))
      z <- y[j, names(x), drop = FALSE]; rownames(z) <- NULL; rownames(x) <- NULL
      add(paste("unit rows", mode), !anyNA(j) && isTRUE(all.equal(x, z, tolerance = 0)))
    }
  }
  # the number of units in every comparison of the test scoring: rows with valid truth and every score it needs, counted from the unit records
  diff <- kl2g_read_plain(file.path(root, "score_s2b", "ua_diff.tsv"))
  rows <- do.call(rbind, lapply(seq_len(nrow(units)), function(i) do.call(rbind, lapply(c("main", "default"), function(mode) {
    r <- readRDS(kub22_units_file(root, tag, units$rate_id[i], units$dataset_id[i], mode))
    m <- r$members
    valid <- m$scored %in% TRUE & (is.null(r$truth_valid) | unname(r$truth_valid[as.character(m$horizon)]) %in% TRUE)
    data.frame(set = r$pilot_set, uid = paste(r$dataset_id, m$horizon), arm = m$arm, ok = valid & m$status %in% "ok" & is.finite(m$log_score) & !(m$fm_ok %in% FALSE), stringsAsFactors = FALSE)
  }))))
  bad <- 0L
  for (k in seq_len(nrow(diff))) {
    a <- diff$arm[k]; b <- diff$ref[k]
    suf <- if (grepl("+default", a, fixed = TRUE)) "+default" else ""
    need <- unique(c(a, b, paste0(if (nzchar(suf)) c("K0", "N") else c("K0", "N", "T"), suf)))
    x <- rows[rows$set == diff$set[k] & rows$ok, ]
    n <- length(Reduce(intersect, lapply(need, function(z) x$uid[x$arm == z])))
    bad <- bad + (n != as.numeric(diff$n_units[k]))
  }
  add("units counted in every comparison of the scoring", bad == 0L)
  tab <- do.call(rbind, res)
  s <- table(factor(tab$what, unique(tab$what)), factor(tab$same, c(TRUE, FALSE)))
  cat("## places compared: equal, not equal\n"); print(s)
  cat(sprintf("data sets %d; comparisons of the scoring %d; places that differ %d; %s\n", nrow(units), nrow(diff), sum(!tab$same), if (all(tab$same)) "A1 holds" else "A1 FAILS"))
  invisible(sum(!tab$same))
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2b_check_chain.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_s2b_lib.R"))
  kua2b_load(KN_STUDY)
  sys.source(file.path(KN_STUDY, "R", "kn_ua_s2b_tables.R"), globalenv())
  args <- commandArgs(trailingOnly = TRUE)
  mode <- if (length(args)) args[[1L]] else ""
  opt <- function(k) { i <- match(k, args); if (is.na(i) || i == length(args)) stop("missing option ", k, call. = FALSE); args[[i + 1L]] }
  r <- tryCatch({
    kua2b_code_check(KN_STUDY)
    libs <- kub22_libs(KN_STUDY)
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    if (mode == "draw") {
      s2a2 <- kl2g_abs(opt("--s2a2-root"), KN_STUDY)
      out <- kl2g_abs(opt("--out"), KN_STUDY)
      if (file.exists(out)) kua2b_stop("the list exists already")
      ids <- kua2b_pilot_ids(s2a2)
      cand <- kua2b_candidates(KN_STUDY, "test", ids)
      F <- kua2b_frame(KN_STUDY, cand[cand$eligible, , drop = FALSE], libs)
      kinds <- kua2b_kinds(KN_STUDY, F$u, F$def)
      pick <- kua2b_draw(F$u, kinds)
      writeLines(pick, out)
      x <- F$u[match(pick, F$u$dataset_id), ]
      print(table(x$ua_group))
      for (k in unique(unlist(kinds))) cat(sprintf("kind '%s': %d of the drawn\n", k, sum(vapply(kinds[match(pick, F$u$dataset_id)], function(z) k %in% z, NA))))
      cat(sprintf("%d data sets written to %s\n", length(pick), out))
    } else if (mode == "compare") {
      n <- kua2b_compare_chain(KN_STUDY, opt("--root"), opt("--tag"), kl2g_abs(opt("--s2a-root"), KN_STUDY), kl2g_abs(opt("--s2a2-root"), KN_STUDY), opt("--s2a2-tag"))
      if (n > 0) quit(status = 1L)
    } else stop("usage: kn_ua_s2b_check_chain.R draw|compare ...", call. = FALSE)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    message("kn_ua_s2b_check_chain: ", conditionMessage(r))
    quit(status = if (!is.null(r$exit)) r$exit else 1L)
  }
}
