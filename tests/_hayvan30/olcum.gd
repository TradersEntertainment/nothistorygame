extends SceneTree
## G30 Faz 0: 13 hayvan modelinin ölçümü (başsız). Kullanım:
##   godot --headless --path . -s res://tests/_hayvan30/olcum.gd
## Her model: bağ pozu kutusu, baş yönü (+Z/−Z), kemik zincirleri, ayak kemikleri, yürüme animasyonu uzunluğu,
## duruş evresinde ayağın gövdeye göre kayma hızı (model birimi/sn: ayak kaymasız yürüyüş hızı), cidago yüksekliği
## (ön bacak üstündeki sırt), dört ayak yerde karesi. Çıktı: HAYVANOLC satırları (JSON).

const ADLAR := ["at_sipahi", "at_sultan", "at_yuk", "deve", "esek", "katir", "keci", "kedi", "kopek", "koyun", "manda", "okuz", "tavuk"]


func _init() -> void:
	for ad: String in ADLAR:
		_olc(ad)
	quit(0)


func _olc(ad: String) -> void:
	var ps := load("res://assets/models/g/hayvan/%s.glb" % ad) as PackedScene
	if ps == null:
		print("HAYVANOLC %s yuklenemedi" % ad)
		return
	var root := ps.instantiate() as Node3D
	get_root().add_child(root)
	var skel: Skeleton3D = root.find_children("*", "Skeleton3D", true, false).front() if not root.find_children("*", "Skeleton3D", true, false).is_empty() else null
	var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false).front() if not root.find_children("*", "AnimationPlayer", true, false).is_empty() else null
	var mis := root.find_children("*", "MeshInstance3D", true, false)
	var out := {"ad": ad, "agac": _agac(root, 0)}
	# bağ pozu köşeleri (kök uzayında)
	var ab := AABB()
	var ilk := true
	for m in mis:
		var mi := m as MeshInstance3D
		var xf := root.global_transform.affine_inverse() * mi.global_transform
		var a := xf * mi.mesh.get_aabb()
		ab = a if ilk else ab.merge(a)
		ilk = false
	out["kutu"] = [ab.position, ab.end]
	if skel == null:
		print("HAYVANOLC " + JSON.stringify(out))
		root.queue_free()
		return
	var kem: Array = []
	for i in skel.get_bone_count():
		kem.append([skel.get_bone_name(i), skel.get_bone_parent(i), skel.get_bone_global_rest(i).origin])
	out["kemik_n"] = skel.get_bone_count()
	out["skel_xf"] = str(root.global_transform.affine_inverse() * skel.global_transform)
	# zincirler
	var zin := {}
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		var k := n.trim_prefix("tripo::")
		var z := k.rstrip("0123456789").trim_suffix("_")
		if not zin.has(z):
			zin[z] = []
		(zin[z] as Array).append(i)
	var zs := {}
	for z: String in zin:
		var ilk_b: int = zin[z][0]
		var son_b: int = zin[z][-1]
		zs[z] = {"n": (zin[z] as Array).size(), "ilk": _v(skel.get_bone_global_rest(ilk_b).origin), "son": _v(skel.get_bone_global_rest(son_b).origin)}
	out["zincir"] = zs
	if ap:
		var al := ap.get_animation_list()
		out["anim"] = al
		var an := ap.get_animation(al[0]) if al.size() > 0 else null
		if an:
			out["anim_uzunluk"] = an.length
			out["anim_iz"] = an.get_track_count()
			out["anim_dongu"] = an.loop_mode
			# ayak uçları: Limb zincirlerinin son kemiği
			var ayaklar := {}
			for z: String in zin:
				if z.contains("Limb"):
					ayaklar[z] = zin[z][-1]
			var N := 60
			var iz := {}
			var kok := {}
			for f in N + 1:
				var t := an.length * f / N
				ap.play(al[0])
				ap.seek(t, true)
				ap.advance(0.0)
				skel.force_update_all_bone_transforms() if skel.has_method("force_update_all_bone_transforms") else null
				for z: String in ayaklar:
					if not iz.has(z):
						iz[z] = []
					(iz[z] as Array).append(skel.get_bone_global_pose(ayaklar[z]).origin)
				if not kok.has("r"):
					kok["r"] = []
				(kok["r"] as Array).append(skel.get_bone_global_pose(0).origin)
			var ay := {}
			for z: String in iz:
				var pts: Array = iz[z]
				var miny := INF
				var maxy := -INF
				var minz := INF
				var maxz := -INF
				for p: Vector3 in pts:
					miny = minf(miny, p.y)
					maxy = maxf(maxy, p.y)
					minz = minf(minz, p.z)
					maxz = maxf(maxz, p.z)
				# duruş: y en alçağın %15'i içinde; hız = dz/dt ortalaması (yalnız ardışık duruş karelerinde)
				var lim := miny + (maxy - miny) * 0.15
				var dz := 0.0
				var dt := 0.0
				for i in N:
					var a: Vector3 = pts[i]
					var b: Vector3 = pts[i + 1]
					if a.y <= lim and b.y <= lim:
						dz += b.z - a.z
						dt += an.length / N
				ay[z] = {"y": [snappedf(miny, 0.001), snappedf(maxy, 0.001)], "z": [snappedf(minz, 0.001), snappedf(maxz, 0.001)],
					"durus_hiz": snappedf(dz / dt, 0.0001) if dt > 0.0 else 0.0, "durus_pay": snappedf(dt / an.length, 0.01)}
			out["ayak"] = ay
			var kr: Array = kok["r"]
			out["kok_hareket"] = [_v(kr[0]), _v(kr[N / 2]), _v(kr[N])]
	# dinlenme pozu ağ dışı: cidago (ön bacak üstünde sırt)
	print("HAYVANOLC " + JSON.stringify(out))
	root.queue_free()


func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]


func _agac(n: Node, d: int) -> String:
	if d > 4:
		return ""
	var s := "%s(%s)" % [n.name, n.get_class()]
	var c := []
	for k in n.get_children():
		c.append(_agac(k, d + 1))
	if not c.is_empty():
		s += "[" + ",".join(c) + "]"
	return s
