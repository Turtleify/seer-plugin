# Every stroke, star, puff and horn of the fighter, drawn as solid coloured meshes. Runs in Blender:
#   blender -b --factory-startup -P vfx/shapes.py -- [sheet]      -> vfx/shapes.json (and vfx/sheet.png)
# Roblox axes: x right, y up, -z ahead, studs. Palette: 0 black, 1 white, 2 accent, 3 flipped accent, 4 deep accent
import sys,os,json,math,random
here=os.getcwd(); sys.path.insert(0,here+"/vfx")
import numpy as np, arcs
pi=math.pi; A=np.array; un=lambda v:v/max(np.linalg.norm(v),1e-9)
class Mesh:
    def __init__(s): s.v=[];s.f=[];s.c=[]
    def quad(s,a,b,c,d,col):
        n=len(s.v); s.v+=[a,b,c,d]; s.f+=[(n,n+1,n+2),(n,n+2,n+3)]; s.c+=[col,col]
    def tri(s,a,b,c,col): n=len(s.v); s.v+=[a,b,c]; s.f.append((n,n+1,n+2)); s.c.append(col)
    def weld(s): # merge equal points
        ix={};nv=[];m=[]
        for p in s.v:
            k=tuple(np.round(p,3)); 
            if k not in ix: ix[k]=len(nv); nv.append(k)
            m.append(ix[k])
        F=[(m[a],m[b],m[c],q) for (a,b,c),q in zip(s.f,s.c)]; F=[f for f in F if len({f[0],f[1],f[2]})==3]; s.v=nv; s.f=[f[:3] for f in F]; s.c=[f[3] for f in F]
def strand(M,line,u0,u1,depth,width,bands,thick=.1,seg=40): # line(u)->(point, inward, normal). bands: [(share, colour)...] from the outer edge in
    seg=max(5,int(seg*.66)); cuts=[0]; [cuts.append(cuts[-1]+b[0]) for b in bands]; cuts=[c/cuts[-1] for c in cuts]; prev=None
    for i in range(seg+1):
        k=i/seg; u=u0+(u1-u0)*k; P,I,N=line(u); d,w=depth(k),max(width(k),0); row=[]
        for c in cuts: q=P+I*(d+w*c); h=N*thick*w*math.sin(pi*c); row.append((q+h,q-h))
        if prev is not None:
            for j,b in enumerate(bands):
                M.quad(prev[j][0],row[j][0],row[j+1][0],prev[j+1][0],b[1]); M.quad(prev[j][1],prev[j+1][1],row[j+1][1],row[j][1],b[1])
        prev=row
def teeth(R,n,deep): # a torn edge: leaning teeth, no two alike
    t=[0]; 
    while t[-1]<1: t.append(t[-1]+R.uniform(.5,1.6)/n)
    h=[R.uniform(.25,1)*deep for _ in t]
    def f(k):
        i=max(j for j in range(len(t)) if t[j]<=k) if k<t[-1] else len(t)-2; i=min(i,len(t)-2); x=(k-t[i])/(t[i+1]-t[i]); return 1-h[i]*x**.8
    return f
lens=lambda peak,sharp=1:(lambda k:(math.sin(pi*k**(math.log(.5)/math.log(peak))))**sharp)
# ---- strokes that follow the real blade
def blade_line(clip,w,t0,t1,reach,travel=False):
    c,dt,P=arcs.path(clip,w); Q=A([arcs.tips(r,w)[1] for r in c["frames"]])
    if travel: 
        mv=A([r[48] for r in c["frames"]]); mv=mv-mv[int(t0/dt)]; P=P-np.outer(mv,A([0,0,1])); Q=Q-np.outer(mv,A([0,0,1]))
    ts=np.linspace(t0,t1,160); ti=np.arange(len(P))*dt
    def samp(X): # smooth curve through the frames
        i=np.clip((ts/dt).astype(int),0,len(X)-2); f=(ts/dt-i)[:,None]; g=lambda j:X[np.clip(j,0,len(X)-1)]
        a,b,cc,d=g(i-1),g(i),g(i+1),g(i+2); return .5*(2*b+(cc-a)*f+(2*a-5*b+4*cc-d)*f*f+(3*b-a-3*cc+d)*f**3)
    p,q=samp(P),samp(Q)
    for _ in range(10): p[1:-1]=(p[:-2]+2*p[1:-1]+p[2:])/4; q[1:-1]=(q[:-2]+2*q[1:-1]+q[2:])/4
    s=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]); L=s[-1]; s=s/L
    def line(u):
        g=lambda X:A([np.interp(u,s,X[:,j]) for j in range(3)])
        a,b=g(p),g(q); e=1e-2; T=un(A([np.interp(min(u+e,1),s,p[:,j])-np.interp(max(u-e,0),s,p[:,j]) for j in range(3)]))
        I=b-a; I=un(I-T*I.dot(T)); return a-I*reach,I,np.cross(T,I)
    line.L=L; return line
