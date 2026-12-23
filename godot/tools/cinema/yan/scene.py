"""The film of Yan Wuxiang: the figure, its materials and its cape. hall.py goes on from here."""
import bpy, sys, math, random, time, json, os, struct
import numpy as np
from mathutils import Vector, Matrix, noise
HERE=os.path.dirname(os.path.abspath(__file__)); D=os.environ["YAN"]; G=os.path.abspath(HERE+"/../../..")
FPS=24; PRE=40                                   # film second 0 is frame PRE (frames 0..39 let the cape settle)
info=json.load(open(D+"/info.json")); N=info["n"]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene; sc.render.fps=FPS; sc.frame_start,sc.frame_end=0,N-1
def F(t): return PRE+t*FPS
def bl(a): a=np.asarray(a,np.float32); return np.stack([a[...,0],-a[...,2],a[...,1]],-1)     # game (x,y up,z front) -> blender
def walk(f):
    t=min(max(f-PRE,0)/FPS/4.9,1); return -4.45+4.45*t
def pc2(path,arr):                               # frames, verts, 3
    with open(path,"wb") as h:
        h.write(b"POINTCACHE2\0"+struct.pack("<iiffi",1,arr.shape[1],0.0,1.0,arr.shape[0])); h.write(arr.astype("<f4").tobytes())
def cache(o,arr,name):
    p=D+"/"+name+".pc2"; pc2(p,arr); m=o.modifiers.new("cache","MESH_CACHE"); m.cache_format="PC2"; m.filepath=p; m.frame_start=0; m.interpolation="LINEAR"; return m
def link(o): sc.collection.objects.link(o); return o
# ------------------------------------------------ materials
def mat(name):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; return m,next(x for x in n if x.type=="BSDF_PRINCIPLED"),n,m.node_tree.links
def setp(p,**k):
    for a,v in k.items(): p.inputs[a.replace("_"," ")].default_value=v
def tex(n,l,path,space="sRGB",scale=None,coord="Object",box=True):
    t=n.new("ShaderNodeTexImage"); t.image=bpy.data.images.load(path,check_existing=True); t.image.colorspace_settings.name=space
    if scale:
        c=n.new("ShaderNodeTexCoord"); mp=n.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value=(scale,)*3; l.new(c.outputs[coord],mp.inputs[0]); l.new(mp.outputs[0],t.inputs[0])
        if box: t.projection="BOX"; t.projection_blend=.25
    return t
def cloth_mat(name,rough=.8,gloss=0.0,col=None):
    m,p,n,l=mat(name); setp(p,Roughness=rough,Sheen_Weight=.05,Coat_Weight=gloss)
    c=n.new("ShaderNodeTexCoord")
    if col is None:
        a=n.new("ShaderNodeVertexColor"); a.layer_name="Col"; gm=n.new("ShaderNodeGamma"); gm.inputs[1].default_value=1.75; l.new(a.outputs[0],gm.inputs[0]); src=gm.outputs[0]
    else:
        a=n.new("ShaderNodeRGB"); a.outputs[0].default_value=(*col,1); src=a.outputs[0]
    # woven clouds: a brocade seen only where the light grazes it
    v=n.new("ShaderNodeTexVoronoi"); v.feature="SMOOTH_F1"; v.inputs["Scale"].default_value=16; w=n.new("ShaderNodeTexWave"); w.wave_type="RINGS"; w.inputs["Scale"].default_value=7; w.inputs["Distortion"].default_value=9; w.inputs["Detail"].default_value=1
    l.new(c.outputs["Object"],w.inputs[0])
    r=n.new("ShaderNodeMapRange"); r.inputs[1].default_value=.45; r.inputs[2].default_value=.6; r.inputs[3].default_value=rough; r.inputs[4].default_value=rough*.55; l.new(w.outputs[1],r.inputs[0]); l.new(r.outputs[0],p.inputs["Roughness"])
    l.new(src,p.inputs["Base Color"])
    nz=n.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value=7; nz.inputs["Detail"].default_value=5; fine=n.new("ShaderNodeTexNoise"); fine.inputs["Scale"].default_value=480
    b=n.new("ShaderNodeBump"); b.inputs["Distance"].default_value=.022; b.inputs["Strength"].default_value=.55; b2=n.new("ShaderNodeBump"); b2.inputs["Distance"].default_value=.0012
    l.new(c.outputs["Object"],nz.inputs[0]); l.new(c.outputs["Object"],fine.inputs[0]); l.new(nz.outputs[0],b.inputs["Height"]); l.new(fine.outputs[0],b2.inputs["Height"]); l.new(b.outputs[0],b2.inputs["Normal"]); l.new(b2.outputs[0],p.inputs["Normal"])
    return m
