# Seer's animation rig: poses any Roblox R15 body, with real hands on real weapons. Runs inside Blender.
#   blender -b --factory-startup -P rig.py -- <set.py> <clips|all> [sheet|bake|blend] [frames=0,.1] [views=25,115,205] [dx=6] [tag=_x]
# The set file holds BODY (json measured in Studio, see SKILL.md), PROPS and CLIPS. A clip says WHERE things are, in studs:
# x right, y forward, z up, ground 0. Angles in degrees: yaw + left, pitch + forward, roll + right. This file solves the joints.
#   pel, pelr, ch, look   hips moved from standing; hips, chest (added to the hips) and gaze turned
#   rf, lf                feet: x, y, height, yaw, pitch (+ on the toe), roll. In the world: mv (studs travelled) is taken off
#   w, wd, we             two-handed weapon: its grip point, where its shaft points, where its edge points
#   rg, lg, rw, lw        where on the shaft each hand holds, and whether it does (1) or is free (0, then rh / lh)
#   rh, rd, re, lh, ld, le  a weapon in each hand: hand, blade direction, edge direction
#   rp, lp                where the elbows point, seen from the chest
#   up, sp, fl, tw, piv   the whole body: off the ground, spun (+ left), fallen (forward, right), rolled about its own length, turning point above the hips
# Weapons and hands are eased out of the body, and feet out of the floor, by themselves; the report shows what is left.
# Optional in the set file: BLADES=[(y,z),..], outline points of the weapon's head, kept out of the body as well as the shaft.
#   m                     0 two-handed weapon, 1 one in each hand (steps, never blends)
import bpy,json,math,os,sys,importlib.util
import numpy as np
from mathutils import Matrix as M,Vector as V,Quaternion as Q
v=lambda *a:V(a); r=math.radians; I=M.Identity(3)
S=M(((1,0,0),(0,0,-1),(0,1,0)))
rb=lambda m:S.transposed()@m@S
RX=lambda d:M.Rotation(r(d),3,'X'); RY=lambda d:M.Rotation(r(d),3,'Y'); RZ=lambda d:M.Rotation(r(d),3,'Z')
ypr=lambda a:RZ(a[0])@RX(-a[1])@RY(a[2])
def D(az,el): a,e=r(az),r(el); return (math.sin(a)*math.cos(e),math.cos(a)*math.cos(e),math.sin(e)) # az 0 ahead, 90 right, -90 left
ORDER=("Root","Waist","Neck","RightShoulder","RightElbow","RightWrist","LeftShoulder","LeftElbow","LeftWrist","RightHip","RightKnee","RightAnkle","LeftHip","LeftKnee","LeftAnkle")
def frame(a,b):
    x=a.normalized(); y=(b-x*b.dot(x)); y=y.normalized() if y.length>1e-6 else x.orthogonal().normalized(); return M((x,y,x.cross(y))).transposed()
def prop(d,e): # a weapon's rotation: its own +z along d, +y along e
    z=V(d).normalized(); e=V(e); y=(e-z*e.dot(z)); y=y.normalized() if y.length>1e-6 else z.orthogonal().normalized(); return M((y.cross(z),y,z)).transposed()
def setup(body):
    global C0,C1,PAR,H0,AU,AL,LU,LL,SIZE,TOE,HEEL,SOLE
    J=body["joints"]; b=lambda p:v(p[0],-p[2],p[1])
    C0={k:b(j[2]) for k,j in J.items()}; C1={k:b(j[3]) for k,j in J.items()}; PAR={k:(j[0],j[1]) for k,j in J.items()}
    H0=body["height"]; SIZE={k:v(s[0],s[2],s[1]) for k,s in body["parts"].items()}
    AU={s:C0[s+"Elbow"]-C1[s+"Shoulder"] for s in("Right","Left")}; AL={s:C0[s+"Wrist"]-C1[s+"Elbow"] for s in("Right","Left")}
    LU={s:C0[s+"Knee"]-C1[s+"Hip"] for s in("Right","Left")}; LL={s:C0[s+"Ankle"]-C1[s+"Knee"] for s in("Right","Left")}
    f=SIZE["RightFoot"]; TOE,HEEL,SOLE=f.y*.32,-f.y*.45,f.z/2
