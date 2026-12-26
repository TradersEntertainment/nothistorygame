extends Node3D
## DUVAR HALKI: sur, burç bedeni, rıhtım duvarı gibi korkuluklu bir çizginin ardına ayakta adam dizer. Yer, görünen duvarın kendi
## ağından bulunur (dışarıdan içeri taranır, korkuluktan sonra gelen yürüme yolu): kimse havada ya da dişin üstünde durmaz.
## Kurulum:  var h := DuvarHalki.kur(host, duvar_kok, a, b, {"kim": […]})     # a–b: duvarın DIŞINDA, ona koşut çizgi (dünya)
##           h.sevin()                                                       # bağırıp el kaldırırlar
## Ayarlar:  AYAR tablosu. "kim": [{Person seçenekleri}, …] sırayla dağıtılır, her birinde "tip" (kadro tipi) ya da "model" verilebilir

const Donem := preload("res://scripts/kum/donem.gd")
const Kumas := preload("res://scripts/world/ist/kumas.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const AYAR := {
	"kim": [],                         # boşsa dönem paketindeki "rol"ün modelleri
	"donem": "1453", "rol": "",        # rol boşsa paketin ilk nöbetçisi
	"ag": "*",                         # duvar ağlarının ad kalıbı
	"ara": 3.7,                        # iki kişi arası (m)
	"derin": 42.0,                     # çizgiden içeri kaç metre taranır
	"korkuluk": Vector2(0.8, 2.0),     # korkuluk ile yürüme yolu arasındaki basamak (en az, en çok)
	"en_alcak": 5.0,                   # a noktasından en az bu kadar yüksek yere konur (m)
	"geri": 0.35,                      # korkuluktan kaç metre içeride durur
	"mazgal": 1.2,                     # yerinden sağa sola bu kadar kayıp korkuluğun en alçak yerine (mazgal boşluğuna) geçer: görünsün
	"sancak": [],                      # [bez rengi, yamalar]: verilirse her "sancak_ara" kişiden biri iki eliyle sancak tutar, sevinince sallar
	"sancak_ara": 4, "sancak_boy": 3.4,
	"jest": "cheer", "ses": "sevinc", "ses_db": -8.5, "ses_ton": 1.03,
}

var kisiler: Array[Person] = []
var sancaklar := {}      # kişi → sancağının sapı
var _a := {}


static func kur(host: Node3D, duvar: Node, a: Vector3, b: Vector3, ayar := {}) -> Node3D:
	var h: Node3D = load("res://scripts/npc/duvar_halki.gd").new()
	h.name = "DuvarHalki"
	h._a = AYAR.merged(ayar, true)
	host.add_child(h)
	if duvar != null:
		h._diz(duvar, a, b)
	return h


func sevin(tur := 2, ara := 1.6) -> void:
	if kisiler.is_empty():
		return
	Audio.sfx_at(_a["ses"], kisiler[kisiler.size() / 2], float(_a["ses_db"]) + 6.0, float(_a["ses_ton"]))
	for q: Person in sancaklar:
		_salla(sancaklar[q], tur * ara)
	for i in tur:
		for q in kisiler:
			if is_instance_valid(q) and not sancaklar.has(q):
				q.get_tree().create_timer(randf_range(0.0, 0.5), false).timeout.connect(q.emote.bind(String(_a["jest"])))
		await get_tree().create_timer(0.05 if Stage.fast() else ara, false).timeout
		if not is_inside_tree():
			return


func _salla(sap: Node3D, sn: float) -> void:
	var tw := sap.create_tween()
	for i in maxi(1, int(sn / 1.1)):
		tw.tween_property(sap, "rotation:z", 0.26, 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sap, "rotation:z", -0.26, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sap, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_SINE)


const ADIM := 0.25      # içeri tararken adım (m)
const YAN := 0.3        # mazgal boşluğu ararken yana adım (m)

