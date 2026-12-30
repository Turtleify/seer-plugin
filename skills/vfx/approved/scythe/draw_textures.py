# Pictures of the rift effects, drawn by numbers (numpy). py -3.14 -X utf8 _draw.py [names]
import numpy as np,sys,os,math
from PIL import Image
os.chdir(os.path.dirname(os.path.abspath(__file__))); W=sys.argv[1:]
def fbm(n,f,o,seed,tile=True,stretch=(1,1)): # tileable noise, 0..1
    r=np.random.default_rng(seed); out=np.zeros((n,n)); a=1; t=0
    for k in range(o):
        fx,fy=max(1,int(f*stretch[0]*2**k)),max(1,int(f*stretch[1]*2**k)); g=r.random((fy,fx)); y,x=np.mgrid[0:n,0:n]/n; X,Y=x*fx,y*fy; i,j=X.astype(int),Y.astype(int); u,v=X-i,Y-j; u,v=u*u*(3-2*u),v*v*(3-2*v); g2=lambda a,b:g[b%fy,a%fx]
        out+=a*((g2(i,j)*(1-u)+g2(i+1,j)*u)*(1-v)+(g2(i,j+1)*(1-u)+g2(i+1,j+1)*u)*v); t+=a; a*=.55
    return out/t
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def ramp(v,stops): xs=[s[0] for s in stops]; C=np.array([s[1] for s in stops],float); return np.stack([np.interp(v,xs,C[:,i]) for i in range(3)],-1)
def save(name,rgb,a=None):
    im=np.clip(rgb,0,255).astype(np.uint8)
    if a is not None: # colour runs on under the clear part, or edges go dark
        im=np.dstack([im,(np.clip(a,0,1)*255).astype(np.uint8)])
    Image.fromarray(im).save(name+".png"); print(name,im.shape)
def want(n): return not W or n in W
N=1024
def warp(f,seed,amt,fr=3):
    dx,dy=fbm(N,fr,4,seed)-.5,fbm(N,fr,4,seed+1)-.5; y,x=np.mgrid[0:N,0:N]; return f[(y+dy*amt).astype(int)%N,(x+dx*amt).astype(int)%N]
if want("cosmos"): # the other side: tileable. Deep black, violet and blue clouds with dark lanes, many tiny stars, few large
    a=warp(fbm(N,3,7,1),11,420); b=warp(fbm(N,2,6,2),21,500); c=warp(fbm(N,4,7,3),31,300); lane=warp(1-np.abs(2*fbm(N,3,6,4)-1),41,300)
    d=ss(.36,.72,a)*(1-.85*ss(.80,.97,lane)); e=ss(.42,.74,b)*(1-.6*ss(.82,.97,lane))
    rgb=ramp(d,[(0,(6,6,30)),(.25,(26,22,112)),(.5,(74,62,222)),(.75,(150,150,255)),(1,(240,243,255))])+ramp(e*ss(.35,.7,c),[(0,(0,0,0)),(.4,(26,10,74)),(.75,(120,40,196)),(1,(214,130,255))])*.8
    r=np.random.default_rng(9); L=np.zeros((N,N)); dens=.25+d+e
    for n,(lo,hi),s in((5200,(.10,.55),0),(700,(.6,1),.8),(60,(1,1.5),1.5)):
        for _ in range(n):
            x,y=r.integers(0,N,2)
            if r.random()>dens[y,x]*.9: continue
            m=r.uniform(lo,hi); q=int(s*4)+1
            for i in range(-q,q+1):
                for j in range(-q,q+1): L[(y+j)%N,(x+i)%N]+=m*math.exp(-(i*i+j*j)/(2*max(.45,s)**2))
    for _ in range(15): # a few with a thin cross of light
        x,y=r.integers(0,N,2); l=r.integers(14,34)
        for i in range(-l,l+1):
            v=(1-abs(i)/l)**2.2; L[y,(x+i)%N]+=v; L[(y+i)%N,x]+=v*.8
        for i in range(-5,6):
            for j in range(-5,6): L[(y+j)%N,(x+i)%N]+=1.6*math.exp(-(i*i+j*j)/5)
    save("cosmos",rgb+np.minimum(L,1.6)[...,None]*np.array([228,234,255]))
