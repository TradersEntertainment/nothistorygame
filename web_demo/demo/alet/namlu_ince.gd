extends SceneTree
## NAMLUYU YUVARLA: pişmiş namlu 16 köşelidir, yakından köşeli durur. Kenarları kutupsal eğriyle böler (köşe noktaları yerinde kalır, araya
## eğri üstünde yeni nokta girer); çatlak açılmaz çünkü karar yalnız kenarın iki ucuna bakar. Sonuç pismis/namlu_ince.res: {"ag", "golge", "kesit"}.
##   godot --headless --path <demo> -s alet/namlu_ince.gd        (namlu yeniden pişince bir kez)
## "kesit": bandın oturacağı yarıçap, [z, r] (o çevredeki en dış nokta; kulplar sayılmaz).

const ACI := 7.0        # bundan geniş yay ikiye bölünür (derece): ağza yakın, oyuncunun burnunun dibinde
const ACI_ARKA := 12.0  # ARKA_Z'den geride
const ARKA_Z := -1.2
const EN_AZ_R := 0.30   # eksene yakın yüzler (kuyruk dibi) düz bölünür, bölünmesi gerekmez

func _init() -> void:
	var n := (load("res://pismis/batarya.scn") as PackedScene).instantiate()
	var nm := n.get_node("Namlu")
	var r := Resource.new()
	for mi: MeshInstance3D in nm.find_children("*", "MeshInstance3D", false, false):
		var golge := String(mi.name).contains("golge")
		var a := _bol(mi.mesh.surface_get_arrays(0), Vector2(12.0, 12.0) if golge else Vector2(ACI, ACI_ARKA))
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mi.mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		r.set_meta("golge" if golge else "ag", m)
		print("NAMLU %s %d -> %d ucgen" % [mi.name, mi.mesh.surface_get_array_index_len(0) / 3, (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3])
		if not golge:
			r.set_meta("kesit", _kesit(a[0]))
	print("NAMLU kayit ", error_string(ResourceSaver.save(r, "res://pismis/namlu_ince.res", ResourceSaver.FLAG_COMPRESS)))
	n.free()
	quit()


static func _bolunur(p: Vector3, q: Vector3, sin2: Vector2) -> bool:
	var sinir := sin2.x if (p.z + q.z) * 0.5 < ARKA_Z else sin2.y
	var a := Vector2(p.x, p.y)
	var b := Vector2(q.x, q.y)
	if a.length() < EN_AZ_R or b.length() < EN_AZ_R:
		return false
	var g := absf(rad_to_deg(a.angle_to(b)))
	return g > sinir and g < 100.0


func _bol(a: Array, sinir: Vector2) -> Array:
	for tur in 4:
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var orta := {}      # kenar -> yeni köşe
		var yeni := PackedInt32Array()
		var ek: Array = []  # [i, j]
		for t in range(0, ix.size(), 3):
			var k := [ix[t], ix[t + 1], ix[t + 2]]
			var m := [-1, -1, -1]
			for e in 3:
				var i: int = k[e]
				var j: int = k[(e + 1) % 3]
				if _bolunur(v[i], v[j], sinir):
					var ad := Vector2i(mini(i, j), maxi(i, j))
					if not orta.has(ad):
						orta[ad] = v.size() + ek.size()
						ek.append(ad)
					m[e] = orta[ad]
			var say := int(m[0] >= 0) + int(m[1] >= 0) + int(m[2] >= 0)
			if say == 0:
				yeni.append_array([k[0], k[1], k[2]])
			elif say == 3:
				yeni.append_array([k[0], m[0], m[2], m[0], k[1], m[1], m[2], m[1], k[2], m[0], m[1], m[2]])
			elif say == 1:
				var e := 0 if m[0] >= 0 else 1 if m[1] >= 0 else 2
				yeni.append_array([k[e], m[e], k[(e + 2) % 3], m[e], k[(e + 1) % 3], k[(e + 2) % 3]])
			else:      # iki kenar: bölünmeyen kenar e
				var e := 0 if m[0] < 0 else 1 if m[1] < 0 else 2
				var p0: int = k[e]
				var p1: int = k[(e + 1) % 3]
				var p2: int = k[(e + 2) % 3]
				var m1: int = m[(e + 1) % 3]
				var m2: int = m[(e + 2) % 3]
				yeni.append_array([m1, p2, m2, p0, p1, m1, p0, m1, m2])
		if ek.is_empty():
			break
		a = _ekle(a, ek)
		a[Mesh.ARRAY_INDEX] = yeni
	return a


func _ekle(a: Array, ek: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: Variant = a[Mesh.ARRAY_NORMAL]
	var n0 := v.size()
	var don := PackedFloat32Array()
	for e: Vector2i in ek:
		var p := v[e.x]
		var q := v[e.y]
		var b := Vector2(p.x, p.y)
		var g := b.angle_to(Vector2(q.x, q.y))
		var r := (b.length() + Vector2(q.x, q.y).length()) * 0.5
		var y := b.normalized().rotated(g * 0.5) * r
		v.append(Vector3(y.x, y.y, (p.z + q.z) * 0.5))
		don.append(g)
	a[Mesh.ARRAY_VERTEX] = v
	if nr != null:
		var w: PackedVector3Array = nr
		for i in ek.size():
			var e: Vector2i = ek[i]
			w.append((w[e.x].rotated(Vector3.BACK, don[i] * 0.5) + w[e.y].rotated(Vector3.BACK, -don[i] * 0.5)).normalized())
		a[Mesh.ARRAY_NORMAL] = w
	for k in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if a[k] == null:
			continue
		var w: Variant = a[k]
		var kat := (w as PackedFloat32Array).size() / n0 if w is PackedFloat32Array else 1
		for e: Vector2i in ek:
			if w is PackedFloat32Array:
				for j in kat:
					w.append((w[e.x * kat + j] + w[e.y * kat + j]) * 0.5 if j < 3 else w[e.x * kat + j])
			else:
				w.append((w[e.x] + w[e.y]) * 0.5)
		a[k] = w
	return a


## Her z diliminde (±9 cm) en dış yarıçap; üst ortadaki kulplar (x≈0 değil, x=±0,4 y≥0,9) sayılmasın diye yalnız yan yüz ölçülür
func _kesit(v: PackedVector3Array) -> Array:
	var s: Array = []
	var z := -4.6
	while z < 0.0:
		var en := 0.0
		for p in v:
			if absf(p.z - z) < 0.09 and absf(p.y) < 0.55:
				en = maxf(en, Vector2(p.x, p.y).length())
		if en > 0.0:
			s.append(Vector2(z, en))
		z += 0.06
	return s
