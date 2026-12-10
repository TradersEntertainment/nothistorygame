extends Node3D
## 0.99.144 tanı: bilek çevresindeki deri ağırlıkları (konuşma jestinde manşet elin altında ayrı sarkıyor). Kol başına ön kol
## ekseni boyunca bantlar (bilekten dirseğe doğru −, ele doğru +; birim ön kol boyu); her bantta kemik başına ağırlık toplamı.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 640x360 res://tests/_karakter/bilek_agirlik.tscn -- [kim=nihat]

const KISILER := {
	"nihat": [{"coat": Color("6a6a6a"), "pants": Color("4a4a4a"), "hat": "fedora", "face": "nihat", "mustache": true,
		"skin": Color("e0b08a")}, "SPK_NIHAT"],
	"ic_oglani": [{"coat": Color("efe0b8"), "pants": Color("8a1c24"), "hat": "bork", "skin": Color("e6b88a"),
		"hair": Color("2a1e14")}, ""],
	"fatih": [{"coat": Color("2a6a3a"), "hat": "turban"}, "SPK_FATIH"],
}


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	for ad in _arg("kim", "nihat").split(","):
		var k: Array = KISILER[ad]
		var s := Person.new(k[0])
		if k[1] != "":
			s.set_meta("spk", k[1])
		add_child(s)
		for i in 6:
			await get_tree().process_frame
		var g = s.get_node_or_null("GDeri")
		if g == null or not g.giyili():
			print("BILEKAGIRLIK kisi=%s model=YOK" % ad)
			continue
		_olc(ad, g)
		s.queue_free()
	get_tree().quit()


## Thumb1'e bağlı köşeler: başparmak tarak kemiği boyunca yeri (s: 0 kök, 1 Thumb2), ön kol boyunca yeri (t) ve ağırlık;
## s × t ızgarasında köşe sayısı ve ortalama Thumb1 ağırlığı
func _basparmak(ad: String, g, z: Dictionary) -> void:
	var sk: Skeleton3D = g.skel
	var kem: Array = z["kem"]
	var y := sk.get_bone_name(kem[2]).substr(0, 2)
	var t1 := sk.find_bone(y + "Thumb1")
	var t2 := sk.find_bone(y + "Thumb2")
	if t1 < 0 or t2 < 0:
		return
	var dir := sk.get_bone_global_rest(kem[1]).origin
	var bil := sk.get_bone_global_rest(kem[2]).origin
	var L := dir.distance_to(bil)
	var f := (bil - dir) / L
	var a := sk.get_bone_global_rest(t1).origin
	var bt := sk.get_bone_global_rest(t2).origin
	var lt := a.distance_to(bt)
	var dt := (bt - a) / lt
	print("BASPARMAK kisi=%s yan=%s t1_kok_t=%.2f t1_boy/L=%.2f t1_ekseni·onkol=%.2f" % [ad, z["yan"], (a - bil).dot(f) / L, lt / L, dt.dot(f)])
	var izg := {}
	for c in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var skin := mi.skin
		var bb := PackedInt32Array()
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(skin.get_bind_name(b))
			bb.append(bi)
		var m := Transform3D.IDENTITY
		for b in skin.get_bind_count():
			if bb[b] >= 0:
				m = sk.get_bone_global_rest(bb[b]) * skin.get_bind_pose(b)
				break
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			for k in v.size():
				var w1 := 0.0
				for j in bpv:
					if bb[bo[k * bpv + j]] == t1:
						w1 += we[k * bpv + j]
				if w1 <= 0.0:
					continue
				var p := m * v[k]
				var s := (p - a).dot(dt) / lt
				var t := (p - bil).dot(f) / L
				var key := Vector2i(int(floor(s / 0.25)), int(floor(t / 0.05)))
				var e: Array = izg.get(key, [0, 0.0])
				izg[key] = [e[0] + 1, e[1] + w1]
	var keys := izg.keys()
	keys.sort()
	for kk: Vector2i in keys:
		var e: Array = izg[kk]
		print("BASPARMAK kisi=%s yan=%s s=[%.2f,%.2f) t=[%.2f,%.2f) n=%d ort_w=%.2f" % [ad, z["yan"], kk.x * 0.25, kk.x * 0.25 + 0.25,
			kk.y * 0.05, kk.y * 0.05 + 0.05, e[0], e[1] / e[0]])


func _olc(ad: String, g) -> void:
	var sk: Skeleton3D = g.skel
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol":
			continue
		var kem: Array = z["kem"]
		var dir := sk.get_bone_global_rest(kem[1]).origin
		var bil := sk.get_bone_global_rest(kem[2]).origin
		var L := dir.distance_to(bil)
		var f := (bil - dir) / L
		var bant := {}     # bant -> {kemik adı: ağırlık}
		var say := {}
		for c in g.model.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null or mi.skin == null:
				continue
			var skin := mi.skin
			var bb := PackedInt32Array()
			for b in skin.get_bind_count():
				var bi := skin.get_bind_bone(b)
				if bi < 0:
					bi = sk.find_bone(skin.get_bind_name(b))
				bb.append(bi)
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
					continue
				var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
				var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
				var bpv := bo.size() / maxi(v.size(), 1)
				if bpv == 0:
					continue
				for k in v.size():
					var enb := 0
					for j in bpv:
						if we[k * bpv + j] > we[k * bpv + enb]:
							enb = j
					var b0 := bo[k * bpv + enb]
					var bi0 := bb[b0]
					if bi0 < 0:
						continue
					var p: Vector3 = sk.get_bone_global_rest(bi0) * (skin.get_bind_pose(b0) * v[k])
					var t := (p - bil).dot(f) / L
					if t < -0.45 or t > 0.25:
						continue
					var rad := ((p - bil) - f * (p - bil).dot(f)).length() / L
					if rad > 0.4:
						continue
					var bk := int(floor(t / 0.05))
					if not bant.has(bk):
						bant[bk] = {}
						say[bk] = 0
					say[bk] += 1
					var d: Dictionary = bant[bk]
					for j in bpv:
						var w := we[k * bpv + j]
						if w <= 0.0:
							continue
						var bi := bb[bo[k * bpv + j]]
						var bn := sk.get_bone_name(bi) if bi >= 0 else "?"
						d[bn] = float(d.get(bn, 0.0)) + w
		_basparmak(ad, g, z)
		var keys := bant.keys()
		keys.sort()
		for bk in keys:
			var d: Dictionary = bant[bk]
			var top := d.keys()
			top.sort_custom(func(a, b): return d[a] > d[b])
			var s := ""
			for n in top:
				s += " %s=%.0f%%" % [n, 100.0 * float(d[n]) / float(say[bk])]
			print("BILEKAGIRLIK kisi=%s model=%s yan=%s t=[%.2f,%.2f) n=%d%s" % [ad, g.ad, z["yan"], bk * 0.05, bk * 0.05 + 0.05, say[bk], s])
