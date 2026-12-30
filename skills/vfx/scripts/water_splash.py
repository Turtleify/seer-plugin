# One big splash with real volume. A mass of water slams into a shallow pool, so sheet, holes, fingers and drops form by themselves.
# 1) bake + quick picture:  blender -b --factory-startup -P water_splash.py -- OUTDIR KIND RES 512 8 look            -> OUTDIR/KIND/00..15.npz, look.png
# 2) render the sides:      blender -b --factory-startup -P water_splash.py -- OUTDIR KIND RES WIDTH SAMPLES x SIDES MOMENTS [plain]
#    KIND slam | column ; SIDES 0,90 (degrees round it; the far sides are the same pictures mirrored) ; MOMENTS 2,3,..,13 ; plain = sharper surface without ripples
#    slam is cut in two: vSIDE_MOMENTb.npy behind its middle, ...f.npy in front, so a character can stand between them. Then: water_pack.py
# Make a new cause for every new event: change the ball(...) lines (shape, height, speed of the falling water).
import bpy,sys,os,math,random,tempfile,time; import numpy as np
A=sys.argv[sys.argv.index("--")+1:]; ROOT=os.path.abspath(A.pop(0)); KIND=A[0]; RES,SIZE,SAMP=int(A[1]),int(A[2]),int(A[3]); LOOK=len(A)>4 and A[4]=='look'
assert RES>=64, "RES under 64 is too coarse: the pool is thinner than one cell and the water vanishes. 80 to try, 108 for the real thing"
OUT=os.path.join(ROOT,KIND); os.makedirs(OUT,exist_ok=True); S=bpy.context.scene; rng=random.Random(11)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
P=dict(slam=dict(dom=(10,10,7),last=38,keep=[3,4,5,6,7,8,10,12,14,16,19,22,25,28,32,37]),column=dict(dom=(5,5,8),last=40,keep=[3,4,5,6,8,10,12,14,17,20,23,26,29,32,35,39]))[KIND]
W,D_,T=P["dom"]; POOL=.24
def cube(loc,dim): bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.active_object; o.scale=dim; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); return o
def ball(loc,sc,v,rot=(0,0,0)): bpy.ops.mesh.primitive_ico_sphere_add(radius=1,subdivisions=4,location=loc,rotation=rot); o=bpy.context.active_object; o.scale=sc; water(o,v); return o
def water(o,v): q=o.modifiers.new("F","FLUID"); q.fluid_type="FLOW"; f=q.flow_settings; f.flow_type,f.flow_behavior="LIQUID","GEOMETRY"; f.use_initial_velocity=True; f.velocity_coord=v; f.subframes=6; o.hide_render=True
D=cube((0,0,T/2),(W,D_,T)); m=D.modifiers.new("F","FLUID"); m.fluid_type="DOMAIN"; d=m.domain_settings
d.domain_type="LIQUID"; d.resolution_max=RES; d.cache_directory=tempfile.mkdtemp(prefix="seer_"); d.cache_type="ALL"; d.cache_frame_start,d.cache_frame_end=1,P["last"]; d.use_mesh=True; d.mesh_scale=2; d.mesh_particle_radius=1.15; d.mesh_smoothen_pos=1; d.mesh_smoothen_neg=1; d.mesh_concave_upper=3.5; d.mesh_concave_lower=.4
d.use_adaptive_timesteps=True; d.cfl_condition=5; d.timesteps_max=4; d.particle_number=2; d.particle_randomness=.15; d.flip_ratio=.99; d.use_flip_particles=True
d.use_spray_particles=True; d.use_foam_particles=True; d.sndparticle_potential_max_wavecrest=3; d.sndparticle_sampling_wavecrest=60; d.sndparticle_sampling_trappedair=20; d.sndparticle_life_min=8; d.sndparticle_life_max=26
for s in("front","back","left","right","top"): setattr(d,"use_collision_border_"+s,False)
if KIND=="slam": # blade-shaped: long across, comes down hard and forward
    water(cube((0,0,POOL/2),(W*.9,D_*.9,POOL)),(0,0,0)); ball((0,-.4,1.1),(1.0,.5,.75),(0,6,-25),(0,0,.25)); ball((.4,-.15,2.3),(.45,.38,.6),(1.2,5,-23)); ball((-.55,-.6,2.8),(.32,.34,.55),(-1.5,5,-22))
