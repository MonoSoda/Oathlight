import json,sys,heapq,numpy as np
D='/tmp/claude-0/s/473829525900/scratchpad/dec/'
kind=sys.argv[1]; goal=1480 if kind in('ogre','wolf_beast') else 595
d=np.array(json.load(open(D+kind+'.json')))
ids={};P=[];F=[]
for i in range(0,len(d),3):
    f=[]
    for q in d[i:i+3]:
        key=tuple(np.round(q[:3]/0.0015).astype(int))
        if key not in ids: ids[key]=len(P);P.append(q[:3].copy())
        f.append(ids[key])
    if len(set(f))==3: F.append([f,i])
P=np.array(P)
W=np.ones(len(F))
for j,(f,i) in enumerate(F):
    r,g,b=d[i][6:9]
    if .12<d[i][11]<.28: W[j]=150
    elif kind=='orc' and b>r*1.15 and b>g*1.8: W[j]=30
if kind=='ogre':
    S=2.15
    for j,(f,i) in enumerate(F):
        r,g,b=d[i][6:9];y=d[i][1]/S
        cloth=(b>r*1.15 and b>g*1.8) or (r>b*1.4 and r<.5)
        if cloth and y<.8: W[j]=40
        elif d[i][9]==0 and y>1.46 and abs(d[i][0])/S<.27 and d[i][2]/S>.1: W[j]=25
    done=set()
    for j,(f,i) in enumerate(F):
        if W[j]==40:
            for v in f:
                if v not in done:
                    done.add(v);q=P[v]*[1,0,1];P[v]+=q/(np.linalg.norm(q)+1e-9)*.07
Q=np.zeros((len(P),4,4));VF=[set() for _ in P];ed={}
def nor(f):
    return np.cross(P[f[1]]-P[f[0]],P[f[2]]-P[f[0]])
for j,(f,i) in enumerate(F):
    n=nor(f);a=np.linalg.norm(n)
    if a<1e-12: continue
    n/=a;pl=np.append(n,-n@P[f[0]]);K=np.outer(pl,pl)*a*W[j]
    for v in f: Q[v]+=K;VF[v].add(j)
    for a1,b1 in((0,1),(1,2),(2,0)): ed.setdefault(tuple(sorted((f[a1],f[b1]))),[]).append((n,W[j]))
for (a,b),l in ed.items():
    if len(l)==1:
        e=P[b]-P[a];n=np.cross(l[0][0],e);m=np.linalg.norm(n)
        if m<1e-9: continue
        n/=m;pl=np.append(n,-n@P[a]);K=np.outer(pl,pl)*(e@e)*2*l[0][1]
        Q[a]+=K;Q[b]+=K
ver=[0]*len(P);alive=[bool(x) for x in VF];live=[len(set(f))==3 for f,_ in F];cnt=sum(live)
def push(a,b):
    q=Q[a]+Q[b];L=((P[a]-P[b])**2).sum()
    ca,cb=(np.append(P[v],1)@q@np.append(P[v],1) for v in(a,b))
    # Kopf und Gesicht schonen
    w=1
    if ca<=cb: heapq.heappush(h,(w*ca+L*1e-5,b,a,ver[b],ver[a]))
    else: heapq.heappush(h,(w*cb+L*1e-5,a,b,ver[a],ver[b]))
h=[]
for a,b in ed: push(a,b)
while cnt>goal and h:
    c,u,v,vu,vv=heapq.heappop(h)
    if not(alive[u] and alive[v]) or ver[u]!=vu or ver[v]!=vv: continue
    bad=False
    for j in VF[u]:
        f=F[j][0]
        if v in f: continue
        n0=nor(f);g=[v if x==u else x for x in f];n1=nor(g)
        if n0@n1<0.15*np.linalg.norm(n0)*np.linalg.norm(n1): bad=True;break
    if bad: continue
    for j in list(VF[u]):
        f=F[j][0]
        if v in f:
            live[j]=False;cnt-=1
            for x in f: VF[x].discard(j)
        else: F[j][0]=[v if x==u else x for x in f];VF[v].add(j)
    alive[u]=False;Q[v]+=Q[u];ver[v]+=1
    for x in {x for j in VF[v] for x in F[j][0]}-{v}: push(x,v)
out=[];near={}
for j,(f,i) in enumerate(F):
    if not live[j]: continue
    for c in range(3):
        q=d[i+c].copy();q[:3]=P[f[c]]
        q[3:6]/=np.linalg.norm(q[3:6])+1e-9
        near.setdefault(f[c],[]).append((j,q[3:6].copy()))
        out.append((f[c],j,q))
new=[]
for v,j,q in out:
    g=nor(F[j][0]);g/=np.linalg.norm(g)+1e-12
    if g@q[3:6]<0: g=-g
    m=np.zeros(3);base=q[3:6]*.5+g*.5
    for k,n in near[v]:
        if n@base>.45: m+=n
    if np.linalg.norm(m)>1e-6: q=q.copy();q[3:6]=m/np.linalg.norm(m)
    new.append(q)
out=np.array(new);out[:,1]-=max(-9,out[:,1].min());out[:,10]*=out[:,9]!=0
json.dump(out.round(4).tolist(),open(D+kind+'.out','w'));print(kind,len(d)//3,cnt)
