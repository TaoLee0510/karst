// Isolated N5 conditional work on unit-weight T10 only.
// Hold all physical coordinates except a single g fixed. No TMB state changes.
#include <algorithm>
#include <cmath>
#include <vector>
#include <array>
#include <thread>
#include <exception>
#include <stdexcept>
#include <limits>
#include <utility>
#define R_NO_REMAP
#include <R.h>
#include <Rinternals.h>
namespace {
using std::vector;
constexpr double ni=-std::numeric_limits<double>::infinity();
double sq(double x){return x*x;}
double plus(double a,double b){
  if(a<b)std::swap(a,b);
  return std::isfinite(a)?a+std::log1p(std::exp(b-a)):a;
}
double logn(double x,double s){return -.5*sq(x/s)-std::log(s)-.91893853320467274178;}
double lp(double a,double b,double t){
  double h=std::hypot((a-b)*t,1.e-6);
  return .5*(a+b)*t+.5*h+std::log(t)+std::log(-std::expm1(-h)/h);
}
struct Env{
  int n,d,m,k,E,nc,nq;
  const double *s,*self,*y,*from,*to,*edge,*design,*fed,*add,*wt,*offset;
  double dt,hist;
  Env(SEXP cfg,int dim):d(dim){
    if(TYPEOF(cfg)!=VECSXP||Rf_length(cfg)!=16)Rf_error("bad config");
    auto ptr=[&](int j){if(!Rf_isReal(VECTOR_ELT(cfg,j)))Rf_error("bad type");return REAL(VECTOR_ELT(cfg,j));};
    auto len=[&](int j){return Rf_length(VECTOR_ELT(cfg,j));};
    s=ptr(0);y=ptr(2);self=ptr(3);from=ptr(6);to=ptr(7);edge=ptr(8);design=ptr(10);
    fed=ptr(11);add=ptr(12);wt=ptr(13);offset=ptr(14);
    n=len(1);E=len(6);m=int(s[2]);k=int(s[3]);dt=s[4];hist=s[5];nc=len(9);nq=len(12);
    if(n<1||len(0)!=13||len(3)!=n||len(2)!=n||len(10)!=n*nc||d!=2*n+nc+int(s[1])||
       len(7)!=E||len(8)!=E||len(11)!=n||len(14)!=n||len(13)!=nq||len(15)!=n)
      Rf_error("unexpected artificial graph");
    for(int i=0;i<n;i++)if(ptr(15)[i]!=1)Rf_error("weight");
    for(int b=0;b<E;b++)if(from[b]<0||to[b]<0||from[b]>=n||to[b]>=n||from[b]==to[b])Rf_error("edge");
  }
};
struct Link{int b,i,p;double base;};
struct Cond{
  const Env &a;
  const double *x,*g;
  int j,eval=0;
  double trend=0,sd,wide,level,rest=ni,unaffected=0;
  vector<int> affected;
  vector<double> net,base,bal,cc,bb,iv,nw;
  vector<Link> links;
  Cond(const Env &A,const double* X,const double* Z,int J):
    a(A),x(X),g(x+a.n),j(J),net(a.n),base(a.n),bal(a.n,ni),cc(a.n),bb(a.n){
    if(j<0||j>=a.n)throw std::runtime_error("invalid conditional index");
    sd=std::exp(Z[2]);wide=std::hypot(sd,.35);
    level=a.s[1]?x[a.d-1]:a.s[12];
    for(int u=0;u<a.nc;u++)trend+=x[2*a.n+u]*a.design[j+u*a.n];
    vector<int> hit(a.n);hit[j]=1;
    for(int i=0;i<a.n;i++){
      net[i]=i==j?0:a.self[i]*std::exp(g[i]);
      base[i]=i==j?ni:x[i]+net[i]*a.dt;
    }
    for(int h=0;h<a.E;h++){
      int p=a.from[h],i=a.to[h];
      double b=std::log(2.)+a.edge[h]+x[p]+(p==j?0:g[p]);
      if(i==j||p==j){links.push_back({h,i,p,b});hit[i]=1;continue;}
      base[i]=plus(base[i],b+lp(net[i],net[p],a.dt));
      if(a.fed[i]&&p<a.m&&i>=a.m)bal[i]=plus(bal[i],b-net[p]*a.hist+lp(net[i],net[p],a.hist));
    }
    for(int i=0;i<a.n;i++)if(hit[i])affected.push_back(i);else {rest=plus(rest,base[i]);unaffected+=a.y[i];}
    if(a.k==3)for(int h=0;h<a.nq;h++){
      double v=sd*sd+a.add[h];iv.push_back(-.5/v);nw.push_back(a.wt[h]/std::sqrt(2*M_PI*v));
    }
  }
  double ll(double r){
    eval++;
    double v=trend+r;net[j]=a.self[j]*std::exp(v);
    if(!std::isfinite(net[j]))return ni;
    // Center changing logits BEFORE forming large products. For large
    // positive g_j the centered transition log integral has a finite limit.
    bool high=net[j]>100.;
    double shift=high?net[j]*a.dt:0;
    for(int i:affected){cc[i]=base[i]-shift;bb[i]=bal[i];}
    cc[j]=x[j]+(high?0:net[j]*a.dt);
    for(auto b:links){
      int i=b.i,p=b.p;
      double h=b.base+(p==j?v:0),L=lp(net[i],net[p],a.dt);
      if(high){
        int other=(p==j?i:p);
        auto centered=[&](double time){
          double gap=(net[other]-net[j])*time,z=std::hypot(gap,1.e-6);
          double correction=.5e-12/(z+std::abs(gap));
          return std::max(gap,0.)+correction+std::log(time)+std::log(-std::expm1(-z)/z);
        };
        cc[i]=plus(cc[i],h+centered(a.dt));
        if(a.fed[i]&&p<a.m&&i>=a.m)
          bb[i]=plus(bb[i],h+centered(a.hist)+(net[j]-net[p])*a.hist);
        continue;
      }
      cc[i]=plus(cc[i],h+L);
      if(a.fed[i]&&p<a.m&&i>=a.m)
        bb[i]=plus(bb[i],h-net[p]*a.hist+(a.dt==a.hist?L:lp(net[i],net[p],a.hist)));
    }
    double z=rest-shift,s= -unaffected*shift;
    for(int i:affected){
      z=plus(z,cc[i]);
      s+=a.y[i]*cc[i];
      if(a.fed[i])s-=.5*sq((x[i]-bb[i]-level-a.offset[i])/a.s[0]);
    }
    return s-a.s[6]*z;
  }
  double prior(double r,int branch){
    if(a.k==0)return logn(r,sd);
    if(a.k==1){
      double n=std::log(.95)+logn(r,sd),w=std::log(.05)+logn(r,wide);
      return branch==0?n:(branch==1?w:plus(n,w));
    }
    if(a.k==2)return logn(r,std::hypot(sd,.20));
    if(a.k==4)return -3.5*std::log1p(sq(r/sd)/6.)-std::log(sd)+std::lgamma(3.5)-std::lgamma(3.)-.5*std::log(6*M_PI);
    double tot=0;
    for(int l=0;l<a.nq;l++)tot+=nw[l]*std::exp(r*r*iv[l]);
    if(tot>1e-280)return std::log(tot);
    double logtot=ni;
    for(int l=0;l<a.nq;l++)logtot=plus(logtot,std::log(nw[l])+r*r*iv[l]);
    return logtot;
  }
};
}
extern "C" SEXP n5_cond(SEXP X,SEXP Z,SEXP cfg,SEXP index,SEXP r){
  int n=Rf_ncols(X),m=Rf_nrows(r);
  if(!Rf_isReal(X)||!Rf_isReal(Z)||!Rf_isInteger(index)||!Rf_isReal(r)||Rf_ncols(r)!=n||
      Rf_length(index)!=n||Rf_nrows(Z)!=3||Rf_ncols(Z)!=n)Rf_error("conditional inputs");
  Env env(cfg,Rf_nrows(X));
  for(int i=0;i<n;i++)if(INTEGER(index)[i]<1||INTEGER(index)[i]>env.n)Rf_error("bad index");
  SEXP out=PROTECT(Rf_allocMatrix(REALSXP,m*2,n));
  for(int i=0;i<n;i++){
    Cond c(env,REAL(X)+i*env.d,REAL(Z)+i*3,INTEGER(index)[i]-1);
    for(int l=0;l<m;l++){
      double e=REAL(r)[i*m+l],v=c.ll(e);
      REAL(out)[2*i*m+l]=v;
      REAL(out)[2*i*m+l+m]=v+c.prior(e,-1);
    }
  }
  UNPROTECT(1);return out;
}


