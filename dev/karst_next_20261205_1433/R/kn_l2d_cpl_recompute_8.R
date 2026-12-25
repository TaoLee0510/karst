# Independent re-computation: row sentences (r3 6.4; wording read from the stored rows, compared after). L2D_C.14.
rc_fmt <- function(x) format(signif(x, 4), trim = TRUE, scientific = FALSE)
rc_sentence <- function(form, row, wCu, wCi, medCi, loCi, hiCi, kind = NA, share_failed = NA) {
  where <- function(a, b) { w <- c(if (a) "sides without data", if (b) "sides with data"); paste(w, collapse = " and ") }
  if (row == "fail") return(NA_character_)
  if (row == "cost") { a <- wCu == "cost"; b <- wCi == "cost"
    other <- if (a && b) "(the same)" else if (a) wCi else wCu
    return(sprintf("%s costs. On these simulations uncoupling has a material price at %s. The other ratio: %s.", form, where(a, b), other)) }
  if (row == "help") { a <- wCu == "help"; b <- wCi == "help"
    other <- if (a && b) "(the same)" else if (a) wCi else wCu
    return(sprintf("%s helps at %s on these simulations. The other ratio: %s. The simulator holds no general direction, so this is a property of its landscapes.", form, where(a, b), other)) }
  if (row == "none") {
    if (wCi == "none") return(sprintf("No material difference. On accuracy U0 stays. %s is within the tolerance at sides without data and at sides with data: it could be taken for another reason at no measured cost.", form))
    return(sprintf("No material difference at sides without data: %s is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is %s [%s, %s]. On accuracy U0 stays. %s could be taken for another reason at no measured cost at sides without data.", form, rc_fmt(medCi), rc_fmt(loCi), rc_fmt(hiCi), form)) }
  if (row == "open" && identical(kind, "counts")) return("Too little to tell.")
  if (row == "open") return(sprintf("Too little to tell. Stage 4 does not fix the cost of %s within the tolerance.", form))
  NA_character_
}
