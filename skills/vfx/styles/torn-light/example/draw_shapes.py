# Shapes for the two bursts in the torn light stills, written next to this file. Names as arguments redraw only those: draw_shapes.py lick1 splat
# White where it shines; the grey value is the cel tone (1 light root .. .1 dark tip), so one tint gives a whole ink-and-paint shard.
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
def cel(v,n,cuts): # flat tones with a torn border between them
    f=v+.22*(n-.5); t=np.full(v.shape,cuts[0][1])
    for c,x in cuts[1:]: t=np.where(f>c,x,t)
    return np.asarray(Image.fromarray((t*255).astype("u1")).filter(ImageFilter.GaussianBlur(.8)))/255.
CUTS=[(0,1.),(.46,.84),(.70,.46),(.84,.12)] # mostly one flat colour; only the tips go dark
def horn(p0,pc,p1,w,peak=.4,n=40): # a curved blade, needle-thin at both ends
    t=np.linspace(0,1,n)[:,None]; p0,pc,p1=(np.array(q,float) for q in(p0,pc,p1)); c=(1-t)**2*p0+2*t*(1-t)*pc+t*t*p1; d=np.gradient(c,axis=0); d/=np.hypot(d[:,0],d[:,1])[:,None]+1e-9; m=np.stack([-d[:,1],d[:,0]],1); q=t[:,0]
    f=np.where(q<peak,q/peak,(1-q)/(1-peak)); f=(np.sin(f*np.pi/2)**1.35)[:,None]*w; return [tuple(x) for x in c+m*f]+[tuple(x) for x in (c-m*f)[::-1]]
SHARDS=[ # each: ONE compact scrap: a fat ragged body, a short tail, two or three horns. root, bend, tip, half width, where it is fattest
 [((.44,.92),(.36,.58),(.60,.06),.125,.42),((.46,.62),(.36,.40),(.22,.24),.060,.35),((.56,.52),(.70,.44),(.80,.30),.040,.35)],
 [((.58,.94),(.62,.62),(.40,.08),.115,.45),((.52,.60),(.66,.42),(.74,.12),.070,.38)],
 [((.50,.90),(.44,.60),(.50,.05),.135,.40),((.54,.66),(.74,.52),(.72,.22),.065,.40),((.44,.60),(.26,.50),(.28,.26),.055,.40)],
 [((.42,.94),(.62,.66),(.48,.07),.095,.42),((.54,.56),(.66,.42),(.70,.28),.045,.4)]]
def warp(m,seed,k=.05): # a torn outline: the mask is read through two noises
    H,W=m.shape; dx=(noise(H,W,7,7,seed,2)-.5)*2*k*W; dy=(noise(H,W,5,7,seed+1,2)-.5)*2*k*H; gy,gx=np.mgrid[0:H,0:W]; return m[np.clip(gy+dy,0,H-1).astype(int),np.clip(gx+dx,0,W-1).astype(int)]
for k,B in enumerate(SHARDS):
    if want("shard%d"%(k+1)): # a torn piece of flame flying upwards: 16 pictures. It snaps open, holds, then tears into slivers and is gone
        r=np.random.default_rng([5,12,23,41][k]); fl=poly(256,[horn((x,y),(x+.01,y-.05),(x+r.uniform(-.03,.03),y-r.uniform(.07,.13)),.010) for x,y in zip(r.uniform(.2,.8,6),r.uniform(.16,.7,6))]); n=noise(256,256,4,11,60+k); n2=noise(256,256,5,9,80+k); st=noise(256,256,3,26,90+k,2); tone=np.clip((.6*cel(1-yy,n2,CUTS)+.4*np.clip(1.15-1.05*(1-yy),.1,1))*(.72+.5*st),0,1); cells=[]
        cuts=poly(256,[horn((x,y),(x+r.uniform(-.03,.03),y-.09),(x+r.uniform(-.04,.04),y-r.uniform(.14,.24)),.009) for x,y in zip(r.uniform(.40,.60,4),r.uniform(.45,.85,4))])
        for i in range(16):
            g=[.45,.8][i] if i<2 else 1; root=np.array(B[0][0]); S=lambda q: tuple(root+(np.array(q)-root)*(g**.6,g)); u=max(0,(i-2)/13)
            m=poly(256,[horn(S(a),S(b),S(c),w*(1.15-.45*u),pk) for a,b,c,w,pk in B]); m=warp(np.maximum(m-cuts*(i>5),0),200+k,.045)
            cells.append((tone,np.maximum(erode(m,n*.70+.30*(1-yy),.02+.84*u**1.5 if i>4 else 0),erode(fl,n2,max(0,u-.3)) if i>4 else 0)))
        cells=[(np.where(a>.5,t,np.clip(t*1.1+.1,0,1)),np.maximum(a*(.80+.20*ss(.25,.6,st)),.38*blur(a,9)+.25*blur(a,4))) for t,a in cells] # its own glow, and streaks you can half see through
        sheet("shard%d"%(k+1),cells,256,4)
