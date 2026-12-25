#!/usr/bin/env Rscript
# dev/improve/t2c/PLAN.md, local.
#   Rscript dev/improve/t2c/eval_t2c.R v7   # candidates on v7 (x1 and x4), choice
#   Rscript dev/improve/t2c/eval_t2c.R v8   # the frozen choice judged once on v8
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
stage <- commandArgs(TRUE)[1]
p <- function(name) imp_path("t2c", name)
share <- function(a, b) if (sum(b, na.rm = TRUE) > 0) sum(a, na.rm = TRUE) / sum(b, na.rm = TRUE) else 0
cells <- function(x, form, by = "design") do.call(rbind, lapply(split(x, list(x[[by]], x$truth_multiple), drop = TRUE), function(y)
  data.frame(group = y[[by]][1], multiple = y$truth_multiple[1], datasets = nrow(y),
             base_calls = sum(y[[paste0(form, "_base_calls")]]), rob_calls = sum(y[[paste0(form, "_rob_calls")]]),
             base_wrong = share(y[[paste0(form, "_base_wrong")]], y[[paste0(form, "_base_calls")]]),
             rob_wrong = share(y[[paste0(form, "_rob_wrong")]], y[[paste0(form, "_rob_calls")]]),
             known_wrong = if (paste0(form, "_known_calls") %in% names(y) && any(is.finite(y[[paste0(form, "_known_calls")]])))
               share(y[[paste0(form, "_known_wrong")]], y[[paste0(form, "_known_calls")]]) else NA_real_,
             base_power = share(y[[paste0(form, "_base_hit")]], y[[paste0(form, "_effect")]]),
             rob_power = share(y[[paste0(form, "_rob_hit")]], y[[paste0(form, "_effect")]]),
             call_rate = share(y[[paste0(form, "_rob_calls")]], y[[paste0(form, "_nodes")]]))))
in_range <- c(1, 2, 4)
judge <- function(x, form) {
  xi <- x[x$truth_multiple %in% in_range, ]
  ct <- cells(xi, form, "design")
  A <- vapply(intersect(c("e1", "e2", "c2"), unique(xi$design)), function(d) {
    ref <- ct$base_wrong[ct$group == d & ct$multiple == 1]; hi <- ct[ct$group == d & ct$multiple %in% c(2, 4), ]
    length(ref) == 1 && nrow(hi) > 0 && all(hi$rob_wrong <= ref + 0.05 + 1e-12)
  }, logical(1))
  cf <- cells(xi, form, "family")
  B <- vapply(unique(xi$family), function(f) { r <- cf[cf$group == f & cf$multiple == 1, ]; r$rob_power >= 0.8 * r$base_power - 1e-12 }, logical(1))
  e3 <- xi[xi$design %in% "e3", ]
  rate <- share(e3[[paste0(form, "_rob_calls")]], e3[[paste0(form, "_nodes")]])
  C <- if (nrow(e3)) rate <= 0.05 else NA
  list(cells = ct, family_cells = cf, A = A, B = B, C = C, e3_rate = rate,
       pass = all(A) && all(B) && (is.na(C) || C),
       power_x1 = share(xi[[paste0(form, "_rob_hit")]][xi$truth_multiple == 1], xi[[paste0(form, "_effect")]][xi$truth_multiple == 1]))
}
show <- function(j, label) {
  cat("\n==", label, "==\n"); print(j$cells, digits = 3, row.names = FALSE)
  cat("by family:\n"); print(j$family_cells[, c("group", "multiple", "base_power", "rob_power")], digits = 3, row.names = FALSE)
  cat("A':", paste(names(j$A), j$A), " B:", paste(names(j$B), j$B), " C:", j$C, " (e3 robust call rate", round(j$e3_rate, 4), ")\n")
}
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
    base_both = sum(y$base_both), base_agree = share(y$base_agree, y$base_both), rob_both = sum(y$rob_both), rob_agree = share(y$rob_agree, y$rob_both))))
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
  cat("\nreport only, v7 true x16 (outside the range), form Pp and Zp:\n")
  for (f in c("Pp", "Zp")) print(cells(X[X$truth_multiple == 16, ], f, "design")[, c("group", "base_wrong", "rob_wrong", "rob_power", "call_rate")], digits = 3, row.names = FALSE)
  verdict <- if (is.na(chosen)) "no candidate passed on v7: stop, no v8" else paste("chosen", chosen, "-> v8")
  cat("\nVERDICT (v7):", verdict, "\n")
  for (f in c("Pp", "Zp")) { cat("\nreport only, Salehi parallel lineages, form", f, "\n"); print(salehi_report(f), digits = 3, row.names = FALSE) }
  dev_save_rds(list(judge = J, pass = pass, chosen = chosen, verdict = verdict), p("eval_v7.rds"))
} else if (stage == "v8") {
  E7 <- readRDS(p("eval_v7.rds")); chosen <- E7$chosen
  if (is.na(chosen)) stop("no candidate was chosen on v7")
  X <- readRDS(p("collect_v8.rds"))
  cat("v8 datasets:\n"); print(table(X$status1, paste(X$family, X$truth_multiple)))
  X <- X[X$status1 == "ok", ]
  J <- judge(X, chosen); show(J, paste("v8, form", chosen))
  verdict <- if (J$pass) "t2c passed on v8" else "t2c failed on v8"
  cat("\nreport only, v8 true x16 (outside the range):\n")
  print(cells(X[X$truth_multiple == 16, ], chosen, "design")[, c("group", "base_wrong", "rob_wrong", "rob_power", "call_rate")], digits = 3, row.names = FALSE)
  cat("\nreport only, v8 by wavelength (in range):\n")
  xi <- X[X$truth_multiple %in% in_range, ]
  print(cells(xi, chosen, "wavelength")[, c("group", "multiple", "base_wrong", "rob_wrong", "known_wrong", "rob_power")], digits = 3, row.names = FALSE)
  set.seed(9201L); lands <- unique(xi$landscape_id)
  boot <- do.call(rbind, lapply(1:2000, function(b) {
    pick <- sample(lands, replace = TRUE)
    x <- do.call(rbind, lapply(pick, function(l) xi[xi$landscape_id == l, ])); ct <- cells(x, chosen, "design"); ct$b <- b; ct
  }))
  ci <- do.call(rbind, lapply(split(boot, list(boot$group, boot$multiple), drop = TRUE), function(y) data.frame(
    design = y$group[1], multiple = y$multiple[1],
    base_wrong = paste(round(stats::quantile(y$base_wrong, c(.025, .975)), 3), collapse = " - "),
    rob_wrong = paste(round(stats::quantile(y$rob_wrong, c(.025, .975)), 3), collapse = " - "),
    rob_power = paste(round(stats::quantile(y$rob_power, c(.025, .975)), 3), collapse = " - "))))
  cat("\nreport only, landscape bootstrap 95% intervals (v8, in range):\n"); print(ci, row.names = FALSE)
  ref <- judge(X, "P"); show(ref, "v8, first-round form P (report only)")
  cat("\nVERDICT (v8):", verdict, "\n")
  dev_save_rds(list(judge = J, ci = ci, reference_P = ref, verdict = verdict, chosen = chosen), p("eval_v8.rds"))
} else stop("stage v7 or v8")
