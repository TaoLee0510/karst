# kn_start_static_check.R -- static check of the method library start/kn_start_lib.R (package S, step S4).
#   Rscript start/tests/kn_start_static_check.R [FILE]       (default: start/kn_start_lib.R, found from this script's place)
# Shows, from the parse tree of the library (comments excluded):
#   (1) no identifier, argument name or string constant names a truth field or a stored element of a population or data set;
#   (2) no call of a function that reads or writes a file, runs a command, evaluates text, or reads the environment or the clock;
#   (3) no string constant that looks like a path or a file name;
#   (4) the arguments of every function of the library (printed, so the reader sees what the method is given).
# Exit status 0 = clean, 1 = a finding. Base R only.
here <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
args <- commandArgs(TRUE)
file <- if (length(args)) args[1L] else normalizePath(file.path(dirname(here), "..", "kn_start_lib.R"))
exprs <- parse(file, keep.source = TRUE)
pd <- getParseData(exprs)
pd <- pd[pd$terminal, ]
ident <- pd$text[pd$token %in% c("SYMBOL", "SYMBOL_FUNCTION_CALL", "SYMBOL_SUB", "SYMBOL_FORMALS", "SYMBOL_PACKAGE")]
strs <- gsub("^[\"']|[\"']$", "", pd$text[pd$token == "STR_CONST"])
calls <- unique(pd$text[pd$token == "SYMBOL_FUNCTION_CALL"])
forbidden_words <- c("truth", "true", "snapshot", "landscape", "timeline", "passage", "fitness", "mean_rate", "mean_fitness", "speed_ratio", "rate_true",
                     "p_t0", "q_t0", "affected", "x0", "start_true", "base_seed", "population", "generator", "condition", "rate_id", "kstar", "bias")
forbidden_calls <- c("readRDS", "saveRDS", "readLines", "writeLines", "readline", "read.table", "read.csv", "read.csv2", "read.delim", "write.table", "write.csv",
                     "scan", "load", "save", "source", "sys.source", "file", "url", "gzfile", "bzfile", "xzfile", "unz", "pipe", "fifo", "socketConnection", "readBin",
                     "writeBin", "readChar", "writeChar", "sink", "system", "system2", "shell", "download.file", "list.files", "dir", "file.exists", "file.copy", "file.remove",
                     "unlink", "dir.create", "Sys.glob", "Sys.getenv", "Sys.setenv", "Sys.time", "Sys.Date", "date", "getwd", "setwd", "eval", "evalq", "parse", "str2lang",
                     "str2expression", "get", "get0", "mget", "assign", "exists", "do.call", "match.fun", "library", "require", "requireNamespace", "loadNamespace", "attachNamespace",
                     "set.seed", "sample", "runif", "rnorm", "rbinom", "rmultinom", "rexp", "print", "cat", "message", "warning")
hit_id <- ident[vapply(ident, function(s) any(vapply(forbidden_words, function(w) grepl(w, tolower(s), fixed = TRUE), TRUE)), TRUE)]       # substring: "snapshots" and "truth_x" are caught
hit_str <- strs[vapply(strs, function(s) any(vapply(forbidden_words, function(w) grepl(w, tolower(s), fixed = TRUE), TRUE)), TRUE)]
hit_path <- strs[grepl("[/\\\\]|\\.(rds|tsv|csv|txt|R|Rdata)$", strs)]
hit_call <- intersect(calls, forbidden_calls)
fns <- list()
for (e in exprs) if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.call(e[[3L]]) && identical(e[[3L]][[1L]], as.name("function"))) fns[[as.character(e[[2L]])]] <- names(e[[3L]][[2L]])
cat("file:", file, "\n")
cat("functions defined:", length(fns), "\n")
cat("arguments of every function (nothing else enters the method):\n")
for (n in names(fns)) cat(sprintf("  %-24s %s\n", n, paste(fns[[n]], collapse = ", ")))
cat("calls used:", paste(sort(calls), collapse = " "), "\n")
formal_hit <- unlist(lapply(fns, function(a) a[tolower(a) %in% forbidden_words]))
bad <- list(`truth words in identifiers` = unique(hit_id), `truth words in strings` = unique(hit_str), `path-like strings` = unique(hit_path),
            `forbidden calls (files, commands, evaluation, environment, random numbers, output)` = hit_call, `forbidden argument names` = unique(formal_hit))
n_bad <- 0L
for (k in names(bad)) { cat(sprintf("%-80s %s\n", k, if (length(bad[[k]])) paste0("FOUND: ", paste(bad[[k]], collapse = ", ")) else "none")); n_bad <- n_bad + length(bad[[k]]) }
cat(if (n_bad) "STATIC CHECK: FINDINGS\n" else "STATIC CHECK: CLEAN\n")
quit(status = if (n_bad) 1L else 0L)