def porcelain(name,paint=True,gold=False,glow=False):
    m,p,n,l=mat(name); setp(p,Roughness=.2,Coat_Weight=.7,Coat_Roughness=.05,Subsurface_Weight=.1,Subsurface_Scale=.01)
    c=n.new("ShaderNodeTexCoord"); base=n.new("ShaderNodeRGB"); base.outputs[0].default_value=(.78,.75,.67,1); last=base.outputs[0]
    dirt=n.new("ShaderNodeTexNoise"); dirt.inputs["Scale"].default_value=22; dirt.inputs["Detail"].default_value=8; l.new(c.outputs["Object"],dirt.inputs[0])
    def mix(f,a,b):
        x=n.new("ShaderNodeMix"); x.data_type="RGBA"; l.new(f,x.inputs[0]); l.new(a,x.inputs[6])
        if isinstance(b,tuple): x.inputs[7].default_value=b
        else: l.new(b,x.inputs[7])
        return x.outputs[2]
    dr=n.new("ShaderNodeMapRange"); dr.inputs[1].default_value=.5; dr.inputs[2].default_value=.75; dr.inputs[4].default_value=.55; l.new(dirt.outputs[0],dr.inputs[0]); last=mix(dr.outputs[0],last,(.42,.36,.27,1))
    t=n.new("ShaderNodeTexImage"); t.image=bpy.data.images.load(G+"/assets/cinema/mask.png",check_existing=True); t.image.colorspace_settings.name="Non-Color"; uv=n.new("ShaderNodeUVMap"); uv.uv_map="UV"; l.new(uv.outputs[0],t.inputs[0])
    s=n.new("ShaderNodeSeparateColor"); l.new(t.outputs[0],s.inputs[0])
    last=mix(s.outputs["Green"],last,(.36,.006,.006,1)); last=mix(s.outputs["Red"],last,(.008,.006,.006,1)); last=mix(s.outputs["Blue"],last,(0,0,0,1))
    v=n.new("ShaderNodeTexVoronoi"); v.feature="DISTANCE_TO_EDGE"; v.inputs["Scale"].default_value=11
    wob=n.new("ShaderNodeTexNoise"); wob.inputs["Scale"].default_value=18; add=n.new("ShaderNodeVectorMath"); add.operation="MULTIPLY_ADD"; add.inputs[1].default_value=(.03,.03,.03); l.new(wob.outputs[1],add.inputs[0]); l.new(c.outputs["Object"],add.inputs[2]); l.new(add.outputs[0],v.inputs[0])
    k=n.new("ShaderNodeMapRange"); k.inputs[1].default_value=.012 if gold else .006; k.inputs[2].default_value=.017 if gold else .010; k.inputs[3].default_value=1; k.inputs[4].default_value=0; l.new(v.outputs[0],k.inputs[0])
    if gold:
        last=mix(k.outputs[0],last,(.95,.62,.20,1)); l.new(k.outputs[0],p.inputs["Metallic"])
    else: last=mix(k.outputs[0],last,(.05,.04,.03,1))
    l.new(last,p.inputs["Base Color"])
    b=n.new("ShaderNodeBump"); b.inputs["Strength"].default_value=.35; b.inputs["Distance"].default_value=.002; b.invert=not gold; l.new(k.outputs[0],b.inputs["Height"]); l.new(b.outputs[0],p.inputs["Normal"])
    if glow:
        e=n.new("ShaderNodeValue"); e.name="EyeGlow"; mu=n.new("ShaderNodeMath"); mu.operation="MULTIPLY"; l.new(s.outputs["Blue"],mu.inputs[0]); l.new(e.outputs[0],mu.inputs[1]); l.new(mu.outputs[0],p.inputs["Emission Strength"]); p.inputs["Emission Color"].default_value=(1,.016,.008,1)
        for t_,x in ((0,0),(7.45,0),(7.7,9),(8.0,2.4),(10,3.4)): e.outputs[0].default_value=x; e.outputs[0].keyframe_insert("default_value",frame=F(t_))
    return m
