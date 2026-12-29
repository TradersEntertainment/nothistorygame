extends Node
## GERİ ÇAĞIR: oyuncu tuttuğu hattın dışındayken hikâyenin sırası geldi, ya da dışarıda yenildi. Önce çağrılır (hedef ve haykırış);
## dönmezse kendi askerlerinden ikisi koşar, kollarına girer, yolu yürüterek içeri getirir. Kararma ve ışınlama yok; götürülürken gövde
## kilitlenmez, etrafına bakar. Sonra askerler yerlerine döner.
## Kurulum (sahnede Player ve Hud yeter):
##   const GeriCagir := preload("res://scripts/level/geri_cagir.gd")
##   await GeriCagir.bekle(self, {"disarida": func() -> bool: …, "yer": KAPI, "yazi": tr("…"), "erler": [a, b], "varis": AVLU,
##       "yol": func(nereden: Vector3, nereye: Vector3) -> Array: …})      # "icerde" | "dondu" | "getirildi" | "son_care"
##   await GeriCagir.getir(self, {…})                                      # çağırmadan alıp getirir: getirdiyse true
## Ayarlar: AYAR. Test botunda (PACE dışı) hiç beklemez.

const YOL := "res://scripts/level/geri_cagir.gd"
const YolKosu := preload("res://scripts/npc/yol_kosusu.gd")

const AYAR := {
	"disarida": Callable(),    # oyuncu hattın dışında mı (zorunlu)
	"yer": Vector3.INF,        # işaretin ve haykırışın yeri (Vector3 ya da onu veren Callable)
	"yazi": "", "yazi_getir": "",      # hedef satırı: çağrılırken, askerler gelirken
	"sn": 12.0,                # bu kadar beklenir
	"erler": [],               # gelecek kişiler, tercih sırasıyla; dövüşen ve görünmeyen atlanır, ilk ikisi gider
	"yol": Callable(),         # (nereden, nereye) -> [ara duraklar…, nereye]; yoksa düz
	"varis": Vector3.INF,      # içeride bırakıldığı yer
	"zemin": Callable(),       # (x, z) -> y: askerin bastığı yer
	"mesgul": Callable(),      # doğruyken beklenir (dışarıdaki kendi dövüşü): süre işlemez, asker gitmez
	"al": Callable(),          # (bool): askerler yola çıktı / iş bitti (bölüm o arada düşman karşılığını kapatır)
	"hazirla": Callable(),     # (kişi, bool): eli boşalsın / silahını geri alsın
	"ulasilmaz": Callable(),   # doğruyken asker gönderilmez (hendek dibi): oyuncu kendi çıkar, çıkmazsa son_care
	"son_care": Callable(),    # iki denemede de getirilemedi (yol kapalı, çukurda kaldı): bölümün kendi yolu
	"kos": 6.2,                # askerin koşusu (oyuncunun koşusundan hızlı)
	"yuru": 4.0,               # götürürken (m/sn)
}
const ONDE := [0.72, 0.5]      # yanındakilerin oyuncudan ileride duruşu (m)
const YANDA := 0.56
const TUT := Vector3(-0.2, -0.26, -0.46)      # çekilen sol bilek, kameranın yerelinde

var a := {}
var player: Player
var _er: Array = []            # gidenler
var _ev: Array = []            # [yer, dönüş, look_target]
var _hedef: Array = [Vector3.INF, Vector3.INF]
var _yan: Array = [-1.0, 1.0]      # hangi kolunda
var _kosuyor := false
var _tutuyor := false
var _hud: Hud
var _yazildi := false
var _ileri := Vector3.FORWARD


# ------------------------------------------------------------------ çağrı

