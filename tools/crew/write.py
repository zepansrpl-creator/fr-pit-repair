import pickle,struct,zipfile,numpy as np,sys,os
from paint import dds
m=pickle.load(open('out/m.pkl','rb'));RIG,PAR,A,REST,ROT=[m[k] for k in('RIG','PAR','A','REST','ROT')]
PF='FRPR:'
st=lambda s:struct.pack('<I',len(s.encode()))+s.encode()
flat=lambda c,n=16:np.zeros((n,n,3),'u1')+np.array(c,'u1')
tex=[('frpr_suit.dds',dds(m['a'],'frpr_suit.dds')),('frpr_suit_nm.dds',dds(m['an'],'frpr_suit_nm.dds')),('frpr_gear.dds',dds(m['b'],'frpr_gear.dds')),('frpr_gear_nm.dds',dds(m['bn'],'frpr_gear_nm.dds')),('frpr_helmet.dds',dds(m['c'],'frpr_helmet.dds')),('frpr_helmet_nm.dds',dds(m['cn'],'frpr_helmet_nm.dds')),
 ('frpr_gun.dds',dds(m['pal'],'frpr_gun.dds')),('frpr_flat_nm.dds',dds(flat((128,128,255)),'frpr_flat_nm.dds')),('frpr_maps.dds',dds(flat((255,255,0)),'frpr_maps.dds')),('frpr_white.dds',dds(flat((255,255,255)),'frpr_white.dds'))]
def mat(n,sh,props,tx):
    b=st(n)+st(sh)+struct.pack('<BBi',0,0,0)+struct.pack('<i',len(props))
    for k,v in props: b+=st(k)+struct.pack('<f',v)+bytes(36)
    b+=struct.pack('<i',len(tx))
    for i,(k,t) in enumerate(tx): b+=st(k)+struct.pack('<i',i)+st(t)
    return b
def skin(n,spec,ex,d,nm): return mat(n,'ksSkinnedMesh',[('bones',0),('ksAmbient',.42),('ksDiffuse',.5),('ksSpecular',spec),('ksSpecularEXP',ex),('ksEmissive',0),('ksAlphaRef',0),('fresnelC',0),('fresnelEXP',0),('fresnelMaxLevel',0),('nmObjectSpace',0),('isAdditive',0),('useDetail',0),('detailUVMultiplier',4),('boh',0)],[('txDiffuse',d),('txNormal',nm),('txMaps','frpr_maps.dds'),('txDetail','frpr_white.dds')])
def nmat(n,spec,ex,fc,fe,fm,d,nm,am=.4,df=.5): return mat(n,'ksPerPixelNM',[('ksAmbient',am),('ksDiffuse',df),('ksSpecular',spec),('ksSpecularEXP',ex),('ksEmissive',0),('ksAlphaRef',0),('fresnelC',fc),('fresnelEXP',fe),('nmObjectSpace',0),('isAdditive',0),('fresnelMaxLevel',fm),('boh',0)],[('txDiffuse',d),('txNormal',nm)])
mats=[skin('FRPR_Suit',.06,12,'frpr_suit.dds','frpr_suit_nm.dds'),skin('FRPR_Gear',.12,22,'frpr_gear.dds','frpr_gear_nm.dds'),nmat('FRPR_Helmet',.45,140,.04,5,.25,'frpr_helmet.dds','frpr_helmet_nm.dds'),nmat('FRPR_Visor',.9,260,.12,3.5,.6,'frpr_helmet.dds','frpr_flat_nm.dds'),nmat('FRPR_Gun',.35,60,.04,5,.2,'frpr_gun.dds','frpr_flat_nm.dds')]
M4=lambda R,t:np.block([[R,np.zeros((3,1))],[np.array(t).reshape(1,3),np.ones((1,1))]])
f16=lambda X:struct.pack('<16f',*np.asarray(X,float).ravel())
def node(n,X,ch): return struct.pack('<i',1)+st(n)+struct.pack('<iB',len(ch),1)+f16(X)+b''.join(ch)
def compact(x,I):
    u,i=np.unique(I,return_inverse=True);return {k:v[u] for k,v in x.items() if k!='I' },i.reshape(-1,3)
