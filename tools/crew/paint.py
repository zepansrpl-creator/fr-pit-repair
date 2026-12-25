from mesh import *
import subprocess,os
os.makedirs('out',exist_ok=True)
sm_=lambda x,a,b:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
FB='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
import glob
FONT=(sorted(glob.glob('/usr/share/fonts/**/DejaVuSansCondensed-BoldOblique.ttf',recursive=True))+sorted(glob.glob('/usr/share/fonts/**/*Bold*bli*.ttf',recursive=True))+[FB])[0]
def label(t,h,sx=1.):
    f=ImageFont.truetype(FONT,h);w=int(f.getlength(t))+20;im=Image.new('L',(w,int(h*1.3)),0);ImageDraw.Draw(im).text((10,0),t,font=f,fill=255);a=np.array(im);ys=np.where(a.max(1)>0)[0];xs=np.where(a.max(0)>0)[0];return a[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1]/255.
def stamp(col,mask,u,v,cx,cy,w,tex,rgb,flip=False): # napis na płaszczyźnie: u w prawo, v w górę
    h=w*tex.shape[0]/tex.shape[1];x=((u-cx)/w+.5)*tex.shape[1];y=(.5-(v-cy)/h)*tex.shape[0];ok=mask&(x>=0)&(y>=0)&(x<tex.shape[1]-1)&(y<tex.shape[0]-1)
    a=cv2.remap(tex.astype('f4'),x.astype('f4'),y.astype('f4'),cv2.INTER_LINEAR)*ok;return col*(1-a[...,None])+np.array(rgb,'f4')*a[...,None],a
def logo(col,mask,u,v,cx,cy,w,fn): # logo z pliku, z jego kolorami i przezroczystością
    im=np.array(Image.open(fn).convert('RGBA')).astype('f4');im=np.pad(im,((4,4),(4,4),(0,0)));w=w*im.shape[1]/(im.shape[1]-8);h=w*im.shape[0]/im.shape[1];x=((u-cx)/w+.5)*im.shape[1];y=(.5-(v-cy)/h)*im.shape[0];ok=mask&(x>=0)&(y>=0)&(x<im.shape[1]-1)&(y<im.shape[0]-1)
    im[...,:3]*=im[...,3:]/255;t=cv2.remap(im,x.astype('f4'),y.astype('f4'),cv2.INTER_LINEAR)*ok[...,None];return col*(1-t[...,3:]/255)+t[...,:3]
def cavity(m):
    # zagłębienia fałd z geometrii
    I=m['I'];n=len(m['P']);A=sp.coo_matrix((np.ones(6*len(I)),(np.r_[I[:,0],I[:,1],I[:,2],I[:,1],I[:,2],I[:,0]],np.r_[I[:,1],I[:,2],I[:,0],I[:,0],I[:,1],I[:,2]])),(n,n)).tocsr();A.data[:]=1;d=np.asarray(A.sum(1)).ravel()[:,None]
    P=m['P'].astype(float)
    for _ in range(5): P=P+.6*(A@P/d-P)
    return ((m['P']-P)*m['N']).sum(1)
def nmap(h,mk,k):
    h=cv2.GaussianBlur(pad(h.astype('f4'),mk,6),(0,0),.7);gx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)/8;gy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)/8
    n=np.dstack([-gx*k,-gy*k,np.ones_like(h)]);n=n/np.linalg.norm(n,axis=2,keepdims=True);return ((n*.5+.5)*255).round().astype('u1')
