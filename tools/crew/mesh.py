from build import *
import ctypes,cv2
from PIL import Image,ImageDraw,ImageFont
bk=ctypes.CDLL('./bake.so')
def ptr(a,t): return a.ctypes.data_as(ctypes.POINTER(t))
# siatka części: czworokąty z osobnymi indeksami położeń i uv
def part(mask,P):
    f=faces(mask);q,qt=Q[f],QT[f]
    u,qi=np.unique(q,return_inverse=True);t,ti=np.unique(qt,return_inverse=True)
    return dict(q=qi.reshape(-1,4),qt=ti.reshape(-1,4),P=P[u],B=V0[u],W=W[u],T=VT[t],x=np.c_[fore,arms,legs,torso][u])
def subdiv(m):
    def go(q,arrs):
        n=len(arrs[0]);e=np.sort(np.vstack([q[:,[k,(k+1)%4]] for k in range(4)]),1);ue,inv=np.unique(e,axis=0,return_inverse=True);inv=inv.reshape(4,-1).T
        out=[np.vstack([a,(a[ue[:,0]]+a[ue[:,1]])/2,a[q].mean(1)]) for a in arrs]
        ei=n+inv;c=n+len(ue)+np.arange(len(q))
        return np.vstack([np.c_[q[:,k],ei[:,k],c,ei[:,(k+3)%4]] for k in range(4)]),out,ue
    q,(P,B,Wt,x),ue=go(m['q'],[m['P'],m['B'],m['W'],m['x']]);qt,(T,),_=go(m['qt'],[m['T']])
    return dict(q=q,qt=qt,P=P,B=B,W=Wt,x=x,T=T)
def adj(q,n):
    e=np.vstack([q[:,[k,(k+1)%4]] for k in range(4)]);A=sp.coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)).tocsr();A.data[:]=1
    key=np.sort(e,1);_,i,c=np.unique(key,axis=0,return_inverse=True,return_counts=True);edge=np.zeros(n,bool);edge[e[c[i.ravel()]==1].ravel()]=True
    return A,edge
def sm(m,n,k=.5,keep=True):
    A,edge=adj(m['q'],len(m['P']));d=np.maximum(np.asarray(A.sum(1)).ravel(),1)[:,None];P=m['P'].copy()
    for _ in range(n):
        D=A@P/d-P
        if keep:D[edge]=0
        P+=k*D
    m['P']=P
def nrm(q,P):
    n=np.zeros_like(P);fn=np.cross(P[q[:,2]]-P[q[:,0]],P[q[:,3]]-P[q[:,1]])
    for k in range(4): np.add.at(n,q[:,k],fn)
    return nz(n)
def finish(m):
    n=nrm(m['q'],m['P']);pr=np.c_[m['q'].ravel(),m['qt'].ravel()];u,i=np.unique(pr,axis=0,return_inverse=True);i=i.reshape(-1,4)
    P,Nn,T=m['P'][u[:,0]],n[u[:,0]],m['T'][u[:,1]].copy();T[:,1]=1-T[:,1]
    I=np.vstack([i[:,[0,1,2]],i[:,[0,2,3]]]);I=I[(I[:,0]!=I[:,1])&(I[:,1]!=I[:,2])&(I[:,0]!=I[:,2])]
    a,b,c=(I[:,k] for k in range(3));e1,e2=P[b]-P[a],P[c]-P[a];d1,d2=T[b]-T[a],T[c]-T[a];r=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1];r=np.where(abs(r)<1e-12,1e-12,r)
    t=(e1*d2[:,1:2]-e2*d1[:,1:2])/r[:,None];Tg=np.zeros_like(P)
    for k in(a,b,c): np.add.at(Tg,k,nz(t))
    Tg=nz(Tg-Nn*(Tg*Nn).sum(1,keepdims=True))
    return dict(P=P.astype('f4'),N=Nn.astype('f4'),T=T.astype('f4'),Tg=Tg.astype('f4'),I=I.astype('i4'),W=m['W'][u[:,0]],B=m['B'][u[:,0]],x=m['x'][u[:,0]])