def limb(P,target,a,b,pole,sgn,ax=None):
    d=target-P; L=d.length; f=lambda t:(a+RX(sgn*t)@b).length; lo,hi=0,150
    if L>=f(0): t=0
    elif L<=f(hi): t=hi
    else:
        for _ in range(28):
            m=(lo+hi)/2
            if f(m)>L: lo=m
            else: hi=m
        t=(lo+hi)/2
    ax=ax if ax else pole.cross(d) if sgn>0 else d.cross(pole)
    return frame(d,ax)@frame(a+RX(sgn*t)@b,v(1,0,0)).transposed(),sgn*t,max(0,L-f(0))
def clampq(m,deg):
    q=m.to_quaternion(); q=q if q.w>=0 else -q; an=2*math.acos(min(1,q.w)); k=min(1,r(deg)/an,(math.pi-an)/an*3) if an>1e-5 else 1
    return Q().slerp(q,k).to_matrix()
def inside(g,Pt,Rc,Ph,pad): # how deep a point is in the chest or head
    q=Rc.transposed()@(g-Pt); h=SIZE["UpperTorso"]/2; d=min(h[i]+pad-abs(q[i]) for i in range(3)); return max(d,SIZE["Head"].x*.5+pad-(g-Ph).length)
def away(ps,Pt,Rc,Ph,pad): # the shortest push, forward or sideways, that takes these points out of the chest and head
    h=SIZE["UpperTorso"]/2; best=v(0,0,0); hr=SIZE["Head"].x*.52+pad
    for g in ps:
        q=Rc.transposed()@(g-Pt); dx,dy,dz=(h[i]+pad-abs(q[i]) for i in range(3))
        if min(dx,dy,dz)>0:
            f=h.y+pad-q.y; o=Rc@v(0,f,0) if f<dx*3 or abs(q.x)<h.x*.6 else Rc@v(math.copysign(dx,q.x),0,0)
            if o.length>best.length: best=o
        e=g-Ph
        if e.length<hr:
            e=e if e.length>.05 else Rc@v(0,1,0); o=e.normalized()*(hr-e.length)
            if o.length>best.length: best=o
    return best
BLADES=[] # points on the weapon besides its shaft that must also stay out of the body: the set file's BLADES=[(y,z),..] (z along the shaft, y towards the edge)
def round_body(P,d,lo,hi,W): # the shortest push that takes the shaft past the body's own axis, and on which side of it the shaft is
    Pt,Rc=W["UpperTorso"]; a=W["LowerTorso"][0]-W["LowerTorso"][1]@v(0,0,.35); b=W["Head"][0]+W["Head"][1]@v(0,0,.3); e=b-a; L=e.length; e=e/L; nrm=d.cross(e)
    if nrm.length<.12: return v(0,0,0),None
    nn=nrm.normalized(); r=P-a; k=d.dot(e); D=1-k*k; t=(k*e.dot(r)-d.dot(r))/D; u=(e.dot(r)-k*d.dot(r))/D # along the shaft, along the body
    if not(lo<t<hi and 0<u<L): return v(0,0,0),None
    sd=r.dot(nn); q=Rc.transposed()@nn; need=math.hypot(.6*q.x,.4*q.y)+.14 if u<L-1 else .62
    return (nn*math.copysign(need-abs(sd),sd) if abs(sd)<need else v(0,0,0)),sd
