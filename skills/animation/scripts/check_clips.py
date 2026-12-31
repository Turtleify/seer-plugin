# Report without pictures, about weapon clips: blades against body and floor, the arc of every cut, grip, feet that slide.
#   blender -b --factory-startup -P check_clips.py -- set.py all|NAME,NAME        (next to rig.py and body.json)
# The set file's BLADES=[(y,z),..] are outline points of the weapon's head. An event (time,"cut",label,"m",from,to) is measured as a cut:
# "m" follows the head's farthest point, "n" the other end of the shaft.
import sys,os,json,math,importlib.util
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H)
import rig; from mathutils import Vector as V
a=sys.argv[sys.argv.index("--")+1:]; sp=importlib.util.spec_from_file_location("clipset",os.path.join(H,a[0])); S=importlib.util.module_from_spec(sp); S.D=rig.D; sp.loader.exec_module(S); rig.setup(json.load(open(H+"/"+S.BODY)))
SHAFT=S.SHAFT; SHAFTS=[V((0,0,SHAFT[0]+(SHAFT[1]-SHAFT[0])*i/40)) for i in range(41)]; HEAD=[V((0,y,z)) for y,z in getattr(S,'BLADES',())]; BL=dict(shaft=SHAFTS); HEAD and BL.update(m=HEAD)
TIP=dict(m=max(HEAD or SHAFTS,key=lambda p:p.length),n=SHAFTS[0])
SK={"shaft":("RightHand","RightLowerArm","LeftHand","LeftLowerArm")}
for n in (list(S.CLIPS) if a[1]=="all" else a[1].split(",")):
    d=S.CLIPS[n]; c=rig.Clip(n,d,S); c.report(); hit={}; low={}; tips=dict(m=[],n=[]); feet=dict(Right=[],Left=[]); top=0
    for i,(T,W,b) in enumerate(c.poses()):
        P,R=W["props"]["main"]; t=i/c.fps; mv=V((0,c.cs[i]["mv"],0)); top=max(top,W["LowerTorso"][0].z-2.2)
        for k,q in BL.items():
            w=[P+R@x for x in q]; z=min(x.z for x in w)
            if z<-.05 and z<low.get(k,(0,))[0]: low[k]=(round(z,2),round(t,2))
            for pn,(pp,pr) in W.items() if False else [(x,y) for x,y in W.items() if x not in("props","HumanoidRootPart")]:
                if pn in SK.get(k,()) : continue
                h=rig.SIZE[pn]/2
                for x in w:
                    l=pr.transposed()@(x-pp); dd=min(h[j]+.04-abs(l[j]) for j in range(3))
                    if dd>.05 and dd>hit.get((k,pn),(0,))[0]: hit[(k,pn)]=(round(dd,2),round(t,2))
        for k,q in TIP.items(): tips[k].append((P+R@q+mv,P+R@q-W["LowerTorso"][0],R@V((0,0,1 if k=="m" else -1))))
        for s in feet: feet[s].append(W[s+"Foot"][0]+mv)
    print("  BLADE IN BODY:"," ".join("%s/%s %.2f@%.2f"%(k[0],k[1],*x) for k,x in hit.items()) or "none"," FLOOR:",low or "none"," TOP hips +%.1f"%top," travel %.1f"%c.cs[-1]["mv"])
    gr=[]
    for h,g,w in(("right","rg","rw"),("left","lg","lw")):
        q=[(i/c.fps,k[g]) for i,k in enumerate(c.cs) if k[w]>.5]
        if q: at=lambda t:min(q,key=lambda x:abs(x[0]-t)); nx=d.get("info",{}).get("next"); gr.append("%s %.2f..%.2f start %.2f%s end %.2f"%(h,min(x[1] for x in q),max(x[1] for x in q),q[0][1]," next %.2f"%at(nx)[1] if nx and h=="right" else "",q[-1][1]))
    print("  GRIP:","; ".join(gr) or "none (floats)")
    slide=[]
    for s,f in feet.items():
        for i in range(1,len(f)):
            v=(f[i]-f[i-1])*c.fps
            if f[i].z<.24 and f[i-1].z<.24 and not c.loop: 
                sl=math.hypot(v.x,v.y)
                if sl>4: slide.append("%s%.2f:%.0f"%(s[0],i/c.fps,sl))
    if slide: print("  feet moving on the floor (studs/s):"," ".join(slide[:40]))
    for e in d.get("events",[]):
        if e[1]!="cut": continue
        i0,i1=round(e[4]*c.fps),round(e[5]*c.fps); q=tips[e[3]][i0:i1+1]; v=[q[i+1][0]-q[i][0] for i in range(len(q)-1)]
        tr=[math.degrees(v[i].angle(v[i+1])) for i in range(len(v)-1)]; sw=sum(math.degrees(q[i][1].angle(q[i+1][1])) for i in range(len(q)-1)); sh=sum(math.degrees(q[i][2].angle(q[i+1][2])) for i in range(len(q)-1))
        print("  CUT %s %s %.2f-%.2f sweep %3.0f (shaft %3.0f) path turns %3.0f, most a frame %2.0f@%.2f [%s] steps %.1f-%.1f studs, height %.1f..%.1f"%(e[2],e[3],e[4],e[5],sw,sh,sum(tr),max(tr),e[4]+(tr.index(max(tr))+1)/c.fps," ".join("%.0f"%x for x in tr),min(x.length for x in v),max(x.length for x in v),min(x[0].z for x in q),max(x[0].z for x in q)))