def metal(name,col,rough,aniso=0):
    m,p,n,l=mat(name); setp(p,Base_Color=(*col,1),Metallic=1,Roughness=rough); return m
def emit(name,col,e):
    m,p,n,l=mat(name); setp(p,Base_Color=(0,0,0,1),Emission_Color=(*col,1),Emission_Strength=e); return m
M={"steel":metal("steel",(.72,.74,.78),.16),"gold":metal("gold",(.78,.50,.18),.3),"mask":porcelain("yanmask",gold=True,glow=True),"robe":cloth_mat("robe"),"hem":cloth_mat("hem",.6),
   "cape":cloth_mat("cape",.72,0,(.010,.007,.012)),"mask2":porcelain("oldmask")}
m,q_,n,l=mat("boot"); setp(q_,Base_Color=(.012,.010,.010,1),Roughness=.42,Coat_Weight=.25); nz=n.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value=60; b=n.new("ShaderNodeBump"); b.inputs["Distance"].default_value=.003; l.new(nz.outputs[0],b.inputs["Height"]); l.new(b.outputs[0],q_.inputs["Normal"]); M["boot"]=m
# grey-white hair: anisotropic streaks
m,p,n,l=mat("hair"); setp(p,Base_Color=(.33,.32,.33,1),Roughness=.38,Anisotropic=.8,Sheen_Weight=.2); c=n.new("ShaderNodeTexCoord"); mp=n.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value=(260,260,9); nz=n.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value=1.5; b=n.new("ShaderNodeBump"); b.inputs["Distance"].default_value=.004; b.inputs["Strength"].default_value=.8
l.new(c.outputs["Object"],mp.inputs[0]); l.new(mp.outputs[0],nz.inputs[0]); l.new(nz.outputs[0],b.inputs["Height"]); l.new(b.outputs[0],p.inputs["Normal"]); r=n.new("ShaderNodeMapRange"); r.inputs[1].default_value=.3; r.inputs[2].default_value=.7; mx=n.new("ShaderNodeMix"); mx.data_type="RGBA"; mx.inputs[6].default_value=(.10,.10,.11,1); mx.inputs[7].default_value=(.55,.54,.55,1); l.new(nz.outputs[0],r.inputs[0]); l.new(r.outputs[0],mx.inputs[0]); l.new(mx.outputs[2],p.inputs["Base Color"]); M["hair"]=m
# ------------------------------------------------ the figure
root=np.array([walk(f) for f in range(N)],np.float32)
for k,row in enumerate(info["meshes"]):
    tot=sum(p["n"] for p in row["parts"]); a=np.fromfile(D+"/m%02d.bin"%k,"<f4").reshape(N,tot,3).copy(); a[:,:,2]+=root[:,None]
    key=np.round(np.concatenate([a[0],a[150],a[60]],1)*20000).astype(np.int64); _,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.ravel()
    faces=[];mi=[];uvs=[];cols=[];off=0
    for q,p in enumerate(row["parts"]):
        idx=np.array(p["idx"],int).reshape(-1,3)[:,::-1]+off
        faces.append(idx); mi+= [q]*len(idx); uvs+= p["uv"] or [[0,0]]*p["n"]; cols+= p["col"] or [p["albedo"]]*p["n"]; off+=p["n"]
    faces=np.concatenate(faces); f2=inv[faces]; good=(f2[:,0]!=f2[:,1])&(f2[:,1]!=f2[:,2])&(f2[:,0]!=f2[:,2]); 
    srt=np.sort(f2,1); _,u=np.unique(srt,axis=0,return_index=True); mask=np.zeros(len(f2),bool); mask[u]=True; good&=mask
    f2,fs,mi=f2[good],faces[good],np.array(mi)[good]
    b=bl(a[:,first]); me=bpy.data.meshes.new(row["name"]); me.from_pydata(b[0].tolist(),[],f2.tolist())
    ul=me.uv_layers.new(name="UV"); uv=np.array(uvs,float)[fs.reshape(-1)]; uv[:,1]=1-uv[:,1]; ul.data.foreach_set("uv",uv.reshape(-1)); 
    ca=me.color_attributes.new("Col","FLOAT_COLOR","CORNER"); cc=np.ones((len(uv),4)); cc[:,:3]=np.array(cols,float)[fs.reshape(-1)]; ca.data.foreach_set("color",cc.reshape(-1))
    v0=a[0][first]-[0,0,root[0]]                       # the figure as it stands in the first frame
    if row["name"]=="Body":                            # boots and a black collar cloth instead of bare skin
        c0=v0[f2].mean(1); hand=(np.abs(c0[:,0])>.26)&(c0[:,1]>.55)&(c0[:,1]<1.02); mi=np.where(hand,0,np.where(c0[:,1]<.60,2,np.where(c0[:,1]<1.50,1,0)))
    if row["name"]=="Clothes":
        fl=v0[f2].reshape(-1,3); q=(fl[:,1]>1.06)&(np.abs(fl[:,0])<.24); cc[q,:3]=(.17,.10,.21); ca.data.foreach_set("color",cc.reshape(-1))
    me.polygons.foreach_set("material_index",mi.astype(int)); me.polygons.foreach_set("use_smooth",[True]*len(f2))
    o=link(bpy.data.objects.new(row["name"],me)); cache(o,b,"c%02d"%k); nm=row["name"]
    if nm in("Clothes","RobeHem") or nm.endswith("@24"): ms=[M["robe"] if nm=="Clothes" else M["hem"]]
    elif nm=="Mask": ms=[M["mask"]]
    elif nm.endswith(("@22","@23")): ms=[M["gold"]]
    elif nm.endswith("@21"): ms=[M["hair"]]
    elif nm=="HairDetailsMesh": ms=[M["hair"],M["gold"]]
    elif nm=="Weapon": ms=[M["steel"],M["steel"],M["gold"],M["cape"],M["gold"]]
    else:
        mm,pp,nn,ll=mat(nm); t=tex(nn,ll,D+"/"+row["parts"][0]["tex"]); ll.new(t.outputs[0],pp.inputs["Base Color"]); setp(pp,Roughness=.5,Subsurface_Weight=.15 if nm=="Body" else 0,Subsurface_Scale=.01); ms=[mm]+([M["cape"],M["boot"]] if nm=="Body" else [])
    for x in ms: me.materials.append(x)
    if nm=="Body":                                     # boots: the toes smoothed away, a loose leg, and a shoe of its own
        rv=a[0][first]-[0,0,root[0]]; g=o.vertex_groups.new(name="boot"); low=np.where(rv[:,1]<.56)[0]
        for i in low: g.add([int(i)],float(min(1,(.56-rv[i,1])/.05)),"REPLACE")
        q=o.modifiers.new("sm","SMOOTH"); q.factor=.8; q.iterations=14; q.vertex_group="boot"; q=o.modifiers.new("d","DISPLACE"); q.strength=.016; q.mid_level=0; q.vertex_group="boot"
        import bmesh
        for sd in(-1,1):
            ids=np.where((rv[:,1]<.088)&(rv[:,0]*sd>0))[0]; bm=bmesh.new(); vs=[bm.verts.new(b[0][i]) for i in ids]; [setattr(v,"index",k_) for k_,v in enumerate(vs)]; bm.verts.index_update()
            h_=bmesh.ops.convex_hull(bm,input=vs); used=sorted({v.index for f_ in bm.faces for v in f_.verts}); mp_={u_:k_ for k_,u_ in enumerate(used)}; fc_=[[mp_[v.index] for v in f_.verts] for f_ in bm.faces]; bm.free()
            shoe=b[:,ids[used]]; mid_=shoe.mean(1,keepdims=True); shoe=mid_+(shoe-mid_)*np.array([1.16,1.07,1.12],np.float32); shoe[:,:,2]+=.006
            ms_=bpy.data.meshes.new("shoe"); ms_.from_pydata(shoe[0].tolist(),[],fc_); so_=link(bpy.data.objects.new("shoe",ms_)); cache(so_,shoe,"shoe%d"%(sd+1)); ms_.materials.append(M["boot"])
            q=so_.modifiers.new("r","REMESH"); q.mode="VOXEL"; q.voxel_size=.007; q.use_smooth_shade=True; q=so_.modifiers.new("sm","SMOOTH"); q.factor=.7; q.iterations=9
    if nm in("Clothes","Body","Mask") or "@2" in nm:
        s=o.modifiers.new("s","SUBSURF"); s.levels=0; s.render_levels=2 if nm=="Mask" else 1
    if nm=="Clothes":
        cm=o.modifiers.new("col","COLLISION"); o.collision.thickness_outer=.012; o.collision.cloth_friction=8
    if nm=="Weapon": weapon=b
    if nm=="Mask": maskmesh=me; maskmid=b
