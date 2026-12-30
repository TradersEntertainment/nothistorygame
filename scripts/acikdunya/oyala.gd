extends Node3D
## OYALAMA: nöbetçiyi yerinden etmenin üç yolu. Kandili devir (kuru ot tutuşur, koşar söndürür, kandili yerine koyar), bağlı yük
## eşeğini çöz (kaçar; peşinden gider, getirir, yeniden bağlar), taş at (düştüğü yere bakar, omuz silker). Giden nöbetçinin gözü açıktır:
## önünde duran yine görülür. İşi bitince sahnenin kendi devriyesine bırakılır, düzenek yeniden kullanılır. Süre, can, puan yazmaz.
## Kurulum:  var oy := Oyala.kur(self, player, hud, {"duyan": func() -> Array: return guards, "acik": func() -> bool: return phase == "listen"})
##           oy.kandil(yer) · oy.hayvan(yer, kaçacağı_yer) · oy.taslar(yer)      (yer: sahnenin yerelinde, zeminde)
##           devriyeyi süren sahne: `if oy.mesgul(nobetci): continue` · yakalayan nöbetçi: `oy.birak(nobetci)`
##           istemi her kare yazan sahne: `oy.istem()` boş değilse onu yazar · oy.sustur() (ara sahneden önce)
## ops: duyan (func -> [Node3D]; Asker ya da Person), acik (func -> bool: E işleri açık mı), zemin (func(x, z) -> float; yoksa ışınla)

signal ses_cikti(tur: String, yer: Vector3)
signal gitti(kisi: Node3D, tur: String)
signal dondu(kisi: Node3D, tur: String)

