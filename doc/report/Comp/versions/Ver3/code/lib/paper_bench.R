# The paper benchmark's own labelling, exclusion and selection code, loaded
# from the freeze (Code/paper/R), and the ABM tables prepared exactly as
# Code/paper/scripts/analyse_abm.R prepares them. Source after common.R.

paper_code <- new.env()
local({
  # Constants of Code/paper/R/fit.R that labels.R uses.
  assign("karst_series_methods", c(karst_pairwise = "pairwise", karst_state_space = "state_space"), envir = paper_code)
  assign("karst_other_methods", c("karst_pairwise", "karst_state_space"), envir = paper_code)
  assign("karst_beta_methods", c(karst_beta_auto = "auto", karst_beta_fixed = "5e-5"), envir = paper_code)
  # labels, selection by CV score, and the ABM helpers (function definitions only).
  for (f in c("labels.R", "select.R", "abm.R")) sys.source(rc_path("Code", "paper", "R", f), envir = paper_code)
  # coverage.R: input_key() and not_analysable_keys() only (the rest needs karst).
  src <- readLines(rc_path("Code", "paper", "R", "coverage.R"))
  start <- grep("^input_key <- function", src)
  end <- grep("^karst_chosen_history <- function", src) - 1L
  eval(parse(text = src[start:end]), envir = paper_code)
})
label_abm_fits <- paper_code$label_abm_fits
label_salehi_fits <- paper_code$label_salehi_fits
select_by_cv <- paper_code$select_by_cv
input_key <- paper_code$input_key
grf_fitness <- paper_code$grf_fitness
abm_window_times <- paper_code$abm_window_times

PAPER_ROUND <- file.path("results_rc", "part1_paper", "round_6ae2a24")

# Fit labels of the benchmark -> report codes:
#   arm     KARST / alfak / paper / pairwise / state_space
#   design  "all" (every time point of the window: the paper's design; for a
#           window of 2 both designs are the same fit) or "ends" (first and
#           last time point only)
fit_arm <- function(fit) {
  fit <- as.character(fit)
  ifelse(grepl("^paper", fit), "paper",
         ifelse(grepl("^alfak", fit), "alfak",
                ifelse(grepl("pairwise", fit), "pairwise",
                       ifelse(grepl("state space", fit), "state_space", "KARST"))))
}
fit_design <- function(fit) ifelse(grepl("^paper", fit) | grepl("all time points$", fit), "all", "ends")

# The ABM landscape table (one row per simulation, design, method and minobs)
# with the excluded inputs dropped, as analyse_abm.R does.
abm_landscapes <- function() {
  dfl <- label_abm_fits(read_rc_rds(PAPER_ROUND, "tables", "abm_dfl.Rds"))
  lscape_cols <- c("r", "rfq", "rnn", "rd2", "rho", "rhofq", "rhonn", "rhod2", "R", "Rfq", "Rnn", "Rd2")
  for (v in c(lscape_cols, "Rxv")) dfl[[v]][!is.finite(dfl[[v]])] <- -Inf
  inputs <- read_rc_rds(PAPER_ROUND, "tables", "abm_inputs.Rds")
  excluded <- paper_code$not_analysable_keys(inputs, c("source", "sim_id", "design"))
  dfl <- dfl[!input_key(dfl$source, dfl$sim_id, dfl$design) %in% excluded, ]
  dfl$arm <- fit_arm(dfl$fit)
  dfl$tp <- fit_design(dfl$fit)
  dfl
}

