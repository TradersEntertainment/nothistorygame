extends Node3D
## Surun (kulenin, rıhtımın, iskelenin) üstü yaşar: mızraklılar gezer, uçta durup aşağı bakar; merdivenin başında nöbetçi durur;
## taşıyıcılar basamaklardan yük çıkarır, boş iner, yığından yenisini alır.
## Kur: SurYasami.kur(host, {"devriye": [{"yol": [Vector3, Vector3]}], "nobetci": [{"yer": Vector3}],
##                           "tasiyici": {"alt": Vector3, "ust": Vector3, "varis": Vector3}})
## Ayar (hepsi seçmeli):
##   devriye  yol (uçlarında durur), bak (uçta baktığı yön, derece), hiz, dur, gec, silah, tohum
##   nobetci  yer, bak ([derece, ...] sırayla), silah, tohum
##   tasiyici alt, ust (basamaklar bu iki noktanın arasında ışınla ölçülür), varis (yükü bıraktığı yer), yuk ([] = kişi sayısı;
##            "" boş iner), nobetci (merdiven başında biri dursun mu, o silah), bak (onun baktığı yön), yigin (dipte çuval), tohum
##   kisi     Callable(host, yer, yaw, sira, silah) -> Person; ya da "rol": "osm_nobetci"; ya da "donem": "1815" (o dönemin
##            nöbetçisi, silahı rolden); hiçbiri yoksa garnizon askeri

const Mutfak := preload("res://scripts/level/mutfak.gd")
const RolKisi := preload("res://scripts/level/rol_kisi.gd")
const DEVRIYE := {"hiz": 0.95, "dur": 4.5, "gec": 2.0, "bak": 180.0, "silah": "spear", "tohum": 71}
const NOBETCI := {"bak": [180.0, 223.0, 160.0], "silah": "spear", "tohum": 74}
const TASIYICI := {"yuk": ["sack", "", "barrel"], "nobetci": "spear", "bak": [180.0, 223.0, 160.0], "yigin": true, "tohum": 81}
const SAPMA := 20.0            # uçta bakışı bir sağa bir sola kayar (derece)
const ADIM := 0.25             # basamaklar bu aralıkla ölçülür (m)
const CIKIS_YAN := 0.22        # çıkan ile inen birbirine değmez: biri bir yandan, öbürü öbür yandan
const INIS_YAN := -0.28
const CIKIS_HIZ := 0.6
const INIS_HIZ := 0.85
const DUZ_HIZ := 0.8
const YIGIN := [[Vector2(-1.5, -0.2), Vector3(0.5, 0.62, 0.42), 0.4], [Vector2(-1.9, 0.35), Vector3(0.46, 0.56, 0.4), 1.7],
	[Vector2(-1.2, -0.75), Vector3(0.48, 0.5, 0.4), 2.6]]      # [ileri/yan, boy, dönüş]
const BASLANGIC := [0.18, 0.72, 0.6]      # taşıyıcılar sahne açılınca basamakların neresinde

var kisi := Callable()
var _rol := {}
var _yon := Vector3.RIGHT      # merdivenin çıkış yönü
var _yan := Vector3.BACK
var _alt := Vector3.ZERO
var _boy: Array[float] = []    # basamakların yüksekliği, ADIM aralıkla


static func kur(host: Node3D, ayar: Dictionary) -> Node3D:
	var n: Node3D = load("res://scripts/npc/sur_yasami.gd").new()
	n.kisi = ayar.get("kisi", Callable())
	n._rol = RolKisi.sec(ayar)
	host.add_child(n)
	n.global_transform = Transform3D.IDENTITY
	n._kur(ayar)
	return n


func _yap(yer: Vector3, yaw: float, sira: int, silah: String) -> Person:
	if kisi.is_valid():
		return kisi.call(self, yer, yaw, sira, silah)
	return Garrison.man(self, yer, yaw, sira, silah) if _rol.is_empty() else RolKisi.kisi(self, yer, yaw, sira, _rol, silah != "")


func _kur(ayar: Dictionary) -> void:
	for i in 3:      # çarpışmalar yerine otursun: basamaklar ışınla ölçülür
		await get_tree().physics_frame
	var k := 0
	for d: Dictionary in ayar.get("devriye", []):
		var a := DEVRIYE.duplicate()
		a["tohum"] = int(a["tohum"]) + k
		a.merge(d, true)
		var yol: Array = a["yol"]
		_devriye(_yap((yol[0] as Vector3).lerp(yol[-1], 0.35), 0.0, int(a["tohum"]), String(a["silah"])), a)
		k += 1
	for d: Dictionary in ayar.get("nobetci", []):
		var a := NOBETCI.duplicate()
		a.merge(d, true)
		_nobetci(_yap(a["yer"], deg_to_rad(float(a["bak"][0])), int(a["tohum"]), String(a["silah"])), a["bak"])
	if ayar.has("tasiyici"):
		var a := TASIYICI.duplicate()
		a.merge(ayar["tasiyici"], true)
		_merdiven(a)