for k in range(2):
    if want("blast%d"%(k+1)): # the splash at the root: a fan of tongues out of one point, first short and fat, then long and torn off at the foot
        r=np.random.default_rng(100+k*7); n=noise(256,256,4,8,120+k); J=[(a+r.uniform(-.09,.09),r.uniform(.5,1)*(1-.42*abs(a)/1.45),r.uniform(.065,.12),r.uniform(-.12,.12)) for a in np.linspace(-1.12,1.12,11)]; cells=[]
        for i in range(16):
            u=i/15; g=1-(1-min(1,(i+1.6)/7))**2.4; O=[]
            for a,l,w,bow in J:
                L=.90*l*g; foot=.80*L*ss(.30,1,np.array(u))*(.6+.5*l); d=np.array((math.sin(a),-math.cos(a))); c=np.array((.5+.10*math.sin(a),.90)); O.append(tongue(c+d*foot,c+d*L,w*(1.25-.75*u),r,1 if i>4 else 0,bow))
            m=warp(poly(256,O),300+k,.04); R=np.hypot(xx-.5,yy-.93); hub=(np.hypot((xx-.5)*.55,(yy-.86)*1.6+.03*np.sin(xx*41))<.075*g*(1-ss(.25,.62,np.array(u)))).astype("f4")
            ry=noise(64,720,3,54,140+k,2)[(np.clip(R,0,.99)*63).astype(int),((np.arctan2(yy-.93,xx-.5)/(2*np.pi)%1)*719).astype(int)]; cells.append((np.clip((.5*cel(np.clip(R/.95,0,1),n,[(0,1.),(.34,.86),(.56,.62),(.76,.34)])+.5*np.clip(1.12-.95*R,.2,1))*(.74+.46*ry),0,1),erode(np.maximum(m,hub),n,max(0,(u-.42)*1.25))))
        sheet("blast%d"%(k+1),cells,256,4); sheet("blast%dg"%(k+1),[(np.ones((256,256)),np.clip(.75*blur(a,13)+.45*blur(a,5),0,1)*ss(0,.09,np.minimum(np.minimum(xx,1-xx),np.minimum(yy,1-yy)))) for t,a in cells],256,4) # the same shape, blurred: its glow follows its outline
Y,X=np.mgrid[0:512,0:512]/512
if want("ring"): # a circle struck with a dry brush: thick on one side, broken, with hairs that miss the line. Four pictures
    R=np.hypot(X-.5,Y-.5); A=np.arctan2(Y-.5,X-.5)/(2*np.pi)%1; cells=[]; P=lambda c,s: np.asarray(Image.fromarray(noise(8,2048,1,c,s).astype("f4")))[4][(A*2047).astype(int)]
    big=P(5,3); fine=noise(2048,64,90,1,8)[(np.clip((R-.36)/.14,0,1)*2047).astype(int),(A*63).astype(int)]
    for i in range(4):
        u=i/3; rad=.425+.022*np.sin(A*2*np.pi+1)+.012*np.sin(A*4*np.pi); w=(.003+.026*ss(.45,.95,big)*(.4+.6*np.cos((A-.12)*2*np.pi)**2))*(1-.45*u); d=np.abs(R-rad-.006*(P(9,5)-.5)); a=1-ss(w-.003,w+.003,d); a*=ss(.46+.24*u,.50+.24*u,P(5,19)); a*=ss(.30,.36,fine+(1-u)*.25); cells.append((np.ones_like(X),a))
    sheet("ring",cells,512,2)
if want("scratch"): # marks torn into the floor by the hit: needles running outwards, uneven; later only their far ends are left
    r=np.random.default_rng(7); J=[(c+r.normal(0,.26),r.uniform(.25,1)**1.2,r.uniform(.006,.030),r.uniform(-.06,.06)) for c in (.3,1.5,2.5,3.9,5.3) for _ in range(6)]; cells=[]
    for i in range(4):
        u=i/3; O=[]
        for a,l,w,b in J: d=np.array((math.cos(a),math.sin(a))); c=np.array((.5,.5)); L=.48*l*(.8+.2*min(1,u*2)); O.append(tongue(c+d*(.05+L*.80*u*(.7+.3*l)),c+d*L,w*(1.2-.6*u),r,0,b))
        cells.append((np.ones_like(X),poly(512,O)))
    sheet("scratch",cells,512,2)
