#include <math.h>
void bake(const float*uv,const float*at,int na,const int*T,int nt,int ts,float*out,unsigned char*m){
 for(int k=0;k<nt;k++){const int*t=T+3*k;float x[3],y[3];for(int q=0;q<3;q++){x[q]=uv[2*t[q]]*ts;y[q]=uv[2*t[q]+1]*ts;}
  float D=(y[1]-y[2])*(x[0]-x[2])+(x[2]-x[1])*(y[0]-y[2]);if(fabsf(D)<1e-9f)continue;
  int x0=floorf(fminf(fminf(x[0],x[1]),x[2]))-1,x1=ceilf(fmaxf(fmaxf(x[0],x[1]),x[2]))+1,y0=floorf(fminf(fminf(y[0],y[1]),y[2]))-1,y1=ceilf(fmaxf(fmaxf(y[0],y[1]),y[2]))+1;
  for(int j=y0;j<=y1;j++)for(int i=x0;i<=x1;i++){if(i<0||j<0||i>=ts||j>=ts)continue;float gx=i+.5f-x[2],gy=j+.5f-y[2];float a=((y[1]-y[2])*gx+(x[2]-x[1])*gy)/D,b=((y[2]-y[0])*gx+(x[0]-x[2])*gy)/D,c=1-a-b;
   float e=.5f/ (fabsf(D)>1?1:1);(void)e;if(a<-.001f||b<-.001f||c<-.001f)continue;long o=(long)j*ts+i;m[o]=255;for(int q=0;q<na;q++)out[o*na+q]=a*at[t[0]*na+q]+b*at[t[1]*na+q]+c*at[t[2]*na+q];}
 }}
