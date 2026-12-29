extends Node
## DENİZE DÜŞ (ortak parça): gemiden suya düşen ya da küpeşteden atlayan oyuncu yüzer; tayfadan iki kişi küpeşteye gelir, halat atar, onu
## yukarı çeker. Kararma ve ışınlanma yok. Yüzerken serbesttir; yalnız ipte çekilirken (1-4 sn) gövdesi ipe bağlıdır, etrafına bakar.
##   const DenizeDus := preload("res://scripts/level/denize_dus.gd")
##   _dus = DenizeDus.kur(self, player, hud, {"gemi": ship, "yer": _cekme_yeri, "tayfa": _halatcilar})
##   await _dus.guvertede()      # sözden, seçimden, dövüşten, kararmadan önce: sudaysa hemen çekilir, güverteye basana dek beklenir
## yer: (oyuncunun gemideki yeri) -> çekileceği yer, geminin yerelinde: {"ip": küpeştenin dış kenarı (halat buradan aşar), "dis": dışa
## bakan birim yön, "ayak": [tayfanın ayak yükseklikleri; ilki küpeştenin dibindeki], "ic": güvertede basacağı yer}
## tayfa: (yer) -> en çok iki Person (işlerini bölüm bıraktırır; dönüşlerini "tayfa_birak" yapar, yoksa eski yer ve işlerine dönerler)
## Gemi yürürken de çalışır: bütün noktalar geminin yerelindedir. Botta kimse düşmez.
## Kendi düşüşünü yöneten bölüm (17: düşen donar, 2 sn sonra çekilir) "kendi": false verir, parçaları tek tek çağırır: batti, yuzeye, cek.

const Su := preload("res://scripts/player/su.gd")
const IpElleri := preload("res://scripts/player/ip_elleri.gd")

signal dustu
signal cekildi
signal bitti                     # suda ya da ipte işi bitti (çekildi, kendisi çıktı, bölüm aldı)

const AYAR := {
	"gemi": null,
	"su": 0.0,                   # su yüzü (dünya y)
	"kendi": true,               # suya girişi kendisi anlar
	"acik": Callable(),          # () -> bool: şu an düşülebilir mi (yoksa her zaman)
	"yer": Callable(),
	"tayfa": Callable(),
	"tayfa_birak": Callable(),   # (kişi)
	"soz_at": [],                # halat atılırken: [konuşan, söz]
	"soz_son": [],               # güverteye çıkınca, bir kez: [konuşan, söz]
	"yuzme_sn": 22.0,            # bu kadar yüzen halatı kendi tutar, çekilir
	"menzil": 14.0,              # düştüğü yerden bu kadar açılanı akıntı geri iter
	"suyol": Callable(),         # (suda bulunduğu yer) -> [ara noktalar], geminin yerelinde: araya giren tekneyi dolaşarak halata yüzer
	"aralik": 1.5,               # halata bordanın bu kadar açığından gelir (yandaki tekne yapışıksa 0)
}
const EK := 0.24                 # tayfanın sağ yanından geçen halatın gövdeden uzaklığı
const TUTMA := 1.5               # halata bu kadar yaklaşan tutunabilir (m)
const TIRMAN := 1.75             # ipte yükselme hızı (m/sn)

var ayar := {}
var hal := ""                    # "" güvertede · "suda" · "ipte"
var player: Player
var hud: Hud
var gemi: Node3D

var _su: Node
var _sn := 0.0
var _acele := false
var _yer := {}
var _adam: Array = []
var _el: Array[Node3D] = []      # tayfanın halatı tuttuğu yer (geminin çocuğu; çekerken ileri geri gider, eller ve halat ona bağlı)
var _halat: MeshInstance3D
var _atis := 0.0                 # halatın atılışı (0..1)
var _no := 0                     # atış sırası: yarıda kalan bekleyişler eskisini bilir
var _ters := 0.0
var _ip_el: Node3D
var _tw: Tween
var _son_yer := Vector3.INF
var _soz_dendi := false
var _fare := 0.0
var _basti := false              # oyuncu gemiye bir kez bastı: bölüm onu yerine koymadan önceki düşüş sayılmaz


