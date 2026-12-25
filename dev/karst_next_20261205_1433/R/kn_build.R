# kn_build.R -- the landscape of a condition and a base seed, from the condition table (package C5b).
# Needs landscape/code/sim/landscape/kn_landscape.R (kn_spec_mixture, kn_landscape, kn_driver, ...) and
# the simulators loaded. conditions = design/tables/conditions.tsv as a data frame.
kn_build_landscape <- function(cond, S, conditions) {
  S <- as.integer(S)
  num <- function(s) if (is.na(s) || !nzchar(s)) numeric(0) else as.numeric(strsplit(as.character(s), ";", fixed = TRUE)[[1L]])
  switch(cond$kind,
    control_grf = kn_control_grf(S, cond$lambda),
    control_flat = kn_control_flat(),
    family_level = kn_component_new(cond$comps, kn_seed(kn_key(S, 0L, "comp", cond$comp_index))),
    mixture = {
      scale <- as.numeric(cond$scale_value)
      if (is.na(scale)) stop("condition ", cond$condition_id, " has no scale value", call. = FALSE)
      comps <- if (is.na(cond$comps)) NULL else strsplit(cond$comps, ";", fixed = TRUE)[[1L]]
      spec <- kn_spec_mixture(components = comps, J = if (is.na(cond$J)) NULL else as.integer(cond$J),
                              J_set = if (is.na(cond$J_set)) NULL else as.integer(num(cond$J_set)),
                              continuous = isTRUE(cond$continuous), gate = cond$gate,
                              patch = if (is.na(cond$patch)) 4 else cond$patch,
                              boundary = if (is.na(cond$boundary)) "gradual" else cond$boundary,
                              amplitudes = TRUE, eta = cond$eta, scale = scale)
      x <- kn_landscape(spec, S)
      # DESIGN 6.3 (ruling m5): the seed check covered attempts 0-9 only; a later attempt stops the builder
      if (x$attempt > 9L) stop(sprintf("ATTEMPT ABOVE 9: condition %s, base seed %d, accepted at attempt %d. Not simulated; report to the main session.",
                                       cond$condition_id, S, x$attempt), call. = FALSE)
      x
    },
    driver = {
      bg_row <- conditions[conditions$condition_id == cond$background, ]
      stopifnot(nrow(bg_row) == 1L)
      bg <- kn_build_landscape(bg_row, S, conditions)
      kinds <- switch(cond$drv_kind, chromosome = "chromosome", context = "context", isolated = character(0),
                      stop("unknown driver kind ", cond$drv_kind, call. = FALSE))
      kn_driver(bg, S, kinds = kinds, effect = cond$effect, iso = cond$drv_kind == "isolated")
    },
    stop("unknown condition kind ", cond$kind, call. = FALSE))
}
# what a landscape reports about its construction (attempt, founder share, rejected shares); NA for the controls
kn_landscape_info <- function(x) {
  b <- if (identical(x$family, "V")) x$background else x
  list(family = x$family, attempt = if (is.null(b$attempt)) NA_integer_ else b$attempt,
       founder_dead_share = if (is.null(b$founder_dead_share)) NA_real_ else b$founder_dead_share,
       rejected = if (is.null(b$rejected_shares)) 0L else length(b$rejected_shares))
}
