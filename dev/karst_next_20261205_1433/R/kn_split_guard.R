# kn_split_guard.R -- development-only split guard for the study's own sealed half (package A4-G, condition C3 of G-A).
#
# Why: kn_guard.R covers real-data roots only. The study's sealed populations, data sets and bias data sets
# share folders with the development ones, so a folder-level guard cannot tell them apart. The split is a
# column of three design tables, and the file name of every population or data set is its id. This file
# builds one lookup from the three tables and uses it two ways:
#   kn_dev_rows(table)          development rows of a task table; stops if the table has no `split` column
#   kn_assert_dev_path(path)    stops if a path names (as a file or a folder) a sealed population or data set
#   kn_split_guard_install()    the install hook: builds the lookup once and wraps the file readers so that
#                               every read of a sealed id stops with class `kn_sealed_split_read`
#   kn_split_guard_start(table) the one call for a runner at start: install + (optional) development rows
#   kn_split_guard_uninstall()  restores the readers (uninstall in the reverse order of install when
#                               kn_guard.R is installed too)
#   kn_split_guard_active()     TRUE only if every wrapper is really in place (each recorded binding is still our
#                               wrapper) and readRDS() and file() refuse a fake path built from a sealed id; not the flag
#
# ORDER WITH kn_guard.R (audit A5, F1): kn_guard_install() first removes and rebuilds its wrappers; it restores the
# unwrapped readers, so it silently removes this guard when it runs AFTER it (data.table, readr, readxl and
# kn_task_common.R all ask for a second kn_guard_install()). Therefore: kn_guard_install() first, then every library(),
# then kn_split_guard_start() LAST. kn_split_guard_start(), kn_dev_rows() and kn_assert_dev_path() test the wrappers
# and re-install them (with a message) when they were removed after a first install; a runner should also call
# kn_split_guard_active() (or any of these three) before each read loop or row.
#
# Rules:
#  * "development" is the only split that passes. Any other value (sealed, NA, empty) counts as not development.
#  * Sealed ids = ids of all rows of populations.tsv, datasets.tsv and datasets_bias.tsv (population_id,
#    dataset_id, bias_dataset_id, fair_dataset_id) whose split is not "development". An id that is
#    both development and sealed in two tables is sealed (sealed wins).
#  * Landscape ids (landscapes.tsv) are in the lookup too (sealed ones: 1,125).
#  * A path is refused when one of its components contains a sealed id anywhere (audit A5, F3), provided the id is
#    bounded: it starts at the beginning of the component or after one of _ . - space + , and ends at the end or
#    before one of these. So <id>.rds, <id>.run.tsv.started, fit_<id>.rds, block_003__<id>.rds, <id>_fit.rds,
#    <population id>_T2-b.rds, <landscape id>__abm_karst.rds are refused. Case-insensitive (macOS is). A component
#    that begins with a sealed population id plus "__" is refused too. The test proves on every development id of the
#    four tables that no development id is refused in these forms.
#  * kn_dev_rows also checks the ids of the rows it returns against the sealed lookup, so a table whose
#    `split` column contradicts the three design tables is refused.
# Limits (stated): like kn_guard.R it covers the readers loaded when the install runs, not compiled code and
# not paths assembled inside a shell command. The static check (kn_split_guard_check.R) is the second layer.
# Never reads a population or a data set itself: it reads the three tables only.

.ksg <- new.env(parent = emptyenv())
.ksg$installed <- FALSE
.ksg$busy <- FALSE
.ksg$orig <- list()
.ksg$lookup <- NULL
.ksg$tables_dir <- NULL

.KSG_TABLES <- list(
  populations   = c(file = "populations.tsv",   id = "population_id"),
  datasets      = c(file = "datasets.tsv",      id = "dataset_id"),
  datasets_bias = c(file = "datasets_bias.tsv", id = "bias_dataset_id"),
  landscapes    = c(file = "landscapes.tsv",    id = "landscape_id")
)
# id columns that may appear in a task table (rows of any of the three tables)
.KSG_ID_COLS <- c("population_id", "dataset_id", "bias_dataset_id", "fair_dataset_id", "landscape_id")

