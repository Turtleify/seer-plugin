# Real fire: gas simulated in 3D, lit and rendered as a volume (no drawing).
#   blender -b --factory-startup -P gas_sim.py -- OUTDIR SCENE [res] [size] [samples] [frames a,b,c]      SCENE: see the scenes below; add your own for a new effect
# Writes linear colour (glow) + alpha per frame to OUTDIR/SCENE/NN.npy ; gas_pack.py turns those into game pictures.
import bpy,sys,os,math,random,tempfile
import numpy as np
A=sys.argv[sys.argv.index("--")+1:]; ROOT=os.path.abspath(A.pop(0)); SCENE=A[0]; RES=int(A[1]) if len(A)>1 else 128; SIZE=int(A[2]) if len(A)>2 else 512; SAMPLES=int(A[3]) if len(A)>3 else 32
OUT=os.path.join(ROOT,SCENE); os.makedirs(OUT,exist_ok=True)
if SCENE.startswith("jet"): sys.exit() # not used: thrown tongues are cut from the standing fire
S=bpy.context.scene; rng=random.Random(hash_seed:=sum(map(ord,SCENE))*7+3)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
# scene: domain size, centre, frames simulated, frames kept, camera height of view, gas settings, sources
P=dict(dom=(5,5,5),cen=(0,0,2.3),last=32,keep=[2,3,4,5,6,8,10,12,14,16,18,20,23,26,29,32],view=(5,2.3),burn=.42,smoke=.8,beta=1.6,vort=.22,fvort=.9,heat=3.0,diss=30,glow=16.,dens=11.,cool=.30,grain=3.4,wind=None,steps=1.0,wide=1.0)
src=[] # place, radius (or box), velocity, on from..to, fuel
def ball(p,r,v,a,b,fuel=1.5): src.append((p,r,v,a,b,fuel))
if SCENE.startswith("boom"): # a burst on the ground: lopsided jets, rolls up into dark smoke. Floor = lower edge of the picture
    P.update(dom=(6.6,4.6,6.4),cen=(0,0,3.15),view=(6.4,3.2),cool=.34,last=36,keep=[2,3,4,5,6,7,8,10,12,14,16,19,22,26,30,35],dens=12.)
    ball((0,0,.35),.6,(0,0,10),1,4,1.8)
    for i in range(8):
        t=2*math.pi*(i+rng.uniform(-.35,.35))/8; push,lift=rng.uniform(5,17),rng.uniform(3,19)
        ball((.45*math.cos(t),.45*math.sin(t),.35),rng.uniform(.15,.34),(push*math.cos(t),push*math.sin(t),lift),1,rng.randint(3,6),1.6)
elif SCENE.startswith("gas"): # a small burst in the air, every way: the everyday ball of fire
    P.update(dom=(5.6,5.6,5.6),cen=(0,0,.2),view=(5,.2),last=20,keep=[2,3,4,5,6,7,8,9,10,11,12,13,14,16,18,20],smoke=.55,beta=1.,cool=.35,grain=3.0,diss=16,vort=.35)
    ball((0,0,0),.4,(0,0,1),1,3,1.7); o=rng.uniform(0,6)
    for i in range(8):
        z=rng.uniform(-.9,.9); t=o+i*2.4+rng.uniform(-.5,.5); q=math.sqrt(1-z*z); v=rng.choice([5,9,14,17])*rng.uniform(.8,1.1)
        ball((.3*q*math.cos(t),.3*q*math.sin(t),.3*z),rng.uniform(.1,.24),(v*q*math.cos(t),v*q*math.sin(t),v*z),1,rng.randint(2,5),1.5)
elif SCENE.startswith("jet"): # a tongue of burning gas thrown upward, tears loose, burns out from the root
    P.update(dom=(3.2,2.6,5),cen=(0,0,2.35),view=(5,2.35),last=19,keep=[2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,19],smoke=.2,burn=.62,vort=.55,fvort=1.3,dens=4.,diss=10,cool=.33)
    d=1 if SCENE<"jetB" else -1
    for i in range(7): x=rng.uniform(-.28,.28); ball((x,rng.uniform(-.2,.2),.22),rng.uniform(.06,.13),(d*rng.uniform(-1,4)*(1 if i%3 else -1),rng.uniform(-1.5,1.5),rng.choice([9,16,23,29])*rng.uniform(.85,1.1)),1,rng.randint(3,9),1.35)
