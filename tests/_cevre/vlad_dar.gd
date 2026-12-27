extends Node3D
## Küçük sahne (sıraya girmez, dar pencere): Edirne arası _policy'nin kendisi, sarayın yalnız avlu köşesiyle (kütük, demet, tabure).
##   dar pencerede esya_dar.gd gibi koşulur  → kare/ajan/tarayici/esya/vlad_NNN.jpg (0,1 sn'de bir, oyuncunun gözünden)
const OUT := "C:/oyun/kare/ajan/tarayici/esya/"
const Ara := preload("res://scripts/interlude_edirne.gd")


class Avlu extends EdirnePalace:
	func _ready() -> void:
		_yeni = GModel.acik()
		_avlu_yeni = true
		Props.box(self, Vector3(40, 0.1, 40), Vector3(-15, -0.05, -3), Color("7d8a5a"))
		_kati(Vector3(40, 0.1, 40), Vector3(-15, -0.05, -3))
		_avlu()

	func _process(_d: float) -> void:
		pass


class Kitaplik extends EdirnePalace:
	func _ready() -> void:
		_yeni = GModel.acik()
		Props.box(self, Vector3(20, 0.1, 20), Vector3(16, -0.05, 1), Color("7d8a5a"))
		_kati(Vector3(20, 0.1, 20), Vector3(16, -0.05, 1))
		_kutuphane()

	func _process(_d: float) -> void:
		pass


var _k := 0
var _n := 0
var _resim: Array[Image] = []


func _ready() -> void:
	preload("res://tests/_cevre/koy_denet.gd").bagla()
	var we := WorldEnvironment.new()
	we.environment = EdirnePalace.make_env()
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation = Vector3(-0.8, 0.6, 0)
	g.shadow_enabled = true
	add_child(g)
	print("DAR kuruluyor ms=", Time.get_ticks_msec())
	var hud := Hud.new()
	add_child(hud)
	var pl := Player.new()
	add_child(pl)
	var a: Node = Ara.new()
	add_child(a)
	a.host = self
	a.hud = hud
	a.player = pl
	var ne: String = (OS.get_cmdline_user_args() + PackedStringArray([""]))[0]
	var s: EdirnePalace = Kitaplik.new() if ne == "kitap" else Avlu.new()
	add_child(s)
	a.palace = s
	print("DAR avlu ms=", Time.get_ticks_msec())
	if ne == "kitap":
		await _kitap(a, pl)
		return
	var v := {"face": {"nose": "long", "nose_s": 1.2, "eye_s": 1.2, "eye_gap": 0.36, "brow": 1.6, "brow_tilt": 20.0,
		"head": Vector3(0.95, 1.12, 0.98), "blush": false}, "child": true, "coat": Color("5a1820"), "pants": Color("2a2026"),
		"hat": "kalpak", "hair": Color("1a1412"), "hair_style": "long", "skin": Color("e6c0a0")}
	a.vlad = a._person(v, "SPK_VLAD", EdirnePalace.VLAD_SPOT, EdirnePalace.LOG)
	a.vlad.scale = Vector3.ONE * 1.12
	a.vlad.set_meta("no_unclip", true)
	a.vlad.set_meta("yont_yuzey", EdirnePalace.LOG.y + 0.66)
	a.vlad.set_activity("whittle")
	a.mehmed = a._person({"face": "fatih", "child": true, "coat": Color("b3262d"), "hat": "turban"}, "SPK_SEHZADE", EdirnePalace.MEHMED_AVLU, EdirnePalace.LOG)
	a.halil = a.mehmed
	a._gelen = [Ara.Run.new()] as Array[Ara.Run]      # Halil ve muhafızlar bu küçük sahnede yok
	pl.global_position = Vector3(-14.1, 0.05, -4.6)      # poliçeyi uzatacak kadar yakın (_yanina)
	pl.face(a.vlad.global_position + Vector3(0, 0.9, 0))
	pl.frozen = true
	hud.fade_to(0.0, 0.1)      # perde açık başlıyor
	print("DAR kuruldu ms=", Time.get_ticks_msec())
	await get_tree().create_timer(2.0).timeout
	print("DAR basliyor ms=", Time.get_ticks_msec())
	a.vlad.look_target = pl
	RenderingServer.frame_post_draw.connect(_cek)
	var iz := Timer.new()
	add_child(iz)
	iz.start(1.0)
	iz.timeout.connect(func() -> void: print("DAR t=", _k / 30, " ms=", Time.get_ticks_msec(), " vlad=", a.vlad.position, " uzak=",
		pl.global_position.distance_to(a.vlad.global_position), " elde=", a.vlad.rig._held != null, " soz=", hud.chain_busy(), " donuk=", pl.frozen))
	match (OS.get_cmdline_user_args() + PackedStringArray([""]))[0]:
		"kisa":      # yalnız eller: sözler beklenmez
			await _kisa(a, pl)
		"kebap":
			await _kebap(a, pl)
		_:
			await a._policy()
	await _yaz(a.vlad)


