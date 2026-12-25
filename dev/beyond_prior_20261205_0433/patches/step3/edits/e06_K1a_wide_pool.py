# Step 3, form K1a with the wide pool (NOTE_P1.md section 7, choice P1-1, with
# fix F8 of G3a; Tao 2026-12-06 04:03 (c)): `initial_pool = "later"`, every
# state seen only later is pooled, fed or not. Marks: `bp3-K1a-wide:`.
SJ = "R/sparse-joint.R"
RD = "man/fit_sparse_joint.Rd"
EDITS = [
# ---- sparse_joint_problem(): the wide pool -----------------------------------------
(SJ, '''    pool <- if (is.null(settings$initial_pool)) rep(FALSE, n) else
      domain$y0 == 0 & domain$y1 > 0 & !fed
''', '''    # bp3-K1a-wide: `settings$initial_pool` "later": U is every state seen only
    # later (y0 = 0 < y1), fed or not. A pooled fed state takes the pooled prior
    # in the template's branch before the balance prior, so it has no balance
    # prior and its `balance_residual` stays 0 (the expected information treats
    # it as an unfed state, as with B7's override; fix F8 of G3a). The level,
    # its prior, tau and the starts are those of "majors".
    pool <- if (is.null(settings$initial_pool)) rep(FALSE, n) else
      domain$y0 == 0 & domain$y1 > 0 & (!fed | identical(settings$initial_pool, "later"))
'''),
# ---- fit_sparse_joint(): roxygen ----------------------------------------------------
(SJ, '''#'   `diagnostics$initial_pool`, `diagnostics$initial_pool_states`). Needs
''', '''#'   `diagnostics$initial_pool`, `diagnostics$initial_pool_states`).
#'   `"later"` (the wide pool): every state seen only later shares that
#'   level, fed or not; a pooled fed state then has no balance prior. Needs
'''),
# ---- fit_sparse_joint(): formals ----------------------------------------------------
(SJ, '''                             initial_pool = c("none", "majors")) {
''', '''                             initial_pool = c("none", "majors", "later")) {
'''),
# ---- Rd ---------------------------------------------------------------------------------
(RD, '''  initial_pool = c("none", "majors")
)''', '''  initial_pool = c("none", "majors", "later")
)'''),
(RD, '''(\\code{initial_frequency}). Needs the balance prior; not with
''', '''(\\code{initial_frequency}). \\code{"later"} (the wide pool): every state seen
only later shares that level, fed or not; a pooled fed state then has no
balance prior. Needs the balance prior; not with
'''),
]