static func bekle(host: Node3D, ayar: Dictionary) -> String:
	var c := AYAR.merged(ayar, true)
	var agac := host.get_tree()
	var pl := agac.get_first_node_in_group("player") as Player
	var hud := agac.get_first_node_in_group("hud") as Hud
	var dis: Callable = c["disarida"]
	var mesgul: Callable = c["mesgul"]
	var ugrasiyor := func() -> bool: return mesgul.is_valid() and bool(mesgul.call())
	if pl == null or hud == null or Stage.fast() or not (bool(dis.call()) or ugrasiyor.call()):
		return "icerde"
	var donuk := pl.frozen
	pl.frozen = false
	var yer := _yeri(c)
	var t := 0.0
	var ses := 0.0
	var yazili := false
	var deneme := 0
	var cukur := 0
	var sonuc := "dondu"
	while is_instance_valid(pl) and is_instance_valid(host) and host.is_inside_tree() and (bool(dis.call()) or ugrasiyor.call()):
		if not yazili and bool(dis.call()):
			yazili = true
			hud.set_objective(str(c["yazi"]), yer)
		await agac.process_frame
		if not is_instance_valid(host) or not is_instance_valid(pl):
			return sonuc
		if agac.paused or pl.is_down or ugrasiyor.call():
			continue
		var dt := host.get_process_delta_time()
		t += dt
		ses -= dt
		if _yeri(c).distance_to(yer) > 1.0:
			yer = _yeri(c)
			yazili = false
		if ses <= 0.0:
			ses = 5.0
			Audio.sfx_at("bagir", yer + Vector3(0, 1.6, 0), 5.0, randf_range(0.94, 1.02))
		if t < float(c["sn"]):
			continue
		var cukurda: bool = (c["ulasilmaz"] as Callable).is_valid() and bool((c["ulasilmaz"] as Callable).call())
		if not cukurda and await getir(host, ayar):
			sonuc = "getirildi"
			break
		deneme += 1 if not cukurda else 0
		cukur += 1 if cukurda else 0
		yazili = false
		t = float(c["sn"]) - 4.0
		if (deneme >= 2 or cukur >= 5) and (c["son_care"] as Callable).is_valid() and is_instance_valid(pl) and bool(dis.call()):
			await (c["son_care"] as Callable).call()
			sonuc = "son_care"
			break
	if is_instance_valid(hud) and is_instance_valid(pl):
		hud.set_objective("")
		pl.frozen = donuk
	return sonuc


static func _yeri(c: Dictionary) -> Vector3:
	return (c["yer"] as Callable).call() if c["yer"] is Callable else c["yer"]


static func getir(host: Node3D, ayar: Dictionary) -> bool:
	var pl := host.get_tree().get_first_node_in_group("player") as Player
	if pl == null or Stage.fast():
		return false
	var n: Node = (load(YOL) as GDScript).new()
	n.name = "GeriCagir"
	n.a = AYAR.merged(ayar, true)
	n.player = pl
	n.process_priority = 100      # kişilerin kendi pozundan sonra: elleri oyuncunun kolunda kalır
	host.add_child(n)
	var oldu: bool = await n._getir()
	if is_instance_valid(n):
		n.queue_free()
	return oldu


# ------------------------------------------------------------------ gidip getirme

func _dis() -> bool:
	return bool((a["disarida"] as Callable).call())


func _mesgul() -> bool:
	var f: Callable = a["mesgul"]
	return f.is_valid() and bool(f.call())


func _al(on: bool) -> void:
	var f: Callable = a["al"]
	if f.is_valid():
		f.call(on)


func _getir() -> bool:
	for e in a["erler"]:
		if _er.size() < 2 and is_instance_valid(e) and (e as Node3D).is_visible_in_tree() and not Stage.dovuste(e) and not e.has_meta("corpse"):
			_er.append(e)
	if _er.is_empty():
		return false
	_al(true)
	await get_tree().process_frame
	if _mesgul():      # tam o anda dövüş başladı
		_al(false)
		return false
	_hud = get_tree().get_first_node_in_group("hud") as Hud
	_hedef_yaz()
	var hz: Callable = a["hazirla"]
	for e: Node3D in _er:
		_ev.append([e.global_position, e.global_rotation.y, e.get("look_target")])
		e.set("look_target", null)
		if hz.is_valid():
			hz.call(e, true)
	Audio.sfx_at("bagir", _er[0].global_position + Vector3(0, 1.6, 0), 3.0, 1.05)
	_kosuyor = true
	for i in _er.size():
		_kos(i)
	var t := 0.0
	var ilk := 0.0
	var vardi := false
	while t < 26.0:
		await get_tree().process_frame
		if not is_instance_valid(player):
			return false
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		if not _yazildi:
			_hedef_yaz()
		if not _dis():
			break
		var n := _er.filter(func(e) -> bool: return _yaninda(e)).size()
		if n == 0:
			ilk = 0.0
			continue
		if player.ladder != null:      # merdivende asılı: ayağından tutup aşağı çekerler
			player._ladder_t = maxf(0.0, player._ladder_t - 2.4 * dt)
			if player._ladder_t <= 0.05:
				player.ladder = null
				player._ladder_cool = 1.5
			continue
		ilk += dt
		if (n == _er.size() or ilk > 1.2) and player.is_on_floor() and not player.is_down:
			vardi = true
			break
	_kosuyor = false
	var oldu := not _dis()
	if vardi:
		oldu = await _gotur()
	if not is_instance_valid(self) or not is_inside_tree():
		return oldu
	for i in _er.size():
		if is_instance_valid(_er[i]):
			_eve(_er[i], _ev[i], a["yol"], a["zemin"], hz)
	_al(false)
	if is_instance_valid(_hud):
		_hud.hedef_birak(self)      # bölümün kendi hedefi geri gelir (içeri alındıktan sonra da "seni almaya geliyor" yazıyordu)
	return oldu