static func kur(host: Node3D, p_player: Player, p_hud: Hud, p_ayar: Dictionary) -> Node:
	var n: Node = (load("res://scripts/level/denize_dus.gd") as GDScript).new()
	n.set("ayar", (AYAR as Dictionary).merged(p_ayar, true))
	n.set("player", p_player)
	n.set("hud", p_hud)
	n.set("gemi", p_ayar.get("gemi"))
	n.name = "DenizeDus"
	host.add_child(n)
	return n


func _ready() -> void:
	process_physics_priority = 10      # oyuncunun adımından sonra, Su'dan (20) önce


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() > 1.5:
		_fare = 1.2


# ================================================================ suya giriş, yüzüş

func _physics_process(d: float) -> void:
	if not ayar["kendi"] or not is_instance_valid(player) or not is_instance_valid(gemi) or not player.is_inside_tree():
		return
	if hal == "":
		if _dustu_mu():
			_basla()
	elif hal == "suda":
		_suda(d)


func _dustu_mu() -> bool:
	if not _basti:
		_basti = player.is_on_floor() and player.global_position.y > float(ayar["su"]) + 0.3 and player.global_position.distance_to(gemi.global_position) < 40.0
		return false
	if player.global_position.y > float(ayar["su"]) - 0.35 or player.pinned or player.floating or player.ladder != null or player.is_on_floor() or not player.gravity_on:
		return false
	var a: Callable = ayar["acik"]
	return not a.is_valid() or bool(a.call())


func _basla() -> void:
	if not is_instance_valid(_su):
		_su = Su.kur(self, float(ayar["su"]), {"kendi": false, "is": true, "kenar": 0.5, "menzil": ayar["menzil"], "cikis": func() -> Array: return [dip()]})
	_yer = (ayar["yer"] as Callable).call(gemi.to_local(player.global_position))
	if not _su.call("basla"):      # geminin altına kaydı: yüzdürülemiyor, halat hemen gelir
		if player.global_position.y > float(ayar["su"]) - 2.0:
			return
		_acele = true
		player.floating = true
		player.gravity_on = false
	hal = "suda"
	_sn = 0.0
	_ters = 0.0
	_son_yer = player.global_position
	hud.hedef_tut(self)
	_tayfa_gel()
	dustu.emit()


func _suda(d: float) -> void:
	_sn += d
	var q := player.global_position
	if q.distance_to(_son_yer) > 8.0:      # bölüm oyuncuyu aldı, başka yere koydu
		_bitir(true)
		return
	_son_yer = q
	if player.pinned:      # bölüm onu bir yere bağladı
		player.floating = false
		_bitir(true)
		return
	if not bool(_su.get("yuzuyor")) and not _acele and not player.floating:      # kıyıya, iskeleye, kayığa kendisi çıktı
		_bitir(true)
		return
	var hazir := _atis >= 1.0
	var u := Vector2(q.x - dip().x, q.z - dip().z).length()
	_su.set_physics_process(not (player.frozen and u < 1.7))      # donmuş oyuncu halatın dibine vardı: orada bekler (Su burayı kıyı sanıp çıkarırdı)
	if hazir:
		# Geminin öbür yanına yüzdüyse halat da o yana geçer
		var y: Dictionary = (ayar["yer"] as Callable).call(gemi.to_local(q))
		_ters = _ters + d if u > 5.0 and (y["ip"] as Vector3).distance_to(_yer["ip"]) > 1.0 else 0.0
		if _ters > 1.2:
			_ters = 0.0
			_yer = y
			_tayfa_gel()
			return
		hud.hedef_tutan_yaz(self, tr("UI_DENIZ_HALAT"), dip() + Vector3(0, 0.5, 0), 0.6)
		if u < TUTMA:
			hud.set_prompt(tr("UI_PROMPT_DENIZ_TUT"))
			if Input.is_action_just_pressed("interact"):
				_ipe()
				return
		elif hud.prompt_text() == GameState.istem_text(tr("UI_PROMPT_DENIZ_TUT")):
			hud.set_prompt("")
	if (hazir or _sn > 4.0) and (_acele or player.frozen or _sn > float(ayar["yuzme_sn"])):
		_ipe()