# ------------------------------------------------ the cape, simulated
bones={k:np.array(v,np.float32) for k,v in info["bones"].items()}
def bonem(name,f):
    r=bones[name][f]; M_=np.eye(4); M_[:3,0],M_[:3,1],M_[:3,2],M_[:3,3]=r[0:3],r[3:6],r[6:9],r[9:12]; return M_
W,H=46,62; rest=np.zeros((H+1,W+1,3)); m0=bonem("spine_03",0); top=1.475
for i in range(W+1):
    a=(i/W-.5)*2                      # -1 right shoulder .. 1 left shoulder, round the back
    th=a*2.05
    for j in range(H+1):
        v=j/H; flare=1+.75*v; rx,rz=.215*flare,.150*flare+.02
        rest[j,i]=(math.sin(th)*rx*(1+.03*math.sin(a*19)*v), top-.045*abs(math.sin(th))-1.36*v, -math.cos(th)*rz-.015+.02*math.cos(a*23)*v)
inv0=np.linalg.inv(m0); P=np.concatenate([rest.reshape(-1,3),np.ones(((H+1)*(W+1),1))],1)
arr=np.stack([(bonem("spine_03",f)@inv0@P.T).T[:,:3]+[0,0,root[f]] for f in range(N)])
b=bl(arr); fcs=[(j*(W+1)+i,j*(W+1)+i+1,(j+1)*(W+1)+i+1,(j+1)*(W+1)+i) for j in range(H) for i in range(W)]
me=bpy.data.meshes.new("Cape"); me.from_pydata(b[0].tolist(),[],fcs); cape=link(bpy.data.objects.new("Cape",me)); me.polygons.foreach_set("use_smooth",[True]*len(fcs)); cache(cape,b,"cape_goal")
vg=cape.vertex_groups.new(name="pin"); vg.add(list(range((W+1)*2)),1,"REPLACE"); vg.add([ (W+1)*2+i for i in range(W+1)],.5,"REPLACE")
cl=cape.modifiers.new("cloth","CLOTH"); cs=cl.settings; cs.vertex_group_mass="pin"; cs.quality=8; cs.mass=.35; cs.tension_stiffness=cs.compression_stiffness=25; cs.shear_stiffness=10; cs.bending_stiffness=.8; cs.air_damping=1.4; cs.pin_stiffness=1
cl.collision_settings.distance_min=.012; cl.collision_settings.collision_quality=3; cl.point_cache.frame_start=0; cl.point_cache.frame_end=N-1
bpy.ops.mesh.primitive_plane_add(size=40); floorc=bpy.context.object; floorc.modifiers.new("c","COLLISION"); floorc.collision.thickness_outer=.01; floorc.hide_render=True
w=bpy.data.objects.new("wind",None); link(w); bpy.context.view_layer.objects.active=w; w.select_set(True); bpy.ops.object.forcefield_toggle(); w.field.type="WIND"; w.location=(0,-6,1); w.rotation_euler=(math.radians(-82),0,0); w.field.noise=1.5
for t,s in ((-1.6,0),(0,120),(5.0,150),(6.0,420),(7.2,300),(10,160)): w.field.strength=s; w.field.keyframe_insert("strength",frame=F(t))
ss=cape.modifiers.new("s","SUBSURF"); ss.levels=0; ss.render_levels=1; so=cape.modifiers.new("t","SOLIDIFY"); so.thickness=.007; me.materials.append(M["cape"]); me.materials.append(M["gold"])
for j,pg in enumerate(me.polygons):
    if j//W>=H-2 and j//W<H-1: pg.material_index=1
