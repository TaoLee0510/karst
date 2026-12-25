#!/usr/bin/env Rscript
# dev/improve/t2b/PLAN.md, local.
#   Rscript dev/improve/t2b/eval_t2b.R v7   # thresholds, candidates on v7, choice
#   Rscript dev/improve/t2b/eval_t2b.R v8   # the frozen choice judged once on v8
# Reads DEV_RESULTS/improve/t2b/{thresholds,collect_v7,collect_v8,salehi}.rds;
# writes eval_v7.rds or eval_v8.rds.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
stage <- commandArgs(TRUE)[1]
p <- function(name) imp_path("t2b", name)
share <- function(a, b) if (sum(b) > 0) sum(a) / sum(b) else 0
cells <- function(x, form) do.call(rbind, lapply(split(x, list(x$family, x$truth_multiple), drop = TRUE), function(y)
  data.frame(family = y$family[1], multiple = y$truth_multiple[1], datasets = nrow(y),
             base_calls = sum(y[[paste0(form, "_base_calls")]]), rob_calls = sum(y[[paste0(form, "_rob_calls")]]),
             base_wrong = share(y[[paste0(form, "_base_wrong")]], y[[paste0(form, "_base_calls")]]),
             rob_wrong = share(y[[paste0(form, "_rob_wrong")]], y[[paste0(form, "_rob_calls")]]),
             base_power = share(y[[paste0(form, "_base_hit")]], y[[paste0(form, "_effect")]]),
             rob_power = share(y[[paste0(form, "_rob_hit")]], y[[paste0(form, "_effect")]]))))
judge <- function(x, form) {
  ct <- cells(x, form)
  fam <- unique(ct$family)
  A <- vapply(fam, function(f) {
    ref <- ct$base_wrong[ct$family == f & ct$multiple == 1]
    hi <- ct[ct$family == f & ct$multiple %in% c(4, 16), ]
    length(ref) == 1 && all(hi$rob_wrong <= ref + 0.05 + 1e-12)
  }, logical(1))
  B <- vapply(fam, function(f) { r <- ct[ct$family == f & ct$multiple == 1, ]; r$rob_power >= 0.8 * r$base_power - 1e-12 }, logical(1))
  e3 <- x[x$design %in% "e3", ]
  rate <- c(base = share(e3[[paste0(form, "_base_calls")]], e3[[paste0(form, "_nodes")]]),
            rob = share(e3[[paste0(form, "_rob_calls")]], e3[[paste0(form, "_nodes")]]))
  C <- if (nrow(e3)) rate[["rob"]] <= 0.05 else NA
  list(cells = ct, A = A, B = B, C = C, e3_rate = rate,
       pass = all(A) && all(B) && (is.na(C) || C),
       power_x1 = share(x[[paste0(form, "_rob_hit")]][x$truth_multiple == 1], x[[paste0(form, "_effect")]][x$truth_multiple == 1]))
}
show <- function(j, label) {
  cat("\n==", label, "==\n"); print(j$cells, digits = 3, row.names = FALSE)
  cat("A:", paste(names(j$A), j$A), " B:", paste(names(j$B), j$B), " C:", j$C,
      " e3 call rate base / robust:", round(j$e3_rate, 4), "\n")
}
th <- readRDS(p("thresholds.rds"))
cat("thresholds from", th$n_datasets, "e3 x1 datasets,", th$n_nodes, "nodes; usable sd share", round(th$sd_ok, 4), "\n")
print(data.frame(stratum = names(th$delta), delta = signif(th$delta, 3), nodes = as.integer(th$nodes[names(th$delta)])), row.names = FALSE)
cat("Z' c by distance:\n"); print(signif(th$c, 3))
salehi_report <- function(form) {
  calls <- readRDS(p("salehi.rds"))
  sa <- readRDS(file.path(dev_results, "realdata", "A", "salehi.rds")); sa <- sa[sa$id %in% names(calls), ]
  keys <- split(sa, list(sa$line, sa$treat_first, sa$treat_last), drop = TRUE)
  ag <- do.call(rbind, lapply(keys, function(g) {
    if (nrow(g) < 2) return(NULL)
    cmb <- utils::combn(nrow(g), 2)
    do.call(rbind, lapply(seq_len(ncol(cmb)), function(j) {
      a <- g[cmb[1, j], ]; b <- g[cmb[2, j], ]
      if (length(intersect(c(a$first_uid, a$last_uid), c(b$first_uid, b$last_uid)))) return(NULL)
      ta <- calls[[a$id]]; tb <- calls[[b$id]]; k <- intersect(ta$karyotype, tb$karyotype)
      if (!length(k)) return(NULL)
      xa <- ta[match(k, ta$karyotype), ]; xb <- tb[match(k, tb$karyotype), ]
      bb <- xa[[paste0(form, "_base")]] & xb[[paste0(form, "_base")]]; rr <- xa[[paste0(form, "_rob")]] & xb[[paste0(form, "_rob")]]
      data.frame(line = a$line, base_both = sum(bb), base_agree = sum(bb & xa$sign == xb$sign),
                 rob_both = sum(rr), rob_agree = sum(rr & xa$sign == xb$sign))
    }))
  }))
  tab <- do.call(rbind, lapply(split(ag, ag$line), function(y) data.frame(line = y$line[1], pairs = nrow(y),
    base_both = sum(y$base_both), base_agree = share(y$base_agree, y$base_both),
    rob_both = sum(y$rob_both), rob_agree = share(y$rob_agree, y$rob_both))))
  rbind(tab, data.frame(line = "all", pairs = nrow(ag), base_both = sum(ag$base_both), base_agree = share(ag$base_agree, ag$base_both),
                        rob_both = sum(ag$rob_both), rob_agree = share(ag$rob_agree, ag$rob_both)))
}

