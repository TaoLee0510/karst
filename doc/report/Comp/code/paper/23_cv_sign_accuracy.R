# Comp report Ver6: does the sign of a method's CV score tell whether its
# landscape is accurate? For the Fig. 2a-b page (the CV scores on Salehi),
# which explains why the two methods' CV scores cannot be compared.
#
# Data: alfak's ABM simulator, main set, the paper's design (every time point
# of the window; windows of 2, 4 and 8 samples), every fit (minobs 5, 10, 20),
# with the paper's exclusions (abm_landscapes()). lambda 0.2 is left out of the
# pooled table: there every method's landscape is near zero (Supp. Fig. 2a), so
# the CV sign has nothing to flag.
# Per fit: the CV score R^2_X (Rxv, each method against its own target) and the
# accuracy of the whole landscape against the truth (rescaled R^2, R; Pearson r).
# The per-(fit, window, lambda) shares are first checked against the frozen
# analysis table of the paper's Supp. Fig. 4b (supp4b_cv_flags_accuracy.tsv).
#
# Writes results/paper/cv_sign_accuracy.tsv, tables/paper/cv_sign_accuracy.tsv
# (page table) and facts paper_cv_sign.
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "lib", "paper_bench.R"))

dfl <- abm_landscapes()

# Check: the shares by CV sign equal the frozen Supp. Fig. 4b table.
chk <- do.call(rbind, lapply(split(dfl, dfl[c("fit", "window", "w")], drop = TRUE), function(x) {
  pos <- x$Rxv > 0
  data.frame(fit = as.character(x$fit[1]), window = x$window[1], w = x$w[1], fits = nrow(x), share_xv_pos = round(mean(pos), 3),
             P_R_pos_if_xv_pos = round(mean(x$R[pos] > 0), 3), P_R_pos_if_xv_neg = round(mean(x$R[!pos] > 0), 3))
}))
check_against(chk, read_rc_tsv(PAPER_ROUND, "analysis", "abm", "supp4b_cv_flags_accuracy.tsv"), c("fit", "window", "w"),
              c("fits", "share_xv_pos", "P_R_pos_if_xv_pos", "P_R_pos_if_xv_neg"), tol = 1e-9, what = "CV sign and accuracy")

d <- dfl[dfl$tp == "all" & dfl$arm %in% c("KARST", "alfak") & dfl$w >= 0.4 & is.finite(dfl$Rxv), ]
d$cv <- ifelse(d$Rxv > 0, "CV > 0", "CV ≤ 0")
tab <- do.call(rbind, lapply(split(d, d[c("arm", "cv")], drop = TRUE), function(x) data.frame(
  arm = x$arm[1], cv = x$cv[1], fits = nrow(x), share_R_pos = mean(x$R > 0), R_median = stats::median(x$R),
  r_median = stats::median(x$r), Rxv_median = stats::median(x$Rxv), stringsAsFactors = FALSE)))
tab <- tab[order(match(tab$arm, c("KARST", "alfak")), tab$cv != "CV > 0"), ]
save_table(tab, "cv_sign_accuracy", "paper")
rho <- vapply(c(KARST = "KARST", alfak = "alfak"), function(a) {
  x <- d[d$arm == a, ]; stats::cor(x$Rxv, x$R, method = "spearman")
}, numeric(1))

page <- data.frame(Method = tab$arm, `CV score` = tab$cv, Fits = formatC(tab$fits, format = "d", big.mark = ","),
                   `Landscape R² > 0` = pct(tab$share_R_pos), `Median landscape R²` = f2(tab$R_median),
                   `Median Pearson r` = f2(tab$r_median), `Median CV score` = f2(tab$Rxv_median), check.names = FALSE)
dir.create(file.path(comp_root, "tables", "paper"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(page, file.path(comp_root, "tables", "paper", "cv_sign_accuracy.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

g <- function(arm, cv, col) tab[tab$arm == arm & tab$cv == cv, col]
set_facts("paper_cv_sign", list(
  p_cvs_ks_pos_Rpos = pct(g("KARST", "CV > 0", "share_R_pos")), p_cvs_ks_neg_Rpos = pct(g("KARST", "CV ≤ 0", "share_R_pos")),
  p_cvs_ak_pos_Rpos = pct(g("alfak", "CV > 0", "share_R_pos")), p_cvs_ak_neg_Rpos = pct(g("alfak", "CV ≤ 0", "share_R_pos")),
  p_cvs_ks_pos_R = f2(g("KARST", "CV > 0", "R_median")), p_cvs_ks_neg_R = f2(g("KARST", "CV ≤ 0", "R_median")),
  p_cvs_ak_pos_R = f2(g("alfak", "CV > 0", "R_median")), p_cvs_ak_neg_R = f2(g("alfak", "CV ≤ 0", "R_median")),
  p_cvs_ks_neg_share = pct(sum(d$arm == "KARST" & d$cv == "CV ≤ 0") / sum(d$arm == "KARST")),
  p_cvs_ak_neg_share = pct(sum(d$arm == "alfak" & d$cv == "CV ≤ 0") / sum(d$arm == "alfak")),
  p_cvs_ks_neg_cv = f2(g("KARST", "CV ≤ 0", "Rxv_median")), p_cvs_ak_neg_cv = f2(g("alfak", "CV ≤ 0", "Rxv_median")),
  p_cvs_rho_ks = f2(rho[["KARST"]]), p_cvs_rho_ak = f2(rho[["alfak"]])))
cat(sprintf("[23_cv_sign_accuracy] KARST R2>0: %s (CV>0) / %s (CV<=0); alfak %s / %s; Spearman(CV, R2) KARST %.2f, alfak %.2f\n",
            pct(g("KARST", "CV > 0", "share_R_pos")), pct(g("KARST", "CV ≤ 0", "share_R_pos")),
            pct(g("alfak", "CV > 0", "share_R_pos")), pct(g("alfak", "CV ≤ 0", "share_R_pos")), rho[["KARST"]], rho[["alfak"]]))
finish_script()
