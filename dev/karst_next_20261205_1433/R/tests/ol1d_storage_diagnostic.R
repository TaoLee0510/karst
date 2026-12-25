# Diagnostic only. Preserve public API errors and compute independent
# comparisons at the exact stored point. No fallback or release action.
source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation/start.R")
stopifnot(task=="fit",kn_split_guard_active())
platform_build <- if(platform=="Linux")
  "13ac85b7cb5cfa2b06601ddeca1f8a40b7a8a86bde9bb3dd28a4383b4986223a" else
  "466f2164aa28a7d5a000f3cb91be119af680a5fa6f17aa48b3b6105efeeaca39"
stopifnot(identical(hash,platform_build))
cat("DIAGNOSTIC ONLY. Original RED job 25443705 remains failed.\n")
print(extSoftVersion())
print(sessionInfo()$BLAS)
print(Sys.getenv(c("OMP_NUM_THREADS","OPENBLAS_NUM_THREADS","MKL_NUM_THREADS")))
cat("Double epsilon",.Machine$double.eps,"base",.Machine$double.base,
    "digits",.Machine$double.digits,"matprod",getOption("matprod"),"\n")
stopifnot(.Machine$double.base==2L,.Machine$double.digits==53L)
tables <- c("events","predicates","states","products","attributes")
files <- file.path(out,paste0(tables,".tsv"))
stopifnot(!any(file.exists(files)))
emit <- function(type,rows) {
  f <- files[match(type,tables)]
  exists <- file.exists(f)
  write.table(rows,f,col.names=!exists,append=exists,row.names=FALSE,quote=TRUE,sep="\t")
}
capture <- function(expr) {
  warns <- character()
  v <- tryCatch(withCallingHandlers(force(expr),warning=function(w) {
    warns <<- c(warns,conditionMessage(w))
    invokeRestart("muffleWarning")
  }),error=function(e) {
    if(inherits(e,c("kn_sealed_split_read","kn_sealed_read","kn_outside_allowed_read"))) stop(e)
    e
  })
  failed <- inherits(v,"error")
  list(value=if(!failed)v,status=if(failed)"error" else "ok",
       error=if(failed)conditionMessage(v) else "",warnings=paste(warns,collapse=" | "))
}
# Error-free TwoSum and split TwoProduct (Dekker) using binary64 operations.
# A growing expansion retains the signed error of every multiply and add.
# The fixture range below excludes under/overflow of split products.
two_sum <- function(a,b) {
  hi <- a+b
  t <- hi-a
  c((a-(hi-t))+(b-t),hi)
}
two_product <- function(a,b) {
  split_number <- function(x) {
    c <- (2^27+1)*x
    hi <- c-(c-x)
    c(hi,x-hi)
  }
  aa <- split_number(a); bb <- split_number(b)
  p <- a*b
  residual <- aa[2]*bb[2]-(((p-aa[1]*bb[1])-aa[2]*bb[1])-aa[1]*bb[2])
  c(residual,p)
}
grow <- function(expansion,b) {
  out <- numeric(length(expansion)+1L)
  for(i in seq_along(expansion)) {
    stopifnot(kn_split_guard_active())
    q <- two_sum(b,expansion[i])
    out[i] <- q[1]; b <- q[2]
  }
  out[length(out)] <- b
  out[out!=0]
}
dot_exact <- function(x,b) {
  z <- c(x,b)
  stopifnot(all(is.finite(z)),all(abs(z[z!=0])>=1e-90),all(abs(z)<=1e90))
  acc <- numeric()
  for(i in seq_along(b)) {
    stopifnot(kn_split_guard_active())
    p <- two_product(x[i],b[i])
    acc <- grow(grow(acc,p[1]),p[2])
  }
  acc
}
collapse_expansion <- function(x) {
  if(!length(x)) return(0)
  candidate <- Reduce(`+`,x,init=0)
  # Decide rounding by the exact sign of the error relative to half the gap
  # to the adjacent double. This avoids a double rounding in the simple sum.
  for(i in 1:4) {
    stopifnot(kn_split_guard_active())
    rem <- grow(x,-candidate)
    if(!length(rem)) return(candidate)
    direction <- sign(tail(rem,1))
    a <- abs(candidate)
    stopifnot(a>.Machine$double.xmin)
    power <- 2^floor(log2(a))
    if(power>a) power <- power/2
    if(2*power<=a) power <- 2*power
    step <- power*.Machine$double.eps
    if(a==power && direction*sign(candidate)<0) step <- step/2
    mid <- grow(rem,-direction*step/2)
    cmp <- if(length(mid)) direction*sign(tail(mid,1)) else 0
    if(cmp<0 || (cmp==0 && (a/step)%%2==0)) return(candidate)
    candidate <- candidate+direction*step
  }
  stop("Could not establish the nearest binary64 value of the expansion")
}
value_error <- function(x,candidate) collapse_expansion(grow(x,-candidate))
hex <- function(x)sprintf("%a",x)
dbl <- function(x)sprintf("%.17g",x)
attr_text <- function(x)paste(deparse(attributes(x),width.cutoff=500),collapse=" ")
bit_equal <- function(x,y)identical(x,y,num.eq=FALSE)
stopifnot(value_error(dot_exact(c(2^53,1,-2^53),c(1,1,1)),1)==0,
          value_error(dot_exact(c(1+2^-40,-1),c(1-2^-40,1)),-2^-80)==0,
          collapse_expansion(c(2^-54,2^-53,1))==1+2^-52,
          collapse_expansion(c(2^-53,1))==1,
          collapse_expansion(c(-2^-54,1))==1)