elif SCENE.startswith("flame"): # a fire that stands on the floor
    P.update(dom=(3,2.4,4.2),cen=(0,0,1.95),view=(4.2,1.95),last=58,keep=[27+2*i for i in range(16)],smoke=.06,burn=.8,beta=2.6,vort=.6,fvort=1.4,dens=2.,diss=10,cool=.37,grain=2.6)
    o=rng.uniform(0,6)
    for i in range(5): t=o+i*1.35+rng.random()*.6; r=.05 if i==0 else rng.uniform(.18,.55); ball((r*math.cos(t),r*.7*math.sin(t),.08),(.2 if i==0 else rng.uniform(.07,.16)),(rng.uniform(-2,2),rng.uniform(-1,1),rng.uniform(2,6)*(1.4 if i==0 else 1)),1,99,1.35-.45*r)
elif SCENE.startswith(("wall","rip","wings")): # a wide, a narrow and a two-armed fire that stand on the floor. Burning steadily: shooting up and tearing off is cut afterwards (a blast from rest rolls up into mushrooms)
    P.update(dom=(7.2,2.2,7),cen=(0,0,3.45),view=(6.2,3.05),last=52,keep=[22+2*i for i in range(16)],smoke=.06,burn=.55,beta=3.,vort=.55,fvort=1.4,dens=2.,diss=9,cool=.35,grain=2.8)
    n={"wa":15,"ri":6,"wi":10}[SCENE[:2]]
    for i in range(n):
        f=(i+rng.uniform(-.3,.3))/(n-1)*2-1; w=rng.choice([.55,.8,1,1.15])
        if SCENE.startswith("wall"): x,vx,vz=f*2.2,f*2+rng.uniform(-2,2),13*w*(1-.65*f*f)
        elif SCENE.startswith("rip"): x,vx,vz=f*.5+.2,2*f-3+rng.uniform(-2,2),21*w*(1-.4*f*f)
        else: sg=1 if f>0 else -1; x,vx,vz=sg*(.2+.45*abs(f)),sg*(4+11*abs(f)),(19-12*abs(f))*w
        ball((x,rng.uniform(-.3,.3),.08),rng.uniform(.10,.20),(vx,rng.uniform(-1.5,1.5),vz),1,99,rng.uniform(1.2,1.6))
elif SCENE.startswith("sheet"): # what a blade tears behind it: seen from the side, edge at the top, gas dragged to the left and away from the edge
    P.update(dom=(6,1.4,3),cen=(0,0,0),view=(6,0),last=20,keep=[2,3,4,5,7,9,11,13,6,8,10,12,14,16,18,20],smoke=.4,burn=.6,beta=0.,vort=.7,fvort=1.5,dens=7.,diss=14,wide=2.0,cool=.33,grain=3.8)
    for i in range(26):
        x=-2.9+5.8*(i+rng.uniform(-.4,.4))/25; k=rng.choice([.25,.5,.8,1.15]); ball((x,rng.uniform(-.06,.06),1.1),rng.uniform(.05,.12),(-(5+17*k)*rng.uniform(.8,1.1),rng.uniform(-2,2),-(1+13*k)*rng.uniform(.8,1.2)),1,rng.randint(2,7),rng.uniform(1.1,1.7))
elif SCENE.startswith("stand"): # the same, but burning on
    P.update(dom=(6,1.4,3),cen=(0,0,0),view=(6,0),last=40,keep=[25+2*i for i in range(8)],smoke=.08,burn=.9,beta=0.,vort=.7,fvort=1.5,dens=2.,diss=10,wide=2.0,cool=.34,grain=3.4)
    for i in range(24): x=-2.9+5.8*(i+rng.uniform(-.4,.4))/23; k=rng.choice([.3,.6,1]); ball((x,rng.uniform(-.06,.06),1.1),rng.uniform(.05,.11),(-(2+7*k),rng.uniform(-1,1),-(1+13*k)*rng.uniform(.8,1.2)),1,99,rng.uniform(1.,1.5))
elif SCENE.startswith("pillar"): # a tall narrow column that burns steadily; the picture is 1 : 4 and the gas has room beside it
    P.update(dom=(4.2,2.4,8.4),cen=(0,0,4.1),view=(8,3.95),last=60,keep=[36+2*i for i in range(12)],smoke=.04,burn=.42,beta=3.,vort=.4,fvort=1.2,dens=2.,diss=8,wide=.25,cool=.34,grain=2.4)
    for i in range(5): x=rng.uniform(-.2,.2); ball((x,rng.uniform(-.15,.15),.08),rng.uniform(.09,.2),(-x*5+rng.uniform(-2,2),rng.uniform(-1.5,1.5),rng.choice([14,22,30])*rng.uniform(.9,1.1)),1,99,1.5)