def brush(M,line,R,u0,u1,d0,fat,shape,lanes=24,dry=.5,rim=1,accent=2,flip=3,jump=0): # a loaded brush dragged through the air: bristles run out of ink towards the tail and the inner side
    y=0; tot=[R.uniform(.5,1.6) for _ in range(lanes)]; s=sum(tot); phase=R.uniform(0,9)
    for i,wl in enumerate(tot):
        q=(y+wl/2)/s; y+=wl; k=R.uniform(0,.06)*(1+3*q); end=1-abs(R.gauss(0,.07))-.25*q*dry*R.random()
        while k<end: # one bristle: ink, gap, ink, gap
            wet=max(.05,(1-dry*(.25+.75*q)*(.3+.9*k)))*R.uniform(.12,.75); e=min(k+wet,end)
            if e-k>.03:
                col=0; x=R.random()
                if i==0 and rim: col=1
                elif q<.16 and rim: col=accent if x<.75 else 1
                elif x<.07: col=1
                elif x<.10: col=flip
                elif x<.17: col=accent
                full=.62 if q<.55 else .5; wob=R.uniform(.02,.05); f=R.uniform(3,8); z=R.uniform(-.12,.12)*fat*jump; m=len(M.v); n0=len(M.v)
                def dep(kk,q=q,wob=wob,f=f,a=k,b=e): g=a+(b-a)*kk; return d0+fat*shape(g)*(q+wob*math.sin(f*g+phase))
                def wid(kk,a=k,b=e): g=a+(b-a)*kk; return fat*shape(g)*(wl/s)*full*1.95*min(1,(kk+.04)*9,(1-kk)*3.2+.02)
                strand(M,line,u0+(u1-u0)*k,u0+(u1-u0)*e,dep,wid,[(1,col)],0,max(6,int((e-k)*46)))
            k=e+R.uniform(.008,.05)*(1+3*dry*q)
def splatter(M,line,R,n,fat,far=1.5,cols=(0,0,0,1,2)): # drops flung off the stroke, pulled long in its direction
    for _ in range(n):
        u=R.uniform(.05,1); P,I,N=line(u); P2=line(min(u+.02,1))[0]-line(max(u-.02,0))[0]; T=un(P2); p=P+I*fat*R.choice((R.uniform(-far*.45,0),R.uniform(.7,far)))+N*R.uniform(-.3,.3)*fat; s=fat*R.uniform(.012,.06)*R.choice((.6,1,1.5)); L=s*R.uniform(1,5); T=un(T+I*R.uniform(-.7,.7)); W=un(np.cross(T,N)); c=R.choice(cols); m=6
        ring=[p+T*math.cos(a)*L*(1.6 if math.cos(a)<0 else .7)*R.uniform(.8,1.15)+W*math.sin(a)*s*R.uniform(.7,1.2) for a in [j/m*2*pi for j in range(m)]]
        for j in range(m): M.tri(p,ring[j],ring[(j+1)%m],c)
def jag(M,line,R,n,fat,accent): # sharp thorns torn off the outside of the cut
    for _ in range(n):
        u=R.uniform(.12,.92); P,I,N=line(u); T=un(line(min(u+.02,1))[0]-line(max(u-.02,0))[0]); d=un(-I*R.uniform(.25,1)+T*R.uniform(.6,1.5)); L=fat*R.uniform(.3,.95); w=fat*R.uniform(.05,.11); W=un(np.cross(d,N)); b=P+I*fat*.1; k=b+d*L*.3
        M.tri(b-W*w*.4,k+W*w,b+d*L,0); M.tri(b-W*w*.4,b+d*L,k-W*w*.8,0); M.tri(k+W*w,k+W*w*1.5,b+d*L,R.choice((1,1,accent)))
def slash(line,stage,seed,fat,accent=2,flip=3): # four unlike drawings of one cut: opening, full, torn, last flecks
    R=random.Random(seed*31+stage); M=Mesh(); z=lambda k:0
    if stage==0:
        g=lens(.8,1.1); brush(M,line,R,0,.64,0,fat*.8,lambda k:g(k),12,.35); strand(M,line,.05,.68,lambda k:-fat*.12,lambda k:fat*.05*g(k),[(1,1)],.5,24)
    if stage==1:
        g=lens(.6,.75); brush(M,line,R,0,1,0,fat*1.05,lambda k:g(k),21,.55); strand(M,line,0,.99,lambda k:-fat*.05*g(k),lambda k:fat*.06*g(k),[(1,1)],.3,46)
        strand(M,line,.1,.8,lambda k:-fat*(.2+.12*k),lambda k:fat*.05*g(k),[(.5,1),(.5,0)],.4,24); jag(M,line,R,9,fat,accent); splatter(M,line,R,30,fat)
    if stage==2:
        g=lens(.5,1); brush(M,line,R,.05,1,-fat*.12,fat*.62,lambda k:g(k),12,1.15,1,accent,flip,1); brush(M,line,R,.2,.95,fat*.62,fat*.5,lambda k:g(k),8,1.3,0,accent,flip,1)
        jag(M,line,R,5,fat*1.1,accent); splatter(M,line,R,42,fat,1.9)
    if stage==3:
        for i in range(5):
            a=R.uniform(.1,.7); b=min(a+R.uniform(.1,.26),1); d=fat*R.uniform(-.45,.7); w=fat*R.uniform(.03,.08); h=lens(R.uniform(.3,.7),1.3)
            strand(M,line,a,b,lambda k,d=d,s=R.choice((-1,1)):d+s*fat*.35*k*k,lambda k,w=w,h=h:w*h(k),[(.3,1),(.7,0)] if i%2 else [(.5,accent),(.5,0)],.3,14)
        splatter(M,line,R,60,fat*.8,2.6,(0,1,2))
    return M
