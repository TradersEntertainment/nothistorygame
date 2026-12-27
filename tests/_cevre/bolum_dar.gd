extends Node3D
## Küçük sahne (sıraya girmez, dar pencere): bölümün tek anı, bölümün kendi işlevleriyle, oyuncunun gözünden.
##   durumlar: 10a (belge duvardan iner), 10l (sofrayı elle kurarlar), 10z (termos, kova), 17 (tespit makinesi), 44b (kova), 23 (ikinci mühür)  → kare/ajan/tarayici/esya/vlad_NNN.jpg
const OUT := "C:/oyun/kare/ajan/tarayici/esya/"
const ARA := 3      # kaç karede bir (30 kare/sn)


class On10a extends "res://scripts/chapter10a.gd":
	func _ready() -> void:
		pass

	func _process(_d: float) -> void:
		pass

	func dene() -> void:
		_build_archive()
		BizansIc.arsiv(archive, _pile, DOCS, _form_resmi, TABLE.y + 0.904)
		nihat = Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
			"hair": Color("3a2a1e"), "skin": Color("ecb892")})
		add_child(nihat)
		nihat.position = FORM_AT * Vector3(1, 0, 1) + Vector3(1.4, 0, -0.95)
		player.global_position = FORM_AT * Vector3(1, 0, 1) + Vector3(3.15, 0.05, 0.15)
		player.face(nihat.global_position + Vector3(0, 1.5, 0))
		nihat.look_target = player
		await hud.fade_to(0.0, 0.2)
		await get_tree().create_timer(1.5).timeout
		await _duvardan_indir()
		await get_tree().create_timer(1.0).timeout


class On23 extends "res://scripts/chapter23.gd":
	func _ready() -> void:
		pass

	func _process(_d: float) -> void:
		pass

	func dene() -> void:
		var we := WorldEnvironment.new()
		we.environment = EdirnePalace.make_env()
		add_child(we)
		var g := DirectionalLight3D.new()
		g.rotation = Vector3(-0.8, 0.6, 0)
		add_child(g)
		Props.box(self, Vector3(20, 0.1, 20), Vector3(0, -0.05, 0), Color("8a7a60"))
		theodoros = Person.new({"coat": Color("5a3a6a"), "pants": Color("3a2a4a"), "hat": "kamelaukion", "robe": Color("5a3a6a"),
			"beard": true, "hair": Color("6a6a6a"), "skin": Color("e0b08a")})
		theodoros.set_meta("spk", "SPK_THEODOROS")
		add_child(theodoros)
		player.global_position = Vector3(0.2, 0.05, 1.7)
		player.face(theodoros.global_position + Vector3(0, 1.35, 0))
		theodoros.look_target = player
		await hud.fade_to(0.0, 0.2)
		await get_tree().create_timer(1.5).timeout
		var izin := Handover.item_model("guest_pass")
		await Handover.pass_to(self, player, theodoros, izin, true)
		await _ikinci_muhur(izin)
		await get_tree().create_timer(1.0).timeout


## Karşı lağımın sofrası: bez, peynir, zeytin, mum, testi, iki yarım ekmek birer birer konur
class On10l extends "res://scripts/chapter10l.gd":
	func _ready() -> void:
		pass

	func _process(_d: float) -> void:
		pass

	func dene() -> void:
		var ch := Vector3(0, 0, -SEG * GOAL - 3.6)
		Props.solid(self, Vector3(5.0, 0.2, 5.0), ch + Vector3(0, -0.1, 0), Color("4a3828"))
		Lagim.oda(self, ch)
		dragan = Person.new({"coat": Color("6a5a48"), "pants": Color("3a3028"), "hat": "none", "beard": true, "mustache": true, "hair": Color("4a3a2a"), "skin": Color("c89070")})
		dragan.set_meta("spk", "SPK_MINER")
		dragan.position = SOFRA + Vector3(0.98, 0, 0.0)
		add_child(dragan)
		grant = Person.new({"coat": Color("5a5a62"), "pants": Color("3a3a40"), "hat": "none", "beard": true, "hair": Color("8a5a2a"), "skin": Color("e8b894")})
		grant.set_meta("spk", "SPK_GRANT")
		grant.position = SOFRA + Vector3(-0.98, 0, -0.12)
		add_child(grant)
		player.global_position = SOFRA + Vector3(-0.1, 0.05, 1.3)
		player.face(SOFRA + Vector3(0, 0.2, 0))
		await hud.fade_to(0.0, 0.2)
		await get_tree().create_timer(1.0).timeout
		await _spread(true)
		await get_tree().create_timer(1.0).timeout