func _yaz(kim: Person) -> void:
	await get_tree().create_timer(1.0).timeout
	for i in _resim.size():
		_resim[i].save_jpg(OUT + "vlad_%03d.jpg" % i, 0.88)
	print("DAR bitti kare=", _resim.size(), " lock=", kim.rig.lock, " bellek=", OS.get_static_memory_usage() / 1048576, " vram=", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	get_tree().quit()


func _bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Kütüphane: okunan kitap kapanıp masaya, defter masadan oyuncuya, küp elden ele
func _kitap(a: Node, pl: Player) -> void:
	a.mehmed = a._person({"face": "fatih", "child": true, "coat": Color("b3262d"), "hat": "turban"}, "SPK_SEHZADE", EdirnePalace.MEHMED_LIB, EdirnePalace.TOLGA_LIB)
	pl.global_position = EdirnePalace.TOLGA_LIB + Vector3(0, 0.05, 0)
	pl.face(a.mehmed.global_position + Vector3(0, 0.95, 0))
	pl.frozen = true
	a.hud.fade_to(0.0, 0.1)
	await _bekle(2.0)
	a.mehmed.look_target = pl
	a.mehmed.rig.tut_ham(Items.open_book("kirmizi"), true)
	await _bekle(1.0)
	RenderingServer.frame_post_draw.connect(_cek)
	await a._kitap_masaya()
	await _bekle(0.8)
	await a._defter_uzat()
	await _bekle(0.6)
	await Handover.pass_to(a.palace, pl, a.mehmed, a._cube(false))
	await _bekle(1.0)
	a.mehmed.rig.tut_ham(a._cube(true))
	await _bekle(0.8)
	await ElEsya.oyuncuya(a.mehmed, pl)
	await _yaz(a.mehmed)


func _police() -> Node3D:
	var paper := Node3D.new()
	Props.box(paper, Vector3(0.2, 0.004, 0.27), Vector3.ZERO, Color("f7f3ea"))
	EsyaModel.k38_el(paper, "police", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
	return paper


func _kisa(a: Node, pl: Player) -> void:
	a._kazik_hazir()
	await _bekle(0.5)
	a._vlad_brood()
	await _bekle(1.0)
	await a._vlad_up()
	a.vlad.rig.tut_ham(_police(), true)
	await _bekle(1.0)
	var s: Node3D = a.palace
	await ElEsya.koy(a.vlad, s.global_transform * Ara.POLICE_YERI, s)
	await ElEsya.al(a.vlad, a._kazik)
	await _bekle(1.5)
	await ElEsya.koy(a.vlad, Transform3D(a._kazik.global_basis.orthonormalized(), s.global_transform * Ara.SOPA_YERI), s)
	await ElEsya.bas(a.vlad, s.global_transform * Ara.POLICE_YERI * Vector3(0.03, 0.004, 0.06))
	await _bekle(0.8)
	a._yont()
	await _bekle(0.5)


func _kebap(a: Node, pl: Player) -> void:
	await _bekle(0.3)
	await a._vlad_up()
	var b := Node3D.new()
	for k in 4:
		var st := Node3D.new()
		b.add_child(st)
		st.rotation_degrees = Vector3(0, 0, -9 + k * 6)
		st.position = Vector3(-0.02 + k * 0.014, 0, k * 0.006)
		Props.cyl(st, 0.011, 0.55, Vector3.ZERO, Color("c8a878"), Vector3.ZERO, 5)
		EsyaModel.k38_el(st, "kazik", Transform3D(Basis(Vector3.UP, k * 1.9), Vector3.ZERO))
	a.palace.add_child(b)
	b.position = Ara.SOPA_YERI
	await ElEsya.al(a.vlad, b)
	await _bekle(1.2)
	await ElEsya.oyuncuya(a.vlad, pl)
	await _bekle(1.0)


func _cek() -> void:
	_k += 1
	if _k % 3 or DisplayServer.get_name() == "headless":
		return
	var i := get_viewport().get_texture().get_image()
	i.resize(640, 360)
	_resim.append(i)
