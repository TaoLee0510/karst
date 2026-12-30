process_primary_endpoints <- data.frame(
  endpoint = c("QE1", "QE2", "QE3", "QE4"),
  experiment = c("X1 and X3", "X5_flat, X6 and X7", "X1, X3 and X4", "X2"),
  outcome = c("Spearman rank correlation and one-step direction on the common node set",
              "Share of evaluable one-step effects whose 95% interval excludes zero",
              "Forecast log probability per cell minus persistence at each target",
              "Paired difference from random sampling in QE1 and QE3"),
  reference = c("Intrinsic birth minus death per karyotype", "Zero causal karyotype effect",
                "The same tissue and target under persistence", "Random-sampling arm on the same tissue"),
  contrast = c("Each Karst mode against alfak-dev and alfak-main",
               "Each method, differences paired by tissue",
               "Each Karst mode against alfak-dev and alfak-main; X4 negative control",
               "Central, peripheral and four-compass arms, each against random sampling"),
  inference = c("Paired tissue bootstrap", "Tissue bootstrap, Karst joint draws and alfak bootstraps",
                "Paired tissue bootstrap", "Paired tissue bootstrap"),
  multiplicity = rep("Holm within endpoint", 4L),
  stringsAsFactors = FALSE
)
