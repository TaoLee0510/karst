// Local artificial R1 unit-weight levels. Inputs are prepared and checked in R.
// Evaluate the depth-integrated target on original physical coordinates only.
#include <cmath>
#include <vector>
#include <algorithm>
#define R_NO_REMAP
#include <R.h>
#include <Rinternals.h>

namespace {
double addlog(double a,double b) {
    if (a<b) std::swap(a,b);
    if (!std::isfinite(a)) return a;
    return a+std::log1p(std::exp(b-a));
}
double logphi(double a,double b,double t){
    double gap=(a-b)*t;
    double v=std::hypot(gap,1.e-6);
    return (.5*a+.5*b)*t+.5*v+std::log(t)+std::log(-std::expm1(-v)/v);
}
double normal(double x,double sd){
    double e=x/sd;
    return -.91893853320467274178-std::log(sd)-.5*e*e;
}
}
extern "C" SEXP n4_level(SEXP X, SEXP Z, SEXP cfg) {
    if (!Rf_isReal(X)||!Rf_isReal(Z)||Rf_ncols(X)!=Rf_ncols(Z)||Rf_nrows(Z)!=3||
        TYPEOF(cfg)!=VECSXP||Rf_length(cfg)!=16)Rf_error("bad N4 arrays");
    for(int j=0;j<16;++j)if(!Rf_isReal(VECTOR_ELT(cfg,j)))Rf_error("type");
    auto get=[&](int j){return REAL(VECTOR_ELT(cfg,j));};
    auto len=[&](int j){return Rf_length(VECTOR_ELT(cfg,j));};
    if(len(0)!=13) Rf_error("settings");
    const double *s=get(0);
    int n=len(1), nc=len(9), edges=len(6), d=Rf_nrows(X), N=Rf_ncols(X);
    const int level=int(s[1]),maj=int(s[2]), kind=int(s[3]), nq=len(12);
    if(n<=0||nc<=0||len(2)!=n||len(3)!=n||len(4)!=n||len(5)!=n||
       len(7)!=edges||len(8)!=edges||len(10)!=n*nc||len(11)!=n||len(13)!=nq||
       len(14)!=n||len(15)!=n||d!=n*2+nc+level||(kind==3&&!nq))Rf_error("settings dimensions");
    const double *y0=get(1), *y1=get(2), *self=get(3), *em=get(4), *es=get(5);
    const double *from=get(6), *to=get(7), *logprob=get(8), *grp=get(9), *design=get(10);
    const double *fed=get(11), *extra=get(12), *w=get(13), *offset=get(14), *weight=get(15);
    const double dt=s[4],hist=s[5],Y=s[6],H=s[7], lm=std::log(.01);
    const double logT=std::lgamma(3.5)-std::lgamma(3.)-.5*std::log(6*M_PI);
    std::vector<double> net(n),counts(n),bal(n),r(n),inv(nq),a(nq);
    for(int i=0;i<edges;i++)if(from[i]<0||to[i]<0||from[i]>=n||to[i]>=n)Rf_error("edge");
    for(int i=0;i<n;++i)if(weight[i]!=1.)Rf_error("nonunit");
    SEXP ans=PROTECT(Rf_allocVector(REALSXP,N));
    for(int j=0;j<N;++j){
        const double *eta=REAL(X)+j*d, *g=eta+n, *beta=g+n, *z=REAL(Z)+3*j;
        const double lev=level?beta[nc]:s[12];
        double sc[5]={s[8],std::exp(z[0]),std::exp(z[1]),.01,s[10]};
        double sig=std::exp(z[2]), wide=std::hypot(sig,.35);
        double value=H+normal(0.,1.5);
        for(int k=0;k<3;++k)value+=normal(z[k]-lm,1.5);
        if(level)value+=normal(lev,s[9]);
        std::fill(r.begin(),r.end(),0.);
        for(int k=0;k<nc;++k){
            int h=int(grp[k]);if(h<0||h>4)Rf_error("group");
            value+=normal(beta[k]-(h==0?s[11]:0.),sc[h]);
            for(int i=0;i<n;++i)r[i]+=design[i+n*k]*beta[k];
        }
        if(kind==3)for(int k=0;k<nq;++k){
            double v=sig*sig+extra[k];inv[k]=.5/v;a[k]=w[k]/std::sqrt(2*M_PI*v);
        }
        for(int i=0;i<n;++i){
            r[i]=g[i]-r[i];
            double u=r[i],u2=u*u;
            if(kind==0)value+=normal(u,sig);
            if(kind==1)value+=addlog(std::log(.95)+normal(u,sig),std::log(.05)+normal(u,wide));
            if(kind==2)value+=normal(u,std::hypot(sig,.2));
            if(kind==3){
                double sum=0.;
                for(int k=0;k<nq;++k)sum+=a[k]*std::exp(-u2*inv[k]);
                if(sum>1.e-290)value+=std::log(sum);
                else{
                    double lg=R_NegInf;
                    for(int k=0;k<nq;++k)lg=addlog(lg,std::log(a[k])-u2*inv[k]);
                    value+=lg;
                }
            }
            if(kind==4)value+=logT-z[2]-3.5*std::log1p(u2/(6*sig*sig));
            net[i]=self[i]*std::exp(g[i]);
            counts[i]=eta[i]+net[i]*dt;
            bal[i]=R_NegInf;
            value+=y0[i]*eta[i]-std::exp(eta[i]);
        }
        for(int k=0;k<edges;k++){
            int p=int(from[k]),i=int(to[k]);
            double b=std::log(2.)+logprob[k]+g[p]+eta[p];
            counts[i]=addlog(counts[i],b+logphi(net[i],net[p],dt));
            if(fed[i]&&p<maj&&i>=maj)
                bal[i]=addlog(bal[i],b-net[p]*hist+logphi(net[i],net[p],hist));
        }
        double high=*std::max_element(counts.begin(),counts.end()), total=0.;
        for(int i=0;i<n;++i){
            value+=fed[i]?normal(eta[i]-bal[i]-lev-offset[i],s[0]):normal(eta[i]-em[i],es[i]);
            total+=std::exp(counts[i]-high);
            value+=y1[i]*(counts[i]-high);
        }
        REAL(ans)[j]=value-Y*std::log(total);
    }
    UNPROTECT(1);
    return ans;
}
