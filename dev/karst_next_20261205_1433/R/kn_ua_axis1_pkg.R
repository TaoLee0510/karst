# kn_ua_axis1_pkg.R -- the only calls of line UA, step 1.2s part B, into the pinned karst package of the stored default KARST fits (spec 6: `sparse_joint_domain` from the pinned package, not from the
# working copy). The package is the one of R_LIBS: lib_d2_base for the own landscapes, lib_l2d_form3 for the coupled ones (hpc/ua_s1_axis1_array_task.sh); the profile step checks its build id against
# each fit record. A new file. The tests replace it by a stand-in in their made-up study. Needs R/kn_e2_lib.R (kn_e2_build_id) when kax_pkg() is called.

# Before the guard starts.
kax_pkg_load <- function() {
  if (!requireNamespace("karst", quietly = TRUE)) stop("karst is not installed under R_LIBS", call. = FALSE)
  invisible(loadNamespace("karst"))
}

# list(build_id, domain = function(counts, dt)). The arguments are the ones of the fit: share 0.01, count 3, at most 5,000 states, copy numbers 1 to the largest observed + 1; they are checked to be the
# package's defaults.
kax_pkg <- function() {
  ns <- asNamespace("karst")
  f <- formals(karst::fit_sparse_joint)
  got <- c(eval(f$major_frequency), eval(f$major_count), eval(f$max_states), eval(f$min_cn))
  if (!isTRUE(all(got == c(0.01, 3, 5000, 1)))) stop("the package's defaults of the domain arguments are not share 0.01, count 3, 5000 states, smallest copy number 1", call. = FALSE)
  list(build_id = kn_e2_build_id("karst"),
       domain = function(counts, dt) {
         data <- karst::prepare_karst_data(counts, dt = dt)
         max_cn <- max(ns$parse_karyotypes(rownames(data$counts))) + 1L
         d <- ns$sparse_joint_domain(data$counts, 0.01, 3, 5000, 1L, as.integer(max_cn), NULL)
         list(labels = d$labels, n_major = d$n_major, dropped = d$dropped, counts = data$counts)
       })
}