def beam(name,strokes,L=1024,H=256,extra=None): # strokes run left to right along the arc: v 0 = outer edge
    im=Image.new("L",(L*2,H*4),0); d=ImageDraw.Draw(im)
    for o,f in strokes: d.polygon([(x*L*2,y*H*4) for x,y in o],fill=f)
    a=np.asarray(im.resize((L,H),Image.LANCZOS)).astype("f4")/255
    if extra is not None: a=extra(a)
    a=np.rot90(a,-1); save(name,np.ones_like(a),a) # a Beam lays the picture's height along its length
def lens(u0,u1,c,w,peak=.4,bow=0,n=120): # a stroke thin as a needle at both ends, fattest at `peak`
    t=np.linspace(0,1,n); f=np.where(t<peak,(t/peak),(1-t)/(1-peak)); f=np.sin(f*np.pi/2)**1.25; m=c+bow*np.sin(t*np.pi); x=u0+(u1-u0)*t; return list(zip(x,m-w*f))+list(zip(x[::-1],(m+w*f)[::-1]))
if want("slash"): # the bright arc: one fat body, cut open by long thin gaps along its inner side, with loose hairs
    beam("slash",[(lens(.0,.99,.44,.34,.26),255),(lens(.16,.90,.60,.016,.5,.02),0)])
if want("flow"): # soft streaks running along the arc: what the light is made of
    r=np.random.default_rng(77); beam("flow",sorted([(lens(u,min(.99,u+r.uniform(.35,.85)),c,r.uniform(.006,.034),r.uniform(.25,.5),r.uniform(-.03,.03)),int(r.uniform(70,235))) for c,u in zip(r.uniform(.08,.92,54),r.uniform(0,.4,54))],key=lambda s:s[1]),extra=lambda a:np.clip(.75*blur(a,2)+.45*blur(a,9),0,1))
if want("halo"):
    v,u=np.mgrid[0:256,0:1024]/np.array([256,1024]).reshape(2,1,1); f=np.where(u<.36,u/.36,(1-u)/.64); w=.05+.40*np.sin(np.clip(f,0,1)*np.pi/2)**1.1; a=np.exp(-((v-.46)/w*1.75)**2)*ss(0,.10,f); a*=ss(0,.05,v)*(1-ss(.95,1,v)); a=np.rot90(a,-1); save("halo",np.ones_like(a),a)
if want("ink"): # dry brush: a bundle of bristles, joined at the start, split and blunt at the end
    r=np.random.default_rng(31); S=[]
    for i in range(46):
        c=r.uniform(.10,.90); u0=.02+.16*abs(c-.5)+r.uniform(0,.08); u1=r.uniform(.62,.99); S.append((lens(u0,u1,c,r.uniform(.008,.034),r.uniform(.25,.7),r.uniform(-.04,.04)),255))
    for i in range(16): u0=r.uniform(.25,.8); S.append((lens(u0,u0+r.uniform(.12,.4),r.uniform(.1,.9),r.uniform(.004,.012),.5),0))
    n=noise(256,1024,60,7,33); beam("ink",S,extra=lambda a:a*np.clip((n-ss(.55,1.05,np.linspace(0,1,1024))[None]*.55-.12)/.05,0,1))
if want("hair"): # a few single hairs of ink, wide apart
    r=np.random.default_rng(9); beam("hair",[(lens(r.uniform(0,.25),r.uniform(.75,1),c+r.uniform(-.03,.03),r.uniform(.007,.02),r.uniform(.3,.6),r.uniform(-.10,.10)),255) for c in np.linspace(.12,.88,9)])
if want("needle"): # a spark: a long thin diamond, flying upwards in the picture
    f=np.clip(np.where(yy<.62,yy/.62,(1-yy)/.38),0,1)**1.3; d=np.abs(xx-.5); core=1-ss(.7,1.,d/(.026*f+1e-4)); glow=.42*np.exp(-(d/(.075*f+1e-4))**2)*ss(0,.2,f); save("needle",np.ones((256,256)),np.maximum(core*(f>.02),glow))
