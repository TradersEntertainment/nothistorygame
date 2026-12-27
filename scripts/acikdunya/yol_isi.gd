extends Node3D
## ORTAK PARÇA · YOL KENARINDA KISA İŞ: attan inip E ile yapılan, sözsüz, isteğe bağlı iş. Hazır iki iş ve dışarıdan verilen iş.
##   kur(ebeveyn, "su", yer, {"ses": …})        yer: suyun yüzü (ebeveyn yereli). Avuç dalar, iki yudum içilir
##   kur(ebeveyn, "kutuk", yer, {"r", "boy", "yon": açı, "yol": m, "isci": Person})   yer: kütüğün altındaki zemin. Kütük yerel
##       +z'ye doğru üç itişte istife varır; işçi başıyla selam verir, karşılığı verilir
##   kur(ebeveyn, "yeni_ad", yer, {"yap": Callable(oyuncu, hud, dugum), "kez": 1, "istem": "UI_…"})   kodsuz tür: işin hareketi
##       (await edilir) çağırandadır; istem, tekrar sayısı, el bırakma ve karşılık burada
## Her işte: "zemin" (x, z) → y dünya (YerSor) · "istem" yazı anahtarı · "kez" kaç kez yapılır (0: hep) · "odul" {"miktar": akçe, "yazi": anahtar} ya da Callable (boş: yok)
##   · "kutu" bakılan kutunun boyu. Verilmeyenler ISLER'den gelir
## İşler görevle ilgilenmez: istem yalnız bakınca çıkar, at üstünde çıkmaz (Player.odak_kapali).

const Mutfak := preload("res://scripts/level/mutfak.gd")
const YanIs := preload("res://scripts/acikdunya/yan_is.gd")
const ITIS := 3
const ISLER := {"su": {"istem": "UI_YOLIS_SU", "kez": 0, "odul": {}},
	"kutuk": {"istem": "UI_YOLIS_KUTUK", "kez": ITIS, "odul": {"miktar": 2, "yazi": "UI_YOLIS_AKCE"}}}
const Kutuk := preload("res://scripts/level/kutuk.gd")
const YerSor := preload("res://scripts/level/yer_sor.gd")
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
	var a: Dictionary = ISLER.get(tur, {"istem": "", "kez": 1, "odul": {}}).duplicate()
	a.merge(ek, true)
	ek = a
	if tur != "kutuk":
		Props.interactable(self, _kimlik, ek.get("kutu", Vector3(0.9, 0.5, 0.9)), Vector3.ZERO)
	else:
		var r: float = ek.get("r", 0.24)
		_kutuk = Node3D.new()
		add_child(_kutuk)
		_kutuk.position.y = r * 0.94
		_ag = Node3D.new()
		_kutuk.add_child(_ag)
		var yari := Vector3(float(ek.get("boy", 3.4)) * 0.5, 0, 0)
		Kutuk.kur(_ag, [[-yari, yari, r]], int(ek.get("tohum", 11)))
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
	return int(ek["kez"]) > 0 and _kac >= int(ek["kez"])


func _odak(id: String) -> void:
	_sil()
	if _mesgul or id != _kimlik or bitti() or not is_instance_valid(_hud) or _pl.focus_id != id:
		return
	_hud.set_prompt(tr(ek["istem"]))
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
	match tur:
		"su":
			await _ic()
		"kutuk":
			await _it()
		_:
			if (ek.get("yap", Callable()) as Callable).is_valid():
				await (ek["yap"] as Callable).call(_pl, _hud, self)
			_kac += 1
			if bitti():
				_karsilik()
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
	var yuz := _avuc_suyu(t, Vector3(0, 0.024, -0.1), 0.036)
	yuz.visible = false
	var tw := t.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "position", su, 0.5)
	tw.tween_callback(func() -> void:
		Audio.sfx("doldur", -15.5, 1.24)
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


## Avuçta birikmiş bir yudum su: duru, altındaki parmaklar görünür (fıçının koyu su yüzü avuçta mavi bir düğme gibi duruyordu)
static func _avuc_suyu(t: Node3D, p: Vector3, r: float) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 0.55
	c.height = 0.008
	c.radial_segments = 20
	c.rings = 0
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.80, 0.88, 0.88, 0.32)
	m.roughness = 0.06
	m.metallic_specular = 0.8
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(mi)
	return mi


## Kütüğün arkasına geçilir, çömelinir, iki elle dayanılıp yüklenilir: kütük ağır başlar, yuvarlanır, durur
func _it() -> void:
	var r: float = ek.get("r", 0.24)
	var adim: float = float(ek.get("yol", 2.4)) / (int(ek["kez"]) if int(ek["kez"]) > 0 else ITIS)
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
	tw.parallel().tween_property(_pl.camera, "rotation:x", -0.62, 0.45)
	tw.parallel().tween_property(_pl, "eye_height", COMEL, 0.45)
	await tw.finished
	if not is_instance_valid(_pl) or not is_inside_tree():
		return
	# Avuçlar kütüğün üstünde, oyuncuya yakın yanda; avuç yüzeye yatar
	var a := deg_to_rad(62.0)
	var el := Vector3(0, sin(a), -cos(a)) * (r * 1.05 + 0.032)      # kabuk pürüzlüdür: yarıçapı biraz taşar
	_pl.dayan(Vector3(yan + 0.24, 0, 0) + el, Vector3(yan - 0.24, 0, 0) + el, _kutuk)
	Audio.sfx("zorlan", -9.5, 1.05)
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
	Audio.sfx_at("kalas", _kutuk, -7.5 if bitti() else -13.5, 0.95)
	_pl.release_both()
	tw = create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_pl, "eye_height", goz0, 0.4)
	tw.parallel().tween_property(_pl.camera, "rotation:x", -0.05 if bitti() else -0.3, 0.4)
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
		_karsilik()


func _karsilik() -> void:
	var o: Variant = ek["odul"]
	if o is Callable:
		(o as Callable).call(self)
	elif o is Dictionary and int((o as Dictionary).get("miktar", 0)) > 0:
		YanIs.kese_ver(int(o["miktar"]))
		if is_instance_valid(_hud):
			_hud._toast(tr(o.get("yazi", "UI_YOLIS_AKCE")) % int(o["miktar"]), Color("ffcf4a"), 3.0)
		Audio.sfx("ui_confirm", -10.0)


func _zemin(p: Vector3) -> float:
	var f := YerSor.bic(ek.get("zemin", Callable()))      # ayar > bölümün zemini; ikisi de yoksa düz yer
	return float(f.call(p.x, p.z)) if f.is_valid() else global_position.y
