extends RefCounted
## YER AÇ: oyuncunun burnunun dibinde boş duran kişi görüşü kapatmaz, bir iki adım açılır (dost da düşman da; dövüşen, yürüyen sayılmaz).
## Kurulum: YerAc.bak(player, kisiler, {"zemin": f, "sinir": izin})   0,5-0,8 sn'de bir çağrılır; çekilen kişiyi (yoksa null) döndürür
## Ayarlar: AYAR tablosu.

const YerSor := preload("res://scripts/level/yer_sor.gd")
const AYAR := {
	"yakin": 1.9,             # bundan yakınsa (m) ve oyuncunun önündeyse çekilir
	"halka": [2.6, 3.4],      # varılacak yerin oyuncuya uzaklığı (m); ilk uyan halka
	"aci": 48.0,              # varılacak yer bakış çizgisinden en az bu kadar açıkta (derece)
	"ara": 0.9,               # öteki kişilerle arası (m)
	"digerleri": [],          # yerinden oynatılmayan ama üstüne varılmayan kişiler
	"hiz": 2.6,
	"zemin": Callable(),      # (x, z) -> y; boşsa bölümün zemini, o da yoksa kişinin yüksekliği
	"sinir": Callable(),      # (Vector3) -> bool: durulabilecek yer (düşman kendi yanında kalır, kimse uçuruma çıkmaz)
	"yuz": Vector3.INF,       # varınca bakacağı yer; boşsa oyuncu
	"meta": [],               # bu metalardan biri olan kişiye dokunulmaz
	"once": Callable(),       # (kisi): yürümeden önce (nişanı bırak, duruşu düzelt)
	"sonra": Callable(),      # (kisi): varınca
}
const YON := 16


static func bak(p: Player, kisiler: Array, degis := {}) -> Node3D:
	var a := AYAR.merged(degis, true)
	var o := p.global_position
	var ileri := -p.camera.global_basis.z * Vector3(1, 0, 1)
	if ileri.length() < 0.1:
		return null
	ileri = ileri.normalized()
	for k in kisiler:
		if not is_instance_valid(k) or not _bos(k, a["meta"]):
			continue
		var kisi := k as Node3D
		var v := (kisi.global_position - o) * Vector3(1, 0, 1)
		if v.length() > float(a["yakin"]) or v.dot(ileri) < v.length() * 0.1 or absf(kisi.global_position.y - o.y) > 1.5:
			continue
		var q := _yer(kisi, o, ileri, kisiler + (a["digerleri"] as Array), a)
		if q != Vector3.INF:
			_yuru(kisi, p, q, a)
			return kisi
	return null


static func _bos(k: Node3D, metalar: Array) -> bool:
	if not k.is_inside_tree() or not k.visible or Stage.dovuste(k) or k.has_meta("stage_walk"):
		return false
	return not metalar.any(func(m: String) -> bool: return k.has_meta(m))


## Halkanın kişiye en yakın uygun yeri
static func _yer(kisi: Node3D, o: Vector3, ileri: Vector3, kisiler: Array, a: Dictionary) -> Vector3:
	var f := YerSor.bic(a["zemin"])
	var izin: Callable = a["sinir"]
	for r: float in a["halka"]:
		var en := Vector3.INF
		for i in YON:
			var d := ileri.rotated(Vector3.UP, TAU * i / YON)
			if d.angle_to(ileri) < deg_to_rad(float(a["aci"])):
				continue
			var q := o + d * r
			if izin.is_valid() and not bool(izin.call(q)):
				continue
			q.y = float(f.call(q.x, q.z)) if f.is_valid() else kisi.global_position.y
			if absf(q.y - kisi.global_position.y) > 1.1 or Unclip.in_solid(kisi, q + Vector3(0, 0.05, 0), 0.26) \
					or kisiler.any(func(b) -> bool: return is_instance_valid(b) and b != kisi and Vector2(b.global_position.x - q.x, b.global_position.z - q.z).length() < float(a["ara"])):
				continue
			if en == Vector3.INF or q.distance_to(kisi.global_position) < en.distance_to(kisi.global_position):
				en = q
		if en != Vector3.INF:
			return en
	return Vector3.INF


static func _yuru(kisi: Node3D, p: Player, q: Vector3, a: Dictionary) -> void:
	var f := YerSor.bic(a["zemin"])
	if not f.is_valid():
		f = func(_x: float, _z: float) -> float: return q.y
	if (a["once"] as Callable).is_valid():
		(a["once"] as Callable).call(kisi)
	await Stage.walk_on_ground(kisi, q, f, float(a["hiz"]), a["yuz"] if a["yuz"] != Vector3.INF else p.global_position + Vector3(0, 1.4, 0))
	if is_instance_valid(kisi) and (a["sonra"] as Callable).is_valid():
		(a["sonra"] as Callable).call(kisi)
