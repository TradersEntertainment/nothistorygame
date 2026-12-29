extends Node
## YÜZ ARASI (ortak parça): oyuncuyla konuşan ya da ona bakan kişi burnunun dibinde durmaz: ARA'dan yakınsa yüzünü dönmeden bir iki
## adım geri çekilir, arkası doluysa yana. Oyuncu itilmez, kişi çekilir. Player kendisi kurar (player.yuz_ara); bölüm ve kişi koşulu yok.
##   await player.yuz_ara.cek(kisi, 1.15)      # bölüm isterse: kişi o açıklığa dek çekilir (Stage.approach çok yakındakine bunu çağırır)
## Yürüyen, dövüşen, oturan, iş gören, uzanan ve "no_yield", "yakin_dur" işaretli kişiye dokunulmaz. YUZARA0=1: kapalı

const Dinle := preload("res://scripts/npc/dinle.gd")
const ARA := 0.95              # m: bundan yakınsa çekilir (0,5 m'de yüzü ekranın üçte birini kaplıyordu)
const DUR := 1.2               # m: burada durur
const HIZ := 1.1               # m/sn; oyuncu üstüne yürüyorsa onun hızı eklenir, en çok HIZ_EN
const HIZ_EN := 2.0
const YER_EN := 1.6            # m: bir çekilişte en çok bu kadar yol
const SURE_EN := 2.5           # sn
const DINLEN := 1.5            # sn: çekilemeyen kişi bu kadar sonra yeniden denenir
const BAK_ARA := 0.1           # sn: çevreye bakma aralığı
const GORUS := 1.35            # rad: bakışın bu kadar yanındaki kişi ekranda sayılır
const GOVDE := 0.26            # m: kişinin gövde yarıçapı (duvar denetimi)
const KISI_ARA := 0.55         # m: çekilirken başka kişiye bundan çok yanaşmaz
const BASAMAK := 0.3           # m: bundan yüksek ya da alçak yere geri geri basmaz
const YONLER := [0.0, 0.5, -0.5, 1.0, -1.0, 1.45, -1.45]      # rad: önce dümdüz geri, sonra çapraz, sonra yana
const GRUP := ["persons", "persons_hikmet", "soldiers"]
const YOK := ["no_yield", "no_block", "yakin_dur", "geri_yuru", "stage_walk", "airborne", "grip_tw", "climber", "gemici"]
static var ACIK := not OS.has_environment("YUZARA0")

var _p: Player
var _kisi: Node3D
var _zorla := false            # bölüm istedi: kime baktığına bakılmaz
var _dur := DUR
var _hiz := 0.0
var _yon := 0.0
var _yol := 0.0
var _sn := 0.0
var _basma := 0.0              # kişinin kökü ile altındaki zemin arası (tahta, halı kalınlığı)
var _t := 0.0
var _yer := {}                 # yakındaki kişi → son bakışta durduğu yer (kendi yürüyen anlaşılsın)
var _bekle := {}               # kişi → yeniden denenmeyeceği süre (sn)


static func kur(p: Player) -> Node:
	var n: Node = load("res://scripts/npc/yuz_ara.gd").new()
	n.name = "YuzAra"
	n._p = p
	p.add_child(n)
	return n


## Kişi oyuncudan ara kadar açılana dek (en çok SURE_EN) geri çekilir
func cek(kisi: Node3D, ara: float) -> void:
	if not ACIK or Stage.fast() or not is_instance_valid(kisi) or not _ayakta(kisi, true):
		return
	_birak()
	_basla(kisi, ara, true)
	while _kisi == kisi and is_inside_tree():
		await get_tree().physics_frame


func _physics_process(delta: float) -> void:
	if _kisi == null:
		_t -= delta
		if _t > 0.0 or not ACIK or Stage.fast():
			return
		_t = BAK_ARA
		var k := _sec()
		if k != null:
			_basla(k, DUR, false)
		return
	if not is_instance_valid(_kisi) or not _ayakta(_kisi, true) or not (_zorla or _oyuncuyla(_kisi)):
		_birak()
		return
	_adim(delta)


## Oyuncunun dibinde, ekranda ve onunla ilgilenen, duran kişi
func _sec() -> Node3D:
	for k: Variant in _bekle.keys():
		_bekle[k] -= BAK_ARA
		if _bekle[k] <= 0.0:
			_bekle.erase(k)
	if _p.camera == null or not _p.camera.current or _p.pinned or _p.floating or _p.ladder != null or _p.is_down or _p.combat:
		_yer.clear()
		return null
	var o := _p.global_position
	var ileri := -_p.camera.global_basis.z
	var yeni := {}
	var sec: Node3D = null
	var en := ARA
	for g: String in GRUP:
		for n in get_tree().get_nodes_in_group(g):
			var k := n as Node3D
			if k == null:
				continue
			var kg := k.global_position
			if absf(kg.x - o.x) > ARA or absf(kg.z - o.z) > ARA or absf(kg.y - o.y) > 0.7:
				continue
			yeni[k] = kg
			var v := Vector3(kg.x - o.x, 0, kg.z - o.z)
			if v.length() >= en or not _yer.has(k) or kg.distance_to(_yer[k]) > 0.01 or _bekle.has(k):
				continue
			if Vector2(ileri.x, ileri.z).angle_to(Vector2(v.x, v.z)) > GORUS or Vector2(ileri.x, ileri.z).angle_to(Vector2(v.x, v.z)) < -GORUS:
				continue
			if not _ayakta(k) or not _oyuncuyla(k):
				continue
			en = v.length()
			sec = k
	_yer = yeni
	return sec


