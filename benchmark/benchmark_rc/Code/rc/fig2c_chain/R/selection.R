# The Fig. 2 selection of report Ver10 on the Salehi fits, ported from
# doc/report/versions/Ver10/build/salehi_selection.R (karst repository). The
# only change is where labels.R and select.R come from: the benchmark's copies
# in Code/rc/paper/R (identical to benchmark/paper/R). Rebuilt from this
# round's tables/salehi_scores.Rds as scripts/analyse_salehi.R does it:
# select_paper() keeps, per trajectory, the minobs with the best CV score
# (xv > 0), then, per forecast origin (clean_id: the trajectory's last
# passage), the trajectory with the best CV score; eval_rows() keeps the
# rows at the evaluation day (25 for the p53 lines, 15 otherwise).
# Needs F2C (R/common.R).

source(file.path(F2C$code, "paper", "R", "labels.R"))
source(file.path(F2C$code, "paper", "R", "select.R"))
LAB_PAPER <- "paper (alfak main@4ad82b0)"
fit_label <- function(method, group) paste(method_label[[method]], group)
stopifnot(LAB_PAPER %in% fit_levels)

# The two fits of the Fig. 2c two-time-point comparison.
F2C_FITS <- c(alfak = "alfak dev2@f93b2d2 2 time points", karst = "KARST 2 time points")
stopifnot(all(F2C_FITS %in% fit_levels))

salehi_lineage12 <- c(SA1035T = "SA1035", SA1035U = "SA1035", SA532 = "SA532", SA609 = "SA609",
                      SA609UnBU = "SA609", SA906a = "p53 k.o", SA906b = "p53 k.o", SA039U = "p53 w.t",
                      SA535_CISPLATIN_CombinedT = "SA535", SA535_CISPLATIN_CombinedU = "SA535", SA000 = "SA609",
                      SA609R2 = "SA609")

# Scores of KARST (default), alfak and the paper's fits, labelled as in the benchmark;
# two-passage trajectories also stand for "all time points"; inputs that KARST cannot
# fit (no cell of a time point in its model domain) are left out for every method.
salehi_scores_labelled <- function(tab, methods = c("karst", "alfak", "alfak_paper")) {
  sc <- readRDS(file.path(tab, "salehi_scores.Rds"))
  sc <- sc[sc$method %in% methods, ]
  group <- ifelse(sc$design == "all", "all time points", "2 time points")
  sc$fit <- ifelse(sc$method == "alfak_paper", LAB_PAPER, paste(unname(method_label[sc$method]), group))
  two <- sc$design == "ends" & grepl("_l_2_", sc$fi) & sc$method %in% c("karst", "alfak")
  dup <- sc[two, ]
  dup$fit <- paste(unname(method_label[dup$method]), "all time points")
  sc <- rbind(sc, dup)
  pdx <- vapply(strsplit(sc$fi, "_", fixed = TRUE), function(p) paste(p[1:(length(p) - 6)], collapse = "_"), "")
  sc$type <- unname(salehi_lineage12[sub("_[^_]+$", "", pdx)])
  inp <- readRDS(file.path(tab, "salehi_inputs.Rds"))
  bad <- with(inp[inp$analysable %in% FALSE, ], paste(fi, design, sep = "|"))
  sc[!paste(sc$fi, sc$design, sep = "|") %in% bad, ]
}

# scripts/analyse_salehi.R: the best minobs of each trajectory, then the best trajectory of each start
select_paper <- function(x) {
  x <- x[!is.na(x$xv) & x$xv > 0 & !is.na(x$test_treat) & x$test_treat != "NaN", ]
  if (!nrow(x)) return(NULL)
  x <- select_by_cv(x, "fi", "min_obs", "xv")
  x$clean_id <- sub("_l_\\d+_d1_\\d+_d2_\\d+$", "", x$fi)
  x <- select_by_cv(x, "clean_id", "fi", "xv")
  rownames(x) <- NULL
  x
}

eval_rows <- function(x) {
  x <- split(x, x$fi)
  x <- x[vapply(x, function(d) 1 %in% d$tt, logical(1))]
  x <- do.call(rbind, lapply(x, function(d) {
    maxp <- if (isTRUE(d$type[1] %in% c("p53 k.o", "p53 w.t"))) 25 else 15
    d <- d[d$tt %in% 1:maxp, ]
    d$eval_tp <- d$tt == maxp
    d
  }))
  x$win <- x$base > x$pred
  up <- x$metric %in% c("overlap", "cosine")
  x$win[up] <- (x$base < x$pred)[up]
  rownames(x) <- NULL
  x
}

# rows at the evaluation passage, per fit
salehi_fig2_selection <- function(tab, ...) {
  sc <- salehi_scores_labelled(tab, ...)
  sel <- do.call(rbind, lapply(split(sc, sc$fit), function(x) { s <- select_paper(x); if (is.null(s)) NULL else eval_rows(s) }))
  sel[sel$eval_tp, ]
}
