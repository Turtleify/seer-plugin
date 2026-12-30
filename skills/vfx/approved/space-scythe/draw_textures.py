import numpy as np, sys, os, math
from PIL import Image, ImageDraw, ImageFilter
os.chdir(os.path.dirname(os.path.abspath(__file__))); want=lambda n: len(sys.argv)<2 or n in sys.argv[1:]
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def noise(h,w,cy,cx,seed,oct=3): # smooth noise 0..1 with cy x cx cells
    r=np.random.default_rng(seed); out=np.zeros((h,w)); amp=1; tot=0
    for o in range(oct):
        g=r.random((max(2,int(cy*2**o))+3,max(2,int(cx*2**o))+3)).astype("f4"); im=Image.fromarray(g).resize((w,h),Image.BICUBIC); out+=amp*np.asarray(im); tot+=amp; amp*=.5
    out/=tot; return np.clip((out-out.min())/(out.max()-out.min()+1e-9),0,1)
def blur(a,k): return np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(k))).astype('f4')/255
def bez(a,c,b,n=14): t=np.linspace(0,1,n,endpoint=False)[:,None]; a,b,c=map(np.array,(a,b,c)); return (1-t)**2*a+2*t*(1-t)*c+t*t*b
def poly(size,outlines,S=4): # hard mask with a one pixel clean edge
    im=Image.new("L",(size*S,size*S),0); d=ImageDraw.Draw(im)
    for o in outlines: d.polygon([(float(x)*size*S,float(y)*size*S) for x,y in o],fill=255)
    return np.asarray(im.resize((size,size),Image.LANCZOS)).astype("f4")/255
def save(name,tone,a):
    t=np.clip(tone,0,1); rgb=np.repeat((t*255).astype("u1")[...,None],3,2); Image.fromarray(np.dstack([rgb,(np.clip(a,0,1)*255).astype("u1")]),"RGBA").save(name+".png"); print(name,a.shape)
def tongue(root,tip,w,r,barbs=0,bow=0.): # a hollow-sided spike from root to tip; barbs = torn points on its sides
    root,tip=np.array(root,float),np.array(tip,float); ax=tip-root; L=np.hypot(*ax); ax/=L; n=np.array([-ax[1],ax[0]])
    P=lambda u,s: root+ax*L*u+n*(s*w+bow*L*math.sin(u*math.pi))
    out=[]
    for side in(1,-1):
        us=sorted(r.uniform(.22,.78,barbs)) if barbs else []
        cusps=[(0,.0)]; last=0
        for u in us:
            if u-last<.13: continue
            last=u; cusps.append((u,side*r.uniform(.75,1.35)*(1-.55*u)))
        cusps.append((1,0)); seg=[]
        for (u0,s0),(u1,s1) in zip(cusps,cusps[1:]):
            um=u0+(u1-u0)*(.42 if s0 else .30); sm=side*(.30 if s0 and s1 else .52)*(1-.55*um); seg+=list(bez(P(u0,s0),P(um,sm*(1.0 if s0 else 1.9)),P(u1,s1)))
        out+=seg if side==1 else seg[::-1]
    return out
