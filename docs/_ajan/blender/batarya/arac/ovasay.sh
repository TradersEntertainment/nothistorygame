#!/bin/bash
# ova ekinin üçgen/çizim sayımı (kit geçici damgalanır, sonra geri konur)
cd /home/user/nothistorygame; K=scripts/world/ist/batarya_kit.gd; cp $K /root/is/kit_yedek.gd
python3 - <<'E'
p='scripts/world/ist/batarya_kit.gd'; s=open(p).read()
a='''static func ova_ortu(ebeveyn: Node3D, m: Vector3, yuk: Callable, siper := false) -> void:
'''
assert s.count(a)==1
s=s.replace(a,a+"	var say0 := ebeveyn.get_child_count()\n")
b='''	if siper:
		ova_siper(ebeveyn, m, yuk)

'''
assert s.count(b)==1
s=s.replace(b,b.rstrip('\n')+'''
	for i_ in range(say0, ebeveyn.get_child_count()):
		var g_ := ebeveyn.get_child(i_)
		var me: Mesh = (g_ as MeshInstance3D).mesh if g_ is MeshInstance3D else (g_ as MultiMeshInstance3D).multimesh.mesh if g_ is MultiMeshInstance3D else null
		if me == null: continue
		var ad_ := (g_ as MultiMeshInstance3D).multimesh.instance_count if g_ is MultiMeshInstance3D else 1
		var ar := me.surface_get_arrays(0)
		var uc := ((ar[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if ar[Mesh.ARRAY_INDEX] != null else (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		print("OVASAY ", (g_ as Node).name, " ornek=", ad_, " ag=", uc, " toplam=", uc * ad_)

''',1)
open(p,'w').write(s)
E
timeout 95 /root/araclar/Godot_v4.4.1-stable_linux.x86_64 --headless --max-fps 20 --path . -- --chapter=20o --autotest 2>&1 | grep -a "OVASAY\|Parse Error\|SCRIPT ERROR" | cut -c1-200 | tee /root/is/ovasay.txt | head -30
cp /root/is/kit_yedek.gd $K; awk -F'toplam=' '/OVASAY/{t+=$2;n++}END{print "TOPLAM",t,"cizim",n}' /root/is/ovasay.txt
