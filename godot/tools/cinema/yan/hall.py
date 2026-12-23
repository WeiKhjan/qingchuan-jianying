# ------------------------------------------------ the hall of masks
random.seed(11); np.random.seed(11)
PH=G+"/assets/polyhaven/textures/"
def surf(name,folder,scale,rough=None,dark=1.0,wet=False,bump=1.0):
    m,p,n,l=mat(name); fs=os.listdir(PH+folder); pick=lambda *k: next((PH+folder+"/"+f for f in fs if any(x in f.lower() for x in k) and f.endswith((".jpg",".png",".webp"))),None)
    t=tex(n,l,pick("diff","col"),scale=scale,coord="Object"); h=n.new("ShaderNodeHueSaturation"); h.inputs["Value"].default_value=dark; h.inputs["Saturation"].default_value=.7; l.new(t.outputs[0],h.inputs["Color"]); l.new(h.outputs[0],p.inputs["Base Color"])
    rr=pick("rough","arm"); nn=pick("nor")
    if rr: 
        t2=tex(n,l,rr,"Non-Color",scale); src=t2.outputs[0]
        if "arm" in rr.lower(): s=n.new("ShaderNodeSeparateColor"); l.new(src,s.inputs[0]); src=s.outputs[1]
        if wet:
            c=n.new("ShaderNodeTexCoord"); nz=n.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value=.55; nz.inputs["Detail"].default_value=6; l.new(c.outputs["Object"],nz.inputs[0]); r=n.new("ShaderNodeMapRange"); r.inputs[1].default_value=.40; r.inputs[2].default_value=.58; r.inputs[3].default_value=.03; r.inputs[4].default_value=.75; l.new(nz.outputs[0],r.inputs[0]); mu=n.new("ShaderNodeMath"); mu.operation="MULTIPLY"; l.new(src,mu.inputs[0]); l.new(r.outputs[0],mu.inputs[1]); src=mu.outputs[0]
        l.new(src,p.inputs["Roughness"])
    if nn:
        t3=tex(n,l,nn,"Non-Color",scale); s=n.new("ShaderNodeSeparateColor"); l.new(t3.outputs[0],s.inputs[0]); b=n.new("ShaderNodeBump"); b.inputs["Distance"].default_value=.02*bump; b.inputs["Strength"].default_value=.7; l.new(s.outputs[1],b.inputs["Height"]); l.new(b.outputs[0],p.inputs["Normal"])
    return m
def box(sz,loc,m,bev=.02):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.object; o.scale=sz; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bev: b=o.modifiers.new("b","BEVEL"); b.width=bev; b.segments=2
    o.data.materials.append(m); return o
floor=surf("floor","medieval_blocks_02",.45,dark=.30,wet=True); wood=surf("wood","dark_wood",.6,dark=.35); wall=surf("wall","stone_wall",.4,dark=.25)
bpy.ops.mesh.primitive_plane_add(size=1); o=bpy.context.object; o.scale=(16,30,1); bpy.ops.object.transform_apply(scale=True); o.location=(0,4,0); o.data.materials.append(floor)
lac,p,n,l=mat("lacquer"); setp(p,Base_Color=(.055,.006,.005,1),Roughness=.28,Coat_Weight=.6)
for side in(-1,1):
    for i in range(7):
        y=-3.2+i*3.0
        bpy.ops.mesh.primitive_cylinder_add(radius=.27,depth=7,location=(side*3.0,y,3.5),vertices=48); bpy.context.object.data.materials.append(lac); bpy.ops.object.shade_smooth()
        box((.86,.86,.28),(side*3.0,y,.14),wall,.04)
        box((.35,3.0,.42),(side*3.0,y+1.5,5.2),wood)
    o=box((.4,30,7),(side*5.6,4,3.5),wall,0)
