# Synthetic only, Mac D2d R1. No study lookup, input, identity files or output.
source("R/kn_boot_guard.R")
lib <- normalizePath("build/d2d/lib_d2d_l1r1")
.libPaths(c(lib,.libPaths()))
library(karst,lib.loc=lib)
library(TMB)
library(Matrix)
source("R/kn_run2_truth_lib.R")
source("R/kn_e2_fit.R")
source("R/kn_d2_fit.R")
source("R/kn_d2_oracle.R")
source("R/kn_d2d_identity_lib.R")
source("R/kn_d2d_pilot_lib.R")
source("R/tests/ol1d_validation/toy.R")
# Generates its own four-table lookup and installs its final strict and split guards.
source("R/tests/test_kn_d2d_preflight.R")
stopifnot(kn_split_guard_active(),identical(normalizePath(system.file(package="karst")),file.path(lib,"karst")),
          kn_d2_build_sha256()=="dae5498b36cca6f8434ed6a222b76d20a597ea4159043c5834d35c83d514b37e")
pin <- d2d_sha("synthetic")
fields <- c("domain_sha256","train_file_sha256","counts_sha256","nodes_sha256","reference","n_states")
for (k in c(fields,"dataset_sha256","population_sha256","truth_sha256","frame_file_sha256",
            "starts_file_sha256","b7_sha256")) x[[k]] <- pin
s <- d2d_controls(x)
for (k in fields) s[[k]] <- x[[k]][s$chunk]
for (k in c("starts_file_sha256","b7_sha256")) s[[k]] <- ifelse(s$start=="B7b",pin,NA_character_)
s$source_status <- "ok"; s$source_id <- s$row_id; s$source_variant <- s$variant; s$source_seed <- s$seed
s$source_code <- s$source_library <- s$source_sha256 <- s$source_run_sha256 <- pin
p <- d2d_dev(d2d_expand(x,s))
rows <- function(t=p,d=x) d2p_rows(d,t$screens,t$identity,t$logical,t$modes)
y <- rows()
stopifnot(identical(y,d2d_dev(y)),identical(y$index,1:372),sum(y$action=="fit")==339L,
          sum(y$action=="replay")==33L,!any(c("effect","n_wide","frame_class","truth_valid","w_sha256") %in% names(y)))
