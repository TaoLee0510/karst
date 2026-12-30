# task_more.R -- the tables added after the review of G0 (R/baseline_more.R).
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({ run <- Sys.getenv("RUN"); ua_acc_boot(packages = "digest", own = c("generate.R", "baseline_rows.R", "methods.R", "score_landscape.R", "score_forecast.R", "score_records.R", "aggregate.R", "baseline.R", "baseline_more.R"), writes = "tmp")
  x <- ua_acc_e_rows(run); val <- function(f) readRDS(file.path(run, f))$value; S <- lapply(seq_len(nrow(x)), function(i) val(sprintf("scores/v2/%s/%s.rds", x$arm[i], x$blind[i])))
  have <- function(f) file.exists(file.path(Sys.getenv("OLD"), f)); old <- function(f) { p <- file.path(Sys.getenv("OLD"), f); ua_acc_assert_read(p); readRDS(p) }
  RS <- do.call(rbind, lapply(seq_len(nrow(x)), function(i) { r <- x[i, ]; b <- ua_acc_read_blind(r$blind); fc <- do.call(c, unname(lapply(c("U0", "UAC", "REF"), function(m) val(sprintf("forecasts/%s/%s/%s.rds", m, if (m == "REF") ua_acc_ref_arm(r) else r$arm, r$blind))$forecasts)))
    ua_acc_replay_scores(r, r$arm, S[[i]]$forecasts, val(sprintf("truth/%s.rds", r$blind)), b$major, function(n, h) if (is.null(fc[[n]]$q)) NULL else fc[[n]]$q[[h]], old, have) }))
  o <- c(ua_acc_more_tables(S), list(replay_scores = RS)); for (n in names(o)) cat(n, nrow(o[[n]]), "\n"); ua_acc_task_result(o) })
