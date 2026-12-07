extends Node3D
## G32 DÜZELTME 21: çalışma anında kurulan Edirne sarayında eş düzlem / örtüşen yüzey denetimi. tests/zfight_check.gd
## sahne dosyalarını tarar, sarayı görmez: burada EdirnePalace.new() ağaca eklenir, görünen her MeshInstance3D'nin
## üçgenleri saray yerelinde toplanır. Aynı yöne bakan (normaller ±%1), aynı düzlemde (±2 mm) iki AYRI görünür yüzeyin
## üçgenleri iz düşümde örtüşüyorsa hata (titreşen yüzey). Küçük üçgenler (< 25 cm²) atlanır (modellerin iç ayrıntısı).
## Zemin altına bakan taban yüzleri (y ≤ 2 cm) atlanır. Çıktı: "ZFIGHT32 <a> <b> düzlem=... alan=..." satırları ve "ZFIGHT32 SONUC hata=N". Koşu:
##   godot --headless --path . res://tests/_edirne32/zfight.tscn

const TOL := 0.002
const MIN_ALAN := 0.0025

var _ucgen: Array = []      # [düğüm adı, n (Vector3), d (float), a, b, c (Vector3)]


func _ready() -> void:
	var p := EdirnePalace.new()
	add_child(p)
	await get_tree().process_frame
	_topla(p, p)
	print("ZFIGHT32 ucgen=%d" % _ucgen.size())
	# düzlem kovaları: normal (yuvarlanmış) + uzaklık (4 mm)
	var kova := {}
	for i in _ucgen.size():
		var t: Array = _ucgen[i]
		var n: Vector3 = t[1]
		var key := "%d,%d,%d|%d" % [roundi(n.x * 50), roundi(n.y * 50), roundi(n.z * 50), floori(float(t[2]) / 0.004)]
		if not kova.has(key):
			kova[key] = []
		(kova[key] as Array).append(i)
	var hata := {}
	for key: String in kova:
		var parts := key.split("|")
		var dk := int(parts[1])
		var ids: Array = kova[key].duplicate()
		var komsu := "%s|%d" % [parts[0], dk + 1]
		if kova.has(komsu):
			ids.append_array(kova[komsu])
		for ii in ids.size():
			for jj in range(ii + 1, ids.size()):
				var A: Array = _ucgen[ids[ii]]
				var B: Array = _ucgen[ids[jj]]
				if A[0] == B[0]:
					continue
				if (A[1] as Vector3).dot(B[1]) < 0.99 or absf(float(A[2]) - float(B[2])) > 0.05:
					continue
				# B'nin köşeleri A'nın düzlemine ±TOL içinde mi (eğik yüzlerde orijin uzaklığı yanıltır)
				var nA: Vector3 = A[1]
				var uz := 0.0
				for q: Vector3 in [B[3], B[4], B[5]]:
					uz = maxf(uz, absf(nA.dot(q - (A[3] as Vector3))))
				if uz > TOL:
					continue
				var ov := _ortusme(A, B)
				if ov > 0.0005:
					var hk := "%s <> %s" % [A[0], B[0]] if String(A[0]) < String(B[0]) else "%s <> %s" % [B[0], A[0]]
					if not hata.has(hk):
						hata[hk] = [A[1], A[2], 0.0]
					hata[hk][2] += ov
	for hk: String in hata:
		print("ZFIGHT32 %s normal=%s d=%.3f alan=%.4f" % [hk, hata[hk][0], hata[hk][1], hata[hk][2]])
	print("ZFIGHT32 SONUC hata=%d" % hata.size())
	get_tree().quit()


func _topla(kok: Node3D, n: Node) -> void:
	for c in n.get_children():
		_topla(kok, c)
	if not (n is MeshInstance3D) or not (n as MeshInstance3D).is_visible_in_tree():
		return
	var mi := n as MeshInstance3D
	if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return       # yalnız gölge atan (görünmeyen) ağ
	var mat := mi.material_override
	if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
		return       # saydam su ve damlalar
	var xf := kok.global_transform.affine_inverse() * mi.global_transform
	var ad := "%s#%d" % [str(kok.get_path_to(mi)).right(60), mi.get_instance_id() % 100000]
	for s in mi.mesh.get_surface_count():
		if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var cnt := idx.size() if idx.size() > 0 else v.size()
		for k in range(0, cnt - 2, 3):
			var a := xf * v[idx[k] if idx.size() > 0 else k]
			var b := xf * v[idx[k + 1] if idx.size() > 0 else k + 1]
			var c2 := xf * v[idx[k + 2] if idx.size() > 0 else k + 2]
			var cr := (c2 - a).cross(b - a)      # Godot'da ön yüz saat yönünde: görünen normal
			var alan := cr.length() * 0.5
			if alan < MIN_ALAN:
				continue
			var nn := cr.normalized()
			# zeminin altına bakan taban yüzleri (y ≤ 2 cm, aşağı bakan) görünmez: atlanır
			if nn.y < -0.9 and maxf(a.y, maxf(b.y, c2.y)) <= 0.02:
				continue
			_ucgen.append([ad, nn, nn.dot(a), a, b, c2])


## İki eş düzlem üçgenin iz düşümde örtüşme alanı (yaklaşık: ortak kutu alanı × iki üçgenin kutu doluluğu)
func _ortusme(A: Array, B: Array) -> float:
	var n: Vector3 = A[1]
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := n.cross(u)
	var pa := [Vector2((A[3] as Vector3).dot(u), (A[3] as Vector3).dot(w)), Vector2((A[4] as Vector3).dot(u), (A[4] as Vector3).dot(w)), Vector2((A[5] as Vector3).dot(u), (A[5] as Vector3).dot(w))]
	var pb := [Vector2((B[3] as Vector3).dot(u), (B[3] as Vector3).dot(w)), Vector2((B[4] as Vector3).dot(u), (B[4] as Vector3).dot(w)), Vector2((B[5] as Vector3).dot(u), (B[5] as Vector3).dot(w))]
	# gerçek kesişim: Sutherland–Hodgman (A'yı B'ye kırp)
	var poly: Array = pa.duplicate()
	var sb := _isaret(pb)
	for i in 3:
		var e0: Vector2 = pb[i]
		var e1: Vector2 = pb[(i + 1) % 3]
		var yeni: Array = []
		for j in poly.size():
			var p0: Vector2 = poly[j]
			var p1: Vector2 = poly[(j + 1) % poly.size()]
			var i0 := sb * (e1 - e0).cross(p0 - e0) >= 0.0
			var i1 := sb * (e1 - e0).cross(p1 - e0) >= 0.0
			if i0:
				yeni.append(p0)
			if i0 != i1:
				var d0 := (e1 - e0).cross(p0 - e0)
				var d1 := (e1 - e0).cross(p1 - e0)
				yeni.append(p0.lerp(p1, d0 / (d0 - d1)))
		poly = yeni
		if poly.size() < 3:
			return 0.0
	var ar := 0.0
	for j in poly.size():
		ar += (poly[j] as Vector2).cross(poly[(j + 1) % poly.size()])
	return absf(ar) * 0.5


func _isaret(p: Array) -> float:
	return 1.0 if ((p[1] as Vector2) - (p[0] as Vector2)).cross((p[2] as Vector2) - (p[0] as Vector2)) >= 0.0 else -1.0