def bake(m,at,ts):
    at=np.ascontiguousarray(at,'f4');out=np.zeros((ts,ts,at.shape[1]),'f4');mk=np.zeros((ts,ts),'u1')
    bk.bake(ptr(m['T'],ctypes.c_float),ptr(at,ctypes.c_float),at.shape[1],ptr(m['I'],ctypes.c_int),len(m['I']),ts,ptr(out,ctypes.c_float),ptr(mk,ctypes.c_ubyte));return out,mk>0
def pad(img,mk,n=12):
    img=img.copy();m=mk.astype('f4')
    for _ in range(n):
        if img.ndim==2: s=cv2.blur(img*m,(3,3))
        else: s=cv2.blur(img*m[...,None],(3,3))
        w=cv2.blur(m,(3,3));new=(m==0)&(w>0)
        img[new]=(s[new].T/w[new]).T;m[new]=1
    return img
# ---- części
s=part(suit,SU);s=subdiv(s);sm(s,3,.5)
n=nrm(s['q'],s['P']);b=s['B'];fo=np.zeros(len(b))
def rip(c,ax,wid,freq,amp,seed):
    d=(b-c)@nz(np.array(ax,float));r=np.linalg.norm(b-c,axis=1);ph=d*freq+2.2*noise(b,14,seed);w=np.sin(ph);return amp*np.exp(-(r/wid)**2)*(np.sign(w)*abs(w)**.7)
for q in 'LR':
    k=1 if q=='L' else -1;u=A['ForeArm_'+q]-A['Arm_'+q]
    fo+=rip(A['ForeArm_'+q],u,.10,150,.0030,21)+rip(A['Shin_'+q],[0,1,.3],.12,130,.0034,22)+rip(A['Hill_'+q]+[0,.07,0],[0,1,.2],.10,150,.0034,23)+rip(A['Arm_'+q]+[0,-.08,.05],[.7*k,1,0],.12,115,.0026,24)+rip(A['Leg_'+q]+[0,0,.05],[.8*k,1,0],.12,115,.003,25)
fo+=rip(np.array([0,1.13,0]),[0,1,0],.16,125,.0028,26)+.0012*noise(b,45,27)
s['P']=s['P']+n*fo[:,None];sm(s,1,.25)
g=part(gl,GL);sm(g,1,.3)
bo=part(bt,BT);sm(bo,2,.4)
ho=part(bl,BL)
gun=None

# równe mankiety: brzeg na jednej wysokości wzdłuż kończyny, zawinięty do środka
def hems(m):
    _,edge=adj(m['q'],len(m['P']));P=m['P'];lo=[]
    for c,ax,sel in [((A['HAND_'+q]),nz(A['HAND_'+q]-A['ForeArm_'+q]),lambda B,q=q:(B[:,0]*(1 if q=='L' else -1)>.3)) for q in 'LR']+[(A['Hill_'+q],np.array([0,-1.,0]),lambda B,q=q:(B[:,1]<.3)&(B[:,0]*(1 if q=='L' else -1)>0)) for q in 'LR']+[(A['Nek'],nz(np.array([0,1,.22])),lambda B:B[:,1]>1.45)]:
        z=edge&sel(m['B']);t=(P[z]-c)@ax;P[z]+=ax*(np.percentile(t,60)-t)[:,None]
        cc=P[z].mean(0);lo.append((np.where(z)[0],cc,ax))
    # wygładź kształt brzegu i sąsiadów
    A_,_=adj(m['q'],len(P));
    for z,cc,ax in lo:
        near=np.zeros(len(P));near[z]=1
        for _ in range(3): near=np.maximum(near,(A_@near>0)*.7*near.max())
        w=near>0;w[z]=False;d=np.maximum(np.asarray(A_.sum(1)).ravel(),1)[:,None]
        for _ in range(6): D=A_@P/d-P;P[w]+=.5*D[w]
        ez=np.zeros(len(P),bool);ez[z]=True;Az=A_[z][:,z];dz=np.maximum(np.asarray(Az.sum(1)).ravel(),1)[:,None]
        for _ in range(8): P[z]+=.5*(Az@P[z]/dz-P[z])
    # zawinięcie
    q=m['q'];e=np.vstack([np.c_[q[:,k],q[:,(k+1)%4],m['qt'][:,k],m['qt'][:,(k+1)%4]] for k in range(4)]);key=np.sort(e[:,:2],1);_,iv,ct=np.unique(key,axis=0,return_inverse=True,return_counts=True);be=e[ct[iv.ravel()]==1]
    n=len(P);new={};nP=[];src=[]
    for z,cc,ax in lo:
        for v in z:
            r=P[v]-cc;r=r-ax*(r@ax);new[v]=n+len(nP);nP.append(P[v]-nz(r)*.012-ax*.03);src.append(v)
    src=np.array(src);ok=[x for x in be if x[0] in new and x[1] in new]
    qn=np.array([[x[1],x[0],new[x[0]],new[x[1]]] for x in ok]);tn=np.array([[x[3],x[2],x[2],x[3]] for x in ok])
    m['P']=np.vstack([P,nP]);
    for k in('B','W','x'): m[k]=np.vstack([m[k],m[k][src]])
    m['q']=np.vstack([q,qn]);m['qt']=np.vstack([m['qt'],tn])
