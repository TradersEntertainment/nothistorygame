extends Node3D
## TELSİZLE OYALAMA: G ile telsiz yere konur, birkaç saniye sonra cızırdamaya başlar; duyan nöbetçi bakmaya gider, E ile geri alınır.
## Yalnız sahnede "ses_duyar" grubundan biri varken iş görür (duy(yer: Vector3, alet: Node3D) -> bool); yoksa kullan() false döner ve
## eldeki eşyanın yazısı görünür. Can, puan, bağ vermez; bölüm telsize kilitlenmez: uzaklaşan, düşen ya da donan oyuncunun cebine döner.
const ILK := 3.0            # konduktan sonra ilk cızırtı (oyuncuya kaçacak süre)
const ARALIK := 5.0
const KEZ := 3              # bu kadar öter, susar
const MENZIL := 20.0
const UZAK := 40.0
const ID := "telsiz:al"
const BANT_KEZ := 3         # koli bandı konuşma tuşunu basılı tutar: bu kadar daha öter, gelen iki kat uzun bakar
const BANT_UZAK := 2.4

var player: Player
var hud: Hud
var kalan := KEZ
var _t := ILK
var _isik: OmniLight3D      # yanıp sönen kırmızı ışık: karanlıkta da nerede olduğu görülür
var _yan := 0.0
var bantli := false


static func acik(p: Player) -> bool:
	if GameState.current_chapter < 2 or p.combat or p.frozen or p.is_down or not p.is_on_floor() or is_instance_valid(p.telsiz_yerde):
		return false
	# Saklanırken ve saklanma yerinin dibinde E "çık", "otur" demektir: telsiz geri alınamaz, üstelik kütüğün içine konuyordu
	for y in p.get_tree().get_nodes_in_group("yer_kurali"):
		if y.has_method("gizli") and (bool(y.gizli()) or not (y._yakin as Dictionary).is_empty()):
			return false
	for n in p.get_tree().get_nodes_in_group("ses_duyar"):
		if not n.has_method("duyar_mi") or bool(n.duyar_mi()):
			return true
	return false


static func kullan(p: Player, h: Hud) -> bool:
	if h == null or not acik(p):
		return false
	var yer := _yer_bul(p)
	if yer == Vector3.INF:
		return false
	var t: Node3D = load("res://scripts/player/telsiz.gd").new()
	t.name = "TelsizYerde"
	t.player = p
	t.hud = h
	p.telsiz_yerde = t
	p.get_parent().add_child(t)
	t.global_position = yer
	t.rotation.y = p.rotation.y + 0.5
	return true


## Önünde, eliyle uzanabileceği düz yer (zemin ya da sandık üstü); duvarın içi ve uçurum olmaz
static func _yer_bul(p: Player) -> Vector3:
	var ileri := -p.global_transform.basis.z
	var sp := p.get_world_3d().direct_space_state
	var bas := p.global_position + Vector3(0, 1.2, 0)
	var top := SphereShape3D.new()
	top.radius = 0.28
	for aci: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		for u: float in [0.9, 0.6]:
			var uc := bas + ileri.rotated(Vector3.UP, aci) * u
			var q := PhysicsRayQueryParameters3D.create(bas, uc, 1, [p.get_rid()])
			if not sp.intersect_ray(q).is_empty():
				continue
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(uc, uc + Vector3(0, -1.9, 0), 1, [p.get_rid()]))
			if h.is_empty() or (h["normal"] as Vector3).y < 0.85:
				continue
			# Başka bir işin (oturulan kütük, taş yığını, kandil) içine konmaz: hem görünmez hem E'si karışır
			var sq := PhysicsShapeQueryParameters3D.new()
			sq.shape = top
			sq.transform = Transform3D(Basis(), (h["position"] as Vector3) + Vector3(0, 0.32, 0))
			sq.collision_mask = 0xFFFFFFFF
			sq.collide_with_areas = true
			sq.exclude = [p.get_rid()]
			if sp.intersect_shape(sq, 16).any(func(d: Dictionary) -> bool: return (d["collider"] as Node).has_meta("interact_id")):
				continue
			if _sakla_dibi(p, h["position"]):
				continue
			return h["position"]
	return Vector3.INF