func _diz(duvar: Node, a: Vector3, b: Vector3) -> void:
	var boy := ((b - a) * Vector3(1, 0, 1)).length()
	var yon := ((b - a) * Vector3(1, 0, 1)).normalized()
	var ic := yon.cross(Vector3.UP)      # a'dan b'ye bakanın sağı; duvar solda kalıyorsa a ile b'yi değiştir
	var derin := float(_a["derin"])
	var ara := float(_a["ara"])
	var alan := AABB(a, Vector3.ZERO).expand(b).expand(a + ic * derin).expand(b + ic * derin)
	# Her kişinin durduğu hat boyunca duvarın üst yüzünün yükseklikleri: üçgenlerin hatla kesiştiği parçalar yazılır
	var kesit: Array = []
	var yan := int(float(_a["mazgal"]) / YAN)      # her kişi için 2 × yan + 1 kesit
	var hat: PackedFloat32Array = []               # kesitlerin çizgi boyunca yeri
	for i in int(boy / ara) + 1:
		for j in range(-yan, yan + 1):
			hat.append(clampf(i * ara + j * YAN, 0.0, boy))
	for i in hat.size():
		var h := PackedFloat32Array()
		h.resize(int(derin / ADIM) + 1)
		h.fill(-INF)
		kesit.append(h)
	for m: MeshInstance3D in duvar.find_children(String(_a["ag"]), "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var k := m.global_transform * m.mesh.get_aabb()
		if k.position.x > alan.end.x or k.end.x < alan.position.x or k.position.z > alan.end.z or k.end.z < alan.position.z:
			continue
		var yuz := m.mesh.get_faces()
		var x := m.global_transform
		for t in range(0, yuz.size(), 3):
			var kose: Array[Vector3] = []      # (hat boyunca, içeri, yükseklik)
			for n in 3:
				var v := x * yuz[t + n]
				kose.append(Vector3((v - a).dot(yon), (v - a).dot(ic), v.y))
			var u0 := minf(kose[0].x, minf(kose[1].x, kose[2].x))
			var u1 := maxf(kose[0].x, maxf(kose[1].x, kose[2].x))
			var pay := yan * YAN
			for i in range(maxi(0, ceili((u0 - pay) / ara)), mini(int(boy / ara), floori((u1 + pay) / ara)) + 1):
				for j in 2 * yan + 1:
					var n := i * (2 * yan + 1) + j
					if hat[n] >= u0 and hat[n] <= u1:
						_kes(kesit[n], kose, hat[n])
	var bas: Vector2 = _a["korkuluk"]
	var kim: Array = _a["kim"] if not (_a["kim"] as Array).is_empty() else _paketten()
	for i in int(boy / ara) + 1:
		var en := INF                      # en alçak korkuluk
		var yer := Vector3.ZERO
		for j in 2 * yan + 1:
			var n := i * (2 * yan + 1) + j
			var h: PackedFloat32Array = kesit[n]
			for k in range(1, h.size()):
				var basamak := h[k - 1] - h[k]
				if h[k] - a.y > float(_a["en_alcak"]) and basamak > bas.x and basamak < bas.y:
					var uzak := absf(j - yan) * 0.01      # eşitse yerinde kalan
					if basamak + uzak < en:
						var y := a + yon * hat[n] + ic * (k * ADIM + float(_a["geri"]))
						y.y = h[k]
						if not _dolu(y):
							en = basamak + uzak
							yer = y
					break
		if en < INF:
			_koy(kim[kisiler.size() % kim.size()], yer, -ic)


## Orada zaten biri duruyor mu (surun kendi nöbetçisiyle iç içe girmesin)
func _dolu(yer: Vector3) -> bool:
	for q: Node in get_tree().get_nodes_in_group("persons"):
		if q is Node3D and (q as Node3D).is_inside_tree() and (q as Node3D).global_position.distance_to(yer) < 0.8:
			return true
	return false


## Üçgenin u hattını kestiği parçayı yükseklik dizisine işler (üstte kalan yazılır)
static func _kes(h: PackedFloat32Array, kose: Array[Vector3], u: float) -> void:
	var uc: Array[Vector2] = []
	for n in 3:
		var p := kose[n]
		var q := kose[(n + 1) % 3]
		if (p.x <= u) != (q.x <= u):
			var o := (u - p.x) / (q.x - p.x)
			uc.append(Vector2(lerpf(p.y, q.y, o), lerpf(p.z, q.z, o)))
	if uc.size() < 2:
		return
	var s := uc[0] if uc[0].x <= uc[1].x else uc[1]
	var e := uc[1] if uc[0].x <= uc[1].x else uc[0]
	for k in range(maxi(0, ceili(s.x / ADIM)), mini(h.size() - 1, floori(e.x / ADIM)) + 1):
		h[k] = maxf(h[k], lerpf(s.y, e.y, (k * ADIM - s.x) / maxf(e.x - s.x, 1e-5)))


## Dönem paketinden nöbetçi modelleri
func _paketten() -> Array:
	var roller: Dictionary = Donem.oku(_a["donem"]).get("roller", {})
	var r: Dictionary = roller.get(_a["rol"], {})
	for v: Dictionary in roller.values():
		if r.is_empty() and v.get("dongu", "") == "nobet":
			r = v
	var l: Array = (r.get("model", []) as Array).map(func(m: Variant) -> Dictionary: return {"model": String(m)})
	return l if not l.is_empty() else [{}]


func _koy(kim: Dictionary, yer: Vector3, bakis: Vector3) -> void:
	var n := Person.new(kim)
	if kim.has("tip"):
		n.set_meta("gderi_tip", kim["tip"])
	if kim.has("model"):
		n.set_meta("gderi_model", kim["model"])
	n.set_meta("no_talk", true)
	n.set_meta("no_chat", true)
	add_child(n)
	n.global_position = yer
	n.global_rotation.y = atan2(bakis.x, bakis.z)      # kişi +z'ye bakar
	kisiler.append(n)
	var sn: Array = _a["sancak"]
	if sn.is_empty() or kisiler.size() % int(_a["sancak_ara"]) != 1:
		return
	var sap := Node3D.new()      # sapın dibi yerde, korkuluğun iç yüzünün önünde
	add_child(sap)
	sap.global_position = yer + bakis * 0.27
	sap.global_rotation.y = n.global_rotation.y
	var boy := float(_a["sancak_boy"])
	Mutfak.direkler(sap, [[Vector3.ZERO, Vector3(0, boy, 0), 0.022]], Color("5f442c"), 10)
	Kumas.bayrak(sap, Vector3(0, boy - 0.05, 0), Vector3.LEFT, 1.6, 1.05, sn[0], sn[1], 8, "Sancak")
	Stage.grip_hold(n, sap, [Vector3(0, 1.0, 0), Vector3(0, 1.36, 0)], -1.0, 0.0, {"eksen": Vector3.UP, "r": 0.024})
	sancaklar[n] = sap