def solve(c,sw=None):
    T={}; W={}; bad={}; seen={}; props={}; B=c.get("B",I); up=v(0,0,c["up"])
    def put(j,Rw,off=v(0,0,0)):
        p,ch=PAR[j]; Pp,Rp=W[p]; T[j]=Rp.transposed()@Rw; W[ch]=(Pp+Rp@(C0[j]+off)-Rw@C1[j],Rw)
    W["HumanoidRootPart"]=(v(0,0,H0),I); put("Root",B@ypr(c["pelr"]),V(c["pel"])); Rp=W["LowerTorso"][1]
    put("Waist",Rp@ypr(c["ch"])); Pt,Rc=W["UpperTorso"]; put("Neck",Rc@clampq(Rc.transposed()@(B@ypr(c["look"])),72))
    for s,k in(("Right","rf"),("Left","lf")):
        x,y,z,yaw,pit,rol=c[k]; y-=c["mv"]; Rf=B@RZ(yaw)@RX(-pit)@RY(rol)
        piv=v(0,TOE if pit>0 else HEEL,-SOLE); base=v(x,y,z)+RZ(yaw)@v(0,piv.y,0)
        if "B" in c: base=c["o"]+B@(base-c["o"])+up
        Fp=base-Rf@piv; L_=SIZE[s+"Foot"].y/2; Fp.z+=max(0,.02-min((Fp+Rf@v(0,q,-SOLE)).z for q in(-L_,L_))); ank=Fp+Rf@C1[s+"Ankle"]; hip=W["LowerTorso"][0]+Rp@C0[s+"Hip"]; out=.3 if s=="Right" else -.3
        R,t,miss=limb(hip,ank,LU[s],LL[s],B@RZ(yaw)@v(0,1,0)*.8+Rp@v(out,1,0)*.5+B@v(0,0,.15),-1)
        if miss>.04: bad[k]=round(miss,2)
        put(s+"Hip",R); put(s+"Knee",R@RX(t)); Rl=W[s+"LowerLeg"][1]; put(s+"Ankle",Rl@clampq(Rl.transposed()@Rf,65))
        P,R=W[s+"Foot"]; low=min((P+R@v(0,q,-SOLE)).z for q in(-SIZE[s+"Foot"].y/2,SIZE[s+"Foot"].y/2))
        if low<-.09: bad[k+" in floor"]=round(low,2)
    two=c["m"]<.5
    if two: Rw=prop(c["wd"],c["we"]); Pw=V(c["w"]); props["main"]=(Pw,Rw)
    for s,k,sg in(("Right","r",1),("Left","l",-1)):
        d=Rw@v(0,0,1) if two else V(c[k+"d"]).normalized(); g=V(c[k+"h"]); on=c[k+"w"] if two else 1
        if two: g=g.lerp(Pw+d*c[k+"g"],on)
        dp=inside(g,Pt,Rc,W["Head"][0],.08)
        if dp>.05: bad[k+" hand in body"]=round(dp,2)
        sh=Pt+Rc@C0[s+"Shoulder"]; pole=Rc@V(c[k+"p"]); ax=d*c["GRIP"][s]; Rh=None; wr=g
        for _ in range(8):
            R,t,miss=limb(sh,wr,AU[s],AL[s],pole,1,sw and Rc@sw[s]); Rl=R@RX(t); full=(Rl@v(0,1,0)).rotation_difference(ax)
            Rh=(Rl@clampq(Rl.transposed()@full.to_matrix()@Rl,62*on))
            wr=g+Rh@C1[s+"Wrist"]
        seen[s]=(Rc.transposed()@(wr-sh),V(c[k+"p"])) # (seen from the chest, so a spinning body doesn't disturb the elbows)
        if miss>.08: bad[k+"h"]=round(miss,2)
        put(s+"Shoulder",R); put(s+"Elbow",Rl); put(s+"Wrist",Rh)
        if two and k=="r" and on>.99: Pw=W["RightHand"][0]-d*c["rg"]; props["main"]=(Pw,Rw) # the weapon goes where the leading hand really is
        if not two: props[k]=(W[s+"Hand"][0],prop(c[k+"d"],c[k+"e"]))
    T["seen"]=seen; W["props"]=props
    if two: # the shaft may not pass through the body
        d=Rw@v(0,0,1); lo,hi=c["SHAFT"]; w=max(inside(Pw+d*(lo+(hi-lo)*i/40),Pt,Rc,W["Head"][0],.05) for i in range(41))
        if w>.12: bad["shaft in body"]=round(w,2)
    return T,W,bad
# ---------------------------------------------------------------- time
DEF=dict(pel=(0,0,-.3),pelr=(0,0,0),ch=(0,0,0),look=(0,0,0),rh=(.8,.5,2.4),lh=(-.8,.5,2.4),rd=(0,1,0),re=(0,0,-1),ld=(0,1,0),le=(0,0,-1),rp=(.7,-.6,-.6),lp=(-.7,-.6,-.6),
    w=(0,.8,2.6),wd=(1,0,.3),we=(0,1,0),rg=.4,lg=-.5,rw=1,lw=1,rf=(.4,0,0,-10,0,0),lf=(-.4,0,0,10,0,0),mv=0,up=0,sp=0,fl=(0,0),tw=0,piv=0,m=0)
