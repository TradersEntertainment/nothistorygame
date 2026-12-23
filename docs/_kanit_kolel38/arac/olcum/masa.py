import sys; sys.path.insert(0,'/root/is/p/masa/tools/hareket37')
import masaustu_cekim as m
import os
c='/tmp/claude-0/s/752809200498/scratchpad/dizi/masa'; os.makedirs(c,exist_ok=True)
for b in m.LISTE:
    if b[0]=='12:nihat': m.cek('/root/is/godot/godot', c, *b)
