from body import *
import scipy.sparse as sp
rng=np.random.default_rng(3)
N=len(V)
RIG=['Center','Hips','Cest','Nek','Head','Arm_L','ForeArm_L','HAND_L','Arm_R','ForeArm_R','HAND_R','Leg_L','Shin_L','Hill_L','Leg_R','Shin_R','Hill_R']
PAR=dict(Center=None,Hips='Center',Cest='Hips',Nek='Cest',Head='Nek',Arm_L='Cest',ForeArm_L='Arm_L',HAND_L='ForeArm_L',Arm_R='Cest',ForeArm_R='Arm_R',HAND_R='ForeArm_R',Leg_L='Center',Shin_L='Leg_L',Hill_L='Shin_L',Leg_R='Center',Shin_R='Leg_R',Hill_R='Shin_R')
def rig(b):
    s=b[-1] if b[-2:] in('.L','.R') else ''
    n=b[:-2] if s else b
    if n in('root','spine05','pelvis'): return 'Center'
    if n in('spine04','spine03'): return 'Hips'
    if n in('spine02','spine01','breast','clavicle','shoulder01'): return 'Cest'
    if n.startswith('neck'): return 'Nek'
    if n.startswith('upperarm'): return 'Arm_'+s
    if n.startswith('lowerarm'): return 'ForeArm_'+s
    if n.startswith(('wrist','finger','metacarpal')): return 'HAND_'+s
    if n.startswith('upperleg'): return 'Leg_'+s
    if n.startswith('lowerleg'): return 'Shin_'+s
    if n.startswith(('foot','toe')): return 'Hill_'+s
    return 'Head'
W=np.zeros((N,len(RIG)));WB={}
for b,l in wt.items():
    a=np.array(l) if len(l) else np.zeros((0,2));i=a[:,0].astype(int)
    W[i,RIG.index(rig(b))]+=a[:,1];w=np.zeros(N);w[i]=a[:,1];WB[b]=w
W/=W.sum(1,keepdims=True)+1e-9
nz=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def rotv(ax,a): # wiersze: v@R
    x,y,z=nz(np.array(ax,float));c,s=np.cos(a),np.sin(a);K=np.array([[0,-z,y],[z,0,-x],[-y,x,0]]);return (np.eye(3)+s*K+(1-c)*K@K).T
# stawy w pozycji modelu
A={'Center':[0,.93,0],'Hips':J[bones['spine04']['head']],'Cest':J[bones['spine01']['head']],'Nek':head('neck01'),'Head':head('head')}
A['Hips']=np.array([0,1.10,-.02]);A['Cest']=np.array([0,1.31,-.03])
for s in 'LR':
    q=1 if s=='L' else -1
    A['Arm_'+s]=head('upperarm01.'+s)+[q*-.005,.0,0];A['ForeArm_'+s]=head('lowerarm01.'+s);A['HAND_'+s]=head('wrist.'+s)
    A['Leg_'+s]=np.array([q*.1,.915,.003]);A['Shin_'+s]=head('lowerleg01.'+s)
    f=head('foot.'+s);k=A['Shin_'+s];A['Hill_'+s]=f+(k-f)*(.122-f[1])/(k[1]-f[1])