## Oyuncu güvertede değilse çekilene dek bekler. Denizde değil ama gemide de değilse (düşüyor, başka gemide) "disarida" ayarı bilir
func guvertede() -> void:
	var t := 0.0
	while is_inside_tree() and is_instance_valid(player) and (hal != "" or _disarida()):
		_acele = true
		await get_tree().physics_frame
		if not get_tree().paused:
			t += get_physics_process_delta_time()
		if t > 30.0:      # hiçbir yol açılmadı: oyun durmasın
			push_warning("DENIZE_DUS cekilemedi hal=%s yer=%s" % [hal, player.global_position])
			var y := _yer if not _yer.is_empty() else ((ayar["yer"] as Callable).call(gemi.to_local(player.global_position)) as Dictionary)
			player.global_position = gemi.to_global(y["ic"])
			_bitir(false)
			break
	_acele = false


## Bölüm oyuncuyu hemen geri alacak (kararmanın altında yeni sahne kurarken): yüzme, ip ve bağ bırakılır, tayfa işine döner
func birak() -> void:
	if hal != "":
		_bitir(false)


func _disarida() -> bool:
	var c: Callable = ayar.get("disarida", Callable())
	if c.is_valid():
		return bool(c.call())
	return player.global_position.y < float(ayar["su"]) - 0.35 and not player.pinned


## Yürüyen geminin güvertesindeki serbest oyuncu gemiyle gider (kaydırılan geminin çarpışması onu taşımaz, güverte altından akardı).
## Bölüm gemiyi yürüttüğü karede, eski yerini vererek çağırır
func tasi(eski: Transform3D) -> void:
	if hal != "" or player.pinned or player.floating or _disarida():
		return
	var l := eski.affine_inverse() * player.global_position
	if absf(l.x) > 6.0 or absf(l.z) > 16.0:
		return
	player.global_position = gemi.global_transform * l
	player.rotation.y += wrapf(gemi.global_rotation.y - eski.basis.get_euler().y, -PI, PI)


## Baş suyun altında mı (gece ışıktan böyle kaçılır)
func altta() -> bool:
	return hal == "suda" and player.camera.global_position.y < float(ayar["su"]) - 0.02