## Ayakta, boşta ve kendi ayağıyla çekilebilir mi. surer: çekilmesi başlamış ya da istenmiş kişi; adımı sönmemiş ya da elinde eşya
## varken de sürer (yürüyüp yeni duran kişinin hızı sönmeden çağrılınca hiç çekilmiyordu)
func _ayakta(k: Node3D, surer := false) -> bool:
	if k.is_queued_for_deletion() or k == _p or k.is_ancestor_of(_p) or _p.is_ancestor_of(k) or Stage.dovuste(k):
		return false
	if Dinle.tur(k, true) != 2 and not (surer and Dinle.tur(k, true) == 1 and (k.get("rig") as Rig).activity in Dinle.AGIR_AKT):
		return false
	var uz = k.get("_uzan_w")
	if (uz is float and uz > 0.02) or (_p._both_target != null and _p._both_target.get_ref() == k):
		return false
	for m: String in YOK:
		if k.has_meta(m) and not (m == "geri_yuru" and k == _kisi):
			return false
	return true


## Oyuncuyla konuşuyor ya da ona bakıyor mu (donmuş oyuncuda yalnız konuşan: ara sahnede bilerek yakın duran bozulmasın)
func _oyuncuyla(k: Node3D) -> bool:
	if k.get("talking") == true:
		return true
	var b = k.get("look_target")
	return not _p.frozen and b != null and (b == _p or b == _p.camera)


func _basla(k: Node3D, ara: float, zorla: bool) -> void:
	_kisi = k
	_dur = ara
	_zorla = zorla
	_hiz = 0.0
	_yon = 0.0
	_yol = 0.0
	_sn = 0.0
	var y := _zemin(k.global_position)
	_basma = 0.0 if is_nan(y) or absf(k.global_position.y - y) > 0.25 else k.global_position.y - y
	k.set_meta("geri_yuru", true)


func _birak() -> void:
	if _kisi != null and is_instance_valid(_kisi):
		_kisi.remove_meta("geri_yuru")
	_kisi = null
	_zorla = false
	_t = 0.4
	_yer.clear()


func _vazgec() -> void:
	_bekle[_kisi] = DINLEN
	_birak()


func _adim(delta: float) -> void:
	_sn += delta
	var kg := _kisi.global_position
	var v := Vector3(kg.x - _p.global_position.x, 0, kg.z - _p.global_position.z)
	var ara := v.length()
	if ara >= _dur:
		_birak()
		return
	if _sn > SURE_EN or _yol > YER_EN:
		_vazgec()
		return
	var geri := v / ara if ara > 0.05 else (-_p.camera.global_basis.z * Vector3(1, 0, 1)).normalized()
	if not _acik(geri.rotated(Vector3.UP, _yon)):
		var buldu := false
		for a: float in YONLER:
			if _acik(geri.rotated(Vector3.UP, a)):
				_yon = a
				buldu = true
				break
		if not buldu:
			_vazgec()
			return
	var ustune := maxf(0.0, Vector2(_p.velocity.x, _p.velocity.z).dot(Vector2(geri.x, geri.z)))
	var hedef := minf(HIZ + ustune, HIZ_EN)
	hedef = minf(hedef, 0.35 + sqrt(6.0 * (_dur - ara)) + ustune)      # sonunda yumuşak durur
	_hiz = move_toward(_hiz, hedef, 5.0 * delta)
	var son := kg + geri.rotated(Vector3.UP, _yon) * _hiz * delta
	var y := _zemin(son)
	son.y = kg.y if is_nan(y) else y + _basma
	_yol += _hiz * delta
	_kisi.global_position = son


## O yöne bir adımlık yer boş mu: duvar, eşya, yalnız oyuncuyu durduran sınır (makinenin halkaları), başka kişi, boşluk
func _acik(yon: Vector3) -> bool:
	var a := _kisi.global_position
	var b := a + yon * 0.3
	var y := _zemin(b)
	if is_nan(y) or absf(y + _basma - a.y) > BASAMAK:
		return false
	return not Unclip.blocks_step(_kisi, a, b, KISI_ARA) and _doluluk(b) <= _doluluk(a)


## p'nin altındaki zeminin yüksekliği (yoksa NAN). Pişmiş mekânlarda (garaj, büro) eski döşemenin ağı gizli, çarpışması durur:
## Unclip onu zemin saymıyordu, kişi "boşluk" sanıp yerinden kıpırdamıyordu
func _zemin(p: Vector3) -> float:
	var y := Unclip.floor_y(_kisi, p, 1.0, 1.0)
	if not is_nan(y):
		return y
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1, 0), p + Vector3(0, -1, 0), 1)
	for i in 6:
		var h := _kisi.get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			return NAN
		var n := h["collider"] as Node
		if n is StaticBody3D and not n.is_in_group("player_only") and (h["normal"] as Vector3).y > 0.7:
			return (h["position"] as Vector3).y
		q.exclude = q.exclude + [h["rid"]]
	return NAN


## p'de duran gövdenin değdiği katı sayısı (zaten değiyorsa oradan çıkabilsin)
func _doluluk(p: Vector3) -> int:
	var c := CapsuleShape3D.new()
	c.radius = GOVDE
	c.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	var say := 0
	for h in _kisi.get_world_3d().direct_space_state.intersect_shape(q, 8):
		var n := h["collider"] as Node
		if n is StaticBody3D and (n.is_in_group("player_only") or Unclip.visible_body(n) or Stage._gizli_kati(n)):
			say += 1
	return say
