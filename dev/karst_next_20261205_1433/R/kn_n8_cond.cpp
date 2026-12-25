// Preserve the original N5 API and quadrature. Restrict the conditional law only for n8_rb.
#include "kn_n5_cond.cpp"
extern "C" SEXP n8_rb(SEXP X, SEXP Z, SEXP cfg, SEXP j, SEXP w, SEXP slopes, SEXP shifts, SEXP fine, SEXP allow, SEXP at){
  int n=Rf_ncols(X),g=Rf_ncols(w);
  if(!Rf_isReal(X)||!Rf_isReal(Z)||!Rf_isReal(w)||!Rf_isReal(slopes)||!Rf_isReal(shifts)||
    Rf_length(slopes)!=n||Rf_length(shifts)!=n||Rf_nrows(Z)!=3||Rf_ncols(Z)!=n||!Rf_isInteger(j)||!Rf_isInteger(fine))
    Rf_error("RB arguments");
  if(!Rf_isMatrix(w))g=1;
  if(n<1||g<1||Rf_length(w)!=n*g||Rf_length(j)!=1||Rf_length(fine)!=1)Rf_error("RB sizes");
  if(!Rf_isInteger(allow)||Rf_length(allow)!=n||!Rf_isReal(at))Rf_error("N8 CDF input");
  const int *policy=INTEGER(allow);
  int m=Rf_length(at);
  for(int i=0;i<n;++i)if(policy[i]<0||policy[i]>2)Rf_error("label restriction");
  Env env(cfg,Rf_nrows(X));vector<Curve> A(n);double steps=0;
  SEXP result=PROTECT(Rf_allocVector(VECSXP,5));
  SEXP out=PROTECT(Rf_allocMatrix(REALSXP,8,g));
  SEXP each=PROTECT(Rf_allocMatrix(REALSXP,5,n));
  // Parallelize independent deterministic one-dimensional integrals only.
  // R access, allocations, random draws and weighted reductions stay on the main thread.
  const double *input=REAL(X),*sc=REAL(Z),*a=REAL(slopes),*b=REAL(shifts);
  int pos=INTEGER(j)[0]-1,order=INTEGER(fine)[0];
  SEXP curve=PROTECT(Rf_allocMatrix(REALSXP,n,m));
  SEXP tail=PROTECT(Rf_allocMatrix(REALSXP,n,2));
  SEXP bygroup=PROTECT(Rf_allocMatrix(REALSXP,n,2));
  std::fill(REAL(bygroup),REAL(bygroup)+2*n,NA_REAL);
  int nt=n>=512?2:1;
  vector<std::exception_ptr> err(nt);vector<std::thread> threads;
  vector<int> ne(n);
  auto calc=[&](int th){
    try{
      for(int i=th;i<n;i+=nt){
        Cond c(env,input+i*env.d,sc+i*3,pos);
        if(policy[i]==2)A[i].make(c,a[i],b[i],order);
        else {
          Curve &h=A[i];h.a=a[i];h.b=b[i];h.tr=c.trend;h.split=false;h.p=0;
          h.u.make(c,policy[i],std::abs(order));
          h.mu=h.a*h.u.m1/h.u.mass+h.b;
          h.second=(h.a*h.a*h.u.m2+2*h.a*h.b*h.u.m1)/h.u.mass+h.b*h.b;
        }
        ne[i]=c.eval;
      }
    }catch(...){err[th]=std::current_exception();}
  };
  for(int l=1;l<nt;l++)threads.emplace_back(calc,l);
  calc(0);
  for(auto &th:threads)th.join();
  for(int l=0;l<nt;l++)if(err[l]){
    try{std::rethrow_exception(err[l]);}catch(const std::exception &ex){Rf_error("conditional integration failed: %s",ex.what());}
  }
  for(int i=0;i<n;i++){
    double *z=REAL(each)+5*i;
    z[0]=env.k==4?NA_REAL:A[i].mu;z[1]=env.k==4?NA_REAL:A[i].second;z[2]=1-A[i].cdf(0);z[3]=policy[i]==1 ? 1 : A[i].p;
    for(int j=0;j<m;++j)REAL(curve)[j*n+i]=A[i].cdf(REAL(at)[j]);
    z[4]=A[i].u.peak+std::log(A[i].u.mass);
    if(A[i].split)z[4]=plus(z[4],A[i].v.peak+std::log(A[i].v.mass));
    steps+=ne[i];
  }
  for(int k=0;k<g;k++){
    const double *weights=REAL(w)+k*n;
    double *v=REAL(out)+8*k;
    std::fill(v,v+8,0.);
    vector<int> active;
    double total=0;
    for(int i=0;i<n;i++)if(weights[i]>0){
      double wi=weights[i];active.push_back(i);total+=wi;
      const double *z=REAL(each)+5*i;
      v[0]+=wi*z[0];v[1]+=wi*z[1];v[2]+=wi*z[2];v[6]+=wi*z[3];
    }
    if(std::abs(total-1)>1e-7)Rf_error("weights");
    v[1]-=v[0]*v[0];v[7]=steps;
    if(env.k==4)v[0]=v[1]=NA_REAL;
    auto cdf=[&](double y){double F=0;for(int i:active)F+=weights[i]*A[i].cdf(y);return F;};
    int l=3;
    for(double pr:{.025,.5,.975}){
      double a=-1,b=1;
      for(int t=0;t<35&&cdf(a)>=pr;t++)a*=2;
      for(int t=0;t<35&&cdf(b)<pr;t++)b*=2;
      if(cdf(a)>=pr||cdf(b)<pr)Rf_error("quantile bracket");
      for(int t=0;t<46;t++){double x=(a+b)*.5;if(cdf(x)<pr)a=x;else b=x;}
      if(l==3||l==5)for(int i=0;i<n;i++){
        int idx=i+(l==5?n:0);
        if(k==g-1||weights[i]>0){
          double p=A[i].cdf(b);
          p=std::max(0.,std::min(1.,l==3?p:1-p));
          if(k==g-1)REAL(tail)[idx]=p;
          else if(ISNA(REAL(bygroup)[idx]))REAL(bygroup)[idx]=p;
        }
      }
      v[l++]=b;
    }
  }
  SET_VECTOR_ELT(result,0,out);SET_VECTOR_ELT(result,1,each);SET_VECTOR_ELT(result,2,curve);
  SET_VECTOR_ELT(result,3,tail);SET_VECTOR_ELT(result,4,bygroup);
  UNPROTECT(6);return result;
}