else: # from below: a jet with an uneven heart, twisting
    water(cube((0,0,POOL/2),(W*.9,D_*.9,POOL)),(0,0,0))
    for i in range(9): a=i*2.4; r=rng.uniform(.05,.3); ball((r*math.cos(a),r*math.sin(a),.5+.24*i),(rng.uniform(.22,.4),rng.uniform(.22,.4),.3),(-1.4*math.sin(a),1.4*math.cos(a),6.5+.75*i))
    ball((0,0,.55),(.62,.62,.3),(0,0,-14))
bpy.context.view_layer.objects.active=D; D.select_set(True); t0=time.time(); DONE=not LOOK and os.path.exists(os.path.join(OUT,"15.npz")) # LOOK has already saved the water
if not DONE: bpy.ops.fluid.bake_all()
if DONE: bpy.data.objects.remove(D); D=None
if DONE: pass
else: None; print("baked",round(time.time()-t0),"s",flush=True)
def grab(f):
    if DONE: z=np.load(os.path.join(OUT,'%02d.npz'%P['keep'].index(f))); return z['v'],z['t']
    # the mesh of a frame without the pool itself
    S.frame_set(f); e=D.evaluated_get(bpy.context.evaluated_depsgraph_get()); me=e.to_mesh(); me.calc_loop_triangles(); V=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get("co",V); F=np.empty(len(me.loop_triangles)*3,np.int32); me.loop_triangles.foreach_get("vertices",F); e.to_mesh_clear()
    V=V.reshape(-1,3)+np.array(D.location,np.float32); F=F.reshape(-1,3); z=V[:,2][F].max(1); F=F[z>POOL*1.35+.05]; u,i=np.unique(F,return_inverse=True); return V[u],i.reshape(-1,3)
def drops(f): # Blender's own spray and foam: thousands of tiny flying drops (halos do not render, so they become small balls later)
    e=D.evaluated_get(bpy.context.evaluated_depsgraph_get()); L=[]
    for ps in e.particle_systems:
        if not any(k in ps.name.lower() for k in("spray","foam")): continue
        n=len(ps.particles); a=np.empty(n*3,np.float32); ps.particles.foreach_get("location",a); al=[q.alive_state=="ALIVE" for q in ps.particles]; L.append(a.reshape(-1,3)[np.array(al,bool)])
    a=np.concatenate(L) if L else np.zeros((0,3),np.float32); a=a[a[:,2]>POOL*1.6] if len(a) else a; print("drops",f,len(a),flush=True); return a[np.random.RandomState(f).permutation(len(a))[:9000]]
def balls(P,mat,seed): # one mesh of many small uneven balls
    if not len(P): return None
    q=np.random.RandomState(seed); t=(1+5**.5)/2; B=np.array([(-1,t,0),(1,t,0),(-1,-t,0),(1,-t,0),(0,-1,t),(0,1,t),(0,-1,-t),(0,1,-t),(t,0,-1),(t,0,1),(-t,0,-1),(-t,0,1)],np.float32)/1.9; T=np.array([(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)])
    r=(.007+.030*q.rand(len(P))**3.5)[:,None,None]; V=(P[:,None]+B[None]*r*q.uniform(.75,1.3,(len(P),1,3))).reshape(-1,3); F=(T[None]+np.arange(len(P))[:,None,None]*12).reshape(-1,3); return add(V,F,mat)
def add(V,F,mat,loc=(0,0,0)):
    me=bpy.data.meshes.new("w"); me.from_pydata(V.tolist(),[],F.tolist()); me.polygons.foreach_set("use_smooth",[True]*len(me.polygons)); o=bpy.data.objects.new("w",me); bpy.context.collection.objects.link(o); o.location=loc
    if mat: me.materials.append(mat)
    return o
