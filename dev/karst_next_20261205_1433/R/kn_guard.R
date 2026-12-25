# kn_guard.R -- run-time guard against reads of sealed real-data roots (package A2).
#
# kn_guard_install(sealed = "isolation/SEALED.tsv", allowed = <roots>, strict = TRUE)
#   Wraps the file-reading functions of base R, utils and (when loaded) data.table, readr and
#   readxl. A path under a sealed root stops with a condition of class `kn_sealed_read`.
#   strict = TRUE is the default and the mode for every developer launch script: a path outside `allowed` (and outside tempdir(), R_HOME and the library
#   paths) stops with class `kn_outside_allowed_read`.
#   Paths are normalised first: "~" is expanded, symlinks are resolved, "." and ".." are removed.
#   For a file that does not exist yet, the nearest existing parent is resolved. Nothing is
#   opened by the check itself. Sealed wins over allowed.
# Rows of kind `allowed_simulation` in the register are carve-outs: paths inside a sealed root that hold
# simulation output or source code only (reason in column `exception`); they are not sealed and count as allowed.
# kn_guard_uninstall() restores the original functions.
#
# Limits (stated, not hidden): only functions loaded when kn_guard_install() runs are wrapped
# (call it again after loading data.table, readr or readxl). Also covered: url("file://"), unz,
# file.copy/rename/link/symlink/append sources, untar/unzip, tools::md5sum, fread(cmd =), and
# command strings of pipe/system/system2/shell (tokens that are paths are checked; a command
# that builds its path at run time, or a program that reads through its own code, is not).
# Not covered: compiled code that opens files itself, other packages' readers not listed, and
# shell commands that assemble a path from pieces. The static check (scripts/kn_static_check.sh)
# is the second layer.

.kn_env <- new.env(parent = emptyenv())
.kn_env$installed <- FALSE
.kn_env$exceptions <- character(0)
.kn_env$orig <- list()

# ---- path normalisation -------------------------------------------------------------------
kn_norm_path <- function(p) {
  p <- path.expand(as.character(p))
  out <- character(length(p))
  for (i in seq_along(p)) out[i] <- .kn_norm1(p[i])
  out
}

.kn_strip_alias <- function(p) sub("^/System/Volumes/Data(/|$)", "/", p)

.kn_norm1 <- function(p) {
  .kn_strip_alias(.kn_norm1_raw(.kn_strip_alias(p)))
}

.kn_norm1_raw <- function(p) {
  if (is.na(p) || !nzchar(p)) return(p)
  if (!grepl("^(/|[A-Za-z]:[/\\\\])", p)) p <- file.path(getwd(), p)
  p <- gsub("\\\\", "/", p)
  if (.kn_exists(p)) {
    r <- tryCatch(normalizePath(p, winslash = "/", mustWork = FALSE), error = function(e) p)
    return(sub("/+$", "", r))
  }
  # Walk up to the nearest existing ancestor, resolve it, then append the rest.
  parts <- strsplit(p, "/", fixed = TRUE)[[1]]
  rest <- character(0)
  head <- parts
  while (length(head) > 1) {
    cand <- paste(head, collapse = "/")
    if (nzchar(cand) && .kn_exists(cand)) break
    rest <- c(head[length(head)], rest)
    head <- head[-length(head)]
  }
  base <- paste(head, collapse = "/")
  if (!nzchar(base)) base <- "/"
  base <- tryCatch(normalizePath(base, winslash = "/", mustWork = FALSE), error = function(e) base)
  stack <- if (identical(base, "/")) character(0) else strsplit(sub("^/", "", base), "/", fixed = TRUE)[[1]]
  lead <- if (grepl("^/", base)) "/" else ""
  for (comp in rest) {
    if (comp == "" || comp == ".") next
    if (comp == "..") { if (length(stack)) stack <- stack[-length(stack)]; next }
    stack <- c(stack, comp)
  }
  paste0(lead, paste(stack, collapse = "/"))
}

# TRUE for an existing path or a (possibly dangling) symlink; Sys.readlink gives NA when absent.
.kn_exists <- function(p) {
  if (file.exists(p)) return(TRUE)
  l <- Sys.readlink(p)
  !is.na(l) && nzchar(l)
}

.kn_ci <- function(x) if (Sys.info()[["sysname"]] %in% c("Darwin", "Windows")) tolower(x) else x

.kn_under <- function(p, roots) {
  if (!length(roots)) return(FALSE)
  pp <- .kn_ci(p)
  rr <- .kn_ci(roots)
  any(pp == rr | startsWith(pp, paste0(rr, "/")))
}

