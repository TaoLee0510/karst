# Acceptance thresholds for the scoped RED migration smoke test.
# Exact comparisons cover the fixed design IDs, observed integer counts,
# recorded populations and the normalized deterministic specification.
# Tolerances cover fitted landscapes, derived scores and rendered plot data.
rebuild_tolerance <- list(absolute = 1e-10, relative = 1e-8)
rebuild_build <- c(karst = "50e5889", alfak_dev = "f93b2d2", alfak_main = "4ad82b0")