## DON.kumsal'ın ağı sudan 3,6 m ötede, 0,9 m derinde biter; kenarı yüzenin göğsüne gelen bir duvardı (kıyıya yüzen 45 sn orada takılıyordu).
## Oradan derine inen görünmez dip: yüzen ona varınca ayağa kalkar, yürüyüp çıkar. z_uc: ağın bittiği yer (z_su + 3,6), kot: su yüzü
static func kumsal_dibi(host: Node3D, x0: float, x1: float, z_uc: float, kot: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "KumsalDibi"
	b.set_meta("ground", true)
	var k := ConvexPolygonShape3D.new()
	var p := PackedVector3Array()
	for x: float in [x0, x1]:
		for q: Vector2 in [Vector2(-2.5, -0.9), Vector2(-0.1, -0.9), Vector2(4.4, -2.1), Vector2(4.4, -2.9), Vector2(-2.5, -2.9)]:
			p.append(Vector3(x, kot + q.y, z_uc + q.x))
	k.points = p
	var cs := CollisionShape3D.new()
	cs.shape = k
	b.add_child(cs)
	host.add_child(b)
	return b


## Halatın sudaki ucu (dünya)
func dip() -> Vector3:
	var p := gemi.to_global((_yer["ip"] as Vector3) + (_yer["dis"] as Vector3) * 0.08)
	return Vector3(p.x, float(ayar["su"]) - 0.5, p.z)


# ================================================================ tayfa ve halat

func _tayfa_gel() -> void:
	_no += 1
	var no := _no
	_atis = 0.0
	_halat_sil()
	var c: Callable = ayar["tayfa"]
	var ayak: Array = _yer["ayak"]
	var eski := _adam
	_adam = []
	for p: Node3D in (c.call(_yer) if c.is_valid() else []):
		if is_instance_valid(p) and _adam.size() < ayak.size():
			_adam.append(p)
	for p: Node3D in eski:
		if is_instance_valid(p) and not p in _adam:
			_don(p)
	var dis: Vector3 = _yer["dis"]
	var sag := dis.cross(Vector3.UP)
	var son := 0.0
	_eller_sil()
	for k in _adam.size():
		var p: Node3D = _adam[k]
		if not p.has_meta("dus_ev"):
			p.set_meta("dus_ev", [p.position, p.rotation.y, p.get("activity"), p.get("look_target")])
		var a: Vector3 = _yer["ip"]
		var ic := 0.62 + 0.95 * k
		var el := Node3D.new()
		el.name = "HalatEli%d" % k
		gemi.add_child(el)
		el.position = Vector3(a.x, float(ayak[k]) + 1.0, a.z) - dis * (ic - 0.18)
		_el.append(el)
		son = maxf(son, _yuru(p, Vector3(a.x, float(ayak[k]), a.z) - dis * ic - sag * EK, dis))
	await get_tree().create_timer(maxf(son, 0.3) + 0.1, false).timeout
	if no != _no or hal != "suda" or not is_instance_valid(gemi):
		return
	for k in _adam.size():
		var p: Node3D = _adam[k]
		if is_instance_valid(p):
			if p.has_method("set_activity"):
				p.call("set_activity", "stretch_pull")
			Stage.grip_hold(p, _el[k], [dis * -0.17 + Vector3(0, -0.05, 0), dis * 0.17 + Vector3(0, 0.03, 0)], -1.0, 0.0, {"r": 0.022, "eksen": dis})
	var soz: Array = ayar["soz_at"]
	if soz.size() > 1 and not hud.is_talking():
		hud.bark(soz[0], soz[1], 2.0, true)
	Audio.sfx("ip_sur", 1.0, 1.07)
	_halat = Stage.rope(get_parent() as Node3D, gemi.to_global(_yer["ip"]), dip(), 0.0, 0.022)
	var tw := create_tween()
	tw.tween_property(self, "_atis", 1.0, 0.05 if Stage.fast() else 0.5)
	tw.tween_callback(func() -> void:
		if no == _no and hal == "suda":
			var y := Vector3(dip().x, float(ayar["su"]), dip().z)
			Vfx.water_ring(get_parent(), y, float(ayar["su"]), 0.2, 1.1, 1.0, 0.4)
			Audio.sfx("splash", -14.0, 1.2))


## Kişi güvertede verilen yere yürür (geminin yerelinde), dışa döner. Döner: süre
func _yuru(p: Node3D, yer: Vector3, bak: Vector3) -> float:
	var ata := p.get_parent() as Node3D
	var h := ata.to_local(gemi.to_global(yer))
	var yon := ata.global_basis.inverse() * (gemi.global_basis * bak)
	var aci := atan2(yon.x, yon.z)
	if p.has_method("set_activity"):
		p.call("set_activity", "")
	if "look_target" in p:
		p.set("look_target", null)
	if Stage.fast():
		p.position = h
		p.rotation.y = aci
		return 0.0
	var v := h - p.position
	var sn := clampf(Vector2(v.x, v.z).length() / 2.6, 0.1, 2.2)
	var tw := p.create_tween()
	if Vector2(v.x, v.z).length() > 0.3:
		tw.tween_property(p, "rotation:y", p.rotation.y + wrapf(atan2(v.x, v.z) - p.rotation.y, -PI, PI), 0.15)
		tw.tween_property(p, "position", h, sn)
	else:
		p.position = h
	tw.tween_callback(func() -> void: p.create_tween().tween_property(p, "rotation:y", p.rotation.y + wrapf(aci - p.rotation.y, -PI, PI), 0.2))
	p.set_meta("dus_yer", h)
	return sn + 0.35


func _don(p: Node3D) -> void:
	Stage.grip_release(p)
	var ev: Array = p.get_meta("dus_ev", [])
	if p.has_meta("dus_ev"):
		p.remove_meta("dus_ev")
	var c: Callable = ayar["tayfa_birak"]
	if c.is_valid():
		c.call(p)
	elif not ev.is_empty() and (not p.has_meta("dus_yer") or p.position.distance_to(p.get_meta("dus_yer")) < 0.7):      # bölüm bu arada başka yere yolladıysa karışılmaz
		if p.has_method("set_activity"):
			p.call("set_activity", "")
		var tw := p.create_tween()
		var v: Vector3 = (ev[0] as Vector3) - p.position
		if Vector2(v.x, v.z).length() > 0.2:
			tw.tween_property(p, "rotation:y", p.rotation.y + wrapf(atan2(v.x, v.z) - p.rotation.y, -PI, PI), 0.2)
			tw.tween_property(p, "position", ev[0], maxf(0.3, v.length() / 1.8))
		tw.tween_callback(func() -> void:
			p.rotation.y = wrapf(p.rotation.y, -PI, PI)
			p.create_tween().tween_property(p, "rotation:y", p.rotation.y + wrapf(float(ev[1]) - p.rotation.y, -PI, PI), 0.25)
			if ev[3] is Node3D and is_instance_valid(ev[3]):
				p.set("look_target", ev[3])
			if p.has_method("set_activity"):
				p.call("set_activity", String(ev[2])))


func _halat_sil() -> void:
	if is_instance_valid(_halat):
		_halat.queue_free()
	_halat = null


func _eller_sil() -> void:
	for e in _el:
		if is_instance_valid(e):
			e.queue_free()
	_el = []


## Halat: güvertedeki artan uç, tayfanın elleri, küpeştenin kenarı, suya inen uç (atılırken elden suya bir yayla uzar)
func _halat_ciz() -> void:
	if not is_instance_valid(_halat):
		return
	var dis: Vector3 = _yer["dis"]
	var kenar: Vector3 = (_yer["ip"] as Vector3) + Vector3(0, 0.025, 0)
	var p: Array = []
	for k in range(_adam.size() - 1, -1, -1):
		if k >= _el.size() or not is_instance_valid(_el[k]):
			continue
		var e := _el[k].position
		if p.is_empty():
			var y := float((_yer["ayak"] as Array)[k])
			p.append(gemi.to_global(Vector3(e.x, y + 0.03, e.z) - dis * 0.75))
			p.append(gemi.to_global(Vector3(e.x, y + 0.04, e.z) - dis * 0.42))
		p.append(gemi.to_global(e - dis * 0.17 + Vector3(0, -0.05, 0)))
		p.append(gemi.to_global(e + dis * 0.17 + Vector3(0, 0.03, 0)))
	var kd := gemi.to_global(kenar)
	var uc := dip()
	# Atılırken önce küpeştenin üstünden dışarı, sonra suya (düz gidince ip gövdenin içinden geçiyordu)
	var o := gemi.to_global(kenar + dis * 0.6 + Vector3(0, 0.35, 0))
	var b := o.lerp(uc, pow(clampf((_atis - 0.35) / 0.65, 0.0, 1.0), 1.4))
	if _atis >= 0.35 and b.y < kd.y - 0.1:
		p.append(gemi.to_global(kenar - dis * 0.12))
		p.append(kd)
		p.append(gemi.to_global(kenar + dis * 0.08 + Vector3(0, -0.07, 0)))
		p.append(b)
	else:
		var a: Vector3 = p[p.size() - 1] if not p.is_empty() else kd
		p.append_array(Stage.sag_points(a, a.lerp(b, clampf(_atis / 0.35, 0.0, 1.0)), -0.2, 6).slice(1))
	Stage.rope_to(_halat, p)


# ================================================================ ipte

## Halata tutunur: suda ipin dibine gelir, tayfa çeker, el el yukarı çıkar, küpeşteyi aşar, güverteye basar
func _ipe() -> void:
	hal = "ipte"
	if hud.prompt_text() == GameState.istem_text(tr("UI_PROMPT_DENIZ_TUT")):
		hud.set_prompt("")
	hud.hedef_tutan_yaz(self, "")
	player.pinned = true
	player.velocity = Vector3.ZERO
	if bool(_su.get("yuzuyor")):
		_su.call("_birak", true)
	_su.queue_free()
	_su = null
	player.gravity_on = true
	var kot := float(ayar["su"])
	var dis: Vector3 = _yer["dis"]
	var sag := dis.cross(Vector3.UP)
	var ip: Vector3 = _yer["ip"]
	var hz := 0.05 if Stage.fast() else 1.0
	var asagi := gemi.to_local(Vector3(0, kot - Player.EYE + Su.GOZ, 0) + gemi.global_position * Vector3(1, 0, 1)).y
	var alt := Vector3(ip.x, asagi, ip.z) + dis * 0.44
	var acik := alt + dis * float(ayar["aralik"])
	var ust := Vector3(ip.x, ip.y - 0.75, ip.z) + dis * 0.44
	var asar := Vector3(ip.x, ip.y + 0.1, ip.z) + dis * 0.1 + sag * 0.3
	var ic: Vector3 = _yer["ic"]
	var bas := gemi.to_local(player.global_position)
	# Yüzerken gittiği yere, ipin dibinde yukarıya, küpeşteyi aşarken güverteye bakar (yüzerken de göğe bakıyor, güvertede öyle kalıyordu)
	_bak_l = alt + Vector3(0, Player.EYE + 0.15, 0)
	bak(func() -> Vector3: return gemi.to_global(_bak_l), 3.0)
	_tw = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var sy: Callable = ayar["suyol"]
	for q: Vector3 in (sy.call(bas) if sy.is_valid() else []):
		var n := Vector3(q.x, asagi, q.z)
		_tw.tween_callback(func() -> void: _bak_l = n + (n - bas).normalized() * 3.0 + Vector3(0, Player.EYE + 0.15, 0))
		_git(bas, n, 3.4, hz, Tween.TRANS_LINEAR)
		bas = n
	_tw.tween_callback(func() -> void: _bak_l = alt - dis * 0.6 + Vector3(0, Player.EYE + 0.5, 0))
	if float(ayar["aralik"]) > 0.0 and Vector2(bas.x - alt.x, bas.z - alt.z).length() > 2.2:
		_git(bas, acik, 3.4, hz)
		_git(acik, alt, 2.6, hz)
	else:
		_git(bas, alt, 2.6, hz)
	_tw.tween_callback(func() -> void:
		_bak_l = Vector3(ip.x, ip.y + 0.9, ip.z) - dis * 1.4
		player.floating = false
		player.su_y = INF
		hud.set_underwater(false)
		Audio.sfx("dok", -1.0, 1.07)
		var y := Vector3(player.global_position.x, kot, player.global_position.z)
		Vfx.water_ring(get_parent(), y, kot, 0.4, 2.2, 1.6, 0.45)
		Vfx.water_drops(get_parent(), y, kot, 10)
		_ip_el = IpElleri.kur(player, gemi.to_global(ip + dis * 0.08), dip())
		Audio.sfx("bez", 2.5, 0.93))
	_git(alt, ust, TIRMAN, hz, Tween.TRANS_LINEAR)
	_tw.tween_callback(func() -> void:
		if is_instance_valid(_ip_el):
			_ip_el.call("birak")
		_bak_l = ic - dis * 2.5 + Vector3(0, Player.EYE - 0.25, 0))
	_git(ust, asar, 1.7, hz)
	_git(asar, ic, 2.6, hz)
	await _tw.finished
	if hal != "ipte" or not is_instance_valid(player):
		return
	_bitir(false)
	_guverte_hissi(gemi.to_global(ic).y)
	var soz: Array = ayar["soz_son"]
	if soz.size() > 1 and not _soz_dendi and not hud.is_talking():
		_soz_dendi = true
		hud.bark(soz[0], soz[1], 3.0)
	cekildi.emit()


func _git(a: Vector3, b: Vector3, hiz: float, hz: float, tr_ := Tween.TRANS_SINE) -> void:
	_tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(player) or not is_instance_valid(gemi):
			return
		if _son_yer != Vector3.INF and player.global_position.distance_to(_son_yer) > 4.0:      # bölüm oyuncuyu aldı
			_bitir(true)
			return
		player.global_position = gemi.to_global(a.lerp(b, t))
		_son_yer = player.global_position, 0.0, 1.0, maxf(a.distance_to(b) / hiz, 0.15) * hz).set_trans(tr_).set_ease(Tween.EASE_IN_OUT)


