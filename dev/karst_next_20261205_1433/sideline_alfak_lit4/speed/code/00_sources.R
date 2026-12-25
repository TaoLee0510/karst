# The unpatched simulator source (alfakR 4ad82b0 + extensions.patch), as sim_api.R builds it, into speed/src.
S <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"; D <- file.path(S, "sideline_alfak_lit4/speed")
Sys.setenv(ROUND_HOME = file.path(S, "landscape/code")); source(file.path(S, "landscape/code/sim/sim_api.R"))
s <- rv_sim_sources(work_dir = file.path(tempdir(), "a"))
file.copy(s$abm_alfak, file.path(D, "src/abm_alfak_base.cpp"), overwrite = TRUE)
file.copy(s$header, file.path(D, "src/landscape.h"), overwrite = TRUE)
print(tools::md5sum(file.path(D, "src", c("abm_alfak_base.cpp", "landscape.h"))))
