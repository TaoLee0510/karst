# The scale c of the matched-strength variant MG-J3-P4-g-match (DESIGN.md 2.4): computed once with C2's
# kn_matched_scale() on the calibration seeds 160001-160200 and written as hexadecimal text (DESIGN v3, M4: no decimal text of a double).
#   Rscript design/tables/kn_matched_scale_run.R        (cwd: the study folder)
source(file.path(normalizePath("."), "R", "kn_task_common.R"))
cond <- utils::read.delim(file.path(KN_STUDY, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE)
row <- cond[cond$condition_id == "MG-J3-P4-g", ]
cond$scale_value[cond$condition_id == "MG-J3-P4-g-match"] <- "1"
spec <- kn_spec_mixture(J = 3L, gate = "softmax", patch = 4, boundary = "gradual", amplitudes = TRUE, eta = 0.5, scale = 1)
t0 <- proc.time()[["elapsed"]]
m <- kn_matched_scale(spec)
out <- data.frame(condition_id = "MG-J3-P4-g-match", c_hex = sprintf("%a", m$c), sigma_tilde_hex = sprintf("%a", m$sigma_tilde),
                  sigma_ref_hex = sprintf("%a", m$sigma_ref), seeds = "160001-160200", n = length(m$seeds),
                  code_hash = kn_code_hash(), seconds = round(proc.time()[["elapsed"]] - t0, 1), stringsAsFactors = FALSE)
kt_write_tsv(out, file.path(KN_STUDY, "design", "tables", "matched_scale.tsv"))
print(out)
