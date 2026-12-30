# the arc each blade tip really cuts, seen from the HumanoidRootPart (Roblox axes), fitted to a circle
import json,math,sys,numpy as np
B=json.load(open("body.json")); J=B["joints"]
O="Root Waist Neck RightShoulder RightElbow RightWrist LeftShoulder LeftElbow LeftWrist RightHip RightKnee RightAnkle LeftHip LeftKnee LeftAnkle".split()
def R(v):
    v=np.array(v,float); a=np.linalg.norm(v)
    if a<1e-9: return np.eye(3)
    x,y,z=v/a; K=np.array([[0,-z,y],[z,0,-x],[-y,x,0]]); return np.eye(3)+math.sin(a)*K+(1-math.cos(a))*K@K
def T(r,p): m=np.eye(4); m[:3,:3]=r; m[:3,3]=p; return m
TIP=dict(main=((0,3.2,-.6),(0,1.15,-.35)),r=((0,1.8,-.05),(0,.35,0)),l=((0,1.8,-.05),(0,.35,0)))
def tips(row,w):
    at={"HumanoidRootPart":np.eye(4)}
    for i,n in enumerate(O[:9]):
        p,c,a,b=J[n]; t=T(R(row[i*3:i*3+3]),row[45:48] if i==0 else (0,0,0)); at[c]=at[p]@T(np.eye(3),a)@t@T(np.eye(3),-np.array(b))
    h=at["LeftHand" if w=="l" else "RightHand"]
    g=T(R(row[49+3:55]) if 0 else R(row[52:55]),row[49:52]) if w=="main" else T(R(row[55:58] if w=="r" else row[58:61]),(0,0,0))
    m=h@g; return (m@[*TIP[w][0],1])[:3],(m@[*TIP[w][1],1])[:3]
def path(name,w):
    c=json.load(open(f"out/{name}.json")); F=c["frames"]; dt=c["dur"]/(len(F)-1)
    return c,dt,np.array([tips(r,w)[0] for r in F])
if __name__=="__main__":
    for n in "S_A1 S_A2 S_A3 D_A1 D_A2 D_A3 D_A4 S2D D2S S_Dash D_Dash".split():
        for w in (["main"] if n[0]=="S" else ["r","l"]) if n not in("D2S",) else ["main"]:
            c,dt,P=path(n,w); v=np.linalg.norm(np.diff(P,axis=0),axis=1)/dt
            print(n,w,"dur",c["dur"],"dt %.4f"%dt,"ev",[tuple(e[:2]) for e in c["events"]],"speed",[int(x) for x in v][:70])
