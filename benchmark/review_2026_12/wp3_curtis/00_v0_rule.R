# WP3: the provisional rule "v0" that turns Numbat calls into 22 whole-chromosome
# copy numbers per cell, shared by 10_inventory.R and 20_counts.R.
#
# Usage: sourced. On the workstation the scripts run from stdin, so the two
# files are concatenated: cat 00_v0_rule.R 20_counts.R | ssh ... 'Rscript - <args>'.
#
# Rule v0:
#   state -> copy number: neu 2, loh 2, del 1, amp 3, bamp 4, bdel 0
#   (Numbat calls are relative to a diploid baseline; amp may be >3 copies)
#   per cell and chromosome, the copy number covering the largest share of the
#   callable length (whole chromosome; q arm only for 13, 14, 15, 21, 22);
#   uncovered length counts as 2; ties go to 2.
# Input versions:
#   own09  each cell's own call: a segment is altered when p_cnv >= 0.9
#          (the rule of the processed cnv_matrix in the folder)
#   own05  each cell's own call with p_cnv >= 0.5 (sensitivity)
#   clone  each cell given the genotype (GT_opt) of its Numbat clone (clone_opt);
#          the state of each segment is the most frequent called state among the
#          clone's cells (p_cnv >= 0.5), else the consensus state

suppressMessages(library(data.table))
v0_loaded <- TRUE

# hg38 chromosome lengths and centromere midpoints (UCSC cytoBand acen), bp
hg38_len <- c(248956422, 242193529, 198295559, 190214555, 181538259, 170805979,
              159345973, 145138636, 138394717, 133797422, 135086622, 133275309,
              114364328, 107043718, 101991189, 90338345, 83257441, 80373285,
              58617616, 64444167, 46709983, 50818468)
hg38_cen <- c(123.4, 93.9, 90.9, 50.0, 48.8, 59.8, 60.1, 45.2, 43.0, 39.8, 53.4,
              35.5, 17.7, 17.2, 19.0, 36.8, 25.1, 18.5, 26.2, 28.1, 12.0, 15.0) * 1e6
acro <- c(13, 14, 15, 21, 22)
call_start <- ifelse(seq_len(22) %in% acro, hg38_cen, 0)
call_len <- hg38_len - call_start
cn_of_state <- c(neu = 2, loh = 2, del = 1, amp = 3, bamp = 4, bdel = 0)

overlap_len <- function(chrom, s, e) {
  pmax(0, pmin(e, hg38_len[chrom]) - pmax(s, call_start[chrom]))
}
arm_tag <- function(chrom, s, e) {
  # "whole" if the segment covers >= 80% of the callable chromosome; otherwise
  # the arm holding >= 90% of the segment's length; otherwise "p+q"
  cen <- hg38_cen[chrom]
  f <- overlap_len(chrom, s, e) / call_len[chrom]
  on_p <- pmax(0, pmin(e, cen) - s) / pmax(1, e - s)
  ifelse(f >= 0.8, "whole", ifelse(on_p >= 0.9, "p", ifelse(on_p <= 0.1, "q", "p+q")))
}

final_iter <- function(d) {
  f <- list.files(d, pattern = "^clone_post_\\d+\\.tsv$")
  if (!length(f)) return(NA_integer_)
  max(as.integer(sub("clone_post_(\\d+)\\.tsv", "\\1", f)))
}

karyo_from_calls <- function(calls, cells) {
  # calls: data.table(cell, CHROM, len, cn) for altered segments only
  base <- matrix(2L, nrow = length(cells), ncol = 22, dimnames = list(cells, NULL))
  if (nrow(calls)) {
    agg <- calls[, .(len = sum(len)), by = .(cell, CHROM, cn)]
    alt <- agg[, .(alt_len = sum(len)), by = .(cell, CHROM)]
    neu <- alt[, .(cell, CHROM, cn = 2L, len = call_len[CHROM] - alt_len)]
    agg2 <- rbind(agg[cn != 2L], neu, agg[cn == 2L])
    agg2 <- agg2[, .(len = sum(len)), by = .(cell, CHROM, cn)]
    agg2[, pri := as.integer(cn == 2L)]
    setorder(agg2, cell, CHROM, -len, -pri)
    best <- agg2[, .SD[1], by = .(cell, CHROM)]
    base[cbind(match(best$cell, cells), best$CHROM)] <- as.integer(best$cn)
  }
  base
}