# what goes with the chest: a standing collar, a gold clasp and its chain
def ride(name,verts,faces,mat_,bone="spine_03",smooth=True,edge=None):
    P_=np.concatenate([np.array(verts,float),np.ones((len(verts),1))],1); inv=np.linalg.inv(bonem(bone,0))
    ar=np.stack([(bonem(bone,f)@inv@P_.T).T[:,:3]+[0,0,root[f]] for f in range(N)]); bb=bl(ar); me_=bpy.data.meshes.new(name); me_.from_pydata(bb[0].tolist(),[],faces); o=link(bpy.data.objects.new(name,me_)); cache(o,bb,name)
    for x in mat_: me_.materials.append(x)
    me_.polygons.foreach_set("use_smooth",[smooth]*len(faces)); return o
nu,nv=40,7; vs=[]
for j in range(nv+1):
    v=j/nv
    for i in range(nu+1):
        th=(i/nu-.5)*2*2.62; fr=abs(i/nu-.5)*2; hgt=.155*(1-.55*fr**3); rr=.098+.030*v+.02*v*v
        vs.append((math.sin(th)*rr*1.02,1.425-.035*fr**2+hgt*v+.012*(1-v),-.055-math.cos(th)*rr*1.0+.012*fr*v))
fs_=[(j*(nu+1)+i,j*(nu+1)+i+1,(j+1)*(nu+1)+i+1,(j+1)*(nu+1)+i) for j in range(nv) for i in range(nu)]
col=ride("collar",vs,fs_,[M["cape"],M["gold"]]); 
for j,pg in enumerate(col.data.polygons): pg.material_index=1 if j//nu==nv-1 else 0
q=col.modifiers.new("t","SOLIDIFY"); q.thickness=.006; q=col.modifiers.new("s","SUBSURF"); q.levels=0; q.render_levels=1
def tube(pts,r,k=8):
    vs=[];fs=[]
    for i,p_ in enumerate(pts):
        d=Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(i-1,0)]); q=d.to_track_quat("Z","Y")
        for a in range(k): vs.append(tuple(Vector(p_)+q@Vector((r*math.cos(a/k*math.tau),r*math.sin(a/k*math.tau),0))))
    for i in range(len(pts)-1):
        for a in range(k): fs.append((i*k+a,i*k+(a+1)%k,(i+1)*k+(a+1)%k,(i+1)*k+a))
    return vs,fs
