extends Node
## Örtülü geçişin kareleri: kapak.sh içinden --kod ile köke eklenir (sahne değişiminde ölmez), kareleri kendi çeker, bitince çıkar.
## bash arac/kapak.sh 43o --kod='var n = load("res://tests/_cevre/acik_gecis_cekim.gd").new()|n.ch = ch|n.pl = pl|ch.get_tree().root.add_child(n)' --kodbekle=660
const GECIS := preload("res://scripts/acikdunya/ortulu_gecis.gd")
const CIZIM := preload("res://scripts/acikdunya/ortu_cizim.gd")
const YER := "C:/oyun/kare/ajan/gecis/"
var ch: Node
var pl: Player
var kisa := false        # yalnız örtüler ve oyalanma (bölüm değiştirmeden)
var _n := 0


## Kurulumun ortasındaki nabız kareleri: bir önceki çizim, sıradaki nabızda okunur
class Izle extends "res://scripts/acikdunya/ortulu_gecis.gd":
	var cek: Node
	var nk := 0
	func _bekle_adim(d: float) -> void:
		if evre == Evre.ORTULU and nk < 40 and cizim_n > 0 and cizim_n % 4 == 0:
			cek.yaz("nabiz%02d" % nk)
			nk += 1
		super(d)


func yaz(ad: String) -> void:
	var im := get_viewport().get_texture().get_image()
	im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(YER + "k_%s.jpg" % ad, 0.9)
	_n += 1


func kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	yaz(ad)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("GECISCEK basla ms=%d" % Time.get_ticks_msec())
	get_tree().create_timer(600.0).timeout.connect(get_tree().quit)
	get_tree().current_scene = ch
	GameState.shots_dir = ""
	GameState.autotest = false
	var hud: Hud = ch.get("hud")
	hud.offset.y = 4000.0      # bölümün açılış konuşması örtünün altında kalmasın: oyunda kapıda kimse konuşmuyor
	pl.frozen = false
	var t0 := Time.get_ticks_msec()
	while hud._fade.color.a > 0.02 and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	# 1: beş örtü, aynı yerden: yarı kapalı ve kapalı
	for t: String in ["cadir", "kapi", "sis", "tekne", "egil"]:
		for i in 2:
			var c: CanvasLayer = CIZIM.new()
			get_tree().root.add_child(c)
			c.kur(t, {"baslik": 2 if t == "kapi" else 1})
			c.isik_ver(GECIS.ortam_isigi(get_viewport(), t), true)
			if i == 1:
				for k in 60:
					c.bekleme(3.2 + k * 0.06)
					c.ciz(1.0, 0.06)
			else:
				c.ciz(0.45, 0.4)
			await get_tree().process_frame
			await kare("%s_%s" % [t, ["yari", "tam"][i]])
			c.temizle()
			c.queue_free()
	# 2: nöbetçi üst arar, Tolga ayağını silker
	var oy: Node = load("res://scripts/acikdunya/ortu_oyala.gd").new()
	add_child(oy)
	var g := Person.new({"coat": Color("7a2a24"), "hat": "bork", "mustache": true})
	ch.add_child(g)
	g.global_position = pl.global_position - pl.global_transform.basis.z * 3.0 + pl.global_transform.basis.x * 0.6
	await get_tree().create_timer(1.5).timeout
	oy.basla(pl, "nobetci", g)
	for i in 8:
		await get_tree().create_timer(0.75).timeout
		await kare("nobet%d" % i)
	oy.dur()
	t0 = Time.get_ticks_msec()
	while not oy.bitti and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
	oy.basla(pl, "silkele")
	oy.dur()
	await get_tree().create_timer(0.85).timeout
	for i in 4:
		await kare("silk%d" % i)
		await get_tree().create_timer(0.22).timeout
	t0 = Time.get_ticks_msec()
	while not oy.bitti and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	if kisa:
		print("GECISCEK bitti kare=%d" % _n)
		get_tree().quit()
		return
	# 3: asıl geçiş: ordugâhtan otağa (12), oyundaki gibi yükleme perdesinin yolundan
	var z := Izle.new()
	z.cek = self
	z.yol = "res://scenes/chapter12.tscn"
	z.ek = {"tur": "cadir", "desenli": true, "oyala": "yok", "jump": false}
	GECIS._tek = z
	get_tree().root.add_child(z)
	z.kapandi.connect(func() -> void: print("GECISCEK kapandi perde=%s" % GameState._perde_olur()))
	z._basla()
	for i in 3:
		await get_tree().create_timer(0.3).timeout
		await kare("kapan%d" % i)
	await z.sahne_hazir
	await get_tree().create_timer(0.8).timeout
	await kare("baslik")
	await z.acildi
	for i in 5:
		await get_tree().create_timer(0.22).timeout
		await kare("acil%d" % i)
	if is_instance_valid(z):
		await z.bitti
	await get_tree().create_timer(0.8).timeout
	await kare("son")
	print("GECISCEK bitti kare=%d" % _n)
	get_tree().quit()