# strokes. In the mesh u runs along the cut (0 tail .. 1 head), v across it (0 inner .. 1 outer edge)
y,x=np.mgrid[0:N,0:N]/N
hair=fbm(N,2,3,50,stretch=(2,60)); hair2=fbm(N,3,3,51,stretch=(3,110)); blot=fbm(N,5,5,52)
if want("slashA") or want("slashB"): # white-hot sheet with a violet rim, its inner side torn into long hairs
    for name,sd,cut in(("slashA",0,.52),("slashB",5,.40)):
        h=fbm(N,2,3,60+sd,stretch=(2,46)); h2=fbm(N,3,4,61+sd,stretch=(4,90)); lim=cut*(.25+1.25*h)+.55*(1-x)**1.6*(h2*1.3) # hairs reach inward by different lengths
        d=y-lim; a=ss(0,.035,d)*ss(0,.05+.25*h2,x)*(1-ss(.985,1,y)); a*=1-.9*ss(.56,.72,h2)*(1-ss(.72,.95,y)); core=ss(.02,.30,d)*ss(.25,.55,x+.35*h)
        g=np.random.default_rng(70+sd).random(N+1); hf=np.repeat(np.random.default_rng(71+sd).random(N//9+2),9)[:N]; row=(.7*hf+.3*g[:N])[:,None]; end=1-(1-y)**.6*(.10+.50*row); a*=1-ss(end-.05,end,x) # every hair of the head ends somewhere else
        fold=ss(.50,.62,fbm(N,3,5,66+sd,stretch=(3,70)))*(1-ss(.86,.97,y)); a*=1-.55*fold*(1-ss(.6,.9,y)); core=core**2.4*(1-.85*fold); rgb=ramp(np.clip(core*.9+.35*ss(.80,.97,y)*x,0,1),[(0,(22,14,120)),(.12,(44,30,214)),(.3,(92,86,255)),(.55,(176,188,255)),(.8,(240,244,255)),(1,(255,255,255))]); save(name,rgb,a)
if want("fan"): # ink fan with a saw-toothed edge: dry-brush bristles end at different heights
    k=46; r=np.random.default_rng(4); H=np.repeat(r.uniform(.60,.99,k),2); t=x*k; i=t.astype(int)%k; f=t-t.astype(int); L=r.uniform(.60,.99,k); L2=np.roll(L,-1); top=L[i]*(1-f)**1.0+.42*f*L[i]; top=np.where(f>.86,L[i]*.42+(L2[i]-L[i]*.42)*(f-.86)/.14,top)
    a=ss(0,.012,top-y); v2=fbm(N,3,3,53,stretch=(90,2)); a*=1-ss(.60,.68,v2)*ss(.12,.4,y); rim=1-ss(.0,.045,top-y); rgb=ramp(np.clip(rim+.55*ss(.50,.72,v2)*ss(.1,.8,y),0,1),[(0,(7,5,22)),(.3,(34,26,132)),(.6,(110,112,255)),(1,(250,250,255))]); save("fan",rgb,a)
if want("ink"): # a black stroke with a thin light outline, broken by dry gaps
    lo=.06+.62*fbm(N,4,4,70,stretch=(3,1))**2; hi=1-.55*fbm(N,5,4,71,stretch=(3,1))**2-.05; d=np.minimum(y-lo,hi-y); gap=ss(.60,.68,hair2)*ss(.2,.0,d); a=ss(0,.02,d)*(1-gap)*ss(0,.04,x)*(1-ss(.96,1,x)); rim=1-ss(.02,.085,d)
    save("ink",ramp(rim,[(0,(5,4,16)),(.45,(40,34,170)),(.8,(190,200,255)),(1,(255,255,255))]),a)
if want("wisp"): # electric mist: thin bright curling threads in blue haze, 2 x 2 different ones
    M=512; out=np.zeros((N,N,4)); yy,xx=(np.mgrid[0:M,0:M]/M-.5)*2; R=np.hypot(xx,yy)
    for q in range(4):
        n1=warp(fbm(N,3,6,80+q*7),81+q*7,520)[:M,:M]; n2=warp(fbm(N,4,6,83+q*7),84+q*7,430)[:M,:M]; th=1-np.abs(2*n1-1); th2=1-np.abs(2*n2-1); e=(1-ss(.45,.96,R+.45*(n2-.5)))*(1-ss(.62,.93,R))
        f=np.clip(ss(.90,.995,th)+.8*ss(.93,.998,th2),0,1)*e; hz=ss(.42,.85,n1)*e*.42; v=np.clip(f+hz*.5,0,1); rgb=ramp(v,[(0,(38,28,190)),(.3,(84,84,255)),(.65,(178,196,255)),(1,(255,255,255))]); out[q//2*M:q//2*M+M,q%2*M:q%2*M+M]=np.dstack([rgb,np.clip(f+hz,0,1)*255])
    save("wisp",out[...,:3],out[...,3]/255)
if want("crack"): # broken space: jagged white lines from the middle, black inside the thick ones
    r=np.random.default_rng(12); D=np.full((N,N),9.); Yp,Xp=np.mgrid[0:N,0:N]
    def line(p,q,w0,w1):
        p,q=np.array(p,float),np.array(q,float); x0,x1=int(max(0,min(p[0],q[0])-26)),int(min(N,max(p[0],q[0])+26)); y0,y1=int(max(0,min(p[1],q[1])-26)),int(min(N,max(p[1],q[1])+26))
        if x1<=x0 or y1<=y0: return
        X,Y=Xp[y0:y1,x0:x1],Yp[y0:y1,x0:x1]; d=q-p; t=np.clip(((X-p[0])*d[0]+(Y-p[1])*d[1])/max(1e-6,d@d),0,1); s=np.hypot(X-p[0]-t*d[0],Y-p[1]-t*d[1])/(w0+(w1-w0)*t); D[y0:y1,x0:x1]=np.minimum(D[y0:y1,x0:x1],s)
    def run(p,a,l,w,deep):
        n=max(2,int(l/34)); 
        for i in range(n):
            a2=a+r.normal(0,.42); q=(p[0]+math.cos(a2)*l/n,p[1]+math.sin(a2)*l/n); w2=w*(1-(i+1)/n)+.7; line(p,q,w*(1-i/n)+.7,w2)
            if deep and r.random()<.45: run(q,a2+r.choice([-1,1])*r.uniform(.5,1.1),l*(1-i/n)*r.uniform(.25,.5),w2*.7,deep-1)
            p=q
    for i in range(9): run((N/2,N/2),i*2*math.pi/9+r.uniform(-.25,.25),r.uniform(260,490),r.uniform(3.5,8),3)
    rgb=ramp(np.clip(D/2.6,0,1),[(0,(8,6,30)),(.16,(20,16,80)),(.26,(255,255,255)),(.45,(200,212,255)),(.7,(90,90,255)),(1,(50,40,220))]); save("crack",rgb,np.clip(1.5-D*.45,0,1)**1.5)
if want("crackB"): # broken space: jagged white lines from the middle, black inside the thick ones
    r=np.random.default_rng(31); D=np.full((N,N),9.); Yp,Xp=np.mgrid[0:N,0:N]
    def line(p,q,w0,w1):
        p,q=np.array(p,float),np.array(q,float); x0,x1=int(max(0,min(p[0],q[0])-26)),int(min(N,max(p[0],q[0])+26)); y0,y1=int(max(0,min(p[1],q[1])-26)),int(min(N,max(p[1],q[1])+26))
        if x1<=x0 or y1<=y0: return
        X,Y=Xp[y0:y1,x0:x1],Yp[y0:y1,x0:x1]; d=q-p; t=np.clip(((X-p[0])*d[0]+(Y-p[1])*d[1])/max(1e-6,d@d),0,1); s=np.hypot(X-p[0]-t*d[0],Y-p[1]-t*d[1])/(w0+(w1-w0)*t); D[y0:y1,x0:x1]=np.minimum(D[y0:y1,x0:x1],s)
    def run(p,a,l,w,deep):
        n=max(2,int(l/34)); 
        for i in range(n):
            a2=a+r.normal(0,.42); q=(p[0]+math.cos(a2)*l/n,p[1]+math.sin(a2)*l/n); w2=w*(1-(i+1)/n)+.7; line(p,q,w*(1-i/n)+.7,w2)
            if deep and r.random()<.45: run(q,a2+r.choice([-1,1])*r.uniform(.5,1.1),l*(1-i/n)*r.uniform(.25,.5),w2*.7,deep-1)
            p=q
    for i in range(9): run((N/2,N/2),i*2*math.pi/9+r.uniform(-.25,.25),r.uniform(260,490),r.uniform(3.5,8),3)
    rgb=ramp(np.clip(D/2.6,0,1),[(0,(8,6,30)),(.16,(20,16,80)),(.26,(255,255,255)),(.45,(200,212,255)),(.7,(90,90,255)),(1,(50,40,220))]); save("crackB",rgb,np.clip(1.5-D*.45,0,1)**1.5)
if want("crackC"): # broken space: jagged white lines from the middle, black inside the thick ones
    r=np.random.default_rng(57); D=np.full((N,N),9.); Yp,Xp=np.mgrid[0:N,0:N]
    def line(p,q,w0,w1):
        p,q=np.array(p,float),np.array(q,float); x0,x1=int(max(0,min(p[0],q[0])-26)),int(min(N,max(p[0],q[0])+26)); y0,y1=int(max(0,min(p[1],q[1])-26)),int(min(N,max(p[1],q[1])+26))
        if x1<=x0 or y1<=y0: return
        X,Y=Xp[y0:y1,x0:x1],Yp[y0:y1,x0:x1]; d=q-p; t=np.clip(((X-p[0])*d[0]+(Y-p[1])*d[1])/max(1e-6,d@d),0,1); s=np.hypot(X-p[0]-t*d[0],Y-p[1]-t*d[1])/(w0+(w1-w0)*t); D[y0:y1,x0:x1]=np.minimum(D[y0:y1,x0:x1],s)
    def run(p,a,l,w,deep):
        n=max(2,int(l/34)); 
        for i in range(n):
            a2=a+r.normal(0,.42); q=(p[0]+math.cos(a2)*l/n,p[1]+math.sin(a2)*l/n); w2=w*(1-(i+1)/n)+.7; line(p,q,w*(1-i/n)+.7,w2)
            if deep and r.random()<.45: run(q,a2+r.choice([-1,1])*r.uniform(.5,1.1),l*(1-i/n)*r.uniform(.25,.5),w2*.7,deep-1)
            p=q
    for i,(a,l) in enumerate(((.2,500),(1.5,250),(2.5,430),(3.9,200),(4.6,480))): run((N/2,N/2),a+r.uniform(-.2,.2),l,r.uniform(9,14),3) # few long arms
    rgb=ramp(np.clip(D/2.6,0,1),[(0,(8,6,30)),(.16,(20,16,80)),(.26,(255,255,255)),(.45,(200,212,255)),(.7,(90,90,255)),(1,(50,40,220))]); save("crackC",rgb[::2,::2],(np.clip(1.5-D*.45,0,1)**1.5)[::2,::2])
if want("crackD"): # broken space: jagged white lines from the middle, black inside the thick ones
    r=np.random.default_rng(83); D=np.full((N,N),9.); Yp,Xp=np.mgrid[0:N,0:N]
    def line(p,q,w0,w1):
        p,q=np.array(p,float),np.array(q,float); x0,x1=int(max(0,min(p[0],q[0])-26)),int(min(N,max(p[0],q[0])+26)); y0,y1=int(max(0,min(p[1],q[1])-26)),int(min(N,max(p[1],q[1])+26))
        if x1<=x0 or y1<=y0: return
        X,Y=Xp[y0:y1,x0:x1],Yp[y0:y1,x0:x1]; d=q-p; t=np.clip(((X-p[0])*d[0]+(Y-p[1])*d[1])/max(1e-6,d@d),0,1); s=np.hypot(X-p[0]-t*d[0],Y-p[1]-t*d[1])/(w0+(w1-w0)*t); D[y0:y1,x0:x1]=np.minimum(D[y0:y1,x0:x1],s)
    def run(p,a,l,w,deep):
        n=max(2,int(l/34)); 
        for i in range(n):
            a2=a+r.normal(0,.42); q=(p[0]+math.cos(a2)*l/n,p[1]+math.sin(a2)*l/n); w2=w*(1-(i+1)/n)+.7; line(p,q,w*(1-i/n)+.7,w2)
            if deep and r.random()<.45: run(q,a2+r.choice([-1,1])*r.uniform(.5,1.1),l*(1-i/n)*r.uniform(.25,.5),w2*.7,deep-1)
            p=q
    run((N*.5,N*.5),.15,490,17,3); run((N*.5,N*.5),3.3,490,17,3)
    for i in range(5): run((N*r.uniform(.25,.75),N*(.5+r.uniform(-.03,.03))),r.choice([-1,1])*r.uniform(.9,2.2),r.uniform(120,330),r.uniform(5,9),2) # one long fissure with side cracks
    rgb=ramp(np.clip(D/2.6,0,1),[(0,(8,6,30)),(.16,(20,16,80)),(.26,(255,255,255)),(.45,(200,212,255)),(.7,(90,90,255)),(1,(50,40,220))]); save("crackD",rgb[::2,::2],(np.clip(1.5-D*.45,0,1)**1.5)[::2,::2])
if want("pane"): # what is seen in a splinter of the broken air: the other sky, brighter, with slanting glints; a white strip at the foot colours the rims
    c=np.asarray(Image.open("cosmos.png").convert("RGB")).astype(float)[::2,::2]; y2,x2=np.mgrid[0:512,0:512]/512; g=ss(.80,.97,np.sin((x2*1.3+y2)*19+4*fbm(N,3,3,99)[::2,::2])); c=c*1.35+np.array([20,18,60])+g[...,None]*np.array([90,96,150]); c[486:]=255; save("pane",c)
if want("lick"): # light that comes after the blade: tongues that lean back along the cut, white inside, violet at the edge, loose flecks above
    lean=(1-y)**1.3*.34; X=np.clip(x+lean,0,.999); r=np.random.default_rng(21); H=np.zeros((N,N))
    for c,w0,h0 in zip(np.sort(r.uniform(.05,1.0,30)),r.uniform(.014,.040,30),r.uniform(.30,.98,30)): H=np.maximum(H,h0*np.clip(1-np.abs(X-c)/w0/2.0,0,1)**.75)
    H=np.maximum(H,.10+.14*fbm(N,7,3,22)); wob=.30*(fbm(N,6,5,23)-.5); d=H-(1-y)+wob*ss(0,.4,1-y); fl=ss(.80,.84,fbm(N,16,3,24,stretch=(2,1)))*ss(.0,.25,d+.26)*(d<0)
    a=np.maximum(ss(0,.018,d),fl)*ss(0,.10,x)*(1-ss(.93,1,x))*(1-ss(.74,.99,y+.22*(fbm(N,9,4,25)-.5))); fo=fbm(N,4,4,26,stretch=(9,1))[(np.arange(N)[:,None]*np.ones((1,N),int)),(X*N).astype(int)]; c=ss(.0,.26,d)*(1-.8*ss(.50,.66,fo)); a*=1-.45*ss(.60,.74,fo)
    save("lick",ramp(c,[(0,(56,44,235)),(.25,(110,110,255)),(.5,(196,206,255)),(.75,(250,251,255)),(1,(255,255,255))]),a)
if want("glow"): R=np.hypot(x-.5,y-.5)*2; save("glow",np.full((N,N,3),255.)[:256,:256],(np.exp(-(R*2.3)**2)*(1-ss(.8,1,R)))[::4,::4])
if want("streak"): v=np.abs(y-.5+.05*(1-(2*x-1)**2)-.03)*2; w=np.sin(np.pi*x**1.7)**.8*(.12+.88*x); a=np.exp(-(v/(.012+.075*w))**2)*ss(0,.1,x)*(1-ss(.95,1,x)); save("streak",ramp(a,[(0,(70,60,255)),(.4,(140,150,255)),(1,(255,255,255))])[::4,::2],(a**.8)[::4,::2])
if want("star"): # freeze star: four slim blades with a ridge, slate, white towards the tips, yellow only where they cross the glow
    X,Y=(x-.5)*2,(y-.5)*2; a=np.zeros((N,N)); rgb=np.zeros((N,N,3)); gr=fbm(N,3,4,96,stretch=(6,6))
    for ang,L,w,white in((-56,.99,.115,.93),(-131,.97,.108,.95),(50,.82,.100,.42),(135,.76,.096,.38)):
        c,s0=math.cos(math.radians(ang)),math.sin(math.radians(ang)); u=(X*c+Y*s0)/L; v=(-X*s0+Y*c); half=w*np.clip(1-u,0,1)**.92; d=(half-np.abs(v)); m=ss(0,.004,d)*(u>=-.02)
        k=ss(white-.006,white+.006,u+.10*np.sign(v)*v/w); col=np.where((v>0)[...,None],np.array([84,92,120.]),np.array([62,68,96.])); col=col*(1-k[...,None])+np.where((v>0)[...,None],np.array([255,255,255.]),np.array([214,222,255.]))*k[...,None]
        ye=ss(.13,.16,u+.9*v)*(1-ss(white-.10,white-.02,u+1.6*v))*(white<.6)*.9; yc=np.where((v>0)[...,None],np.array([255,248,120.]),np.array([255,206,40.])); col=col*(1-ye[...,None])+yc*ye[...,None]
        rim=(1-ss(.0,.010,d))[...,None]; col=col*(1-rim*.8)+np.array([235,240,255])*rim*.8; rgb=np.where((m>a)[...,None],col,rgb); a=np.maximum(a,m)
    save("star",rgb,a)
if want("shard"): # one splinter of glass sky, 2x2: drawn dark with bright edges
    out=np.zeros((N,N,4)); r=np.random.default_rng(3); M=512; yy,xx=(np.mgrid[0:M,0:M]/M-.5)*2
    for q in range(4):
        k=[3,4,4,5][q]; an=np.sort(r.uniform(0,2*np.pi,k)+0); an=np.arange(k)*2*np.pi/k+r.uniform(-.35,.35,k); rad=r.uniform(.45,.95,k); P=np.stack([np.cos(an)*rad,np.sin(an)*rad],1); d=np.full((M,M),9.)
        for i in range(k): p,s=P[i],P[(i+1)%k]; e=s-p; n=np.array([-e[1],e[0]])/np.hypot(*e); d=np.minimum(d,(xx-p[0])*n[0]+(yy-p[1])*n[1])
        lit=.5+.5*np.sin(xx*3+yy*5+q); rgb=ramp(np.clip(1-ss(.0,.07,d)+.30*ss(.72,.95,lit),0,1),[(0,(14,12,48)),(.3,(60,58,200)),(.6,(170,184,255)),(1,(255,255,255))]); out[q//2*M:q//2*M+M,q%2*M:q%2*M+M]=np.dstack([rgb,ss(0,.012,d)*255])
    save("shard",out[...,:3],out[...,3]/255)
if want("mote"): # a grain of the other sky: a tiny splinter that glints, 2 x 2 different ones
    out=np.zeros((512,512,4)); yy,xx=(np.mgrid[0:256,0:256]/256-.5)*2; r=np.random.default_rng(5)
    for q in range(4):
        a=r.uniform(0,3.1); u=xx*math.cos(a)+yy*math.sin(a); v=-xx*math.sin(a)+yy*math.cos(a); l,w=[(.85,.10),(.6,.16),(.95,.05),(.5,.12)][q]; body=1-np.abs(u)/l-np.abs(v)/w; gl=np.exp(-np.abs(xx)*26-np.abs(yy)*3.2)+np.exp(-np.abs(yy)*26-np.abs(xx)*3.2)
        al=np.clip(ss(0,.15,body)+gl*.55*(1-ss(.7,1,np.hypot(xx,yy))),0,1); out[q//2*256:q//2*256+256,q%2*256:q%2*256+256]=np.dstack([ramp(al,[(0,(70,66,255)),(.4,(170,184,255)),(.8,(255,255,255))]),al*255])
    save("mote",out[...,:3],out[...,3]/255)
