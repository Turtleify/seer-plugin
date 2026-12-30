"""layer_textures: draw the small supporting layers most effects need.

    python layer_textures.py <folder>

Writes white shapes on clear backgrounds (tint them with the particle Color): Glow, Flash,
Spark, Ring, Dust, Scorch and Sigil, plus tex.png to look at them all at once.
"""
import os
import sys

import numpy as np
from PIL import Image
if len(sys.argv) != 2:
    sys.exit(__doc__)
out=sys.argv[1]; os.makedirs(out, exist_ok=True); N=512; R=np.random.default_rng(3)
y,x=np.mgrid[1:-1:N*1j,-1:1:N*1j]; r=np.hypot(x,y); a=np.arctan2(y,x)
def noise(n,seed,oct=5):
    g=np.random.default_rng(seed); t=np.zeros((N,N)); amp=1; tot=0
    for o in range(oct):
        k=n*2**o; im=Image.fromarray(g.random((k,k)).astype('f4')).resize((N,N),Image.BICUBIC); t+=np.asarray(im)*amp; tot+=amp; amp*=.55
    t/=tot; return np.clip((t-t.min())/(t.max()-t.min()),0,1)
def ring_noise(seed,n):  # noise that wraps around the angle
    g=np.random.default_rng(seed); v=g.random(n); p=(a/(2*np.pi)%1)*n; i=p.astype(int)%n; f=p-np.floor(p); f=f*f*(3-2*f)
    return v[i]*(1-f)+v[(i+1)%n]*f
ss=lambda e0,e1,v:(lambda t:t*t*(3-2*t))(np.clip((v-e0)/(e1-e0),0,1))
def save(n,al):
    im=np.full((N,N,4),255,'u1'); im[...,3]=np.clip(al,0,1)*255; Image.fromarray(im).save(f'{out}/{n}.png')
edge=ss(1,.8,r)
save('Glow',np.exp(-(r*2.6)**2)*edge)
# lopsided flash: many spikes of unequal length, four of them long
sp=np.zeros_like(r)
for k in range(22):
    ang=k/22*2*np.pi+R.uniform(-.12,.12); L=R.uniform(.45,.75) if k%5 else R.uniform(.88,.97); w=R.uniform(.05,.11)
    d=np.abs((a-ang+np.pi)%(2*np.pi)-np.pi); sp=np.maximum(sp,ss(w,w*.35,d*r/np.maximum(.02,1-r/L)*1.0)*(r<L))
save('Flash',np.maximum(sp,ss(.42,.2,r)))
save('Spark',ss(1,0,np.abs(x)/np.maximum(.001,.16*np.clip(1-((y+.0)**2),0,1)))*ss(-1,.5,y)*(y<.96))
save('Ring',ss(.62+.2*ring_noise(5,40),.9,r)*ss(.97,.93,r))
save('Dust',np.clip(ss(.95,.25,r+.55*(noise(4,8)-.5))*(.35+.9*noise(6,9)),0,1)*edge)
save('Scorch',ss(.95,.15,r+.5*(ring_noise(11,46)-.5)+.25*(noise(8,12)-.5))*edge*.95)
s=np.zeros_like(r)
def line(v,w): return ss(w,w*.4,np.abs(v))
s=np.maximum.reduce([line(r-.94,.012),line(r-.86,.006),line(r-.6,.01),line(r-.3,.008)])
for n,rot,rad in((3,np.pi/2,.86),(3,-np.pi/2,.86),(6,0,.6)):
    d=rad*np.cos(np.pi/n)-r*np.cos((a-rot+np.pi/n)%(2*np.pi/n)-np.pi/n); s=np.maximum(s,line(d,.007))
t=(a/(2*np.pi)*48)%1; s=np.maximum(s,(np.abs(t-.5)<.07)*(r>.87)*(r<.93)*1.)
save('Sigil',np.maximum(s,.35*np.exp(-((r-.9)/.06)**2)*edge))
o=Image.new('RGB',(7*260,260),(50,60,80))
for i,n in enumerate(['Glow','Flash','Spark','Ring','Dust','Scorch','Sigil']):
    im=Image.open(f'{out}/{n}.png').resize((255,255)); o.paste(im,(i*260,2),im)
o.save(out+'/tex.png')