PAIRS=dict(wd="we",rd="re",ld="le")
def curve(ks,t,hold=False):
    """Through every key on real key times. hold: no overshoot, for feet, travel and grips."""
    n=len(ks)
    if t<=ks[0][0]: return list(ks[0][1])
    if t>=ks[-1][0]: return list(ks[-1][1])
    i=max(i for i in range(n) if ks[i][0]<=t); t0,p0=ks[i]; t1,p1=ks[i+1]; h=t1-t0; u=(t-t0)/h
    def tan(j,k):
        if j==0 or j==n-1: return 0.
        ha,hb=ks[j][0]-ks[j-1][0],ks[j+1][0]-ks[j][0]; a=(ks[j][1][k]-ks[j-1][1][k])/ha; b=(ks[j+1][1][k]-ks[j][1][k])/hb
        m=(a*hb+b*ha)/(ha+hb); lim=3*min(abs(a),abs(b)) if a*b>0 else (0 if hold else .6)*min(abs(a),abs(b)); return max(-lim,min(lim,m))
    return [(2*u**3-3*u*u+1)*p0[k]+(u**3-2*u*u+u)*h*tan(i,k)+(-2*u**3+3*u*u)*p1[k]+(u**3-u*u)*h*tan(i+1,k) for k in range(len(p0))]
