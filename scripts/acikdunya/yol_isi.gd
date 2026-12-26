extends Node3D
## AÇIK DÜNYA · YOL KENARINDA KISA İŞ: attan inip E ile yapılan, sözsüz, isteğe bağlı iki iş.
##   kur(ebeveyn, "su", yer, {"ses": …})        yer: suyun yüzü (ebeveyn yereli). Avuç dalar, iki yudum içilir
##   kur(ebeveyn, "kutuk", yer, {"r", "boy", "yon": açı, "yol": m, "isci": Person})   yer: kütüğün altındaki zemin. Kütük yerel
##       +z'ye doğru üç itişte istife varır; işçi başıyla selam verir, iki akçe
## İşler görevle ilgilenmez: istem yalnız bakınca çıkar, at üstünde çıkmaz (Player.odak_kapali).

const Mutfak := preload("res://scripts/level/mutfak.gd")
const YanIs := preload("res://scripts/acikdunya/yan_is.gd")
const ITIS := 3
const AKCE := 2
const COMEL := 1.02      # itenin göz yüksekliği (kütüğün üstüne eğilir)
const ARKA := 0.62       # kütüğün ekseninden geride durduğu yer

var tur := "su"
var ek := {}
var _pl: Player
var _hud: Hud
var _istem := ""
var _mesgul := false
var _kac := 0
var _kutuk: Node3D       # yuvarlanmaz taşıyıcı; altındaki ağ döner
var _ag: Node3D
var _kimlik := ""


static func kur(ebeveyn: Node3D, p_tur: String, yer: Vector3, p_ek := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/acikdunya/yol_isi.gd") as GDScript).new()
	n.name = "YolIsi_" + p_tur
	n.set("tur", p_tur)
	n.set("ek", p_ek)
	n.position = yer
	n.rotation.y = float(p_ek.get("yon", 0.0))
	ebeveyn.add_child(n)
	return n


func _ready() -> void:
	_kimlik = "yolis:%s:%d" % [tur, get_instance_id()]
	if tur == "su":
		Props.interactable(self, _kimlik, ek.get("kutu", Vector3(0.9, 0.5, 0.9)), Vector3.ZERO)
	else:
		var r: float = ek.get("r", 0.24)
		_kutuk = Node3D.new()
		add_child(_kutuk)
		_kutuk.position.y = r * 0.94
		_ag = Node3D.new()
		_kutuk.add_child(_ag)
		Slipway.kutuk(_ag, r, float(ek.get("boy", 3.4)), Vector3.ZERO, Vector3(0, 0, 90), Color("7a5634"))
		Mutfak.kati(_kutuk, Vector3(float(ek.get("boy", 3.4)), r * 2.0, r * 2.0), Vector3.ZERO)
		Props.interactable(_kutuk, _kimlik, Vector3(float(ek.get("boy", 3.4)), r * 2.0 + 0.3, r * 2.0 + 0.3), Vector3(0, 0.05, 0))
	_bagla.call_deferred()


func _bagla() -> void:
	if not is_inside_tree():
		return
	_pl = get_tree().get_first_node_in_group("player") as Player
	_hud = get_tree().get_first_node_in_group("hud") as Hud
	if _pl == null or _hud == null:
		get_tree().create_timer(1.0, false).timeout.connect(_bagla)
		return
	_pl.focus_changed.connect(_odak, CONNECT_DEFERRED)      # bölümün kendi dinleyicisi bilmediği kimlikte istemi siliyor
	_pl.interacted.connect(_yap)


func _exit_tree() -> void:
	_sil()
	if _mesgul and is_instance_valid(_pl):
		_birak()


func _birak() -> void:
	_pl.pinned = false
	_pl.velocity = Vector3.ZERO
	_pl.release_both()


func bitti() -> bool:
	return tur == "kutuk" and _kac >= ITIS


func _odak(id: String) -> void:
	_sil()
	if _mesgul or id != _kimlik or bitti() or not is_instance_valid(_hud) or _pl.focus_id != id:
		return
	_hud.set_prompt(tr("UI_YOLIS_" + tur.to_upper()))
	_istem = _hud.prompt_text()


func _sil() -> void:
	if _istem != "" and is_instance_valid(_hud) and _hud.prompt_text() == _istem:
		_hud.set_prompt("")
	_istem = ""


func _yap(id: String) -> void:
	if _mesgul or id != _kimlik or bitti() or _pl.frozen or _pl.pinned:
		return
	_sil()
	_mesgul = true
	if tur == "su":
		await _ic()
	else:
		await _it()
	_mesgul = false
	if is_inside_tree() and is_instance_valid(_pl):
		_odak(_pl.focus_id)


## İki avuç suya iner, dolu kalkar, ağza gelir. Avuçtaki su küçük bir yüz: içildikçe küçülür
func _ic() -> void:
	var t := Node3D.new()
	t.set_meta("transient", true)
	_pl.camera.add_child(t)
	var su: Vector3 = _pl.camera.global_transform.affine_inverse() * global_position
	su = su.normalized() * minf(su.length(), 0.74)      # kol boyu
	var gogus := Vector3(0.0, -0.27, -0.46)
	t.position = gogus
	_pl.avuclarla(Vector3(-0.045, -0.02, 0.0), Vector3(0.045, -0.02, 0.0), t)
	var yuz := Mutfak.fici_suyu(t, Vector3(0, 0.022, -0.035), 0.036)
	yuz.visible = false
	var tw := t.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "position", su, 0.5)
	tw.tween_callback(func() -> void:
		Audio.sfx("splash", -20.0, 1.7)
		Vfx.splash(self, global_position, 0.16)
		yuz.visible = true)
	tw.tween_interval(0.25)
	tw.tween_property(t, "position", gogus, 0.5)
	for i in 2:
		tw.tween_property(t, "position", Vector3(0.0, -0.16, -0.33), 0.4)
		tw.parallel().tween_property(t, "rotation:x", 0.35, 0.4)
		tw.tween_callback(Audio.sfx.bind("tea_sip", -9.0, 0.95 + 0.1 * i))
		tw.tween_property(yuz, "scale", Vector3.ONE * (0.6 if i == 0 else 0.05), 0.45)
		tw.tween_property(t, "position", gogus, 0.35)
		tw.parallel().tween_property(t, "rotation:x", 0.0, 0.35)
	tw.tween_property(t, "position", Vector3(0.0, -0.62, -0.5), 0.3)
	await tw.finished
	if is_instance_valid(t):
		t.queue_free()
	if is_instance_valid(_pl) and _pl.is_inside_tree():
		_pl.release_both()