# ---- the check ----------------------------------------------------------------------------
kn_guard_check <- function(x, fname = "read") {
  if (!isTRUE(.kn_env$installed) || .kn_env$busy) return(invisible(NULL))
  if (!is.character(x) || length(x) == 0L) return(invisible(NULL))
  for (one in x) {
    if (is.na(one) || !nzchar(one)) next
    if (grepl("\n", one, fixed = TRUE)) next                       # inline text, not a path
    if (one %in% c("stdin", "clipboard", "textConnection")) next
    if (grepl("^(https?|ftp)://", one)) next
    one <- sub("^file://", "", one)
    .kn_env$busy <- TRUE
    p <- tryCatch(kn_norm_path(one), finally = .kn_env$busy <- FALSE)
    if ((.kn_under(p, .kn_env$sealed) || .kn_under(path.expand(one), .kn_env$sealed_literal)) &&
        !.kn_under(p, .kn_env$exceptions)) {
      stop(structure(
        class = c("kn_sealed_read", "error", "condition"),
        list(message = sprintf("kn_guard: %s() refused: '%s' is under a sealed real-data root", fname, one),
             call = NULL, path = p)))
    }
    if (isTRUE(.kn_env$strict) && !.kn_under(p, .kn_env$allowed) && !.kn_under(p, .kn_env$system)) {
      stop(structure(
        class = c("kn_outside_allowed_read", "error", "condition"),
        list(message = sprintf("kn_guard: %s() refused: '%s' is outside the allowed roots", fname, one),
             call = NULL, path = p)))
    }
  }
  invisible(NULL)
}
.kn_env$busy <- FALSE

# Command strings (pipe, system, system2, fread(cmd =)): every token that looks like a path is
# normalised and tested against the sealed roots; a sealed root as a plain substring also stops.
kn_guard_check_cmd <- function(x, fname = "command") {
  if (!isTRUE(.kn_env$installed) || .kn_env$busy) return(invisible(NULL))
  if (!is.character(x) || length(x) == 0L) return(invisible(NULL))
  for (cmd in x) {
    if (is.na(cmd) || !nzchar(cmd)) next
    hit <- NULL
    lc <- .kn_ci(.kn_strip_alias_all(cmd))
    for (e in .kn_env$exceptions) if (nzchar(e)) lc <- gsub(paste0("\\Q", .kn_ci(e), "\\E[^[:space:]\"'`;|&<>(),{}]*"), "EXC", lc, perl = TRUE)
    for (r in .kn_env$sealed) if (nzchar(r) && grepl(paste0("\\Q", .kn_ci(r), "\\E($|/|[^A-Za-z0-9_.-])"), lc, perl = TRUE)) { hit <- r; break }
    if (is.null(hit)) {
      toks <- unlist(strsplit(cmd, "[[:space:]\"'`;|&<>()=,{}$]+"))
      toks <- toks[nzchar(toks) & (grepl("/", toks, fixed = TRUE) | startsWith(toks, "~"))]
      for (t in toks) {
        .kn_env$busy <- TRUE
        p <- tryCatch(kn_norm_path(sub("^file://", "", t)), finally = .kn_env$busy <- FALSE)
        if (.kn_under(p, .kn_env$sealed) && !.kn_under(p, .kn_env$exceptions)) { hit <- p; break }
      }
    }
    if (!is.null(hit))
      stop(structure(class = c("kn_sealed_read", "error", "condition"),
                     list(message = sprintf("kn_guard: %s() refused: command names a sealed real-data root (%s)", fname, hit),
                          call = NULL, path = hit)))
  }
  invisible(NULL)
}
.kn_strip_alias_all <- function(x) gsub("/System/Volumes/Data/", "/", x, fixed = TRUE)

# ---- wrapping -----------------------------------------------------------------------------
# name -> list(pkg, args to check). Base functions live in baseenv().
.kn_targets <- function() {
  P <- function(pkg, nm, paths = character(0), cmds = character(0)) list(pkg, nm, paths, cmds)
  list(
    P("base", "readRDS", "file"), P("base", "readLines", "con"), P("base", "file", "description"),
    P("base", "gzfile", "description"), P("base", "bzfile", "description"),
    P("base", "xzfile", "description"), P("base", "url", "description"), P("base", "unz", "description"),
    P("base", "scan", "file"), P("base", "load", "file"),
    P("base", "source", "file"), P("base", "sys.source", "file"), P("base", "readBin", "con"),
    P("base", "readChar", "con"), P("base", "read.dcf", "file"), P("base", "readRenviron", "path"),
    P("base", "file.copy", "from"), P("base", "file.rename", "from"), P("base", "file.link", "from"),
    P("base", "file.symlink", "from"), P("base", "file.append", c("file1", "file2")),
    P("base", "pipe", cmds = "description"), P("base", "system", cmds = "command"),
    P("base", "system2", cmds = c("command", "args")), P("base", "shell", cmds = "cmd"),
    P("utils", "read.table", "file"), P("utils", "read.csv", "file"), P("utils", "read.csv2", "file"),
    P("utils", "read.delim", "file"), P("utils", "read.delim2", "file"), P("utils", "read.fwf", "file"),
    P("utils", "read.DIF", "file"), P("utils", "read.fortran", "file"),
    P("utils", "untar", "tarfile"), P("utils", "unzip", "zipfile"),
    P("tools", "md5sum", "files"), P("tools", "sha256sum", "files"),
    P("data.table", "fread", c("file", "input"), "cmd"),
    P("readr", "read_csv", "file"), P("readr", "read_tsv", "file"), P("readr", "read_delim", "file"),
    P("readr", "read_rds", "file"), P("readr", "read_lines", "file"), P("readr", "read_file", "file"),
    P("readxl", "read_excel", "path"), P("readxl", "read_xlsx", "path"), P("readxl", "read_xls", "path")
  )
}