if want("flare"): # hit star: four long points and four short ones
    c=(.5,.5); r=np.random.default_rng(2); O=[tongue((.5-math.cos(a)*.03,.5-math.sin(a)*.03),(.5+math.cos(a)*l,.5+math.sin(a)*l),w,r) for a,l,w in [(q*math.pi/2+.1,.49 if q%2==0 else .36,.045) for q in range(4)]+[(q*math.pi/2+.85,.20,.03) for q in range(4)]]; save("flare",np.ones((512,512)),poly(512,O))
if want("bit"): # crumbs and sparks: 2 x 2 small hard splinters
    r=np.random.default_rng(4); sheet("bit",[(np.ones((128,128)),poly(128,[[(.5+math.cos(a)*q*.40,.5+math.sin(a)*q*.40) for a,q in zip(np.linspace(0,2*np.pi,m,endpoint=False)+r.uniform(-.3,.3,m),r.uniform(.35,1,m))]])) for m in(4,3,5,4)],128,2)
if want("dot"):
    q=np.hypot(X[::4,::4]-.5,Y[::4,::4]-.5); save("dot",np.ones((128,128)),np.clip((.42-q)/.03,0,1))
if want("glow"):
    q=np.hypot(X-.5,Y-.5)*2; save("glow",np.ones((512,512)),np.clip((np.exp(-q*q*4.5)-.012),0,1))

# LIVING SHAPES: outlines come from noise that travels, so the thing moves like a force and not like a cut-out ------------------------------------
def smp(N,v,u): H,W=N.shape; return N[(np.clip(v,0,.999)*H).astype(int),((u%1)*W).astype(int)]
def loopn(h,w,cy,cx,seed,oct=3): # noise that joins itself left to right
    a=noise(h,w*2,cy,cx*2,seed,oct); t=np.linspace(0,1,w)[None]; b=a[:,:w]*t+a[:,w:]*(1-t); return (b-b.min())/(b.max()-b.min())
def runn(seed,cy,cx,oct=3): return loopn(1024,256,cx,cy,seed,oct) # rows = across, columns = up; it repeats upwards
for k in range(3):
    if want("lick%d"%(k+1)): # one flame, 16 pictures: it shoots up, its waist sways, its tip splits, and it is torn off from the foot and gone
        A,B,D=runn(400+k*9,3,7),runn(401+k*9,4,17),runn(402+k*9,3,3); x=xx-.5; h=.97-yy; cells=[]; glows=[]
        for i in range(16):
            u=i/15; H=.93*(1-(1-min(1,(i+1.3)/6))**2.2); t=i*.085; q=np.clip(h/H,0,1.2)
            sway=(smp(D,np.full_like(x,.5),h*.55-t)-.5)*.50*q**1.2; X_=x-sway
            w=(.02+.17*np.sin(np.clip(q**.62,0,1)*np.pi)**.8)*(1.05-.35*u)*(1-.30*q)
            n1=smp(A,xx-sway,h*.7-t); n2=smp(B,xx-sway,h*.8-t*1.4)
            v=1-np.abs(X_)/w-(.95*n1+.95*n2-.80)*(.45+1.35*q); v=np.where((h<.004)|(q>=1.0),-1,v); v-=1.3*np.clip(q-.80,0,1)
            v-=1.5*(1-ss(0,.17,h*(.45+1.1*n2)))**1.5 # roots end in ragged points of different height, never on a line
            foot=1.35*ss(.34,1,np.array(u)); v-=np.clip(foot*(1.25-q)-.25,0,9)*(.6+.8*n1)*1.5
            a=np.clip(v/.05+.5,0,1); heat=np.clip(.55*np.clip(v,0,1)+.75*(1-q)-.55*u*q,0,1)
            tone=np.clip(.45*cel(np.clip(1-heat*1.25,0,1),n2,CUTS)+.55*np.clip(.22+1.1*heat,0,1),0,1); edge=ss(0,.05,np.minimum(np.minimum(xx,1-xx),yy)); a=a*edge
            cells.append((tone,np.maximum(a*(.82+.18*n2),.30*blur(a,6)*edge))); glows.append((np.ones_like(a),np.clip(.8*blur(a,14)+.4*blur(a,5),0,1)*ss(0,.09,np.minimum(np.minimum(xx,1-xx),np.minimum(yy,1-yy)))))
        sheet("lick%d"%(k+1),cells,256,4); sheet("lick%dg"%(k+1),glows,256,4)
