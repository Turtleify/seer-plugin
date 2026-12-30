# Rendered frames (SEER_GAS/SCENE/NN.npy: linear, premultiplied, glow included) -> game pictures (straight colour + alpha). SEER_GAS = the OUTDIR of gas_sim.py
#   py gas_pack.py look SCENE     contact sheet on dark and on bright ground
#   from gas_pack import *        F=[rgba(f) for f in load("wall")] ; shoot(load("wall"),1) turns a steady fire into one eruption ; loop(F) ; foot(f) ; save(grid(F,4,256,256),"wall.png")
import sys,os,glob; import numpy as np; from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); R=os.path.abspath(os.environ.get("SEER_GAS","gas_out"))
def load(s): return [np.load(p).astype(np.float32) for p in sorted(glob.glob(os.path.join(R,s,"*.npy")))]
def blur(a,n):
    for _ in range(n): a=(a*2+np.roll(a,1,0)+np.roll(a,-1,0)+np.roll(a,1,1)+np.roll(a,-1,1))/6
    return a
def rgba(f,expose=.62,sat=1.2,floor=.02,hard=1.22):
    c,a=np.nan_to_num(np.maximum(f[...,:3],0)),np.nan_to_num(np.clip(f[...,3],0,1))
    t=c.max(-1,keepdims=True); k=np.clip(t*5,0,1); soft=blur(np.dstack([c,a]),6); c=c*k+soft[...,:3]*(1-k); a=(a[...,None]*k+soft[...,3:]*(1-k))[...,0] # grain is only seen in thin smoke: smooth it there
    c=c*expose*np.maximum(t/.8,1e-3)**(hard-1) # darker folds, same bright heart
    c=1-np.exp(-c*1.25) # a film-like shoulder: bright cores go to yellow-white without a hard clip
    top=c.max(-1); A=np.clip(np.maximum(a,top**.8),0,1) # glowing gas is seen even where it is thin
    s=c/np.maximum(A,1e-3)[...,None]; s=np.clip(s,0,1)**(1/2.2); g=s.mean(-1,keepdims=True); s=np.clip(g+(s-g)*sat,0,1)
    A=np.clip((A-floor)/(1-floor),0,1)
    w=A[...,None]; C,W=s*w,w.copy()
    for r in(1,2,4,8): W=blur(W,2) ; C=blur(C,2)
    s=np.where(w>.04,s,C/np.maximum(W,1e-4)); return np.clip(np.dstack([s,A]),0,1)
def fade(x,edge=.04): # nothing touches the border of its cell
    h,w=x.shape[:2]; Y,X=np.mgrid[0:h,0:w]; d=np.minimum(np.minimum(X,w-1-X)/w,np.minimum(Y,h-1-Y)/h); x[...,3]*=np.clip(d/edge,0,1)**.7; return x
def save(x,p): Image.fromarray((x*255+.5).astype(np.uint8),"RGBA").save(p,optimize=True)
def cell(x,w,h): # shrink with premultiplied colour, so edges stay clean
    p=x.copy(); p[...,:3]*=p[...,3:]; q=np.dstack([np.asarray(Image.fromarray(p[...,k].astype(np.float32),"F").resize((w,h),Image.LANCZOS)) for k in range(4)]); q=np.clip(q,0,1)
    s=x.copy(); r=np.dstack([np.asarray(Image.fromarray(s[...,k].astype(np.float32),"F").resize((w,h),Image.BOX)) for k in range(3)]); k=np.clip(q[...,3:]*8,0,1); return np.dstack([np.clip(q[...,:3]/np.maximum(q[...,3:],1e-3),0,1)*k+r*(1-k),q[...,3]])
def grid(frames,cols,w,h,edge=.04):
    rows=-(-len(frames)//cols); G=np.zeros((rows*h,cols*w,4),np.float32)
    for i,f in enumerate(frames): G[i//cols*h:(i//cols+1)*h,i%cols*w:(i%cols+1)*w]=fade(cell(f,w,h),edge) if edge else cell(f,w,h)
    return G
def over(x,bg): return x[...,:3]*x[...,3:]+np.array(bg)*(1-x[...,3:])
def ends(F): # the last frames thin out, so that a picture never stops dead
    n=len(F)
    for i in range(n-4,n): F[i][...,3]*=1-(i-n+5)/5
    return F
def loop(F): # the last two run into the first two
    n=len(F)
    for i,t in((n-2,.33),(n-1,.66)):
        a,b=F[i],F[0]; A=a[...,3:]*(1-t)+b[...,3:]*t; F[i]=np.dstack([(a[...,:3]*a[...,3:]*(1-t)+b[...,:3]*b[...,3:]*t)/np.maximum(A,1e-4),A])
    return F
def shoot(F,seed,up=5,tear=.45,expose=.64): # steady fire -> one eruption: shoots up with a ragged tip, burns, tears off at the root and is eaten to shreds
    T=[]; h,w=F[0].shape[:2]; Y=1-np.mgrid[0:h,0:w][0]/h; g=np.random.default_rng(seed); nz=np.asarray(Image.fromarray(g.standard_normal((7,7)).astype(np.float32),"F").resize((w,h),Image.BICUBIC)); n=len(F)
    for i,raw in enumerate(F):
        q=i/(n-1); f=rgba(raw,expose=expose); lum=f[...,:3].mean(-1)*f[...,3]; big=blur(lum.astype(np.float32),14)
        reach=.10+1.15*min(1,(i+1)/up)**.8; root=max(0,(q-tear)/(1-tear))*.8; Z=Y+nz*.09
        soft=np.clip((reach-Z)/.14,0,1)*(np.clip((Z-root)/(.05+.25*q),0,1) if root>0 else 1); eat=np.clip((lum*.6+big*.7+nz*.05-max(0,(q-tear)/(1-tear))**1.2*.72)/.11,0,1) if q>tear else 1
        f[...,3]*=soft*eat; f[...,3]*=np.clip(np.minimum(np.mgrid[0:h,0:w][1],w-1-np.mgrid[0:h,0:w][1])/w/.07,0,1); T.append(f)
    return T
def foot(c,seed=0): # one frame 0..1 RGBA of a standing fire: its lower edge is eaten away unevenly, never straight
    S,W=c.shape[:2]; r=np.random.RandomState(seed); k=np.nonzero(c[...,3].max(1)>.16)[0]
    if not len(k): return c
    x=np.linspace(0,1,W); h=np.zeros(W)
    for f,w in((3,.5),(8,.3),(19,.2)): h+=w*(np.sin(x*f*6.28+r.rand()*6.28)*.5+.5)
    h=S*(.015+.13*h**1.5+.40*np.abs(x-.5)**2); y=k[-1]+1-np.arange(S)[:,None]; t=np.clip((y-h*.35)/(h*.65+1),0,1); c[...,3]*=t*t*(3-2*t); return c
if __name__=="__main__" and sys.argv[1]=="look":
    for s in sys.argv[2:]:
        F=[rgba(f) for f in load(s)]; h,w=F[0].shape[:2]; W=420; G=grid(F,4,W,W*h//w)
        Image.fromarray((np.hstack([over(G,(.13,.13,.16)),over(G,(.72,.62,.66))])*255).astype(np.uint8)).save(os.path.join(R,s+".jpg"),quality=88); print(s,len(F),F[0].shape)