## alindi: oyuncu artık bölümün; konumuna ve bağına dokunulmaz
func _bitir(alindi: bool) -> void:
	if _tw and _tw.is_valid():
		_tw.kill()
	_tw = null
	_no += 1
	if is_instance_valid(_ip_el):
		_ip_el.call("birak")
	if is_instance_valid(_su):
		if bool(_su.get("yuzuyor")):
			_su.call("_birak", alindi)
		_su.queue_free()
	_su = null
	player.gravity_on = true
	player.floating = false
	player.su_y = INF
	if hal == "ipte" or not alindi:
		player.pinned = false
		player.velocity = Vector3.ZERO
	if hud.prompt_text() == GameState.istem_text(tr("UI_PROMPT_DENIZ_TUT")):
		hud.set_prompt("")
	hud.hedef_birak(self)
	hal = ""
	_son_yer = Vector3.INF
	bakma(0.3)
	_halat_topla()
	bitti.emit()


## Tayfa halatı toplar, işine döner
func _halat_topla() -> void:
	var no := _no
	if not Stage.fast() and is_instance_valid(_halat):
		await get_tree().create_timer(0.6, false).timeout
	if no != _no:
		return
	_halat_sil()
	for p in _adam:
		if is_instance_valid(p):
			_don(p)
	_adam = []
	_eller_sil()