VV,UU=np.mgrid[0:256,0:1024]/np.array([256,1024]).reshape(2,1,1)
for k in range(2):
    if want("surge%d"%(k+1)): # the arc's body: fat where it bursts out, ragged, tongues blown off backwards on its outside, ending in split needles
        n=noise(256,1024,5,13,500+k*7); m=noise(256,1024,11,30,501+k*7); c=.47+.05*np.sin(UU*7+k*2)*UU+.06*(noise(4,1024,1,5,502+k)[1][None]-.5)
        f=np.where(UU<.20,.15+.85*np.sin(np.clip(UU/.20,0,1)*np.pi/2),np.clip((1-UU)/.80,0,1)**.85)*ss(0,.02,UU); sh=np.clip(UU+(.47-VV)*.22,0,.999); N=n[(VV*255).astype(int),(sh*1023).astype(int)]; M=m[(VV*255).astype(int),(sh*1023).astype(int)]
        d=np.abs(VV-c)/(.27*f+1e-4); out=np.where(VV<c,1.25,.75); v=1-d+(.95*(N-.5)+.5*(M-.5))*(.35+1.2*np.clip(d,0,1.4))*out*(.6+.9*UU); v=np.where(d>2.3,-1,v)
        a=np.clip(v/.06+.5,0,1)*ss(0,.03,VV)*(1-ss(.97,1,VV)); st=noise(256,1024,34,5,503+k,2); a*=1-ss(.60,.72,st)*ss(.25,.9,UU)*.85
        a=np.rot90(a,-1); save("surge%d"%(k+1),np.ones_like(a),a); g=np.clip(.8*blur(a,13)+.4*blur(a,5),0,1)*np.rot90(ss(0,.08,np.minimum(VV,1-VV))*ss(0,.03,UU)*(1-ss(.97,1,UU)),-1); save("surge%dg"%(k+1),np.ones_like(a),g)
if want("current"): # threads of force that run along the arc; the picture repeats, so it can travel
    n=loopn(256,1024,9,6,520,3); m=loopn(256,1024,20,9,521,2); th=np.clip(1-np.abs(2*n-1)*5.0,0,1)**1.5+.7*np.clip(1-np.abs(2*m-1)*4.5,0,1)**2; a=np.clip(th,0,1)*np.exp(-((VV-.5)/.23)**4); a=np.clip(a+.35*blur(a,4),0,1); a=np.rot90(a,-1); save("current",np.ones_like(a),a)
if want("splat"): # what is thrown flat over the ground: uneven tongues running outwards. 2 x 2
    R=np.hypot(X-.5,Y-.5)*2; A_=(np.arctan2(Y-.5,X-.5)/(2*np.pi))%1; P1=loopn(64,1024,2,9,540); P2=loopn(64,1024,3,34,541); cells=[]
    for i in range(4):
        u=i/3; e=(.25+.55*u**.6)*(.45+1.1*smp(P1,R*.5,A_)); v=e+.45*(smp(P2,R*.6,A_)-.5)-R; v-=np.clip(u*1.25-R*1.1-.05,0,9)*1.4*(.5+smp(P2,R,A_)); cells.append((np.clip(1.1-.6*R,.3,1),np.clip(v/.05+.5,0,1)*(1-ss(.90,.99,R))))
    sheet("splat",cells,512,2)
for k in range(3):
    if want("brush%d"%(k+1)): # ink thrown by hand: one heavy load at the start, hairs that part, gaps, ends of all lengths
        st=noise(256,1024,30,2,600+k*5,2); fat=noise(256,1024,7,3,601+k*5); gap=noise(256,1024,12,8,602+k*5); c=.5+[.05,-.07,.02][k]*np.sin(UU*5+k); f=np.sin(np.clip(UU/.30,0,1)*np.pi/2)**.8*np.clip((1.02-UU)/.72,0,1)**.35
        d=np.abs(VV-c)/([.24,.34,.29][k]*f*(.55+.9*fat)+1e-4); v=.95-d+.7*(st-.5)*(.3+1.3*UU); ends=ss(-.22,.30,st*.75+.30-UU*[.62,.72,.80][k]); a=np.clip(v/.07+.5,0,1)*np.clip((ends-.30)/.06,0,1)*(1-ss(.56,.66,st)*ss(.12,.6,UU))*(1-ss(.70,.76,gap)*ss(.3,.7,UU))*ss(0,.03,VV)*(1-ss(.97,1,VV))*ss(0,.02,UU)
        a=np.rot90(a,-1); save("brush%d"%(k+1),np.ones_like(a),a)
