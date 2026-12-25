# W1.1: the other inputs of predict() with options set (lib_bp): repeated
# karyotypes, a matrix in place of labels, a factor. Light: three fits of a
# 45-state control.
#
#   Rscript checks/w11/predict_paths.R
#
# Writes out/predict_paths.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
bp_setup("bp")
source(file.path(bp_study, "checks", "w11", "opt_lib.R"))
id <- "drv_L10_b_A0_d12_d23_main"
dataset <- bp_dataset(id)
labels <- dataset$nodes$karyotype[c(1:40, 1500:1540, 2900:2931)]
repeated <- c(labels[1:5], labels[3], labels[100], labels[100], labels[5:1])
quiet <- function(expr) withCallingHandlers(expr, warning = function(w) invokeRestart("muffleWarning"))
lines <- c(sprintf("W1.1: predict() with repeated karyotypes, a matrix and a factor (lib_bp), %s; data set %s",
                   format(Sys.time(), "%Y-%m-%d %H:%M:%S"), id), "")
all_pass <- TRUE
for (variant in c("B8", "C1", "C2", "A1+B7+C1")) {
  fit <- quiet(bp_call(dataset, bp_variant_arguments(variant, dataset)))
  once <- stats::predict(fit, labels)
  again <- stats::predict(fit, repeated)
  expected <- once[match(repeated, labels), , drop = FALSE]
  rownames(expected) <- NULL
  as_matrix <- stats::predict(fit, bp_parse(labels))
  as_factor <- stats::predict(fit, factor(labels))
  checks <- c(repeated = identical(again, expected), matrix = identical(as_matrix, once),
              factor = identical(as_factor, once), finite = all(is.finite(once$relative_fitness)))
  if (variant == "B8") {
    chosen <- stats::predict(fit, repeated, history_combine = "choose")
    chosen_once <- stats::predict(fit, labels, history_combine = "choose")
    checks <- c(checks, repeated_choose = identical(chosen, {
      e <- chosen_once[match(repeated, labels), , drop = FALSE]; rownames(e) <- NULL; e
    }), average_is_not_choose = !identical(once, chosen_once))
  }
  all_pass <- all_pass && all(checks)
  lines <- c(lines, sprintf("%s  %-10s %s", if (all(checks)) "ok  " else "FAIL", variant,
                            paste(sprintf("%s %s", names(checks), checks), collapse = "; ")))
}
lines <- c(lines, "", if (all_pass) "PASS" else "FAIL")
writeLines(lines, file.path(bp_out, "predict_paths.txt"))
cat(lines, sep = "\n")
