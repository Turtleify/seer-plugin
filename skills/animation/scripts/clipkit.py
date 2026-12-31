# Writes smooth clips from a few keys, for rig.py. Copy it next to rig.py and your set file, then in the set file:
#   from clipkit import *; import clipkit
#   BODY,SHAFT,PROPS=...                     as rig.py explains
#   FR,FL=(.4,-.6,0,-50,0,0),(-.2,.5,0,-10,0,0)         where the feet stand in the guard
#   def stance(t): return dict(BASE,...)       the guard, breathing
#   clipkit.stance,clipkit.FR,clipkit.FL=stance,FR,FL    before the first clip()
#   HOME={the guard's channels without rf, lf}
#   S_Hit=clip(.6,[(0,HOME),(.07,dict(..)),(.12,dict(..)),(.6,d(HOME,_home=1))],R=[(lift,land,(x,y,yaw),height)],events=[(.12,"hit")],info=dict(next=.35))
# _home=1 on the last key: the clip ends drifting into the guard. start=(OtherClip,time): it takes over exactly there, speed included.
# w in keys = the right hand on the shaft, not the shaft's middle.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import math
import numpy as np
from mathutils import Matrix as M,Vector as V
RZ=lambda d:M.Rotation(math.radians(d),3,'Z'); RX=lambda d:M.Rotation(math.radians(d),3,'X'); RY=lambda d:M.Rotation(math.radians(d),3,'Y')
def D(az,el=0): a,e=math.radians(az),math.radians(el); return (math.sin(a)*math.cos(e),math.cos(a)*math.cos(e),math.sin(e)) # 0 ahead, 90 right, -90 left
d=lambda k,**x:dict(k,**x)
s=lambda t,T,a=1,p=0:a*math.sin(2*math.pi*(t/T+p))
# ---------------------------------------------------------------- how a clip is written
# Keys hold the rig's channels plus tn: a turn on the feet (+ left) that carries body and spear but leaves the feet where they stand.
# wd is only a direction; the roll of the blades is solved so that the edge leads every cut, and `we` pins it where wanted.
# R / L: the feet, as plants: (lift, land, (x,y,yaw[,pitch,height]), arc). They never slide between plants. Body leads, gaze and free hands trail.
# ra / la: 0 the foot stands on its plant, 1 it goes with the turning body as rl / ll (x, y, height, yaw, pitch, roll), for sweeps and leaps.
# start=(clip,time): begins exactly in that pose and with that speed.
BASE=dict(pel=(0,0,-.3),pelr=(0,0,0),ch=(0,0,0),look=(0,0,0),rh=(.8,.5,2.4),lh=(-.8,.5,2.4),rp=(.7,-.6,-.6),lp=(-.7,-.6,-.6),w=(0,.8,2.6),wd=(0,0,1),we=(0,1,0),
    rg=0,lg=-.5,rw=1,lw=0,rf=(.4,0,0,-10,0,0),lf=(-.4,0,0,10,0,0),mv=0,up=0,sp=0,fl=(0,0),tw=0,piv=0,m=0,tn=0,ra=0,la=0,rl=(.35,0,0,-5,20,0),ll=(-.35,0,0,5,20,0))
LAG=dict(pel=-.012,pelr=-.018,look=.02,rh=.03,lh=.03)
def spl(ks,t,k=2.2):
    n=len(ks)
    if t<=ks[0][0]: return ks[0][1]
    if t>=ks[-1][0]: return ks[-1][1]
    i=0
    while ks[i+1][0]<=t: i+=1
    t0,p0=ks[i]; t1,p1=ks[i+1]; h=t1-t0; u=(t-t0)/h
    def tan(j):
        if j==0 or j==n-1: return 0*p0
        ha,hb=ks[j][0]-ks[j-1][0],ks[j+1][0]-ks[j][0]; a=(ks[j][1]-ks[j-1][1])/ha; b=(ks[j+1][1]-ks[j][1])/hb; m=(a*hb+b*ha)/(ha+hb)
        l=k*min(np.linalg.norm(a),np.linalg.norm(b)); g=np.linalg.norm(m); return m*(l/g) if g>l else m
    return (2*u**3-3*u*u+1)*p0+(u**3-2*u*u+u)*h*tan(i)+(-2*u**3+3*u*u)*p1+(u**3-u*u)*h*tan(i+1)
