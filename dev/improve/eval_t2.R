#!/usr/bin/env Rscript
# Item 2 of dev/improve/PLAN.md (robust calls), local, from collect/sim.rds and
# collect/real.rds. Chooses the form on the development half, judges it once on
# the confirmation half.
#   Rscript dev/improve/eval_t2.R
# Writes DEV_RESULTS/improve/eval_t2.rds and prints the tables.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
S <- readRDS(imp_path("collect", "sim.rds"))
cat("datasets:", nrow(S), "\n"); print(table(S$status1, S$family))
d <- S[S$status1 == "ok", ]
share <- function(a, b) if (sum(b) > 0) sum(a) / sum(b) else 0
cells <- function(x, form) {
  g <- split(x, list(x$family, x$truth_multiple), drop = TRUE)
  do.call(rbind, lapply(g, function(y) data.frame(
    family = y$family[1], multiple = y$truth_multiple[1], datasets = nrow(y),
    base_calls = sum(y[[paste0(form, "_base_calls")]]), rob_calls = sum(y[[paste0(form, "_rob_calls")]]),
    base_wrong = share(y[[paste0(form, "_base_wrong")]], y[[paste0(form, "_base_calls")]]),
    rob_wrong = share(y[[paste0(form, "_rob_wrong")]], y[[paste0(form, "_rob_calls")]]),
    base_power = share(y[[paste0(form, "_base_hit")]], y[[paste0(form, "_effect")]]),
    rob_power = share(y[[paste0(form, "_rob_hit")]], y[[paste0(form, "_effect")]]))))
}
judge <- function(x, form) {
  ct <- cells(x, form)
  c2a <- all(ct$rob_wrong <= 0.10 & ct$rob_wrong <= ct$base_wrong + 1e-12)
  x1 <- ct[ct$multiple == 1, ]
  c2b <- all(x1$rob_power >= 0.8 * x1$base_power)
  e3 <- x[x$design == "e3", ]
  rate <- c(base = share(e3[[paste0(form, "_base_calls")]], e3[[paste0(form, "_nodes")]]),
            rob = share(e3[[paste0(form, "_rob_calls")]], e3[[paste0(form, "_nodes")]]))
  c2c <- rate[["rob"]] <= rate[["base"]] + 1e-12
  list(cells = ct, e3_rate = rate, pass = c(`2a` = c2a, `2b` = c2b, `2c` = c2c),
       power_x1 = share(x[[paste0(form, "_rob_hit")]][x$truth_multiple == 1], x[[paste0(form, "_effect")]][x$truth_multiple == 1]))
}
dev <- d[d$half == "dev", ]; conf <- d[d$half == "confirm", ]
J <- lapply(c(P = "P", I = "I"), function(f) judge(dev, f))
for (f in names(J)) {
  cat("\n== Development half, form", f, "==\n"); print(J[[f]]$cells, digits = 3, row.names = FALSE)
  cat("e3 call rate base / robust:", round(J[[f]]$e3_rate, 4), "\n"); print(J[[f]]$pass)
}
passing <- names(J)[vapply(J, function(j) all(j$pass), logical(1))]
chosen <- if (!length(passing)) NA_character_ else {
  pw <- vapply(J[passing], `[[`, 0, "power_x1"); best <- passing[pw == max(pw)]
  if ("P" %in% best) "P" else best[1]
}
out <- list(dev = J, chosen = chosen)
if (is.na(chosen)) {
  verdict <- "item 2 failed on the development half"
} else {
  cat("\nchosen form:", chosen, "\n")
  res <- lapply(c(e = "e", c2 = "c2"), function(fm) judge(conf[conf$family == fm, ], chosen))
  for (fm in names(res)) {
    cat("\n== Confirmation half,", fm, ", form", chosen, "==\n"); print(res[[fm]]$cells, digits = 3, row.names = FALSE)
    if (fm == "e") cat("e3 call rate base / robust:", round(res[[fm]]$e3_rate, 4), "\n")
    print(res[[fm]]$pass)
  }
  pass_e <- all(res$e$pass); pass_c2 <- all(res$c2$pass[c("2a", "2b")])   # C2 has no neutral design
  verdict <- if (pass_e && pass_c2) "item 2 passed" else "item 2 failed on the confirmation half"
  out$confirm <- res
  # report only: landscape bootstrap of the confirmation cells
  set.seed(8101L)
  boot <- do.call(rbind, lapply(1:2000, function(b) {
    lands <- unique(conf$landscape_id); pick <- sample(lands, replace = TRUE)
    x <- do.call(rbind, lapply(pick, function(l) conf[conf$landscape_id == l, ]))
    ct <- cells(x, chosen); ct$b <- b; ct
  }))
  ci <- do.call(rbind, lapply(split(boot, list(boot$family, boot$multiple), drop = TRUE), function(y) data.frame(
    family = y$family[1], multiple = y$multiple[1],
    rob_wrong_lo = stats::quantile(y$rob_wrong, 0.025), rob_wrong_hi = stats::quantile(y$rob_wrong, 0.975),
    base_wrong_lo = stats::quantile(y$base_wrong, 0.025), base_wrong_hi = stats::quantile(y$base_wrong, 0.975),
    rob_power_lo = stats::quantile(y$rob_power, 0.025), rob_power_hi = stats::quantile(y$rob_power, 0.975))))
  cat("\nreport only, landscape bootstrap 95% intervals (confirmation):\n"); print(ci, digits = 3, row.names = FALSE)
  out$confirm_ci <- ci
  cat("\nreport only, confirmation, by design and multiple (wrong share base -> robust; calls):\n")
  by <- do.call(rbind, lapply(split(conf, list(conf$family, conf$design, conf$truth_multiple), drop = TRUE), function(y)
    data.frame(family = y$family[1], design = y$design[1], multiple = y$truth_multiple[1],
               base_wrong = share(y[[paste0(chosen, "_base_wrong")]], y[[paste0(chosen, "_base_calls")]]),
               rob_wrong = share(y[[paste0(chosen, "_rob_wrong")]], y[[paste0(chosen, "_rob_calls")]]),
               base_calls = sum(y[[paste0(chosen, "_base_calls")]]), rob_calls = sum(y[[paste0(chosen, "_rob_calls")]]))))
  print(by, digits = 3, row.names = FALSE); out$by_design <- by
}
## report only: Salehi parallel lineages
R <- readRDS(imp_path("collect", "real.rds"))
form <- if (is.na(chosen)) "P" else chosen
sal_a <- readRDS(file.path(dev_results, "realdata", "A", "salehi.rds"))
call_tab <- lapply(R$salehi_calls, function(x) {
  cond <- function(p, s) if (form == "P") abs(p) >= imp_delta else is.finite(s) & s > 0 & abs(p) > stats::qnorm(0.975) * s
  b <- cond(x$pred1, x$sd1)
  rb <- b & cond(x$pred4, x$sd4) & cond(x$pred16, x$sd16) & sign(x$pred4) == sign(x$pred1) & sign(x$pred16) == sign(x$pred1)
  rb[is.na(rb)] <- FALSE
  data.frame(karyotype = x$karyotype, sign = sign(x$pred1), base = b, robust = rb, cells = x$cells, stringsAsFactors = FALSE)
})
sa <- sal_a[sal_a$id %in% names(call_tab), ]
keys <- split(sa, list(sa$line, sa$treat_first, sa$treat_last), drop = TRUE)
agree <- do.call(rbind, lapply(keys, function(g) {
  if (nrow(g) < 2) return(NULL)
  cmb <- utils::combn(nrow(g), 2)
  do.call(rbind, lapply(seq_len(ncol(cmb)), function(j) {
    a <- g[cmb[1, j], ]; b <- g[cmb[2, j], ]
    if (length(intersect(c(a$first_uid, a$last_uid), c(b$first_uid, b$last_uid)))) return(NULL)
    ta <- call_tab[[a$id]]; tb <- call_tab[[b$id]]; k <- intersect(ta$karyotype, tb$karyotype)
    if (!length(k)) return(NULL)
    xa <- ta[match(k, ta$karyotype), ]; xb <- tb[match(k, tb$karyotype), ]
    data.frame(line = a$line, both_base = sum(xa$base & xb$base), agree_base = sum(xa$base & xb$base & xa$sign == xb$sign),
               both_rob = sum(xa$robust & xb$robust), agree_rob = sum(xa$robust & xb$robust & xa$sign == xb$sign))
  }))
}))
cat("\nreport only, Salehi parallel lineages (form", form, "): karyotypes called in both, same direction\n")
sal_sum <- do.call(rbind, lapply(split(agree, agree$line), function(y) data.frame(
  line = y$line[1], pairs = nrow(y), base_both = sum(y$both_base), base_agree = share(y$agree_base, y$both_base),
  rob_both = sum(y$both_rob), rob_agree = share(y$agree_rob, y$both_rob))))
print(sal_sum, digits = 3, row.names = FALSE)
cat(sprintf("all: base %d called in both, %.3f same; robust %d, %.3f same\n", sum(agree$both_base),
            share(agree$agree_base, agree$both_base), sum(agree$both_rob), share(agree$agree_rob, agree$both_rob)))
out$salehi <- sal_sum
cat("\nVERDICT:", verdict, "\n"); out$verdict <- verdict
dev_save_rds(out, imp_path("eval_t2.rds"))
