# designs.R -- the training and target calendar (plan 2.3), in days from the first training sample. Checked in T03 against the stored design table and data-set tables.
ua_acc_designs <- function() {
  g <- expand.grid(depth_id = c("d1", "d2", "d3"), interval_id = c("i1", "i2", "i3"), stringsAsFactors = FALSE); dep <- c(d1 = 65L, d2 = 220L, d3 = 640L); int <- c(i1 = 11L, i2 = 26L, i3 = 70L)
  t2 <- data.frame(design_id = sprintf("T2-%s-%s", g$interval_id, g$depth_id), n_tp = 2L, interval_id = g$interval_id, depth_id = g$depth_id, train = paste0("0;", int[g$interval_id]), depth = unname(dep[g$depth_id]), stringsAsFactors = FALSE)
  s <- data.frame(design_id = c("S4-d2", "S8-d2"), n_tp = c(4L, 8L), interval_id = "s26", depth_id = "d2", train = c(paste(26 * 0:3, collapse = ";"), paste(26 * 0:7, collapse = ";")), depth = 220L, stringsAsFactors = FALSE)
  d <- rbind(t2, s); d$cutoff <- vapply(strsplit(d$train, ";"), function(x) max(as.integer(x)), 1L); d$targets <- vapply(d$cutoff, function(x) paste(x + c(11L, 26L, 70L), collapse = ";"), ""); d
}
UA_ACC_RATES <- c(r1 = 5e-5, lit1 = 1.1e-4, lit2 = 4.9e-4, lit3 = 2.2e-3); UA_ACC_HORIZONS <- c(11L, 26L, 70L)