## Kadri'nin termosu tezgâha, kovası yere
class On10z extends "res://scripts/chapter10z.gd":
	func _ready() -> void:
		pass

	func _process(_d: float) -> void:
		pass

	func dene() -> void:
		Props.solid(self, Vector3(30, 0.2, 30), Vector3(-14, -0.1, -5), Color("7d8a5a"))
		Props.solid(self, Vector3(1.2, 0.9, 0.7), Vector3(-13.3, 0.45, -6.6), Color("8a6a4a"))
		kadri = Person.new((PortraitLooks.LOOKS["SPK_KADRI"] as Dictionary).duplicate())
		kadri.set_meta("spk", "SPK_KADRI")
		kadri.position = Vector3(-13.3, 0, -7.3)
		add_child(kadri)
		var ts := Handover.item_model("thermos")
		add_child(ts)
		ts.position = Vector3(-13.3, 0.9, -6.6)
		var yeri := ts.global_transform
		player.global_position = Vector3(-13.0, 0.05, -4.9)
		player.face(kadri.global_position + Vector3(0, 1.2, 0))
		await hud.fade_to(0.0, 0.2)
		await get_tree().create_timer(1.0).timeout
		ElEsya.al(kadri, ts)
		await get_tree().create_timer(3.0).timeout
		await ElEsya.koy(kadri, yeri, self)
		await get_tree().create_timer(1.0).timeout
		kadri.position = Vector3(-14.9, 0, -4.8)
		kadri.rotation.y = 0.4
		player.global_position = Vector3(-14.2, 0.05, -2.3)
		player.face(kadri.global_position + Vector3(0.1, 0.8, 0))
		await get_tree().create_timer(1.2).timeout
		var kv := Node3D.new()
		MUTFAK.esya(kv, "esya_kova", Vector3(0, -0.16, 0), Vector3(0.32, 0.34, 0.32))
		add_child(kv)
		kv.global_position = kadri.global_transform * Vector3(0.15, 0.18, 0.5)
		await ElEsya.al(kadri, kv)
		await get_tree().create_timer(1.6).timeout
		await ElEsya.koy(kadri, Transform3D(kadri.global_basis.orthonormalized(), kadri.global_transform * Vector3(0.3, 0.16, 0.4)), self)
		await get_tree().create_timer(1.0).timeout


## Büro'nun tespit makinesi çekmeceden Nihat'ın eline
class On17 extends "res://scripts/chapter17.gd":
	func _ready() -> void:
		pass

	func _process(_d: float) -> void:
		pass

	func dene() -> void:
		bureau = Bureau.new()
		add_child(bureau)
		nihat = Person.new((PortraitLooks.LOOKS["SPK_NIHAT"] as Dictionary).duplicate())
		nihat.position = Bureau.NIHAT_OFFICE_POS
		nihat.rotation.y = deg_to_rad(200)
		bureau.add_child(nihat)
		player.global_position = nihat.global_position + Vector3(-0.6, 0.05, 2.4)
		player.face(nihat.global_position + Vector3(0, 1.3, 0))
		nihat.look_target = player
		await hud.fade_to(0.0, 0.2)
		await get_tree().create_timer(1.0).timeout
		_give_camera()
		await get_tree().create_timer(5.0).timeout
		print("DAR 17 elde=", nihat.rig._held)


## Yakovos kovayı kayığın içinden alır
class On44b extends "res://scripts/chapter44b.gd":
	func _ready() -> void:
		pass

	func _process(_d: float) -> void:
		pass

	func dene() -> void:
		Props.solid(self, Vector3(12, 0.2, 12), Vector3(0, -0.1, 0), Color("6a5a4a"))
		yakovos = _make_yakovos()
		add_child(yakovos)
		_kova = _kova_kur(self, Vector3(-0.02, 0.46, 0.6))
		player.global_position = Vector3(0.4, 0.05, 2.3)
		player.face(Vector3(0, 1.1, 0))
		yakovos.look_target = player
		await hud.fade_to(0.0, 0.2)
		await get_tree().create_timer(1.0).timeout
		await ElEsya.al(yakovos, _kova)
		await get_tree().create_timer(2.0).timeout


var _k := 0
var _resim: Array[Image] = []


func _ready() -> void:
	preload("res://tests/_cevre/koy_denet.gd").bagla()
	GameState.shots_dir = OUT      # kurulum perdesi açılmasın
	var ne: String = (OS.get_cmdline_user_args() + PackedStringArray(["10a"]))[0]
	var a: Node3D = {"10a": On10a, "10l": On10l, "10z": On10z, "17": On17, "44b": On44b, "23": On23}[ne].new()
	if not ne in ["10a", "23"]:
		var we := WorldEnvironment.new()
		we.environment = EdirnePalace.make_env()
		add_child(we)
		var g := DirectionalLight3D.new()
		g.rotation = Vector3(-0.8, 0.6, 0)
		add_child(g)
	add_child(a)
	a.hud = Hud.new()
	a.add_child(a.hud)
	a.player = Player.new()
	a.add_child(a.player)
	a.player.frozen = true
	a.player.gravity_on = false
	a.hud.set_fade(1.0)
	RenderingServer.frame_post_draw.connect(_cek.bind(a.hud))
	await a.dene()
	for i in _resim.size():
		_resim[i].save_jpg(OUT + "vlad_%03d.jpg" % i, 0.88)
	print("DAR bitti kare=", _resim.size(), " bellek=", OS.get_static_memory_usage() / 1048576, " vram=", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	get_tree().quit()


func _cek(hud: Hud) -> void:
	if hud._fade.color.a > 0.5:
		return
	_k += 1
	if _k % ARA or DisplayServer.get_name() == "headless":
		return
	var i := get_viewport().get_texture().get_image()
	i.resize(640, 360)
	_resim.append(i)