c=bpy.data.objects.new("c",bpy.data.cameras.new("c")); bpy.context.collection.objects.link(c); c.data.type="ORTHO"; S.camera=c; el=math.radians(14); S.view_settings.view_transform="Standard"
if D: D.hide_render=True
if LOOK:
    for i,f in enumerate(P['keep']): V,F=grab(f); np.savez_compressed(os.path.join(OUT,'%02d.npz'%i),v=V,t=F,p=drops(f))
    S.render.engine="BLENDER_WORKBENCH"; S.display.shading.light="MATCAP"; S.render.resolution_x,S.render.resolution_y=1500,900
    for k,i in enumerate((1,3,5,7,9,12)): V,F=grab(P["keep"][i]); add(V,F,None,(k%3*W,0,-(k//3)*T)); print(i,len(F),V.max(0).round(1),flush=True)
    c.data.ortho_scale=3*W; c.location=(W,-60*math.cos(el),60*math.sin(el)); c.rotation_euler=(math.pi/2-el,0,0); S.render.filepath=os.path.join(OUT,"look.png"); bpy.ops.render.render(write_still=True); sys.exit()
S.render.engine="CYCLES"; S.cycles.device="CPU"; S.cycles.samples=SAMP; S.cycles.use_denoising=True; S.cycles.max_bounces=10; S.cycles.transmission_bounces=8; S.cycles.caustics_refractive=False; S.render.film_transparent=True; S.cycles.film_transparent_glass=True; S.cycles.film_transparent_roughness=.05; S.render.resolution_x=S.render.resolution_y=SIZE; S.render.image_settings.file_format="OPEN_EXR"; S.render.image_settings.color_mode="RGBA"
w=bpy.data.worlds.new("w"); S.world=w; w.use_nodes=True; N=w.node_tree.nodes; L=w.node_tree.links; tc=N.new("ShaderNodeTexCoord"); sp=N.new("ShaderNodeSeparateXYZ"); r=N.new("ShaderNodeValToRGB"); mp=N.new("ShaderNodeMapRange"); mp.inputs[1].default_value=-1; L.new(tc.outputs["Generated"],sp.inputs[0]); L.new(sp.outputs[2],mp.inputs[0]); L.new(mp.outputs[0],r.inputs[0]); L.new(r.outputs[0],N["Background"].inputs[0]); N["Background"].inputs[1].default_value=1.5
e=r.color_ramp.elements; e[0].color=(.02,.07,.13,1); e[1].color=(.9,.97,1,1)
for x,col in((.46,(.05,.17,.27,1)),(.53,(.55,.75,.88,1))): q=e.new(x); q.color=col
m=bpy.data.materials.new("water"); m.use_nodes=True; n=m.node_tree; n.nodes.clear(); o=n.nodes.new("ShaderNodeOutputMaterial"); g=n.nodes.new("ShaderNodeBsdfGlass"); g.inputs["IOR"].default_value=1.333; g.inputs["Roughness"].default_value=.005; g.inputs["Color"].default_value=(1,1,1,1); df=n.nodes.new("ShaderNodeBsdfDiffuse"); df.inputs[0].default_value=(.82,.92,.97,1); mx=n.nodes.new("ShaderNodeMixShader"); geo=n.nodes.new("ShaderNodeNewGeometry"); cr=n.nodes.new("ShaderNodeMapRange"); cr.inputs[1].default_value=.52; cr.inputs[2].default_value=.62; cr.inputs[4].default_value=.55; n.links.new(geo.outputs["Pointiness"],cr.inputs[0]); n.links.new(cr.outputs[0],mx.inputs[0]); n.links.new(g.outputs[0],mx.inputs[1]); n.links.new(df.outputs[0],mx.inputs[2]); lp=n.nodes.new("ShaderNodeLightPath"); tr=n.nodes.new("ShaderNodeBsdfTransparent"); sh=n.nodes.new("ShaderNodeMixShader"); n.links.new(lp.outputs["Is Shadow Ray"],sh.inputs[0]); n.links.new(mx.outputs[0],sh.inputs[1]); n.links.new(tr.outputs[0],sh.inputs[2]); n.links.new(sh.outputs[0],o.inputs[0])
bp=n.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value=.16; bp.inputs["Distance"].default_value=.05; nz=[n.nodes.new("ShaderNodeTexNoise") for _ in"ab"]; ad=n.nodes.new("ShaderNodeMath"); tc2=n.nodes.new("ShaderNodeTexCoord")
for q,(sc,i) in zip(nz,((7,0),(23,1))): q.noise_dimensions="4D"; q.inputs["Scale"].default_value=sc; n.links.new(tc2.outputs["Object"],q.inputs["Vector"]); n.links.new(q.outputs[0],ad.inputs[i])
n.links.new(ad.outputs[0],bp.inputs["Height"]); n.links.new(bp.outputs[0],g.inputs["Normal"]) # torn edges are white with air
va=n.nodes.new("ShaderNodeVolumeAbsorption"); va.inputs[0].default_value=(.25,.62,.85,1); va.inputs[1].default_value=.9; n.links.new(va.outputs[0],o.inputs[1])
for loc,en,rot in(((-3,-4,7),900,(35,0,-35)),((3,5,5),1400,(-50,0,150))): la=bpy.data.objects.new("l",bpy.data.lights.new("l","AREA")); la.data.energy=en; la.data.size=2; la.location=loc; la.rotation_euler=[math.radians(x) for x in rot]; bpy.context.collection.objects.link(la)

if len(A)>7: # the first material: a little colour in the surface, no ripples
    for l in list(g.inputs["Normal"].links): n.links.remove(l)
    g.inputs["Roughness"].default_value=.03; g.inputs["Color"].default_value=(.93,.98,1,1)
VW,VH=dict(slam=(10.2,6.1),column=(4.0,8.0))[KIND]; S.render.resolution_x,S.render.resolution_y=(SIZE,round(SIZE*6.1/10.2)) if KIND=="slam" else (SIZE//2,SIZE); c.data.ortho_scale=max(VW,VH); dist=20; LOW=dict(slam=1.0,column=.3)[KIND]; el=math.radians(10); t0=time.time()
for side in [int(x) for x in A[5].split(",")]:
    a=math.radians(side); hd=math.cos(el); c.rotation_euler=(math.pi/2-el,0,a); up=(VH/2-LOW)/math.cos(el)
    c.location=(dist*hd*math.sin(a),-dist*hd*math.cos(a),up+dist*math.sin(el))
    TOPV=side<0 # -1: straight from above, whole, for a lens that looks down
    if TOPV: c.rotation_euler=(0,0,0); c.location=(0,0,dist); c.data.ortho_scale=10.2; S.render.resolution_x=S.render.resolution_y=SIZE//2
    for i in [int(x) for x in A[6].split(",")]:
        f=os.path.join(OUT,("vtop_%02d"%i if TOPV else "v%d_%02d"%(side,i)))
        if os.path.exists(f+"f.npy"): continue
        z=np.load(os.path.join(OUT,"%02d.npz"%i)); o=add(z["v"],z["t"],m)
        for q in nz: q.inputs["W"].default_value=i*.12
        for j,(p0,p1) in (enumerate(((dist,60),(1,dist))) if KIND=="slam" and not TOPV else ((1,(1,60)),)):
            c.data.clip_start,c.data.clip_end=p0,p1; e=os.path.join(OUT,"v.exr"); S.render.filepath=e; bpy.ops.render.render(write_still=True); im=bpy.data.images.load(e,check_existing=False); x=np.array(im.pixels[:],np.float16).reshape(S.render.resolution_y,S.render.resolution_x,4)[::-1]; bpy.data.images.remove(im); np.save(f+"bf"[j]+".npy",x)
        bpy.data.objects.remove(o); print("view",side,i,round(time.time()-t0),"s",round(float(x[...,3].mean()),3),flush=True)