# ---- shapes on their own, one stud = one unit, drawn in the x-y plane (z is thickness)
def ray(a,r0=0,c=(0,0)): # a straight line outwards at angle a
    d=A([math.cos(a),math.sin(a),0]); n=A([-d[1],d[0],0]); return lambda L:(lambda u:(A([c[0],c[1],0])+d*(r0+(L-r0)*u),n,A([0,0,1.])))
def spike(M,a,r0,L,w,bands,peak=.2,c=(0,0),thick=.18,seg=14,sharp=1): g=lens(peak,sharp); strand(M,ray(a,r0,c)(L),0,1,lambda k:-w*g(k)/2,lambda k:w*g(k),bands,thick,seg)
INK=[(.12,1),(.76,0),(.12,1)]; HOT=[(1,1)]; ACC=[(.1,1),(.8,2),(.1,1)]
def circle(r,c=(0,0),a0=0,sw=2*pi): return lambda u:((lambda d:(A([c[0],c[1],0])+d*r,-d,A([0,0,1.])))(A([math.cos(a0+sw*u),math.sin(a0+sw*u),0])))
def star(seed,kind):
    R=random.Random(seed); M=Mesh()
    if kind=="S": # a black moon with a torn corona, long above and below
        t=teeth(R,17,.9)
        for i in range(26): a=i/26*2*pi+R.uniform(-.09,.09); spike(M,a,.13,R.uniform(.22,.38)*(1.35 if abs(math.sin(a))>.8 else 1),.075,HOT if i%3 else ACC,.25)
        strand(M,circle(.175),0,1,lambda k:0,lambda k:.175,[(.1,1),(.07,2),(.83,0)],.06,48); m=len(M.v)
        for _ in range(9): q=R.uniform(.03,.135); strand(M,circle(q,(0,0),R.uniform(0,6),R.uniform(.7,2.6)),0,1,lambda k:0,lambda k:.011*math.sin(pi*k),[(1,R.choice((1,1,2,3,4)))],0,20) # scratches turning inside the dark
        for j in range(m,len(M.v)): M.v[j]=M.v[j]+A([0,0,.03])
        for a,L,w in((pi/2,1,.085),(-pi/2,.86,.085),(0,.62,.05),(pi,.55,.05)): spike(M,a+R.uniform(-.05,.05),.1,L,w,[(.25,1),(.5,0),(.25,1)],.16)
        strand(M,circle(.3,(.03,.02),R.uniform(0,6),3.6),0,1,lambda k:0,lambda k:.03*math.sin(pi*k),[(.4,1),(.6,0)],.2,36)
    else: # a crossed pair of needles, off centre
        b=R.uniform(.5,1.0)
        for a,L,w in((b,1,.05),(b+pi,.8,.05),(b+1.9,.7,.04),(b+1.9+pi,.52,.04)): spike(M,a,0,L,w,[(.3,1),(.4,0),(.3,1)],.1)
        for i in range(9): a=R.uniform(0,2*pi); spike(M,a,.05,R.uniform(.16,.42),R.uniform(.02,.045),[HOT,ACC,[(1,3)]][i%3],.3)
        strand(M,circle(.13,(.02,0)),0,1,lambda k:0,lambda k:.045,[(.5,1),(.5,2)],.1,24)
    return M
def burst(seed,acc): # jagged explosion of blades: black over white over colour, longest one way
    R=random.Random(seed); M=Mesh(); lead=0
    for i in range(30):
        a=R.uniform(-pi,pi); far=.45+.55*max(0,math.cos(a-lead))**2; L=far*R.uniform(.45,1); w=R.uniform(.035,.11)*L+.02; z=(i%3-1)*.05
        n=len(M.v); spike(M,a,R.uniform(.03,.12),L,w,[INK,HOT,INK,ACC][i%4] if i!=7 else [(1,3)],R.uniform(.12,.4)); 
        for j in range(n,len(M.v)): M.v[j]=M.v[j]+A([0,0,z])
    return M
