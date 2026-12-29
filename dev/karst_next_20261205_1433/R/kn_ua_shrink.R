# kn_ua_shrink.R -- shrinkage of uncertain values (design/D_UA_STAGE2A2_r4.md 2.1 to 2.3): m, delta, s, w, the new values, the four other settings, and the same applied to draws (3.1).
# Pure functions; reads nothing. needs_truth = FALSE: it never opens a population, a target record or U. A new file of line UA, step 2A.9 part A. Needs kua2_defect (R/kn_ua_s2a_lib.R).
#
# m = cell-weighted mean of f over the starting cells on the branch's map; delta_i = f_i - m; s_i = sqrt(sd_model_i^2 + (0.009 birth_rate (1 + shell_i) / v_i)^2);
# w_i = max(0, 1 - c s_i^2 / delta_i^2), 0 where delta_i = 0; new value m + w_i delta_i. f = mean_model.
# Settings (2.3, propagator only): c1, c4 (the 2 becomes 1 or 4), sm (s_i = sd_model_i), tier (at nodes without a training cell 4 in place of 2, and w delta not below -max(2 s, 0.05)).

KUA22_SHRINK <- list(
  needs_truth = FALSE,
  floor = 0.009, cap_min = 0.05, cap_mult = 2,
  settings = list(
    z    = list(c = 2, c_nocell = 2, floor_sd = TRUE,  cap = FALSE),
    c1   = list(c = 1, c_nocell = 1, floor_sd = TRUE,  cap = FALSE),
    c4   = list(c = 4, c_nocell = 4, floor_sd = TRUE,  cap = FALSE),
    sm   = list(c = 2, c_nocell = 2, floor_sd = FALSE, cap = FALSE),
    tier = list(c = 2, c_nocell = 4, floor_sd = TRUE,  cap = TRUE))
)

kua22_setting <- function(setting) {
  if (!(length(setting) == 1L && setting %in% names(KUA22_SHRINK$settings))) kua2_defect(paste("unknown shrinkage setting:", setting))
  KUA22_SHRINK$settings[[setting]]
}

# s of each node. A non-finite sd_model, shell or birth_rate stops the task (2.1).
kua22_shrink_s <- function(sd_model, birth_rate, shell, v, floor_sd = TRUE) {
  if (length(birth_rate) != 1L || !is.finite(birth_rate)) kua2_defect("birth_rate is not one finite number")
  if (any(!is.finite(sd_model))) kua2_defect("a node has a non-finite sd_model")
  if (any(!is.finite(shell))) kua2_defect("a node has a non-finite shell")
  if (!floor_sd) return(as.numeric(sd_model))
  sqrt(sd_model^2 + (KUA22_SHRINK$floor * birth_rate * (1 + shell) / v)^2)
}

# The cell-weighted mean of f over the starting cells given (NA when there is none).
kua22_shrink_m <- function(f, cells) {
  k <- cells > 0
  if (!any(k)) return(NA_real_)
  sum(cells[k] * f[k]) / sum(cells[k])
}

# The new values. `trained`: the node has a training cell (any time point). Returns data.frame(delta, s, w, value). Where w >= 1 the value is f itself, where w = 0 it is m itself.
kua22_shrink_values <- function(f, sd_model, birth_rate, shell, v, trained, m, setting) {
  st <- kua22_setting(setting)
  if (length(m) != 1L || !is.finite(m)) kua2_defect("the weighted mean m is not one finite number")
  if (any(!is.finite(f))) kua2_defect("a node has a non-finite value")
  if (any(!is.finite(v)) || any(v <= 0)) kua2_defect("a node has a v that is not above 0")
  s <- kua22_shrink_s(sd_model, birth_rate, shell, v, st$floor_sd)
  delta <- f - m
  cc <- ifelse(trained, st$c, st$c_nocell)
  w <- ifelse(delta == 0, 0, pmax(0, 1 - cc * s^2 / delta^2))
  value <- ifelse(w >= 1, f, m + w * delta)
  if (st$cap) {
    low <- -pmax(KUA22_SHRINK$cap_mult * s, KUA22_SHRINK$cap_min)
    hit <- !trained & w * delta < low
    value[hit] <- m + low[hit]
  }
  data.frame(delta = delta, s = s, w = w, value = value)
}

# Whether each node of a bundle has a training cell at any time point (columns cells_t1, cells_t2, ...).
kua22_trained <- function(nodes) {
  cols <- grep("^cells_t[0-9]+$", names(nodes))
  if (!length(cols)) kua2_defect("the bundle holds no training cells per time point")
  rowSums(nodes[, cols, drop = FALSE]) > 0
}

# Shrinkage on the nodes `idx` of a bundle (the branch's map). m is taken over the starting cells on those nodes only. NULL when no starting cell is on the map (there is no m).
# Returns list(k, f, value, delta, s, w, m, mean_minus_m (cell-weighted mean of the new values minus m: logged, not corrected), setting).
kua22_shrink_bundle <- function(bundle, idx, setting) {
  n <- bundle$nodes[idx, , drop = FALSE]
  f <- n$mean_model
  m <- kua22_shrink_m(f, n$cells_p0)
  if (is.na(m)) return(NULL)
  x <- kua22_shrink_values(f, n$sd_model, bundle$birth_rate, n$shell, n$v, kua22_trained(n), m, setting)
  list(k = n$k, f = f, value = x$value, delta = x$delta, s = x$s, w = x$w, m = m, mean_minus_m = kua22_shrink_m(x$value, n$cells_p0) - m, setting = setting)
}

# The draws of a shrunk map (3.1): value + sqrt(w) (draw - f), with m and w fixed. `D`: nodes x draws, values (not r / v). Where w = 1 and the value is f the draw is kept bit for bit;
# where w = 0 every draw is the value.
kua22_shrink_draws <- function(D, f, value, w) {
  if (!is.matrix(D) || nrow(D) != length(f) || length(value) != length(f) || length(w) != length(f)) kua2_defect("the draws do not fit the values")
  out <- value + sqrt(w) * (D - f)
  keep <- w >= 1 & value == f
  out[keep, ] <- D[keep, ]
  out
}