six=lambda p:np.array((p[0],p[1],p[4] if len(p)>4 else 0,p[2],p[3] if len(p)>3 else 0,p[5] if len(p)>5 else 0),float)
def feet(p0,steps,t):
    for a,b,q,h in steps:
        q=six(q)
        if t<a: return p0
        if t<b:
            u=(t-a)/(b-a); e=u*u*(3-2*u); r=p0+(q-p0)*e
            if h: r[2]+=h*math.sin(math.pi*u)**1.0*(1.25-.5*u); r[4]+=min(1,h*2.5)*(42*math.sin(math.pi*min(1,u*1.5))-14*math.sin(math.pi*max(0,u*2-1)))
            return r
        p0=q
    return p0
def ease(a,b,t): u=min(1,max(0,(t-a)/(b-a))); return u*u*(3-2*u)
def raw(c,t): return c["raw"](t)
def norm(c,mv,tn,sp,fl):
    c=dict(c); c["mv"]=c["mv"]-mv; c["tn"]=c["tn"]-tn; c["sp"]=c["sp"]-sp; c["fl"]=(c["fl"][0]-fl[0],c["fl"][1]-fl[1]); turn=360*round((tn+sp)/360)
    for k in("rf","lf"): f=c[k]; c[k]=(f[0],f[1]-mv,f[2],f[3]-(360*round(tn/360)),f[4],f[5])
    return c
from mathutils import Quaternion as Q
import json
_b=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'body.json'))); _j={k:(V((j[2][0],-j[2][2],j[2][1])),V((j[3][0],-j[3][2],j[3][1]))) for k,j in _b["joints"].items()}
ELBOW=(((.4,.6,-.7),(.6,-.5,-.6)),((0,1,0),(.7,0,-.7)),((0,0,1),(.9,.45,0)),((0,-.6,.8),(.7,.6,.4)),((0,-1,0),(.7,0,.5)),((.3,-.7,-.7),(.6,-.6,.4)),((1,0,0),(0,-.6,-.7)),((1,0,.8),(.4,-.6,-.6)),((-1,.4,0),(.3,.7,-.6)),((-.6,.3,.9),(.8,.6,0)),((0,0,-1),(.5,-.9,0))) # (where the hand is, where the elbow then points), blended: no flips when a hand passes over the head
ypr=lambda a:RZ(a[0])@RX(-a[1])@RY(a[2]); soft=lambda L:1 if L<.8 else (.8+.32*math.tanh((L-.8)/.32))/L # an arm never locks straight
def arms(c): # hands stay within an arm's length of their shoulder, and the elbows hang where a real arm would carry them
    Rp=ypr(c["pelr"]); Rc=Rp@ypr(c["ch"]); P=V(c["pel"])+V((0,0,_b["height"]))+_j["Root"][0]-Rp@_j["Root"][1]; P=P+Rp@_j["Waist"][0]-Rc@_j["Waist"][1]; zd=V(c["wd"]).normalized()
    if c.get("m",0)<.5: c["w"]=tuple(V(c["w"])-zd*c["rg"]) # in a clip, w is where the RIGHT HAND is; from here on it is the middle of the shaft
    sh={k:P+Rc@_j[n+"Shoulder"][0] for k,n in(("r","Right"),("l","Left"))}
    if c.get("m",0)<.5 and max(c["rw"],c["lw"])>.02:
        push=V((0,0,0)); tot=0
        for k in"rl":
            if c[k+"w"]>.02: v=V(c["w"])+zd*c[k+"g"]-sh[k]; push+=c[k+"w"]*v*(soft(v.length)-1); tot+=c[k+"w"]
        c["w"]=tuple(V(c["w"])+push/max(1,tot)*min(1,max(c["rw"],c["lw"])))
    for k,x in(("r",1),("l",-1)):
        h=V(c[k+"h"]); v=(h-sh[k])*1.2; h=sh[k]+v*soft(v.length); c[k+"h"]=tuple(h)
        if c.get("m",0)<.5: h=h.lerp(V(c["w"])+zd*c[k+"g"],c[k+"w"])
        u=(Rc.transposed()@(h-sh[k])).normalized(); b=V((0,0,0))
        for q,e in ELBOW: b+=V((e[0]*x,e[1],e[2])).normalized()*math.exp(5*u.dot(V((q[0]*x,q[1],q[2])).normalized()))
        b=b.normalized()-.7*(Rc.transposed()@zd)*(c[k+"w"] if c.get("m",0)<.5 else 0) # the elbow also keeps to the far side of the hand from where the shaft points, or the wrist would have to break
        c[k+"p"]=tuple(b.normalized())
    return c
