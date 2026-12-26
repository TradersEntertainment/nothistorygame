extends Node
## Uzaktaki (MultiMesh) sur savunanları donuk durmasın: her biri kendi evresinde öne eğilip doğrulur (siperden
## aşağı bakıp dürter gibi) ve hafifçe yana kayar. Yalnız kameraya yakın (görünür) kümeler güncellenir; 10 Hz, kümeler
## ayrı karelerde (hepsi aynı kareye düşüyordu).

var _sets: Array = []      # [MultiMeshInstance3D, [temel dönüşümler], [evreler], son yazımdan beri (sn)]
var _t := 0.0


func add(mmi: MultiMeshInstance3D) -> void:
	var mm := mmi.multimesh
	var base: Array = []
	var ph: Array = []
	for i in mm.instance_count:
		base.append(mm.get_instance_transform(i))
		ph.append(randf() * TAU)
	mmi.set_meta("vary_base", base)      # KalabalikCanli asıl duruşu buradan okur
	_sets.append([mmi, base, ph, fposmod(_sets.size() * 0.0618, 0.1)])


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	# Kümesi silinen kayıt düşer: silinmiş düğümü türe çevirmek döngüyü kesiyor, sonraki kümeler donup kalıyordu
	for i in range(_sets.size() - 1, -1, -1):
		if not is_instance_valid(_sets[i][0]):
			_sets.remove_at(i)
	for s: Array in _sets:
		s[3] = float(s[3]) + delta
		if float(s[3]) < 0.1:
			continue
		s[3] = 0.0
		var mmi := s[0] as MultiMeshInstance3D
		if not mmi.is_visible_in_tree():
			continue
		# Uzaklık kümenin dünyadaki yerinden: ebeveynin dönüşü sayılmıyordu, 180° dönük dünyada (43o) yakındaki savunanlar donuktu
		if cam and cam.global_position.distance_to(mmi.global_transform * (s[1][0] as Transform3D).origin) > 140.0:
			continue
		# Uzak siluet, kutu ortası (başlangıç - pay)'dan yakınken hiç çizilmez
		var ilk := mmi.visibility_range_begin - mmi.visibility_range_begin_margin
		if cam and ilk > 1.0 and mmi.custom_aabb.has_volume() \
				and cam.global_position.distance_to(mmi.global_transform * mmi.custom_aabb.get_center()) < ilk - 1.0:
			continue
		var mm := mmi.multimesh
		var hid: Dictionary = mmi.get_meta("hidden", {})     # WallCrowd'un gerçek askere çevirdikleri (ya da vurulanlar)
		var canli: Dictionary = mmi.get_meta("vary_busy", {})     # KalabalikCanli'nin canlı çizdiği kopyalar
		for i in mm.instance_count:
			if hid.has(i) or canli.has(i):
				continue
			var b: Transform3D = s[1][i]
			var e: float = _t * 1.7 + float(s[2][i])
			# Dürtüş: öne eğilme (0–0,35 rad), kısa kısa; yana küçük kayma
			var lean := maxf(0.0, sin(e)) * 0.35 * (0.5 + 0.5 * sin(e * 3.1))
			var xf := b
			xf.basis = b.basis * Basis(Vector3.RIGHT, lean)
			xf.origin = b.origin + b.basis.x * sin(e * 0.37) * 0.25
			mm.set_instance_transform(i, xf)
