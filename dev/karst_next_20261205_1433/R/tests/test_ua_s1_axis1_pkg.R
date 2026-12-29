# test_ua_s1_axis1_pkg.R -- line UA, step 1.2s part B: R/kn_ua_axis1_pkg.R against a pinned karst library of the stored fits, on made-up counts only. A new file. Run it once per library (R_LIBS =
# lib_d2_base, lib_l2d_form3), single core, seconds. It reads no file of the study.
#   Rscript R/tests/test_ua_s1_axis1_pkg.R      (inside the image, from the study folder: source hpc/env.sh; APPTAINERENV_R_LIBS=$KN_DIR/<lib> kn_rscript ...)
# Exit 0 = every test passed.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_ua_s1_lib.R", "kn_ua_axis1_lib.R", "kn_ua_axis1_pkg.R", "kn_l2d_gap_lib.R", "kn_e2_lib.R")) source(file.path(KN_STUDY, "R", f))
kax_pkg_load()

N_FAIL <- 0L; N_PASS <- 0L
check <- function(name, expr) {
  r <- tryCatch(isTRUE(expr), error = function(e) conditionMessage(e))
  if (isTRUE(r)) { N_PASS <<- N_PASS + 1L; cat("PASS ", name, "\n", sep = "") } else { N_FAIL <<- N_FAIL + 1L; cat("FAIL ", name, if (is.character(r)) paste0(": ", r), "\n", sep = "") }
}
k <- function(...) paste(c(...), collapse = ".")
base <- rep(2L, 22L); at <- function(i, d) { v <- base; v[i] <- v[i] + d; k(v) }
M1 <- k(base); M2 <- at(1L, 1L); NB <- at(2L, 1L); DR <- k(c(4L, 4L, rep(2L, 20L)))
counts <- matrix(c(200, 50, 2, 1, 300, 250, 4, 1), 4L, dimnames = list(c(M1, M2, NB, DR), c("0", "11")))
pkg <- kax_pkg()
check("build id of the loaded library = kn_e2_build_info(\"karst\")$build_id", !is.na(pkg$build_id) && identical(pkg$build_id, kn_e2_build_info("karst")$build_id))
forms <- if ("trend_form" %in% names(formals(karst::fit_sparse_joint))) list(NULL, "U0") else list(NULL)
for (form in forms) {
  args <- list(counts, dt = 11, beta = 5e-5); if (!is.null(form)) args$trend_form <- form
  set.seed(1L); fit <- do.call(karst::fit_sparse_joint, args)
  s <- fit$summary; dom <- as.character(s$karyotype); dom <- c(dom[s$major %in% TRUE], dom[!(s$major %in% TRUE)])       # as the fit plug-ins write the record's domain
  x <- kax_domain(counts, dom, pkg$domain, 11, "made-up", fit$dropped)
  lab <- if (is.null(form)) "default fit" else paste("form", form)
  check(paste0(lab, ": the computed domain equals the fit's, the stored dropped field agrees"), setequal(x$domain, dom))
  check(paste0(lab, ": the majors are the fit's majors"), setequal(x$majors, as.character(s$karyotype)[s$major %in% TRUE]) && length(x$majors) >= 2L)
  check(paste0(lab, ": the karyotype far from every major is dropped"), identical(x$dropped, DR))
}
cat(sprintf("\n%d passed, %d failed (%s)\n", N_PASS, N_FAIL, find.package("karst")))
quit(status = if (N_FAIL == 0L) 0L else 1L)