for i in range(7): box((6.2,.3,.45),(0,-3.2+i*3,5.6),wood)
box((14,.4,7),(0,17,3.5),wall,0)
# the way in behind him: a tall doorway full of cold light
win=emit("moon",(.34,.55,1),5); bpy.ops.mesh.primitive_plane_add(size=1,location=(0,16.7,2.6),rotation=(math.pi/2,0,0)); o=bpy.context.object; o.scale=(2.6,5.2,1); o.data.materials.append(win)
for x in(-.65,0,.65): box((.07,.1,5.2),(x,16.55,2.6),wood,0)
for z in(1.3,2.6,3.9): box((2.6,.1,.07),(0,16.55,z),wood,0)
# hanging masks: each on its thread, turning to look at us when he lifts his hand
mm=bpy.data.meshes.new("m2"); src=maskmesh; vs=np.array([v.co[:] for v in src.vertices]); mid=vs.mean(0); 
mm=src.copy(); 
for v in mm.vertices: v.co=Vector((v.co-Vector(mid)))*1.0
mm.materials.clear(); mm.materials.append(M["mask2"])
tmp=link(bpy.data.objects.new("tmp",mm)); q=tmp.modifiers.new("s","SUBSURF"); q.levels=1; bpy.context.view_layer.update()
mm=bpy.data.meshes.new_from_object(tmp.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(tmp)
thr,p,n,l=mat("thread"); setp(p,Base_Color=(.02,.004,.004,1),Roughness=.8)
bpy.ops.mesh.primitive_cylinder_add(radius=.0022,depth=1,vertices=5,location=(0,0,-9)); th=bpy.context.object; th.data.materials.append(thr); [setattr(v,"co",v.co+Vector((0,0,.5))) for v in th.data.vertices]
spots=[]
while len(spots)<190:
    x,y,z=random.uniform(-2.75,2.75),random.uniform(-2.6,13),random.uniform(1.05,4.4)
    if abs(x)<.95+.02*max(0,y) and z<3.1: continue                      # his way is clear
    if any((x-a)**2+(y-b)**2*.5+(z-c)**2<.13 for a,b,c in spots): continue
    if y<-1.2 and abs(x)<1.25: continue
    spots.append((x,y,z))
masks=[]
for i,(x,y,z) in enumerate(spots):
    o=link(bpy.data.objects.new("hm",mm)); o.location=(x,y,z); o.scale=(random.uniform(.95,1.2),)*3; o.rotation_mode="XYZ"
    away=random.uniform(1.4,4.9); look=math.atan2(x-.2,3.4+y)*-1; late=random.uniform(0,.5); swing=random.uniform(.05,.14); ph=random.uniform(0,6)
    for f in range(PRE,N,4):
        t=(f-PRE)/FPS; k=min(max((t-5.55-late)/.55,0),1); k=k*k*(3-2*k)
        o.rotation_euler=(.04*math.sin(t*1.1+ph),.05*math.sin(t*.9+ph*2),(away+swing*math.sin(t*.8+ph))*(1-k)+look*k+.03*math.sin(t*1.3+ph)); o.keyframe_insert("rotation_euler",frame=f)
    q=link(bpy.data.objects.new("th",th.data)); q.location=(x,y+.0,z+.12); q.scale=(1,1,5.6-z)
# candles along the way
wax,p,n,l=mat("wax"); setp(p,Base_Color=(.42,.05,.035,1),Roughness=.45,Subsurface_Weight=.4,Subsurface_Scale=.03,Emission_Color=(1,.12,.03,1),Emission_Strength=.25)
fl=emit("flame",(1,.42,.10),55)
bpy.ops.mesh.primitive_uv_sphere_add(radius=.013,segments=12,ring_count=8,location=(0,0,-9)); fo=bpy.context.object; fo.data.materials.append(fl)
for v in fo.data.vertices: v.co.z=v.co.z*2.6+(.012 if v.co.z>0 else 0); 
for side in(-1,1):
    for i in range(7):
        y=-2.1+i*2.05
        for j in range(random.randint(4,7)):
            h=random.uniform(.06,.26); x=side*(1.95+random.uniform(-.22,.32)); yy=y+random.uniform(-.28,.28)
            bpy.ops.mesh.primitive_cylinder_add(radius=random.uniform(.022,.036),depth=h,location=(x,yy,h/2),vertices=20); bpy.context.object.data.materials.append(wax); bpy.ops.object.shade_smooth()
            q=link(bpy.data.objects.new("fl",fo.data)); q.location=(x,yy,h+.035); ph=random.uniform(0,9)
            for f in range(PRE,N,3): q.scale=(1+.15*math.sin(f*1.7+ph),1,1+.3*math.sin(f*1.1+ph)+.12*math.sin(f*2.9+ph)); q.keyframe_insert("scale",frame=f)
        d=bpy.data.lights.new("c","POINT"); d.energy=9; d.color=(1,.45,.16); d.shadow_soft_size=.12; o=link(bpy.data.objects.new("c",d)); o.location=(side*1.95,y,.42)
        for f in range(PRE,N,3): d.energy=9*(1+.16*math.sin(f*.9+i*2+side)+.1*random.uniform(-1,1)); d.keyframe_insert("energy",frame=f)
def light(k,loc,to,e,col,size,sy=None):
    d=bpy.data.lights.new(k,"AREA"); d.energy=e; d.color=col; d.size=size
    if sy: d.shape="RECTANGLE"; d.size_y=sy
    o=bpy.data.objects.new(k,d); o.location=loc; o.rotation_euler=(Vector(to)-Vector(loc)).to_track_quat("-Z","Y").to_euler(); link(o); return d
light("moon",(0,15.5,4.2),(0,0,1.0),900,(.42,.62,1),2.4,4.4)
light("rimr",(-2.4,2.2,3.4),(0,0,1.3),130,(.5,.68,1),.6)
key=light("key",(1.5,-2.3,2.5),(0,-.1,1.4),30,(1,.74,.5),.6)
red=light("red",(1.9,.9,.5),(0,0,1.3),0,(1,.09,.05),.8)
for t,e,k in((0,4,4),(4.4,4,30),(5.6,20,30),(6.0,170,22),(7.0,150,14),(7.7,190,16),(10,130,20)):
    red.energy=e; red.keyframe_insert("energy",frame=F(t)); key.energy=k; key.keyframe_insert("energy",frame=F(t))
# red swords rise out of the floor behind him
hot,p,n,l=mat("hot"); setp(p,Base_Color=(.08,.005,.004,1),Metallic=1,Roughness=.25,Emission_Color=(1,.012,.006,1)); 
g=n.new("ShaderNodeTexCoord"); s=n.new("ShaderNodeSeparateXYZ"); l.new(g.outputs["Object"],s.inputs[0]); rr=n.new("ShaderNodeMapRange"); rr.inputs[1].default_value=-.6; rr.inputs[2].default_value=.75; rr.inputs[3].default_value=1.7; rr.inputs[4].default_value=.22; l.new(s.outputs[2],rr.inputs[0]); l.new(rr.outputs[0],p.inputs["Emission Strength"])
def sword():
    vs=[];fs=[]
    def ring(z,wd,tk): i=len(vs); vs.extend([(-wd,0,z),(0,-tk,z),(wd,0,z),(0,tk,z)]); return i
    a=[ring(z,w_,t_) for z,w_,t_ in((-.98,.001,.001),(-.88,.020,.004),(0,.026,.006))]
    for i,j in zip(a,a[1:]): fs.extend([(i+k,i+(k+1)%4,j+(k+1)%4,j+k) for k in range(4)])
    for z0,z1,wd,tk in((0,.035,.095,.022),(.035,.27,.016,.014),(.27,.32,.030,.024)):
        i=ring(z0,wd,tk); j=ring(z1,wd*.9,tk*.9); fs.extend([(i+k,i+(k+1)%4,j+(k+1)%4,j+k) for k in range(4)]); fs.extend([(i+3,i+2,i+1,i),(j,j+1,j+2,j+3)])
    me=bpy.data.meshes.new("sw"); me.from_pydata(vs,[],fs); me.materials.append(hot); return me
sw=sword()
for i in range(9):
    a=(i-4)*.36; R0=1.5; x,y=math.sin(a)*R0*1.05,.55+(1-math.cos(a))*-.55+.35; o=link(bpy.data.objects.new("sw",sw)); o.scale=(1.15,)*3; o.rotation_mode="XYZ"; z1=2.15+.62*math.cos(a*1.05)
    for t,z,r in((0,-1.0,0),(5.75+abs(i-4)*.05,-1.0,0),(6.75+abs(i-4)*.05,z1,0),(8,z1+.03,0),(10,z1+.08,0)):
        o.location=(x,y+.25,z); o.rotation_euler=(.06,a*.55,0); o.keyframe_insert("location",frame=F(t)); o.keyframe_insert("rotation_euler",frame=F(t))
# embers and dust in the air; sparks off the dragging point
em=emit("ember",(1,.25,.05),26); du=emit("dust",(.6,.7,1),.5)
for mt,cnt,rad,up in((em,150,.0042,.22),(du,320,.0026,.03)):
    bpy.ops.mesh.primitive_ico_sphere_add(radius=rad,subdivisions=1,location=(0,0,-9)); e0=bpy.context.object; e0.data.materials.append(mt)
    for i in range(cnt):
        o=link(bpy.data.objects.new("e",e0.data)); x,y,z=random.uniform(-2.2,2.2),random.uniform(-3.4,5),random.uniform(-1,2.6); vx=random.uniform(-.12,.12); ph=random.uniform(0,6); sc_=random.uniform(.5,1.4); o.scale=(sc_,)*3
        for f in range(PRE,N,12):
            t=(f-PRE)/FPS; o.location=(x+vx*t+.08*math.sin(t+ph),y-.10*t,z+up*t*(1+sc_)); o.keyframe_insert("location",frame=f)
tips=weapon.reshape(N,-1,3); sp=emit("spark",(1,.5,.16),160)
bpy.ops.mesh.primitive_cylinder_add(radius=.0016,depth=.045,vertices=4,location=(0,0,-9)); s0=bpy.context.object; s0.data.materials.append(sp)
for f in range(PRE,PRE+int(4.7*FPS)):
    tip=tips[f][tips[f][:,2].argmin()]
    for j in range(random.choice((1,2,3,5))):
        o=link(bpy.data.objects.new("s",s0.data)); v=Vector((random.uniform(-.9,.9),random.uniform(-.1,1.7),random.uniform(.5,1.9))); life=random.randint(4,9); o.hide_render=True; o.keyframe_insert("hide_render",frame=f-1); o.hide_render=False; o.keyframe_insert("hide_render",frame=f)
        o.rotation_mode="QUATERNION"
        for q in range(0,life+1,2):
            t=q/FPS; vv=v+Vector((0,0,-7*t)); o.location=Vector((tip[0],tip[1],.012))+v*t+Vector((0,0,-3.5*t*t)); o.rotation_quaternion=vv.to_track_quat("Z","Y"); o.keyframe_insert("location",frame=f+q); o.keyframe_insert("rotation_quaternion",frame=f+q)
        o.hide_render=True; o.keyframe_insert("hide_render",frame=f+life)
print("tip height",[round(float(tips[f][:,2].min()),2) for f in(40,60,90,120,150)])
sc.world=bpy.data.worlds.new("w"); sc.world.use_nodes=True; sc.world.node_tree.nodes["Background"].inputs[0].default_value=(.004,.006,.012,1); sc.world.mist_settings.start=1.5; sc.world.mist_settings.depth=17; sc.world.mist_settings.falloff="LINEAR"
# ------------------------------------------------ cameras
cd=bpy.data.cameras.new("c"); cam=link(bpy.data.objects.new("c",cd)); sc.camera=cam; cd.dof.use_dof=True; cd.sensor_width=36
SHOTS=[ # start, end, from, to, look from, look to, lens, lens, stop, focus on
 (0.0,2.45,(-.95,-4.35+7.6,.17),(-.72,-4.35+5.35,.15),None,None,34,34,1.8,"feet"),
 (2.45,5.05,(.42,-2.1,1.36),(.30,-1.95,1.42),(0,3.0,1.30),(-.04,0,1.51),58,51,1.6,"face"),
 (5.05,7.05,(1.25,-3.15,.42),(.62,-3.75,.62),(0,.1,1.30),(0,.2,1.72),30,25,3.2,"chest"),
 (7.05,10.01,(.40,-1.62,1.44),(.22,-1.28,1.52),(-.25,0,1.56),(-.20,0,1.62),50,54,1.5,"face")]
headz=np.array([[bones["Head"][f][9],-(bones["Head"][f][11]+root[f]),bones["Head"][f][10]] for f in range(N)])
for a_,b_,p0,p1,l0,l1,f0,f1,st,foc in SHOTS:
    A_,B_=int(round(F(a_))),int(round(F(b_)))-1
    for f in range(A_,min(B_,N-1)+1):
        k=(f-A_)/max(1,B_-A_); e=k*k*(3-2*k)*.6+k*.4; y=-root[f]
        if foc=="feet":                                  # low, going back ahead of him
            pos=Vector((-.62+.18*k,y-1.55+.25*k,.13)); lk=Vector((.02,y+.12,.30+.12*k))
        else: pos=Vector(p0).lerp(Vector(p1),e); lk=Vector(l0).lerp(Vector(l1),e)
        if foc=="face" and a_<3: lk=Vector((-.10,y,1.47+.09*k))
        t=(f-PRE)/FPS; pos+=Vector((.006*math.sin(t*2.1),0,.005*math.sin(t*2.9+1)))
        if a_>5 and a_<6: q=max(0,1-abs(t-6.1)/.35); pos+=Vector((random.uniform(-1,1),0,random.uniform(-1,1)))*.012*q
        cam.location=pos; cam.rotation_mode="QUATERNION"; cam.rotation_quaternion=(lk-pos).to_track_quat("-Z","Y"); cd.lens=f0+(f1-f0)*e
        tgt=Vector((0,y-.05,.2)) if foc=="feet" else Vector(headz[f])+Vector((0,-.11,.08)); cd.dof.focus_distance=max(.2,(tgt-pos).dot((lk-pos).normalized())); cd.dof.aperture_fstop=st
        for path in("location","rotation_quaternion"): cam.keyframe_insert(path,frame=f)
        cd.keyframe_insert("lens",frame=f); cd.dof.keyframe_insert("focus_distance",frame=f); cd.dof.keyframe_insert("aperture_fstop",frame=f)
def curves(idb):
    ad=idb.animation_data
    if ad and ad.action:
        for la in ad.action.layers:
            for stp in la.strips:
                for bag in stp.channelbags: yield from bag.fcurves
for idb in(cam,cd):
    for fc in curves(idb):
        for kp in fc.keyframe_points: kp.interpolation="CONSTANT" if kp.co[0] in [round(F(s[0]))-1 for s in SHOTS[1:]] else "LINEAR"
# ------------------------------------------------ rendering
r=sc.render; r.engine="CYCLES"; c=sc.cycles; c.use_denoising=True; c.denoiser="OPENIMAGEDENOISE"; c.max_bounces=5; c.diffuse_bounces=2; c.glossy_bounces=3; c.transmission_bounces=2; c.transparent_max_bounces=4; c.use_adaptive_sampling=True; c.adaptive_threshold=.05; c.sample_clamp_indirect=4; c.use_light_tree=True; c.caustics_reflective=False; c.caustics_refractive=False
r.use_persistent_data=True; r.use_motion_blur=True; r.motion_blur_shutter=.5
vl=sc.view_layers[0]; vl.use_pass_mist=True
sc.view_settings.view_transform="AgX"; sc.view_settings.look="AgX - Medium High Contrast"; sc.view_settings.exposure=.45
# post: mist lit by the doorway, glow, a little vignette
ng=bpy.data.node_groups.new("post","CompositorNodeTree"); sc.compositing_node_group=ng; n=ng.nodes; l=ng.links
ng.interface.new_socket("Image",in_out="OUTPUT",socket_type="NodeSocketColor"); out=n.new("NodeGroupOutput"); rl=n.new("CompositorNodeRLayers")
mx=n.new("ShaderNodeMix"); mx.data_type="RGBA"; mu=n.new("ShaderNodeMath"); mu.operation="MULTIPLY"; mu.inputs[1].default_value=.8; l.new(rl.outputs["Mist"],mu.inputs[0]); l.new(mu.outputs[0],mx.inputs[0]); l.new(rl.outputs["Image"],mx.inputs[6]); mx.inputs[7].default_value=(.012,.021,.045,1)
gl=n.new("CompositorNodeGlare"); l.new(mx.outputs[2],gl.inputs["Image"])
for k,v in(("Type","Bloom"),("Quality","Medium"),("Threshold",1.3),("Strength",.38),("Size",.55)):
    try: gl.inputs[k].default_value=v
    except Exception as ex: print("glare",k,ex,[x.name for x in gl.inputs])
l.new(gl.outputs["Image"],out.inputs[0]); r.use_compositing=True
print("SETUP %.1fs"%(time.time()-t0)); bpy.ops.wm.save_as_mainfile(filepath=D+"/yan.blend",compress=False)