## Saklanma yerinin (kütük, saman arabası, zokak) dibi: görünen eşyanın katısı olmayabilir, yeri bilinir
static func _sakla_dibi(p: Player, q: Vector3) -> bool:
	for y in p.get_tree().get_nodes_in_group("yer_kurali"):
		for s: Dictionary in y._yerler:
			for ad: String in ["yer", "giris"]:
				var d: Vector3 = s[ad] - q
				if absf(d.y) < 2.0 and Vector2(d.x, d.z).length() < 1.4:
					return true
	return false


func _ready() -> void:
	player.hand_gesture("reach")
	var m: Node3D = player._remote_model.duplicate(0)
	add_child(m)
	m.visible = true
	m.transform = Transform3D.IDENTITY
	for c in m.find_children("*", "VisualInstance3D", true, false):
		(c as VisualInstance3D).layers = 1      # elin katmanından dünyanınkine
	var alt := INF
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var tt := mi.transform
		var u: Node = mi.get_parent()
		while u != m and u is Node3D:
			tt = (u as Node3D).transform * tt
			u = u.get_parent()
		alt = minf(alt, (tt * mi.get_aabb()).position.y)
	m.position.y = -alt if alt != INF else 0.05
	_isik = OmniLight3D.new()
	_isik.light_color = Color("ff3b30")
	_isik.omni_range = 1.1
	_isik.light_energy = 0.0
	_isik.position = Vector3(0, 0.16, -0.12)
	add_child(_isik)
	player.telsiz_eli(false)
	Audio.sfx_at("radio_beep", self, -10.0)
	Props.is_kutusu(self, ID, Vector3(0.5, 0.45, 0.5), Vector3(0, 0.15, 0))
	player.interacted.connect(_etkilesim)
	player.focus_changed.connect(_odak)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		queue_free()
		return
	if player.is_down or player.combat or player.global_position.distance_to(global_position) > UZAK:
		al(false)
		return
	_yan += delta
	_isik.light_energy = 2.2 if fmod(_yan, 0.9) < 0.28 else 0.25
	if kalan <= 0:
		return
	_t -= delta
	if _t <= 0.0:
		_t = ARALIK
		kalan -= 1
		ottur()


## Koli bandı + telsiz: elinde bantla telsizin başında G (player._use_held). Bir parça bant harcar.
func bantlanir() -> bool:
	return not bantli and player.held_item() == "tape" and GameState.charge("tape") > 0 \
		and player.global_position.distance_to(global_position) < BANT_UZAK


func bantla() -> void:
	if not bantlanir() or not GameState.spend("tape", "telsiz"):
		return
	bantli = true
	kalan += BANT_KEZ
	_t = maxf(_t, ILK)      # yapıştırırken ötmez, kaçacak süre kalır
	player.hand_gesture("reach")
	Audio.sfx("bant", 0.0, 0.93)
	Props.box(self, Vector3(0.085, 0.024, 0.075), Vector3(0, 0.05, 0), Color("c98a3a"))
	if hud._istem_ham == tr("UI_TELSIZ_BANT"):
		hud.set_prompt(tr("UI_TELSIZ_AL"))


func _yazi() -> String:
	return tr("UI_TELSIZ_BANT" if bantlanir() else "UI_TELSIZ_AL")


func ottur() -> bool:
	Audio.sfx_at("radio_static", self, 2.0)
	for n in get_tree().get_nodes_in_group("ses_duyar"):
		if bool(n.duy(global_position, self)):
			if GameState.autotest:
				print("TELSIZ duyan=%s" % n.name)
			return true
	return false


func al(elle := true) -> void:
	if is_queued_for_deletion():
		return
	if elle:
		player.hand_gesture("reach")
		Audio.sfx("radio_beep", -12.0)
	if hud._istem_ham in [tr("UI_TELSIZ_AL"), tr("UI_TELSIZ_BANT")]:
		hud.set_prompt("")
	player.telsiz_yerde = null
	player.telsiz_eli(true)
	queue_free()


## Ona bakan devriye, alet kalkınca boşa bakmasın
func _exit_tree() -> void:
	for n in get_tree().get_nodes_in_group("ses_duyar"):
		if "kisi" in n:
			for k in n.kisi:
				if is_instance_valid(k) and k.look_target == self:
					k.look_target = null


func istem() -> String:
	return _yazi() if player.focus_id == ID else ""


func _odak(id: String) -> void:
	if id == ID:
		(func() -> void:
			if player.focus_id == ID:
				hud.set_prompt(_yazi())).call_deferred()


func _etkilesim(id: String) -> void:
	if id == ID:
		al()
