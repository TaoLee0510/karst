# test_ua_s2a_det2_lost.R -- finding S1 of log/UA_2A.3_recheck.md: the lost-mass half of the 1e-10 criterion of R/kn_ua_det_compare.R (kub_det2_one). Main session of line UA, 2026-12-25.
# Made-up map; no real record is read. The "stored" record is the second implementation's own answer, then changed by known amounts.
#   Rscript R/tests/test_ua_s2a_det2_lost.R        KT_CMP: another copy of kn_ua_det_compare.R to test (a planted defect); default the study's
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- Sys.getenv("KT_STUDY", normalizePath(file.path(dirname(this), "..", "..")))
Sys.setenv(KN_STUDY = KT_STUDY)
source(file.path(KT_STUDY, "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "kn_ua_s2a_b_lib_Ver2.R")); kub_load(KT_STUDY)
for (f in c(Sys.getenv("KT_CMP", file.path(KT_STUDY, "R", "kn_ua_det_compare.R")), file.path(KT_STUDY, "R", "kn_ua_det_check2.R"))) sys.source(f, globalenv())
fail <- 0L
ok <- function(name, x) { cat(if (isTRUE(x)) "PASS " else "FAIL ", name, "\n", sep = ""); if (!isTRUE(x)) fail <<- fail + 1L }

k <- c("2.2.2", "2.2.3", "2.3.2", "3.2.2", "2.2.1", "2.3.3"); v <- c(0.50, 0.62, 0.41, 0.55, 0.30, 0.70); beta <- 2.2e-3
start <- stats::setNames(c(80, 15, 5), k[1:3])
# the bundle's own form is not the subject here: the map function is replaced by one that returns the made-up map
kua2_rd_map <- function(bundle, level) bundle$map
bundle <- list(map = data.frame(k = k, mean = v, stringsAsFactors = FALSE), parent = start)
z <- kua_det2(k, v, unname(kn_e2_on(start, k)), beta, steps = KUB_DET2$steps)
days <- as.character(KUB_DET2$steps / 10)
rec <- list(map = bundle$map, message = "", beta_forecast = beta, q = stats::setNames(lapply(seq_along(days), function(i) stats::setNames(as.numeric(z$shares[, i]), k)), days),
            extra = list(lost = stats::setNames(as.numeric(z$lost_mass), days)))
one <- function(r) kub_det2_one(bundle, r, "mean_g0", "made up")$holds
ok("some mass is lost in the made-up case", all(z$lost_mass > 1e-6))
ok("the unchanged record holds on every day", identical(one(rec), rep("yes", 3L)))
r <- rec; r$extra$lost[["26"]] <- r$extra$lost[["26"]] + 1e-9
ok("lost mass moved by 1e-9 on one day does not hold on that day only", identical(one(r), c("yes", "no", "yes")))
r <- rec; r$extra$lost[["26"]] <- r$extra$lost[["26"]] + 1e-11
ok("lost mass moved by 1e-11 holds", identical(one(r), rep("yes", 3L)))
r <- rec; r$q[["70"]][1:2] <- r$q[["70"]][1:2] + c(1e-9, -1e-9)
ok("a share moved by 1e-9 on one day does not hold on that day only", identical(one(r), c("yes", "yes", "no")))
r <- rec; r$extra$lost <- r$extra$lost[c("11", "70")]
ok("a record without the lost mass of a day does not hold", !identical(tryCatch(one(r), error = function(e) "stops"), rep("yes", 3L)))
cat(sprintf("%d failed\n", fail)); quit(status = if (fail) 1L else 0L)