def rigid(n,x,I,o,mt):
    x,I=compact(x,I);P=x['P']-o;c=(P.min(0)+P.max(0))/2;r=np.linalg.norm(P-c,axis=1).max();assert len(P)<65536
    return struct.pack('<i',2)+st(n)+struct.pack('<iB',0,1)+bytes([1,1,0])+struct.pack('<I',len(P))+np.c_[P,x['N'],x['T'],x['Tg']].astype('<f4').tobytes()+struct.pack('<I',I.size)+I.astype('<u2').tobytes()+struct.pack('<II2f',mt,0,0,0)+struct.pack('<4f',*c,r)+b'\1'
used=RIG
def skinned(n,x,mt):
    P=x['P'];W=x['W'];o=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,o,1);w=np.where(w<.02,0,w);w/=w.sum(1,keepdims=True);b=np.where(w>0,o,-1).astype(float);assert len(P)<65536
    d=struct.pack('<i',3)+st(n)+struct.pack('<iB',0,1)+bytes([1,1,0])+struct.pack('<I',len(RIG))
    for k in RIG: d+=st(PF+'RIG_'+k)+f16(M4(np.eye(3),-A[k]))
    return d+struct.pack('<I',len(P))+np.c_[P,x['N'],x['T'],x['Tg'],w,b].astype('<f4').tobytes()+struct.pack('<I',x['I'].size)+x['I'].astype('<u2').tobytes()+struct.pack('<II2f',mt,0,0,0)
WM={k:M4(ROT[k],REST[k]) for k in RIG}
import meshoptimizer as mo
def far(x,I,share): # ten sam wygląd z daleka: mniej trójkątów, te same wierzchołki, tekstury i wagi
    P=np.ascontiguousarray(x['P'],'f4');i=np.ascontiguousarray(I.ravel(),'u4');d=np.zeros_like(i);n=mo.simplify(d,i,P,target_index_count=int(len(i)*share)//3*3,target_error=.03)
    y,J=compact(x,d[:n].reshape(-1,3));y['I']=J;return y
def bone(k):
    ch=[bone(c) for c in RIG if PAR[c]==k]
    if k=='Head':
        H=m['HELM'];v=m['vis'];ch.append(node(PF+'Helmet',np.eye(4),[rigid(PF+'Helmet_shell',H,H['I'][~v],A['Head'],2),rigid(PF+'Helmet_visor',H,H['I'][v],A['Head'],3)]+[rigid(PF+n+'_far',y,y['I'],A['Head'],t) for n,y,t in(('Helmet_shell',far(H,H['I'][~v],.1),2),('Helmet_visor',far(H,H['I'][v],.1),3))]))
    return node(PF+'RIG_'+k,WM[k]@(np.linalg.inv(WM[PAR[k]]) if PAR[k] else np.eye(4)),ch)
def merge(L):
    o=0;r={k:[] for k in('P','N','T','Tg','W','I')}
    for x in L:
        for k in r: r[k].append(x[k]+(o if k=='I' else 0))
        o+=len(x['P'])
    return {k:np.vstack(v) for k,v in r.items()}
G=m['GUN'];gear=merge([m['GLOVE'],m['BOOT'],m['HOOD']])
fg=far(G,G['I'],.4);fs=far(m['SUIT'],m['SUIT']['I'],.09);fr_=far(gear,gear['I'],.09)
print('trójkąty z daleka:',[len(q['I']) for q in(fg,fs,fr_)])
root=node('FRPR:Crew',np.eye(4),[bone('Center'),node(PF+'AIRGUN',M4(np.eye(3),[.26,.7,-.05]),[rigid(PF+'Gun',G,G['I'],np.zeros(3),4),rigid(PF+'Gun_far',fg,fg['I'],np.zeros(3),4)]),skinned(PF+'Suit',m['SUIT'],0),skinned(PF+'Gear',gear,1),skinned(PF+'Suit_far',fs,0),skinned(PF+'Gear_far',fr_,1)])
d=b'sc6969'+struct.pack('<i',5)+struct.pack('<i',len(tex))+b''.join(struct.pack('<i',1)+st(n)+struct.pack('<I',len(x))+x for n,x in tex)+struct.pack('<i',len(mats))+b''.join(mats)+root
open('out/frpr_crew.kn5','wb').write(d)
with zipfile.ZipFile('out/crew_v2.zip','w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
    i=zipfile.ZipInfo('frpr_crew.kn5',(2026,12,25,0,0,0));i.compress_type=zipfile.ZIP_DEFLATED;z.writestr(i,d)
print(len(d),os.path.getsize('out/crew_v2.zip'),[len(x) for _,x in tex])
