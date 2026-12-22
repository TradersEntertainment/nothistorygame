# malz_bak.py <malz2 işlevi> <x> <z> <genişlik m> [en px] : malzemenin rengine tepeden dik bakış (ışıksız, hızlı) → /root/is/k0/malz.png
import sys; sys.path.insert(0,'/root/is/blender/garaj')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *; import malz2 as y2
AD,X,Z_,G = sys.argv[1],float(sys.argv[2]),float(sys.argv[3]),float(sys.argv[4]); EN = int(sys.argv[5]) if len(sys.argv) > 5 else 900
grup("t"); o = kutu((8,0.2,6.3),(0,-0.1,0.15),getattr(y2,AD)(),pah=0); nt = o.material_slots[0].material.node_tree; nt.links.new(nt.nodes["P_renk"].outputs[0],nt.nodes["CIKIS"].inputs[0])
sc = bpy.context.scene; c = bpy.data.cameras.new("k"); c.type = 'ORTHO'; c.ortho_scale = G; k = bpy.data.objects.new("k",c); sc.collection.objects.link(k); k.location = C4 @ Vector((X,2,Z_)); sc.camera = k
sc.render.engine = 'CYCLES'; sc.cycles.samples = 3; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = EN; sc.render.resolution_y = EN*2//3; sc.render.filepath = '/root/is/k0/malz.png'; bpy.ops.render.render(write_still=True)
