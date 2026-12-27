extends Node3D
## KALKAN KIZAĞI: ters çevrilmiş (göbeği yerde, içi yukarı) büyük kalkan; içinde yaralı ya da yük, kenarındaki demir halkadan
##   iple çekilir. Çekildikçe toprakta kendi izini bırakır.
## Kurulum: const Kizak := preload("res://scripts/level/kalkan_kizak.gd")
##   var k := Kizak.kur(self, yer); k.yatir(kisi); her karede k.cek(hedef, dt); ipin ucu k.halka_yeri()
## Ayarlar: VARSAYILAN tablosu. Çekiş yönü +z ("yon" ile döner); yatanın başı çekiş yönünde, ayakları arkada sürünür.
## Başka kalkan: "model" adı ve MODELLER'e bir satır ölçü (ya da "olcu" ayarı). Ölçüsü bilinmeyen model bükülmeden, düz konur.

const Kit := preload("res://scripts/level/karadan_kit.gd")
const VARSAYILAN := {
	"yon": 0.0,                                 # derece
	"olcek": 1.6,                               # sırtta taşınan kalkana göre
	"model": "silah/silah_kalkan_osm2",
	"olcu": {},                                 # MODELLER'de olmayan modelin ölçüsü (aynı alanlar)
	"renk": Color("c8a868"), "astar": Color("5c3a28"), "demir": Color("4a4a50"),
	"iz": Color(0.24, 0.18, 0.12, 0.6),         # topraktaki sürükleme izi; saydamlık 0: iz yok
	"zemin": Callable(),                        # (x, z) -> y; boşsa kurulduğu yükseklik
	"iz_ara": 0.6, "iz_boy": Vector2(0.95, 1.35),
}
const HALKA := Vector3(0, 0.215, 0.82)          # öndeki kenar
const YATAN := Vector3(0, 0.285, -1.15)         # sırtı çanağın içinde (dirsekleri astara gömülmez), başı kenarın berisinde
const YARICAP := 0.42                           # sırtta taşınan yuvarlak kalkan (m); model bu kutuya oturtulur
## Modelin ağından ölçülür: dikme (duran yüzün dikmesi), orta (kutunun ortası), orta_h (o noktanın kalınlıktaki yeri);
## ic ve dis: astarın ve dış kubbenin [kenardaki, ortada eklenen] derinliği. Hepsi yarıçap oranı; 0 kayış yüzü, 1 göbeğin ucu
const MODELLER := {
	"silah/silah_kalkan_osm2": {"dikme": Vector3(0, 0.1736, 0.9848), "orta": Vector3(0, 0.014, 0.079), "orta_h": 0.517,
		"ic": Vector2(0.30, 0.20), "dis": Vector2(0.35, 0.23)},
}

var ayar := {}
var _iz_yeri := Vector3.INF
var _olcu := {}


static func kur(host: Node, yer: Vector3, secim := {}) -> Node3D:
	var k: Node3D = load("res://scripts/level/kalkan_kizak.gd").new()
	k.name = "KalkanKizak"
	k.ayar = VARSAYILAN.merged(secim, true)
	k.set_meta("no_bake", true)
	host.add_child(k)
	k.global_position = yer
	k.rotation_degrees.y = float(k.ayar["yon"])
	k._hazirla()
	return k


## Sırtta ya da yerde duran yuvarlak kalkan (kızakla aynı kalkan)
static func kalkan(k: Node3D, secim := {}) -> void:
	var a := VARSAYILAN.merged(secim, true)
	Props.cyl(k, YARICAP, 0.05, Vector3.ZERO, a["renk"], Vector3(80, 0, 0), 14)
	EsyaModel.k38(k, a["model"], {"e": [Vector3(0, 0, -1), Vector3(0.174, 0.985, 0)], "k": Vector3(1, 0, 0), "y": "merkez",
		"kutu": AABB(Vector3(-0.42, -0.406, -0.341), Vector3(0.84, 0.84, 0.84))})


## Kişiyi kalkana yatırır; göğe bakar, söz sırasında kimse onu döndürmez
func yatir(kisi: Node3D) -> void:
	kisi.position = Vector3.ZERO
	if kisi.get_parent():
		kisi.get_parent().remove_child(kisi)
	add_child(kisi)
	kisi.position = YATAN
	kisi.rotation = Vector3(-PI * 0.5 - 0.012, PI, 0)
	var gok := Node3D.new()
	gok.position = Vector3(0, 40.0, -5.0)
	add_child(gok)
	if "look_target" in kisi:
		kisi.set("look_target", gok)
	kisi.set_meta("no_face_player", true)
	kisi.set_meta("no_turn", true)


