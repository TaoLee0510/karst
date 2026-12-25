# D1c section 4. Pure summaries, no decision thresholds applied here.
dc_rate <- function(x) ifelse(x=="r1","r1","lit1-3")
dc_grid <- expand.grid(rate_set=c("lit1-3","r1"),effect=c("pooled","x1.3","x2"),
                       frame_group=c("pooled","A","B","C"),comparison=c("plain","crossed"),
                       KEEP.OUT.ATTRS=FALSE,stringsAsFactors=FALSE)
dc_select <- function(x,g) {
  dc_rate(x$rate_id)==g$rate_set & (g$effect=="pooled" | x$effect==g$effect) &
    (g$frame_group=="pooled" | x$frame_group==g$frame_group)
}
dc_arms <- function(g) {
  j <- if (g$comparison=="plain") 1L else 2L
  setNames(dc_variants[c(j,j+2L,j+4L)],c("control","b","c"))
}
dc_health <- function(s) {
  health <- km_fit_health(s[s$record_present,],s)
  health$n_code1_ok <- vapply(seq_len(nrow(health)),function(i) {
    sum(s$rate_id==health$rate_level[i] & s$variant==health$variant[i] &
          s$arm==health$arm[i] & s$status=="ok" & s$convergence %in% 1)
  },1L)
  rows <- codes <- cost <- list()
  for (i in seq_len(nrow(dc_grid))) {
    g <- dc_grid[i,]
    for (v in dc_arms(g)) {
      x <- s[dc_select(s,g) & s$variant==v,]
      ok <- x$status=="ok"
      n <- sum(ok)
      ix <- length(rows)+1L
      rows[[ix]] <- data.frame(g,variant=v,n_planned=nrow(x),n_records=sum(x$record_present),
                               n_missing=sum(!x$record_present),n_error=sum(x$status=="error"),n_ok=n,
                               n_code1_ok=sum(ok & x$convergence %in% 1),
                               n_code_na_ok=sum(ok & is.na(x$convergence)),
                               n_truth_invalid=sum(!x$truth_valid),n_reused=sum(x$reused),
                               n_new=sum(!x$reused),n_acts=sum(x$acts %in% TRUE),
                               n_missing_acting=sum(!x$record_present & x$acts %in% TRUE))
      if (nrow(x)) {
        ct <- as.data.frame(table(status=x$status,convergence=x$convergence,useNA="ifany"),stringsAsFactors=FALSE)
        ct <- ct[ct$Freq>0,]
        codes[[length(codes)+1L]] <- data.frame(g[rep(1,nrow(ct)),],variant=v,ct)
      }
    }
  }
  # O-L1c logical rows only. An alias costs zero new seconds. Prior seconds
  # describe the original source and are never charged a second time.
  x <- s[s$variant %in% d2c_variants,]
  x$origin <- ifelse(x$reused,"reused",ifelse(x$pilot,"pilot","remaining"))
  for (z in split(x,list(x$origin,x$rate_id,x$variant,x$frame_group),drop=TRUE)) {
    t <- z$seconds[z$record_present & is.finite(z$seconds)]
    rss <- z$peak_memory[z$record_present & is.finite(z$peak_memory)]
    cost[[length(cost)+1L]] <- data.frame(rate_id=z$rate_id[1],frame_group=z$frame_group[1],
      variant=z$variant[1],source_variant=z$source_variant[1],origin=z$origin[1],
      n_planned=nrow(z),n_present=sum(z$record_present),n_error=sum(z$status=="error"),
      n_timed=length(t),n_peak=length(rss),source_seconds=sum(t),new_seconds=if (z$reused[1]) 0 else sum(t),
      max_peak_mb=if (length(rss)) max(rss) else NA_real_)
  }
  list(health=health,status=do.call(rbind,rows),convergence=do.call(rbind,codes),cost=do.call(rbind,cost))
}

