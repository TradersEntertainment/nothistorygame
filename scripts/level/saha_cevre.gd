extends Node3D
## SAHA ÇEVRESİ: bir kum havuzu belgesindeki çevreyi (ağaç, çit, ekin, yapı, ordu, ateş) kendi zemini olan bir sahneye tek satırla kurar.
##   const Cevre := preload("res://scripts/level/saha_cevre.gd")
##   var c := Cevre.kur(self, "res://scripts/kum/bolum/waterloo_cevre.json", func(x: float, z: float) -> float: return camur._y(x, z))
## Aynı modelden TOPLU ve üstü varsa tek çizimde toplanır (model, malzeme ve boy aynı); gerisini kum havuzunun kendi yükleyicisi kurar.
## Belge araçla üretilir: C:/oyun/arac/donem1815/saha_yerlesim.py; kum havuzunda da açılıp düzenlenebilir.

const Belge := preload("res://scripts/kum/belge.gd")
const Yukleyici := preload("res://scripts/kum/yukleyici.gd")
const TOPLU := 4
const GOLGE_UZAK := 60.0      # bundan uzaktaki toplu bitki gölge düşürmez (güneşin gölge menzili 45 m)

var saha: Node3D
var toplu := 0


static func kur(host: Node3D, yol: String, yer_y: Callable) -> Node3D:
	var n: Node3D = (load("res://scripts/level/saha_cevre.gd") as GDScript).new()
	n.name = "Cevre"
	host.add_child(n)
	n._kur(Belge.oku(yol), yer_y)
	return n


func _kur(belge: KumBelge, yer_y: Callable) -> void:
	var say := {}
	for v: Dictionary in belge.varliklar:
		say[v["kayit"]] = int(say.get(v["kayit"], 0)) + 1
	var tek: Array = []
	var gruplar := {}      # kayit -> [yakın dönüşümler, uzak dönüşümler]
	for v: Dictionary in belge.varliklar:
		var k := String(v["kayit"])
		var p: Vector3 = v["konum"]
		var y: float = yer_y.call(p.x, p.z) + p.y
		if say[k] >= TOPLU and (k.begins_with("es_") or k.begins_with("gm_")):
			var g: Array = gruplar.get_or_add(k, [[], []])
			g[1 if Vector2(p.x, p.z).length() > GOLGE_UZAK else 0].append(
				Transform3D(Basis(Vector3.UP, deg_to_rad(float(v["yaw"]))).scaled(Vector3.ONE * float(v["olcek"])), Vector3(p.x, y, p.z)))
		else:
			tek.append(v)
	for k: String in gruplar:
		_topla(k, gruplar[k])
	belge.varliklar.assign(tek)
	saha = Yukleyici.new()
	saha.name = "Saha"
	add_child(saha)
	saha.kur(belge)
	for v: Dictionary in tek:
		var d: Node3D = saha.varlik_adli(String(v.get("ad", "")))
		if d:
			var p: Vector3 = v["konum"]
			d.position.y = float(yer_y.call(p.x, p.z)) + p.y


func _topla(kayit: String, iki: Array) -> void:
	var ornek: Node3D = KumKatalog.kur(self, kayit, {}, 1, 1.0)
	if ornek == null:
		push_error("SAHA kayit yok: " + kayit)
		return
	for m: MeshInstance3D in ornek.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.visible:
			continue
		var ic := ornek.global_transform.affine_inverse() * m.global_transform
		for u in 2:
			var L: Array = iki[u]
			if L.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = m.mesh
			mm.instance_count = L.size()
			for i in L.size():
				mm.set_instance_transform(i, (L[i] as Transform3D) * ic)
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.material_override = m.material_override if m.material_override else m.get_active_material(0) if m.mesh.get_surface_count() == 1 else null
			n.material_overlay = m.material_overlay
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if u == 1 else m.cast_shadow
			add_child(n)
			toplu += L.size()
	ornek.free()
