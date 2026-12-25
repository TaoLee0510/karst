# R/kn_l2d_a4n_settings_Ver2.R -- L2D-A4n fix1: what the fix round of step L2D_A4_3.1a adds to R/kn_l2d_a4n_settings.R, which is unchanged and in force. Sourced only; no value of the first file is changed.
# L2D-A4n fix1: brief briefs/L2D_A4_3.1a_fix.md (sha256 55ce3e237916977e727993b80239ebc488942eaa20b802df7f518180b8fca9d7); audit log/L2D_A4_3.2a.md. Shell side: hpc/l2d_a4n_settings_Ver2.sh.
if (!exists("L2DA4N")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_settings.R"))

L2DA4N2 <- list(
  exit_gate = 20L,                         # a missed gate (a verdict that is not PASS); a crash or a refusal is exit 1
  attempt_re = "^attempt_[0-9]{3}$"        # LABEL/checks/attempt_001, attempt_002, ...: one folder per completeness attempt
)

# The completeness attempts of a label (folder names), oldest first.
kn_l2d_a4n_attempts <- function(root) { d <- list.files(file.path(root, "checks")); sort(d[grepl(L2DA4N2$attempt_re, d)]) }
# Claims the next attempt folder (making the folder is the claim; nothing is overwritten); returns its path.
kn_l2d_a4n_new_attempt <- function(root) {
  dir.create(file.path(root, "checks"), recursive = TRUE, showWarnings = FALSE)
  have <- kn_l2d_a4n_attempts(root)
  n <- if (length(have)) as.integer(sub("^attempt_", "", have[length(have)])) else 0L
  repeat {
    n <- n + 1L
    if (n > 999L) stop("refused: 999 completeness attempts", call. = FALSE)
    d <- file.path(root, "checks", sprintf("attempt_%03d", n))
    if (dir.create(d, showWarnings = FALSE)) return(d)
    if (!dir.exists(d)) stop("cannot make the attempt folder ", d, call. = FALSE)
  }
}
# The newest attempt's name, only when its verdict is a PASS of the stage main; else a stop. An older attempt is never looked at.
kn_l2d_a4n_completeness_pass <- function(root) {
  have <- kn_l2d_a4n_attempts(root)
  if (!length(have)) stop("refused: no completeness attempt under ", file.path(root, "checks"), " (run the complete job first)", call. = FALSE)
  last <- have[length(have)]
  f <- file.path(root, "checks", last, "completeness_verdict.txt")
  v <- if (file.exists(f)) readLines(f, n = 2L) else character(0)
  if (!identical(v, c("PASS", "stage main")))
    stop("refused: the newest completeness attempt (", last, ") is not a PASS of the stage main: ", if (length(v)) paste(v, collapse = ", ") else "no verdict", call. = FALSE)
  last
}
