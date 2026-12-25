# P2 confirmation helpers: the frozen numeric configuration and its assertions.
# The generator and the fitter both read p2_confirm/config.json (written with full
# precision) and stop unless beta is exactly 5e-5 there and where they use it.
p2c_read_config <- function(path = file.path(run_code, "inputs", "p2c_config.json")) {
  cfg <- jsonlite::fromJSON(path, simplifyVector = TRUE)
  if (!identical(cfg$beta, 5e-5)) stop("P2 config beta is ", format(cfg$beta, digits = 17), ", not 5e-05")
  cfg
}
# the generator's configuration, with every frozen value set from the frozen file
p2c_stt_config <- function(cfg, output_dir) {
  sc <- stt_config(output_dir = output_dir)
  sc$beta <- cfg$beta; sc$t0 <- cfg$t0; sc$n_chr <- cfg$n_chr; sc$founder_cn <- cfg$founder_cn; sc$n_waves <- cfg$n_waves
  stopifnot(identical(sc$beta, 5e-5), sc$t0 == 1440, sc$n_chr == 22L, sc$founder_cn == 2L, sc$n_waves == 10L)
  stopifnot(identical(sc$scenarios$scenario[cfg$scenarios_core], cfg$scenario_names_core),
            identical(sc$scenarios$scenario[cfg$scenarios_stress], cfg$scenario_names_stress))
  sc
}