def needle(kind,seed): # one stud long along x, each a different kind of cut
    R=random.Random(seed); M=Mesh(); L=lambda u:(A([u-.5,0,0]),A([0,1.,0]),A([0,0,1.])); g=lens(.55,.7)
    def bar(a,b,y,w,bands,sh=.8): h=lens(.5,sh); strand(M,L,a,b,lambda k:y-w*h(k)/2,lambda k:w*h(k),bands,.3,22)
    if kind==0: bar(0,1,0,.05,[(.14,1),(.72,0),(.14,1)])
    if kind==1: bar(0,1,.014,.012,[(.5,1),(.5,0)]); bar(.05,.93,-.014,.012,[(.5,0),(.5,1)]); bar(.3,.62,0,.012,[(1,2)])
    if kind==2:
        x=0
        while x<.96: w=R.uniform(.05,.17); bar(x,min(x+w,1),R.uniform(-.004,.004),.036*g(min(x+w/2,1)),[(.2,1),(.6,0),(.2,1)],.4); x+=w+R.uniform(.008,.03)
    if kind==3: bar(0,1,0,.009,HOT)
    if kind==4: 
        t=teeth(R,13,.8); strand(M,L,0,1,lambda k:-.012,lambda k:.075*g(k)*t(k),[(.12,1),(.1,2),(.78,0)],.2,60); bar(.15,.8,-.03,.008,HOT); bar(.45,.7,.05,.01,[(1,3)])
    return M
def puff(stage,seed): # dust as low waves dragged by a dry brush, curling over at the head. Tinted by the ground
    R=random.Random(seed); M=Mesh(); fat=[.3,.34,.28,.17][stage]; S=[.6,.85,1,1.1][stage]
    for i in range(4):
        s=1 if i%2 else -1; L=R.uniform(.75,1.15)*S; a0=R.uniform(-.05,.4); curl=R.uniform(3.2,4.6); m=40; pts=[A([-s*R.uniform(.05,.3)*S,(-.12+.06*i)*S,0])]
        for q in range(m): u=q/m; a=a0+curl*max(0,u-.45)**1.3; pts.append(pts[-1]+A([s*math.cos(a),math.sin(a),0])*L/m)
        def line(u,pts=pts,s=s,z=i*.03):
            f=max(0,min(u,.999))*m; q=int(f); T=un(pts[q+1]-pts[q]); return pts[q]+(pts[q+1]-pts[q])*(f-q)+A([0,0,z]),A([T[1],-T[0],0])*s,A([0,0,1.])
        g=lens(R.uniform(.45,.62),.75); w=fat*R.uniform(.7,1.1)*S; tt=teeth(R,12,.3)
        if stage<3: strand(M,line,0,1,lambda k:-w*g(k)*.5,lambda k:w*g(k)*[1,.95,.45][stage]*(1-tt(k)*.8),[(.09,1),(.91,5)],.0,34)
        n=len(M.c); brush(M,lambda u:(line(u)[0]+A([0,0,.012]),)+line(u)[1:],R,0,1,-w*.5,w*1.15,g,10,[.7,.9,1.1,1.4][stage],1,5,1)
        for q in range(n,len(M.c)): M.c[q]={0:5,2:4,3:1}.get(M.c[q],M.c[q])
        n=len(M.c); splatter(M,line,R,5+stage*3,w,1.8)
        for q in range(n,len(M.c)): M.c[q]={2:5,3:1}.get(M.c[q],M.c[q])
    return M
