# Run Code/common/compare_subset.R from inside Code/rc, so that the rc job's
# working folder (the script's folder in the Code/rc mirror) exists; the
# arguments pass through.
#   Rscript rc/compare_subset.R SUBSET_DIR FULL_DIR OUT_TSV NEW_ROOT [OLD_ROOTS]
source(file.path(Sys.getenv("RC_HOME"), "Code", "common", "compare_subset.R"))
