extends SceneTree
## HAVADAKİNİ YERE OTURT: pişmiş .scn'deki parçaları (köşe komşuluğuyla ayrılan) aşağı indirir; ağın biçimi, dokusu, sırası değişmez, yalnız köşe yükseklikleri.
##   godot --path <demo> --rendering-driver opengl3 --position -6000,-1430 -s res://alet/oturt.gd -- <girdi.scn> <çıktı.scn> in=0.03 taban=-3.545 disi=9,128.6,4.7,7.5 [gom=0.03]
## in: ne kadar · taban: parçanın oturması düşünülen yükseklik (gom için) · disi: x,z,yarı en,yarı boy; ortası bu kutuda olan parça yerinde kalır (döşeme ve üstündekiler)
## gom: tabanı "taban"da olan küre biçimli parça (taş gülle) bu kadar daha iner: yumuşak toprağa gömülür
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var ay := {}
	for s in a.slice(2):
		ay[s.get_slice("=", 0)] = s.get_slice("=", 1).split_floats(",")
	var ine: float = ay["in"][0]
	var tb: float = ay["taban"][0]
	var ds: PackedFloat64Array = ay["disi"]
	var gom: float = ay["gom"][0] if ay.has("gom") else 0.0
	var kok: Node = (load(a[0]) as PackedScene).instantiate()
	for mi: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() != kok or mi.name.contains("zemin"):
			continue
		var m := mi.mesh as ArrayMesh
		var yz: Array = m.get("_surfaces")
		for i in yz.size():
			var d: Array = m.surface_get_arrays(i)
			var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
			var p := _parcala(v, d[Mesh.ARRAY_INDEX])
			var kut := {}
			for j in v.size():
				kut[p[j]] = (kut[p[j]] as AABB).expand(v[j]) if kut.has(p[j]) else AABB(v[j], Vector3.ZERO)
			var kac := {}
			var say := 0
			var kure := 0
			for q: int in kut:
				var b: AABB = kut[q]
				var o := b.get_center()
				kac[q] = 0.0
				if absf(o.x - ds[0]) < ds[2] and absf(o.z - ds[1]) < ds[3]:
					continue
				kac[q] = ine
				say += 1
				if gom > 0.0 and absf(b.position.y - tb) < 0.01 and b.size.y > 0.45 and b.size.y < 0.9 and maxf(b.size.x, b.size.z) / minf(b.size.x, b.size.z) < 1.06 and absf(b.size.x / b.size.y - 1.0) < 0.06:
					kac[q] = ine + gom
					kure += 1
			var s: Dictionary = yz[i]
			var bay: PackedByteArray = s["vertex_data"]
			var sik := int(s["format"]) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES != 0
			var kutu: AABB = s["aabb"]
			var n := v.size()
			if sik:      # 16 bitlik köşe: kutuya göre; kutunun altı iniyor ki indirilen de sığsın
				var yeni := AABB(kutu.position - Vector3(0, ine + gom, 0), kutu.size + Vector3(0, ine + gom, 0))
				for j in n:
					var y := float(bay.decode_u16(j * 8 + 2)) / 65535.0 * kutu.size.y + kutu.position.y - float(kac[p[j]])
					bay.encode_u16(j * 8 + 2, clampi(roundi((y - yeni.position.y) / yeni.size.y * 65535.0), 0, 65535))
				s["aabb"] = yeni
			else:
				for j in n:
					bay.encode_float(j * 12 + 4, bay.decode_float(j * 12 + 4) - float(kac[p[j]]))
				s["aabb"] = AABB(kutu.position - Vector3(0, ine + gom, 0), kutu.size + Vector3(0, ine + gom, 0))
			s["vertex_data"] = bay
			yz[i] = s
			print("OTURT %s/%d parca=%d inen=%d kure=%d sik=%s" % [mi.name, i, kut.size(), say, kure, sik])
		m.set("_surfaces", yz)
	var ps := PackedScene.new()
	_sahip(kok, kok)
	ps.pack(kok)
	print("OTURT KAYIT ", ResourceSaver.save(ps, a[1], ResourceSaver.FLAG_COMPRESS))
	quit()


static func _sahip(n: Node, k: Node) -> void:
	for c in n.get_children():
		c.owner = k
		_sahip(c, k)


## Köşe başına parça numarası (aynı yerdeki köşeler tek sayılır)
static func _parcala(v: PackedVector3Array, ix: PackedInt32Array) -> PackedInt32Array:
	var ust := {}
	var ata := PackedInt32Array()
	ata.resize(v.size())
	for j in v.size():
		var k := Vector3i((v[j] * 500.0).round())
		if not ust.has(k):
			ust[k] = j
		ata[j] = ust[k]
	for j in range(0, ix.size(), 3):
		for l in [1, 2]:
			var p := ix[j]
			while ata[p] != p:
				ata[p] = ata[ata[p]]
				p = ata[p]
			var q := ix[j + l]
			while ata[q] != q:
				ata[q] = ata[ata[q]]
				q = ata[q]
			if p != q:
				ata[q] = p
	for j in v.size():
		var p := j
		while ata[p] != p:
			p = ata[p]
		ata[j] = p
	return ata
