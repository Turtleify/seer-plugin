# Baked clips -> one LocalScript with everything inside (.rbxmx)
import json,glob,os,struct,base64,importlib.util,sys,math
from xml.sax.saxutils import escape
os.chdir(os.path.dirname(os.path.abspath(__file__))+"/..")
sp=importlib.util.spec_from_file_location("f","fighter.py"); f=importlib.util.module_from_spec(sp)
r=math.radians
f.D=lambda a,e:(math.sin(r(a))*math.cos(r(e)),math.cos(r(a))*math.cos(r(e)),math.sin(r(e))); sp.loader.exec_module(f)
sys.path.insert(0,"vfx"); import pack_shapes
n=[0]
def item(cls,name,src,kids=""):
    n[0]+=1; s="" if src is None else '<ProtectedString name="Source"><![CDATA[%s]]></ProtectedString>'%src
    return '<Item class="%s" referent="R%d"><Properties><string name="Name">%s</string>%s</Properties>%s</Item>'%(cls,n[0],escape(name),s,kids)
mods=""; size=0
for name in f.CLIPS:
    c=json.load(open("out/%s.json"%name)); q=[]
    for row in c.pop("frames"):
        assert len(row)==63,(name,len(row))
        for i,x in enumerate(row):
            k=round(x*(2000 if 45<=i<52 or i>=61 else 10000)); assert abs(k)<32768,(name,i,x); q.append(k)
    data=base64.b64encode(struct.pack("<%dh"%len(q),*q)).decode(); size+=len(data)
    if not c["info"]: c["info"]={"_":0}
    mods+=item("ModuleScript",name,"return { info = [==[%s]==], data = \"%s\" }"%(json.dumps(c),data))
props={k:[[round(x,4) for x in (cx,cz,-cy,sx,sz,sy,rx)]+list(col) for (cx,cy,cz),(sx,sy,sz),rx,col in bs] for k,bs in f.PROPS.items()} # to Roblox axes: up along the shaft, edge to the front
kids=item("Folder","Clips",None,mods)+item("ModuleScript","Body","return [==[%s]==]"%open("body.json").read())+item("Folder","Shapes",None,"".join(item("ModuleScript",k,"return \"%s\""%d) for k,d in pack_shapes.packed().items()))+item("ModuleScript","Vfx",open("game/Vfx.luau",encoding="utf8").read())+item("ModuleScript","Props","return [==[%s]==]"%json.dumps(props))
open("game/SeerFighter.rbxmx","w",encoding="utf8").write('<roblox version="4">'+item("LocalScript","SeerFighter",open("game/Fighter.client.luau",encoding="utf8").read(),kids)+'</roblox>')
print("packed",len(f.CLIPS),"clips",size//1024,"KB")