class Clip:
    def __init__(s,name,d,sett):
        s.name=name; s.d=d; s.dur=d["dur"]; s.loop=d.get("loop",False); s.fps=d.get("fps",30 if s.loop else 60); s.n=round(s.dur*s.fps); s.all=None
        s.const=dict(GRIP=dict(Right=d.get("grip",(1,1))[0],Left=d.get("grip",(1,1))[1]),SHAFT=sett.SHAFT)
        if "keys" in d:
            ks=[(t,dict(k)) for t,k in d["keys"]]
            if s.loop: ks=[(t+o*s.dur,k) for o in(-1,0,1) for t,k in ks[:-1]]+[(2*s.dur,ks[-1][1])]
            tr={}; last={}
            for t,k in ks:
                for a,b in PAIRS.items():
                    if a in k:
                        q=prop(k.pop(a),k.pop(b)).to_quaternion()
                        if a in last and q.dot(last[a])<0: q=-q
                        last[a]=q; tr.setdefault("q"+a,[]).append((t,list(q)))
                for x,y in k.items(): tr.setdefault(x,[]).append((t,list(y) if hasattr(y,"__len__") else [y]))
            s.tr=tr
    def c(s,t):
        c=dict(DEF)
        if "at" in s.d: c.update(s.d["at"](t))
        else:
            for k,ks in s.tr.items():
                if k[0]=="q" and k[1:] in PAIRS: q=Q(curve(ks,t)).normalized().to_matrix(); c[k[1:]],c[PAIRS[k[1:]]]=tuple(q.col[2]),tuple(q.col[1])
                elif k=="m": c[k]=[y for a,y in ks if a<=t+1e-6][-1][0]
                else: x=curve(ks,t,k in("rf","lf","mv","rw","lw","rg","lg")); c[k]=x[0] if len(x)==1 else x
        c.update(s.const); up,sp,fl,tw=c["up"],c["sp"],c["fl"],c["tw"]
        if up or sp or tw or any(fl):
            R=RZ(sp)@RX(-fl[0])@RY(fl[1])@RZ(tw); o=v(c["pel"][0],c["pel"][1],H0-.85+c["pel"][2]+c["piv"]); f=lambda p:tuple(o+R@(V(p)-o)+v(0,0,up))
            h_=v(0,0,-C0["Root"].z*-1+H0); c["pel"]=tuple(V(f(V(c["pel"])+h_))-h_) # turned about the hip joint itself
            for k in("rh","lh","w"): c[k]=f(c[k])
            for k in("wd","we","rd","re","ld","le"): c[k]=tuple(R@V(c[k]))
            c["B"]=R; c["o"]=o
        return c
    def poses(s):
        if s.all: return s.all
        cs=[s.c(i/s.fps) for i in range(s.n+1)]; n=len(cs); start=[dict(c) for c in cs]; lo,hi=s.const["SHAFT"]
        s.cross=[]; sg=1 # the shaft is led round the body along the shortest way, both blades too; s.cross = where the posed shaft goes from one side of the body to the other THROUGH it
        for it in range(7):
            push={k:np.zeros((n,3)) for k in("w","rh","lh")}; was=None
            for i,c in enumerate(cs):
                W=solve(c)[1]; Pt,Rc=W["UpperTorso"]; Ph=W["Head"][0]
                if c["m"]<.5:
                    d=V(c["wd"]).normalized(); o,sd=round_body(V(c["w"]),d,lo,hi,W); R_=prop(c["wd"],c["we"])
                    if sd is None: was=None
                    else:
                        if it==0 and was is not None and sd*was<0: s.cross.append(round(i/s.fps,2))
                        was=sd
                    b=away([V(c["w"])+o+R_@x for x in BLADES]or[V(c["w"])+o+d*(lo+(hi-lo)*j/20) for j in range(21)],Pt,Rc,Ph,.06); push["w"][i]=c.get("B",I).transposed()@(o+b) # (kept as the turning body sees it, or a spin would smear it)
                for k in("r","l"):
                    if c["m"]>.5 or c[k+"w"]<1: push[k+"h"][i]=c.get("B",I).transposed()@away([V(c[k+"h"])],Pt,Rc,Ph,.16)
            if not any(x.any() for x in push.values()): break
            for k,x in push.items():
                if not x.any(): continue
                m=np.linalg.norm(x,axis=1); r_=max(1,round(.05*s.fps)); y=x.copy(); at=lambda j:j%(n-1) if s.loop else min(max(j,0),n-1)
                for i in range(n): y[i]=x[max([at(j) for j in range(i-r_,i+r_+1)],key=lambda j:m[j])] # widen to the strongest push nearby, then soften
                y=np.array([np.mean([y[at(j)] for j in range(i-r_,i+r_+1)],axis=0) for i in range(n)])
                if k=="w": y*=np.array([min([1]+[max(0,abs(i/s.fps-t)-.03)/.1 for t in s.cross]) for i in range(n)])[:,None] # where it must cross (two frames of a fast sweep) it is left alone: no arm is jerked about
                y=np.array([np.mean([y[at(j)] for j in range(i-r_,i+r_+1)],axis=0) for i in range(n)])
                for i,c in enumerate(cs):
                    o=V(c[k])+c.get("B",I)@V(y[i])-V(start[i][k]); c[k]=tuple(V(start[i][k])+o*min(1,.9/max(o.length,1e-6))) # never far from what the clip asked for
        s.cs=cs; raw=[solve(c)[0]["seen"] for c in cs]; sw={}
        for side in("Right","Left"): # elbow hinges, evened out over the clip so an elbow never flips over in one frame
            ref=pd=None; A=[]; wt=[]; refs=[]
            for f in raw:
                d,pole=f[side]; d=d.normalized(); want=pole.cross(d); w=want.length/max(1e-6,pole.length)
                ref=d.orthogonal() if ref is None else pd.rotation_difference(d)@ref; ref=(ref-d*ref.dot(d)).normalized(); pd=d; refs.append((ref.copy(),d))
                a=math.atan2(want.dot(d.cross(ref)),want.dot(ref))
                if A: a=A[-1]+(a-A[-1]+math.pi)%(2*math.pi)-math.pi
                A.append(a); wt.append(w*w+.01)
            W_=np.array(wt); W_[0]=W_[-1]=60; k=(s.fps/60); D2=np.diff(np.eye(n),2,axis=0)*k*k; D1=np.diff(np.eye(n),axis=0)*k
            th=np.linalg.solve(np.diag(W_)+12*D2.T@D2+1*D1.T@D1,W_*np.array(A)); sw[side]=[x*math.cos(a)+d.cross(x)*math.sin(a) for (x,d),a in zip(refs,th)]
        s.all=[solve(c,{k:l[i] for k,l in sw.items()}) for i,c in enumerate(cs)]; return s.all
    def at(s,t): return s.poses()[min(round(t*s.fps),s.n)]
    def report(s):
        bad={}; hist={}; prev=None
        for i,(T,W,b) in enumerate(s.poses()):
            for k,x in b.items():
                if x and (k not in bad or abs(x)>abs(bad[k][0])): bad[k]=(x,round(i/s.fps,2))
            q={j:T[j].to_quaternion() for j in ORDER[1:]}
            if prev:
                for j in q: hist.setdefault(j,[]).append(math.degrees(2*math.acos(min(1,abs(q[j].dot(prev[j]))))))
            prev=q
        pops=[]
        for j,h in hist.items():
            for i,x in enumerate(h):
                near=max(h[i-1] if i else 0,h[i+1] if i+1<len(h) else 0)
                if x>32*60/s.fps and x>1.8*near or x>62*60/s.fps: pops.append("%s %.0f@%.2f"%(j,x,(i+1)/s.fps))
        seam=0
        if s.loop: a,b=s.poses()[0][0],s.poses()[-1][0]; seam=max(math.degrees((a[j].transposed()@b[j]).to_quaternion().angle) for j in ORDER); seam=round(min(seam,360-seam),1)
        print("CLIP",s.name,"worst:",bad,"POPS:",pops[:8],("seam %s"%seam) if s.loop else "",("SHAFT CROSSES BODY %s"%s.cross) if s.cross else "")
