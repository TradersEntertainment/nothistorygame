extends Node3D
## G31 oyun içi konuşma karesi (pencereli: xvfb-run): kişi (GDeri modeli) + Hud; hud.say ile gerçek replik (sesli) söyletilir,
## yakın planda 6 kare (0,15 sn arayla) çekilir. Her satır: YUZKONUS kisi=<spk> anahtar=<k> agiz=[...] (agiz_ac ağırlıkları).
## Kapanış: satır bitince 0,15 sn sonra ağırlık. Kullanım: -- --cikti=/mutlak/yol [--sira=1,3,9,26,31]

const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const KARE := Vector2i(480, 480)
## [bölüm etiketi, konuşan, replik, kişi kurucu]
const SAHNE := [
	["1", "SPK_HIKMET", "D1_H_04", "hikmet"],
	["3", "SPK_NIHAT", "D11_N_01", "nihat"],
	["9", "SPK_FATIH", "D12_END_12_4_3", "fatih"],
	["9b", "SPK_PASHA", "D9_C_NOBODY", "halil"],
	["26", "SPK_GIUST", "D26_G_HURT", "giustiniani"],
	["26b", "SPK_EMPEROR", "D26_K_HOLD_1", "imparator"],
	["31o", "SPK_TOLGA", "D31O_T_TOP", "tolga"],
	# Faz B: duygu (satır tablosu / Rig.mood): kızgın, mutlu, üzgün, şaşkın
	["duygu_kizgin", "SPK_GIUST", "D26_G_WAVE1", "giustiniani"],
	["duygu_mutlu", "SPK_FATIH", "D12_END_12_2_1", "fatih"],
	["duygu_uzgun", "SPK_EMPEROR", "D25_K_2", "imparator"],
	["duygu_saskin", "SPK_HIKMET", "D13_H3_OPEN", "hikmet"],
]

var hud: Hud
var kam: Camera3D
var cikti := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cikti="):
			cikti = a.substr(8)
	DirAccess.make_dir_recursive_absolute(cikti)
	get_viewport().size = KARE
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.36, 0.42)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.82)
	e.ambient_light_energy = 0.7
	env.environment = e
	add_child(env)
	var isik := DirectionalLight3D.new()
	isik.rotation = Vector3(-0.6, 0.4, 0.0)
	add_child(isik)
	var zemin := StaticBody3D.new()
	var sekil := CollisionShape3D.new()
	sekil.shape = BoxShape3D.new()
	(sekil.shape as BoxShape3D).size = Vector3(20, 1, 20)
	zemin.add_child(sekil)
	zemin.position.y = -0.5
	add_child(zemin)
	kam = Camera3D.new()
	kam.fov = 30.0
	add_child(kam)
	kam.current = true
	hud = Hud.new()
	add_child(hud)
	# Tolga'nın kartı fesli kılıkla (fessiz Tolga modelsiz: sahne ya hep ya hiç kuralıyla eskiye dönerdi)
	hud.fez.visible = true
	await get_tree().process_frame
	hud._fade.color = Color(0, 0, 0, 0)      # açılış karartması
	await get_tree().create_timer(0.5).timeout
	for s in SAHNE:
		await _sahne(s)
	await _kirpma()
	print("YUZKONUS BITTI")
	get_tree().quit()


