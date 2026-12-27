extends Node3D
## AÇIK DÜNYA · KESENİN HARCANDIĞI YER: yan işlerden ve yolda yardım edilenlerden gelen akçe (flags["kese"]) burada iş görür.
## Kadri'nin tezgâhının önündeki sandıkta bir kâse çorba ve bir avuç leblebi durur. Hiçbiri zorunlu değil; çorbanın oyuna etkisi
## yok, leblebi kesesi başlangıçtaki dört avucu geçmez (GameState.CHARGES). Kesede ne olduğu istemin içinde yazar.
##   kur(ebeveyn, sandığın yeri) -> Node3D      ebeveyn bölümündür: sahne değişince onunla gider

const Mutfak := preload("res://scripts/level/mutfak.gd")
const YanIs := preload("res://scripts/acikdunya/yan_is.gd")
const MAL := {"corba": 2, "leblebi": 3}      # akçe
const TAZE := 18.0                           # sn: içilen çorbanın yerine yenisi konur

var _pl: Player
var _hud: Hud
var _kase: Node3D
var _istem := ""
var _mesgul := false


static func kur(ebeveyn: Node, yer: Vector3) -> Node3D:
	var n: Node3D = (load("res://scripts/acikdunya/kese_tezgah.gd") as GDScript).new()
	n.name = "KeseTezgah"
	n.position = yer
	ebeveyn.add_child(n)
	return n


func _ready() -> void:
	var ust := Mutfak.sandik(self, Vector3.ZERO, Vector3(0.78, 0.56, 0.5), 6.0)
	_kase = Node3D.new()
	add_child(_kase)
	_kase.position = Vector3(-0.15, ust, 0.0)
	EsyaModel.k38_el(_kase, "corba_kasesi")
	var b := Vfx.steam(self, _kase.position + Vector3(0, 0.08, 0))
	b.scale = Vector3.ONE * 0.5
	b.reparent(_kase)
	var satilan: Array = ["corba"]
	if GameState.has_item("chickpeas"):      # kendi kesesi yanında değilse avuçla taşıyamaz: leblebi hiç konmaz
		satilan.append("leblebi")
		var l := Node3D.new()
		add_child(l)
		l.position = Vector3(0.2, ust, 0.0)
		EsyaModel.k38_el(l, "leblebi_kasesi")
	for ad: String in satilan:
		Props.interactable(self, "kese:" + ad, Vector3(0.38, 0.62, 0.56), Vector3(-0.2 if ad == "corba" else 0.2, ust + 0.02, 0))
	_bagla.call_deferred()


func _bagla() -> void:
	_pl = get_tree().get_first_node_in_group("player") as Player
	_hud = get_tree().get_first_node_in_group("hud") as Hud
	if _pl == null or _hud == null:
		return
	_pl.focus_changed.connect(_odak, CONNECT_DEFERRED)      # bölümün kendi dinleyicisi bilmediği kimlikte istemi siliyor
	_pl.interacted.connect(_al)


func _exit_tree() -> void:
	_sil()


func _sil() -> void:
	if _istem != "" and is_instance_valid(_hud) and _hud.prompt_text() == _istem:
		_hud.set_prompt("")
	_istem = ""


func _odak(id: String) -> void:
	_sil()
	if _mesgul or not id.begins_with("kese:") or not is_instance_valid(_hud) or _pl.focus_id != id:
		return
	_hud.set_prompt(_yazi(id.trim_prefix("kese:")))
	_istem = _hud.prompt_text()


func _yazi(ad: String) -> String:
	if ad == "corba" and not _kase.visible:
		return ""
	if ad == "leblebi" and _dolu():
		return tr("UI_KESE_DOLU")
	if YanIs.kese() < int(MAL[ad]):
		return tr("UI_KESE_YOK") % [int(MAL[ad]), YanIs.kese()]
	return GameState.tr_pad("UI_KESE_" + ad.to_upper()) % [int(MAL[ad]), YanIs.kese()]


func _dolu() -> bool:
	return not GameState.has_item("chickpeas") or GameState.charge("chickpeas") >= int(GameState.CHARGES["chickpeas"])


func _al(id: String) -> void:
	if _mesgul or not id.begins_with("kese:") or _pl.frozen or _pl.pinned:
		return
	var ad := id.trim_prefix("kese:")
	if not MAL.has(ad) or YanIs.kese() < int(MAL[ad]) or (ad == "leblebi" and _dolu()) or (ad == "corba" and not _kase.visible):
		return
	YanIs.kese_ver(-int(MAL[ad]))
	Audio.sfx("ui_confirm", -10.0)
	_hud._toast("−" + tr("MG_HAG_AKCE") % int(MAL[ad]), Color("ffcf4a"), 2.5)
	if ad == "leblebi":
		var c: Dictionary = GameState.flags.get("charges", {})
		c["chickpeas"] = GameState.charge("chickpeas") + 1
		GameState.flags["charges"] = c
		GameState.bag_changed.emit("chickpeas", "gain", "kese")
		Audio.sfx("cloth", -8.0)
		_odak(_pl.focus_id)
		return
	_sil()
	_mesgul = true
	await _ic()
	_mesgul = false
	_odak(_pl.focus_id)
	await get_tree().create_timer(TAZE, false).timeout
	_kase.visible = true
	_odak(_pl.focus_id)


## Kâse sandıktan Tolga'nın iki avucuna gelir, iki yudum içilir, iner. İki el: tek elle tutulunca başparmak çorbanın içinden
## çıkıyor, boşta kalan sağ el havada pençe gibi duruyordu
func _ic() -> void:
	var k := Node3D.new()
	EsyaModel.k38_el(k, "corba_kasesi")
	Props.strip_outlines(k)
	var bas: Vector3 = _pl.camera.global_transform.affine_inverse() * _kase.global_position
	_kase.visible = false
	# Avuçlar taşıyıcıyı izler, kâse onun içinde eğilir: eller kâseyle birlikte dönünce çorbanın üstüne çıkıyordu
	var t := Node3D.new()
	t.set_meta("transient", true)
	_pl.camera.add_child(t)
	t.add_child(k)
	t.position = Vector3(clampf(bas.x, -0.3, 0.1), -0.4, -0.55)
	var kb: AABB = _pl._yerel_kutu(k)
	var o := kb.get_center()
	var kol := Vector3(kb.size.x * 0.34, 0, 0)
	var alt := Vector3(o.x, kb.position.y - 0.03, o.z + 0.075)
	_pl.avuclarla(alt - kol, alt + kol, t)
	var gogus := Vector3(0.0, -0.24, -0.5)
	var tw := t.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "position", gogus, 0.45)
	for i in 2:
		tw.tween_property(t, "position", Vector3(0.0, -0.15, -0.37), 0.5)
		tw.parallel().tween_property(k, "rotation:x", 0.4 + 0.15 * i, 0.5)
		tw.tween_callback(Audio.sfx.bind("tea_sip", -9.0, 0.9 + 0.08 * i))
		tw.tween_interval(0.55)
		tw.tween_property(t, "position", gogus, 0.45)
		tw.parallel().tween_property(k, "rotation:x", 0.0, 0.45)
		tw.tween_interval(0.35)
	tw.tween_property(t, "position", Vector3(0.0, -0.62, -0.5), 0.35)
	await tw.finished
	if is_instance_valid(t):
		t.queue_free()
	if is_instance_valid(_pl) and _pl.is_inside_tree():
		_pl.release_both()
