// W20 FX3-A kumaş benzetimi (XPBD, küçük adım). kumas_sarkit.py ilk kullanımda derler: g++ -O2 -ffp-contract=off -shared -fPIC -o kumas_sim.so kumas_sim.cpp
// Konum birimi model birimi (boy = 1). Çarpışan: her karede deri köşeleri verilen üçgen ağ; kare başına en yakın nokta düzlemi.
#include <vector>
#include <cmath>
#include <unordered_map>
#include <algorithm>
#include <cstdint>
#include <cstring>
struct V3{double x,y,z;};
static inline V3 operator+(V3 a,V3 b){return{a.x+b.x,a.y+b.y,a.z+b.z};}
static inline V3 operator-(V3 a,V3 b){return{a.x-b.x,a.y-b.y,a.z-b.z};}
static inline V3 operator*(V3 a,double s){return{a.x*s,a.y*s,a.z*s};}
static inline double dot(V3 a,V3 b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static inline V3 cross(V3 a,V3 b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
static inline double len(V3 a){return std::sqrt(dot(a,a));}
static V3 yakin(V3 p,V3 a,V3 b,V3 c){ // üçgende en yakın nokta (Ericson)
  V3 ab=b-a,ac=c-a,ap=p-a; double d1=dot(ab,ap),d2=dot(ac,ap); if(d1<=0&&d2<=0)return a;
  V3 bp=p-b; double d3=dot(ab,bp),d4=dot(ac,bp); if(d3>=0&&d4<=d3)return b;
  double vc=d1*d4-d3*d2; if(vc<=0&&d1>=0&&d3<=0)return a+ab*(d1/(d1-d3));
  V3 cp=p-c; double d5=dot(ab,cp),d6=dot(ac,cp); if(d6>=0&&d5<=d6)return c;
  double vb=d5*d2-d1*d6; if(vb<=0&&d2>=0&&d6<=0)return a+ac*(d2/(d2-d6));
  double va=d3*d6-d5*d4; if(va<=0&&(d4-d3)>=0&&(d5-d6)>=0)return b+(c-b)*((d4-d3)/((d4-d3)+(d5-d6)));
  double dn=1.0/(va+vb+vc); return a+ab*(vb*dn)+ac*(vc*dn);
}
static inline int64_t anah(int x,int y,int z){return ((int64_t)(x+1024)<<40)|((int64_t)(y+1024)<<20)|(int64_t)(z+1024);}
extern "C" int kumas(int n,double*X,const double*im, int ne,const int*E,const double*L,const double*C,
  int nf,int ns,double dt, const double*KIN /*nf*n*3, im==0 olanlar okunur*/, int nv,const double*BV /*nf*nv*3*/, int nt,const int*BT,
  const double*G /*nf*3*/, double pay, double eris, double surt, double damp, double rs, const int*KOM /*n: öz çarpışma grubu (0: yok)*/,
  int nk,const double*KP /*nk*8: x0 y0 z0 x1 y1 z1 r_yan r_arka  (arkaya iten kol perdesi)*/, const double*KW /*nf*/, int*TEM){
  std::vector<V3> x(n),v(n,{0,0,0}),p(n),x0(n); for(int i=0;i<n;i++){x[i]={X[3*i],X[3*i+1],X[3*i+2]};x0[i]=x[i];}
  double h=dt/ns; const double hc=0.04; std::vector<double> lam(ne);
  // komşu (öz çarpışmada atlanır)
  std::vector<std::vector<int>> kom(n); for(int e=0;e<ne;e++){kom[E[2*e]].push_back(E[2*e+1]);kom[E[2*e+1]].push_back(E[2*e]);}
  std::vector<V3> cp(n),cn(n); std::vector<char> var(n);
  for(int f=0;f<nf;f++){
    const double*bv=BV+(size_t)f*nv*3; const double*bv1=BV+(size_t)std::min(f+1,nf-1)*nv*3;
    auto B=[&](int i){return V3{bv1[3*i],bv1[3*i+1],bv1[3*i+2]};};
    std::unordered_map<int64_t,std::vector<int>> iz; iz.reserve(nt*2);
    std::vector<V3> tn(nt), vn(nv,{0,0,0});
    for(int t=0;t<nt;t++){V3 a=B(BT[3*t]),b=B(BT[3*t+1]),c=B(BT[3*t+2]); V3 m=cross(b-a,c-a); for(int k=0;k<3;k++)vn[BT[3*t+k]]=vn[BT[3*t+k]]+m; double l=len(m); tn[t]=l>1e-14?m*(1/l):V3{0,0,0};
      double lo[3]={std::min({a.x,b.x,c.x}),std::min({a.y,b.y,c.y}),std::min({a.z,b.z,c.z})},hi[3]={std::max({a.x,b.x,c.x}),std::max({a.y,b.y,c.y}),std::max({a.z,b.z,c.z})};
      for(int i=std::floor(lo[0]/hc);i<=std::floor(hi[0]/hc);i++)for(int j=std::floor(lo[1]/hc);j<=std::floor(hi[1]/hc);j++)for(int k=std::floor(lo[2]/hc);k<=std::floor(hi[2]/hc);k++)iz[anah(i,j,k)].push_back(t);}
    int er=(int)std::ceil(eris/hc);
    for(int i=0;i<n;i++){var[i]=0; if(im[i]==0)continue; V3 q=x[i]; double en=eris; V3 ep{0,0,0},em{0,0,0};
      int a=std::floor(q.x/hc),b=std::floor(q.y/hc),c=std::floor(q.z/hc); static thread_local std::vector<int> gor; gor.clear();
      for(int da=-er;da<=er;da++)for(int db=-er;db<=er;db++)for(int dc=-er;dc<=er;dc++){auto it=iz.find(anah(a+da,b+db,c+dc)); if(it==iz.end())continue; for(int t:it->second)gor.push_back(t);}
      std::sort(gor.begin(),gor.end()); gor.erase(std::unique(gor.begin(),gor.end()),gor.end());
      for(int t:gor){V3 A=B(BT[3*t]),Bb=B(BT[3*t+1]),Cc=B(BT[3*t+2]); V3 y=yakin(q,A,Bb,Cc); double d=len(q-y);
        if(d<en-1e-9){en=d;ep=y; // yumuşak normal: köşe normallerinin barisentrik karışımı
          V3 m=cross(Bb-A,Cc-A); double S=dot(m,m); double w0=1/3.,w1=1/3.,w2=1/3.; if(S>1e-18){w0=dot(cross(Bb-y,Cc-y),m)/S;w1=dot(cross(Cc-y,A-y),m)/S;w2=1-w0-w1;}
          V3 s=vn[BT[3*t]]*w0+vn[BT[3*t+1]]*w1+vn[BT[3*t+2]]*w2; double l=len(s); em=l>1e-14?s*(1/l):tn[t];}}
      if(en<eris){var[i]=1;cp[i]=ep;cn[i]=em;} }
    // öz çarpışma çiftleri
    std::vector<std::pair<int,int>> oz; if(rs>0){std::unordered_map<int64_t,std::vector<int>> hz; double hs=rs*1.6; for(int i=0;i<n;i++)if(KOM[i])hz[anah(std::floor(x[i].x/hs),std::floor(x[i].y/hs),std::floor(x[i].z/hs))].push_back(i);
      for(int i=0;i<n;i++)if(KOM[i]&&im[i]>0){int a=std::floor(x[i].x/hs),b=std::floor(x[i].y/hs),c=std::floor(x[i].z/hs);
        for(int da=-1;da<=1;da++)for(int db=-1;db<=1;db++)for(int dc=-1;dc<=1;dc++){auto it=hz.find(anah(a+da,b+db,c+dc)); if(it==hz.end())continue; for(int j:it->second){ if(j==i||(im[j]>0&&j<i))continue; if(len(x0[i]-x0[j])<2.2*rs)continue; if(len(x[i]-x[j])>rs*1.6)continue; if(std::find(kom[i].begin(),kom[i].end(),j)!=kom[i].end())continue; oz.push_back({i,j});}}}}
    const double*K0=KIN+(size_t)f*n*3,*K1=KIN+(size_t)std::min(f+1,nf-1)*n*3; V3 g{G[3*f],G[3*f+1],G[3*f+2]}; double kw=KW?KW[f]:0;
    for(int s=0;s<ns;s++){ double u=(s+1.0)/ns;
      for(int i=0;i<n;i++){p[i]=x[i]; if(im[i]>0){v[i]=v[i]+g*h; x[i]=x[i]+v[i]*h;} else x[i]={K0[3*i]*(1-u)+K1[3*i]*u,K0[3*i+1]*(1-u)+K1[3*i+1]*u,K0[3*i+2]*(1-u)+K1[3*i+2]*u};}
      std::fill(lam.begin(),lam.end(),0.0);
      for(int it=0;it<2;it++){
      for(int e0=0;e0<ne;e0++){int e=((f+s+it)&1)?ne-1-e0:e0; int i=E[2*e],j=E[2*e+1]; double w=im[i]+im[j]; if(w==0)continue; V3 d=x[i]-x[j]; double l=len(d); if(l<1e-12)continue; double cc=C[e]; double a;
        if(cc<0){ if(l<=L[e])continue; a=0;} else a=cc/(h*h);   // C<0: yalnız gerilme
        double ct=l-L[e]; double dl=(-ct-a*lam[e])/(w+a); lam[e]+=dl; V3 q=d*(dl/l); x[i]=x[i]+q*im[i]; x[j]=x[j]-q*im[j];}
      for(auto&o:oz){int i=o.first,j=o.second; V3 d=x[i]-x[j]; double l=len(d); if(l>=rs||l<1e-9)continue; double w=im[i]+im[j]; V3 q=d*((rs-l)/l/w*0.5); x[i]=x[i]+q*im[i]; x[j]=x[j]-q*im[j];}
      for(int i=0;i<n;i++)if(var[i]&&im[i]>0){double d=dot(x[i]-cp[i],cn[i]); if(d<pay&&d>-0.12){ double k=std::min(pay-d,0.006); x[i]=x[i]+cn[i]*k; V3 m=x[i]-p[i]; V3 t=m-cn[i]*dot(m,cn[i]); x[i]=x[i]-t*surt; }}
      if(kw>0)for(int k=0;k<nk;k++){const double*q=KP+8*k; for(int i=0;i<n;i++)if(im[i]>0){ double yy=x[i].y; double ya=std::max(q[1],q[4]),yb=std::min(q[1],q[4]); if(yy>ya||yy<yb)continue; double t=(yy-q[1])/(q[4]-q[1]); double xx=q[0]+(q[3]-q[0])*t, zz=q[2]+(q[5]-q[2])*t; double dz=std::fabs(x[i].z-zz)/q[6]; if(dz>=1)continue; double uc=std::min({1.0,(ya-yy)/0.03,(yy-yb)/0.03}); double hed=xx-q[7]*std::sqrt(1-dz*dz)*uc*kw; if(x[i].x>hed&&x[i].x<xx+0.08){x[i].x-=std::min(x[i].x-hed,0.004);} }}
      }
      for(int i=0;i<n;i++)if(im[i]>0){v[i]=(x[i]-p[i])*(1/h); double l=len(v[i]); if(l>6)v[i]=v[i]*(6/l); v[i]=v[i]*(1-damp*h);}
    }
  }
  int say=0; for(int i=0;i<n;i++){X[3*i]=x[i].x;X[3*i+1]=x[i].y;X[3*i+2]=x[i].z; if(TEM){TEM[i]=var[i]&&dot(x[i]-cp[i],cn[i])<pay*0.5; say+=TEM[i]&&im[i]>0;}}
  return say;
}