elif SCENE.startswith("skin"): # a long low front of fire for wrapped sheets: root at the bottom, torn tips; the last four frames go out
    P.update(dom=(6,1.6,4.6),cen=(0,0,2.25),view=(5,2.25),last=54,keep=[26,28,30,32,34,36,38,40,43,46,49,53],smoke=.05,burn=.62,beta=2.2,vort=.6,fvort=1.5,dens=2.,diss=8,wide=1.2,cool=.35,grain=2.6)
    for i in range(26): x=-2.95+5.9*(i+rng.uniform(-.4,.4))/25; q=rng.choice([.3,.6,1]); ball((x,rng.uniform(-.15,.15),.02),rng.uniform(.08,.17),(rng.uniform(-2,2),rng.uniform(-1,1),(3+11*q)*rng.uniform(.8,1.2)),1,rng.randint(39,45),rng.uniform(1.1,1.6))
elif SCENE.startswith("puff"): # one billow of smoke, hot inside at first
    P.update(cen=(0,0,.3),view=(5,.3),last=38,keep=[3,5,7,9,11,13,15,17,19,21,23,26,29,32,35,38],glow=5.,dens=9.,burn=1.3,smoke=2.,diss=34,cool=.36,beta=1.)
    for i in range(7): z=rng.uniform(-1,1); t=i*2.4; q=math.sqrt(1-z*z); v=rng.uniform(3,8); ball((.3*q*math.cos(t),.3*q*math.sin(t),.3*z),rng.uniform(.18,.3),(v*q*math.cos(t),v*q*math.sin(t),v*z+1),1,rng.randint(3,6),.6)
if len(A)>4: P["keep"]=[int(x) for x in A[4].split(",")]
bpy.ops.mesh.primitive_cube_add(size=1,location=P["cen"]); D=bpy.context.active_object; D.scale=P["dom"]; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
m=D.modifiers.new("F","FLUID"); m.fluid_type="DOMAIN"; d=m.domain_settings
d.domain_type="GAS"; d.resolution_max=RES; d.use_adaptive_domain=False; d.cache_directory=tempfile.mkdtemp(prefix="seer_"); d.cache_type="ALL"; d.cache_frame_start,d.cache_frame_end=1,P["last"]
d.vorticity,d.alpha,d.beta,d.burning_rate,d.flame_smoke,d.flame_vorticity,d.flame_ignition,d.flame_max_temp=P["vort"],.4,P["beta"],P["burn"],P["smoke"],P["fvort"],1.5,P["heat"]
d.use_dissolve_smoke,d.dissolve_speed=True,P["diss"]
for s in("front","back","left","right","top","bottom"): setattr(d,"use_collision_border_"+s,False)
S.frame_start,S.frame_end=1,P["last"]
for p,r,v,a,b,fuel in src:
    bpy.ops.mesh.primitive_ico_sphere_add(radius=r,subdivisions=2,location=p); o=bpy.context.active_object; o.hide_render=True
    q=o.modifiers.new("F","FLUID"); q.fluid_type="FLOW"; f=q.flow_settings
    f.flow_type,f.flow_behavior,f.fuel_amount,f.temperature,f.density="BOTH","INFLOW",fuel,2.,.8; f.use_initial_velocity=True; f.velocity_coord=v
    if b<P["last"]:
        for fr,on in((1,True),(b,True),(b+1,False)): f.use_inflow=on; f.keyframe_insert("use_inflow",frame=fr)
# the look: heat gives colour the way real fire does (deep red, orange, yellow, nearly white), smoke is dark and takes light from the fire and from above
M=bpy.data.materials.new("Gas"); M.use_nodes=True; N,L=M.node_tree.nodes,M.node_tree.links.new; N.clear()
vol=N.new("ShaderNodeVolumePrincipled"); out=N.new("ShaderNodeOutputMaterial"); L(vol.outputs[0],out.inputs["Volume"]); vol.inputs["Color"].default_value=(.16,.13,.12,1); vol.inputs["Density Attribute"].default_value=""; vol.inputs["Anisotropy"].default_value=.25
def node(t,**k):
    n=N.new(t)
    for a,b in k.items(): setattr(n,a,b)
    return n
