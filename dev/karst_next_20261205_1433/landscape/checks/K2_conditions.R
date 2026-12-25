# Conditions of K2 part B: every kind of mixture and driver event, as plain data (no functions),
# read by K2.R (the study's code) and K2_ref_run.R (C3's independent reference).
k2_conditions <- function() {
  cond <- list()
  add <- function(...) cond[[length(cond) + 1L]] <<- list(...)
  seeds <- 165001L + 0:2
  mg <- list(
    list(id = "MG_J2_p2_sharp",       J = 2, patch = 2, tau = 0.1),
    list(id = "MG_J3_p4_gradual",     J = 3, patch = 4, tau = 0.3),
    list(id = "MG_J4_p8_gradual",     J = 4, patch = 8, tau = 0.3),
    list(id = "MG_Jdrawn_p4_sharp",   J = NULL, J_set = 2:4, patch = 4, tau = 0.1),
    list(id = "MG_continuous_J2to6",  J = NULL, J_set = 2:6, continuous = TRUE, patch = 4, tau = 0.3),
    list(id = "MG_global_J3",         J = 3, gate = "global", patch = 4, tau = 0.3),
    list(id = "MG_equal_heights",     J = 3, patch = 4, tau = 0.3, eta = 0),
    list(id = "MG_matched_c",         J = 3, patch = 4, tau = 0.3, c = 0x1.48fbd1ca608d2p-1),  # c as a hex literal: the exact double, no decimal text,
    list(id = "MG_no_amp_no_eta",     J = 3, patch = 4, tau = 0.1, amp = FALSE, eta = 0))
  for (m in mg) for (S in seeds[1:2]) add(kind = "M", S = S, type = "MG", spec = m, id = paste0(m$id, "_", S))
  mf <- list(
    list(id = "MF_G04_Kk4_sharp",  components = c("G:0.4", "K:k4"), tau = 0.1),
    list(id = "MF_D_weak_strong",  components = c("D:weak@0.8", "D:strong@0.8"), tau = 0.3),
    list(id = "MF_A_two_strengths", components = c("A:3@1.6", "A:8@0.4"), tau = 0.3),
    list(id = "MF_E",              components = c("E:10@0.8", "E:40@0.8"), tau = 0.3),
    list(id = "MF_P",              components = c("P:near@0.8", "P:far@0.8"), tau = 0.3),
    list(id = "MF_T",              components = c("T:4@0.8", "T:12@0.8"), tau = 0.3),
    list(id = "MF_S",              components = c("S:disjoint", "S:shared"), tau = 0.3),
    list(id = "MF_K",              components = c("K:k1", "K:k4"), tau = 0.1),
    list(id = "MF_G_A_D_N",        components = c("G:1.6", "A:3@0.8", "D:strong@0.8", "N:flat"), tau = 0.3),
    list(id = "MF_one_component",  components = c("G:0.8"), tau = 0.3, amp = FALSE, eta = 0))
  for (m in mf) add(kind = "M", S = 165010L, type = "MF", spec = m, id = paste0(m$id, "_165010"))
  # driver layers: background = control GRF 0.8 of the base landscape, or a patchy GRF mixture
  for (bg in c("control_grf08", "patchy_J3_p4_gradual")) for (kind in c("chromosome", "context", "isolated")) for (m in c(1.3, 2)) {
    add(kind = "V", S = 165020L, background = bg, driver_kind = kind, m = m, E = 1L,
        id = paste("V", bg, kind, m, sep = "_"))
  }
  for (bg in c("control_grf08", "patchy_J3_p4_gradual")) add(kind = "V", S = 165021L, background = bg, driver_kind = "chromosome", m = 1.3, E = 2L,
                                                           id = paste("V", bg, "chromosome_E2", sep = "_"))
  cond
}