# ---- where the design tables are --------------------------------------------------------------
.ksg_default_tables_dir <- function() {
  s <- Sys.getenv("KN_STUDY", unset = "")
  if (nzchar(s)) return(file.path(s, "design", "tables"))
  ofile <- NULL
  for (i in rev(seq_len(sys.nframe()))) {          # the folder of this file when it was sourced
    f <- tryCatch(sys.frame(i)$ofile, error = function(e) NULL)
    if (is.character(f) && length(f) == 1L) { ofile <- f; break }
  }
  if (!is.null(ofile)) return(normalizePath(file.path(dirname(ofile), "..", "design", "tables"), mustWork = FALSE))
  file.path(getwd(), "design", "tables")
}

# ---- the lookup (built once) -------------------------------------------------------------------
# Returns list(sealed_ids = <lower-case>, dev_ids = <lower-case>, sealed_pop = <lower-case population ids>, n = <rows per table>).
.ksg_build <- function(tables_dir) {
  sealed <- character(0); dev <- character(0); sealed_pop <- character(0); n <- integer(0)
  for (nm in names(.KSG_TABLES)) {
    f <- file.path(tables_dir, .KSG_TABLES[[nm]][["file"]])
    if (!file.exists(f)) stop(sprintf("kn_split_guard: design table not found: %s", f), call. = FALSE)
    t <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
    if (!("split" %in% names(t)))
      stop(sprintf("kn_split_guard: %s has no `split` column; the sealed half cannot be told apart", f), call. = FALSE)
    idc <- intersect(c(.KSG_ID_COLS), names(t))
    if (!(.KSG_TABLES[[nm]][["id"]] %in% idc)) stop(sprintf("kn_split_guard: %s has no %s column", f, .KSG_TABLES[[nm]][["id"]]), call. = FALSE)
    is_dev <- !is.na(t$split) & t$split == "development"
    for (cn in idc) {
      v <- tolower(t[[cn]])
      sealed <- c(sealed, v[!is_dev & !is.na(v) & nzchar(v)])
      dev <- c(dev, v[is_dev & !is.na(v) & nzchar(v)])
    }
    if ("population_id" %in% idc) sealed_pop <- c(sealed_pop, tolower(t$population_id[!is_dev & !is.na(t$population_id) & nzchar(t$population_id)]))
    n[nm] <- nrow(t)
  }
  sealed <- unique(sealed); dev <- setdiff(unique(dev), sealed)
  mkenv <- function(v) { e <- new.env(hash = TRUE, parent = emptyenv()); for (x in v) assign(x, TRUE, envir = e); e }
  list(sealed_ids = sealed, dev_ids = dev, sealed_pop = unique(sealed_pop), n = n, tables_dir = tables_dir,
       sealed_env = mkenv(sealed), sealed_pop_env = mkenv(unique(sealed_pop)))     # hashed copies: one lookup per path component
}
.ksg_in <- function(x, env) {
  out <- logical(length(x)); ok <- !is.na(x) & nzchar(x)
  if (any(ok)) out[ok] <- vapply(mget(x[ok], envir = env, mode = "logical", ifnotfound = list(FALSE), inherits = FALSE), isTRUE, NA, USE.NAMES = FALSE)
  out
}

.ksg_lookup <- function(tables_dir = NULL) {
  if (is.null(.ksg$lookup) || (!is.null(tables_dir) && !identical(tables_dir, .ksg$tables_dir))) {
    td <- if (is.null(tables_dir)) .ksg_default_tables_dir() else tables_dir
    .ksg$lookup <- .ksg_build(td)
    .ksg$tables_dir <- td
  }
  .ksg$lookup
}

