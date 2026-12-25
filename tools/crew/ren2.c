#include <math.h>
#include <string.h>
/* trójkąty z teksturą, gładkimi normalnymi i mapą normalnych */
void draw(const float*P,const float*Nn,const float*UV,const float*Tg,const int*T,int nt,const unsigned char*tx,const unsigned char*nm,int ts,const float*cam,float f,int w,int h,float*img,float*zb,float spec,float bs){
 float sun[3]={.38f,.74f,.55f};float sl=sqrtf(sun[0]*sun[0]+sun[1]*sun[1]+sun[2]*sun[2]);for(int i=0;i<3;i++)sun[i]/=sl;
 for(int k=0;k<nt;k++){const int*t=T+3*k;float sx[3],sy[3],z[3];int bad=0;
  for(int q=0;q<3;q++){float d[3];for(int a=0;a<3;a++)d[a]=P[3*t[q]+a]-cam[a];float r[3];for(int a=0;a<3;a++)r[a]=d[0]*cam[3+3*a]+d[1]*cam[4+3*a]+d[2]*cam[5+3*a];
   if(r[2]<.05f){bad=1;break;}z[q]=1/r[2];sx[q]=w*.5f+f*r[0]/r[2];sy[q]=h*.5f-f*r[1]/r[2];}
  if(bad)continue;float D=(sy[1]-sy[2])*(sx[0]-sx[2])+(sx[2]-sx[1])*(sy[0]-sy[2]);if(fabsf(D)<1e-6f)continue;
  int x0=fmaxf(0,floorf(fminf(fminf(sx[0],sx[1]),sx[2]))),x1=fminf(w-1,ceilf(fmaxf(fmaxf(sx[0],sx[1]),sx[2]))),y0=fmaxf(0,floorf(fminf(fminf(sy[0],sy[1]),sy[2]))),y1=fminf(h-1,ceilf(fmaxf(fmaxf(sy[0],sy[1]),sy[2])));
  for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float gx=x+.5f-sx[2],gy=y+.5f-sy[2];float l[3];l[0]=((sy[1]-sy[2])*gx+(sx[2]-sx[1])*gy)/D;l[1]=((sy[2]-sy[0])*gx+(sx[0]-sx[2])*gy)/D;l[2]=1-l[0]-l[1];
   if(l[0]<-1e-4f||l[1]<-1e-4f||l[2]<-1e-4f)continue;float zi=l[0]*z[0]+l[1]*z[1]+l[2]*z[2];int o=y*w+x;if(zi<=zb[o])continue;
   float n[3]={0},uv[2]={0},p[3]={0},tg[3]={0};for(int q=0;q<3;q++){float b=l[q]*z[q]/zi;for(int a=0;a<3;a++){n[a]+=b*Nn[3*t[q]+a];p[a]+=b*P[3*t[q]+a];tg[a]+=b*Tg[3*t[q]+a];}uv[0]+=b*UV[2*t[q]];uv[1]+=b*UV[2*t[q]+1];}
   float nl=1e-9f;for(int a=0;a<3;a++)nl+=n[a]*n[a];nl=sqrtf(nl);for(int a=0;a<3;a++)n[a]/=nl;
   float v[3],vl=0;for(int a=0;a<3;a++){v[a]=cam[a]-p[a];vl+=v[a]*v[a];}vl=sqrtf(vl);float nv=0;for(int a=0;a<3;a++){v[a]/=vl;nv+=n[a]*v[a];}
   if(nv<0&&bs>0)continue; if(nv<0){for(int a=0;a<3;a++)n[a]=-n[a];}
   int tu=((int)floorf(uv[0]*ts)%ts+ts)%ts,tv=((int)floorf(uv[1]*ts)%ts+ts)%ts;const unsigned char*c=tx+3*(tv*ts+tu);
   if(nm){const unsigned char*q=nm+3*(tv*ts+tu);float a=q[0]/127.5f-1,b=q[1]/127.5f-1,e=q[2]/127.5f-1;float d=tg[0]*n[0]+tg[1]*n[1]+tg[2]*n[2];float tl=1e-9f;for(int i=0;i<3;i++){tg[i]-=d*n[i];tl+=tg[i]*tg[i];}tl=sqrtf(tl);for(int i=0;i<3;i++)tg[i]/=tl;
    float bt[3]={n[1]*tg[2]-n[2]*tg[1],n[2]*tg[0]-n[0]*tg[2],n[0]*tg[1]-n[1]*tg[0]};float m[3],ml=0;for(int i=0;i<3;i++){m[i]=a*tg[i]+b*bt[i]+e*n[i];ml+=m[i]*m[i];}ml=sqrtf(ml);for(int i=0;i<3;i++)n[i]=m[i]/ml;}
   float df=n[0]*sun[0]+n[1]*sun[1]+n[2]*sun[2];if(df<0)df=0;float sk=.30f+.18f*n[1];float hv[3],hl=0;for(int a=0;a<3;a++){hv[a]=sun[a]+v[a];hl+=hv[a]*hv[a];}hl=sqrtf(hl);float hn=0;for(int a=0;a<3;a++)hn+=hv[a]/hl*n[a];if(hn<0)hn=0;float s=spec*powf(hn,spec>.5f?90:18)*255;
   zb[o]=zi;for(int a=0;a<3;a++)img[3*o+a]=c[a]*(sk+.85f*df)+s;
  }}}
