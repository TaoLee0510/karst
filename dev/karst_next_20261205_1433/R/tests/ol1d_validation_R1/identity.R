source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
stopifnot(task %in% c("oracle","off"),kn_split_guard_active())
rows <- list()
for(cross in c(FALSE,TRUE)) {
  stopifnot(kn_split_guard_active())
  key <- new_key(cross)
  args <- arguments(cross)
  f <- direct(cross,args)
  result <- outputs(f,key)
  w <- wrapped(cross,args)
  stopifnot(identical(result$fit,fingerprint(numeric_fit(w$state$fit))),
            identical(w$map,result$wrapper_map,num.eq=FALSE))
  for(k in if(oracle) character() else settings) {
    stopifnot(kn_split_guard_active())
    empty <- direct(cross,arguments(cross,k))
    stopifnot(identical(numeric_fit(f),numeric_fit(empty),num.eq=FALSE))
  }
  rows[[length(rows)+1L]] <- data.frame(cross=cross,as.data.frame(result[1:4]))
}
save_table(do.call(rbind,rows),paste0(task,"_identity"))
cat("Wrapped and direct identity PASS\n")
