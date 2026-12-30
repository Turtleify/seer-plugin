# Rendered sides (water_splash.py) -> game pictures with clean see-through edges: py water_pack.py OUTDIR PICTUREDIR
# slam: sl<side><b|f><n>.png, two moments of 1024x512 above each other ; column: co<n>.png, two moments of 512x1024 side by side
import os,sys; import numpy as np; from PIL import Image
IN,H=(sys.argv+["",""])[1:3]; SLAM=list(range(2,14)); COL=[1,3,5,7,9,11,13,15]
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def picture(f,size):
    a=np.nan_to_num(np.load(f).astype(np.float32)); al=np.clip(a[...,3],0,1); c=np.clip(np.maximum(a[...,:3],0)/np.maximum(al[...,None],.03),0,2); c=c/(1+.22*c); c=np.where(c<.0031308,c*12.92,1.055*np.maximum(c,1e-6)**(1/2.4)-.055)
    g=c.mean(-1,keepdims=True); c=np.clip(g+(c-g)*1.2,0,1); al=np.clip(al*1.1,0,1); h,w=al.shape; x=np.abs(np.linspace(-1,1,w))[None]; y=np.linspace(0,1,h)[:,None]; al=al*(1-ss(.93,1,x))*ss(0,.03,y)*(1-ss(.95,1,y))
    m=(al>.02).astype(np.float32)[...,None]; f=c*m; n=m.copy() # colour runs on under the clear parts, so no dark rim shows when the picture is made smaller
    for _ in range(10): f=f+sum(np.roll(f,s,k) for s,k in((1,0),(-1,0),(1,1),(-1,1))); n=n+sum(np.roll(n,s,k) for s,k in((1,0),(-1,0),(1,1),(-1,1))); f/=5; n/=5
    c=np.where(m>0,c,np.where(n>1e-5,f/np.maximum(n,1e-5),[.6,.8,.9])); q=lambda v:np.asarray(Image.fromarray(v.astype(np.float32)).resize(size,Image.LANCZOS)); im=np.dstack([q(c[...,k]) for k in range(3)]+[q(al)]); return (im.clip(0,1)*255+.5).astype(np.uint8)
if __name__=="__main__":
    D=os.path.join(IN,"slam"); n=0
    for s in(0,90):
        for l in"bf":
            for k in range(0,len(SLAM),2): Image.fromarray(np.vstack([picture(f"{D}/v{s}_{i:02d}{l}.npy",(1024,512)) for i in SLAM[k:k+2]])).save(f"{H}/sl{s}{l}{k//2}.png"); n+=1
    if os.path.exists(f"{D}/vtop_13f.npy"): # from above: stop<n>.png, 2x2 of 512
        for k in range(0,len(SLAM),4):
            c=[picture(f"{D}/vtop_{i:02d}f.npy",(512,512)) for i in SLAM[k:k+4]]; Image.fromarray(np.vstack([np.hstack(c[:2]),np.hstack(c[2:])])).save(f"{H}/stop{k//4}.png"); n+=1
    D=os.path.join(IN,"column")
    for k in range(0,len(COL),2): Image.fromarray(np.hstack([picture(f"{D}/v0_{i:02d}f.npy",(512,1024)) for i in COL[k:k+2]])).save(f"{H}/co{k//2}.png"); n+=1
    print("pictures",n)
