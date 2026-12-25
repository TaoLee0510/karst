#ifndef KARST_SPARSE_JOINT_MODEL_H
#define KARST_SPARSE_JOINT_MODEL_H

// Joint count model on a sparse karyotype domain.
//
// Division dynamics are dn/dt = (diag(d) + M) n, with d_i = (2 P_ii - 1) b_i
// the net growth rate of state i and M_ji = 2 P_ij b_i the mutational flux
// from i to a one-step neighbour j. The forward model keeps exp(diag(d) t)
// exact and M to first order:
//
//   n_j(T) = exp(d_j T) n_j(0) + sum_i M_ji phi1(d_j, d_i; T) n_i(0).
//
// A state therefore depends only on itself and its neighbours, which keeps
// the Hessian of the latent variables sparse on domains of thousands of
// states. The multinomial counts at the two time points are written in their Poisson form for
// the same reason: a softmax over the domain would couple every pair of
// states. `R/forward-closed-form.R` holds the reference implementation.

// log phi1(a, b; T) = log integral_0^T exp(a (T - s) + b s) ds. The absolute
// rate difference is smoothed at zero so that the function is differentiable
// everywhere; the smoothing also keeps x >= 1e-6, where 1 - exp(-x) loses at
// most ten digits to cancellation.
template<class Type>
Type sparse_joint_log_phi1(Type a, Type b, Type dt) {
  Type gap = (a - b) * dt;
  Type x = sqrt(gap * gap + Type(1e-12));
  return Type(0.5) * (a + b) * dt + Type(0.5) * x + log(dt) + log((Type(1) - exp(-x)) / x);
}

#undef TMB_OBJECTIVE_PTR
#define TMB_OBJECTIVE_PTR obj