namespace {
// Local GL8 panels. Integrate the interpolant in a Legendre basis for partial CDFs.
constexpr double xx[]={-.9602898564975363,-.7966664774136267,-.525532409916329,-.1834346424956498,
                       .1834346424956498,.525532409916329,.7966664774136267,.9602898564975363};
constexpr double ww[]={.1012285362903763,.2223810344533745,.3137066458778873,.362683783378362,
                       .362683783378362,.3137066458778873,.2223810344533745,.1012285362903763};
void leg(double t,double *p){
  p[0]=1;p[1]=t;for(int j=2;j<=8;j++)p[j]=((2*j-1)*t*p[j-1]-(j-1)*p[j-2])/j;
}
struct Basis{
  double C[8][8];
  Basis(){for(int i=0;i<8;i++){double p[9];leg(xx[i],p);
    for(int k=0;k<8;k++)C[k][i]=ww[i]*p[k]/2;}}
};
const Basis basis;
struct Panel{
  double a,b,c[8],before,mass;
  double integral(double u)const{
    if(u<=a)return before;
    if(u>=b)return before+mass;
    double t=(2*u-a-b)/(b-a),p[9];leg(t,p);
    double val=c[0]*(t+1);
    for(int k=1;k<8;k++)val+=c[k]*(p[k+1]-p[k-1]);
    return before+std::min(mass,std::max(0.,.5*(b-a)*val));
  }
};
struct Part{
  vector<Panel> tab;
  double mass=0,m1=0,m2=0,peak=ni;
  double cdf(double u)const{
    auto it=std::lower_bound(tab.begin(),tab.end(),u,[](const Panel &v,double x){return v.b<x;});
    return it==tab.end()?mass:it->integral(u);
  }
  void panel(Cond &f,int h,double a,double b,int depth,int fine){
    double mid=.5*(a+b),r=.5*(b-a),v[8],g[8],H=ni;
    for(int i=0;i<8;i++){
      double u=mid+xx[i]*r;
      v[i]=f.ll(u)+f.prior(u,h);
      g[i]=u+f.trend;
      H=std::max(H,v[i]);
    }
    double left=f.ll(a)+f.prior(a,h),right=f.ll(b)+f.prior(b,h);
    H=std::max(H,std::max(left,right));
    if(H<peak-42 && depth>0)return;
    // Rescale already accepted integrals when a larger ordinate is encountered.
    if(H>peak){
      double d=std::exp(peak-H);
      for(auto &q:tab){q.mass*=d;q.before*=d;for(double &z:q.c)z*=d;}
      mass*=d;m1*=d;m2*=d;peak=H;
    }
    if(!std::isfinite(peak))return;
    Panel q={};q.a=a;q.b=b;q.before=mass;
    for(int i=0;i<8;i++)v[i]=std::exp(v[i]-peak);
    for(int k=0;k<8;k++)for(int i=0;i<8;i++)q.c[k]+=basis.C[k][i]*v[i];
    // The last coefficients detect underresolved curvature including thin tails.
    double tol=fine>1?2e-9:2e-6;
    bool refine=std::max(std::abs(q.c[7]),std::abs(q.c[6]))>tol*std::max(1e-7,q.c[0]);
    double estL=0,estR=0;
    for(int k=0;k<8;k++){estL+=(k%2?-1:1)*(2*k+1)*q.c[k];estR+=(2*k+1)*q.c[k];}
    double endpoint=std::max(std::abs(estL-std::exp(left-peak)),std::abs(estR-std::exp(right-peak)));
    refine=refine || endpoint>tol*std::max(1e-7,q.c[0]);
    if((refine||(depth==0&&fine>1))&&depth<22){
      panel(f,h,a,mid,depth+1,fine);panel(f,h,mid,b,depth+1,fine);return;
    }
    if(refine)throw std::runtime_error("unresolved conditional panel");
    q.mass=(b-a)*q.c[0];
    if(q.mass>0){
      for(int i=0;i<8;i++){
        if(v[i]==0||f.a.k==4)continue;
        double y=std::exp(g[i]);
        m1+=r*ww[i]*v[i]*y;m2+=r*ww[i]*v[i]*y*y;
      }
      mass+=q.mass;tab.push_back(q);
    }
  }
  void make(Cond &f,int h,int fine){
    double s=f.sd;
    if(f.a.k==1&&h!=0)s=f.wide;
    if(f.a.k==2)s=std::hypot(f.sd,.2);
    if(f.a.k==3)s=std::hypot(f.sd,.35);
    double bound=(fine>1?28:21)*s;
    if(f.a.k==4)bound=std::max(bound,fine>1?120.:64.);
    vector<double> cut={-bound,0.,bound};
    auto ins=[&](double t){if(t>-bound&&t<bound)cut.push_back(t);};
    for(double m:{1.,3.,6.,9.}){ins(m*s);ins(-m*s);}
    if(f.a.k==3||f.a.k==4||(f.a.k==1&&h<0))
      for(double t=f.sd;t<bound;t*=3){ins(t);ins(-t);}
    // Extra points through the unit-rate region when it lies far from the trend.
    if(s>.035)for(double t:{-.20,-.05,0.,.05,.2})ins(t-f.trend);
    std::sort(cut.begin(),cut.end());
    cut.erase(std::unique(cut.begin(),cut.end(),[](double a,double b){return std::abs(a-b)<1e-14;}),cut.end());
    for(double x:cut)peak=std::max(peak,f.ll(x)+f.prior(x,h));
    for(size_t i=1;i<cut.size();i++)panel(f,h,cut[i-1],cut[i],0,fine);
    if(!(mass>0)||!std::isfinite(mass+m1+m2+peak))throw std::runtime_error("invalid conditional mass");
  }
};
struct Curve{
  Part u,v;
  double p=0,a,b,mu,second,tr;
  bool split;
  void make(Cond &c,double slope,double offset,int fine){
    a=slope;b=offset;tr=c.trend;split=c.a.k==1&&fine>0;
    u.make(c,split?0:-1,std::abs(fine));
    if(split){
      v.make(c,1,std::abs(fine));
      double d=u.peak+std::log(u.mass)-v.peak-std::log(v.mass);
      p=d>700?0:1/(1+std::exp(d));
    }
    double m=(1-p)*u.m1/u.mass+(split?p*v.m1/v.mass:0);
    double m2=(1-p)*u.m2/u.mass+(split?p*v.m2/v.mass:0);
    mu=a*m+b;second=a*a*m2+2*a*b*m+b*b;
  }
  double cdf(double y)const{
    if(!a)return y>=b;
    double r=(y-b)/a;
    if(r<=0)return a<0;
    double x=std::log(r)-tr;
    double F=(1-p)*u.cdf(x)/u.mass+(split?p*v.cdf(x)/v.mass:0);
    return a>0?F:1-F;
  }
};
}
extern "C" SEXP n5_rb(SEXP X, SEXP Z, SEXP cfg, SEXP j, SEXP w, SEXP slopes, SEXP shifts, SEXP fine){
  int n=Rf_ncols(X),g=Rf_ncols(w);
  if(!Rf_isReal(X)||!Rf_isReal(Z)||!Rf_isReal(w)||!Rf_isReal(slopes)||!Rf_isReal(shifts)||
    Rf_length(slopes)!=n||Rf_length(shifts)!=n||Rf_nrows(Z)!=3||Rf_ncols(Z)!=n||!Rf_isInteger(j)||!Rf_isInteger(fine))
    Rf_error("RB arguments");
  if(!Rf_isMatrix(w))g=1;
  if(n<1||g<1||Rf_length(w)!=n*g||Rf_length(j)!=1||Rf_length(fine)!=1)Rf_error("RB sizes");
  Env env(cfg,Rf_nrows(X));vector<Curve> A(n);double steps=0;
  SEXP result=PROTECT(Rf_allocVector(VECSXP,2));
  SEXP out=PROTECT(Rf_allocMatrix(REALSXP,8,g));
  SEXP each=PROTECT(Rf_allocMatrix(REALSXP,5,n));
  // Parallelize independent deterministic one-dimensional integrals only.
  // R access, allocations, random draws and weighted reductions stay on the main thread.
  const double *input=REAL(X),*sc=REAL(Z),*a=REAL(slopes),*b=REAL(shifts);
  int pos=INTEGER(j)[0]-1,order=INTEGER(fine)[0];
  int nt=n>=512?6:1;
  vector<std::exception_ptr> err(nt);vector<std::thread> threads;
  vector<int> ne(n);
  auto calc=[&](int th){
    try{
      for(int i=th;i<n;i+=nt){
        Cond c(env,input+i*env.d,sc+i*3,pos);
        A[i].make(c,a[i],b[i],order);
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
    z[0]=env.k==4?NA_REAL:A[i].mu;z[1]=env.k==4?NA_REAL:A[i].second;z[2]=1-A[i].cdf(0);z[3]=A[i].p;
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
      v[l++]=b;
    }
  }
  SET_VECTOR_ELT(result,0,out);SET_VECTOR_ELT(result,1,each);UNPROTECT(3);return result;
}

