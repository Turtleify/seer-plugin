"""Small 2D flow solver (periodic, FFT pressure, gas expansion) and a brush-stroke renderer, for drawing
frames of fire, smoke or splashes that really move. Import it: Sim (step it, read T = heat and S = soot),
strokes (hairs along the flow), ramp (value to colour), up (enlarge). FIRE is only an example palette."""
import sys,os,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from vfxtex import tex_noise as no
F=np.float32
def ramp(v,pts):
    v=np.clip(v,0,1); xs=[p[0] for p in pts]; c=np.array([[int(p[1][i:i+2],16)/255 for i in(0,2,4)] for p in pts])
    return np.stack([np.interp(v,xs,c[:,k]) for k in range(3)],-1).astype(F)
def bil(f,x,y):
    H,W=f.shape; x0=np.floor(x).astype(np.int32); y0=np.floor(y).astype(np.int32); fx=(x-x0).astype(F); fy=(y-y0).astype(F)
    x0%=W; y0%=H; x1=(x0+1)%W; y1=(y0+1)%H; g=f.ravel(); a=y0*W; b=y1*W
    return (g[a+x0]*(1-fx)+g[a+x1]*fx)*(1-fy)+(g[b+x0]*(1-fx)+g[b+x1]*fx)*fy
class Sim:
    def __init__(s,W,H):
        s.W,s.H=W,H; s.X,s.Y=np.meshgrid(np.arange(W,dtype=F),np.arange(H,dtype=F))
        kx=np.fft.rfftfreq(W)*2*np.pi; ky=np.fft.fftfreq(H)*2*np.pi; s.kx,s.ky=np.meshgrid(kx,ky); s.k2=s.kx**2+s.ky**2; s.k2[0,0]=1
        s.u=np.zeros((H,W),F); s.v=s.u.copy(); s.T=s.u.copy(); s.S=s.u.copy() # heat, soot
    def adv(s,f,dt,keep=True): # MacCormack, clamped by blending
        x,y=s.X-s.u*dt,s.Y-s.v*dt; a=bil(f,x,y)
        if not keep: return a
        b=bil(a,s.X+s.u*dt,s.Y+s.v*dt); c=a+.5*(f-b); lo=np.minimum(a*.92,a-.02); hi=np.maximum(a*1.08,a+.02)
        return np.clip(c,lo,hi)
    def project(s,exp=None):
        U,V=np.fft.rfft2(s.u),np.fft.rfft2(s.v); D=1j*(s.kx*U+s.ky*V)
        if exp is not None: D=D-np.fft.rfft2(exp)
        P=D/-s.k2; P[0,0]=0; U-=1j*s.kx*P; V-=1j*s.ky*P
        s.u=np.fft.irfft2(U,(s.H,s.W)).astype(F); s.v=np.fft.irfft2(V,(s.H,s.W)).astype(F)
    def step(s,dt,buoy,cool,conf,exp=None,drag=0,sgn=1):
        s.v+=dt*buoy*s.T*sgn
        w=(np.roll(s.v,-1,1)-np.roll(s.v,1,1)-np.roll(s.u,-1,0)+np.roll(s.u,1,0))*.5; m=np.abs(w)
        gx=(np.roll(m,-1,1)-np.roll(m,1,1))*.5; gy=(np.roll(m,-1,0)-np.roll(m,1,0))*.5; L=np.sqrt(gx*gx+gy*gy)+1e-4
        s.u+=dt*conf*gy/L*w; s.v-=dt*conf*gx/L*w
        s.project(exp)
        s.u*=1-drag*dt; s.v*=1-drag*dt
        T,S=s.adv(s.T,dt),s.adv(s.S,dt); u,v=s.adv(s.u,dt),s.adv(s.v,dt); s.u,s.v=u,v
        lost=T*cool*dt; s.T=np.clip(T-lost-cool*.12*dt,0,4); s.S=np.clip(S+lost*.9-S*.25*dt,0,2)
def up(f,n): # smooth enlargement
    H,W=f.shape; y,x=np.mgrid[0:H*n,0:W*n].astype(F); return bil(f,(x+.5)/n-.5,(y+.5)/n-.5)
def strokes(u,v,seed,steps=22,h=1.6,fine=1): # noise smeared along the flow = brush hairs
    H,W=u.shape; N=no(1024,220*fine,2,seed).astype(F); N2=no(1024,70*fine,2,seed+1).astype(F); m=np.sqrt(u*u+v*v)+1e-3; dx,dy=u/m,v/m
    X,Y=np.meshgrid(np.arange(W,dtype=F),np.arange(H,dtype=F)); acc=np.zeros((H,W),F)
    for sg in(1,-1):
        x,y=X.copy(),Y.copy()
        for i in range(steps):
            acc+=bil(N,x*1024/W%1024,y*1024/W%1024)+.8*bil(N2,x*1024/W%1024,y*1024/W%1024); a,b=bil(dx,x,y),bil(dy,x,y); x+=a*h*sg; y+=b*h*sg
    acc=acc/(steps*2); return (acc-acc.mean())/acc.std()
FIRE=[(0,"250302"),(.14,"5c0a03"),(.30,"b31a04"),(.46,"f04a06"),(.62,"ff8a14"),(.76,"ffc244"),(.88,"ffeaa0"),(1,"fffdf0")]