def pane(stage,seed): # the air itself, broken like glass along every cut: cells between crossing cuts drift apart
    R=random.Random(seed); M=Mesh(); n=26; out=[A([math.cos(2*pi*i/n)*(.5+.2*R.random()**2),math.sin(2*pi*i/n)*(.3+.16*R.random()**2),0]) for i in range(n)]; cells=[out]
    for i in range(9):
        a=R.uniform(-.75,.75)+(pi/2 if i%4==3 else 0); N=A([-math.sin(a),math.cos(a),0]); d=R.uniform(-.17,.17); new=[]
        for c in cells:
            for s in(1,-1):
                q=[]
                for k in range(len(c)):
                    a1,b1=c[k],c[(k+1)%len(c)]; x,y=s*(a1@N-d),s*(b1@N-d)
                    if x>=0: q.append(a1)
                    if x*y<0: q.append(a1+(b1-a1)*(x/(x-y)))
                if len(q)>2: new.append(q)
        cells=new
    gap=[.05,.2,.42][stage]; far=[1,1.14,1.42][stage]; R2=random.Random(seed+7)
    for c in cells:
        m=sum(c)/len(c); size=max(np.linalg.norm(p-m) for p in c); x=R2.random(); roll=R2.uniform(-.5,.5)*stage*.5; z=R2.uniform(-.05,.05)*(1+stage)
        if size<.012 or (stage==2 and x>.8): continue
        col=0 if x<.6 else 2 if x<.72 else 1 if x<.8 else 3 if x<.84 else 0; ro=lambda p:A([p[0]*math.cos(roll)-p[1]*math.sin(roll),p[0]*math.sin(roll)+p[1]*math.cos(roll),0])
        q=[m*far+ro(p-m)*(1-gap)+A([0,0,z]) for p in c]; mm=m*far+A([0,0,z]); rim=.0045+.004*R2.random()
        o=[p+un(p-mm)*rim-A([0,0,.004]) for p in q]
        for k in range(len(q)): l=(k+1)%len(q); M.tri(mm,q[k],q[l],col); M.quad(q[k]-A([0,0,.004]),o[k],o[l],q[l]-A([0,0,.004]),1 if col!=1 else 2)
        if size>.07 and col==0: # a reflection sliding over the dark glass
            e=q[0]; f=q[len(q)//2]; w=(q[1]-q[0])*.16; M.quad(mm+(e-mm)*.85+A([0,0,.004]),mm+(e-mm)*.85+w+A([0,0,.004]),mm+(f-mm)*.8+w+A([0,0,.004]),mm+(f-mm)*.8+A([0,0,.004]),R2.choice((2,2,4,1)))
    return M
def lick(seed): # a climbing curl, one stud high
    R=random.Random(seed); M=Mesh(); b,c=R.uniform(.1,.22)*R.choice((-1,1)),R.uniform(4,7)
    def L(u): x=b*math.sin(c*u)*(.3+u); dx=b*(c*math.cos(c*u)*(.3+u)+math.sin(c*u)); T=un(A([dx,1,0])); return A([x,u,0]),A([T[1],-T[0],0]),A([0,0,1.])
    g=lens(.3); strand(M,L,0,1,lambda k:-.05*g(k),lambda k:.1*g(k),[(.3,1),(.25,2),(.45,0)],.3,30); strand(M,L,.35,.8,lambda k:.1,lambda k:.025*math.sin(pi*k),HOT,.3,12); return M
def horn(seed): # solid: a black moon-shaped tusk out of the ground, one stud high, lit along its hollow edge
    R=random.Random(seed); M=Mesh(); bend=R.uniform(.28,.5); wide=R.uniform(.13,.19); rows=[]; n=11
    for i in range(n+1):
        k=i/n; a=bend*2.2*k; p=A([0,math.sin(a)/(bend*2.2),-(1-math.cos(a))/(bend*2.2)]); T=A([0,math.cos(a),-math.sin(a)]); F=A([0,math.sin(a),math.cos(a)]); w=wide*(1-k)**.75*(1+.12*R.uniform(-1,1))
        rows.append([p+F*w*1.25,p+A([w*.62,0,0])+F*w*.1,p-F*w*.95+A([w*.16,0,0]),p-F*w*.95-A([w*.16,0,0]),p-A([w*.62,0,0])+F*w*.1])
    for i in range(n):
        for j in range(5): M.quad(rows[i][j],rows[i+1][j],rows[i+1][(j+1)%5],rows[i][(j+1)%5],[4,0,0,0,1][j] if j else (2 if i>2 else 4))
    return M
def chip(seed): # splinter of black glass with two lit faces
    R=random.Random(seed); M=Mesh(); a,b=A([0,0,.5]),A([0,0,-.5]); p=[A([math.cos(t)*R.uniform(.1,.24),math.sin(t)*R.uniform(.05,.14),R.uniform(-.2,.2)]) for t in (0,1.7,3.3,4.9)]
    for i in range(4): M.tri(a,p[i],p[(i+1)%4],[0,1,0,2][i]); M.tri(b,p[(i+1)%4],p[i],[0,0,4,1][i])
    return M
def rock(seed): # broken floor, tinted by the floor: lit top, dark broken sides
    R=random.Random(seed); M=Mesh(); n=6; top=[A([math.cos(i/n*2*pi)*R.uniform(.32,.55),.16,math.sin(i/n*2*pi)*R.uniform(.32,.55)]) for i in range(n)]; low=A([R.uniform(-.1,.1),-.5,0]); mid=[t*A([1.05,0,1.05])+A([0,-.05,0]) for t in top]
    for i in range(n): j=(i+1)%n; M.tri(A([0,.18,0]),top[j],top[i],1); M.quad(top[i],top[j],mid[j],mid[i],5); M.tri(mid[i],mid[j],low,0)
    return M
def crack(seed,L=1): # lies on the ground, runs along -z, forks; black inside, glowing lip
    R=random.Random(seed); M=Mesh()
    def go(p,a,L,w,lvl):
        pts=[p]; ang=a; m=max(3,int(L*11))
        for i in range(m): ang+=R.uniform(-.55,.55); ang+=(a-ang)*.5; pts.append(pts[-1]+A([math.sin(ang),0,-math.cos(ang)])*L/m)
        def line(u): x=min(u*m,m-1e-6); i=int(x); q=pts[i]+(pts[i+1]-pts[i])*(x-i); T=un(pts[min(i+1,m)]-pts[max(i-1,0)] if x-i<.5 or i+2>m else pts[i+2]-pts[i]); return q,A([-T[2],0,T[0]]),A([0,1.,0])
        f=lambda k:w*(1-k)**.7*min(1,.35+k*5); strand(M,line,0,1,lambda k:-f(k)/2,f,[(.13,1),(.12,2),(.5,0),(.12,2),(.13,1)],.0,m*2)
        if lvl: 
            for _ in range(3 if lvl>1 else 2): i=R.randrange(1,m); go(pts[i],a+R.choice((-1,1))*R.uniform(.5,1.1),L*R.uniform(.3,.5),w*.5,lvl-1)
    go(A([0,0,0]),0,L,.1,2); return M
def moon(stage): # stage 0 whole pale moon with a black bite, 1..: the same moon in pieces
    M=Mesh()
    strand(M,circle(.5),0,1,lambda k:0,lambda k:.5,[(1,1)],.0,72)
    for i in range(3): strand(M,circle(.54+.035*i,(0,0),1+i*2.1,2.6-i*.4),0,1,lambda k:0,lambda k:.018*math.sin(pi*k),[(1,[1,2,0][i])],.1,40)
    m=len(M.v); R=random.Random(4); # the bite: a black crescent along the lower left, and a few torn lines across
    t=teeth(R,9,.35); strand(M,circle(.505,(0,0),2.2,3.4),0,1,lambda k:0,lambda k:.27*math.sin(pi*k)**.8*t(k),[(.05,2),(.95,0)],.0,60)
    for i in range(5): y=R.uniform(-.3,.3); a=R.uniform(-.3,.05); strand(M,lambda u,y=y,a=a:(A([a+u*.4,y,0]),A([0,1.,0]),A([0,0,1.])),0,1,lambda k:0,lambda k:.014*math.sin(pi*k),[(1,2)],.0,12)
    for j in range(m,len(M.v)): M.v[j]=M.v[j]+A([0,0,.03])
    return M
def shield(kind):
    M=Mesh(); R=random.Random(9)
    if kind=="S":
        g=lens(.5,.7); t=teeth(R,12,.4); a=-1.9; strand(M,circle(1,(0,0),pi/2+1.9,-3.8),0,1,lambda k:0,lambda k:.3*g(k)*t(k),[(.09,1),(.12,2),(.79,0)],.12,64); strand(M,circle(1.1,(0,0),pi/2+1.4,-2.8),0,1,lambda k:0,lambda k:.03*g(k),HOT,.3,40)
    else:
        for s in(-1,1): spike(M,pi/2+s*.75,-.55,1.05,.075,INK,.6); strand(M,circle(.8,(0,0),pi/2-s*.95-.4*s,s*1.1),0,1,lambda k:0,lambda k:.05*math.sin(pi*k),[(.4,1),(.3,2),(.3,0)],.2,24)
    for v in range(len(M.v)): p=M.v[v]; M.v[v]=p+A([0,0,.25*(p[0]**2+p[1]**2)]) # bowed towards the holder
    return M
S={}
cuts=dict(SA1=("S_A1","main",.12,.31,.7,2.6),SA2=("S_A2","main",.17,.36,.7,2.7),SA3=("S_A3","main",.31,.415,1.6,3.2),SW=("S2D","main",.04,.29,.1,1.5),DW=("D2S","main",.34,.55,.9,2.4),
 DA1r=("D_A1","r",.055,.16,.6,1.15),DA2l=("D_A2","l",.04,.135,.6,1.15),DA3r=("D_A3","r",.08,.185,.6,1.1),DA3l=("D_A3","l",.08,.185,.6,1.1))
for i,(k,(c,w,t0,t1,reach,fat)) in enumerate(cuts.items()):
    L=blade_line(c,w,t0,t1,reach)
    for st in range(4): S[f"{k}_{st}"]=slash(L,st,i+1,fat)
for w in "rl": # the drill: ink ribbons wound round the flight, drawn piece by piece as the body gets there
    for i in range(4): S[f"DD{w}{i}"]=slash(blade_line("D_A4",w,.18+i*.06,.27+i*.06 if i<3 else .43,.5,True),1,40+i+9*(w=="l"),.75)
    S[f"DD{w}_2"]=slash(blade_line("D_A4",w,.19,.42,.5,True),2,60+(w=="l"),1.0)
def stroke(kind,seed): # a loose brush stroke one stud long, along x: straight swipe, hooked, S-bent, or a flat scrub
    R=random.Random(seed); M=Mesh(); bend=[.04,.3,.16,.02][kind]
    def L(u):
        y=(lambda v:bend*math.sin(pi*v)*(1 if kind<2 else math.cos(pi*v)*2)-(.25*v*v if kind==1 else 0)); T=un(A([1,(y(min(u+.01,1))-y(max(u-.01,0)))/.02*1.0,0])); return A([u-.5,y(u),0]),A([-T[1],T[0],0]),A([0,0,1.])
    f=[.13,.17,.14,.26][kind]; g=lens([.35,.6,.45,.4][kind],.6); brush(M,L,R,0,1,-f/2,f,lambda k:g(k),16 if kind<3 else 20,[.8,.7,.9,1.25][kind]); splatter(M,L,R,22,f,1.6); jag(M,L,R,3,f,2); return M
def zig(seed): # a jagged tear along x: every edge sharp
    R=random.Random(seed); M=Mesh(); n=9; xs=[0]+[(i+R.uniform(-.38,.38))/n for i in range(1,n)]+[1]; mid=[0]+[R.uniform(-.09,.09) for _ in range(n-1)]+[0]; w=[0]+[R.uniform(.02,.085)*math.sin(pi*x)**.9 for x in xs[1:-1]]+[0]
    P=lambda i,s:A([xs[i]-.5,mid[i]+s*w[i],0])
    for i in range(n):
        for s,e,c,z in((1.7,-1.7,1,-.01),(1.25,-1.45,2,0),(1,-1,0,.01)): q=[P(i,s),P(i+1,s),P(i+1,e),P(i,e)]; M.quad(*[a+A([0,0,z]) for a in q],c)
        if R.random()<.7 and 0<i: b=P(i,1); M.tri(b,b+A([.03,.0,0]),b+A([R.uniform(-.04,.1),R.uniform(.07,.2)*R.choice((-1,1)),0]),R.choice((0,1,3)))
    return M
def splat(seed): # ink thrown against glass: a torn blot with long arms and loose drops
    R=random.Random(seed); M=Mesh(); n=44; arms=[R.random()**5 for _ in range(n)]; rad=[.17+.05*R.random()+.6*a*R.uniform(.5,1) for a in arms]; pt=[A([math.cos(i/n*2*pi)*q,math.sin(i/n*2*pi)*q,0]) for i,q in enumerate(rad)]
    for i in range(n): j=(i+1)%n; M.tri(A([0,0,0]),pt[i],pt[j],0); o=lambda p:p*(1+.03/np.linalg.norm(p))-A([0,0,.02]); M.quad(pt[i]-A([0,0,.02]),o(pt[i]),o(pt[j]),pt[j]-A([0,0,.02]),1 if i%5 else 2)
    for _ in range(26): a=R.uniform(0,2*pi); L=lambda u,a=a:(A([math.cos(a),math.sin(a),0])*(.3+u*.9),A([-math.sin(a),math.cos(a),0]),A([0,0,1.])); splatter(M,L,R,1,.35,.6,(0,0,1,2))
    return M
def flecks(stage,seed): # a whole cloud of tiny sharp bits in one piece, opened by scaling it. Later stages are finer
    R=random.Random(seed); M=Mesh()
    for i in range(80):
        d=un(A([R.gauss(0,1) for _ in range(3)])); p=d*R.uniform(.12,1)**.7; s=[.05,.032,.018][stage]*R.uniform(.4,1.3); T=un(d+A([R.uniform(-.4,.4) for _ in range(3)])); W=un(np.cross(T,A([.3,.5,.8]))); L=s*R.uniform(1,3.5); M.tri(p-W*s*.4,p+W*s*.4,p+T*L,[0,1,0,2,0,1,3 if i%14==6 else 0][i%7]); M.tri(p-W*s*.4,p+W*s*.4,p-T*L*.4,0 if i%2 else 1)
    return M
def wind(seed): # thin gusts with a curled end, along x
    R=random.Random(seed); M=Mesh()
    for i in range(4):
        y=R.uniform(-.2,.2); a=R.uniform(-.1,.15); c=R.uniform(.05,.11)*R.choice((-1,1))
        def L(u,y=y,a=a,c=c):
            def f(v): 
                if v<.6: return A([a-.5+v*1.1,y+.03*math.sin(v*6),0])
                h=(v-.6)/.4*4.6; q=abs(c)*(1-.12*h); return A([a-.5+.66+q*math.sin(h),y+.03*math.sin(3.6)+(1 if c>0 else -1)*q*(1-math.cos(h)),0])
            T=un(f(min(u+.01,1))-f(max(u-.01,0))); return f(u),A([-T[1],T[0],0]),A([0,0,1.])
        strand(M,L,0,1,lambda k:0,lambda k:.012*math.sin(pi*k)**.6,[(1,[1,1,0,2][i])],0,44)
    return M
for i in range(4): S[f"Stroke{i}"]=stroke(i,i+21)
for i in range(3): S[f"Zig{i}"]=zig(i+4); S[f"Splat{i}"]=splat(i+8); S[f"Flecks{i}"]=flecks(i,i+31)
for i in range(2): S[f"Wind{i}"]=wind(i+3)
def torn_ring(seed):
    R=random.Random(seed); M=Mesh(); t=teeth(R,15,.75); a=R.uniform(0,6)
    strand(M,circle(1,(0,0),a,5.7),0,1,lambda k:0,lambda k:.2*(math.sin(pi*k)**.4)*t(k),[(.35,1),(.65,0)],.02,64); strand(M,circle(1.09,(0,0),a+2,3.4),0,1,lambda k:0,lambda k:.03*math.sin(pi*k),HOT,.02,30); strand(M,circle(.72,(0,0),a+4,2.2),0,1,lambda k:0,lambda k:.05*math.sin(pi*k),[(.5,2),(.5,0)],.02,24)
    return M
for i in range(3): S[f"Ring{i}"]=torn_ring(i+2)
for i in range(3): S[f"MoonStar{i}"]=star(i,"S"); S[f"Cross{i}"]=star(i+5,"D"); S[f"Burst{i}"]=burst(i+3,2); S[f"Lick{i}"]=lick(i+2); S[f"Rock{i}"]=rock(i)
for i in range(5): S[f"Needle{i}"]=needle(i,i+3)
for i in range(4): S[f"Puff{i}"]=puff(i,i+11); S[f"Horn{i}"]=horn(i+1); S[f"Chip{i}"]=chip(i+1)
for i in range(3): S[f"DPane{i}"]=pane(i,4)
for i in range(2): S[f"Crack{i}"]=crack(i+5)
S["Moon"]=moon(0); S["GuardS"]=shield("S"); S["GuardD"]=shield("D")
out={}; tot=0
for k,M in S.items():
    M.weld(); tot+=len(M.f); out[k]=dict(v=[list(map(float,p)) for p in M.v],f=[list(f) for f in M.f],c=M.c)
json.dump(out,open(here+"/vfx/shapes.json","w")); print("SHAPES",len(S),"triangles",tot,"biggest",max((len(M.f),k) for k,M in S.items()))
if "sheet" in sys.argv:
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; COL=[(.01,.008,.02),(1,1,1),(.24,.02,1),(.75,1,.0),(.07,.01,.25),(.45,.45,.5)]; X=10
    for n,(k,M) in enumerate(S.items()):
        V=A(M.v); lo,hi=V.min(0),V.max(0); cen=(lo+hi)/2; flat=(k[:2] in("SA","DA","DW","SW","DD") or k[:5]=="Crack") and k[:5]!="DPane"
        ext=(hi-lo); s=.9/max(ext); 
        if flat: # look from above and a bit behind
            t=math.radians(52 if k[:5]!="Crack" else 89); V2=[( (p-cen)[0]*s,(p-cen)[1]*s*math.cos(t)-(p-cen)[2]*s*math.sin(t),(p-cen)[1]*s*math.sin(t)+(p-cen)[2]*s*math.cos(t)) for p in V]
        elif k[:4] in("Horn","Chip"): V2=[((p-cen)[2]*s*.9+(p-cen)[0]*s*.4,(p-cen)[1]*s,(p-cen)[0]*s*.9) for p in V]
        else: V2=[tuple((p-cen)*s) for p in V]
        x,y=n%X,-(n//X); me=bpy.data.meshes.new(k); me.from_pydata([(a+x,b+y,c) for a,b,c in V2],[],M.f); at=me.color_attributes.new("Col","FLOAT_COLOR","CORNER")
        for i,c in enumerate(M.c):
            col=COL[c] if (k[0]!="D" or k[:2]=="DW") and k[:5]!="Cross" and k[:6]!="Needle" or c not in(2,3,4) else [(0,.55,1),(1,.18,0),(0,.12,.25)][c-2]
            for j in range(3): at.data[i*3+j].color=(*col,1)
        o=bpy.data.objects.new(k,me); sc.collection.objects.link(o)
    rows=(len(S)-1)//X+1; cam=bpy.data.cameras.new("c"); co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co); co.location=((X-1)/2,-(rows-1)/2,10); cam.type="ORTHO"; cam.ortho_scale=max(X,rows); sc.camera=co
    sc.render.engine="BLENDER_WORKBENCH"; sc.display.shading.light="FLAT"; sc.display.shading.color_type="VERTEX"; sc.view_settings.view_transform="Standard"; w=bpy.data.worlds.new("w"); sc.world=w; w.color=(.22,.24,.36); sc.display.shading.background_type="WORLD"
    sc.render.resolution_x=2000; sc.render.resolution_y=200*rows; sc.render.filepath=here+"/vfx/sheet.png"; bpy.ops.render.render(write_still=True)
