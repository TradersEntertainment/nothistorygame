extends Node3D
## Küçük sahne (sıraya girmez, dar pencere): bölümün tek anı, bölümün kendi işlevleriyle, oyuncunun gözünden.
##   durumlar: 10a (belge duvardan iner), 23 (Theodoros'un ikinci mührü)  → kare/ajan/tarayici/esya/vlad_NNN.jpg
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


var _k := 0
var _resim: Array[Image] = []


func _ready() -> void:
	preload("res://tests/_cevre/koy_denet.gd").bagla()
	GameState.shots_dir = OUT      # kurulum perdesi açılmasın
	var a: Node3D = On23.new() if (OS.get_cmdline_user_args() + PackedStringArray([""]))[0] == "23" else On10a.new()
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