A={k:np.array(v,float) for k,v in A.items()}
V0=V.copy()
# palce zaciśnięte jak na kluczu
PALM={}
for s in 'LR':
    w=head('wrist.'+s);i1,i5=head('finger2-1.'+s),head('finger5-1.'+s);n=nz(np.cross(i1-w,i5-w));tip=tail('finger1-3.'+s)
    if (tip-w)@n<0:n=-n
    PALM[s]=n
    for f,ang in ((2,(48,62,38)),(3,(52,66,40)),(4,(56,68,42)),(5,(60,68,42)),(1,(12,22,30))):
        T=[np.eye(4)]
        d=nz(tail('finger%d-1.%s'%(f,s))-head('finger%d-1.%s'%(f,s)))
        base=n if f>1 else nz(np.cross(np.cross(d,nz(i1-w)),d)*.4+n*.9)
        ax=nz(np.cross(d,base));P=np.zeros((N,3));tw=np.zeros(N);M=np.eye(4)
        for k,a in enumerate(ang):
            b='finger%d-%d.%s'%(f,k+1,s);o=head(b);R=np.eye(4);R[:3,:3]=rotv(ax,np.radians(a));R[3,:3]=o-o@R[:3,:3];M=R@M
            P+=WB[b][:,None]*(np.c_[V0,np.ones(N)]@M)[:,:3];tw+=WB[b]
        m=tw>1e-6;V[m]=V[m]*(1-tw[m,None])+P[m] if f else V[m]