const Canli := preload("res://scripts/npc/canli_hayvan.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Kandil := preload("res://scripts/level/is_kandili.gd")
const Atis := preload("res://scripts/player/el_atisi.gd")
## menzil: sesi, ışığı kaç metreden fark eder · hiz: gidiş (m/sn) · dur: kaç metre kala durur · bak: orada kalma (sn)
const TUR := {
	"kandil": {"menzil": 26.0, "hiz": 3.2, "dur": 0.75, "bak": 4.2},
	"hayvan": {"menzil": 32.0, "hiz": 3.2, "dur": 1.3, "bak": 1.4},
	"tas": {"menzil": 14.0, "hiz": 2.0, "dur": 0.8, "bak": 4.5},
	"telsiz": {"menzil": 16.0, "hiz": 2.0, "dur": 1.0, "bak": 4.5},      # yere konan telsizin cızırtısı (player/telsiz.gd)
}
const IRKIL := 0.6              # duyunca durup o yana döner (sn)
const YEDEK_HIZ := 1.5          # hayvanı yederken
const ATIS_HIZ := 12.5          # taşın elden çıkışı (m/sn)
const AT_ODAK := "oyala:at"
const IP_RENK := Color("b89a6a")

var player: Player
var hud: Hud
var _ops := {}
var _yerler: Array[Dictionary] = []      # E noktaları
var _isler: Array[Dictionary] = []       # yoldaki nöbetçiler: {kim, tur, yer, kaynak, evre, t, yol, yol_h}
var _bekleyen: Array[Dictionary] = []    # duyan boş nöbetçi yoktu: ateş ve kaçan hayvan bekler
var _bekle_t := 0.0
var _elde: Node                          # eldeki taş (el_atisi.gd)
var _ucan: Array[Dictionary] = []
var _istem := ""


static func kur(sahne: Node3D, p_player: Player, p_hud: Hud, ops := {}) -> Node3D:
	var o: Node3D = load("res://scripts/acikdunya/oyala.gd").new()
	o.name = "Oyala"
	o.player = p_player
	o.hud = p_hud
	o._ops = ops
	sahne.add_child(o)
	return o


func duyar_mi() -> bool:
	return _acik()


## Yerde öten telsiz: aynı nöbetçi iki kez kanar
func duy(yer: Vector3, _alet: Node3D) -> bool:
	if not _acik() or _isler.any(func(i: Dictionary) -> bool: return i["tur"] == "telsiz"):      # bir kişi bakmaya gider, nöbet boş kalmaz
		return false
	var y := to_local(yer)
	var k := _bos("telsiz", y)
	if k == null or int(k.get_meta("telsiz_kandi", 0)) >= 2:
		return false
	k.set_meta("telsiz_kandi", int(k.get_meta("telsiz_kandi", 0)) + 1)
	return ses("telsiz", y) != null


func _ready() -> void:
	add_to_group("ses_duyar")
	player.interacted.connect(_etkilesim)
	player.focus_changed.connect(_odak)


# ================================================================ düzenekler

func _nokta(tur: String, yer: Vector3, boy: Vector3, orta: Vector3) -> Dictionary:
	var d := {"tur": tur, "id": "oyala:%d" % _yerler.size(), "yer": yer, "hal": "hazir"}
	d["e"] = Props.is_kutusu(self, d["id"], boy, yer + orta)
	_yerler.append(d)
	return d


## Fıçının üstünde yanan yağ kandili; dibinde kuru ot. yan: devrileceği yön (derece, 0 = +z)
func kandil(yer: Vector3, yan := 0.0) -> Dictionary:
	var f := Node3D.new()
	add_child(f)
	f.position = yer
	Mutfak.fici(f, Vector3.ZERO, yan, 0.82)
	var ust := 0.0
	for m in f.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		ust = maxf(ust, (f.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()).end.y)
	if ust < 0.4:
		ust = 0.78
	var d := _nokta("kandil", yer, Vector3(1.0, 1.4, 1.0), Vector3(0, 0.8, 0))
	d["ust"] = Vector3(0, ust, 0)
	d["yon"] = Vector3(sin(deg_to_rad(yan)), 0, cos(deg_to_rad(yan)))
	var k: Node3D = Kandil.kur(f, d["ust"], {"tas": Vector3.ZERO, "guc": 1.1, "menzil": 4.5})
	d["lamba"] = k
	# Dibine serilmiş kuru ot: tutuşan budur
	Mutfak.esya(f, "saman_yigini2", (d["yon"] as Vector3) * 0.75, Vector3(0.9, 0.14, 0.9), yan)
	return d


## Kazığa bağlı yük eşeği (küfeleri sırtında, çuvalları yanında). kacis: çözülünce koşacağı yer. tur: canli_hayvan.gd'de modeli açık olan
func hayvan(yer: Vector3, kacis: Vector3, tur := "esek") -> Dictionary:
	var h := Canli.kur(self, yer + Vector3(0.9, 0, 0.5), {"tur": tur, "gez": 0.0, "tepki": "yok", "yon": 70.0})
	if h == null:
		return {}
	Mutfak.direkler(self, [[yer + Vector3(0, -0.12, 0), yer + Vector3(0.02, 0.62, 0.01), 0.045, 0.1]], Color("7a5a38"), 31)
	Mutfak.cuval(self, yer + Vector3(-0.75, 0, 0.25), Vector3(0.6, 0.5, 0.5), 15.0)
	Mutfak.cuval(self, yer + Vector3(-0.7, 0, -0.45), Vector3(0.55, 0.55, 0.5), 70.0)
	var d := _nokta("hayvan", yer, Vector3(1.1, 1.4, 1.1), Vector3(0, 0.7, 0))
	d["h"] = h
	d["cins"] = tur
	d["kacis"] = kacis
	d["ev"] = yer + Vector3(0.9, 0, 0.5)
	d["ip"] = Stage.rope(self, yer + Vector3(0, 0.5, 0), yer + Vector3(0.5, 0.8, 0.3), 0.15, 0.014, IP_RENK)
	_ip(d, yer + Vector3(0, 0.5, 0), 0.25)
	return d


## Yerde bir avuç taş: biri ele alınır, bakılan yere atılır
func taslar(yer: Vector3) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = int(absf(yer.x * 13.0 + yer.z * 7.0)) + 5
	for i in 7:
		var b := r.randf_range(0.045, 0.085)
		EsyaModel.tas(self, b, yer + Vector3(r.randf_range(-0.3, 0.3), b * 0.6, r.randf_range(-0.3, 0.3)))
	return _nokta("tas", yer, Vector3(0.95, 0.6, 0.95), Vector3(0, 0.25, 0))


# ================================================================ dışarıya açık

func mesgul(kisi: Node3D) -> bool:
	for i in _isler:
		if i["kim"] == kisi:
			return true
	return false


## Nöbetçi işini bırakır (oyuncuyu yakaladı): yarım kalan ateş ya da hayvan boş nöbetçiyi bekler
func birak(kisi: Node3D) -> void:
	for i in _isler.duplicate():
		if i["kim"] == kisi:
			_isler.erase(i)
			if not i["tur"] in ["tas", "telsiz"]:
				_bekleyen.append(i)
			dondu.emit(kisi, i["tur"])


## Herhangi bir ses ya da ışık: en yakındaki boş nöbetçi bakmaya gider. Dönen: giden nöbetçi ya da null
func ses(tur: String, yer: Vector3, kaynak := {}) -> Node3D:
	ses_cikti.emit(tur, yer)
	var k := _bos(tur, yer)
	if k == null:
		if not tur in ["tas", "telsiz"]:
			_bekleyen.append({"tur": tur, "yer": yer, "kaynak": kaynak})
		return null
	_yolla(k, tur, yer, kaynak)
	return k


## Ara sahneden önce: E işleri kapanır, taş elden gider, giden nöbetçi sahneye bırakılır
func sustur() -> void:
	_tasi_birak()
	_bekleyen.clear()
	for i in _isler.duplicate():
		_isler.erase(i)
		dondu.emit(i["kim"], i["tur"])
	_yaz("")


func istem() -> String:
	return _istem


func elde_tas() -> bool:
	return is_instance_valid(_elde)


# ================================================================ E

func _acik() -> bool:
	return not player.frozen and (not _ops.has("acik") or bool((_ops["acik"] as Callable).call()))


func _nokta_of(id: String) -> Dictionary:
	for d in _yerler:
		if d["id"] == id:
			return d
	return {}


func _odak(id: String) -> void:
	var t := ""
	if _acik():
		if id == AT_ODAK:
			t = tr("UI_OYALA_AT")
		else:
			var d := _nokta_of(id)
			if not d.is_empty() and d["hal"] == "hazir" and not (d["tur"] == "tas" and elde_tas()):
				t = tr({"kandil": "UI_OYALA_KANDIL", "hayvan": "UI_OYALA_ESEK" if String(d.get("cins", "")) == "esek" else "UI_OYALA_HAYVAN", "tas": "UI_OYALA_TAS"}[d["tur"]])
	_yaz(t)


func _yaz(t: String) -> void:
	var benim := _istem != "" and hud._istem_ham == _istem
	_istem = t
	if t != "" or benim:
		hud.set_prompt(t)


func _etkilesim(id: String) -> void:
	if not id.begins_with("oyala:") or not _acik():
		return
	if id == AT_ODAK:
		_at()
		return
	var d := _nokta_of(id)
	if d.is_empty() or d["hal"] != "hazir":
		return
	match String(d["tur"]):
		"kandil":
			_devir(d)
		"hayvan":
			_coz(d)
		"tas":
			_tas_al()
	_odak(player.focus_id)


# ---------------------------------------------------------------- kandil

func _devir(d: Dictionary) -> void:
	d["hal"] = "devrik"
	player.hand_gesture("reach")
	var k: Node3D = d["lamba"]
	var yon: Vector3 = d["yon"]
	var a: Vector3 = d["ust"]
	var b := yon * 0.72 + Vector3(0, 0.06, 0)
	var tw := k.create_tween()
	tw.tween_method(func(t: float) -> void:
		k.position = Vector3(lerpf(a.x, b.x, t), lerpf(a.y, b.y, t * t), lerpf(a.z, b.z, t))
		k.rotation = Vector3(yon.z, 0, -yon.x) * t * 1.7, 0.0, 1.0, 0.42)
	tw.tween_callback(_tutus.bind(d))


func _tutus(d: Dictionary) -> void:
	var k: Node3D = d["lamba"]
	Audio.sfx_at("kap", k, -3.0, 0.82)
	d["ates"] = Vfx.fire(self, (d["yer"] as Vector3) + (d["yon"] as Vector3) * 0.75 + Vector3(0, 0.05, 0), 0.32)
	ses("kandil", (d["yer"] as Vector3) + (d["yon"] as Vector3) * 0.75, d)


## Nöbetçi ateşi ezip söndürdü, kandili yeniden yakıp fıçının üstüne koydu
func _sondur(d: Dictionary) -> void:
	if is_instance_valid(d.get("ates")):
		var ates: Node3D = d["ates"]
		Vfx.dust_puff(self, ates.position, 0.5, Color(0.5, 0.48, 0.45, 0.5))
		ates.queue_free()
		Audio.sfx_at("footstep_grass", d["lamba"], 2.0, 0.7)
	d["ates"] = null


func _dogrult(d: Dictionary) -> void:
	var k: Node3D = d["lamba"]
	var a := k.position
	var ra := k.rotation
	var b: Vector3 = d["ust"]
	var tw := k.create_tween()
	tw.tween_method(func(t: float) -> void:
		k.position = a.lerp(b, t) + Vector3(0, 0.18 * sin(PI * t), 0)
		k.rotation = ra.lerp(Vector3.ZERO, t), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		d["hal"] = "hazir"
		_odak(player.focus_id))


# ---------------------------------------------------------------- hayvan

func _coz(d: Dictionary) -> void:
	d["hal"] = "kacti"
	player.hand_gesture("reach")
	Audio.sfx_at("ip_ger", d["h"], -6.0, 1.1)
	var h: Node3D = d["h"]
	h.ayar["gez"] = 0.0
	_sur(h, d["kacis"], "kac", 2.9)
	ses("hayvan", d["kacis"], d)


## Hayvanı bir yere yürütür (kendi yürüyüşü: katıya, insana girmez)
func _sur(h: Node3D, to: Vector3, hal: String, hiz: float) -> void:
	h.ayar["kac_hiz" if hal == "kac" else "hiz"] = hiz
	h._hedef = to_global(to)
	h._t = 6.0
	h.hal = hal


## Yular ipi: yulardan kazığa, nöbetçinin eline ya da (çözükken) yerde sürünen ucuna
func _ip(d: Dictionary, uc: Vector3, sark: float) -> void:
	var h: Node3D = d["h"]
	var H := float(h.ayar["H"])
	var bas := to_local(h.global_transform * Vector3(0, H * 0.86, H * 0.62))
	Stage.rope_to(d["ip"], Stage.sag_points(bas, uc, sark, 7))


func _ipler() -> void:
	for d in _yerler:
		if d["tur"] != "hayvan":
			continue
		var h: Node3D = d["h"]
		if d["hal"] == "hazir":
			continue
		var el := Vector3.INF
		for i in _isler:
			if i["kaynak"] == d and i["evre"] in ["is", "getir"]:
				el = to_local((i["kim"] as Node3D).global_transform * Vector3(0.3, 0.95, 0.12))
		if el == Vector3.INF:
			var y := h.global_transform * Vector3(0.25, 0, float(h.ayar["H"]) * 0.2)
			_ip(d, _zemin(to_local(y)) + Vector3(0, 0.02, 0), 0.05)
		else:
			_ip(d, el, 0.18)


# ---------------------------------------------------------------- taş

func _tas_al() -> void:
	if elde_tas():
		return
	player.hand_gesture("reach")
	_elde = Atis.kur(player, func(m: Node3D) -> void: EsyaModel.tas(m, 0.05), {"yer": Vector3(0.23, -0.24, -0.46)})
	_elde.hazir = true


func _tasi_birak() -> void:
	if elde_tas():
		_elde.birak()
	_elde = null
	if player.zone_focus == AT_ODAK:
		player.zone_focus = ""


func _at() -> void:
	if not elde_tas():
		return
	_tasi_birak()
	player.hand_gesture("throw")
	var cam := player.camera
	var b := cam.global_transform.basis
	var t := EsyaModel.tas(self, 0.05, to_local(cam.global_position - b.z * 0.45 + b.x * 0.18 - b.y * 0.1))
	t.name = "AtilanTas"
	_ucan.append({"n": t, "v": -b.z * ATIS_HIZ + Vector3(0, 2.2, 0), "sek": 0, "omur": 6.0})


## Taşın uçuşu: katıya çarpar, bir kez seker; ilk değdiği yer ses çıkarır
func _uc(delta: float) -> void:
	for u in _ucan.duplicate():
		var n: Node3D = u["n"]
		u["omur"] = float(u["omur"]) - delta
		if not is_instance_valid(n) or float(u["omur"]) <= 0.0:
			_ucan.erase(u)
			if is_instance_valid(n):
				n.queue_free()
			continue
		if int(u["sek"]) >= 2:
			continue
		var v: Vector3 = u["v"]
		v.y -= 9.8 * delta
		var a := n.global_position
		var q := PhysicsRayQueryParameters3D.create(a, a + v * delta * 1.05, 1, [player.get_rid()])
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		var p := a + v * delta
		var yer := to_global(_zemin(to_local(p))).y + 0.04 if (_ops.has("zemin")) else -INF
		if h.is_empty() and p.y > yer:
			n.global_position = p
			n.rotate_x(9.0 * delta)
			u["v"] = v
			continue
		var nm: Vector3 = Vector3.UP if h.is_empty() else h["normal"]
		n.global_position = Vector3(p.x, yer, p.z) if h.is_empty() else (h["position"] as Vector3) + nm * 0.04
		u["v"] = v.bounce(nm) * 0.28
		if int(u["sek"]) == 0:
			Audio.sfx_at("pick_tap", n, 2.0, 0.85)
			var y := to_local(n.global_position)
			ses("tas", _zemin(y))
		u["sek"] = int(u["sek"]) + (1 if nm.y > 0.6 else 0)


# ================================================================ nöbetçi

func _yatay(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _zemin(p: Vector3) -> Vector3:
	if _ops.has("zemin"):
		return Vector3(p.x, float((_ops["zemin"] as Callable).call(p.x, p.z)), p.z)
	var fy := Unclip.floor_y(player, to_global(p), 1.2, 3.0)
	return p if is_nan(fy) else Vector3(p.x, to_local(Vector3(0, fy, 0)).y, p.z)


func _bos(tur: String, yer: Vector3) -> Node3D:
	var en: Node3D = null
	var u0 := float(TUR[tur]["menzil"])
	for k in ((_ops["duyan"] as Callable).call() as Array if _ops.has("duyan") else []):
		if not is_instance_valid(k) or mesgul(k) or not (k as Node3D).is_visible_in_tree():
			continue
		var u := _yatay(to_local((k as Node3D).global_position), yer)
		if u < u0:
			u0 = u
			en = k
	return en


func _yolla(k: Node3D, tur: String, yer: Vector3, kaynak: Dictionary) -> void:
	_isler.append({"kim": k, "tur": tur, "yer": yer, "kaynak": kaynak, "evre": "irkil", "t": IRKIL, "yol": [], "yol_h": Vector3.INF})
	gitti.emit(k, tur)


func _process(delta: float) -> void:
	if not is_instance_valid(player) or get_tree().paused:
		return
	if not _ucan.is_empty():
		_uc(delta)
	if not _bekleyen.is_empty():
		_bekle_t -= delta
		if _bekle_t <= 0.0:
			_bekle_t = 0.5
			for b in _bekleyen.duplicate():
				var k := _bos(b["tur"], b["yer"])
				if k != null:
					_bekleyen.erase(b)
					_yolla(k, b["tur"], b["yer"], b["kaynak"])
	for i in _isler.duplicate():
		_isle(i, delta)
	_ipler()
	if elde_tas():
		_elde.hazir = _acik()
		_at_odagi()


## Elde taş varken E boşluğa atar; bakılan şeyin ya da yakındaki saklanma yerinin E'si önce gelir
func _at_odagi() -> void:
	var c: Object = player._ray.get_collider() if player._ray.is_colliding() else null
	var bos: bool = _acik() and not (c != null and c.has_meta("interact_id") and _nokta_of(String(c.get_meta("interact_id"))).get("tur", "") != "tas")
	for y in get_tree().get_nodes_in_group("yer_kurali"):
		if not (y._yakin as Dictionary).is_empty() or y.gizli():
			bos = false
	if bos and player.zone_focus == "":
		player.zone_focus = AT_ODAK
	elif not bos and player.zone_focus == AT_ODAK:
		player.zone_focus = ""


func _don(k: Node3D, to: Vector3, delta: float) -> void:
	var d := to_global(to) - k.global_position
	if Vector2(d.x, d.z).length() > 0.05:
		k.rotation.y = lerp_angle(k.rotation.y, atan2(d.x, d.z) - (k.get_parent() as Node3D).global_rotation.y, minf(1.0, delta * 7.0))


## Bir kare yürür; yol katının çevresinden (Stage'in yol bulucusu, iş başında bir kez). Vardıysa true
func _yuru(i: Dictionary, hedef: Vector3, hiz: float, dur: float, delta: float) -> bool:
	var k: Node3D = i["kim"]
	var p := to_local(k.global_position)
	if _yatay(p, hedef) <= dur:
		return true
	if (i["yol"] as Array).is_empty() or _yatay(i["yol_h"], hedef) > 1.5:
		var gz := func(x: float, z: float) -> float: return to_global(_zemin(to_local(Vector3(x, k.global_position.y, z)))).y
		i["yol"] = Stage._dolas(k, k.global_position, to_global(hedef), gz).map(func(q: Vector3) -> Vector3: return to_local(q))
		i["yol_h"] = hedef
	var q: Vector3 = i["yol"][0]
	if _yatay(p, q) < 0.2 and (i["yol"] as Array).size() > 1:
		(i["yol"] as Array).pop_front()
		q = i["yol"][0]
	var d := Vector3(q.x - p.x, 0, q.z - p.z)
	if d.length() < 0.06:
		return true
	k.global_position = to_global(_zemin(p + d.normalized() * minf(d.length(), hiz * delta)))
	_don(k, q, delta)
	return false


func _jest(k: Node3D, ad: String) -> void:
	if k.has_method("emote"):
		k.emote(ad)


func _isle(i: Dictionary, delta: float) -> void:
	var k := i["kim"] as Node3D
	if not is_instance_valid(k):
		_isler.erase(i)
		return
	var a: Dictionary = TUR[i["tur"]]
	var d: Dictionary = i["kaynak"]
	i["t"] = float(i["t"]) - delta
	match String(i["evre"]):
		"irkil":
			_don(k, i["yer"], delta)
			if float(i["t"]) <= 0.0:
				i["evre"] = "git"
				i["t"] = 25.0
		"git":
			var h: Vector3 = to_local((d["h"] as Node3D).global_position) if i["tur"] == "hayvan" else i["yer"]
			if _yuru(i, h, float(a["hiz"]), float(a["dur"]), delta) or float(i["t"]) <= 0.0:
				i["evre"] = "is"
				i["t"] = float(a["bak"]) * (2.0 if i["tur"] == "telsiz" and is_instance_valid(player.telsiz_yerde) and player.telsiz_yerde.bantli else 1.0)
				i["ilk"] = float(k.rotation.y)
				i["yapti"] = false
				_jest(k, {"kandil": "lean", "hayvan": "nod", "tas": "think", "telsiz": "think"}[i["tur"]])
		"is":
			_is_basi(i, k, d)
		"getir":
			var h2: Node3D = d["h"]
			var var_di := _yuru(i, (d["yer"] as Vector3) + Vector3(0.1, 0, 1.0), YEDEK_HIZ, 0.5, delta)
			var hp := to_local(h2.global_position)
			var kp := to_local(k.global_position)
			if _yatay(hp, kp) > 1.35:
				_sur(h2, kp + (hp - kp).normalized() * 1.1, "git", YEDEK_HIZ * clampf(_yatay(hp, kp) - 0.4, 0.8, 1.8))
			if var_di or float(i["t"]) <= 0.0:
				i["evre"] = "bagla"
				i["t"] = 1.6
				_sur(h2, d["ev"], "git", 1.0)
				_jest(k, "lean")
		"bagla":
			_don(k, d["yer"], delta)
			if float(i["t"]) <= 0.0:
				d["hal"] = "hazir"
				_ip(d, (d["yer"] as Vector3) + Vector3(0, 0.5, 0), 0.25)
				_bitir(i)


func _is_basi(i: Dictionary, k: Node3D, d: Dictionary) -> void:
	var t := float(i["t"])
	var top := float(TUR[i["tur"]]["bak"])
	match String(i["tur"]):
		"kandil":
			if not i["yapti"] and t < top - 1.6:
				i["yapti"] = true
				_sondur(d)
			if t <= 1.0 and d["hal"] == "devrik":
				d["hal"] = "kalkiyor"
				Stage.reach(k, to_global((d["yer"] as Vector3) + (d["ust"] as Vector3)), 0.5, true)      # boş eli: öbüründe meşale
				_dogrult(d)
		"hayvan":
			if t <= 0.0:
				i["evre"] = "getir"
				i["t"] = 30.0
				i["yol"] = []
				return
		"tas", "telsiz":
			# Çevresine bakınır, bir şey bulamaz
			k.rotation.y = lerp_angle(k.rotation.y, float(i["ilk"]) + sin((top - t) * 1.5) * 1.1, 0.08)
			if not i["yapti"] and t < 1.4:
				i["yapti"] = true
				_jest(k, "shrug")
	if t <= 0.0:
		_bitir(i)


func _bitir(i: Dictionary) -> void:
	_isler.erase(i)
	dondu.emit(i["kim"], i["tur"])
	_odak(player.focus_id)
