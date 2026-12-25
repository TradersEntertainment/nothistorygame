class_name Cat
extends Node3D
## Galata'nın kayıp kedisi: bir köşede oturur; oyuncu yaklaşınca peşine takılır, sahibine (grup "cat_owner")
## yaklaşınca yanına oturur ve "cat_returned" bayrağı açılır (yan görev).

const CK = preload("res://scripts/world/ist/canli_kit.gd")

var _t := 0.0
var _body: Node3D
var _kit: Node3D          # yürüyen gövde
var _otur: Node3D         # oturan gövde (gerçek model); yoksa null
var _tail: Node3D
var _state := "hiding"     # hiding, following, home
var _owner_node: Node3D
const AyakHayvan := preload("res://scripts/npc/ayak_hayvan.gd")
const Pesinden := preload("res://scripts/npc/pesinden.gd")
const EV := Vector3(0.6, 0, 0.5)      # sahibinin yanındaki yeri
var _pes    # Pesinden: zemin, katı ve hız denetimli yürüyüş
var _evde := false      # önceki bölümde teslim edildi: baştan sahibinin yanında
var _ah    # AyakHayvan: gövdenin zemine uyumu (eğim, yükseklik)


func _ready() -> void:
	_t = randf() * 4.0
	_body = Node3D.new()
	add_child(_body)
	# CANLI (kalite notu 32): kedi canli_kit'ten (kesit halkalı ince gövde, yuvarlak baş, dik kulak, kıvrık kuyruk)
	var kit: Dictionary = CK.dugum("kedi", {"renk": Color("d8843a"), "lod": 0, "birlestir": ["kulak"], "golge": false})
	_kit = kit["root"]
	_body.add_child(_kit)
	# Köşede beklerken ve sahibinin yanında oturur (gerçek kedi modeli, aynı sarman)
	_otur = preload("res://scripts/npc/kucuk_hayvan.gd").kedi_dugum(0.26, Color("d8843a"))
	if _otur:
		_body.add_child(_otur)
	_tail = (kit["p"] as Dictionary)["kuyruk"]
	_ah = AyakHayvan.kur(self, [_body], 0.0, 0.0)
	_pes = Pesinden.new(self, 0.13)
	_pes.yakin_hiz = 4.5
	if GameState.flags.get("cat_returned", false):
		_state = "home"
		_evde = true


func _process(delta: float) -> void:
	_t += delta
	if _ah:
		_ah.guncelle(delta)
	if _otur:
		# Evine varınca önce yerine yürür, sonra oturur
		var otur := _state == "hiding" or _state == "home" and _owner_node != null \
				and Vector2(_owner_node.global_position.x + EV.x - global_position.x, _owner_node.global_position.z + EV.z - global_position.z).length() < 0.16
		_otur.visible = otur
		_kit.visible = not otur
	_tail.rotation.z = sin(_t * (6.0 if _state == "following" else 2.0)) * 0.5
	if _owner_node == null:
		_owner_node = get_tree().get_first_node_in_group("cat_owner") as Node3D
		if _owner_node and _evde:
			global_position = _owner_node.global_position + EV
	var sc := get_tree().current_scene
	var pl: Player = sc.get("player") as Player if sc else null
	match _state:
		"hiding":
			_body.position.y = absf(sin(_t * 1.5)) * 0.01
			# Sahibi sahnede yoksa (27) yerinden ayrılmaz: teslim edilemeyen kedi bölüm boyunca peşte kalıyordu
			if pl and is_instance_valid(_owner_node) and pl.global_position.distance_to(global_position) < 1.6:
				_state = "following"
				Audio.sfx("ui_confirm", -10.0, 1.6)
				var hud := get_tree().get_first_node_in_group("hud") as Hud
				if hud:
					hud.bark("SPK_TOLGA", "D_CAT_FOUND", 3.0)
		"following":
			if pl == null:
				return
			_yuru(delta, pl, pl.global_position + pl.global_transform.basis.z * 1.0 + pl.global_transform.basis.x * 0.5, 0.4)
			if _owner_node and _owner_node.global_position.distance_to(global_position) < 3.6:
				_state = "home"
				GameState.flags["cat_returned"] = true
				var hud := get_tree().get_first_node_in_group("hud") as Hud
				if hud:
					hud.bark("SPK_KID", "NPC_KID_THANKS_1" if hud.tolga_wears_fez() else "NPC_KID_THANKS_2", 4.5)      # fessizken şapka sözü yok
				if _owner_node.has_method("emote"):
					_owner_node.emote("cheer")
		"home":
			_body.position.y = 0.0
			if is_instance_valid(_owner_node):
				_yuru(delta, _owner_node, _owner_node.global_position + EV, 0.1)


func _yuru(delta: float, lider: Node3D, hedef: Vector3, dur: float) -> void:
	var once := global_position
	if not _pes.adim(delta, lider, hedef, dur):
		_body.position.y = 0.0
		return
	var to := global_position - once
	if Vector2(to.x, to.z).length() > 0.0005:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
	_body.position.y = absf(sin(_t * 12.0)) * 0.05