hit <- function(result) if(isTRUE(result))"TRUE" else paste(result,collapse=" | ")
event <- function(id,phase,res) {
  emit("events",data.frame(id=id,phase=phase,status=res$status,error=res$error,warnings=res$warnings))
  if(res$status=="error") cat(id,phase,"RAW ERROR:",res$error,"\n")
}
compare_case <- function(f,baseline,k,frame,cross,n,case,plant="none") {
  id <- paste(case,plant,sep=":")
  original <- capture(ns$ol1d_summary(f))
  event(id,"original_ol1d_summary",original)
  if(plant=="none" && case %in% c("off.empty.plain.16","A1.singleton.plain.16")) {
    # Execute the exact unmodified phase that stopped in job 25443705.
    selected <- if(frame=="empty")integer() else 1L
    event(id,"original_dense_check",capture(dense_check(f,k,selected,new_key(cross))))
  }
  loc <- capture(ns$ol1d_locate(f))
  event(id,"original_ol1d_locate",loc)
  # Independently rebuild with the unmodified code, without calling a search.
  r <- ns$sparse_joint_rebuild(f)
  u <- r$objective$env$par
  rr <- r$objective$report(u)
  p <- r$problem
  pl <- r$objective$env$parList(par=u)
  g <- f$posterior$g; b <- f$posterior$coef
  X <- r$tmb_data$design
  labels <- p$domain$labels
  selected <- if(frame=="empty")rep(FALSE,length(labels)) else
               if(frame=="full")rep(TRUE,length(labels)) else labels==dom$labels[1L]
  sel <- if(loc$status=="ok")loc$value$selected else selected
  sigma <- unname(f$trend$scales["residual"])
  stored <- f$diagnostics$ol1d
  active <- any(selected)
  stored_sel <- if(active)stored$selected else rep(FALSE,length(labels))
  tmb <- as.numeric(rr$trend)
  blas <- as.numeric(X%*%b)
  # f$trend contains coefficients, not a per-state original TMB trend. The
  # original residual was stored; g-stored_e is a rounded implied trend.
  saved <- if(active)stored$e else rep(NA_real_,length(g))
  e_blas <- g-blas
  e_tmb <- g-tmb
  q_report <- q_saved <- rep(1/sigma^2,length(g))
  if(active) {
    q_report[selected] <- rr$ol1d_stat[selected,1]
    q_saved[selected] <- stored$stat[selected,1]
  }
  independent_q <- function(residual) vapply(seq_along(g),function(i) {
    if(selected[i]) reference(k,residual[i],sigma)[["q"]] else 1/sigma^2
  },0)
  q_tmb <- independent_q(e_tmb)
  q_blas <- independent_q(e_blas)
  exact <- lapply(seq_along(g),function(i)dot_exact(X[i,],b))
  residual <- Map(function(z,gg)grow(-z,gg),exact,g)
  signed_error <- function(z,ref)unname(mapply(value_error,ref,z))
  trend_tmb_error <- signed_error(tmb,exact)
  trend_blas_error <- signed_error(blas,exact)
  tmb_error <- signed_error(e_tmb,residual)
  blas_error <- signed_error(e_blas,residual)
  save_error <- if(active)signed_error(saved,residual) else rep(NA_real_,length(g))
  terms <- sweep(X,2L,b,`*`)
  # Conservative absolute forward-error bound: gamma(2p+1) covers p products,
  # p sums and the residual subtraction. Inflate for rounding the bound itself.
  unit <- .Machine$double.eps/2
  m <- 2*ncol(X)+1L
  gamma <- m*unit/(1-m*unit)
  budget <- gamma*(abs(g)+rowSums(abs(terms)))*(1+4*gamma)
  disagreement <- if(active)e_blas!=saved else rep(FALSE,length(g))
  denom <- if(any(disagreement))sum(abs(e_blas[disagreement])/sum(disagreement)) else 0
  relative <- denom>1e-12
  scale <- if(relative)denom else 1
  score <- if(any(disagreement))
    sum(abs(e_blas[disagreement]-saved[disagreement])/(sum(disagreement)*scale)) else 0
  check <- if(active)all.equal(e_blas,saved,tolerance=1e-12,giveErr=TRUE) else TRUE
  numeric_check <- if(active)all.equal(as.numeric(e_blas),as.numeric(saved),tolerance=1e-12) else TRUE
  rebuilt_ok <- isTRUE(r$solver$stored) && bit_equal(unname(u),r$solver$mode) &&
    identical(names(u),r$solver$names)
  random_ok <- all(vapply(p$random,function(name)bit_equal(as.numeric(pl[[name]]),
                                               as.numeric(f$posterior[[name]])),TRUE))
  true_fit_point <- bit_equal(baseline$posterior,f$posterior)
  mem <- list(saved_e=saved,blas_e=e_blas,tmb_e=e_tmb,stored_selected=stored_sel,
              located_selected=sel,declared_labels=labels,fit_labels=f$summary$karyotype,
              g=g,b=b,X=X,reported_trend=rr$trend,stored_trend_coef=f$trend$coefficients)
  emit("attributes",do.call(rbind,lapply(names(mem),function(nm)data.frame(id=id,field=nm,
       type=typeof(mem[[nm]]),attributes=attr_text(mem[[nm]]),fingerprint=fingerprint(mem[[nm]])))))
  emit("products",data.frame(id=id,label=rep(labels,times=ncol(X)),
        column=rep(seq_len(ncol(X)),each=nrow(X)),x_hex=hex(as.vector(X)),
        b_hex=hex(rep(b,each=nrow(X))),rounded_product_hex=hex(as.vector(terms))))
  emit("states",data.frame(id=id,index=seq_along(g),label=labels,summary_label=f$summary$karyotype,
      selected=sel,stored_selected=as.logical(stored_sel),expected_selected=selected,
      g_hex=hex(g),exact_trend=hex(vapply(exact,collapse_expansion,0)),
      implied_stored_trend=hex(g-saved),tmb_trend=hex(tmb),blas_trend=hex(blas),
      rowsums_trend=hex(rowSums(terms)),exact_residual=hex(vapply(residual,collapse_expansion,0)),
      stored_e=hex(saved),tmb_e=hex(e_tmb),blas_e=hex(e_blas),sigma_hex=hex(sigma),
      precision_stored=hex(q_saved),precision_rebuilt_tmb=hex(q_report),
      precision_reference_tmb=hex(q_tmb),precision_reference_blas=hex(q_blas),
      saved_minus_blas=dbl(saved-e_blas),saved_minus_tmb=dbl(saved-e_tmb),
      exact_minus_tmb_trend=dbl(trend_tmb_error),exact_minus_blas_trend=dbl(trend_blas_error),
      exact_minus_tmb_residual=dbl(tmb_error),exact_minus_blas_residual=dbl(blas_error),
      exact_minus_saved_residual=dbl(save_error),absolute_budget=dbl(budget),
      exact_minus_tmb_trend_hex=hex(trend_tmb_error),exact_minus_blas_trend_hex=hex(trend_blas_error),
      exact_minus_tmb_residual_hex=hex(tmb_error),exact_minus_blas_residual_hex=hex(blas_error),
      exact_minus_saved_residual_hex=hex(save_error)))
  flags <- c(mask_exact=bit_equal(stored_sel,sel),mask_values=identical(as.logical(stored_sel),as.logical(sel)),
    mask_expected=bit_equal(sel,selected),template_mask=bit_equal(r$tmb_data$residual_scale_mode>=3L,selected),
    labels_exact=bit_equal(labels,f$summary$karyotype)&&bit_equal(labels,dom$labels),
    stored_mode=rebuilt_ok,random_exact=random_ok,scale_exact=bit_equal(as.numeric(pl$log_scale),
    as.numeric(f$posterior$log_scale)),baseline_mode=true_fit_point,
    g_exact=bit_equal(unname(g),unname(f$summary$log_birth_mean)),
    b_exact=bit_equal(unname(b),unname(f$trend$coefficients)),
    design_exact=if(loc$status=="ok")bit_equal(X,loc$value$X) else NA,
    residual_attrs=if(active)bit_equal(attributes(e_blas),attributes(saved)) else NA,
    original_vs_tmb_bits=if(active)bit_equal(saved,e_tmb) else NA,
    rebuild_diagnostic_bits=if(active)bit_equal(stored,r$solver$ol1d) else NA,
    stored_stat_bits=if(active)bit_equal(stored$stat,rr$ol1d_stat) else NA,
    precision_agrees_with_reference=all(scaled(q_saved,q_tmb)<=1e-7),
    tmb_in_budget=all(abs(tmb_error)<=budget),blas_in_budget=all(abs(blas_error)<=budget),
    saved_in_budget=if(active)all(abs(save_error)<=budget) else NA)
  emit("predicates",data.frame(id=id,case=case,plant=plant,setting=k,frame=frame,cross=cross,order=n,
    key=new_key(cross),seed=kn_run2_seed(new_key(cross)),history=f$settings$history,
    code=f$diagnostics$convergence,inner_gradient=dbl(r$solver$gradient),
    summary_status=original$status,locate_status=loc$status,as.data.frame(as.list(flags)),
    max_precision_stored_error=dbl(max(scaled(q_saved,q_tmb))),
    max_precision_rebuilt_error=dbl(max(scaled(q_report,q_tmb))),
    mismatched=sum(disagreement),mean_abs_on_mismatch=dbl(denom),
    all_equal_type=if(relative)"relative" else "absolute",numeric_mean_error=dbl(score),
    original_all_equal=hit(check),reported_all_equal_error=if(is.null(attr(check,"err")))NA else dbl(attr(check,"err")),
    plain_numeric_all_equal=hit(numeric_check),original_vs_blas_max=if(active)dbl(max(abs(saved-e_blas))) else NA,
    original_vs_tmb_max=if(active)dbl(max(abs(saved-e_tmb))) else NA,
    max_abs_budget=dbl(max(budget)),max_budget_fraction=if(active)dbl(max(abs(save_error)/budget)) else NA))
  if(active) stopifnot(isTRUE(numeric_check)==(score<=1e-12))
  if(case=="A1.singleton.plain.16" && plant=="none") {
    # A scalar perturbation at the scale of a single trend ULP, using the
    # actual fitted g and TMB dot. No fit is modified or accepted here.
    unit_trend <- 2^(floor(log2(abs(tmb)))-52L)
    alt <- g-(tmb+unit_trend)
    alt_error <- signed_error(alt,residual)
    scalar <- vapply(seq_along(g),function(i)
      hit(all.equal(e_tmb[i],alt[i],tolerance=1e-12)),"")
    save_table(data.frame(label=labels,original_tmb_e=hex(e_tmb),perturbed_e=hex(alt),
      trend_step=hex(unit_trend),original_vs_perturbed=dbl(abs(alt-e_tmb)),absolute_budget=dbl(budget),
      abs_exact_error=dbl(abs(alt_error)),within_budget=abs(alt_error)<=budget,
      scalar_all_equal=scalar),"one_ulp_illustration")
  }
  list(flags=flags,status=original$status,error=original$error)
}
for(cross in c(FALSE,TRUE)) {
  stopifnot(kn_split_guard_active())
  for(k in c("off",settings)) {
    stopifnot(kn_split_guard_active())
    for(frame in if(k=="off")"empty" else c("singleton","full")) {
      stopifnot(kn_split_guard_active())
      for(n in if(startsWith(k,"C"))c(16L,24L) else 16L) {
        stopifnot(kn_split_guard_active())
        case <- paste(k,frame,if(cross)"B7b" else "plain",n,sep=".")
        got <- capture(direct(cross,arguments(cross,if(k=="off")NULL else k,frame,n)))
        event(case,"fit",got)
        if(got$status!="ok") stop("Diagnostic fixture failed to fit: ",case)
        f <- got$value
        z <- compare_case(f,f,k,frame,cross,n,case)
        if(case=="A1.singleton.plain.16") {
          for(plant in c("swapped_mask","mask_attribute","residual_attribute","wrong_labels",
                         "wrong_residual","stale_mode","stale_precision")) {
            stopifnot(kn_split_guard_active())
            y <- f
            switch(plant,
              swapped_mask={y$diagnostics$ol1d$selected[1:2]<-c(FALSE,TRUE)},
              mask_attribute={names(y$diagnostics$ol1d$selected)<-dom$labels},
              residual_attribute={names(y$diagnostics$ol1d$e)<-dom$labels},
              wrong_labels={y$summary$karyotype[1:2]<-rev(y$summary$karyotype[1:2])},
              wrong_residual={y$diagnostics$ol1d$e[1]<-y$diagnostics$ol1d$e[1]+1e-5},
              stale_mode={y$posterior$coef[1]<-y$posterior$coef[1]+1e-5
                          y$trend$coefficients<-y$posterior$coef},
              stale_precision={y$diagnostics$ol1d$stat[1,1]<-2*y$diagnostics$ol1d$stat[1,1]})
            zz <- compare_case(y,f,k,frame,cross,n,case,plant)
            rejected <- switch(plant,swapped_mask=!zz$flags["mask_values"],
              mask_attribute=!zz$flags["mask_exact"]&&zz$flags["mask_values"],
              residual_attribute=!zz$flags["residual_attrs"],
              wrong_labels=!zz$flags["labels_exact"],wrong_residual=!zz$flags["saved_in_budget"],
              stale_mode=!zz$flags["baseline_mode"]&&!zz$flags["saved_in_budget"],
              stale_precision=!zz$flags["stored_stat_bits"]&&!zz$flags["precision_agrees_with_reference"])
            stopifnot(isTRUE(rejected),plant=="stale_precision"||zz$status=="error")
          }
        }
        cat("Recorded",case,"public summary",z$status,"\n")
      }
    }
  }
}
cat("Diagnostic evidence collected. This job does not clear the RED numerical stop.\n")
