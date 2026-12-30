# Helpers shared by the section 3B scripts (copied from Ver11). Sourced after
# code/lib/common.R; it runs nothing by itself.

RG <- file.path("results_rc", "part1_paper", "salehi_rate_grid")   # Salehi rate grid
ROUND <- file.path("results_rc", "part1_paper", "round_6ae2a24")   # the round (= x1)
PART4 <- file.path("results_rc", "part4_rate_choice")
MULT <- c(1, 2, 4, 8, 16, 32, 64)
mult_label <- function(m) paste0("×", m)
mult_dir <- function(m) sprintf("x%02d", m)
DESIGNS <- c("2 time points", "all time points")

# The Salehi line of a trajectory id (SA906a_X25_l_2_... -> SA906a).
line_of <- function(fi) sub("_X\\d+_l_\\d+_d1_\\d+_d2_\\d+$", "", fi)

# Cluster bootstrap of a statistic over `cluster` (rows of a data frame).
cluster_boot <- function(d, cluster, stat, B = 2000, seed = 1) {
  ids <- unique(d[[cluster]])
  split_rows <- split(seq_len(nrow(d)), d[[cluster]])
  set.seed(seed)
  v <- replicate(B, {
    pick <- sample(ids, length(ids), replace = TRUE)
    stat(d[unlist(split_rows[as.character(pick)], use.names = FALSE), , drop = FALSE])
  })
  c(est = stat(d), lo = unname(stats::quantile(v, 0.025, na.rm = TRUE)),
    hi = unname(stats::quantile(v, 0.975, na.rm = TRUE)))
}

# A signed number with a fixed number of digits ("+0.12", "−0.40").
sgn <- function(x, digits = 2) {
  s <- formatC(abs(x), format = "f", digits = digits)
  ifelse(x < 0, paste0("−", s), paste0("+", s))
}
num <- function(x, digits = 2) {
  s <- formatC(abs(x), format = "f", digits = digits)
  ifelse(x < 0, paste0("−", s), s)
}
ci_txt <- function(lo, hi, digits = 2) sprintf("%s to %s", num(lo, digits), num(hi, digits))

# Writes a page table (tables/rate/<name>.tsv; header = column names).
save_page_table <- function(df, name) {
  d <- out_dir("tables", "rate")
  utils::write.table(df, file.path(d, paste0(name, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE, na = "")
}

METHOD_COLS <- c(KARST = unname(COL["KARST"]), alfak = unname(COL["alfak"]))

# set_facts() merges into the section's file; this starts the file afresh so
# that a key a script no longer writes does not linger.
set_facts_fresh <- function(section, ...) {
  unlink(file.path(comp_root, "results", "facts", paste0(section, ".json")))
  set_facts(section, ...)
}