hems(s)
# ---- buty: pierścienie od podeszwy po cholewkę
def boot(side):
    k=1 if side=='L' else -1;an=A['Hill_'+side];toe=(head('toe2-1.'+side)+head('toe3-1.'+side))/2;d=toe-an;d[1]=0;d=nz(d);sd=np.array([d[2],0,-d[0]])*k # sd: na zewnątrz
    c0=np.array([an[0],0,an[2]]);nA=36;Y=[0,.0,.006,.022,.026,.028,.036,.05,.062,.072,.084,.098,.112,.13,.15,.175,.2,.225];rings=[];vv=[]
    for j,yy in enumerate(Y):
        sole=j<=4;t=np.clip((yy-.036)/(.112-.036),0,1)
        front=.205 if yy<.04 else np.interp(yy,[.04,.05,.062,.072,.084,.098,.112,.13,.225],[.203,.195,.172,.135,.10,.078,.064,.058,.055])
        back=np.interp(yy,[0,.03,.06,.1,.225],[.078,.074,.070,.058,.055])
        wf=np.interp(yy,[0,.03,.05,.07,.09,.112,.225],[.052,.051,.050,.048,.045,.045,.047]);wb=np.interp(yy,[0,.03,.06,.1,.225],[.038,.037,.037,.040,.047])
        g=1.05 if sole and j>0 else .97 if j==0 else 1.0
        if j==5:g=.985
        R_=[]
        for a in np.arange(nA)/nA*2*np.pi:
            ca,sa=np.cos(a),np.sin(a);L=front if ca>0 else back;w=wf*max(0,ca)**.5+wb*(1-max(0,ca)**.5);e=2.5 if yy<.06 else 2.1
            cc_,ss=np.sign(ca)*abs(ca)**(2/e),np.sign(sa)*abs(sa)**(2/e);bend=.012*max(0,cc_)*1. # czubek lekko do środka
            p=c0+d*(L*cc_*g)+sd*(w*ss*g-bend*max(0,cc_))+[0,yy+(.006*max(0,cc_)**2*(1 if yy<.03 else .6) if yy>.0 or j>0 else .006*max(0,cc_)**2),0]
            R_.append(p)
        rings.append(R_);vv.append(yy)
    P=np.array(rings).reshape(-1,3);n=len(Y);shaft=(A['Shin_'+side]-an)
    for j in range(n): # cholewka idzie za goleniem
        if Y[j]>.112: P[j*nA:(j+1)*nA]+=np.array([shaft[0],0,shaft[2]])/shaft[1]*(Y[j]-.112)
    q=[];qt=[];T=[]
    for j in range(n):
        for a in range(nA+1): T.append([a/nA*.5+(0 if side=='L' else .5),(j+.5)/n*.45+.02])
    for j in range(n-1):
        for a in range(nA):
            b=(a+1)%nA;f=[j*nA+a,(j+1)*nA+a,(j+1)*nA+b,j*nA+b];ft=[j*(nA+1)+a,(j+1)*(nA+1)+a,(j+1)*(nA+1)+a+1,j*(nA+1)+a+1]
            if k<0:f,ft=f[::-1],ft[::-1]
            q.append(f);qt.append(ft)
    m=len(P);P=np.vstack([P,P[:nA].mean(0)]);T.append([.25,.01])
    for a in range(0,nA,1):
        b=(a+1)%nA;f=[m,a,b,b];q.append(f if k>0 else [m,b,a,a]);qt.append([len(T)-1]*4)
    W_=np.zeros((len(P),len(RIG)));u=np.clip((P[:,1]-.105)/.05,0,1);W_[:,RIG.index('Hill_'+side)]=1-u;W_[:,RIG.index('Shin_'+side)]=u
    return dict(P=P,q=np.array(q),qt=np.array(qt),T=np.array(T),W=W_,B=P.copy(),x=np.zeros((len(P),4)))
