import numpy as np,ctypes,cv2
R=ctypes.CDLL('/home/claude/crewmodel/ren2.so');fp=ctypes.POINTER(ctypes.c_float);ip=ctypes.POINTER(ctypes.c_int);up=ctypes.POINTER(ctypes.c_ubyte)
def shot(items,eye,tgt,fov=700,w=700,h=900,ss=2,bg=(168,172,176)):
    w*=ss;h*=ss;img=np.zeros((h,w,3),'f4')+np.array(bg,'f4');zb=np.zeros((h,w),'f4');e=np.array(eye,float);L=np.array(tgt)-e;L/=np.linalg.norm(L);S=np.cross(L,[0,1,0]);S/=np.linalg.norm(S);S=-S*-1;U=np.cross(S,L)
    cam=np.array([*e,*S,*U,*L],'f4')
    for P,N,T,Tg,I,tex,nm,spec,cull in items:
        P,N,T,Tg=[np.ascontiguousarray(x,'f4') for x in(P,N,T,Tg)];I=np.ascontiguousarray(I,'i4');tex=np.ascontiguousarray(tex,'u1');nm=None if nm is None else np.ascontiguousarray(nm,'u1')
        R.draw(P.ctypes.data_as(fp),N.ctypes.data_as(fp),T.ctypes.data_as(fp),Tg.ctypes.data_as(fp),I.ctypes.data_as(ip),len(I),tex.ctypes.data_as(up),nm.ctypes.data_as(up) if nm is not None else None,tex.shape[0],cam.ctypes.data_as(fp),ctypes.c_float(fov*ss),w,h,img.ctypes.data_as(fp),zb.ctypes.data_as(fp),ctypes.c_float(spec),ctypes.c_float(1 if cull else 0))
    img=np.clip(img,0,255).astype('u1');return cv2.resize(img,(w//ss,h//ss),interpolation=cv2.INTER_AREA)