# ---- (1) development rows ------------------------------------------------------------------------
# Returns the rows of `table` whose split is "development". Stops when the table has no `split` column, or
# when a returned row names an id that the design tables list as sealed.
kn_dev_rows <- function(table) {
  if (!is.data.frame(table)) stop("kn_dev_rows: needs a data frame", call. = FALSE)
  if (!("split" %in% names(table)))
    stop("kn_dev_rows: the table has no `split` column; the rows of the development half cannot be chosen (the sealed half must never be read)", call. = FALSE)
  .ksg_ensure()
  out <- table[!is.na(table$split) & table$split == "development", , drop = FALSE]
  lk <- .ksg_lookup()
  for (cn in intersect(.KSG_ID_COLS, names(out))) {
    bad <- .ksg_in(tolower(as.character(out[[cn]])), lk$sealed_env)
    if (any(bad))
      stop(sprintf("kn_dev_rows: %d row(s) labelled development name a sealed id in %s (first: %s); the table contradicts the design tables",
                   sum(bad), cn, out[[cn]][bad][1L]), call. = FALSE)
  }
  rownames(out) <- NULL
  out
}

# ---- (2) path assertion ---------------------------------------------------------------------------
# Separators that bound an id inside a file name. "/" never occurs inside a component.
.KSG_SEP <- c("_", ".", "-", " ", "+", ",")

# TRUE when the (lower-case) component contains a sealed id bounded by the start/end or by separators on both sides.
.ksg_sealed_component <- function(comp, lk) {
  if (!nzchar(comp)) return(FALSE)
  s <- tolower(comp)
  n <- nchar(s)
  ch <- substring(s, seq_len(n), seq_len(n))
  sep <- ch %in% .KSG_SEP
  starts <- c(1L, which(sep[-n]) + 1L)                      # first character, or the one after a separator
  ends <- c(which(sep[-1L]), n)                             # last character, or the one before a separator
  if (n == 1L) { starts <- 1L; ends <- 1L }
  g <- expand.grid(i = starts, j = ends, KEEP.OUT.ATTRS = FALSE)
  g <- g[g$j >= g$i, , drop = FALSE]
  cand <- unique(substring(s, g$i, g$j))
  if (any(.ksg_in(cand, lk$sealed_env))) return(TRUE)
  # <sealed population id>__<anything>: a data set id of a sealed population
  pos <- gregexpr("__", s, fixed = TRUE)[[1L]]
  for (p in pos[pos > 1L]) if (.ksg_in(substr(s, 1L, p - 1L), lk$sealed_pop_env)) return(TRUE)
  FALSE
}

# kn_assert_dev_path(path): stops (class `kn_sealed_split_read`) when a path names a sealed population or data set.
# Returns the paths invisibly. Vectorised; NA, empty, inline text (contains a newline) and URLs are ignored.
kn_assert_dev_path <- function(path) {
  .ksg_ensure()
  .ksg_assert(path)
}
.ksg_assert <- function(path) {
  if (!is.character(path) || !length(path)) return(invisible(path))
  lk <- .ksg_lookup()
  for (one in path) {
    if (is.na(one) || !nzchar(one) || grepl("\n", one, fixed = TRUE) || grepl("^(https?|ftp)://", one)) next
    p <- sub("^file://", "", path.expand(one))
    comps <- strsplit(gsub("\\\\", "/", p), "/", fixed = TRUE)[[1L]]
    for (cp in comps) {
      if (.ksg_sealed_component(cp, lk))
        stop(structure(class = c("kn_sealed_split_read", "error", "condition"),
                       list(message = sprintf("kn_split_guard: refused: '%s' names a sealed population or data set ('%s'); only the development half may be read", one, cp),
                            call = NULL, path = one)))
    }
  }
  invisible(path)
}

# ---- (3) install hook -----------------------------------------------------------------------------
# `open` is the connection mode of file()/gzfile()/bzfile()/xzfile(): a connection opened for writing ("w...", "a...")
# is not a read (saveRDS opens its target with gzfile(mode "wb")), so it is not checked. "" (opened later) and "r..." are.
.ksg_check <- function(x, fname = "read", open = "") {
  if (is.character(open) && length(open) == 1L && !is.na(open) && grepl("^[wa]", open)) return(invisible(NULL))
  if (!isTRUE(.ksg$installed) || isTRUE(.ksg$busy)) return(invisible(NULL))
  if (!is.character(x) || !length(x)) return(invisible(NULL))
  .ksg$busy <- TRUE
  on.exit(.ksg$busy <- FALSE)
  .ksg_assert(x)
  invisible(NULL)
}