def mul(a,b):
    n=node("ShaderNodeMath",operation="MULTIPLY"); L(a,n.inputs[0])
    if isinstance(b,(int,float)): n.inputs[1].default_value=b
    else: L(b,n.inputs[1])
    return n.outputs[0]
co=node("ShaderNodeTexCoord").outputs["Object"]
def fine(scale,dist,lo,hi): # detail smaller than the grid: folds of gas
    t=node("ShaderNodeTexNoise"); t.inputs["Scale"].default_value=scale; t.inputs["Detail"].default_value=7; t.inputs["Roughness"].default_value=.62; t.inputs["Distortion"].default_value=dist; L(co,t.inputs["Vector"])
    r=node("ShaderNodeMapRange"); L(t.outputs[0],r.inputs["Value"]); r.inputs["From Min"].default_value,r.inputs["From Max"].default_value=lo,hi; return r.outputs[0]
fl=node("ShaderNodeAttribute",attribute_name="flame").outputs["Fac"]; de=node("ShaderNodeAttribute",attribute_name="density").outputs["Fac"]
g=P["grain"]; burn=mul(fl,fine(g,.9,P["cool"],P["cool"]+.3))
ramp=node("ShaderNodeValToRGB"); e=ramp.color_ramp.elements; e[0].position,e[0].color=.03,(0,0,0,1); e[1].position,e[1].color=.95,(1,.72,.36,1)
for q,c in((.14,(.30,.012,.0,1)),(.34,(.85,.10,.006,1)),(.62,(1,.33,.045,1))): e.new(q).color=c
L(burn,ramp.inputs[0]); L(ramp.outputs[0],vol.inputs["Emission Color"])
po=node("ShaderNodeMath",operation="POWER"); L(burn,po.inputs[0]); po.inputs[1].default_value=1.5; L(mul(po.outputs[0],P["glow"]),vol.inputs["Emission Strength"])
L(mul(mul(de,fine(g*.8,.5,.28,.5)),P["dens"]),vol.inputs["Density"])
D.data.materials.clear(); D.data.materials.append(M)
for en,an in((7.,(35,0,40)),(1.2,(75,0,215))): s=bpy.data.lights.new("S","SUN"); s.energy=en; o=bpy.data.objects.new("S",s); o.rotation_euler=[math.radians(a) for a in an]; S.collection.objects.link(o)
c=bpy.data.cameras.new("C"); c.type="ORTHO"; c.ortho_scale=P["view"][0]; o=bpy.data.objects.new("C",c); o.location=(0,-12,P["view"][1]); o.rotation_euler=(math.pi/2,0,0); S.collection.objects.link(o); S.camera=o
R=S.render; R.engine="CYCLES"; S.cycles.samples=SAMPLES; S.cycles.use_denoising=True; S.cycles.volume_bounces=2; R.film_transparent=True; R.resolution_x=SIZE; R.resolution_y=int(SIZE/P["wide"]); R.image_settings.file_format="OPEN_EXR"; S.view_settings.view_transform="Raw" if "Raw" in [v.name for v in S.view_settings.bl_rna.properties["view_transform"].enum_items] else "Standard"
pr=bpy.context.preferences.addons["cycles"].preferences
for k in("OPTIX","CUDA"):
    try: pr.compute_device_type=k
    except TypeError: continue
    pr.get_devices(); on=[x for x in pr.devices if x.type==k]
    if on:
        for x in pr.devices: x.use=x.type==k
        S.cycles.device="GPU"; print("device",k,flush=True); break
bpy.context.view_layer.objects.active=D; D.select_set(True); import time; t0=time.time(); bpy.ops.fluid.bake_all(); print("baked",round(time.time()-t0),"s",flush=True)
for i,f in enumerate(P["keep"]):
    S.frame_set(f); R.filepath=os.path.join(OUT,"f.exr"); bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(R.filepath); im.colorspace_settings.name="Non-Color"; a=np.empty(len(im.pixels),np.float32); im.pixels.foreach_get(a); np.save(os.path.join(OUT,"%02d.npy"%i),a.reshape(im.size[1],im.size[0],4)[::-1].astype(np.float16)); bpy.data.images.remove(im)
print("rendered",round(time.time()-t0),"s",flush=True)
import shutil; shutil.rmtree(d.cache_directory,ignore_errors=True)
