# T02b_child.R METHOD -- the part of T02b that needs one library. Changed inputs exist in memory only.
source(file.path(Sys.getenv("CODE"), "R", "boot.R")); source(file.path(Sys.getenv("CODE"), "R", "methods.R"))
ua_acc_main({ m <- commandArgs(TRUE)[1L]; ua_acc_boot(packages = c("digest", if (m %in% c("U0", "UAC")) "karst" else c("alfakR", "fields")), old = UA_ACC_FIT_OLD, own = c("generate.R", "methods.R", "baseline_rows.R"), writes = c("tmp", "checks")); run <- Sys.getenv("RUN")
  x <- ua_acc_e_rows(run); x <- x[x$arm == "D" & grepl("^T2", x$design_id) & x$rate_id %in% c("lit2", "lit3"), ]; x <- x[order(x$domain, x$blind), ]; k <- 0L; rows <- list(); stored <- function(b) readRDS(file.path(run, "fits", m, "D", paste0(b, ".rds")))$value
  fit <- function(b) { k <<- k + 1L; d <- file.path(tempdir(), paste0("a", k)); dir.create(d); ua_acc_fit(m, b, "D", d) }; keep <- function(r) r[c("reason", "nodes", "maps")]; done <- 0L
  for (i in seq_len(nrow(x))) { s <- stored(x$blind[i]); if (nzchar(s$reason) || !length(s$maps)) next; b <- ua_acc_read_blind(x$blind[i]); b2 <- b; b2$beta[["O"]] <- 0.0123; b3 <- b; b3$beta <- b$beta["D"]
    for (z in list(list("another true rate in the record", b2), list("no true rate in the record", b3))) rows[[length(rows) + 1L]] <- data.frame(test = sprintf("set %d: %s", done + 1L, z[[1L]]), pass = identical(keep(fit(z[[2L]])), keep(s)), note = "same values and maps as the stored fit, made without its name", stringsAsFactors = FALSE)
    done <- done + 1L; if (done == 2L) break }
  if (done != 2L) ua_acc_stop("fewer than two examples"); ua_acc_task_result(do.call(rbind, rows)) })