# For each measure the two pairs retain their own evaluable rows. Common
# changes use their intersection, with a positive control for ratios.
dc_diagnostics <- function(s,grid=dc_grid,rules=km_rules) {
  out <- exclusions <- counts <- list()
  for (i in seq_len(nrow(grid))) {
    g <- grid[i,]; arms <- dc_arms(g)
    x <- s[dc_select(s,g) & s$variant %in% arms,]
    x <- x[order(x$dataset_id,method="radix"),]
    p <- x[x$variant==arms["control"],c("dataset_id","base_id")]
    st <- x[x$record_present,]
    raw <- lapply(arms,function(v) dc_order(x[x$variant==v,],x$dataset_id[x$variant==v],p$dataset_id))
    for (k in dc_values) {
      is_r <- k %in% dc_r
      use_ratio <- !is_r && k!="ref_contrast"
      values <- lapply(raw,function(d) ifelse(d$truth_valid & d$status=="ok" & is.finite(d[[k]]),d[[k]],NA_real_))
      emit <- function(scope,contrast,v,frequency="") {
        stopifnot(length(v)==nrow(p),all(is.na(v) | is.finite(v)))
        key <- paste("d1","table","ol1c",g$rate_set,g$effect,g$frame_group,g$comparison,k,scope,contrast,sep="|")
        cell <- km_cell(p$base_id,v,key,rules)
        positive <- switch(frequency,overshoot=v>1,tail=v>=1.5,NULL)
        num <- if (length(positive) || nzchar(frequency)) sum(positive,na.rm=TRUE) else NA_integer_
        den <- if (nzchar(frequency)) sum(is.finite(v)) else NA_integer_
        share <- if (nzchar(frequency) && cell$n_base>=rules$min_base_statistic) num/den else NA_real_
        data.frame(g,measure=k,scope=scope,contrast=contrast,n_planned=nrow(p),cell,seed=km_seed(key),
                   frequency=frequency,n_event=num,n_finite=den,share=share)
      }
      local_cells <- list()
      save_cell <- function(...) {
        local_cells[[length(local_cells)+1L]] <<- emit(...)
        invisible(NULL)
      }
      pair <- function(v,ratio=FALSE) {
        z <- km_pair(st,arms[[v]],arms[["control"]],k,if (ratio) "rmse_gain" else "difference",planned=p)
        z <- dc_order(z,z$dataset_id,p$dataset_id)
        exclusions[[length(exclusions)+1L]] <<- data.frame(g,measure=k,variant=arms[[v]],
          statistic=if (ratio) "ratio" else "difference",n_planned=nrow(p),n_evaluable=sum(z$evaluable),dc_exclusions(z))
        if (ratio) ifelse(z$evaluable,z$value_a/z$value_b,NA_real_) else z$paired
      }
      delta <- list(b=pair("b"),c=pair("c"))
      common <- is.finite(delta$b) & is.finite(delta$c)
      for (scope in c("own","common")) {
        keep <- if (scope=="own") rep(TRUE,nrow(p)) else common
        for (v in names(values)) {
          value <- ifelse(keep,values[[v]],NA_real_)
          save_cell(scope,v,value,if (is_r) "overshoot" else "")
          if (is_r) save_cell(scope,paste0(v,"_excess"),pmax(value-1,0))
        }
        for (v in c("b","c")) save_cell(scope,paste0(v,"_minus_control"),ifelse(keep,delta[[v]],NA_real_))
      }
      save_cell("common","c_minus_b",ifelse(common,values$c-values$b,NA_real_))
      if (use_ratio) {
        ratios <- list(b=pair("b",TRUE),c=pair("c",TRUE))
        common_ratio <- is.finite(ratios$b) & is.finite(ratios$c)
        for (scope in c("own","common")) for (v in c("b","c")) {
          rval <- ratios[[v]]
          if (scope=="common") rval[!common_ratio] <- NA_real_
          save_cell(scope,paste0(v,"_over_control"),rval,if (k=="rmse_d0") "tail" else "")
        }
        save_cell("common","change_in_ratio",ifelse(common_ratio,ratios$c-ratios$b,NA_real_))
      }
      out[[length(out)+1L]] <- do.call(rbind,local_cells)
      counts[[length(counts)+1L]] <- data.frame(g,measure=k,n_planned=nrow(p),
        n_control=sum(is.finite(values$control)),n_b=sum(is.finite(values$b)),n_c=sum(is.finite(values$c)),
        n_pair_b=sum(is.finite(delta$b)),n_pair_c=sum(is.finite(delta$c)),n_common=sum(common),
        n_ratio_b=if (use_ratio) sum(is.finite(ratios$b)) else NA_integer_,
        n_ratio_c=if (use_ratio) sum(is.finite(ratios$c)) else NA_integer_,
        n_common_ratio=if (use_ratio) sum(common_ratio) else NA_integer_)
    }
  }
  cells <- do.call(rbind,out)
  stopifnot(!anyDuplicated(cells$key),all(is.na(cells$median)==(cells$n_base<rules$min_base_statistic)))
  list(diagnostics=cells,diagnostic_counts=do.call(rbind,counts),diagnostic_exclusions=do.call(rbind,exclusions))
}