## "Seni almaya geliyorlar": bölümün hedefini silmez, araya girer. Satır başka işteyse (dövüşün kendi yazısı) bitince yazılır
func _hedef_yaz() -> void:
	if not is_instance_valid(_hud) or str(a["yazi_getir"]) == "":
		_yazildi = true
		return
	_hud.hedef_tut(self)
	_yazildi = _hud._hedef_tutan == get_instance_id()
	_hud.hedef_tutan_yaz(self, str(a["yazi_getir"]), _yeri(a))


func _uzak(e: Node3D) -> float:
	return Vector2(e.global_position.x - player.global_position.x, e.global_position.z - player.global_position.z).length()


func _yaninda(e: Node3D) -> bool:
	var dy := player.global_position.y - e.global_position.y
	return is_instance_valid(e) and _uzak(e) < 1.8 and (absf(dy) < 1.3 or player.ladder != null)


func _yolu(p: Vector3, q: Vector3) -> Array:
	var f: Callable = a["yol"]
	return f.call(p, q) if f.is_valid() else [q]


## Oyuncuya koşar; oyuncu yer değiştirdikçe yolu yenilenir
func _kos(i: int) -> void:
	var e: Node3D = _er[i]
	while _kosuyor and is_instance_valid(e) and is_instance_valid(player) and is_inside_tree():
		if _yaninda(e):
			var d := player.global_position - e.global_position
			e.global_rotation.y = lerp_angle(e.global_rotation.y, atan2(d.x, d.z), minf(1.0, get_process_delta_time() * 9.0))
			await get_tree().process_frame
			continue
		var o := player.global_position
		_hedef[i] = o
		var geri := Vector3(e.global_position.x - o.x, 0, e.global_position.z - o.z).normalized()
		var yer := o + geri * 0.9 + geri.cross(Vector3.UP) * (0.5 if i == 0 else -0.5)
		await YolKosu.kos(e, _yolu(e.global_position, yer), {"oyuncu": player, "zemin": a["zemin"], "hiz": a["kos"], "pay": 0.8,
			"sur": func() -> bool: return _kosuyor and is_instance_valid(player) and not _yaninda(e) and player.global_position.distance_to(_hedef[i]) < 2.5})
		if not is_inside_tree():
			return
		await get_tree().process_frame