.kn_wrap_in <- function(env, name, argnames, cmdnames = character(0)) {
  if (!exists(name, envir = env, inherits = FALSE)) return(NULL)
  orig <- get(name, envir = env, inherits = FALSE)
  if (!is.function(orig) || is.primitive(orig)) return(NULL)
  fmls <- names(formals(orig))
  argnames <- intersect(argnames, fmls)
  cmdnames <- intersect(cmdnames, fmls)
  if (!length(argnames) && !length(cmdnames)) return(NULL)
  mk <- function(f, a) call("if", call("!", call("missing", as.name(a))),
                            as.call(list(f, as.name(a), name)))
  checks <- c(lapply(argnames, function(a) mk(kn_guard_check, a)),
              lapply(cmdnames, function(a) mk(kn_guard_check_cmd, a)))
  new <- orig
  body(new) <- as.call(c(list(as.name("{")), checks, list(body(orig))))
  locked <- bindingIsLocked(name, env)
  if (locked) unlockBinding(name, env)
  assign(name, new, envir = env)
  if (locked) lockBinding(name, env)
  orig
}

kn_guard_install <- function(sealed = "isolation/SEALED.tsv", allowed = character(0), strict = TRUE) {
  if (isTRUE(.kn_env$installed)) kn_guard_uninstall()
  reg <- utils::read.delim(sealed, stringsAsFactors = FALSE, quote = "", comment.char = "")
  stopifnot("root" %in% names(reg))
  is_ex <- if ("kind" %in% names(reg)) reg$kind == "allowed_simulation" else rep(FALSE, nrow(reg))
  exc <- unique(reg$root[is_ex & nzchar(reg$root)])        # carve-outs inside sealed roots (simulation or code only)
  roots <- unique(reg$root[!is_ex & nzchar(reg$root)])
  .kn_env$busy <- TRUE
  .kn_env$sealed_literal <- sub("/+$", "", path.expand(roots))
  .kn_env$sealed <- unique(c(.kn_env$sealed_literal, kn_norm_path(roots)))
  .kn_env$exceptions <- unique(c(sub("/+$", "", path.expand(exc)), kn_norm_path(exc)))
  .kn_env$allowed <- unique(c(if (length(allowed)) kn_norm_path(allowed) else character(0), .kn_env$exceptions))
  .kn_env$system <- unique(c(kn_norm_path(tempdir()), kn_norm_path(R.home()),
                             kn_norm_path(.libPaths()), "/dev/null", "/dev/stdin"))
  .kn_env$strict <- isTRUE(strict)
  .kn_env$busy <- FALSE
  .kn_env$orig <- list()
  for (t in .kn_targets()) {
    pkg <- t[[1]]; nm <- t[[2]]; ar <- t[[3]]; cm <- t[[4]]
    if (pkg %in% c("tools", "utils")) loadNamespace(pkg)   # always present, may be lazily loaded
    if (pkg != "base" && !(pkg %in% loadedNamespaces())) next
    envs <- list(if (pkg == "base") baseenv() else asNamespace(pkg))
    att <- paste0("package:", pkg)
    if (pkg != "base" && att %in% search()) envs[[2]] <- as.environment(att)
    for (e in envs) {
      o <- .kn_wrap_in(e, nm, ar, cm)
      if (!is.null(o)) .kn_env$orig[[length(.kn_env$orig) + 1L]] <- list(env = e, name = nm, fun = o)
    }
  }
  .kn_env$installed <- TRUE
  invisible(length(.kn_env$orig))
}

kn_guard_uninstall <- function() {
  for (o in .kn_env$orig) {
    locked <- bindingIsLocked(o$name, o$env)
    if (locked) unlockBinding(o$name, o$env)
    assign(o$name, o$fun, envir = o$env)
    if (locked) lockBinding(o$name, o$env)
  }
  .kn_env$orig <- list()
  .kn_env$installed <- FALSE
  invisible(TRUE)
}