# name -> pkg, argument(s) holding the path
.ksg_targets <- function() {
  P <- function(pkg, nm, args) list(pkg, nm, args)
  list(
    P("base", "readRDS", "file"), P("base", "readLines", "con"), P("base", "file", "description"),
    P("base", "gzfile", "description"), P("base", "bzfile", "description"), P("base", "xzfile", "description"),
    P("base", "scan", "file"), P("base", "load", "file"), P("base", "source", "file"), P("base", "sys.source", "file"),
    P("base", "readBin", "con"), P("base", "readChar", "con"),
    P("base", "file.copy", "from"), P("base", "file.rename", "from"), P("base", "file.symlink", "from"), P("base", "file.link", "from"),
    P("base", "file.append", c("file1", "file2")),
    P("utils", "read.table", "file"), P("utils", "read.csv", "file"), P("utils", "read.csv2", "file"),
    P("utils", "read.delim", "file"), P("utils", "read.delim2", "file"),
    P("tools", "md5sum", "files"), P("tools", "sha256sum", "files"),
    P("data.table", "fread", c("file", "input")),
    P("readr", "read_csv", "file"), P("readr", "read_tsv", "file"), P("readr", "read_delim", "file"),
    P("readr", "read_rds", "file"), P("readr", "read_lines", "file"), P("readr", "read_file", "file"),
    P("readxl", "read_excel", "path"), P("readxl", "read_xlsx", "path"), P("readxl", "read_xls", "path")
  )
}

.ksg_wrap_in <- function(env, name, argnames) {
  if (!exists(name, envir = env, inherits = FALSE)) return(NULL)
  orig <- get(name, envir = env, inherits = FALSE)
  if (!is.function(orig) || is.primitive(orig)) return(NULL)
  argnames <- intersect(argnames, names(formals(orig)))
  if (!length(argnames)) return(NULL)
  has_open <- "open" %in% names(formals(orig))
  mk <- function(a) call("if", call("!", call("missing", as.name(a))),
                         if (has_open) as.call(list(.ksg_check, as.name(a), name, as.name("open"))) else as.call(list(.ksg_check, as.name(a), name)))
  new <- orig
  body(new) <- as.call(c(list(as.name("{")), lapply(argnames, mk), list(body(orig))))
  locked <- bindingIsLocked(name, env)
  if (locked) unlockBinding(name, env)
  assign(name, new, envir = env)
  if (locked) lockBinding(name, env)
  list(orig = orig, wrapped = new)
}

# kn_split_guard_install(tables_dir): builds the lookup from the three design tables (once per tables_dir) and
# wraps the readers. Returns the number of wrapped bindings. Call it again after loading data.table, readr or readxl.
kn_split_guard_install <- function(tables_dir = NULL) {
  if (isTRUE(.ksg$installed)) {
    same <- is.null(tables_dir) || identical(tables_dir, .ksg$tables_dir)
    if (same && kn_split_guard_active()) return(invisible(length(.ksg$orig)))     # idempotent: never stack wrappers
    if (same) {
      message("kn_split_guard: the reader wrappers were removed (kn_guard_install() ran after the split guard); re-installing. Call kn_split_guard_start() last.")
      .ksg$reinstalls <- (if (is.null(.ksg$reinstalls)) 0L else .ksg$reinstalls) + 1L
    }
    kn_split_guard_uninstall()
  }
  .ksg_lookup(tables_dir)                       # fails here (not later) when a table or its split column is missing
  .ksg$orig <- list()
  for (t in .ksg_targets()) {
    pkg <- t[[1L]]; nm <- t[[2L]]; ar <- t[[3L]]
    if (pkg %in% c("tools", "utils")) loadNamespace(pkg)
    if (pkg != "base" && !(pkg %in% loadedNamespaces())) next
    envs <- list(if (pkg == "base") baseenv() else asNamespace(pkg))
    att <- paste0("package:", pkg)
    if (pkg != "base" && att %in% search()) envs[[2L]] <- as.environment(att)
    for (e in envs) {
      o <- .ksg_wrap_in(e, nm, ar)
      if (!is.null(o)) .ksg$orig[[length(.ksg$orig) + 1L]] <- list(env = e, name = nm, fun = o$orig, wrapped = o$wrapped)
    }
  }
  .ksg$installed <- TRUE
  invisible(length(.ksg$orig))
}

