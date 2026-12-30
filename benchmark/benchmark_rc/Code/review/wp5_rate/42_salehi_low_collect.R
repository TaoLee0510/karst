# Run the read-only sensitivity portion of the frozen Salehi grid comparison
# for the two fractional rates. The later historical optimization code is
# outside this analysis.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) <= 1L)
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
root <- if (length(args)) args[[1L]] else file.path(home, "scores", "wp5", "salehi_rate_grid")
frozen <- file.path(rc, "Code", "paper", "scripts", "beta_grid_compare.R")
lines <- readLines(frozen, warn = FALSE)
boundary <- grep("^# best rates:", lines)
stopifnot(length(boundary) == 1L)
lines <- head(lines, boundary - 1L)
old <- 'folder <- function(m) file.path(root, sprintf("x%02d", m))'
stopifnot(sum(lines == old) == 1L)
lines[lines == old] <- 'folder <- function(m) file.path(root, sprintf("x1_%d", as.integer(1/m)))'
required <- c("analysis/salehi/per_fit.Rds", "analysis/salehi/sel_eval.Rds",
              "analysis/fig2d_noise/fig2d_noise.tsv", "analysis/fig2d_noise/fig2d_noise_differences.tsv",
              "tables/salehi_runs.Rds")
for (tag in c("x1_2", "x1_4")) {
  if (!all(file.exists(file.path(root, tag, required)))) stop("incomplete Salehi sensitivity results: ", tag)
}
script <- tempfile("salehi_sensitivity_", fileext = ".R")
writeLines(lines, script)
status <- system2(file.path(R.home("bin"), "Rscript"),
                  shQuote(c(rc_child_options, script, paste0("--root=", root), "--multiples=0.25,0.5")),
                  # the child is keyed by a fixed label: the temporary script's name is random
                  env = rc_child_env(c("salehi_sensitivity", paste0("--root=", root), "--multiples=0.25,0.5")))
unlink(script)
if (status) stop("frozen sensitivity comparison exited with ", status)
expected <- c("fig2c_paired", "fig2c_rule", "fig2d_rule", "fig2d_noise_rho", "fig2d_noise_differences", "failures")
for (table in expected) {
  d <- utils::read.delim(file.path(root, "analysis", paste0(table, ".tsv")))
  if (!setequal(d$multiple, c(.25, .5))) stop("missing low-rate point in ", table)
}