## Kollarından tutup yürütürler: gövde yolu izler, bakış oyuncunun
func _gotur() -> bool:
	var yol := _yolu(player.global_position, a["varis"])
	_ileri = _duz(yol[0] - player.global_position).normalized()
	var sag := _ileri.cross(Vector3.UP)
	if _er.size() == 2:      # herkes durduğu yandan tutar
		var s0: float = (_er[0].global_position - player.global_position).dot(sag)
		var s1: float = (_er[1].global_position - player.global_position).dot(sag)
		_yan = [-1.0, 1.0] if s0 <= s1 else [1.0, -1.0]
	for e: Node3D in _er:
		e.set_meta("stage_walk", true)
	var kip := player.move_mode
	var inmez := player.merdiven_yok
	var bos_el := player.free_hold == Vector3.INF
	player.merdiven_yok = true
	player.script_velocity = Vector3.ZERO
	player.move_mode = "script"
	_tutuyor = true
	Audio.sfx("cloth", -5.0, 0.85)
	player.shake(0.2)
	var bak := player.global_position + _ileri * 4.0 + Vector3(0, 1.45, 0)
	Stage.oyuncu_don(player, bak, 0.6)
	var v := 0.0
	var t := 0.0
	var i := 0
	var takili := 0.0
	var dolandi := false
	var oldu := true
	while i < yol.size():
		if not is_instance_valid(player):
			return false
		var d := _duz(yol[i] - player.global_position)
		if d.length() < 0.35:
			i += 1
			dolandi = false
			continue
		if t > 0.35:      # önce tutarlar, sonra yürürler
			v = move_toward(v, float(a["yuru"]), player.get_physics_process_delta_time() * 5.0)
		player.script_velocity = d.normalized() * v
		var once := player.global_position
		await get_tree().physics_frame
		if not is_instance_valid(player) or not is_inside_tree():
			return false
		if get_tree().paused:
			continue
		var dt := player.get_physics_process_delta_time()
		t += dt
		_ileri = _ileri.slerp(d.normalized(), minf(1.0, dt * 5.0)).normalized() if _ileri.dot(d.normalized()) > -0.95 else d.normalized()
		if bos_el and _ileri.dot(-player.global_basis.z) > 0.6:
			player.sol_tut(TUT)
		elif bos_el:
			player.free_hold = Vector3.INF
		takili = takili + dt if v > 1.0 and _duz(player.global_position - once).length() < v * dt * 0.15 else 0.0
		if takili > 0.45:
			if dolandi:
				oldu = false
				break
			dolandi = true
			takili = 0.0
			var ara: Array = Stage._dolas(player, player.global_position, yol[i], Callable(), true)
			yol = ara + yol.slice(i + 1)
			i = 0
		if t > 30.0:
			oldu = false
			break
	_tutuyor = false
	if is_instance_valid(player):
		player.script_velocity = Vector3.ZERO
		player.move_mode = kip
		player.merdiven_yok = inmez
		if bos_el:
			player.free_hold = Vector3.INF
		player.odak_yenile()
	return oldu and not _dis()


## Tutanlar oyuncunun iki yanında, yarım adım önünde gider; elleri kolunda
func _process(dt: float) -> void:
	if not _tutuyor or not is_instance_valid(player):
		return
	var sag := _ileri.cross(Vector3.UP)
	var z: Callable = a["zemin"]
	for i in _er.size():
		var e: Node3D = _er[i]
		if not is_instance_valid(e) or Stage.dovuste(e):
			continue
		e.set_meta("stage_walk", true)      # yarıda kesilen koşusu (_kos) işareti sonradan kaldırıyordu
		var s: float = _yan[i]
		var h := player.global_position + _ileri * float(ONDE[0 if s < 0.0 else 1]) + sag * s * YANDA
		var d := _duz(h - e.global_position)
		var q := e.global_position + d.limit_length(7.0 * dt)
		var y: float = float(z.call(q.x, q.z)) if z.is_valid() else player.global_position.y
		q.y = move_toward(q.y, y, 5.0 * dt)
		e.global_position = q
		e.global_rotation.y = lerp_angle(e.global_rotation.y, atan2(_ileri.x, _ileri.z), minf(1.0, dt * 9.0))
		if d.length() > 0.45:
			continue
		var kol := player.global_position + sag * s * 0.25 + _ileri * 0.12 + Vector3(0, 1.14, 0)
		var fh: Node3D = player.free_hand
		if s < 0.0 and player.free_hold != Vector3.INF and fh != null and fh.is_visible_in_tree():
			kol = fh.global_transform * Vector3(0, 0, 0.03)      # çekilen sol bilek görünür
		Stage.grip(e, null, [kol], {"r": 0.034})


static func _eve(e: Node3D, ev: Array, yol: Callable, zemin: Callable, hazirla: Callable) -> void:
	var kat := []
	kat = yol.call(e.global_position, ev[0]) if yol.is_valid() else [ev[0]]
	await YolKosu.kos(e, kat, {"oyuncu": e.get_tree().get_first_node_in_group("player"), "zemin": zemin, "hiz": 3.6})
	if not is_instance_valid(e) or not e.is_inside_tree() or Stage.dovuste(e):
		return
	if hazirla.is_valid():
		hazirla.call(e, false)
	if e.get("look_target") == null:
		e.set("look_target", ev[2] if is_instance_valid(ev[2]) else null)
	var r0 := e.global_rotation.y
	e.create_tween().tween_method(func(k: float) -> void:
		if not Stage.dovuste(e):
			e.global_rotation.y = lerp_angle(r0, float(ev[1]), k), 0.0, 1.0, 0.4)


static func _duz(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