Q=np.array([F[f] for f in body]);QT=np.array([FT[f] for f in body])
E=np.vstack([Q[:,[0,1]],Q[:,[1,2]],Q[:,[2,3]],Q[:,[3,0]]]);E=E[E[:,0]!=E[:,1]]
Adj=sp.coo_matrix((np.ones(len(E)*2),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(N,N)).tocsr();Adj.data[:]=1
deg=np.maximum(np.asarray(Adj.sum(1)).ravel(),1)
def smooth(P,n,k=.5,mask=None):
    P=P.copy()
    for _ in range(n):
        D=Adj@P/deg[:,None]-P
        P+=k*D*(mask[:,None] if mask is not None else 1)
    return P
def normals(P,q):
    n=np.zeros((N,3));fn=np.cross(P[q[:,2]]-P[q[:,0]],P[q[:,3]]-P[q[:,1]])
    for k in range(4): np.add.at(n,q[:,k],fn)
    return nz(n)
dom=W.argmax(1);R=lambda n:RIG.index(n)
arm_t={}
for s in 'LR':
    a,b=A['ForeArm_'+s],A['HAND_'+s];arm_t[s]=((V0-a)@(b-a))/((b-a)@(b-a))
hand=np.zeros(N,bool);fore=np.zeros(N)
for s in 'LR':
    side=(V0[:,0]>0)==(s=='L');z=side&(W[:,R('HAND_'+s)]+W[:,R('ForeArm_'+s)]>.5);fore[z]=arm_t[s][z];hand|=z
torso=(W[:,[R('Center'),R('Hips'),R('Cest')]].sum(1))
y=V0[:,1]
def noise(P,f,seed):
    r=np.random.default_rng(seed);o=np.zeros(len(P))
    for _ in range(14):
        d=nz(r.normal(size=3))*f*r.uniform(.6,1.4);o+=np.sin(P@d+r.uniform(0,6.28))
    return o/14**.5
# --- kombinezon
suit=(y>.128)&(y<1.575)&(fore<.985)&(W[:,R('Head')]<.3)
P=smooth(V,14,.5);P=P*.75+smooth(V,40,.5)*.25
from scipy.spatial import cKDTree
def area():
    a=np.zeros(N);f=.25*np.linalg.norm(np.cross(V0[Q[:,2]]-V0[Q[:,0]],V0[Q[:,3]]-V0[Q[:,1]]),axis=1)/2
    for k in range(4): np.add.at(a,Q[:,k],f)
    return a
def gauss(P,mask,sig,src): # wygładzanie niezależne od gęstości siatki, bez kurczenia
    ii=np.where(mask)[0];jj=np.where(src)[0];ar=area()[jj];tr_=cKDTree(P[jj]);nb=tr_.query_ball_point(P[ii],3*sig);nn=normals(P,Q)
    K=[]
    for i,l in zip(ii,nb):
        l=np.array(l);d=((P[jj[l]]-P[i])**2).sum(1);w=np.exp(-d/2/sig**2)*ar[l]*np.clip(nn[jj[l]]@nn[i]+.2,0,1);K.append((l,w/(w.sum()+1e-12)))
    def ap(X): return np.array([w@X[jj[l]] for l,w in K])
    A1=P.copy();A1[ii]=ap(P);D=P-A1;A2=A1.copy();A2[ii]+=ap(D);return A2
_y=V0[:,1];used_=np.zeros(N,bool);used_[used]=True
_leg=W[:,[R(x+q) for x in('Leg_','Shin_') for q in 'LR']].sum(1);_arm=W[:,[R(x+q) for x in('Arm_','ForeArm_') for q in 'LR']].sum(1)
tm=np.clip(torso*2-.4,0,1)*np.clip((_y-.84)/.06,0,1);src=used_&(_arm<.6)&(_y>.75)&(_y<1.6)
G1=gauss(P,used_&(tm>0),.030,src);G1=gauss(G1,used_&(tm>0),.022,src);P=P*(1-tm[:,None])+G1*tm[:,None]
cz=used_&(abs(V0[:,0])<.14)&(_y>.74)&(_y<1.0);cr=np.exp(-(np.linalg.norm((V0-[0,.87,.07])/[.11,.09,.13],axis=1))**2)*cz
G2=gauss(P,cz,.030,used_&(_y>.6)&(_y<1.1)&(_arm<.1));P=P*(1-cr[:,None])+G2*cr[:,None]
n=normals(P,Q)
legs=W[:,[R(x+s) for x in('Leg_','Shin_','Hill_') for s in 'LR']].sum(1);arms=W[:,[R(x+s) for x in('Arm_','ForeArm_','HAND_') for s in 'LR']].sum(1);neck=W[:,R('Nek')]+W[:,R('Head')]
offs=.017*torso+.021*legs+.0185*arms+.0185*neck
offs+=.012*np.exp(-((y-1.16)/.05)**2)*torso          # bluza lekko wypuszczona nad paskiem
offs-=.007*np.exp(-((y-1.075)/.018)**2)*(torso>.5)   # pasek ściąga w talii
offs+=.008*legs*np.clip((.36-y)/.2,0,1)             # szersza nogawka nad butem
offs+=.004*np.clip((fore-.6)/.3,0,1)*arms-.006*np.clip((fore-.93)/.05,0,1)
# fałdy: przy łokciach, kolanach, w pasie i pod pachami
def ripple(c,ax,wid,freq,amp,seed):
    d=(V0-c)@nz(np.array(ax,float));r=np.linalg.norm(V0-c,axis=1);g=np.exp(-(r/wid)**2);return amp*g*np.sin(d*freq+1.6*noise(V0,16,seed))
fold=np.zeros(N)
for s in 'LR':
    e=A['ForeArm_'+s];u=e-A['Arm_'+s];fold+=ripple(e,u,.11,95,.0052,5);k=A['Shin_'+s];fold+=ripple(k,[0,1,.15],.13,85,.0055,6)
    h=A['Hill_'+s];fold+=ripple(h+[0,.05,0],[0,1,0],.12,100,.0055,7);fold+=ripple(A['Arm_'+s]+[0,-.05,.03],[.5 if s=='L' else -.5,1,0],.12,75,.004,8);fold+=ripple(A['Leg_'+s],[.4 if s=='L' else -.4,1,0],.13,70,.0045,9)
fold+=ripple(np.array([0,1.12,0]),[0,1,0],.17,80,.004,10)+.0022*noise(V0,22,11)
SU=P+n*(offs+fold)[:,None]
for s in 'LR': # nogawka mieści cholewkę buta
    k_=(W[:,R('Shin_'+s)]+W[:,R('Hill_'+s)]>.5)&(y<.34);a_,b_=A['Hill_'+s],A['Shin_'+s];c_=a_+(b_-a_)*((y-a_[1])/(b_[1]-a_[1]))[:,None];r_=SU-c_;r_[:,1]=0;l_=np.linalg.norm(r_,axis=1);need=.0775*np.clip((.34-y)/.10,0,1)
    g_=np.where(l_<need,(need-l_),0)*k_;SU+=r_/(l_[:,None]+1e-9)*g_[:,None]
SU=smooth(SU,1,.35)
# --- rękawice
gl=hand&(fore>.80)
PG=smooth(V,2,.4);GL=PG+normals(PG,Q)*(.0032+.004*np.clip((1-fore)/.2,0,1))[:,None]
# --- buty: palce zlane w jeden nosek
bt=(y<.215)&(W[:,[R('Hill_L'),R('Hill_R'),R('Shin_L'),R('Shin_R')]].sum(1)>.5)
m=bt.astype(float);PB=smooth(V,60,.6,np.clip((.10-y)/.04,0,1)*m+.0);nb=normals(PB,Q)
BT=PB+nb*(.0115+.004*np.clip((.05-y)/.03,0,1)+.004*(y>.1))[:,None]
for s in 'LR':
    z=bt&((V0[:,0]>0)==(s=='L'));f=V0[z];c=PB[z];zz=(BT[z,2]-f[:,2].min())/(np.ptp(f[:,2]));t=BT[z].copy()
    t[:,1]=np.where(t[:,1]<.03,np.minimum(t[:,1],np.maximum(0,t[:,1]-.012)),t[:,1]);t[:,1]=np.where(t[:,1]<.008,0,t[:,1]);BT[z]=t
# --- kominiarka (szyja i głowa pod kaskiem)
bl=(y>1.49)&(neck>.25)&(arms<.1)
PH=smooth(V,30,.5);BL=PH+normals(PH,Q)*.002
parts=[('suit',suit,SU),('glove',gl,GL),('boot',bt,BT),('hood',bl,BL)]
def faces(mask): return mask[Q].all(1)
# pozycja wyjściowa kości (ręce w dół, dłonie do środka) i odwrotność pozycji modelu
ROT={k:np.eye(3) for k in RIG};REST={}
def fr(d,p):
    z=nz(d);x=nz(np.cross(p,z));return np.array([x,np.cross(z,x),z])
for s in 'LR':
    q=1 if s=='L' else -1
    d1=nz(np.array([q*.2,-1,-.03]));d2=nz(np.array([q*.07,-1,.32]))
    a1=A['ForeArm_'+s]-A['Arm_'+s];a2=A['HAND_'+s]-A['ForeArm_'+s]
    pin=np.array([-q*1.,0,-.12]);pa=PALM[s]
    RF=fr(a2,pa).T@fr(d2,pin)
    ax=np.cross(nz(a1),d1);RA=rotv(ax,np.arcsin(np.clip(np.linalg.norm(ax),-1,1)))
    # skręt przedramienia względem ramienia rozkładamy: część bierze ramię
    c=nz(a2)@RA;ax2=np.cross(c,d2);R0=RA@rotv(ax2,np.arctan2(np.linalg.norm(ax2),c@d2));Tw=R0.T@RF;ang=np.arctan2((np.array([Tw[1,2]-Tw[2,1],Tw[2,0]-Tw[0,2],Tw[0,1]-Tw[1,0]])/2)@d2,(np.trace(Tw)-1)/2)
    print(s,'skręt przedramienia',round(float(np.degrees(ang)),1))
    RA=RA@rotv(d1,ang*.5)
    ROT['Arm_'+s]=RA;ROT['ForeArm_'+s]=RF;ROT['HAND_'+s]=RF
for k in RIG:
    p=PAR[k];REST[k]=A[k] if p is None else REST[p]+(A[k]-A[p])@ROT[p]
SH=np.array([0,0,-.1])
REST={k:v+SH for k,v in REST.items()}
if __name__=='__main__':
    for k in RIG: print(k,A[k].round(3),REST[k].round(3))
    for nm,mk,PP in parts: print(nm,mk.sum(),faces(mk).sum(),PP[mk].min(0).round(3),PP[mk].max(0).round(3))