template<class Type>
Type sparse_joint_model(objective_function<Type>* obj) {
  DATA_VECTOR(y0);                    // counts at the first timepoint
  DATA_VECTOR(y1);                    // counts at the second timepoint
  DATA_SCALAR(dt);
  DATA_IVECTOR(edge_from);            // one-step edges inside the domain
  DATA_IVECTOR(edge_to);
  DATA_VECTOR(edge_log_prob);         // log P_ij of the single-daughter kernel
  DATA_VECTOR(log_self);              // log P_ii
  DATA_MATRIX(design);                // trend design; first column is the intercept
  DATA_IVECTOR(coef_group);           // 0 intercept, 1 dosage, 2 curvature, 3 interaction, 4 shell
  DATA_INTEGER(reference);            // state whose net rate centres theta1
  DATA_VECTOR(zeta_prior_mean);
  DATA_VECTOR(zeta_prior_sd);
  DATA_SCALAR(intercept_mean);        // log baseline birth rate
  DATA_SCALAR(intercept_sd);
  DATA_SCALAR(shell_sd);
  DATA_VECTOR(log_scale_prior_mean);  // dosage, curvature, interaction, residual
  DATA_VECTOR(log_scale_prior_sd);
  DATA_INTEGER(n_major);              // majors are the first n_major states
  DATA_INTEGER(balance);              // 1: non-major states start at mutation-selection balance
  DATA_SCALAR(history);               // time over which that balance built up
  DATA_SCALAR(balance_sd);            // log-scale spread around it
  DATA_VECTOR(balance_offset);        // zero, except to evaluate the expected information
  DATA_VECTOR(weight);                // 1: a state's counts enter the likelihood; 0: held out
  DATA_INTEGER(level_free);           // 1: the level of the balance is estimated (balance_level)
  DATA_SCALAR(level_sd);              // prior spread of its log
  DATA_IVECTOR(zeta_override);        // bp-B7: 1: zeta has its own prior (zeta_prior_mean, zeta_prior_sd) and no balance prior; 0 otherwise
  DATA_IVECTOR(residual_group);       // bp-F1: 0: the residual has the shared scale, log_scale(3); 1: the majors' own, log_scale(4)
  // W3.1 probes (scratch copy only; exploratory). With the flags 0 the code below takes the old branches.
  DATA_IVECTOR(coef_scale);           // probe K0b: entry of log_scale that is the prior scale of each coefficient (group - 1 without the option)
  DATA_INTEGER(coef_t);               // probe K0a: 1: Student-t prior on the coefficients with coef_t_on 1
  DATA_IVECTOR(coef_t_on);
  DATA_SCALAR(coef_t_df);             //            its degrees of freedom
  DATA_INTEGER(coef_t_information);   //            1 (expected information only): the t term of coefficient k is the normal N(0, scale^2 / coef_t_weight(k))
  DATA_VECTOR(coef_t_weight);
  DATA_INTEGER(balance_robust);       // probe K1b: 1: log-cosh loss on the balance residual
  DATA_SCALAR(balance_bend);          //            its bend constant, in units of the residual
  DATA_IVECTOR(zeta_pool);            // probe K1a: 1: zeta has the pooled prior N(zeta_level, pool_sd) and no other prior
  DATA_SCALAR(pool_sd);
  DATA_SCALAR(pool_mean);             //            prior of the pooled level zeta_level
  DATA_SCALAR(pool_mean_sd);

  PARAMETER_VECTOR(zeta);             // log expected count at the first timepoint
  PARAMETER_VECTOR(g);                // log birth rate
  PARAMETER_VECTOR(coef);             // trend coefficients
  PARAMETER(theta1);                  // log depth ratio, centred on the reference state
  PARAMETER_VECTOR(log_scale);
  PARAMETER(balance_level);           // log factor between the fed abundances and the balance
  PARAMETER(zeta_level);              // probe K1a: the pooled level (mapped off without the option)

  int n = y0.size();
  Type nll = 0;

  // Landscape prior: trend plus an independent residual.
  vector<Type> scale = exp(log_scale);
  for (int k = 0; k < log_scale.size(); ++k)
    nll -= dnorm(log_scale(k), log_scale_prior_mean(k), log_scale_prior_sd(k), true);
  for (int k = 0; k < coef.size(); ++k) {
    if (coef_group(k) == 0) nll -= dnorm(coef(k), intercept_mean, intercept_sd, true);
    else if (coef_group(k) == 4) nll -= dnorm(coef(k), Type(0), shell_sd, true);
    else {
      // probe K0b: the scale of coefficient k is scale(coef_scale(k)); coef_scale(k) = coef_group(k) - 1 without the option.
      Type s = scale(coef_scale(k));
      if (coef_t == 1 && coef_t_on(k) == 1) {
        // probe K0a: Student-t with scale s; in the expected information its majorising normal.
        if (coef_t_information == 1) nll -= dnorm(coef(k), Type(0), s / sqrt(coef_t_weight(k)), true);
        else {
          // log density of the Student-t written out (`dt` is the interval in this template)
          Type x = coef(k) / s;
          nll -= lgamma((coef_t_df + Type(1)) / Type(2)) - lgamma(coef_t_df / Type(2)) - Type(0.5) * log(coef_t_df * Type(M_PI)) -
            (coef_t_df + Type(1)) / Type(2) * log(Type(1) + x * x / coef_t_df) - log(s);
        }
      } else nll -= dnorm(coef(k), Type(0), s, true);
    }
  }
  vector<Type> trend = design * coef;
  // bp-F1: the residual scale of state i is scale(3 + residual_group(i)):
  // scale(3) for every state when the groups are all 0, as before; scale(4),
  // a fifth entry of log_scale with its own prior in the loop above, for the
  // states of group 1.
  for (int i = 0; i < n; ++i) {
    int residual_scale = 3 + residual_group(i);
    if (residual_scale < 3 || residual_scale >= log_scale.size())
      Rf_error("sparse_joint: residual_group names a residual scale that log_scale does not hold.");
    nll -= dnorm(g(i), trend(i), scale(residual_scale), true);
  }

  // Dynamics, in log space.
  vector<Type> net(n);
  for (int i = 0; i < n; ++i) net(i) = (Type(2) * exp(log_self(i)) - Type(1)) * exp(g(i));

  // Initial abundances. Free by default. With `balance`, a non-major state
  // starts at what the majors next to it would have fed it over `history`,
  // had each major grown at its present rate throughout:
  //
  //   n_j(0) = sum_p M_jp exp(-d_p h) phi1(d_j, d_p; h) n_p(0),
  //
  // which tends to M_jp n_p(0) / (d_p - d_j) for a long history and a less
  // fit neighbour. Its count at the first time point then informs its fitness.
  // `balance_offset` shifts the residual of that prior. It is zero in a fit.
  // Set to the residual at the mode, it leaves the Gauss-Newton part of the
  // prior's curvature, which is positive semi-definite, as replacing counts
  // by their expectations does for the likelihood.
  vector<Type> balance_residual(n);
  balance_residual.setZero();
  if (balance == 1) {
    // The level of the balance: with `level_free`, all fed states share one
    // log factor over what the majors would have fed them, so that only the
    // differences between them inform fitness. The size of the whole cloud
    // also depends on the missegregation rate and on how long and how
    // steadily the population has grown, which the counts do not tell apart
    // from fitness.
    if (level_free == 1) nll -= dnorm(balance_level, Type(0), level_sd, true);
    vector<Type> log_start(n);
    vector<int> fed(n);
    fed.setZero();
    for (int e = 0; e < edge_from.size(); ++e) {
      int p = edge_from(e), j = edge_to(e);
      if (p >= n_major || j < n_major) continue;
      Type term = log(Type(2)) + edge_log_prob(e) + g(p) + zeta(p) - net(p) * history +
        sparse_joint_log_phi1(net(j), net(p), history);
      log_start(j) = fed(j) ? logspace_add(log_start(j), term) : term;
      fed(j) = 1;
    }
    // bp-B7: a fed state with zeta_override 1 takes the other branch: the
    // prior N(zeta_prior_mean, zeta_prior_sd) in place of the balance prior
    // (its balance_residual stays 0). With all flags 0 the code is as before.
    int n_pool = 0;
    for (int i = 0; i < n; ++i) {
      if (zeta_pool(i) == 1) {
        // probe K1a: the pooled prior, in place of the prior of the state's kind and of the balance prior.
        nll -= dnorm(zeta(i), zeta_level, pool_sd, true);
        n_pool += 1;
      } else if (fed(i) && zeta_override(i) == 0) {
        balance_residual(i) = zeta(i) - log_start(i) - balance_level;
        Type r = balance_residual(i) - balance_offset(i);
        if (balance_robust == 1) {
          // probe K1b: (c^2 / b^2) log cosh(r / c): curvature 1 / b^2 at zero, slope c / b^2 in the tails.
          Type x = r / balance_bend;
          nll += (balance_bend * balance_bend / (balance_sd * balance_sd)) * (logspace_add(x, -x) - log(Type(2)));
        } else nll -= dnorm(r, Type(0), balance_sd, true);
      } else {
        nll -= dnorm(zeta(i), zeta_prior_mean(i), zeta_prior_sd(i), true);
      }
    }
    if (n_pool > 0) nll -= dnorm(zeta_level, pool_mean, pool_mean_sd, true);
  } else {
    for (int i = 0; i < n; ++i) nll -= dnorm(zeta(i), zeta_prior_mean(i), zeta_prior_sd(i), true);
  }

  vector<Type> log_n1(n);
  for (int i = 0; i < n; ++i) log_n1(i) = zeta(i) + net(i) * dt;
  for (int e = 0; e < edge_from.size(); ++e) {
    int i = edge_from(e), j = edge_to(e);
    Type term = log(Type(2)) + edge_log_prob(e) + g(i) + zeta(i) +
      sparse_joint_log_phi1(net(j), net(i), dt);
    log_n1(j) = logspace_add(log_n1(j), term);
  }

  // Counts. theta1 absorbs the depth ratio and the common growth factor.
  Type centre = net(reference) * dt;
  vector<Type> log_intensity1 = log_n1 - centre + theta1;
  for (int i = 0; i < n; ++i) {
    if (weight(i) == Type(0)) continue;
    nll -= weight(i) * dpois(y0(i), exp(zeta(i)), true);
    nll -= weight(i) * dpois(y1(i), exp(log_intensity1(i)), true);
  }

  REPORT(net);
  REPORT(log_intensity1);
  REPORT(trend);
  REPORT(balance_residual);
  return nll;
}

#undef TMB_OBJECTIVE_PTR
#define TMB_OBJECTIVE_PTR this

#endif
