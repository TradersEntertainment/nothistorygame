class_name Figuran
extends Node3D
## KİŞİ: sahnede duran, yürüyen, konuşana dönen insan. Görüntü pişmiş figürdür (res://pismis/kisi/<figur>.res, okuyucusu figur_oku.gd);
## aynı figürden olanlar tek toplulukta çizilir. Dışarıdan yalnız bu işlevler çağrılır:
##   oyna("sevin") · yap("sevin", 5) · yuru(nokta, kos) · bak(nokta) · konus(sn)
## Tanımda (kisiler): figur, yer, bak, "is" (duruş klibi), "yuru"/"kos" (yürüyüş klibi; aletli olabilir), "konus": [klipler],
## "kos": "" (koşmaz), "it" (elindeki aleti namluya sürme klibi), "gez": [[durak, bakılan], …] (duraklar arasında gider gelir)

const F := preload("res://pismis/figur_oku.gd")
const YURU := 1.5
const KOS := 3.6

static var _toplu := {}        # figür adı → Topluluk

var ad := ""
var saha: Saha
var k                          # F.Kisi
var _is := "dur"
var _yuru := "yuru"
var _kos := "kos"
var _it := ""                  # namluya sürme klibi (elindeki aletle)
var _kon: Array = []
var _hedef := Vector3.INF
var _ara: Array[Vector3] = []      # yoldaki ara noktalar
var _gez: Array = []               # tanım "gez": bu noktalar arasında sürekli gider gelir (topun yereli)
var _gez_i := 0
var _gez_bek := 0.0
var _bak := Vector3.INF
var _hiz := YURU
var _simdi := ""
var _kon_t := 0.0
signal vardi


## Figürün topluluğu (yoksa kurulur). ek: aynı figürden ayrı küme (uzak kalabalık seyrek yazılır, yakındaki her karede)
static func topluluk(kok: Node, figur: String, ek := "", yer := 12) -> Node3D:
	var a := figur + "|" + ek
	if not _toplu.has(a) or not is_instance_valid(_toplu[a]):
		_toplu[a] = F.Topluluk.new(F.al("res://pismis/kisi/%s.res" % figur), yer)
		_toplu[a].name = "Topluluk_" + a.replace("|", "_")
		kok.add_child(_toplu[a])
	return _toplu[a]


func kur(d: Dictionary, s: Saha) -> void:
	saha = s
	ad = d["ad"]
	name = ad
	_is = d.get("is", "dur")
	_yuru = d.get("yuru", "yuru")
	_kos = d.get("kos", "kos")
	_it = d.get("it", "")
	_kon = d.get("konus", [])
	_gez = d.get("gez", [])
	position = s.nokta(d["yer"])
	k = topluluk(s, d["figur"]).ekle(position, 0.0, _is)
	k.faz = randf()
	k.boy = d.get("boy", 1.0)
	bak(s.nokta(d.get("bak", "top")), true)
	_simdi = _is
	_yaz()


func _exit_tree() -> void:
	k.gorunur = false


func oyna(a: String, gecis := 0.3, hiz := 1.0) -> void:
	_simdi = a
	k.oyna(a, gecis, hiz)


## Elindeki aleti namluya bir kez sürer (sürerken çağrılırsa bitmesini bekler)
func sur() -> void:
	if _it != "" and (_simdi != _it or k.bitti):
		_simdi = _it
		k.oyna(_it, 0.25, 1.0, true)


## Kısa bir iş yapar, sonra duruşuna döner
func yap(a: String, sn: float, bas := 0.0) -> void:
	oyna(a, 0.25)
	k.faz = bas
	await get_tree().create_timer(sn, false).timeout
	if _simdi == a:
		oyna(_is, 0.4)


## Tanımdaki yerine döner (uzaksa koşar)
func yerine(bakis: Vector3) -> void:
	var n := saha.nokta(ad)
	if Vector2(position.x - n.x, position.z - n.z).length() > 0.6:
		yuru(n, position.distance_to(n) > 5.0)
	bak(bakis)


func bak(p: Vector3, hemen := false) -> void:
	_bak = p
	if hemen:
		var d := p - position
		rotation.y = atan2(-d.x, -d.z)


func yuru(p: Vector3, kos := false) -> void:
	_ara = Yol.bul(position, p)
	_hedef = _ara.pop_front()
	kos = kos and _kos != ""      # elinde uzun sap olan koşmaz, hızlı yürür
	_hiz = KOS if kos else YURU * (1.25 if _kos == "" else 1.0)
	var a := _kos if kos else _yuru
	oyna(a, 0.2, _hiz / maxf(0.2, k.klip_hizi("kos" if kos else "yuru")))      # ayak kaymasın: klip yürüyüş hızına uyar


func yuruyor() -> bool:
	return _hedef != Vector3.INF


func isinla(p: Vector3) -> void:
	_hedef = Vector3.INF
	position = p
	oyna(_is, 0.0)


## Sn boyunca konuşur gibi el ve baş oynatır
func konus(sn: float) -> void:
	_kon_t = sn
	if not _kon.is_empty() and not yuruyor():
		oyna(_kon.pick_random(), 0.35)


func _yaz() -> void:
	k.yer = position
	k.yon = rotation.y + PI
	k.gorunur = is_visible_in_tree()


func _process(dt: float) -> void:
	if _kon_t > 0.0:
		_kon_t -= dt
		if _kon_t <= 0.0 and _simdi in _kon:
			oyna(_is, 0.5)
	var ist := rotation.y
	if _hedef != Vector3.INF:
		var d := Vector3(_hedef.x - position.x, 0, _hedef.z - position.z)
		var u := d.length()
		if u < 0.35 and not _ara.is_empty():
			_hedef = _ara.pop_front()
		elif u < 0.12:
			_hedef = Vector3.INF
			oyna(_is, 0.3)
			vardi.emit()
		else:
			ist = atan2(-d.x, -d.z)
			var h := clampf(1.0 - absf(angle_difference(rotation.y, ist)) / 1.4, 0.15, 1.0)
			position += d / u * minf(u, _hiz * h * dt)
			position.y = saha.zemin_y(position.x, position.z)
	elif not _gez.is_empty() and _simdi == _is:
		_gez_bek -= dt
		if _gez_bek <= 0.0:
			_gez_i = (_gez_i + 1) % _gez.size()
			_gez_bek = randf_range(2.0, 5.0)
			bak(saha.yer(Tanim.v3(_gez[_gez_i][1])))
			yuru(saha.yer(Tanim.v3(_gez[_gez_i][0])))
	elif _bak != Vector3.INF:
		var d := _bak - position
		if Vector2(d.x, d.z).length() > 0.2:
			ist = atan2(-d.x, -d.z)
	rotation.y = rotate_toward(rotation.y, ist, dt * 4.0)
	_yaz()