def join(a,b):
    return dict(P=np.vstack([a['P'],b['P']]),q=np.vstack([a['q'],b['q']+len(a['P'])]),qt=np.vstack([a['qt'],b['qt']+len(a['T'])]),T=np.vstack([a['T'],b['T']]),W=np.vstack([a['W'],b['W']]),B=np.vstack([a['B'],b['B']]),x=np.vstack([a['x'],b['x']]))
bo=join(boot('L'),boot('R'))
# ---- kask i pistolet: siatki sztywne
HC=np.array([0,1.703,.062])
def helmet():
    nu,nv=96,56;P=[];T=[]
    for j in range(nv+1):
        for i in range(nu+1):
            az=i/nu*2*np.pi-np.pi;el=np.pi/2-j/nv*2.42;ca=np.cos(az)
            d=np.array([np.sin(az)*np.cos(el),np.sin(el),ca*np.cos(el)])
            r=1/np.sqrt((d[0]/.129)**2+(d[1]/(.139 if d[1]>0 else .165))**2+(d[2]/(.160 if d[2]>0 else .158))**2)
            f=max(0,ca)
            r*=1+.075*np.exp(-((el+.62)/.30)**2)*f**2.2                     # szczęka
            r*=1-.045*np.exp(-((el+.75)/.35)**2)*max(0,-ca)                 # kark
            in_=1/(1+np.exp((abs(az)-1.28)*26))*1/(1+np.exp((el-.56)*34))*1/(1+np.exp((-.20-el+.06*f)*34))
            r-=.0055*in_
            r+=.0065*np.exp(-((abs(az)-.32)/.085)**4)*np.exp(-((el-.98)/.24)**4)  # wloty
            r+=.004*np.exp(-((el-.60)/.035)**2)*np.exp(-(az/1.35)**8)      # daszek nad szybą
            r+=.004*np.exp(-(az/.16)**4)*np.exp(-((el+.62)/.1)**4)
            P.append(d*r+HC);T.append([i/nu,1-j/nv])
    P=np.array(P);T=np.array(T);cut=1.703-.137
    P[:,1]=np.maximum(P[:,1],cut-.004*0+.02*np.clip((-P[:,2]+.02)/.15,0,1))
    q=[[j*(nu+1)+i,(j+1)*(nu+1)+i,(j+1)*(nu+1)+i+1,j*(nu+1)+i+1] for j in range(nv) for i in range(nu)]
    q=np.array(q);o=len(P)
    m=dict(P=P,q=q,qt=q.copy(),T=T,W=np.zeros((o,17)),B=P.copy(),x=np.zeros((o,4)));m['W'][:,RIG.index('Head')]=1
    r=finish(m)
    # normalne na szwie (pierwsza i ostatnia kolumna to te same punkty) i na czubku
    key=np.round(r['P']*1e4).astype(int);_,iv=np.unique(key,axis=0,return_inverse=True);iv=iv.ravel();s_=np.zeros((iv.max()+1,3));np.add.at(s_,iv,r['N']);r['N']=nz(s_[iv]).astype('f4')
    return r