for side in(-1,1):
    vs=[];fs=[];kr,kt=20,6                               # a round boss on each side
    for i in range(kr+1):
        for j in range(kt+1): r_=.030*j/kt; vs.append((side*.115+r_*math.cos(i/kr*math.tau),1.385+r_*math.sin(i/kr*math.tau),.083-.10*abs(side*.115+r_*math.cos(i/kr*math.tau)-side*.09)+.012*math.sqrt(max(0,1-(j/kt)**2))+.004*math.cos(i/kr*math.tau*6)*(j/kt)))
    for i in range(kr):
        for j in range(kt): fs.append((i*(kt+1)+j,i*(kt+1)+j+1,(i+1)*(kt+1)+j+1,(i+1)*(kt+1)+j))
    ride("boss%d"%side,vs,fs,[M["gold"]])
for d_,z_ in((.050,.0),(.095,.006)):
    vs,fs=tube([(-.115+.23*i/24,1.385-d_*(1-((i/12)-1)**2),.088+.022*(1-((i/12)-1)**2)+z_) for i in range(25)],.0042); ride("chain%d"%int(d_*1000),vs,fs,[M["gold"]])
t0=time.time()
cp=D+"/cape_sim.npy"
if "--sim" in sys.argv or not os.path.exists(cp):
    ss.show_viewport=so.show_viewport=False; got=[]
    for f in range(N):
        sc.frame_set(f); e=cape.evaluated_get(bpy.context.evaluated_depsgraph_get()); v=np.empty(len(e.data.vertices)*3,np.float32); e.data.vertices.foreach_get("co",v); got.append(v.reshape(-1,3))
    np.save(cp,np.stack(got)); print("SIM %.1fs"%(time.time()-t0), "low",np.stack(got)[:,:,2].min(),"far",np.abs(np.stack(got)).max())
sim=np.load(cp); cape.modifiers.remove(cl); cape.modifiers["cache"].filepath=""; pc2(D+"/cape.pc2",sim); cape.modifiers["cache"].filepath=D+"/cape.pc2"
bpy.data.objects.remove(floorc); bpy.data.objects.remove(w)
exec(open(HERE+"/hall.py").read())
