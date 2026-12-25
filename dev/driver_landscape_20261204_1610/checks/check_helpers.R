# Small helpers shared by the check scripts.

# A check's result: pass flag and evidence lines.
check_result <- function(pass, ...) list(pass = isTRUE(pass), evidence = c(...))

# Combine several named sub-results: pass only if all pass; evidence is kept.
check_all <- function(parts) {
  evidence <- unlist(lapply(names(parts), function(n) sprintf("%s %s", if (parts[[n]]$pass) "ok  " else "FAIL", c(n, paste0("   ", parts[[n]]$evidence)))))
  list(pass = all(vapply(parts, function(p) p$pass, logical(1))), evidence = evidence)
}

# A named count vector sorted by label (byte order), for exact comparison.
sorted_vector <- function(x) x[order(names(x), method = "radix")]

# Populations at each record step of a raw simulator result, sorted by label.
raw_snapshots <- function(raw, steps) {
  lapply(steps, function(step) {
    use <- raw$step == step
    sorted_vector(stats::setNames(raw$count[use], raw$karyotype[use]))
  })
}

# Write the report file: summary table, then each check's evidence.
write_report <- function(results, total, path) {
  lines <- c("Step 0 checks, driver-landscape study (brief W0.2)",
             sprintf("Run at %s; total %.1f s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), total[["elapsed"]]),
             "", "Summary", "-------")
  for (r in results) lines <- c(lines, sprintf("%-3s %-5s %6.1f s  %s", r$id, if (r$pass) "PASS" else "FAIL", r$seconds, r$title))
  lines <- c(lines, "", "Evidence", "--------")
  for (r in results) lines <- c(lines, sprintf("[%s] %s: %s", r$id, r$title, if (r$pass) "PASS" else "FAIL"),
                                paste0("    ", r$evidence), "")
  writeLines(lines, path)
}