## Kütüğün arkasına geçilir, çömelinir, iki elle dayanılıp yüklenilir: kütük ağır başlar, yuvarlanır, durur
func _it() -> void:
	var r: float = ek.get("r", 0.24)
	var adim: float = float(ek.get("yol", 2.4)) / ITIS
	var yan := clampf(_kutuk.to_local(_pl.global_position).x, -0.8, 0.8)
	_pl.pinned = true
	_pl.velocity = Vector3.ZERO
	var goz0: float = _pl.eye_height
	var ileri := global_transform.basis.z.normalized()
	var yaw := atan2(-ileri.x, -ileri.z)
	var yer := func(z: float) -> Vector3:
		var p := global_transform * Vector3(yan, 0, z - ARKA)
		p.y = _zemin(p)
		return p
	var z0 := _kutuk.position.z
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_pl, "global_position", yer.call(z0), 0.45)
	tw.parallel().tween_property(_pl, "rotation:y", _pl.rotation.y + wrapf(yaw - _pl.global_rotation.y, -PI, PI), 0.45)
	tw.parallel().tween_property(_pl.camera, "rotation:x", -0.52, 0.45)
	tw.parallel().tween_property(_pl, "eye_height", COMEL, 0.45)
	await tw.finished
	if not is_instance_valid(_pl) or not is_inside_tree():
		return
	# Avuçlar kütüğün oyuncuya bakan üst yanında
	var a := deg_to_rad(38.0)
	var el := Vector3(0, sin(a), -cos(a)) * (r + 0.015)
	_pl.hold_both(Vector3(yan + 0.24, 0, 0) + el, Vector3(yan - 0.24, 0, 0) + el, _kutuk)
	Audio.sfx("heave_shout", -16.0, 1.15)
	Audio.sfx_at("wood_creak", _kutuk, -3.0, 0.9)
	var don0 := _ag.rotation.x
	tw = create_tween()
	tw.tween_interval(0.3)
	tw.tween_method(func(k: float) -> void:
		var z := z0 + adim * k
		_kutuk.position.z = z
		_kutuk.position.y = _zemin(global_transform * Vector3(0, 0, z)) - global_position.y + r * 0.94
		_ag.rotation.x = don0 + adim * k / r
		_pl.global_position = yer.call(z), 0.0, 1.0, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if not is_instance_valid(_pl) or not is_inside_tree():
		return
	_kac += 1
	Audio.sfx_at("land_thud", _kutuk, -8.0 if _kac < ITIS else -2.0, 0.85)
	_pl.release_both()
	tw = create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_pl, "eye_height", goz0, 0.4)
	tw.parallel().tween_property(_pl.camera, "rotation:x", -0.3 if _kac < ITIS else -0.05, 0.4)
	await tw.finished
	if not is_instance_valid(_pl):
		return
	_pl.pinned = false
	if bitti():
		for c in _kutuk.find_children("Interact_*", "StaticBody3D", true, false):
			c.queue_free()
		var k: Node3D = ek.get("isci")
		if is_instance_valid(k):
			k.call("emote", "nod")
		YanIs.kese_ver(AKCE)
		_hud._toast("+" + tr("MG_HAG_AKCE") % AKCE, Color("ffcf4a"), 3.0)
		Audio.sfx("ui_confirm", -10.0)


func _zemin(p: Vector3) -> float:
	var f: Callable = ek.get("zemin", Callable())
	return float(f.call(p)) if f.is_valid() else global_position.y
