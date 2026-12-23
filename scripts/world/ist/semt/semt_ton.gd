extends RefCounted
## Ev duvarının ve damının semt tonu (kanca-1b-3, yazan S1). class_name YOK:
##   const SemtTon := preload("res://scripts/world/ist/semt/semt_ton.gd")
##
## Ton ÖRNEK başınadır: evin yerinden mahalle → profil ("ton", "cati_ton"). Ev anahtarına ("ev|v|tip") semt adı girmez.
##   birleşen ağ (yakın, orta, uzak)  → ag(): o evin ağının köşe rengi boyanmış eşi (bir kez üretilir, paylaşılır)
##   model ev (MultiMesh)             → ornek(): örnek rengi; tek renktir, duvarın tonunu taşır
## Üç kademe aynı çarpanı kullanır: ev uzaklaşırken rengi atlamaz. Çarpışma ve ağ biçimi değişmez.
## Profil rengi evin GÖRÜNEN rengidir; çarpan, bugünkü ortalama duvara (dama) göre orandır.

const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Profil := preload("res://scripts/world/ist/semt/semt_profil.gd")
## Bugünkü evlerin görünen ortalaması (birleşik ağın ortalama köşe rengi, gün ışığında)
const DUVAR := Color("c4b897")
const DAM := Color("93604c")

static var _ag := {}                     # [ağ kimliği, duvar, dam] → ArrayMesh


static func acik() -> bool:
	return Bayrak.var_mi()


static func _renk(v: Variant) -> Color:
	return v if v is Color else Color(String(v))


static func _oran(v: Variant, taban: Color) -> Color:
	var c := _renk(v)
	# 1/16 adım: komşu tonlar aynı boyalı ağı paylaşır
	return Color(snappedf(clampf(c.r / taban.r, 0.5, 1.2), 0.0625), snappedf(clampf(c.g / taban.g, 0.5, 1.2), 0.0625),
		snappedf(clampf(c.b / taban.b, 0.5, 1.2), 0.0625))


## [duvar çarpanı, dam çarpanı]; satır yoksa ya da ton yazılmamışsa beyaz
static func ev(pos: Vector3) -> Array:
	var p := Profil.yerde(pos.x, pos.z)
	var o := [Color.WHITE, Color.WHITE]
	var i := 0
	for a: Array in [["ton", DUVAR, 41], ["cati_ton", DAM, 43]]:
		var l: Array = p.get(a[0], [])
		if not l.is_empty():
			o[i] = _oran(l[mini(int(Profil.yer_tohum(pos.x, pos.z, a[2]) * l.size()), l.size() - 1)], a[1])
		i += 1
	return o


static func ornek(pos: Vector3) -> Color:
	return ev(pos)[0] if acik() else Color.WHITE


## Evin boyalı ağı. Duvar: dokulu yüzeyler (uzak kademede bütün ağ); dam: eğimli yüzün renginde olan köşeler. Kapı,
## pencere, korkuluk gibi dokusuz ayrıntı yüzeyi boyanmaz.
static func ag(m: Mesh, pos: Vector3) -> Mesh:
	var t := ev(pos)
	if m == null or (t[0] == Color.WHITE and t[1] == Color.WHITE):
		return m
	var k := [m.get_instance_id(), t[0], t[1]]
	if _ag.has(k):
		return _ag[k]
	var am := ArrayMesh.new()
	for si in m.get_surface_count():
		var ar := m.surface_get_arrays(si)
		var mt := m.surface_get_material(si)
		var bm := mt as BaseMaterial3D
		if ar[Mesh.ARRAY_COLOR] != null and (m.get_surface_count() == 1 or (bm != null and bm.albedo_texture != null)):
			var d: Color = t[0]
			var c: Color = t[1]
			if bm != null and not bm.vertex_color_is_srgb:      # doğrusal köşe rengi: görünen oran için üs
				d = d.srgb_to_linear()
				c = c.srgb_to_linear()
			var cs: PackedColorArray = ar[Mesh.ARRAY_COLOR]
			var ns: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
			var dam := {}
			for i in ns.size():
				if ns[i].y > 0.2 and ns[i].y < 0.97:
					dam[cs[i]] = true
			for i in cs.size():
				var f: Color = c if dam.has(cs[i]) else d
				cs[i] = Color(cs[i].r * f.r, cs[i].g * f.g, cs[i].b * f.b, cs[i].a)
			ar[Mesh.ARRAY_COLOR] = cs
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		am.surface_set_material(si, mt)
	_ag[k] = am
	return am