# ---------------------------------------------------------------- pictures and files
COL=dict(body=(150,152,160),right=(226,120,70),left=(70,130,226),dark=(40,42,52),face=(20,20,24),floor=(64,68,80))
def mat(n,rgb=None):
    m=bpy.data.materials.get(n)
    if not m:
        m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=(*[(x/255)**2.2 for x in rgb or COL[n]],1); b.inputs["Roughness"].default_value=.7
    return m
def boxes(name,bs,bev=0): # bs: (centre, size, rotation matrix, material)
    import bmesh
    bm=bmesh.new(); me=bpy.data.meshes.new(name); ms=[]
    for c,s,R,m in bs:
        if m not in ms: ms.append(m)
        g=bmesh.ops.create_cube(bm,size=1,matrix=M.Translation(c)@R.to_4x4()@M.Diagonal((*s,1))); fs={f for w in g["verts"] for f in w.link_faces}
        for f in fs: f.material_index=ms.index(m)
        if bev: bmesh.ops.bevel(bm,geom=list({e for f in fs for e in f.edges}),offset=min(s)*bev,segments=2,affect='EDGES',profile=.5)
    bm.to_mesh(me); bm.free()
    for m in ms: me.materials.append(m)
    return me
def meshes(sett):
    out={}
    for n,s in SIZE.items():
        if n=="HumanoidRootPart": continue
        k="right" if n.startswith("Right") else "left" if n.startswith("Left") else "dark" if n=="LowerTorso" else "body"; b=[(v(0,0,0),s,I,mat(k))]
        if n=="Head": b+=[(v(x,s.y/2,.08),v(.12,.06,.22),I,mat("face")) for x in(-.2,.2)]
        out[n]=boxes(n,b,.22 if n!="Head" else .2)
    for n,bs in sett.PROPS.items(): out["prop "+n]=boxes(n,[(V(c),V(s),RX(rx),mat("p%d_%d_%d"%tuple(rgb),rgb)) for c,s,rx,rgb in bs])
    return out
def placed(W,me):
    for n,m in me.items():
        if n.startswith("prop "):
            if n[5:] in W["props"]: yield n,m,W["props"][n[5:]]
        else: yield n,m,W[n]
m4=lambda P,R:M.Translation(P)@R.to_4x4()
def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; wo=bpy.data.worlds.new("W"); sc.world=wo; wo.use_nodes=True; wo.node_tree.nodes["Background"].inputs[0].default_value=(.5,.56,.68,1); wo.node_tree.nodes["Background"].inputs[1].default_value=.8
    s=bpy.data.lights.new("S","SUN"); s.energy=3; so=bpy.data.objects.new("S",s); so.rotation_euler=(r(40),r(-28),0); sc.collection.objects.link(so); return sc
def add(sc,n,me,mw): o=bpy.data.objects.new(n,me); o.matrix_world=mw; sc.collection.objects.link(o); return o
def sheet(jobs,sett,views,out,dx,DZ=7.2): # jobs: (clip, times): one row for each clip and view
    sc=scene(); me=meshes(sett); rows=[(c,ts,y) for c,ts in jobs for y in views]; w=max(len(ts) for _,ts in jobs)
    for k,(c,ts,yaw) in enumerate(rows):
        for i,t in enumerate(ts):
            base=M.Translation(v(i*dx,0,-k*DZ))@M.Rotation(r(yaw),4,'Z')
            for n,m,(P,R) in placed(c.at(t)[1],me): add(sc,n,m,base@m4(P,R))
        add(sc,"g",boxes("g",[(v((w-1)*dx/2,0,-.05),v(w*dx,5,.1),I,mat("floor"))]),M.Translation(v(0,0,-k*DZ)))
    cw,ch=w*dx,len(rows)*DZ; cd=bpy.data.cameras.new("C"); cd.type="ORTHO"; cd.ortho_scale=max(cw,ch); mid=v((w-1)*dx/2,0,-(len(rows)-1)*DZ/2+2.7); cam=add(sc,"C",cd,I.to_4x4()); cam.location=mid+v(0,-60,11); cam.rotation_euler=(mid-cam.location).to_track_quat('-Z','Y').to_euler(); cd.clip_end=400; sc.camera=cam
    px=int(os.environ.get("PX","1900")); sc.render.engine='BLENDER_EEVEE'; sc.view_settings.view_transform='Standard'; sc.render.resolution_x,sc.render.resolution_y=(px,int(px*ch/cw)); sc.render.filepath=out; bpy.ops.render.render(write_still=True); print("SHEET",out)