func _process(d: float) -> void:
	_bakis_adim(d)
	if hal == "" and _halat == null:
		return
	if hal == "ipte":
		_cekis_t += d
		for k in _el.size():      # çekiş: eller ipi beline çeker, uzanır, yeniden tutar
			if is_instance_valid(_el[k]):
				var a: Vector3 = _yer["ip"]
				_el[k].position = Vector3(a.x, _el[k].position.y, a.z) - (_yer["dis"] as Vector3) * (0.44 + 0.95 * k + 0.13 * sin(_cekis_t * 5.0 - k * 0.5))
		if is_instance_valid(_ip_el):      # gemi yürüyor: tutulan ip de onunla
			var u := gemi.to_global((_yer["ip"] as Vector3) + (_yer["dis"] as Vector3) * 0.08)
			_ip_el.set("_alt", dip())
			_ip_el.set("_u", (u - dip()).normalized())
	_halat_ciz()


var _cekis_t := 0.0
var _bak_l := Vector3.ZERO       # ipe giderken ve ipte bakılan yer (geminin yereli)


# ================================================================ sahnesini kendi yöneten bölümün çağırdığı parçalar (17)

## Suya giriş: girilen noktanın çevresinde iki halka, kameradan 1,2 m ötede dört yanda kısa ömürlü damla. Vfx.water_entry'nin
## köpük küreleri (Vfx.splash: 0,4×boy yarıçaplı, 1,6 sn) oyuncu kendisi düşünce kameranın içinde dev küre olarak görünüyordu.
func batti(at: Vector3) -> void:
	var kot := float(ayar["su"])
	var c := Vector3(at.x, kot, at.z)
	var h := get_parent() as Node3D
	Audio.sfx("dalis", 5.5)
	Vfx.water_ring(h, c, kot, 0.5, 2.4, 1.2, 0.55)
	get_tree().create_timer(0.3, false).timeout.connect(func() -> void: Vfx.water_ring(h, c, kot, 0.9, 3.2, 1.6, 0.35))
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		Vfx.water_drops(h, c + Vector3(cos(a), 0, sin(a)) * 1.2, kot, 5)
	player.flail(1.4)                         # çırpınır (düşüş hareketsizdi)
	hud.set_underwater(true)                  # suyun altı: boğuk (Haliç'te süzgeç hiç açılmıyordu)


