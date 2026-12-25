# C3 phase 2: the conditions of C3's own K2 run (plain data, read by both sides).
# Base seeds 160300-160399 (prototype range of DEFINITION section 10; never design seeds).
c3_conditions <- function() {
  cond <- list()
  add <- function(...) cond[[length(cond) + 1L]] <<- list(...)
  # mixed GRF; spec fields as kn_ref_spec_mg
  mg <- list(
    list(id = "MG_J2_p2_sharp", J = 2L, patch = 2, tau = 0.1),
    list(id = "MG_J3_p4_gradual", J = 3L, patch = 4, tau = 0.3),
    list(id = "MG_J4_p8_sharp", J = 4L, patch = 8, tau = 0.1),
    list(id = "MG_Jdrawn_p4_gradual", J = NULL, J_set = 2:4, patch = 4, tau = 0.3),
    list(id = "MG_cont_J2to6_p2_sharp", J = NULL, J_set = 2:6, continuous = TRUE, patch = 2, tau = 0.1),
    list(id = "MG_cont_J2to6_p8_gradual", J = NULL, J_set = 2:6, continuous = TRUE, patch = 8, tau = 0.3),
    list(id = "MG_global_J4", J = 4L, gate = "global", patch = 4, tau = 0.3),
    list(id = "MG_equal_heights_J3", J = 3L, patch = 4, tau = 0.3, eta = 0),
    list(id = "MG_no_amp_J3", J = 3L, patch = 4, tau = 0.1, amp = FALSE),
    list(id = "MG_matched_c_J3", J = 3L, patch = 4, tau = 0.3, matched = TRUE))
  for (m in mg) for (S in c(160301L, 160302L)) add(kind = "M", type = "MG", S = S, spec = m, id = paste0(m$id, "_", S))
  # given components (M-F, M-X, one-component objects of version 2)
  mf <- list(
    list(id = "MF_A", components = c("A:3@1.6", "A:8@0.4"), tau = 0.3),
    list(id = "MF_E", components = c("E:10@1.6", "E:40@0.4"), tau = 0.1),
    list(id = "MF_D", components = c("D:weak@0.8", "D:strong@0.8"), tau = 0.3),
    list(id = "MF_P_strong", components = c("P:near@0.2", "P:far@0.2"), tau = 0.3),
    list(id = "MF_T", components = c("T:4@0.8", "T:12@0.8"), tau = 0.1),
    list(id = "MF_K", components = c("K:k1", "K:k4"), tau = 0.3),
    list(id = "MF_S", components = c("S:disjoint", "S:shared"), tau = 0.1),
    list(id = "MX_G04_Kk4", components = c("G:0.4", "K:k4"), tau = 0.1),
    list(id = "MX_G16_Sshared_Dstrong", components = c("G:1.6", "S:shared", "D:strong@0.4"), tau = 0.3),
    list(id = "MX_G02_N", components = c("G:0.2", "N:flat"), tau = 0.3),
    list(id = "M1_amp_eta", components = c("G:0.8"), tau = 0.3, amp = TRUE, eta = 0.5),
    list(id = "M1_D_amp_c", components = c("D:strong@0.4"), tau = 0.3, amp = TRUE, eta = 0, c = 0.7))
  for (m in mf) for (S in c(160311L, 160312L)) add(kind = "M", type = "MF", S = S, spec = m, id = paste0(m$id, "_", S))
  # reject rule: strong P mixtures on ten more seeds (attempt numbers compared)
  for (S in 160320L + 0:9) add(kind = "M", type = "MF", S = S, spec = list(id = "MF_P_strong", components = c("P:near@0.2", "P:far@0.2"), tau = 0.3),
                               id = paste0("RJ_P_strong_", S))
  # driver layers: background, kinds (chromosome / context events in order), isolated, effect
  bgs <- c("control_grf08", "patchy_J3", "global_J3", "one_comp_G08", "mix_D")
  for (bg in bgs) for (kd in list("chromosome", "context", "isolated")) for (m in c(1.3, 2)) {
    kinds <- if (identical(kd, "isolated")) character(0) else kd
    add(kind = "V", S = 160341L, background = bg, kinds = kinds, iso = identical(kd, "isolated"), m = m,
        id = paste("V", bg, kd, m, sep = "_"))
  }
  for (bg in c("control_grf08", "patchy_J3")) {
    add(kind = "V", S = 160342L, background = bg, kinds = c("chromosome", "chromosome"), iso = FALSE, m = 1.3, id = paste("V", bg, "chr_E2", sep = "_"))
    add(kind = "V", S = 160343L, background = bg, kinds = c("chromosome", "context"), iso = TRUE, m = 2, id = paste("V", bg, "chr_ctx_iso", sep = "_"))
  }
  cond
}

# Karyotypes: walks of 0..16 steps inside 1..8 (70%), the same walks with 1-3 chromosomes set
# uniformly in 0..10 (20%; outside the bounds, as ABM-alfak can reach), and karyotypes in the
# favoured state of each event (10%, set by the caller).
c3_karyotypes <- function(n, seed) {
  set.seed(seed)
  K <- matrix(2L, n, 22L)
  steps <- sample.int(17L, n, replace = TRUE) - 1L
  for (s in seq_len(16L)) {
    act <- which(steps >= s)
    chr <- sample.int(22L, length(act), replace = TRUE)
    old <- K[cbind(act, chr)]
    d <- sample(c(-1L, 1L), length(act), replace = TRUE)
    new <- old + d
    flip <- new < 1L | new > 8L
    new[flip] <- old[flip] - d[flip]
    K[cbind(act, chr)] <- new
  }
  out <- sample.int(n, round(0.2 * n))
  for (i in out) { cc <- sample.int(22L, sample.int(3L, 1L)); K[i, cc] <- sample(0:10, length(cc), replace = TRUE) }
  K
}