func _sahne(s: Array) -> void:
	var spk: String = s[1]
	var n: Node3D
	if spk == "SPK_HIKMET":
		n = Hikmet.new()
	elif spk == "SPK_TOLGA":
		n = Person.new({"face": "tolga", "hat": "fez", "coat": Color("23262d"), "pants": Color("23262d")})
	else:
		n = Person.new({"coat": Color("5a4a3a"), "pants": Color("2a2a2a")})
	n.set_meta("spk", spk)
	add_child(n)
	n.position = Vector3.ZERO
	await get_tree().create_timer(1.0).timeout
	var g = n.get_node_or_null("GDeri")
	if g == null or g.model == null:
		print("YUZKONUS kisi=%s HATA model yok" % spk)
		n.queue_free()
		return
	var bas: Vector3 = (n.get("rig") as Rig).head.global_position
	var ileri := n.global_basis.z     # model +X → gövde +Z (GDeri: model.rotation.y = −π/2)
	# model kişinin önüne bakar: yüzün önünde, hafif yandan
	kam.global_position = bas + (ileri.rotated(Vector3.UP, 0.25)) * 0.95 + Vector3(0, -0.02, 0)
	kam.look_at(bas + Vector3(0, -0.04, 0), Vector3.UP)
	await get_tree().create_timer(0.3).timeout
	hud.say(spk, s[2])
	# Bölümlerin _h/_t yardımcıları gibi: oynanabilir karakterin (Tolga, Hikmet, Nihat) ağzını bölüm açar
	n.set("talking", true)
	await get_tree().create_timer(0.6).timeout
	var kareler: Array = []
	var agz: Array = []
	for i in 6:
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		kareler.append(im)
		agz.append("%.2f" % float(g._yuz.w["agiz_ac"] if g._yuz else -1.0))
		await get_tree().create_timer(0.17).timeout
	var sayfa := Image.create(KARE.x * 6, KARE.y, false, Image.FORMAT_RGB8)
	for i in 6:
		sayfa.blit_rect(kareler[i], Rect2i(Vector2i.ZERO, KARE), Vector2i(KARE.x * i, 0))
	sayfa.save_png(cikti.path_join("konusma_%s_%s.png" % [s[0], s[3]]))
	print("YUZKONUS bolum=%s kisi=%s anahtar=%s agiz=[%s] ses=%s lipsync=%.2f" % [s[0], spk, s[2], ",".join(agz),
		str(hud.simdiki.get("ses", false)), LipSync.level()])
	# satırı bitir: talking kapanır, 0,15 sn sonra ağız
	while hud.line_open:
		Input.action_press("advance")
		await get_tree().process_frame
		Input.action_release("advance")
		await get_tree().process_frame
	n.set("talking", false)
	await get_tree().create_timer(0.15).timeout
	print("YUZKONUS kapanis kisi=%s agiz=%.3f" % [spk, float(g._yuz.w["agiz_ac"]) if g._yuz else -1.0])
	n.queue_free()
	await get_tree().process_frame


## Göz kırpma anı: konuşmayan kişi (Rig'in kırpması), açık ve kapalı kare
func _kirpma() -> void:
	var n := Person.new({"coat": Color("5a4a3a"), "pants": Color("2a2a2a")})
	n.set_meta("spk", "SPK_FATIH")
	add_child(n)
	await get_tree().create_timer(1.0).timeout
	var g = n.get_node_or_null("GDeri")
	if g == null or g._yuz == null:
		print("YUZKIRP HATA")
		return
	var bas: Vector3 = (n.get("rig") as Rig).head.global_position
	kam.global_position = bas + n.global_basis.z * 0.7
	kam.look_at(bas, Vector3.UP)
	var acik: Image = null
	var kapali: Image = null
	var t := 0.0
	var say := 0
	var son := false
	while t < 12.0 and (acik == null or kapali == null or say < 2):
		await RenderingServer.frame_post_draw
		t += get_process_delta_time()
		var k: float = g._yuz.w["goz_kirp"]
		if k > 0.9 and not son:
			say += 1
			if kapali == null:
				kapali = get_viewport().get_texture().get_image()
		elif k < 0.05 and acik == null and t > 0.5:
			acik = get_viewport().get_texture().get_image()
		son = k > 0.9
	if acik and kapali:
		acik.convert(Image.FORMAT_RGB8)
		kapali.convert(Image.FORMAT_RGB8)
		var im := Image.create(KARE.x * 2, KARE.y, false, Image.FORMAT_RGB8)
		im.blit_rect(acik, Rect2i(Vector2i.ZERO, KARE), Vector2i.ZERO)
		im.blit_rect(kapali, Rect2i(Vector2i.ZERO, KARE), Vector2i(KARE.x, 0))
		im.save_png(cikti.path_join("kirpma_fatih.png"))
	print("YUZKIRP kirpma=%d sure=%.1f sn (aralik ≈ %.1f sn)" % [say, t, t / maxf(say, 1)])
	n.queue_free()
