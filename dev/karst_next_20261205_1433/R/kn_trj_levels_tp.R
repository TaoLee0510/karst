# kn_trj_levels_tp.R -- step 6.1 part A of line TRJ (brief briefs/TRJ_6_1.md): levels of the three primaries of analysis 1 at each single trajectory point.
#   Rscript R/kn_trj_levels_tp.R OUT      (OUT under trj_local/step6_1/, never overwritten)
# Same statistic and key form as ktrj_levels() (R/kn_trj_score_lib.R section 10, DT_TRJ 8.2), with the point's name (tp3 ... tp8) in the points field.
# Check in the same run: the same code with points = pooled must reproduce the pooled rows of the published trj_levels.tsv for these measures.
# Setup order (PLAN_Ver5 section 5 rule 1): kn_boot_guard.R first, kn_split_guard_start() LAST. trj_units.tsv.gz (has a split column) is read only through the guard.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest); library(transport) })
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_trj_lib.R"))
source(file.path(KN_STUDY, "R", "kn_trj_score_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
if (length(a) != 1L) stop("usage: kn_trj_levels_tp.R OUT", call. = FALSE)
odir <- a[[1L]]
if (!grepl("^trj_local/step6_1/", odir)) stop("OUT must lie under trj_local/step6_1/", call. = FALSE)
odir <- file.path(KN_STUDY, odir)
if (dir.exists(odir)) stop("OUT exists (never overwritten): ", odir, call. = FALSE)
kn_split_guard_start()                                  # LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
chk <- character(0); say <- function(...) { s <- paste0(...); chk <<- c(chk, s); cat(s, "\n", sep = "") }

sdir <- file.path(KN_OUT, "run2", "trj", "trj_20261219_main", "score", "full1")
man <- utils::read.delim(file.path(sdir, "manifest.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")
sh <- digest::digest(file = file.path(sdir, "trj_units.tsv.gz"), algo = "sha256")
if (length(which(apply(man, 1L, function(r) any(trimws(r) == sh)))) != 1L) stop("sha256 of trj_units.tsv.gz not found once in manifest.tsv", call. = FALSE)
say("input trj_units.tsv.gz sha256 ", sh, " matches manifest.tsv (", nrow(man), " rows)")
if (!isTRUE(kn_split_guard_active())) stop("guard not active", call. = FALSE)
U <- kn_dev_rows(utils::read.delim(file.path(sdir, "trj_units.tsv.gz"), stringsAsFactors = FALSE, quote = "", comment.char = ""))
say("units read: ", nrow(U), " rows")
ms_all <- KTRJ$primary1
U <- U[, c("population_id", "base_id", "type", "rate_id", "case", "arm", "tp", "member", "status", ms_all)]
pub <- utils::read.delim(file.path(sdir, "trj_levels.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")   # no split column (mirrored table)
say("published trj_levels.tsv read: ", nrow(pub), " rows")

opts <- KTRJS$default_opts
say("n_boot ", opts$n_boot)
# One levels table for the points in `pts` ("pooled" or "tpK"); loops and key as ktrj_levels.
levels_for <- function(pts) {
  rows <- list()
  for (case in c("A", "B", "C")) for (arm in c("default", "oracle")) {
    ua <- U[ktrj_arm_rows(U, arm) & U$case == case & U$status == "ok", , drop = FALSE]
    for (m in unique(ua$member)) {
      um <- ua[ua$member == m, , drop = FALSE]
      for (ty in KTRJ$types) for (rs in c("lit1", "lit2", "lit3", "lit4", "r1")) {
        if (identical(arm, "oracle") && rs == "r1") next
        sel <- um$type == ty & um$rate_id == rs
        if (!any(sel)) next
        for (pn in pts) {
          x <- if (pn == "pooled") um[sel, , drop = FALSE] else um[sel & um$tp == as.integer(sub("^tp", "", pn)), , drop = FALSE]
          if (!nrow(x)) next
          for (ms in ms_all) {
            uv <- ktrj_pooled_unit_values(x$population_id, x[[ms]]); uv$base_id <- x$base_id[match(uv$unit, x$population_id)]
            key <- paste("TRJ|levels", m, case, arm, ty, rs, pn, ms, sep = "|")
            st <- ktrj_cell_stat(uv$base_id, uv$value, key, n_boot = opts$n_boot)
            rows[[length(rows) + 1L]] <- data.frame(analysis = 1L, member = m, case = case, arm = arm, type = ty, rate_set = rs, points = pn, generator = "all", support = NA_character_, measure = ms,
                                                    n_units = st$n_units, n_base = st$n_base, median = st$D, low = st$D_low, high = st$D_high, stringsAsFactors = FALSE)
          }
        }
      }
    }
  }
  ktrj_rbind_fill(rows)
}
t0 <- Sys.time()
# the check: pooled
pl <- levels_for("pooled")
pp <- pub[pub$analysis == 1L & pub$points == "pooled" & pub$measure %in% ms_all, , drop = FALSE]
kf <- function(x) paste(x$member, x$case, x$arm, x$type, x$rate_set, x$points, x$measure, sep = "|")
say("pooled check: recomputed rows ", nrow(pl), ", published rows ", nrow(pp))
mi <- match(kf(pp), kf(pl))
ok_rows <- !anyNA(mi) && nrow(pl) == nrow(pp)
say("pooled check: every published row found once and no extra row: ", ok_rows)
if (!ok_rows) stop("pooled check failed: the row sets differ", call. = FALSE)
q <- pl[mi, , drop = FALSE]
same_n <- identical(as.integer(q$n_units), as.integer(pp$n_units)) && identical(as.integer(q$n_base), as.integer(pp$n_base))
say("pooled check: n_units and n_base identical: ", same_n)
tol <- function(x, y) { both_na <- is.na(x) & is.na(y); ok <- both_na | (!is.na(x) & !is.na(y) & abs(x - y) <= 1e-9 * pmax(1, abs(y))); ok }
dif <- sapply(c("median", "low", "high"), function(cn) sum(!tol(q[[cn]], pp[[cn]])))
say("pooled check: values outside 1e-9 x max(1, |value|): median ", dif[["median"]], ", low ", dif[["low"]], ", high ", dif[["high"]])
mx <- max(abs(unlist(lapply(c("median", "low", "high"), function(cn) q[[cn]] - pp[[cn]]))), na.rm = TRUE)
say("pooled check: largest absolute difference ", format(mx, digits = 3))
if (!same_n || any(dif > 0L)) stop("pooled check FAILED (reported, no level table written)", call. = FALSE)
say("pooled check: PASS (", nrow(pp), " rows)")
# the single points
tpk <- sort(unique(U$tp[U$tp >= 3L & !is.na(U$tp)]))
say("single points present in the units: ", paste0("tp", tpk, collapse = ", "))
out <- levels_for(paste0("tp", tpk))
out <- out[order(match(out$case, c("A", "B", "C")), out$arm, out$member, out$measure, out$type, out$rate_set, out$points), , drop = FALSE]
rownames(out) <- NULL
say("trj_levels_tp.tsv rows: ", nrow(out), "; by points: ", paste(names(table(out$points)), table(out$points), sep = "=", collapse = ", "))
fmt <- function(x) if (is.numeric(x)) ifelse(is.na(x), NA_character_, formatC(x, digits = 12, format = "g")) else x
o2 <- out; for (cn in c("median", "low", "high")) o2[[cn]] <- fmt(o2[[cn]])
utils::write.table(o2, file.path(odir, "trj_levels_tp.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
say("elapsed minutes ", round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1))
writeLines(chk, file.path(odir, "levels_tp_checks.txt"))
cat("done\n")
