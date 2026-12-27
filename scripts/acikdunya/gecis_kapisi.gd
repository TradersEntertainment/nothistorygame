extends Node3D
## Örtülü geçişin dünyadaki kapısı: görünmez, görünen kapıyı (çadır, kapı, sokak ağzı, iskele) dünya kurar. Oyuncu yaklaşınca
## bölüm arka planda yüklenmeye başlar, eşiği kapıya DOĞRU geçince örtülü geçiş başlar. Alanlar fizik motorunun sinyaliyle
## uyanır: oyuncu durunca ya da uzaktayken hiç iş yapmaz.
## Arayüz: kur(ebeveyn, yer, yol, ek) → düğüm. yer: eşiğin yeri, −Z içeri bakar. ek: ortulu_gecis.gec'in ekleri ve
##   yakin (30 m) · en, boy (eşik kutusu) · tus (istem anahtarı: eşikten geçince değil E ile) · kosul (Callable → bool)
## Sinyaller: yaklasti · gecti(gecis) · kapali_denendi. Değişken: acik (false: kapı kapalı, geçiş başlamaz)

signal yaklasti
signal gecti(gecis: Node)
signal kapali_denendi

const GECIS := preload("res://scripts/acikdunya/ortulu_gecis.gd")

var yol := ""
var ek := {}
var acik := true
var _icerde: Player
var _pl: Player
var _tus := ""
var _istem := ""
var _red := false                # kapalı kapıya yürüyor: kapali_denendi bir kez yayılır


static func kur(ebeveyn: Node3D, yer: Transform3D, p_yol: String, p_ek := {}) -> Node3D:
	var k: Node3D = load("res://scripts/acikdunya/gecis_kapisi.gd").new()
	k.name = "GecisKapisi"
	k.yol = p_yol
	k.ek = p_ek.duplicate()
	ebeveyn.add_child(k)
	k.global_transform = yer.orthonormalized()
	k._kur()
	return k


func _kur() -> void:
	var y := _alan("Yakin", SphereShape3D.new())
	((y.get_child(0) as CollisionShape3D).shape as SphereShape3D).radius = float(ek.get("yakin", 30.0))
	y.body_entered.connect(func(b: Node3D) -> void:
		if b is Player:
			GECIS.hazirla(yol, ek)
			yaklasti.emit())
	y.body_exited.connect(func(b: Node3D) -> void:
		if b is Player:
			GECIS.vazgec(yol))
	_tus = String(ek.get("tus", ""))
	if _tus != "":
		var b := Props.interactable(self, "gecis_%d" % get_instance_id(), Vector3(float(ek.get("en", 1.4)), float(ek.get("boy", 2.1)), 0.3),
			Vector3(0, float(ek.get("boy", 2.1)) * 0.5, 0))
		b.set_meta("gecis", true)
		y.body_entered.connect(_dinle)
		return
	var ks := BoxShape3D.new()
	ks.size = Vector3(float(ek.get("en", 1.4)), float(ek.get("boy", 2.2)), 0.5)
	var e := _alan("Esik", ks)
	e.position.y = ks.size.y * 0.5
	e.body_entered.connect(_esik)
	e.body_exited.connect(func(b: Node3D) -> void:
		if b == _icerde:
			_icerde = null
			_red = false
			set_physics_process(false))
	set_physics_process(false)


func _alan(ad: String, s: Shape3D) -> Area3D:
	var a := Area3D.new()
	a.name = ad
	a.collision_layer = 0
	a.collision_mask = 1
	a.monitorable = false
	var c := CollisionShape3D.new()
	c.shape = s
	a.add_child(c)
	add_child(a)
	return a


func _dinle(b: Node3D) -> void:
	if b is Player and b != _pl:
		_pl = b
		_pl.interacted.connect(func(id: String) -> void:
			if id == "gecis_%d" % get_instance_id():
				gec())
		_pl.focus_changed.connect(func(id: String) -> void:
			var hud := get_tree().get_first_node_in_group("hud") as Hud
			if hud == null:
				return
			if id == "gecis_%d" % get_instance_id():
				hud.set_prompt(GameState.tr_pad(_tus))
				_istem = hud.prompt_text()
			elif _istem != "":
				if hud.prompt_text() == _istem:
					hud.set_prompt("")
				_istem = "")


func _esik(b: Node3D) -> void:
	if b is Player:
		_icerde = b
		set_physics_process(true)      # yalnız oyuncu eşiğin içindeyken: hangi yöne yürüdüğüne bakılır


## Geçiş başlayana ya da oyuncu eşikten çıkana dek bakılır: kapı o sırada açılabilir (nöbetçi "geç" der)
func _physics_process(_d: float) -> void:
	if not is_instance_valid(_icerde):
		set_physics_process(false)
		return
	var iceri := -global_transform.basis.z
	if Vector3(_icerde.velocity.x, 0, _icerde.velocity.z).dot(iceri) < 0.4:
		_red = false
		return
	var s := GECIS.suren()
	if s != null:
		# Az önce bu kapıdan çıkan oyuncu, örtü açılırken geri döndü: geçiş bitince bakılır (o arada eşiği aşmış olabilir)
		if not s.bitti.is_connected(_geri_girdi):
			s.bitti.connect(_geri_girdi.bind(_icerde))
	elif GameState.changing:
		return
	elif not _acik_mi():
		if not _red:
			_red = true
			kapali_denendi.emit()
	elif gec() != null:
		set_physics_process(false)


func _geri_girdi(pl: Player) -> void:
	if not is_inside_tree() or not is_instance_valid(pl) or not pl.is_inside_tree() or pl.frozen or not _acik_mi():
		return
	var p := to_local(pl.global_position)
	if p.z < 0.25 and p.z > -5.0 and absf(p.x) < float(ek.get("en", 1.4)) * 0.5 + 0.8:
		gec()


func _acik_mi() -> bool:
	return acik and (not ek.get("kosul") is Callable or bool((ek["kosul"] as Callable).call()))


## Kapıdan geçişi başlatır (E ile, bölümün kendisi ya da eşik)
func gec() -> Node:
	if not _acik_mi():
		kapali_denendi.emit()
		return null
	var o := ek.duplicate()
	o["yon"] = global_rotation.y
	if not o.has("esik"):
		o["esik"] = global_position
	var g: Node = GECIS.gec(yol, o)
	if g:
		gecti.emit(g)
	return g