bad <- p; bad$logical$seed[which(bad$logical$pilot)[1]] <- 123L; reject(rows(bad))
bad <- p; bad$modes$start_seed[1] <- NA_integer_; reject(rows(bad))
bad <- x; bad$pilot <- rev(bad$pilot); reject(rows(d=bad))
reject(d2p_option("Adaptive","A2")); reject(d2p_option("Adaptive","B1","x"))
reject(d2p_option("Oracle","A2",character())); reject(d2p_option("Control","control",TRUE))
reject(d2p_method(stop("Invalid O-L1d working precisions.")))
reject(d2p_method(kn_e2_defect("defect")))
for (stage in c("fit","prediction")) {
  for (fn in list(function() (1:3)[[42L]],function() noopUndefinedVariable,
                  function() stop("cannot open file"),function() stop("unused argument"),
                  function() stop("unrecognized error"),function() stop("cannot allocate vector")))
    reject(d2p_method(fn(),stage))
  stopifnot(identical(d2p_method(42L,stage),42L))
}
native <- errorCondition("The inner optimisation failed.",class="karst_inner_failure")
reject(d2p_method(stop(native),"prediction"))
for (condition in list(native,
    errorCondition("A timepoint has no cell inside the model domain.",class="karst_domain_coverage_error"),
    simpleError("The level of the efflux correction (alfak's constant k) could not be solved for."),
    simpleError("No candidate history (11, 26) has a finite marginal likelihood: the scale optimisation failed at each. Give `history` to fit one of them."))) {
  missed <- d2p_method(stop(condition),"fit")
  stopifnot(identical(missed,list(status="error",stage="fit",condition=class(condition)[1],message=conditionMessage(condition))))
}
cat("PASS recognized method errors, both stages reject unknown and structural failures.\n")
cat("PASS 12 pilot IDs, 240 Oracle, 99 Adaptive, 33 screens and prohibited input, status and key checks.\n")
invisible(list2env(toy_fixture(),envir=globalenv()))
ct <- kn_e2_counts_times(list(counts=Y))
n <- 0L
for (cross in c(FALSE,TRUE)) {
  kn_run2_assert_guard()
  for (setting in c("control",d2d_settings,"B1","C1","D2")) {
    kn_run2_assert_guard()
    n <- n+1L
    experiment <- if (setting=="control") "Control" else if ((n-1L)%%14L>=11L) "Adaptive" else "Oracle"
    W <- if (experiment=="Oracle") dom$labels[1]
    option <- d2p_option(experiment,setting,W)
    r <- d2d_one(head(y[y$experiment==experiment & y$setting==setting &
         y$start==if(cross)"B7b" else "plain",],1))
    r$beta_fit <- beta; r$interval_days <- 11L; r$n_states <- length(dom$labels)
    start <- if (cross) b7
    r$b7_sha256 <- kn_d2_frame_sha256(start)
    call <- d2p_input(ct,start,beta,r$seed,r$seed_key,option)
    stopifnot(identical(names(call$input),c("train","beta","seed","seed_key")),
              identical(call$input$train,list(counts=Y)))
    z <- d2p_call(call)
    direct_args <- arguments(cross,if (experiment=="Control") NULL else setting,
                             if (experiment=="Adaptive") "full" else "singleton")
    f <- direct(cross,direct_args,r$seed_key)
    d2i_same(numeric_fit(f),numeric_fit(z$state$fit),"direct fit")
    d2i_same(outputs(f,r$seed_key)$wrapper_map,z$map,"wrapper map")
    prior <- d2p_fitted(z,call,r,dom)
    bad <- z; bad$state$fit$data$counts[1,1] <- -1L
    reject(d2p_fitted(bad,call,r,dom))
    bad <- z; bad$extra$as_alfak_seed <- NULL
    reject(d2p_fitted(bad,call,r,dom))
    screen <- NULL
    if (experiment=="Control") {
      screen <- d2p_screen(f)
      d2p_screen_check(screen,dom$labels)
      stopifnot(screen$ok,nrow(screen$states)==length(dom$labels))
      bad <- screen; bad$states <- bad$states[-1,]; reject(d2p_screen_check(bad,dom$labels))
      bad <- screen; bad$states$variance[1] <- 0; reject(d2p_screen_check(bad,dom$labels))
      broken <- f; broken$posterior$g[1] <- Inf
      failed <- d2p_screen(broken)
      d2p_screen_check(failed,dom$labels)
      stopifnot(!failed$ok,failed$reason=="nonfinite_residual",is.null(failed$states))
      broken <- f; broken$summary$karyotype <- rev(dom$labels); reject(d2p_screen(broken))
    } else {
      stopifnot(sum(prior$selected)==if(experiment=="Oracle") 1L else length(dom$labels))
      reject(d2p_screen(f))
      bad <- call; bad$oracle_args$ol1d$setting <- "wrong"; reject(d2p_fitted(z,bad,r,dom))
    }
    nodes <- sort(c(dom$labels,"3.3.3"))
    z$prediction <- kn_e2_predict_karst(z$state,nodes)
    d2p_outputs(z,r,nodes,screen)
    if (setting %in% c("control","A1") || experiment=="Adaptive") {
      bad <- z; bad$prediction$fitness[1] <- 99; reject(d2p_outputs(bad,r,nodes,screen))
      bad <- z; bad$prediction$sd[1] <- -99; reject(d2p_outputs(bad,r,nodes,screen))
      bad <- z; bad$prediction$sd_model[1] <- 99; reject(d2p_outputs(bad,r,nodes,screen))
      bad <- z; bad$map$mean[1] <- 99; reject(d2p_outputs(bad,r,nodes,screen))
      bad <- z; bad$state$method <- "other"; reject(d2p_outputs(bad,r,nodes,screen))
      bad <- z; bad$extra$as_alfak_seed_arg <- FALSE; reject(d2p_outputs(bad,r,nodes,screen))
      bad <- z; bad$extra$nboot <- 10L; reject(d2p_outputs(bad,r,nodes,screen))
      bad <- z; bad$extra$rng$seed <- 123L; reject(d2p_outputs(bad,r,nodes,screen))
    }
    if (experiment=="Control") {
      bad <- screen; bad$states$e[1] <- 99
      bad$states$Z <- abs(bad$states$e)/sqrt(bad$states$variance)
      bad$M <- max(bad$states$Z)
      reject(d2p_outputs(z,r,nodes,bad))
      reject(d2p_outputs(z,r,nodes,failed))
      bad <- z; bad$state$fit$posterior$g[1] <- Inf
      d2p_outputs(bad,r,nodes,failed)
      bad$extra$rng$seed <- 123L; reject(d2p_outputs(bad,r,nodes,failed))
    }
    health <- d2p_health(list(row=r,result=z,status="ok",prior=prior,screen=screen,calls=1L,
                              job="fixture",memory="32G",seconds=1,peak_mb=1,warnings=character()))
    stopifnot(nrow(health)==1L,health$convergence==z$convergence)
    cat("PASS",n,experiment,setting,r$start,"direct vs wrapper fit and map, health\n")
  }
}
stopifnot(n==28L,kn_split_guard_active())
# A successful ordinary fit can legitimately have no frequent karyotypes.
small <- ct; small$counts[] <- c(4,3,0,3,4,1)
r <- y[1,]; r$beta_fit <- beta; r$interval_days <- 11L
call <- d2p_input(small,NULL,beta,r$seed,r$seed_key,d2p_option("Oracle","A1",dom$labels[1]))
z <- d2p_call(call)
z$prediction <- kn_e2_predict_karst(z$state,nodes)
stopifnot(is.null(z$map),nzchar(z$no_map_reason))
d2p_outputs(z,r,nodes,NULL)
bad <- z; bad$no_map_reason <- "invented reason"; reject(d2p_outputs(bad,r,nodes,NULL))
cat("PASS fresh signed node predictions, maps and screen reconstruction, including the exact no-map case.\n")
# Real native condition from deliberately uncovered generated counts.
broken <- matrix(c(100,0,0,1),2,2,dimnames=list(c("2.2.2","4.4.4"),c("0","11")))
badcall <- d2p_input(kn_e2_counts_times(list(counts=broken)),NULL,beta,r$seed,r$seed_key,NULL)
failure <- d2p_method(d2p_call(badcall),"fit")
stopifnot(identical(failure$status,"error"),identical(failure$stage,"fit"),
          identical(failure$condition,"karst_domain_coverage_error"),
          startsWith(failure$message,"A timepoint has no cell inside the model domain."))
cat("PASS typed native error from a genuine failed method on generated inputs.\n")