def rv(m):
    q=m.to_quaternion(); q=q if q.w>=0 else -q; ax,an=q.to_axis_angle(); return [ax[i]*an for i in range(3)]
def smooth(fr,loop): # softens joints that change speed too suddenly, and leaves every other frame as posed
    qs=lambda j:[(lambda u:Q(u,u.length) if u.length>1e-7 else Q())(V(f[j*3:j*3+3])) for f in fr]; n=len(fr); most=[0,0]
    at=lambda i:i%(n-1) if loop else min(max(i,0),n-1); deg=lambda a,b:math.degrees(2*math.acos(min(1,abs(a.dot(b)))))
    def jerk(q): return [((lambda a,b,c:(lambda g:min(g,360-g))(math.degrees((a.inverted()@b).rotation_difference(b.inverted()@c).angle)))(q[at(i-1)],q[i],q[at(i+1)])) for i in range(n)]
    for j in range(15):
        q=qs(j); a=jerk(q); most[0]=max(most[0],max(a[1:-1] or [0]))
        for _ in range(4):
            a=jerk(q); w=[max(max(0,min(1,(a[at(i+k)]-9)/22))*(1-abs(k)*.25) for k in range(-3,4)) for i in range(n)]; new=[]
            for i in range(n):
                s=Q((0,0,0,0)); 
                for k,g in ((-2,.12),(-1,.24),(0,.28),(1,.24),(2,.12)): x=q[at(i+k)]; s=s+x*(g if x.dot(q[i])>=0 else -g)
                s.normalize(); b=q[i] if q[i].dot(s)>=0 else -q[i]; new.append(b.slerp(s,w[i]) if loop or 0<i<n-1 else q[i])
            q=new
        a=jerk(q); most[1]=max(most[1],max(a[1:-1] or [0]))
        for i in range(n): fr[i][j*3:j*3+3]=[round(x,5) for x in rv(q[i].to_matrix())]
    return most
def bake(c,sett): # per frame, Roblox axes: 15 joint turns (radians), hips offset, travel, main in the right hand (place, turn), r and l turns in their hands
    fr=[]
    for i,(T,W,_) in enumerate(c.poses()):
        k=c.cs[i]; row=[]
        for j in ORDER: row+=rv(rb(T[j]))
        row+=list(S.transposed()@V(k["pel"]))+[k["mv"]]
        P,R=W["props"].get("main",(v(0,0,0),I)); Ph,Rh=W["RightHand"]; row+=list(S.transposed()@(Rh.transposed()@(P-Ph)) if "main" in W["props"] else (0,0,0))+rv(rb(Rh.transposed()@R))
        for s,n in(("RightHand","r"),("LeftHand","l")): row+=rv(rb(W[s][1].transposed()@W["props"][n][1])) if n in W["props"] else [0,0,0]
        row+=[k["lg"],k["lw"]] # where the left hand holds the shaft, for the live correction on other bodies
        fr.append([round(x,5) for x in row])
    was,now=smooth(fr,c.loop)
    for i,(T,W,_) in enumerate(c.poses()): # the joints were softened: put the weapon back into the hand where it is now, so blades stay on their posed path
        k=c.cs[i]; At={"HumanoidRootPart":(v(0,0,H0),I)}; f=fr[i]
        for j,n in enumerate(ORDER[:9]):
            q=V(f[j*3:j*3+3]); L=S@(Q(q,q.length).to_matrix() if q.length>1e-7 else I)@S.transposed(); p,ch=PAR[n]; Pp,Rp=At[p]; Rn=Rp@L; At[ch]=(Pp+Rp@(C0[n]+(V(k["pel"]) if n=="Root" else v(0,0,0)))-Rn@C1[n],Rn)
        for s,n,o in(("RightHand","r",55),("LeftHand","l",58)):
            if n in W["props"]: f[o:o+3]=[round(x,5) for x in rv(rb(At[s][1].transposed()@W["props"][n][1]))]
        if "main" not in W["props"]: continue
        Ph,Rh=At["RightHand"]; P,R=W["props"]["main"]; P=P.lerp(Ph-R@v(0,0,1)*k["rg"],max(0,min(1,k["rw"]))) ; f[49:55]=[round(x,5) for x in list(S.transposed()@(Rh.transposed()@(P-Ph)))+rv(rb(Rh.transposed()@R))]
    print('CLIP',c.name,'sharpest change of joint speed: %d -> %d degrees a frame'%(was,now))
    return dict(fps=c.fps,dur=c.n/c.fps,loop=c.loop,stride=c.d.get("stride",0),events=c.d.get("events",[]),info=c.d.get("info",{}),frames=fr)