## Kısa bir dalıştan sonra geminin yanında, gövdeden en az `acik` m ötede yüzeye çıkar; çevresinde su köpürür
func yuzeye(acik := 5.0) -> void:
	var kot := float(ayar["su"])
	player.pinned = true
	player.velocity = Vector3.ZERO
	player.stow_hands(true)
	var p := player.global_position
	# Yüzeye gövdeden biraz açıkta çıkar: kürekçilerin başı kameranın dibine girmesin (tur 2)
	var lp := gemi.to_local(p)
	var up := gemi.to_global(Vector3(signf(lp.x) * maxf(absf(lp.x) + 1.4, acik), 0.0, lp.z))
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector3(p.x, kot - Player.EYE - 0.7, p.z), 0.05 if Stage.fast() else 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_property(player, "global_position", Vector3(up.x, kot - Player.EYE + 0.2, up.z), 0.05 if Stage.fast() else 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		hud.set_underwater(false)
		player.su_y = kot      # su çizgisi (scripts/player/yuzme.gd)
		player.floating = true
		Vfx.water_ring(get_parent(), Vector3(up.x, kot, up.z), kot, 0.4, 2.0, 1.4, 0.5)
		Vfx.water_drops(get_parent(), Vector3(up.x, kot, up.z), kot, 8))