def tube(a,b,r1,r2,n=20,cap=True):
    a,b=np.array(a,float),np.array(b,float);z=nz(b-a);x=nz(np.cross(z,[0,1,0] if abs(z[1])<.9 else [1,0,0]));y=np.cross(z,x);V_=[];Nn=[];I=[]
    for p,r in((a,r1),(b,r2)):
        for i in range(n): c=x*np.cos(i/n*6.28318)+y*np.sin(i/n*6.28318);V_.append(p+c*r);Nn.append(c)
    for i in range(n): j=(i+1)%n;I+=[[i,j,n+i],[j,n+j,n+i]]
    if cap:
        for p,r,s_,o in((a,r1,-1,1),(b,r2,1,0)):
            k=len(V_);V_.append(p);Nn.append(z*s_)
            for i in range(n): c=x*np.cos(i/n*6.28318)+y*np.sin(i/n*6.28318);V_.append(p+c*r);Nn.append(z*s_)
            for i in range(n): j=(i+1)%n;I.append([k,k+1+i,k+1+j] if s_>0 else [k,k+1+j,k+1+i])
    return np.array(V_),np.array(Nn),np.array(I)
def gunmesh():
    L=[(tube((0,.153,-.075),(0,.153,-.06),.036,.046,28),3),(tube((0,.153,-.06),(0,.153,.03),.046,.046,28),0),(tube((0,.153,.03),(0,.153,.036),.049,.049,28),1),(tube((0,.153,.036),(0,.153,.10),.047,.043,28),0),(tube((0,.153,.10),(0,.153,.150),.043,.027,28),3),(tube((0,.153,.150),(0,.153,.175),.019,.019,20),2),(tube((0,.153,.172),(0,.153,.23),.0265,.0265,6),2),
       (tube((0,.115,-.02),(0,.01,-.045),.0205,.0185,16),1),(tube((0,.012,-.0445),(0,-.012,-.050),.024,.024,16),3),(tube((0,-.012,-.050),(0,-.045,-.058),.010,.010,12),2),(tube((0,.098,.012),(0,.075,.004),.006,.006,8),2),(tube((-.044,.153,0),(-.13,.165,.012),.015,.015,14),1),(tube((-.13,.165,.012),(-.137,.166,.013),.019,.019,14),3)]
    P=[];N_=[];T=[];I=[];o=0
    for (p,n,i),c in L: P.append(p);N_.append(n);T.append(np.tile([(c+.5)/4,.5],(len(p),1)));I.append(i+o);o+=len(p)
    P,N_,T,I=np.vstack(P),np.vstack(N_),np.vstack(T),np.vstack(I);Tg=nz(np.cross(N_,[.13,.97,.2]))
    return dict(P=P.astype('f4'),N=N_.astype('f4'),T=T.astype('f4'),Tg=Tg.astype('f4'),I=I.astype('i4'))
SUIT,GLOVE,BOOT,HOOD=[finish(x) for x in(s,g,bo,ho)]
HELM=helmet();GUN=gunmesh()
if __name__=='__main__':
    for k,x in dict(suit=SUIT,glove=GLOVE,boot=BOOT,hood=HOOD,helm=HELM,gun=GUN).items():
        e=np.cross(x['P'][x['I'][:,1]]-x['P'][x['I'][:,0]],x['P'][x['I'][:,2]]-x['P'][x['I'][:,0]]);print(k,len(x['P']),len(x['I']),'zgodne normalne %.2f'%((e*x['N'][x['I'][:,0]]).sum(1)>0).mean())
