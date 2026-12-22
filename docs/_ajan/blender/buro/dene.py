import sys; sys.path.insert(0,'/root/is/blender/buro')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import ofis
from kit import *
ofis.hepsi(); print({k:(len(v),sum(len(o.data.polygons) for o in v)) for k,v in GRUP.items()})
