# N11 dense process only, sourced once after the inherited definitions.
# Scaling preserves ESS and avoids underflow in squares of tiny columns.
# A column with no represented positive mass keeps the original zero ESS.
d11_ess_original <- d4_ess
d11_ess <- function(w) {
  if(!length(w))return(0)
  high <- max(w)
  if(high>0 && high<1e-120)w <- w/high
  d11_ess_original(w)
}
d4_ess <- d11_ess