func _merdiven(a: Dictionary) -> void:
	_alt = a["alt"]
	var ust: Vector3 = a["ust"]
	var boyu := Vector3(ust.x - _alt.x, 0, ust.z - _alt.z)
	_yon = boyu.normalized()
	_yan = Vector3(-_yon.z, 0, _yon.x)
	var uz := get_world_3d().direct_space_state
	var u := 0.0
	while u < boyu.length():
		var q := _alt + _yon * u
		var v := uz.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, ust.y + 4.0, q.z), Vector3(q.x, _alt.y - 3.0, q.z)))
		if v.is_empty() or (not _boy.is_empty() and absf(float(v["position"].y) - _boy[-1]) > 0.9):
			break
		_boy.append(v["position"].y)
		if _boy[-1] > ust.y - 0.15:
			break
		u += ADIM
	if _boy.size() < 20 or _boy[-1] - _boy[0] < (ust.y - _alt.y) * 0.5:
		return
	if a["yigin"]:
		for c: Array in YIGIN:
			Mutfak.cuval(self, _yer(0.0) + _yon * (c[0] as Vector2).x + _yan * (c[0] as Vector2).y, c[1], c[2])
	var son := _yer((_boy.size() - 1) * ADIM)
	if String(a["nobetci"]) != "":      # sahanlıkta korkuluk yok: aşağıdan boydan boya görünür
		_nobetci(_yap(Vector3(son.x, ust.y, son.z) + _yon * 1.0 - _yan * 0.35, deg_to_rad(float(a["bak"][0])), int(a["tohum"]) - 7, String(a["nobetci"])), a["bak"])
	var yuk: Array = a["yuk"]
	for k in yuk.size():
		_tasiyici(_yap(_yer(0.0), atan2(_yon.x, _yon.z), int(a["tohum"]) + k, ""), a["varis"], yuk, k)


## Basamakların üstünde, dipten u metre ilerideki yer
func _yer(u: float) -> Vector3:
	var q := _alt + _yon * u
	var f := clampf(u / ADIM, 0.0, _boy.size() - 1.001)
	var i := int(f)
	return Vector3(q.x, lerpf(_boy[i], _boy[i + 1], f - i), q.z)


## Düz çizgide yürür; basamakta ise yüksekliği basamaklardan alır
func _yuru(p: Person, hedef: Vector3, hiz: float, basamakta := false) -> void:
	while is_instance_valid(p) and is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree() or get_tree().paused or not is_instance_valid(p):
			continue
		var dt := get_process_delta_time()
		var d := hedef - p.global_position
		d.y = 0.0
		var n := p.global_position + d.normalized() * minf(hiz * dt, d.length())
		if basamakta:
			n.y = _yer((n - _alt).dot(_yon)).y
		p.global_position = n
		if d.length() <= hiz * dt:
			return
		p.rotation.y = lerp_angle(p.rotation.y, atan2(d.x, d.z), 1.0 - exp(-9.0 * dt))


func _bekle(sn: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(sn, false).timeout


func _devriye(p: Person, a: Dictionary) -> void:
	await _bekle(float(a["gec"]))
	var yol: Array = a["yol"]
	var i := 0
	var geri := false
	while is_instance_valid(p) and is_inside_tree():
		if i == yol.size() - 1:
			geri = true
		elif i == 0:
			geri = false
		i += -1 if geri else 1
		await _yuru(p, yol[i], float(a["hiz"]))
		if not is_instance_valid(p) or not is_inside_tree():
			return
		if i == 0 or i == yol.size() - 1:      # uçta durur, aşağı bakar
			_don(p, float(a["bak"]) + (SAPMA if i > 0 else -SAPMA), 0.6)
			await _bekle(float(a["dur"]))


func _don(p: Person, derece: float, sn: float) -> void:
	var y := p.rotation.y
	p.create_tween().tween_method(func(k: float) -> void: p.rotation.y = lerp_angle(y, deg_to_rad(derece), k), 0.0, 1.0, sn).set_trans(Tween.TRANS_SINE)


## Yerinden ayrılmaz; bir aşağı, bir gelene bakar
func _nobetci(p: Person, bak: Array) -> void:
	var k := 0
	while is_instance_valid(p) and is_inside_tree():
		await _bekle(5.0 + 1.5 * (k % 3))
		k += 1
		if is_instance_valid(p) and is_inside_tree():
			_don(p, float(bak[k % bak.size()]), 0.9)


func _tasiyici(p: Person, varis: Vector3, yukler: Array, k: int) -> void:
	var son := (_boy.size() - 1) * ADIM
	var yuk := String(yukler[k])
	var yuklu := yuk != ""      # boş olan inerek başlar
	p.global_position = _yer(son * float(BASLANGIC[k % 3])) + _yan * (CIKIS_YAN if yuklu else INIS_YAN)
	if yuklu:
		p.carry(yuk)
	while is_instance_valid(p) and is_inside_tree():
		if yuklu:
			await _yuru(p, _yer(son) + _yan * CIKIS_YAN, CIKIS_HIZ, true)
			await _yuru(p, varis, DUZ_HIZ)
			await _bekle(1.0)
			if not is_instance_valid(p):
				return
			var c := p.drop_carry()
			if c:
				c.queue_free()
			await _bekle(2.5 + k)
			await _yuru(p, _yer(son) + _yan * INIS_YAN, 0.9)
		yuklu = true
		await _yuru(p, _yer(0.0) + _yan * INIS_YAN, INIS_HIZ, true)
		await _yuru(p, _yer(0.0) - _yon * 0.8 - _yan * 0.1, INIS_HIZ)
		if not is_instance_valid(p) or not is_inside_tree():
			return
		p.set_activity("lean_down")
		await _bekle(1.1)
		if not is_instance_valid(p):
			return
		p.set_activity("")
		p.carry(yuk if yuk != "" else "sack")
