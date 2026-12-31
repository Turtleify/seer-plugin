# The smallest set: a guard and two staff thrusts. It shows how a set file is written with clipkit, not how good a move should be.
#   1. a folder of your own with: rig.py, clipkit.py (animation/scripts), this file, body.json (measured), Moves.luau, Effects.luau
#   2. blender -b --factory-startup -P rig.py -- set.py all bake      3. python pack.py FOLDER NAME
from clipkit import *; import clipkit
BODY="body.json"; SHAFT=(-2.6,2.6); PROPS=dict(main=[((0,0,0),(.18,.18,5.2),0,(150,100,60)),((0,0,2.5),(.26,.26,.5),0,(230,190,90))])
FR,FL=(.45,-.7,0,-55,0,0),(-.15,.6,0,-8,0,0)
G0=dict(pel=(0,-.1,-.45),pelr=(-50,8,0),ch=(-8,4,0),look=(0,2,0),w=(.85,.25,2.0),wd=D(-6,12),we=(0,0,1),rg=-.6,lg=.75,rw=1,lw=1,rf=FR,lf=FL)
def stance(t): return dict(BASE,**d(G0,pel=(0,-.1,-.45+s(t,2,.03)),w=(.85,.25,2.0+s(t,2,.04,-.1))))
clipkit.stance,clipkit.FR,clipkit.FL=stance,FR,FL
HOME={k:x for k,x in G0.items() if k not in("rf","lf")}
S_Stance=dict(dur=2,loop=True,at=lambda t:turned(stance(t)),raw=stance)
def thrust(high,**x):
    return clip(.62,[(0,HOME),(.07,dict(pel=(0,-.35,-.55),pelr=(-66,6,0),w=(.95,-.35,2.0))),(.13,dict(pel=(.05,.55,-.6),pelr=(-14,14,0),ch=(-4,8,0),w=(.75,1.45,2.2+high),wd=D(-3,4+high*14))),
        (.3,dict(pel=(.05,.6,-.6),pelr=(-12,15,0),w=(.76,1.4,2.2+high))),(.62,d(HOME,_home=1))],L=[(.04,.12,(-.15,1.5,-5),.15)],events=[(.07,"cut","A","m",.07,.13)],info=dict(next=.3,free=.45),**x)
S_A1=thrust(0); S_A2=thrust(.6)
CLIPS={k:x for k,x in globals().items() if k[:2]=="S_"}