def weave(ts,p): x=np.arange(ts);return (np.sin(x*2*np.pi/p)[None]*np.sin(x*2*np.pi/p)[:,None]).astype('f4')
rng=np.random.default_rng(1)
def blot(ts,s): a=cv2.GaussianBlur(rng.normal(size=(ts//4,ts//4)).astype('f4'),(0,0),s/4);a=cv2.resize(a,(ts,ts),interpolation=cv2.INTER_CUBIC);return a/a.std()
RED,BLK,WHT,GRY=np.array([168,14,18],'f4'),np.array([24,24,27],'f4'),np.array([226,226,224],'f4'),np.array([70,71,76],'f4')
def suit_tex(ts=2048):
    m=SUIT;at=np.c_[m['B'],m['x'],m['N'],cavity(m)];o,mk=bake(m,at,ts);x,y,z,fo,ar,le,to,nx,ny,nz_,cv=[o[...,i] for i in range(11)]
    ax=abs(x);col=np.zeros((ts,ts,3),'f4')+RED;px=.0012
    def edge(d): return sm_(d,-px,px)
    def lay(c,a): nonlocal col;col=col*(1-a[...,None])+c*a[...,None]
    seams=np.zeros((ts,ts),'f4')
    def seam(d,w=.0016): nonlocal seams;seams=np.maximum(seams,np.exp(-(d/w)**2))
    tors=(ar<.5)&(le<.5)
    # czarne boki tułowia i nogawek z białą lamówką
    zc=np.interp(y,[.1,.5,.9,1.1,1.3,1.5],[.022,.02,.015,.02,.01,.02]);
    cxl=np.interp(y,[.12,.52,.92],[.197,.157,.105]);out=np.where(y<.90,(ax-cxl),(ax-.09))
    ang=np.arctan2(z-zc,np.maximum(out,1e-4));wd=np.interp(y,[.1,.8,.95,1.35,1.42],[.62,.62,.55,.50,.15]);rr=np.sqrt(out**2+(z-zc)**2)
    d=(wd-abs(ang))*np.maximum(rr,.05);side=(ar<.35)&(y<1.40)&(out>0)
    lay(WHT,edge(d+.009)*side);lay(BLK,edge(d)*side);seam(np.where(side,d+.009,1));seam(np.where(side,d,1))
    # ramiona: czarny karczek, na rękawie biały i czarny pas
    s_=.0
    sh=(y-1.455-.10*np.clip(ax-.05,0,.2))*1.0;yoke=np.where(ax<.33,sh,-1);lay(WHT,edge(yoke+.009)*(y>1.3));lay(BLK,edge(yoke)*(y>1.3));seam(np.where(y>1.3,yoke+.009,1))
    f=fo*.235*(fo>0)
    band=lambda a,b:edge(np.minimum(f-a,b-f))*(ar>.5)
    lay(WHT,band(.035,.052));lay(BLK,band(.052,.105));lay(WHT,band(.105,.122));lay(BLK,band(.196,.5))
    for q in(.035,.052,.105,.122,.196): seam(np.where(ar>.5,f-q,1))
    # pas, zamek, kołnierz, ściągacze
    lay(BLK,edge(.021-abs(y-1.072))*(ar<.4));seam(np.where(ar<.4,abs(y-1.072)-.021,1));bk_=(abs(x)<.028)&(abs(y-1.072)<.017)&(z>0);lay(np.array([150,152,158],'f4'),bk_*1.)
    fr_=(z>.02)&(nz_>0)
    lay(BLK,edge(.0065-ax)*fr_*(y>.94));lay(np.array([165,167,172],"f4"),edge(.0016-ax)*fr_*(y>.94));seam(np.where(fr_&(y>.94),ax-.0065,1))
    col_=(y-1.535-.12*np.clip(-z,0,.1));lay(BLK,edge(col_)*(ax<.12));seam(np.where(ax<.12,col_,1))
    # nakolanniki i kieszenie na udach
    for k in(1,-1):
        kx=(x*k-.155);kd=np.minimum(.062-abs(kx),.095-abs(y-.515));kn=(z>.03)&(x*k>0)&(le>.5);lay(BLK,edge(kd)*kn);seam(np.where(kn,kd,1));
        for j in range(-3,4): seam(np.where(kn&(kd>.004),y-.515-j*.024,1),.0022)
        pd=np.minimum(.05-abs(z-.02),.075-abs(y-.735));pk=(x*k>.12)&(le>.5);seam(np.where(pk,pd,1));seam(np.where(pk&(pd>0),y-.785,1))
    hem=(y-.158);seam(np.where(le>.5,hem,1),.0012)
    # napisy
    bk2=(nz_<-.15)&(ar<.6);T1=label('PIT CREW',160);T2=label('FR',300)
    stk=np.zeros((ts,ts),'f4')
    col=logo(col,bk2,-x,y,0,1.335,.262,'fr_white.png')
    col,a=stamp(col,bk2,-x,y,0,1.272,.15,T1,WHT)
    col=logo(col,fr_&(ar<.6),x,y,.080,1.375,.105,'fr_white.png')
    col,a=stamp(col,fr_&(ar<.6),x,y,-.078,1.375,.085,T1,WHT)
    # cieniowanie fałd, przetarcia i brud
    kr=np.exp(-((x/.10)**2+((y-.88)/.08)**2))*(ar<.4);sh_=1+np.clip(cv*115,-.34,.16)*(1-.8*kr);sh_*=1-.45*seams;n1=blot(ts,70);n2=blot(ts,9);sh_*=1+.035*n1+.02*n2;sh_*=1+.03*weave(ts,5)
    dirt=(1-kr)*sm_(n1+.7*n2,.7,2.6)*np.clip(.25+1.1*((y<.62)&(le>.5))+.7*(fo>.3)*(ar>.5),0,1)*.55
    col*=sh_[...,None];col=col*(1-dirt[...,None])+np.array([38,33,30],'f4')*dirt[...,None]
    ih=np.clip(cv*400,-1,1);h=-1.0*seams+.10*weave(ts,5)+.22*n2+.5*stk*0
    col=pad(np.clip(col,0,255),mk,16);return col.astype('u1'),nmap(h*mk,mk,1.5)
def gear_tex(ts=1024):
    col=np.zeros((ts,ts,3),'f4');h=np.zeros((ts,ts),'f4');M=np.zeros((ts,ts),bool);n2=blot(ts,7);n1=blot(ts,40)
    for m,kind in((HOOD,'h'),(GLOVE,'g'),(BOOT,'b')):
        o,mk=bake(m,np.c_[m['P'],m['x'],cavity(m)],ts);x,y,z,fo=[o[...,i] for i in range(4)];cv=o[...,7]
        c=np.zeros((ts,ts,3),'f4')+(34,34,37);hh=.15*weave(ts,4)
        if kind=='g':
            c[:]=(40,40,44);kn=np.zeros((ts,ts))
            for q in 'LR':
                k=1 if q=='L' else -1
                for f in(2,3,4,5):
                    p=head('finger%d-1.%s'%(f,q));dd=np.sqrt((x-p[0])**2+(y-p[1])**2+(z-p[2])**2);kn=np.maximum(kn,sm_(-dd,-.0165,-.0145))
            c=c*(1-kn[...,None])+np.array([168,14,18],'f4')*kn[...,None];cf=(fo>.90)&(fo<.945);c[cf]=(168,14,18);hh+=-np.exp(-((fo-.90)/.006)**2)-np.exp(-((fo-.945)/.006)**2)+1.2*kn
        if kind=='b':
            c[:]=(33,33,36);so=y<.0255;c[so]=(66,66,70);st=(abs(y-.0225)<.0022);c[st]=(190,190,188)
            tr=np.zeros((ts,ts));
            hh+=-2*np.exp(-((y-.027)/.0012)**2)-1.2*np.exp(-((y-.105)/.0015)**2)
            al=(y>.05)&(y<.15);ln=np.sin(y*2*np.pi/.0125)
            c[(y>.108)&(y<.118)]=(168,14,18)
        c*=(1+np.clip(cv*90,-.3,.2)+.05*n2+.05*n1)[...,None]
        col[mk]=c[mk];h[mk]=hh[mk];M|=mk
    return pad(np.clip(col,0,255),M,10).astype('u1'),nmap(h*M,M,1.3)
def helm_tex(ts=1024):
    u=(np.arange(ts)+.5)/ts;az=(u*2*np.pi-np.pi)[None]+np.zeros((ts,1));el=(np.pi/2-u*2.42)[:,None]+np.zeros((1,ts));px=.004
    e=lambda d:np.clip(d/px+.5,0,1);c=np.zeros((ts,ts,3),'f4')+(232,232,230);h=np.zeros((ts,ts),'f4')
    def lay(k,a): nonlocal c;c=c*(1-a[...,None])+np.array(k,'f4')*a[...,None]
    top=abs(np.sin(az)*np.cos(el)) # pas przez środek czaszy
    lay((24,24,27),e(.52-top)*e(el-.62));lay((168,14,18),e(.44-top)*e(el-.62));bkm=abs(az)>1.45
    lay((24,24,27),e(.52-top)*e(el+.75)*bkm);lay((168,14,18),e(.44-top)*e(el+.75)*bkm)
    low=el+.42+.20*np.cos(az);lay((24,24,27),e(-low+.035));lay((168,14,18),e(-low))
    # szyba z uszczelką
    vz=lambda g:np.minimum(np.minimum(1.27+g-abs(az),.555+g-el),el-(-.215+.06*np.maximum(0,np.cos(az))-g))
    lay((18,18,20),e(vz(.045)));gl=e(vz(0.));lay((14,16,22),gl);g2=np.clip((el-.05)/.5,0,1);c+=gl[...,None]*g2[...,None]*np.array([26,34,52],'f4')
    lay((235,235,235),e(vz(-.0))*e(el-.445));T=label('PIT CREW',120)
    x=az;c,_=stamp(c,(abs(az)<.6),x,el*1.0,0,.500,.52,T,(168,14,18))
    for k in(1,-1):
        d=np.sqrt(((az*k-1.40)*np.cos(.12))**2+(el-.13)**2);lay((40,40,44),e(.13-d));lay((150,152,156),e(.052-d));h-=3*np.exp(-((d-.13)/.008)**2)
        vt=np.minimum(.072-abs(abs(az)-.32),.10-abs(el-.98));lay((18,18,20),e(vt)*(az*k>0))
        c=logo(c,(abs(az*k-2.15)<.55),(az-k*2.12),el,0,.12,.80,'fr_black.png')
    for j in(-1,0,1): lay((18,18,20),e(np.minimum(.13-abs(az),.012-abs(el+.62-j*.04))))
    lay((26,26,28),e(-(el+.80)));h-=2*np.exp(-(vz(.045)/.01)**2)
    return np.clip(c,0,255).astype('u1'),nmap(h,np.ones((ts,ts),bool),1.2),vz(0.)
def dds(img,name,comp='dxt1'):
    Image.fromarray(img).save('out/t.png');subprocess.run(['convert','out/t.png','-define','dds:compression=%s'%comp,'-define','dds:mipmaps=%d'%(int(np.log2(img.shape[0]))-1),'out/'+name],check=True)
    d=bytearray(open('out/'+name,'rb').read());return bytes(d)
if __name__=='__main__':
    import pickle
    a,an=suit_tex();b,bn=gear_tex();c,cn,vz=helm_tex()
    pal=np.zeros((64,64,3),'u1')
    for i,k in enumerate(((214,84,14),(28,28,30),(150,152,156),(58,58,62))): pal[:,i*16:(i+1)*16]=k
    # szyba jako osobna siatka
    ts=vz.shape[0];ct=HELM['T'][HELM['I']].mean(1);inside=vz[np.clip((ct[:,1]*ts).astype(int),0,ts-1),np.clip((ct[:,0]*ts).astype(int),0,ts-1)]>-.02
    pickle.dump(dict(SUIT=SUIT,GLOVE=GLOVE,BOOT=BOOT,HOOD=HOOD,HELM=HELM,GUN=GUN,vis=inside,a=a,an=an,b=b,bn=bn,c=c,cn=cn,pal=pal,RIG=RIG,PAR=PAR,A=A,REST=REST,ROT=ROT),open('out/m.pkl','wb'))
    from shot import *
    G=lambda x,t,nm,sp_:(x['P'],x['N'],x['T'],x['Tg'],x['I'],t,nm,sp_,False)
    it=[G(SUIT,a,an,.05),G(GLOVE,b,bn,.08),G(BOOT,b,bn,.15),G(HOOD,b,bn,.03),G(HELM,c,cn,.8)]
    r=[shot(it,(1.2,1.3,3.0),(0,.92,0),1250),shot(it,(-.35,1.55,-1.5),(0,1.4,-.05),1500),shot(it,(.55,1.8,1.2),(0,1.5,.05),1500),shot(it,(.9,.4,1.3),(.1,.3,.05),1100)]
    cv2.imwrite('t2.png',np.hstack(r)[...,::-1]);cv2.imwrite('tex.png',np.hstack([cv2.resize(q,(700,700)) for q in(a,an,b,c)])[...,::-1])