def erode(mask,n,cut,soft=.035): return mask*np.clip((n-cut)/soft+.5,0,1) if cut>0 else mask # eaten away in pieces, never faded
def sheet(name,cells,C,grid):
    T=np.ones((C*grid,C*grid)); A=np.zeros((C*grid,C*grid))
    for i,(t,a) in enumerate(cells):
        y,x=(i//grid)*C,(i%grid)*C; m=np.zeros((C,C)); m[3:-3,3:-3]=1; T[y:y+C,x:x+C]=t; A[y:y+C,x:x+C]=a*m
    save(name,T,A)
yy,xx=np.mgrid[0:256,0:256]/256
# TORN SPACE. The daylight is a skin; where it is torn the night behind shows through. Pieces are ripped cloth, not flame: straight runs, sharp corners, long splits.
def col(name,rgb,a): Image.fromarray(np.dstack([(np.clip(rgb,0,1)*255).astype('u1'),(np.clip(a,0,1)*255).astype('u1')]),"RGBA").save(name+".png"); print(name,a.shape)
hx=lambda s: np.array([int(s[i:i+2],16)/255 for i in(0,2,4)])
WHITE,PALE,FULL,DEEP,NEAR,TEAL=hx("ffffff"),hx("d9ccff"),hx("7d45ff"),hx("22105e"),hx("ff3fae"),hx("3fe0ff")
def ramp(v,stops): xs=[s[0] for s in stops]; C=np.array([s[1] for s in stops]); return np.stack([np.interp(v,xs,C[:,i]) for i in range(3)],-1)
def tnoise(n,c,seed,oct=5): # joins itself on all sides
    r=np.random.default_rng(seed); out=np.zeros((n,n)); amp=1; tot=0
    for o in range(oct):
        k=c*2**o; g=r.random((k,k)).astype('f4'); g=np.pad(g,2,mode='wrap'); s=n//k; im=np.asarray(Image.fromarray(g).resize(((k+4)*s,(k+4)*s),Image.BICUBIC))[2*s:2*s+n,2*s:2*s+n]; out+=amp*im; tot+=amp; amp*=.55
    out/=tot; return np.clip((out-out.min())/(out.max()-out.min()),0,1)
def twarp(f,seed,k,c=2):
    n=f.shape[0]; y,x=np.mgrid[0:n,0:n]; return f[(y+(tnoise(n,c,seed,4)-.5)*k*n).astype(int)%n,(x+(tnoise(n,c,seed+1,4)-.5)*k*n).astype(int)%n]
def steps(v,c,s=.035): return sum(ss(q-s,q+s,v) for q in c)/len(c) # painted: a few flat tones with torn borders
if want("cosmos"): # painted night: three hues in flat torn steps, black lanes, many tiny stars and few large ones. Joins itself
    n=1024; a=twarp(tnoise(n,2,1),11,.75); b=twarp(tnoise(n,2,2),21,.8); c=twarp(tnoise(n,4,3),31,.4); lane=1-np.abs(2*twarp(tnoise(n,2,4),41,.6)-1)
    A=steps(a+.10*(c-.5),(.50,.58,.66,.75,.84))*(1-.8*ss(.86,.95,lane)); B=steps(b+.12*(c-.5),(.56,.64,.72,.82))
    rgb=ramp(A,[(0,hx("05030f")),(.2,hx("150a3e")),(.4,hx("33189a")),(.6,hx("6a35ee")),(.8,hx("a98cff")),(1,hx("f1ebff"))])
    m=(B*(.35+.65*steps(c,(.4,.6))))[...,None]; rgb=rgb*(1-.75*m)+ramp(B,[(0,hx("000000")),(.25,hx("4a0f6a")),(.5,hx("b41f9a")),(.75,hx("ff57b8")),(1,hx("ffd0ea"))])*m
    t=(steps(twarp(tnoise(n,3,6),51,.6),(.70,.78,.87))*(1-B))[...,None]; rgb=rgb*(1-.7*t)+ramp(t[...,0],[(0,hx("06203a")),(.5,hx("138fc0")),(1,hx("a8f6ff"))])*t*.85
    r=np.random.default_rng(9); L=np.zeros((n,n))
    for cnt,lo,hi in((2600,.25,.8),(420,.8,1)):
        ys,xs=r.integers(0,n,cnt),r.integers(0,n,cnt); L[ys,xs]=np.maximum(L[ys,xs],r.uniform(lo,hi,cnt))
    S=L+.9*blur(L,1)*3
    for _ in range(46): # glints
        y,x,l=r.integers(0,n),r.integers(0,n),int(r.integers(5,20))
        for d in range(-l,l+1):
            f=(1-abs(d)/l)**1.6; S[(y+d)%n,x]=max(S[(y+d)%n,x],f); S[y,(x+d)%n]=max(S[y,(x+d)%n],f)
        for dy in range(-2,3):
            for dx in range(-2,3): S[(y+dy)%n,(x+dx)%n]=max(S[(y+dy)%n,(x+dx)%n],1 if abs(dy)+abs(dx)<3 else .4)
    rgb=np.clip(rgb+np.clip(S,0,1)[...,None],0,1); Image.fromarray((rgb*255).astype('u1')).save("cosmos.png"); print("cosmos")
def cosmos():
    return np.asarray(Image.open("cosmos.png").convert("RGB")).astype('f4')/255
def night(seed,cnt,lo,hi): # the sky for small windows: darker, with stars big enough to be stars when the piece is a finger wide on screen. Joins itself
    C=np.clip(cosmos()**1.05*.95+np.array([.03,.008,.09]),0,1); r=np.random.default_rng(seed); S=np.zeros((1024,1024))
    for _ in range(cnt):
        y,x,l=r.integers(0,1024),r.integers(0,1024),int(r.uniform(lo,hi)); g=np.arange(-l,l+1); dy,dx=np.meshgrid(g,g,indexing='ij'); q=np.minimum(np.abs(dx)/(l*.075+.9)+np.abs(dy)/l,np.abs(dy)/(l*.075+.9)+np.abs(dx)/l); v=np.maximum(np.clip((1-q)*3,0,1),np.clip((l*.2+1-np.hypot(dx,dy)),0,1)); iy,ix=(y+dy)%1024,(x+dx)%1024; S[iy,ix]=np.maximum(S[iy,ix],v)
    return np.clip(C+S[...,None],0,1)
def lively(C,h,w,rank): # where in the sky is there colour, and still enough black? -> corner of the window
    L=C.max(-1); T=np.pad(L,((0,h),(0,w)),mode='wrap'); T=np.pad(T.cumsum(0).cumsum(1),((1,0),(1,0))); best=[]
    for y in range(0,1024,64):
        for x in range(0,1024,32): m=(T[y+h,x+w]-T[y,x+w]-T[y+h,x]+T[y,x])/(h*w); best.append((abs(m-.40),y,x))
    best.sort(); out=[]
    for m,y,x in best:
        if all(min(abs(x-b),1024-abs(x-b))>w*.6 or min(abs(y-a),1024-abs(y-a))>h*.6 for a,b in out) or h>=1024 and all(abs(x-b)>150 for a,b in out): out.append((y,x))
        if len(out)>rank: break
    return out[min(rank,len(out)-1)]
def rag(n,r,lo,hi,a=.6,b=1.2): # an edge of straight runs between uneven corners
    x=[0]; v=[r.uniform(a,b)]
    while x[-1]<n: x.append(x[-1]+r.uniform(lo,hi)*n); v.append(r.uniform(a,b))
    return np.interp(np.arange(n),x,v)
VV,UU=np.mgrid[0:256,0:1024]/np.array([256,1024]).reshape(2,1,1)
def ribbon(seed,wide=.30,slits=9,loose=9): # what the blade rips open: fat at the root, long splits running back from its lips, a needle at the end. v 0 = outer side
    r=np.random.default_rng(seed); S=3; W,H=1024*S,256*S; im=Image.new("L",(W,H),0); d=ImageDraw.Draw(im); u=np.linspace(0,1,1400)
    f=np.where(u<.16,.25+.75*np.sin(np.clip(u/.16,0,1)*np.pi/2),np.clip((1-u)/.84,0,1)**.8); c=.52+.05*np.sin(u*6+seed)*u; out=c-wide*1.15*f*rag(1400,r,.006,.045,.55,1.25); inn=c+wide*.8*f*rag(1400,r,.01,.06,.6,1.15)
    d.polygon([(x*W,y*H) for x,y in zip(u,out)]+[(x*W,y*H) for x,y in zip(u[::-1],inn[::-1])],fill=255)
    def tri(u0,v0,L,rise,w,fill): d.polygon([(u0*W,(v0-w)*H),((u0+L)*W,(v0+rise)*H),((u0+L*.12)*W,(v0+w)*H)],fill=fill)
    for x in r.uniform(.05,.8,14): i=int(x*1399); tri(x+.03,out[i]+.02,-r.uniform(.05,.16),-r.uniform(.03,.13),.022,255) # tongues leaning back off the outer lip
    for x in r.uniform(.08,.8,8): i=int(x*1399); tri(x+.03,inn[i]-.02,-r.uniform(.05,.13),r.uniform(.03,.10),.018,255)
    for x in r.uniform(.15,.9,slits): i=int(x*1399); d.polygon(lensp(x-r.uniform(.05,.16),x+r.uniform(.03,.10),out[i]+(inn[i]-out[i])*r.uniform(.12,.88),r.uniform(.005,.02),W,H),fill=0)
    for x in r.uniform(.1,.95,loose): i=int(x*1399); s=r.uniform(.02,.07); d.polygon(lensp(x-s,x+s,(out[i]-r.uniform(.03,.12)) if r.random()<.65 else inn[i]+r.uniform(.03,.08),r.uniform(.004,.012),W,H),fill=255)
    a=np.asarray(im.resize((1024,256),Image.LANCZOS)).astype('f4')/255; return a*ss(0,.03,VV)*(1-ss(.97,1,VV))
def lensp(u0,u1,c,w,W,H,n=24): t=np.linspace(0,1,n); f=np.where(t<.3,t/.3,(1-t)/.7); x=u0+(u1-u0)*t; return [(a*W,b*H) for a,b in zip(x,c-w*f)]+[(a*W,b*H) for a,b in zip(x[::-1],(c+w*f)[::-1])]
for k in range(3):
    if want("tear%d"%(k+1)):
        a=ribbon(20+k*7,[.27,.24,.17][k],[8,11,6][k]); st=noise(256,1024,30,4,30+k,2); b=a*(1-ss(.62,.72,st)*ss(.3,.95,UU)*.8)*(.86+.14*ss(.3,.6,st)); b=np.rot90(b,-1); save("tear%d"%(k+1),np.ones_like(b),b)
        g=np.clip(.8*blur(np.rot90(a,-1),12)+.45*blur(np.rot90(a,-1),4),0,1)*np.rot90(ss(0,.08,np.minimum(VV,1-VV))*ss(0,.02,UU)*(1-ss(.98,1,UU)),-1); save("tear%dg"%(k+1),np.ones_like(g),g)
def csheet(name,cells,C=256,grid=4):
    T=np.zeros((C*grid,C*grid,3)); A=np.zeros((C*grid,C*grid))
    for i,(t,a) in enumerate(cells):
        y,x=(i//grid)*C,(i%grid)*C; m=np.zeros((C,C)); m[3:-3,3:-3]=1; T[y:y+C,x:x+C]=t; A[y:y+C,x:x+C]=a*m
    col(name,T,A)
def rim(m,inside,hot=1.): # a hole in the day: night inside, a white lip, then colour cooling outwards along the same outline
    e1=np.clip(blur(m,2.2)-blur(m,0.01)*0,0,1); lip=np.clip(4*blur(m,1.1)*(1-blur(m,1.1)),0,1)**1.3; near=blur(m,3); far=blur(m,8)
    glow=ramp(np.clip(far*.9+near*.7,0,1),[(0,NEAR),(.25,NEAR*.75+FULL*.25),(.55,FULL),(.85,PALE),(1,WHITE)])
    core=ss(.5,.9,blur(m,1.)); rgb=glow*(1-core[...,None])+inside*core[...,None]; rgb=rgb*(1-lip[...,None])+(WHITE*.75+PALE*.25)*lip[...,None]
    return rgb,np.clip(np.maximum(np.maximum(m,lip*.95),.6*near+.35*far),0,1)
def bent(seed,bow,fat,slits): # a strip ripped off the sky: straight runs, hard corners, a long tail, splits running up from the tail
    r=np.random.default_rng(seed); S=6; n=256*S; im=Image.new("L",(n,n),0); d=ImageDraw.Draw(im); mid=lambda y: .5+bow*math.sin(y*math.pi)-bow*.5
    ys=np.r_[.06,np.sort(r.uniform(.10,.80,9)),.96]; f=lambda y: fat*(min(1,(y-.02)/.22))*(1-y)**.75
    L=[(mid(y)-f(y)*r.uniform(.45,1.25),y+r.uniform(-.03,.03)) for y in ys]; R=[(mid(y)+f(y)*r.uniform(.45,1.25),y+r.uniform(-.03,.03)) for y in ys]
    d.polygon([(x*n,y*n) for x,y in L+R[::-1]],fill=255)
    for i in range(slits): x=mid(.5)+fat*r.uniform(-.6,.6); y=r.uniform(.55,.8); q=r.uniform(.18,.4); d.polygon([((x-.012)*n,y*n),((x+.012)*n,y*n),((x+r.uniform(-.03,.03))*n,(y-q)*n)],fill=0)
    for i in range(3): x=.5+r.choice([-1,1])*fat*r.uniform(1.1,1.5); y=r.uniform(.2,.7); q=r.uniform(.03,.07); d.polygon([(x*n,(y-q)*n),((x+.012)*n,y*n),((x+.004)*n,(y+q)*n),((x-.01)*n,y*n)],fill=255)
    return np.asarray(im.resize((256,256),Image.LANCZOS)).astype('f4')/255
for k in range(3):
    if want("scrap%d"%(k+1)): # torn pieces of sky, tail down, 16 pictures: ripped loose, the stars behind drift past, then it comes apart in strips
        C0=night(70+k,170,7,22); q=bent([61,75,83][k],[.16,-.22,.08][k],[.17,.13,.20][k],[1,1,2][k]); n=noise(256,256,5,14,70+k); cells=[]; oy,ox=lively(C0,200,110,k*2); oy,ox=oy-28,ox-73
        for i in range(16):
            u=max(0,(i-4)/11); g=[.5,.85][i] if i<2 else 1; yy_=(yy-.5)/g+.5; xx_=(xx-.5)/(g*(1-.35*u))+.5; m=q[np.clip(yy_*256,0,255).astype(int),np.clip(xx_*256,0,255).astype(int)]*((yy_>0)&(yy_<1)&(xx_>0)&(xx_<1)); m=erode(np.clip(m,0,1),n*.75+.25*(1-yy),.95*u**1.4)
            win=C0[(np.arange(256)[:,None]*1.0+oy+i*5).astype(int)%1024,(np.arange(256)[None]*1.0+ox+i*3).astype(int)%1024]; cells.append(rim(m,win))
        csheet("scrap%d"%(k+1),cells)
for k in range(3):
    if want("tear%dn"%(k+1)): # the same rip with the night standing in it: narrower than the white one, white lips
        a=np.rot90(ribbon(20+k*7,[.27,.24,.17][k]*.95,[3,4,3][k],3),-1); C0=night(80+k,230,6,24); yy1,xx1=np.mgrid[0:1024,0:256]; oy,ox=lively(C0[:,:],1024,130,k); win=C0[(yy1+oy)%1024,(xx1+ox-63).astype(int)%1024]
        lip=np.clip(4*blur(a,1.6)*(1-blur(a,1.6)),0,1)**1.2; near=blur(a,4); rgb=win*(1-lip[...,None])+WHITE*lip[...,None]; rgb=np.where((a>.5)[...,None],rgb,(WHITE*.6+PALE*.4)*lip[...,None]+FULL*(1-lip[...,None])); col("tear%dn"%(k+1),rgb,np.clip(np.maximum(a,np.maximum(lip,.5*near)),0,1)*np.rot90(ss(0,.04,np.minimum(VV,1-VV)),-1))
N=1024; Y,X=np.mgrid[0:N,0:N]/N-.5; R=np.hypot(X,Y)*2; A=(np.arctan2(Y,X)/(2*np.pi))%1
def around(seed,c,o=3): # a noise line that joins itself round the circle
    t=noise(4,4096,1,c,seed,o)[1]; w=np.linspace(0,1,2048); q=t[:2048]*w+t[2048:]*(1-w); q=(q-q.min())/(q.max()-q.min()); return q
def pol(q,a): return q[((a%1)*2047).astype(int)]
if want("void"): # the hole itself: a ragged round opening. One large picture, sharp when it fills the screen
    r=np.random.default_rng(5); e=np.zeros(2048); x=0
    e=np.interp(np.arange(2048),*(lambda c:(c,np.r_[(v:=r.uniform(.84,1.05,len(c)-1)+(r.random(len(c)-1)<.2)*r.uniform(.08,.3,len(c)-1)),v[0]]))(np.r_[0,np.sort(r.integers(20,2028,74)),2048])); rad=.60*pol(e,A+.05*R); m=np.clip((rad-R)*90,0,1); C0=night(90,120,5,13); sw=.32*(1-R)**2 # the stars inside are dragged round the middle
    ang=2*np.pi*(A+sw); q=.18+.55*R; win=C0[((.5+np.sin(ang)*q*.8)*1024).astype(int)%1024,((.42+np.cos(ang)*q*.8)*1024).astype(int)%1024]; win=win*(ss(.05,.62,R)**1.3)[...,None]
    lip=np.exp(-((R-rad)/.012)**2); out=np.clip(R-rad,0,9); glow=np.exp(-out/.10); rgb=ramp(np.exp(-out/.06),[(0,NEAR),(.3,NEAR*.5+FULL*.5),(.6,FULL),(.9,PALE),(1,WHITE)]); rgb=np.where((m>.5)[...,None],win,rgb); rgb=rgb*(1-lip[...,None])+lip[...,None]; col("void",rgb,np.maximum(m,np.maximum(lip,.8*glow))*(1-ss(.9,1,R)))
for k in range(2):
    if want("arms%d"%(k+1)): # what falls round the hole: torn arms wound inwards, thinner towards the outside
        n=noise(1024,2048,14,12,90+k); w=around(91+k,22); tw=A+(.42+.1*k)*np.log(np.clip(R,.05,1)*3); arms=(tw*(3+k*2))%1; d=np.abs(arms-.5)*2; f=ss(.30,.42,R)*np.clip((1-R)/.55,0,1)**.8; j=n[(np.clip(R,0,.999)*1023).astype(int),((tw%1)*2047).astype(int)]; hair=pol(around(95+k,90),tw*1+R*.02)
        v=.62*f+.75*(j-.5)+.25*(pol(w,tw)-.5)-d*.75+.12; a=np.clip(v/.05,0,1)*(1-.75*ss(.60,.72,hair))*ss(.28,.36,R)*(1-ss(.93,.99,R)); save("arms%d"%(k+1),np.clip(1.25-.75*R,.35,1),a); g=np.clip(.8*blur(a,16)+.4*blur(a,5),0,1)*(1-ss(.9,.99,R)); save("arms%dg"%(k+1),np.ones_like(a),g)
if want("bend"): # light bent round the hole: thin broken circles, no two on the same middle
    r=np.random.default_rng(8); T=np.zeros((N,N)); 
    for i in range(9):
        cx,cy=r.uniform(-.03,.03,2); q=np.hypot(X-cx,(Y-cy)*r.uniform(.94,1.06))*2; rad=r.uniform(.42,.93); a0,l=(i*.27+r.random()*.12)%1,r.uniform(.05,.13); t=((A-a0)%1)/l; w=.010*r.uniform(.3,1.1)*np.sin(np.clip(t,0,1)*np.pi)**.8*(t<1); T=np.maximum(T,np.clip((w-np.abs(q-rad))/.0025+.5,0,1)*(w>.0012))
    save("bend",np.ones_like(T),np.maximum(T,.5*blur(T,5)))
yy2,xx2=np.mgrid[0:256,0:256]/256
for k in range(2):
    if want("nova%d"%(k+1)): # everything it swallowed comes out again: long torn blades all round, never even. Eaten from the middle. 16 pictures
        r=np.random.default_rng(50+k); J=[(c+r.normal(0,.20),l*r.uniform(.45,1),r.uniform(.012,.034),r.uniform(-.05,.05)) for c,l,m in zip(np.array([.2,1.25,1.9,2.9,3.7,4.5,5.5])+k*.6,[1,.62,.95,.55,.98,.6,.85],[6,4,6,3,6,4,5]) for _ in range(m)]; n=noise(256,256,9,9,55+k); cells=[]; gl=[]
        for i in range(16):
            u=i/15; g=1-(1-min(1,(i+1.4)/6))**2.4; O=[]
            for a,l,w,b in J: d=np.array((math.cos(a),math.sin(a))); L=.48*l*g; ft=L*.9*float(ss(.28,1,np.array(u)))*(.6+.4*l); O.append(tongue(np.array((.5,.5))+d*ft,np.array((.5,.5))+d*L,w*(1.35-.8*u),r if False else np.random.default_rng(int(a*1e3)%9999+k),2 if i>2 else 0,b))
            m=poly(256,O); q=np.hypot(xx2-.5,yy2-.5)*2; m=erode(m,n,max(0,(u-.45)*1.2)); cells.append((np.clip(1.25-1.0*q,.12,1),m)); gl.append((np.ones_like(m),np.clip(.8*blur(m,10)+.45*blur(m,4),0,1)))
        sheet("nova%d"%(k+1),cells,256,4); sheet("nova%dg"%(k+1),gl,256,4)
if want("glint"): # a star: four hair-thin points
    q=np.minimum(np.abs(xx2-.5)*(1+0*yy2)/.012+np.abs(yy2-.5)/.48,np.abs(yy2-.5)/.012+np.abs(xx2-.5)/.48); a=np.clip((1-q)*3,0,1); h=np.hypot(xx2-.5,yy2-.5); save("glint",np.ones_like(a),np.maximum(a,np.maximum(np.clip((.03-h)*80,0,1),.35*np.exp(-(h/.07)**2))))