# Restores a reader only where the binding is still our wrapper: when kn_guard_install() has rebuilt it since, the
# binding belongs to kn_guard and is left alone (restoring our saved original would remove kn_guard's wrapper).
kn_split_guard_uninstall <- function() {
  for (o in rev(.ksg$orig)) {
    if (!identical(get(o$name, envir = o$env, inherits = FALSE), o$wrapped)) next
    locked <- bindingIsLocked(o$name, o$env)
    if (locked) unlockBinding(o$name, o$env)
    assign(o$name, o$fun, envir = o$env)
    if (locked) lockBinding(o$name, o$env)
  }
  .ksg$orig <- list()
  .ksg$installed <- FALSE
  invisible(TRUE)
}

# TRUE only if (1) the guard was installed, (2) every recorded binding is still our wrapper, and (3) readRDS() and file()
# refuse a fake path built from a sealed id with class kn_sealed_split_read. The flag alone proves nothing: a later
# kn_guard_install() removes the wrappers and leaves the flag TRUE. Nothing is read: the fake path does not exist and the
# guard stops before the open.
kn_split_guard_active <- function() {
  if (!isTRUE(.ksg$installed) || !length(.ksg$orig)) return(FALSE)
  for (o in .ksg$orig) if (!identical(get(o$name, envir = o$env, inherits = FALSE), o$wrapped)) return(FALSE)
  lk <- .ksg$lookup
  if (is.null(lk) || !length(lk$sealed_ids)) return(FALSE)
  fake <- file.path(tempdir(), paste0(lk$sealed_ids[1L], ".rds"))
  refused <- function(expr) inherits(tryCatch({ expr; NULL }, error = function(e) e, warning = function(w) NULL), "kn_sealed_split_read")
  refused(get("readRDS", envir = baseenv())(fake)) && refused(get("file", envir = baseenv())(fake, "rb"))
}

# Re-installs the wrappers when a first install was made and they are gone (kn_guard_install() ran afterwards).
# Does nothing when the guard was never installed. Stops if the wrappers are still not active after the re-install.
.ksg_ensure <- function() {
  if (!isTRUE(.ksg$installed) || isTRUE(.ksg$busy) || kn_split_guard_active()) return(invisible(TRUE))
  kn_split_guard_install(.ksg$tables_dir)          # says so (message) and rebuilds the wrappers
  if (!kn_split_guard_active()) stop("kn_split_guard: the reader wrappers are not in place and could not be re-installed", call. = FALSE)
  invisible(TRUE)
}

# kn_split_guard_start(table = NULL, tables_dir = NULL): the one call at the start of a runner.
#   - installs the guard (or re-installs it if kn_guard_install() removed it) and stops if it is not active;
#   - when `table` is a data frame or a path to a tab-separated task table, returns its development rows
#     (kn_dev_rows); otherwise returns NULL invisibly.
# A runner reads its task table only through this call, e.g.
#   source(file.path(KN_STUDY, "R", "kn_split_guard.R")); tab <- kn_split_guard_start("tasks_datasets.tsv")
kn_split_guard_start <- function(table = NULL, tables_dir = NULL) {
  kn_split_guard_install(tables_dir)
  .ksg_ensure()
  if (!kn_split_guard_active()) stop("kn_split_guard: the reader wrappers are not active after the install", call. = FALSE)
  if (is.null(table)) return(invisible(NULL))
  if (is.character(table)) {
    stopifnot(length(table) == 1L)
    table <- utils::read.delim(table, stringsAsFactors = FALSE, quote = "", comment.char = "")
  }
  kn_dev_rows(table)
}