if (stage == "v7") {
  X <- readRDS(p("collect_v7.rds")); X <- X[X$status1 == "ok", ]
  J <- lapply(c(Pp = "Pp", Zp = "Zp", P = "P"), function(f) judge(X, f))
  for (f in names(J)) show(J[[f]], paste("v7, form", f, if (f == "P") "(first round, report only)" else ""))
  pass <- c(Pp = J$Pp$pass, Zp = J$Zp$pass); print(pass)
  chosen <- if (!any(pass)) NA_character_ else {
    pw <- c(Pp = J$Pp$power_x1, Zp = J$Zp$power_x1)[pass]; best <- names(pw)[pw == max(pw)]
    if ("Pp" %in% best) "Pp" else best[1]
  }
  verdict <- if (is.na(chosen)) "no candidate passed on v7: stop, no v8" else paste("chosen", chosen, "-> v8")
  cat("\nVERDICT (v7):", verdict, "\n")
  for (f in c("Pp", "Zp", "P")) { cat("\nreport only, Salehi parallel lineages, form", f, "\n"); print(salehi_report(f), digits = 3, row.names = FALSE) }
  dev_save_rds(list(judge = J, pass = pass, chosen = chosen, verdict = verdict), p("eval_v7.rds"))
} else if (stage == "v8") {
  E7 <- readRDS(p("eval_v7.rds")); chosen <- E7$chosen
  if (is.na(chosen)) stop("no candidate was chosen on v7")
  X <- readRDS(p("collect_v8.rds"))
  cat("v8 datasets:", nrow(X), "\n"); print(table(X$status1, X$family))
  X <- X[X$status1 == "ok", ]
  res <- lapply(c(e = "e", c2 = "c2"), function(fm) judge(X[X$family == fm, ], chosen))
  for (fm in names(res)) show(res[[fm]], paste("v8,", fm, ", form", chosen))
  verdict <- if (res$e$pass && res$c2$pass) "item 2 (t2b) passed on v8" else "item 2 (t2b) failed on v8"
  ref <- lapply(c(e = "e", c2 = "c2"), function(fm) judge(X[X$family == fm, ], "P"))
  for (fm in names(ref)) show(ref[[fm]], paste("v8,", fm, ", first-round form P (report only)"))
  set.seed(9101L)
  lands <- unique(X$landscape_id)
  boot <- do.call(rbind, lapply(1:2000, function(b) {
    pick <- sample(lands, replace = TRUE)
    x <- do.call(rbind, lapply(pick, function(l) X[X$landscape_id == l, ])); ct <- cells(x, chosen); ct$b <- b; ct
  }))
  ci <- do.call(rbind, lapply(split(boot, list(boot$family, boot$multiple), drop = TRUE), function(y) data.frame(
    family = y$family[1], multiple = y$multiple[1],
    base_wrong = paste(round(stats::quantile(y$base_wrong, c(.025, .975)), 3), collapse = " - "),
    rob_wrong = paste(round(stats::quantile(y$rob_wrong, c(.025, .975)), 3), collapse = " - "),
    rob_power = paste(round(stats::quantile(y$rob_power, c(.025, .975)), 3), collapse = " - "))))
  cat("\nreport only, landscape bootstrap 95% intervals (v8):\n"); print(ci, row.names = FALSE)
  by <- do.call(rbind, lapply(split(X, list(X$family, X$design, X$truth_multiple), drop = TRUE), function(y)
    data.frame(family = y$family[1], design = y$design[1], multiple = y$truth_multiple[1],
               base_wrong = share(y[[paste0(chosen, "_base_wrong")]], y[[paste0(chosen, "_base_calls")]]),
               rob_wrong = share(y[[paste0(chosen, "_rob_wrong")]], y[[paste0(chosen, "_rob_calls")]]),
               base_power = share(y[[paste0(chosen, "_base_hit")]], y[[paste0(chosen, "_effect")]]),
               rob_power = share(y[[paste0(chosen, "_rob_hit")]], y[[paste0(chosen, "_effect")]]))))
  cat("\nreport only, v8 by design:\n"); print(by, digits = 3, row.names = FALSE)
  cat("\nVERDICT (v8):", verdict, "\n")
  dev_save_rds(list(judge = res, reference_P = ref, ci = ci, by_design = by, verdict = verdict, chosen = chosen), p("eval_v8.rds"))
} else stop("stage v7 or v8")
