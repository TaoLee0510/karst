# lineage.R -- which data have a common origin (plan 2.4.1, 2.4.2). Every link is one row with one reason; the connected components are the families, computed and
# not assumed. Reads only development rows of design tables and the seeds' key formulas; no data set, no fit, no score. Needs R/census.R (its readers).
#
# units: one row per development data set. links: from, to, reason. families: one row per family with its earlier uses.

# connected components of an edge list over text nodes (union by the smaller root, path halving)
ua_acc_components <- function(nodes, from, to) {
  if (anyDuplicated(nodes)) ua_acc_stop("a node appears twice"); a <- match(from, nodes); b <- match(to, nodes); if (anyNA(a) || anyNA(b)) ua_acc_stop("a link names an unknown node")
  p <- seq_along(nodes); root <- function(i) { while (p[i] != i) { p[i] <<- p[p[i]]; i <- p[i] }; i }
  for (k in seq_along(a)) { x <- root(a[k]); y <- root(b[k]); if (x != y) p[max(x, y)] <- min(x, y) }
  vapply(seq_along(nodes), root, 1)
}
ua_acc_lineage <- function() {
  po <- cen_dev_table("design/tables/populations.tsv"); da <- cen_dev_table("design/tables/datasets.tsv"); inv <- cen_dev_table("results_local/ua/s0/inventory/ua_inventory_datasets.tsv")
  k <- c("dataset_id", "population_id", "condition_id", "set", "base_seed", "generator", "rate_id", "design_id")
  own <- cbind(da[k], source = "KN", root = "results"); cp <- inv[inv$which != "own", ]
  cp <- cbind(cp[k], source = "KN-coupled", root = ifelse(cp$which == "new", "not used", "results_hpc/l2d/l2d_cpl_20261220")); if (length(setdiff(inv$dataset_id[inv$which == "own"], own$dataset_id))) ua_acc_stop("line UA names a data set the design table lacks")
  u <- rbind(own, cp); if (anyDuplicated(u$dataset_id)) ua_acc_stop("a data set appears twice"); rownames(u) <- NULL
  m <- match(u$dataset_id, inv$dataset_id); u$ua_group <- inv$ua_group[m]; u$level <- inv$level[m]; u$event <- inv$event[m]; u$reserved <- u$ua_group %in% "stageC_new"
  u$landscape_id <- sprintf("%s__S%d", u$condition_id, u$base_seed); u$pilot <- u$dataset_id %in% stats::na.omit(cen_dev_table("design/tables/ua_pilot_360.tsv")$dataset_id)
  # links
  b <- paste0("base|", u$base_seed); st <- sprintf("stream|%s", kn_run2_seed(sprintf("pop|%d|%s|%s", u$base_seed, u$generator, u$rate_id))); pop <- paste0("pop|", u$population_id); lan <- paste0("land|", u$landscape_id); ds <- paste0("data|", u$dataset_id)
  l <- function(f, t, why) { x <- unique(data.frame(from = f, to = t, stringsAsFactors = FALSE)); x$reason <- why; x }
  links <- rbind(l(ds, pop, "sampled from this simulated population"), l(pop, lan, "simulated on this landscape"), l(lan, b, "built from this base seed: same fields, regions, drivers, start day and rate draw"),
                 l(pop, st, "same random stream of the simulator (same base seed, simulator and rate)"))
  # keys of two base seeds that hash to one number, and numbers equal to an integer seed of an earlier round
  bs <- sort(unique(u$base_seed)); ky <- kn_l2d_cpl_keys(bs); ky <- ky[ky$kind != "pop", ]; pk <- unique(data.frame(S = u$base_seed, g = u$generator, r = u$rate_id, stringsAsFactors = FALSE));   # only the simulator streams that were drawn
  pk <- data.frame(kind = "pop", S = pk$S, key = sprintf("pop|%d|%s|%s", pk$S, pk$g, pk$r)); pk$seed <- kn_run2_seed(pk$key)
  ky <- unique(rbind(ky[c("kind", "S", "key", "seed")], pk)); hit <- ky[ky$kind %in% c("comp", "gate", "height", "pop", "cpl", "drv_order", "t0"), ]; s <- split(hit$S, hit$seed); s <- s[vapply(s, function(v) length(unique(v)) > 1L, NA)]
  for (v in s) { v <- sort(unique(v)); links <- rbind(links, data.frame(from = paste0("base|", v[-1L]), to = paste0("base|", v[1L]), reason = "two keys hash to the same number")) }
  old <- .kn_cpl_register()$old_landscape; hist <- ky[ky$kind %in% c("comp", "gate", "height") & (ky$seed %in% old | (ky$seed + 1L) %in% old), ]
  nodes <- unique(c(links$from, links$to)); r <- ua_acc_components(nodes, links$from, links$to); base <- as.integer(sub("base|", "", nodes, fixed = TRUE)[startsWith(nodes, "base|")]); rb <- r[startsWith(nodes, "base|")]
  id <- tapply(base, rb, min); u$family_id <- sprintf("F%d", id[as.character(r[match(b, nodes)])])
  if (!identical(u$family_id, sprintf("F%d", id[as.character(r[match(ds, nodes)])]))) ua_acc_stop("a data set and its base seed are in different families")
  f <- do.call(rbind, lapply(split(u, u$family_id), function(x) data.frame(family_id = x$family_id[1L], base_seeds = paste(sort(unique(x$base_seed)), collapse = ";"), conditions = length(unique(x$condition_id)), landscapes = length(unique(x$landscape_id)), populations = length(unique(x$population_id)), datasets = nrow(x),
    source = x$source[1L], used_by_ua = any(!is.na(x$ua_group) & !x$reserved), ua_pilot = any(x$pilot), reserved_by_ua = any(x$reserved), used_before = TRUE, allowed_in_V = FALSE, stringsAsFactors = FALSE)))
  # what a fresh batch must stay clear of: every base seed of the old design (either half, by number range only), its pilots, the coupled seeds, and the integer seeds of earlier rounds
  ex <- rbind(data.frame(namespace = "KARST-next base seeds, both halves and pilots (range only)", from = c(160001L, KN_CONST_RANGE[1L]), to = c(160999L, KN_CONST_RANGE[2L])), do.call(rbind, lapply(.kn_cpl_register()$later, function(v) data.frame(namespace = "earlier rounds", from = v[1L], to = v[2L]))), { h <- sort(unique(.kn_cpl_register()$hist_ls)); g <- cumsum(c(TRUE, diff(h) != 1)); data.frame(namespace = "earlier rounds", from = as.integer(tapply(h, g, min)), to = as.integer(tapply(h, g, max))) })
  list(units = u, links = links, families = f, excluded_seeds = unique(ex), checks = data.frame(item = c("links", "base seeds", "families", "keys of two base seeds with one number", "building seeds equal to an integer seed of an earlier round"), value = c(nrow(links), length(bs), nrow(f), length(s), nrow(hist))))
}
KN_CONST_RANGE <- c(165001L, 170999L)                                 # the range that KARST-next reserved for its base seeds (kn_landscape.R, design_seed_first and design_seed_last)