def turned(c):
    c=arms(dict(c)); a=c.pop("tn")
    if a:
        Z=RZ(a)
        for k in("pel","w","wd","we","rh","lh"): c[k]=tuple(Z@V(c[k]))
        for k in("pelr","look"): c[k]=(c[k][0]+a,*c[k][1:])
    return c
def clip(dur,keys,start=None,R=None,L=None,loop=False,lag=1,show=None,fps=60,k=2.2,settle=(),**meta):
    tr={}; ks=[(t,dict(x)) for t,x in keys]; end=ks[-1][1].pop("_home",0); [x.pop("_home",0) for _,x in ks]
    if start:
        c0,t0=start; a=raw(c0,t0); T=360*round(a["tn"]/360); P=360*round(a["sp"]/360); F=[360*round(x/360) for x in a["fl"]]; at0=norm(a,a["mv"],T,P,F)
        g=norm(raw(c0,t0-.03) if t0>.03 or c0.get("loop") else a,a["mv"],T,P,F); g["tw"]=at0["tw"]=0
        ks=[(t,x) for t,x in ks if t>0 or not x]; ks=[(-.03,g),(0,at0)]+ks
    else: ks=[(0,d(BASE,**ks[0][1]))]+ks[1:]
    if end: # the guard at the end is not a halt: its slow drift has begun, and each foot takes its last small step into place
        z=stance(.03); ks.append((dur+.03,{c:z[c] for c in("pel","pelr","ch","look","w","wd","lh")})); g=lambda c:([x[c] for t,x in ks if c in x and t<=dur] or [0])[-1]
        def rest(P,o,T):
            P=list(P); q=(T[0],T[1]+g("mv"),T[3]+360*round(g("tn")/360),T[4]); h=P[-1] if P else (0,0,ks[1 if start else 0][1][o],0)
            if P and (P[-1][0]>.5*dur or o in settle): P[-1]=(*P[-1][:2],q,P[-1][3])
            elif abs(h[2][0]-q[0])+abs(h[2][1]-q[1])>.04 or P: P.append((max(dur-.36,at+.01),0,q,.09)); P[-1]=(P[-1][0],min(P[-1][0]+.2,dur-.02),q,.09)
            return P
        if R is not None or L is not None:
            at=max([p[1] for p in (L or [])] or [0]); R=rest(R or [],"rf",FR); at=max([p[1] for p in R] or [0]); L=rest(L or [],"lf",FL)
    pins=[(t,x["we"]) for t,x in ks if "we" in x and t>=0]; r0=np.array(ks[1 if start else 0][1]["rf"],float); l0=np.array(ks[1 if start else 0][1]["lf"],float)
    if loop: ks=[(t+o*dur,x) for o in(-1,0,1) for t,x in ks if t<dur-1e-6]+[(2*dur,ks[0][1])]
    for t,x in ks:
        for c,y in x.items():
            if c!="we": tr.setdefault(c,[]).append((t,np.array(y if hasattr(y,"__len__") else [y],float)))
    q=None; Qs=[] # the shaft's direction, carried from key to key along the shortest way
    for t,v in sorted(tr["wd"],key=lambda x:x[0]):
        v=V(v).normalized(); q=(V((0,0,1)).rotation_difference(v) if q is None else (q@V((0,0,1))).rotation_difference(v)@q); Qs.append((t,np.array(q)))
    for c in tr: tr[c].sort(key=lambda x:x[0])
    def body(t):
        o={}
        for c,x in tr.items():
            if c=="wd": continue
            if c=="m": o[c]=float([y for a,y in x if a<=max(t,0)+1e-6][-1][0]); continue
            l=0 if loop or not lag else LAG.get(c,0)*lag*ease(0,.14,t)*(1-ease(dur-.12,dur,t)); hold=c in("rw","lw","rg","lg","mv","rf","lf","ra","la")
            y=spl(x,t-l,1 if hold else k); o[c]=float(y[0]) if len(y)==1 else tuple(map(float,y))
        if R: o["rf"]=tuple(map(float,feet(r0,R,t)))
        if L: o["lf"]=tuple(map(float,feet(l0,L,t)))
        for f,g,h in(("rf","rl","ra"),("lf","ll","la")):
            u=min(1,max(0,o.pop(h,0))); p=o.pop(g,BASE[g])
            if u>0: v=RZ(o.get("tn",0))@V((p[0],p[1],0)); q=(v.x,v.y+o.get("mv",0),p[2],p[3]+o.get("tn",0),p[4],p[5]); o[f]=tuple(a+(b-a)*u for a,b in zip(o.get(f,BASE[f]),q))
        for h in("rw","lw"): o[h]=min(1,max(0,o[h]))
        y=spl(Qs,t,3); y=y/np.linalg.norm(y); o["wd"]=tuple(Q(y)@V((0,0,1))); return o
    n=round(dur*120); G=[body(i/120) for i in range(n+1)]; B=[RZ(c["tn"]+c["sp"])@RX(-c["fl"][0])@RY(c["fl"][1])@RZ(c["tw"]) for c in G]; dw=[b@V(c["wd"]) for b,c in zip(B,G)]
    ref=[]; r=None; A=np.zeros(n+1); W=np.zeros(n+1); last=0
    for i in range(n+1):
        z=V(G[i]["wd"]); r=z.orthogonal() if r is None else pz.rotation_difference(z)@r; r=(r-z*r.dot(z)).normalized(); pz=z; ref.append(r.copy())
    ang=lambda i,e:math.atan2(V(G[i]["wd"]).cross(ref[i]).dot(V(e)),ref[i].dot(V(e)))
    first=ang(0,pins[0][1]) if pins else 0; last=first
    for i in range(n+1):
        v=(dw[min(i+1,n)]-dw[max(i-1,0)])*60; v=B[i].transposed()@v; sp=v.length; w=min(1,max(0,sp-3)/12)**2
        a=ang(i,v) if sp>.01 else last; a=last+(a-last+math.pi)%(2*math.pi)-math.pi
        if w>.02: last=a
        A[i]=a; W[i]=w+1e-4
    if not pins or loop: pass
    for t,e in pins:
        i=min(n,round(t*120)); near=A[i] if W[i]>.02 else first if i==0 else A[max([j for j in range(i+1) if W[j]>.02] or [0])]
        a=ang(i,e); A[i]=near+(a-near+math.pi)%(2*math.pi)-math.pi if i else first; W[i]=400
    D2=np.diff(np.eye(n+1),2,axis=0); D1=np.diff(np.eye(n+1),axis=0)
    if len(pins) or loop:
        if loop: A[n]=ang(n,pins[0][1])+2*math.pi*round((A[n-1]-ang(n,pins[0][1]))/2/math.pi); W[n]=400
    th=np.linalg.solve(np.diag(W)+900*D2.T@D2+2*D1.T@D1,W*A); E=[tuple(x*math.cos(a)+V(c["wd"]).cross(x)*math.sin(a)) for x,a,c in zip(ref,th,G)]
    def rw(t):
        if loop: t=t%dur if abs(t-dur)>1e-6 else t
        c=dict(BASE,**body(t)); [c.pop(k) for k in('ra','la','rl','ll')]; f=min(max(t*120,0),n); i=min(int(f),n-1); u=f-i; c["we"]=tuple(V(E[i]).lerp(V(E[i+1]),u).normalized()); return c
    o=dict(dur=dur,at=lambda t:turned(rw(t)),raw=rw,loop=loop,fps=fps,**meta)
    o["events"]=sorted(meta.get("events",[]),key=lambda e:e[0])
    if show: o["show"]=show
    return o
def spin(t0,t1,d0,ax,deg,e0=0,e1=0): # the shaft wheels about ax (seen with ax towards you: + is anticlockwise); e0, e1 soften start and end (0..1)
    n=max(1,math.ceil(abs(deg)/50)); f=lambda u:u+(e0*(u*u-u)*(1-u)-e1*(u*u-u)*u)
    return [(t0+(t1-t0)*i/n,dict(wd=tuple(M.Rotation(math.radians(deg*f(i/n)),3,V(ax))@V(d0)))) for i in range(n+1)]
def ring(t0,t1,at,ax,deg): return spin(t0,t1,at,ax,deg)
G=lambda tn,x,y,yaw,mv=0,p=0,z=0:(*(lambda v:(v.x,v.y+mv))(RZ(tn)@V((x,y,0))),yaw+tn,p,z) # a foot plant given as the turned body sees it
