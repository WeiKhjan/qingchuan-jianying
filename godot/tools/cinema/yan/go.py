"""Renders frames of the film: go.py --frames 40,41,... --spp 12 --res 960x408 --out full --keep"""
import bpy,sys,time,os
D=os.environ["YAN"]
bpy.ops.wm.open_mainfile(filepath=D+"/yan.blend"); sc=bpy.context.scene; r=sc.render; c=sc.cycles
def arg(k,d): return sys.argv[sys.argv.index(k)+1] if k in sys.argv else d
c.samples=int(arg("--spp","24")); W_,H_=map(int,arg("--res","640x272").split("x")); r.resolution_x,r.resolution_y=W_,H_; r.image_settings.file_format="PNG"
if "--threads" in sys.argv: r.threads_mode="FIXED"; r.threads=int(arg("--threads","4"))
CUTS=(99,161,209)   # first frame of each new shot: its shutter opens after the cut, or the last shot shows through
print("SETUP done")
for f in [int(x) for x in arg("--frames","").split(",") if x]:
    p=D+"/"+arg("--out","prev")+"/f%03d.png"%f
    if os.path.exists(p) and "--keep" in sys.argv: continue
    r.motion_blur_position="START" if f in CUTS else "CENTER"; sc.frame_set(f); r.filepath=p; t=time.time(); bpy.ops.render.render(write_still=True); print("FRAME",f,"%.1fs"%(time.time()-t),flush=True)