def blend(clips,sett,out): # every clip after another on one timeline, with a marker at each
    sc=scene(); me=meshes(sett); sc.render.fps=60; obs={n:add(sc,n,m,I.to_4x4()) for n,m in me.items()}; f=1; add(sc,"Floor",boxes("g",[(v(0,0,-.05),v(40,40,.1),I,mat("floor"))]),I.to_4x4())
    for o in obs.values(): o.rotation_mode='QUATERNION'
    for c in clips:
        sc.timeline_markers.new(c.name,frame=f); step=60//c.fps
        for rep in range(3 if c.loop and c.dur<1 else 1):
            for i,(T,W,_) in enumerate(c.poses()):
                on={n:x for n,_,x in placed(W,me)}
                for n,o in obs.items():
                    if n in on:
                        P,R=on[n]; q=R.to_quaternion(); q=-q if q.dot(o.rotation_quaternion)<0 else q; o.location,o.rotation_quaternion,o.scale=P,q,(1,1,1)
                        o.keyframe_insert("location",frame=f+i*step); o.keyframe_insert("rotation_quaternion",frame=f+i*step)
                    else: o.scale=(0,0,0)
                    if n.startswith("prop "): o.keyframe_insert("scale",frame=f+i*step)
            f+=c.n*step
        f+=12
    sc.frame_end=f; bpy.ops.wm.save_as_mainfile(filepath=out); print("BLEND",out)
if __name__=="__main__":
    a=sys.argv[sys.argv.index("--")+1:]; opt=dict(x.split("=",1) for x in a if "=" in x); a=[x for x in a if "=" not in x]
    path=os.path.abspath(a[0]); here=os.path.dirname(path); sys.path.insert(0,here)
    sp=importlib.util.spec_from_file_location("clipset",path); sett=importlib.util.module_from_spec(sp); sett.D=D; sp.loader.exec_module(sett); setup(json.load(open(os.path.join(here,sett.BODY)))); BLADES[:]=[V((0,y,z)) for y,z in getattr(sett,'BLADES',())]
    names=list(sett.CLIPS) if a[1]=="all" else a[1].split(","); clips=[Clip(n,sett.CLIPS[n],sett) for n in names]; mode=a[2] if len(a)>2 else "sheet"; os.makedirs(here+"/out",exist_ok=True)
    for c in clips: c.report()
    if mode=="bake":
        for c in clips: json.dump(bake(c,sett),open(here+"/out/"+c.name+".json","w"))
        json.dump({k:[[round(q,4) for q in (x,z,-y,sx,sz,sy,rx)]+list(rgb) for (x,y,z),(sx,sy,sz),rx,rgb in bs] for k,bs in sett.PROPS.items()},open(here+"/out/_boxes.json","w")) # the stand-in weapon, in Roblox axes
        print("BAKED",len(clips))
    elif mode=="blend": blend(clips,sett,here+"/out/"+opt.get("name","clips")+".blend")
    elif mode=="sheet":
        n=int(opt.get("n","7")); jobs=[(c,[float(x) for x in opt["frames"].split(",")] if "frames" in opt else c.d.get("show") or [c.dur*i/(n-1) for i in range(n)]) for c in clips]
        sheet(jobs,sett,[float(x) for x in opt.get("views","25,205").split(",")],here+"/out/"+opt.get("tag","sheet")+".png",float(opt.get("dx","6")),float(opt.get("dz","7.2")))