## Tayfa düşeni küpeşteden çeker: sudan küpeşteye, üstünden içeri, güverteye. yol: geminin yerelinde üç nokta (küpeşte, aşma, güverte).
## Çağıran bekler; giysisinden damlar, güvertede ıslak izler kalır. Kesme yok.
func cek(yol: Array, bitince := Callable()) -> void:
	var kot := float(ayar["su"])
	Audio.sfx("bez", 2.5, 0.93)
	hud.set_underwater(false)
	var p0 := player.global_position
	var sn := [0.55, 0.3, 0.25]
	var tw := create_tween()
	for i in 3:
		var adim := tw.tween_property(player, "global_position", gemi.to_global(yol[i]), 0.05 if Stage.fast() else float(sn[i])).set_trans(Tween.TRANS_SINE)
		if i == 0:
			adim.set_ease(Tween.EASE_OUT)
			tw.tween_callback(func() -> void:
				Audio.sfx("dok", -1.0, 1.07)
				Vfx.water_ring(get_parent(), Vector3(p0.x, kot, p0.z), kot, 0.4, 2.2, 1.6, 0.45)
				Vfx.water_drops(get_parent(), Vector3(p0.x, kot, p0.z), kot, 10))
	await tw.finished
	if bitince.is_valid():
		bitince.call()
	player.floating = false
	player.velocity = Vector3.ZERO
	player.pinned = false
	player.stow_hands(false)
	_guverte_hissi(gemi.to_global(yol[2] as Vector3).y - 0.1)


func _guverte_hissi(y: float) -> void:
	Vfx.water_exit(player, func(_x: float, _z: float) -> float: return y, 6.0, player.camera)
	Audio.sfx("dus_govde", -13.5, 0.96)
	player.shake(0.3)


# ================================================================ bakış

## Bakış izleme: her karede hedefe yumuşakça döner (ani "face" sıçramaları yok). nokta: Vector3 ya da onu veren Callable. kuvvet: dönüş
## hızı; ipteyken oyuncu fareyi oynatınca kendi bakışına bırakır
var _bak_yer: Variant = null
var _bak_k := 5.0


func bak(nokta: Variant, kuvvet := 5.0) -> void:
	_bak_yer = nokta
	_bak_k = kuvvet
	_bak_no += 1


var _bak_no := 0


func bakma(sonra := 0.0) -> void:
	_bak_no += 1
	if sonra <= 0.0:
		_bak_yer = null
		return
	var no := _bak_no
	get_tree().create_timer(sonra, false).timeout.connect(func() -> void:
		if no == _bak_no:
			_bak_yer = null)


func _bakis_adim(d: float) -> void:
	_fare = maxf(0.0, _fare - d)
	if _bak_yer == null or not is_instance_valid(player) or (_fare > 0.0 and hal == "ipte"):
		return
	var n: Vector3 = (_bak_yer as Callable).call() if _bak_yer is Callable else _bak_yer
	var to := n - (player.global_position + Vector3(0, player.eye_height, 0))
	var k := clampf(d * _bak_k, 0.0, 1.0)
	player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), k)
	player.camera.rotation.x = lerpf(player.camera.rotation.x, atan2(to.y, Vector2(to.x, to.z).length()), k)