func halka_yeri() -> Vector3:
	return to_global(HALKA + Vector3(0, 0.01, 0.03))


## Hedefe doğru sürünür (en çok hiz m/sn); hedefe 20 cm kala durur. Yükseklik zemindendir
func cek(hedef: Vector3, dt: float, hiz := 1.4) -> void:
	hedef.y = global_position.y
	if global_position.distance_to(hedef) > 0.2:
		global_position = global_position.move_toward(hedef, dt * hiz)


func _process(_dt: float) -> void:
	var f: Callable = preload("res://scripts/level/yer_sor.gd").bic(ayar["zemin"])
	if f.is_valid():
		global_position.y = float(f.call(global_position.x, global_position.z))
	if not is_visible_in_tree() or (ayar["iz"] as Color).a <= 0.0:
		return
	var p := global_position
	if _iz_yeri == Vector3.INF:
		_iz_yeri = p
	elif p.distance_to(_iz_yeri) > float(ayar["iz_ara"]):
		_iz_yeri = p
		Kit.leke(get_parent(), get_parent_node_3d().to_local(p) + Vector3(0, 0.015, 0), ayar["iz_boy"], ayar["iz"], rotation.y)


func _hazirla() -> void:
	var k := Node3D.new()
	k.position = Vector3(0, 0.171, 0.12)
	k.rotation_degrees.x = 100.0
	k.scale = Vector3.ONE * float(ayar["olcek"])
	add_child(k)
	kalkan(k, ayar)
	_olcu = MODELLER.get(ayar["model"], ayar["olcu"])
	if not _olcu.is_empty():
		_canak(k)
	var halka := MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 0.026
	hm.outer_radius = 0.04
	halka.mesh = hm
	halka.material_override = Props.mat(ayar["demir"], 0.0, false, "", false)
	halka.position = HALKA
	halka.rotation_degrees = Vector3(62.0, 0, 0)
	add_child(halka)


func _derin(ad: String, u: float) -> float:
	var v: Vector2 = _olcu[ad]
	return v.x + v.y * (1.0 - u * u)


## Kalkanın ağı yük taşıyacak biçime getirilir: sivri göbek kubbeye, içteki kayışlar iç yüze bastırılır; içi deri kaplı çanak
## olur. Ağ yalnız bu kopyada değişir. h: kalınlık (0 kayış yüzü … 1 göbeğin ucu), u: ortadan uzaklık; ikisi de yarıçap oranı
func _canak(k: Node3D) -> void:
	var dikme: Vector3 = _olcu["dikme"]
	var orta: Vector3 = _olcu["orta"]
	var orta_h: float = _olcu["orta_h"]
	for n in k.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var T := k.global_transform.affine_inverse() * mi.global_transform
		var Ti := T.affine_inverse()
		var yeni := ArrayMesh.new()
		for si in mi.mesh.get_surface_count():
			var d := mi.mesh.surface_get_arrays(si)
			if d.size() <= Mesh.ARRAY_VERTEX or not (d[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var vv: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
			for i in vv.size():
				var p := T * vv[i] - orta
				var h := p.dot(dikme)
				var yan := p - dikme * h
				var u := yan.length() / YARICAP
				if u < 0.86:
					h = clampf(h / YARICAP + orta_h, _derin("ic", u), _derin("dis", u))
					vv[i] = Ti * (orta + yan + dikme * (h - orta_h) * YARICAP)
			d[Mesh.ARRAY_VERTEX] = vv
			yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
			yeni.surface_set_material(yeni.get_surface_count() - 1, mi.get_active_material(si))
		mi.mesh = yeni
	# Deri iç yüz
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t1 := Vector3.RIGHT
	var t2 := dikme.cross(t1)
	for j in 9:
		var u := 0.93 * j / 8.0
		for i in 37:
			var a := TAU * i / 36.0
			var y := t1 * cos(a) + t2 * sin(a)
			st.set_normal((-dikme - y * 0.5 * u).normalized())
			st.set_uv(Vector2(cos(a), sin(a)) * u * 0.8)
			st.add_vertex(orta + y * u * YARICAP + dikme * (_derin("ic", u) - orta_h - 0.014 - 0.035 * u * u) * YARICAP)
	for j in 8:
		for i in 36:
			var q := j * 37 + i
			for w: int in [q, q + 37, q + 1, q + 1, q + 37, q + 38]:      # ön yüz içeriden (tersi kapkara görünüyordu)
				st.add_index(w)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mt := Props.mat(ayar["astar"], 0.0, false, "cloth", false)
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mt
	k.add_child(m)
