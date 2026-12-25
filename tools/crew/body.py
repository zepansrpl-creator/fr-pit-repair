import json,numpy as np
from collections import defaultdict
B='/home/claude/mh/m/makehuman/data/'
V=[];VT=[];F=[];FT=[];grp=defaultdict(list);g=None
for l in open(B+'3dobjs/base.obj'):
    p=l.split()
    if not p: continue
    if p[0]=='v': V.append([float(x) for x in p[1:4]])
    elif p[0]=='vt': VT.append([float(x) for x in p[1:3]])
    elif p[0]=='g': g=p[1]
    elif p[0]=='f':
        a=[x.split('/') for x in p[1:]]
        grp[g].append(len(F));F.append([int(x[0])-1 for x in a]);FT.append([int(x[1])-1 if len(x)>1 and x[1] else 0 for x in a])
V=np.array(V);VT=np.array(VT)
def target(n,k=1):
    for l in open(B+'targets/macrodetails/'+n+'.target'):
        if l[0]=='#': continue
        p=l.split()
        if len(p)==4: V[int(p[0])]+=k*np.array([float(x) for x in p[1:]])
target('caucasian-male-young');target('universal-male-young-averagemuscle-averageweight',.6);target('universal-male-young-maxmuscle-averageweight',.4)
sk=json.load(open(B+'rigs/default.mhskel'));wt=json.load(open(B+'rigs/default_weights.mhw'))['weights']
J={k:V[v].mean(0) for k,v in sk['joints'].items()}
bones=sk['bones']
body=grp['body'];used=np.unique([i for f in body for i in F[f]])
lo,hi=V[used].min(0),V[used].max(0);S=1.80/(hi[1]-lo[1]);off=np.array([0,lo[1],0])
tr=lambda p:(p-off)*S
V=tr(V);J={k:tr(v) for k,v in J.items()}
head=lambda b:J[bones[b]['head']]
tail=lambda b:J[bones[b]['tail']]
if __name__=='__main__':
    print(S,lo,hi,len(used),len(body),VT.min(0),VT.max(0))
    for b in bones: print(b,bones[b]['parent'],head(b).round(3),end=' | ')
