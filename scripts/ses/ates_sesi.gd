extends Node
## Ateş sesi (EFEKT; ortak parça, her bölümde kendiliğinden çalışır). Ne yapar: kameraya yakın yanan her alevi çıtırdatır; boyu küçükse
## (meşale, ocak, kamp ateşi) "ates", büyükse "yangin" döngüsü. Alev küçülür, gizlenir ya da silinirse sesi de söner.
## Nasıl kurulur: Audio kendisi ekler; alevi kuran parça (Flame.add, Flame.scatter_flames, Kir.yangin) düğümü kaydet() ile bildirir. Ayarlar: AYAR.

const AYAR := {"en_cok": 4, "tara": 0.4, "en_kisa": 0.45, "buyuk": 1.4, "db": -11.0, "db_boy": 18.0, "db_ust": 0.0, "menzil": 34.0,
	"ayri": 3.5, "elle": 14.0, "sus": -50.0}

var _t := 0.0
var _calan := {}              # alev düğümünün kimliği → [taşıyıcı Node3D, çalar, hedef dB, düğüm]


## d: alevin düğümü · liste: [[düğüme göre yer, boy (m)], …]. Mum ve kandil (en_kisa'dan küçük) ses çıkarmaz.
static func kaydet(d: Node3D, liste: Array) -> void:
	var l := liste.filter(func(a: Array) -> bool: return float(a[1]) >= float(AYAR["en_kisa"]))
	if l.is_empty():
		return
	d.set_meta("yanan", l)
	d.add_to_group("yanan")


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = float(AYAR["tara"])
		_tara()
	for k: int in _calan.keys():
		var c: Array = _calan[k]
		if not is_instance_valid(c[1]):
			(c[0] as Node).queue_free()
			_calan.erase(k)
			continue
		var p: AudioStreamPlayer3D = c[1]
		p.volume_db = move_toward(p.volume_db, float(c[2]), delta * 45.0)
		if float(c[2]) <= float(AYAR["sus"]) and p.volume_db <= float(AYAR["sus"]) + 1.0:
			(c[0] as Node).queue_free()
			_calan.erase(k)


func _tara() -> void:
	for k: int in _calan:
		_calan[k][2] = float(AYAR["sus"])
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	var g := kam.global_position
	var elle: Array = get_tree().get_nodes_in_group("ates_dongu").filter(func(p: Node) -> bool: return (p as AudioStreamPlayer3D).playing)
	var aday := []                # [gürlük, düğüm, yer, boy]
	for n: Node in get_tree().get_nodes_in_group("yanan"):
		var d := n as Node3D
		if d == null or not d.is_visible_in_tree():
			continue
		var x := d.global_transform
		var by := x.basis.y.length()
		var en := 0.0
		var yer := Vector3.ZERO
		var boy := 0.0
		for a: Array in d.get_meta("yanan"):
			var q: Vector3 = x * (a[0] as Vector3)
			var u := g.distance_to(q)
			var b := float(a[1]) * by
			if u > float(AYAR["menzil"]) or b < float(AYAR["en_kisa"]) * 0.6:
				continue
			var w := b / maxf(u, 1.0)
			if w > en:
				en = w
				yer = q
				boy = b
		if en > 0.0:
			aday.append([en, d, yer, boy])
	aday.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var secilen := []
	for a: Array in aday:
		if secilen.size() >= int(AYAR["en_cok"]):
			break
		var y: Vector3 = a[2]
		if secilen.any(func(s: Vector3) -> bool: return s.distance_to(y) < float(AYAR["ayri"])) \
				or elle.any(func(p: Node) -> bool: return (p as Node3D).global_position.distance_to(y) < float(AYAR["elle"])):
			continue
		secilen.append(y)
		_yak(a[1], y, a[3])


func _yak(d: Node3D, yer: Vector3, boy: float) -> void:
	var k := d.get_instance_id()
	var db := minf(float(AYAR["db"]) + float(AYAR["db_boy"]) * log(maxf(boy, 0.1)) / log(10.0), float(AYAR["db_ust"]))
	if not _calan.has(k):
		var t := Node3D.new()
		add_child(t)
		var p: AudioStreamPlayer3D = Audio.loop_at("yangin" if boy >= float(AYAR["buyuk"]) else "ates", t, db)
		if p == null:
			t.queue_free()
			return
		p.volume_db = float(AYAR["sus"])      # yumuşak girer
		p.remove_from_group("ates_dongu")      # bu parçanın kendi sesi; elle kurulan döngü sayılmaz
		p.pitch_scale = clampf(1.12 - 0.08 * boy, 0.86, 1.1)
		_calan[k] = [t, p, 0.0, d]
	(_calan[k][0] as Node3D).global_position = yer
	_calan[k][2] = db