# Per-cell calls of one Numbat run (final iteration). Returns the anno table,
# clone posteriors, collapsed joint posteriors, segments, clone genotypes and
# the three cells x 22 copy-number matrices (K09, K05, KC). Nothing is written.
v0_calls <- function(d) {
  it <- final_iter(d)
  if (is.na(it)) return(NULL)
  anno_f <- list.files(d, pattern = "cell4numbat\\.anno\\.txt$", full.names = TRUE)[1]
  a <- fread(anno_f)
  setnames(a, names(a)[1:2], c("cell", "hash"))
  if (!"Seq" %in% names(a)) a[, Seq := basename(d)]
  cp <- fread(file.path(d, sprintf("clone_post_%d.tsv", it)))
  jp <- fread(file.path(d, sprintf("joint_post_%d.tsv", it)))
  jp[, CHROM := as.integer(as.character(CHROM))]
  jp[, segkey := paste(CHROM, seg_start, seg_end, sep = ":")]
  # collapse multi-allelic rows (several states for one cell and segment)
  jpc <- jp[, .(p_cnv = min(1, sum(p_cnv)),
                state = if (.N > 1) cnv_state_map[which.max(p_cnv)] else cnv_state[1],
                n_rows = .N),
            by = .(cell, segkey, CHROM, seg_start, seg_end)]
  segs <- unique(jp[, .(segkey, CHROM, seg, seg_start, seg_end, cons_state = cnv_state)],
                 by = c("segkey"))
  segs[, multi_allelic := segkey %in% jpc[n_rows > 1, unique(segkey)]]
  segs[, callable_len := overlap_len(CHROM, seg_start, seg_end)]
  segs[, frac_of_chrom := callable_len / call_len[CHROM]]
  segs[, arm := arm_tag(CHROM, seg_start, seg_end)]
  jpc[, len := overlap_len(CHROM, seg_start, seg_end)]

  cells <- intersect(a$cell, cp$cell)
  a <- a[cell %in% cells]
  cp <- cp[cell %in% cells]
  jpc <- jpc[cell %in% cells]

  # own calls
  own09 <- jpc[p_cnv >= 0.9, .(cell, CHROM, len, cn = cn_of_state[state])]
  own05 <- jpc[p_cnv >= 0.5, .(cell, CHROM, len, cn = cn_of_state[state])]
  K09 <- karyo_from_calls(own09, cells)
  K05 <- karyo_from_calls(own05, cells)

  # clone genotypes: GT_opt lists segment labels of the clone
  lab2key <- unique(jp[, .(seg, segkey)])
  gt <- unique(cp[, .(clone_opt, GT_opt)])
  gt_long <- gt[, .(seg = if (is.na(GT_opt) || GT_opt == "") character() else strsplit(GT_opt, ",")[[1]]),
                by = clone_opt]
  gt_long <- merge(gt_long, lab2key, by = "seg", all.x = TRUE)
  n_unmatched <- gt_long[is.na(segkey), .N]
  # clone state per segment: most frequent called state among the clone's cells
  jcl <- merge(jpc[p_cnv >= 0.5, .(cell, segkey, state)], cp[, .(cell, clone_opt)], by = "cell")
  cst <- jcl[, .N, by = .(clone_opt, segkey, state)][order(-N)][, .SD[1], by = .(clone_opt, segkey)]
  gt_long <- merge(gt_long[!is.na(segkey)], cst[, .(clone_opt, segkey, state)],
                   by = c("clone_opt", "segkey"), all.x = TRUE)
  gt_long <- merge(gt_long, segs[, .(segkey, CHROM, cons_state, callable_len)], by = "segkey")
  gt_long[is.na(state), state := cons_state]
  ccalls <- merge(cp[, .(cell, clone_opt)], gt_long[, .(clone_opt, CHROM, len = callable_len, cn = cn_of_state[state])],
                  by = "clone_opt", allow.cartesian = TRUE)[, .(cell, CHROM, len, cn)]
  KC <- karyo_from_calls(ccalls, cells)
  list(it = it, a = a, cp = cp, jp = jp, jpc = jpc, segs = segs, gt_long = gt_long,
       n_unmatched = n_unmatched, cells = cells, K09 = K09, K05 = K05, KC = KC)
}