# The ABM forecast table with the paper's own forecasts added (from the
# fetched ABM_summaries.Rds), excluded inputs dropped, as analyse_abm.R does.
abm_forecasts <- function() {
  dfp <- read_rc_rds(PAPER_ROUND, "tables", "abm_dfp.Rds")
  pd <- readRDS(rc_fetched_path("data", "reference", "paper", "processed", "ABM_summaries.Rds"))$dfp
  pd <- data.frame(prediction = pd$prediction, baseline = pd$baseline, passage = pd$passage - 1L, metric = pd$metric,
                   angle = pd$angle, source = "abm",
                   sim_id = sprintf("w_%s_m_5e-05_rep_%s", sub(".", "p", pd$w, fixed = TRUE), pd$abmrep),
                   design = c("2" = "w2_ends", "4" = "w4_all", "8" = "w8_all")[as.character(pd$ntp)],
                   method = "alfak_paper", minobs = pd$minobs, w = pd$w, Rxv = pd$Rxv, win = pd$win,
                   pos_xv = pd$pos_xv, stringsAsFactors = FALSE)
  dfp <- label_abm_fits(rbind(dfp[names(pd)], pd))
  inputs <- read_rc_rds(PAPER_ROUND, "tables", "abm_inputs.Rds")
  excluded <- paper_code$not_analysable_keys(inputs, c("source", "sim_id", "design"))
  dfp <- dfp[!input_key(dfp$source, dfp$sim_id, dfp$design) %in% excluded, ]
  dfp$arm <- fit_arm(dfp$fit)
  dfp$tp <- fit_design(dfp$fit)
  dfp
}

# Compares a recomputed summary with the frozen analysis table on the shared
# key columns; stops on any difference larger than `tol`.
check_against <- function(mine, frozen, keys, values, tol = 1e-6, what = "") {
  m <- merge(mine, frozen, by = keys, suffixes = c(".mine", ".frozen"))
  if (nrow(m) != nrow(frozen)) stop(what, ": ", nrow(m), " rows matched of ", nrow(frozen), call. = FALSE)
  for (v in values) {
    d <- abs(m[[paste0(v, ".mine")]] - m[[paste0(v, ".frozen")]])
    d[is.na(m[[paste0(v, ".mine")]]) & is.na(m[[paste0(v, ".frozen")]])] <- 0
    if (any(is.na(d)) || max(d) > tol) stop(what, ": column ", v, " differs from the frozen table (max ", max(d, na.rm = TRUE), ")", call. = FALSE)
  }
  cat(sprintf("  check %s: %d rows equal to the frozen table (tolerance %g)\n", what, nrow(m), tol))
  invisible(TRUE)
}

ARM_LEVELS <- c("KARST", "alfak", "paper")
ARM_LABELS <- c(KARST = "KARST", alfak = "alfak", paper = "paper's fits")

# ---------------------------------------------------------------- Salehi
# Salehi helpers of the benchmark (function definitions and the lineage map).
sys.source(rc_path("Code", "paper", "R", "metrics_salehi.R"), envir = paper_code)

# The Salehi score table prepared as analyse_salehi.R prepares it: fit status
# from the run table, labels, Fig. 2 lineage type, and the inputs that cannot
# be analysed dropped. `novel` likewise for the Fig. 3e-f regressions.
salehi_prepared <- function() {
  meta <- read_rc_csv("data", "paper", "raw", "salehi", "metadata.csv")
  runs <- read_rc_rds(PAPER_ROUND, "tables", "salehi_runs.Rds")
  scores <- read_rc_rds(PAPER_ROUND, "tables", "salehi_scores.Rds")
  scores$fit_ok <- paper_code$salehi_fit_ok(scores, runs)
  run_key <- function(d) paste(d$fi, d$design, d$method, d$min_obs)
  gone <- runs[!run_key(runs) %in% run_key(scores), c("fi", "design", "method", "min_obs")]
  if (nrow(gone)) stop("salehi_prepared: fits without scores; the round had none")
  scores <- label_salehi_fits(scores)
  novel <- label_salehi_fits(read_rc_rds(PAPER_ROUND, "tables", "salehi_novel.Rds"))
  scores$type <- paper_code$salehi_lineage_fig2(scores$fi, meta)
  scores$gap <- scores$ntrain - 1L
  inputs_all <- read_rc_rds(PAPER_ROUND, "tables", "salehi_inputs.Rds")
  excluded <- paper_code$not_analysable_keys(inputs_all, c("fi", "design"))
  scores <- scores[!input_key(scores$fi, scores$design) %in% excluded, ]
  novel <- novel[!input_key(novel$fi, novel$design) %in% excluded, ]
  scores$arm <- fit_arm(scores$fit); scores$tp <- fit_design(scores$fit)
  novel$arm <- fit_arm(novel$fit); novel$tp <- fit_design(novel$fit)
  list(scores = scores, novel = novel, meta = meta, runs = runs)
}
