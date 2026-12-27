extends Node
## Bakılan şeyin önünü açar: `goz` (oyuncu) ile hedef arasına giren kişiler kenara çekilir, hedefe döner; yine girerse yine çekilir.
## Kur: `OnunuAc.kur(self, player, top, kisiler, {"en_cok": 2.4})`. Hedef düğüm, Vector3 ya da Callable() -> Vector3
## (hedef değiştikçe yeni yol açılır; Vector3.INF: şimdilik yol yok). İş bitince `queue_free()`; hedef ya da göz silinirse kendi biter.
## Ayarlar: aşağıdaki AYAR + zemin(x, z) -> y · uygun(yer) -> bool (çekilinecek yer boş mu) · once(kişi) (yürümeden önce, örn. konvoydan ayırmak)
## · bak Vector3 (çekilen kişi buraya döner; verilmezse hedefe) ya da Node3D (ona döner, gözü üstünde kalır)

const AYAR := {
	"en": 0.75,         # açık tutulan yarım genişlik (m)
	"koni": 0.0,        # uzaklaştıkça genişleme (m/m): büyük hedefin iki yanı da görünsün
	"en_cok": 2.4,      # yarım genişliğin üst sınırı
	"menzil": 99.0,     # gözden bu kadar öteye kadar bakar
	"arka": 0.5,        # hedefin arkasında da açılan pay (m)
	"bosluk": 0.35,     # kenarda bırakılan pay
	"hiz": 1.9,
	"sik": 0.3,         # kaç saniyede bir bakar
	"yuruyus": 0.0,     # göz yürüyorsa gittiği yönde de bu kadar öteyi açar (m): bir şeyin çevresinden dolanan oyuncuya yol
}
const YAN := [1.0, -1.0, 1.35, -1.35, 1.8, -1.8, 2.4, -2.4]

var _goz: Node3D
var _hedef: Variant
var _kisiler: Array
var _a: Dictionary
var _t := 0.0


static func kur(host: Node, goz: Node3D, hedef: Variant, kisiler: Array, ayar := {}) -> Node:
	var n: Node = load("res://scripts/level/onunu_ac.gd").new()
	n.name = "OnunuAc"
	n.set("_goz", goz)
	n.set("_hedef", hedef)
	n.set("_kisiler", kisiler)
	n.set("_a", AYAR.merged(ayar, true))
	host.add_child(n)
	return n


func _hedef_yeri() -> Vector3:
	if _hedef is Callable:
		return (_hedef as Callable).call() if (_hedef as Callable).is_valid() else Vector3.INF
	return _hedef if _hedef is Vector3 else (_hedef as Node3D).global_position


func _hedef_var() -> bool:
	return _hedef is Vector3 or (_hedef is Callable and (_hedef as Callable).is_valid()) or (_hedef is Object and is_instance_valid(_hedef))


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = _a["sik"]
	if not is_instance_valid(_goz) or not _hedef_var():
		queue_free()
		return
	var hy := _hedef_yeri()
	if hy == Vector3.INF:
		return
	_yolu_ac((hy - _goz.global_position).slide(Vector3.UP), _a["arka"])
	if float(_a["yuruyus"]) > 0.0 and _goz is CharacterBody3D:
		var hiz := (_goz as CharacterBody3D).velocity.slide(Vector3.UP)
		if hiz.length() > 0.6:
			_yolu_ac(hiz.normalized() * float(_a["yuruyus"]), 0.0)


## Gözden `d` kadar giden yolun üstündekileri yana alır
func _yolu_ac(d: Vector3, arka: float) -> void:
	var p := _goz.global_position
	var boy := d.length()
	if boy < 0.5:
		return
	d /= boy
	var yan := Vector3(d.z, 0, -d.x)
	for m: Variant in _kisiler:
		if not is_instance_valid(m) or not (m as Node3D).is_visible_in_tree() or (m as Node3D).has_meta("cekiliyor"):
			continue
		var kisi: Node3D = m
		var v := (kisi.global_position - p).slide(Vector3.UP)
		var u := v.dot(d)
		var en := minf(float(_a["en"]) + float(_a["koni"]) * maxf(u, 0.0), _a["en_cok"])
		if u < 0.2 or u > minf(boy + arka, _a["menzil"]) or absf(v.dot(yan)) > en:
			continue
		var yer := Vector3.INF
		for k: float in YAN:
			var q := p + d * u + yan * k * (en + float(_a["bosluk"]))
			if _bos(q, kisi) and (yer == Vector3.INF or q.distance_to(kisi.global_position) < yer.distance_to(kisi.global_position)):
				yer = q
		if yer != Vector3.INF:
			_cekil(kisi, yer)


func _bos(q: Vector3, kisi: Node3D) -> bool:
	for m: Variant in _kisiler:
		if is_instance_valid(m) and m != kisi:
			var o: Vector3 = (m as Node3D).get_meta("cekiliyor", (m as Node3D).global_position)
			if (o - q).slide(Vector3.UP).length() < 0.7:
				return false
	return not _a.has("uygun") or bool((_a["uygun"] as Callable).call(q))


func _cekil(m: Node3D, yer: Vector3) -> void:
	var zemin: Callable = _a.get("zemin", func(_x: float, _z: float) -> float: return m.global_position.y)
	yer.y = zemin.call(yer.x, yer.z)
	m.set_meta("cekiliyor", yer)
	if _a.has("once"):
		(_a["once"] as Callable).call(m)
	# Bölümün verdiği bakış varınca geri verilir (konuşma sırasında konuşana dönmüş bakış sayılmaz)
	var eski: Variant = m.get("look_target") if not m.has_meta("_hud_turned") else null
	if "look_target" in m:
		m.set("look_target", null)
	if m.has_method("set_activity"):
		m.call("set_activity", "")
	await Stage.approach(m, yer, 0.0, _a["hiz"], Vector3.ZERO, zemin)
	if is_instance_valid(m):
		m.remove_meta("cekiliyor")
		if _a.get("bak") is Node3D:
			if is_instance_valid(_a["bak"]) and "look_target" in m:
				m.set("look_target", _a["bak"])
		elif is_inside_tree() and is_instance_valid(eski) and m.get("look_target") == null:
			m.set("look_target", eski)
		elif is_inside_tree() and _hedef_var():
			var by: Vector3 = _a["bak"] if _a.has("bak") else _hedef_yeri()
			if by != Vector3.INF:
				Stage.face(m, by)
