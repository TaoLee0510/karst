// Conditional assignment moments after recombining strata, artificial B1 only.
#include <vector>
#include <cmath>
#include <cstdint>
#include <algorithm>
#define R_NO_REMAP
#include <R.h>
#include <Rinternals.h>
extern "C" SEXP n7_label(SEXP r, SEXP w, SEXP y) {
 const int d=Rf_nrows(r), n=Rf_ncols(r);
 if((d!=12 && d!=32)||n!=Rf_length(w)||n!=Rf_length(y)) Rf_error("N7 input shape");
 const bool full=d==12;
 const int nrow=full ? (1<<d) : (1+d+d*(d-1)/2+d+1+1);
 std::vector<uint64_t> lab;
 if(full){for(int k=0;k<nrow;k++) lab.push_back(k);}
 else {
   lab.push_back(0);
   for(int i=0;i<d;i++) lab.push_back(1ULL<<i);
   for(int i=0;i<d;i++) for(int j=0;j<i;j++) lab.push_back((1ULL<<i)|(1ULL<<j));
   for(int i=0;i<d;i++) lab.push_back((1ULL<<i)|(1ULL<<((i+1)%d))|(1ULL<<((i+2)%d)));
   lab.push_back((1ULL<<d)-1);lab.push_back((1ULL<<d));
 }
 if(lab.size()!=(size_t)nrow)Rf_error("N7 partition");
 SEXP z=PROTECT(Rf_allocMatrix(REALSXP,nrow,5));double *a=REAL(z);
 std::fill(a,a+5*nrow,0.0);
 for(int i=0;i<nrow;i++)a[i]=(double)lab[i];
 std::vector<double> v(nrow);
 for(int l=0;l<n;l++){
   double *p=REAL(r)+d*l;
   double wt=REAL(w)[l];int chosen=full?(int)REAL(y)[l]:nrow-1;
   v[0]=1;
   if(full){
     for(int j=0;j<d;j++){
       const int width=1<<j;
       for(int k=0;k<width;k++){v[k+width]=v[k]*p[j];v[k]*=1-p[j];}
     }
   }else{
     long double sum=0;
     for(int k=0;k<nrow-1;k++){
       const uint64_t code=lab[k];double val=1;
       if((double)code==REAL(y)[l])chosen=k;
       for(int j=0;j<d;j++)val*=((code>>j)&1) ? p[j] : (1-p[j]);
       v[k]=val;sum+=val;
     }
     if(sum>1.0L+1e-10L)Rf_error("N7 overlapping label classes");
     v[nrow-1]=std::max(0.,(double)(1.0L-sum));
   }
   if(chosen<0 || chosen>=nrow)Rf_error("N7 label code");
   for(int k=0;k<nrow;k++){
     double x=wt*v[k];a[nrow+k]+=x;a[2*nrow+k]+=x*x;
   }
   a[3*nrow+chosen]+=wt;a[4*nrow+chosen]+=wt*wt;
 }
 UNPROTECT(1);return z;
}
