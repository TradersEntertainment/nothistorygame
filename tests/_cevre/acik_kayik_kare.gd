extends Node
## Kayık yolunun kareleri: Galata rıhtımında (10g) iskele, kendi kayığın, kayıkçı ve devriye kurar, sürer, oyuncunun gözünden
## ve dışarıdan çeker; sonra aynı açılışta mantık denemesini (acik_kayik.tscn) koşar.
##   ET=kayik_kare bash C:/oyun/arac/kapak.sh 10g --bekle=12 --kodbekle=400 --kod='var n = load("res://tests/_cevre/acik_kayik_kare.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)'
## Çıktı: C:/oyun/kare/kapak/kayik_*.jpg
const Kayik := preload("res://scripts/acikdunya/kayik_yol.gd")

var ch: Node
var pl: Player
var hud: Hud
var kam: Camera3D


func sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func kadar(kosul: Callable, en_cok: float) -> bool:
	var t := 0.0
	while t < en_cok and not kosul.call():
		await get_tree().process_frame
		t += get_process_delta_time()
	return kosul.call()


func kaydet(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/kayik_%s.jpg" % ad, 0.93)
	print("KAPAK kayik_%s" % ad)


## Oyuncunun gözünden (ekran yazılarıyla)
func goz(ad: String) -> void:
	pl.camera.current = true
	hud.visible = true
	await get_tree().create_timer(0.25, true, false, true).timeout
	await kaydet(ad)


## Dışarıdan (yazısız)
func dis(ad: String, c: Vector3, b: Vector3, fov := 50.0) -> void:
	kam.global_position = c
	kam.look_at(b)
	kam.fov = fov
	kam.current = true
	hud.visible = false
	await get_tree().create_timer(0.35, true, false, true).timeout
	await kaydet(ad)
	hud.visible = true
	pl.camera.current = true


## Bölümün açılış konuşması bakışı rıhtıma çeviriyor: çekimden önce yeniden pruvaya
func one(k: Kayik) -> void:
	pl.face(k.tekne.to_global(Vector3(0, 1.1, -8)))


func _ready() -> void:
	ch.set_process(false)
	ch.set_physics_process(false)
	pl = ch.get("player")
	hud = ch.get("hud")
	kam = Camera3D.new()
	kam.far = 3000.0
	add_child(kam)
	kam.cull_mask = pl.camera.cull_mask
	kam.attributes = pl.camera.attributes
	var o := Kayik.ortam_eski(World1453.region("galata"))
	print("KARE su %.2f, derinlik z=2 %.2f z=8 %.2f z=30 %.2f, x=-34 z=8 %.2f" % [o.su_y, o.der(-19, 2), o.der(-19, 8), o.der(-19, 30), o.der(-34, 8)])
	var eski_der := o.derinlik
	o.derinlik = func(x: float, z: float) -> float: return maxf(float(eski_der.call(x, z)), 1.6) if z > 0.3 and z < 40.0 else float(eski_der.call(x, z))
	Kayik.iskele_kur(ch, o, "UI_MAP_GALATA", Vector3(-34, o.su_y + 0.82, 0.0), Vector3(0, 0, 1), 9.0)
	Kayik.iskele_ekle(o, "UI_MAP_HORN", Vector3(-34, 0, 70), 0.0, Vector3(-31, 0.4, 68), Vector3(-34, 0.0, 66))
	var kn: Kayik = Kayik.new()
	var kc: Kayik = Kayik.new()
	for k: Kayik in [kn, kc]:
		k.ortam = o
		k.oyuncu = pl
		k.hud = hud
		k.girdi_disari = {"yok": true}
	kc.kayikci = true
	ch.add_child(kn)
	ch.add_child(kc)
	kn.iskeleye_koy("UI_MAP_GALATA")
	kc.iskeleye_koy("UI_MAP_GALATA")
	pl.frozen = false
	pl.global_position = Vector3(-34, o.su_y + 0.9, 2.2)
	await sn(2.5)
	var a: Vector3 = kn.tekne.global_position
	var b: Vector3 = kc.tekne.global_position
	await dis("1_iskele", Vector3(-39.5, 1.6, 13.5), Vector3(-34, -0.8, 5), 55.0)
	await dis("2_bagli", a + Vector3(signf(a.x + 34.0) * 3.0, 1.9, -1.6), a + Vector3(0, 0.3, 0.6), 60.0)
	await dis("3_kayikci", b + Vector3(signf(b.x + 34.0) * 2.6, 1.3, 2.6), b + Vector3(0, 0.75, 0), 55.0)
	# binmeden önce: istem
	pl.global_position = Vector3(-34, o.su_y + 0.84, 4.6)
	pl.face(a + Vector3(0, 0.3, 0))
	await sn(0.8)
	await goz("4_istem")
	await kn.bin_()
	await sn(0.8)
	await goz("5_oturdu")
	kn.girdi_disari = {"ileri": true}
	await sn(5.0)
	Engine.time_scale = 0.12      # yavaş: her karede evre belli
	await kadar(func() -> bool: return kn._f[0] > 0.05 and kn._f[0] < 0.2, 3.0)
	await goz("6_cekis")
	await kadar(func() -> bool: return kn._f[0] > 0.55 and kn._f[0] < 0.7, 3.0)
	one(kn)
	await goz("7_geri_alis")
	one(kn)
	pl.camera.rotation.x = -0.55
	await goz("8_eller")
	var p: Vector3 = kn.tekne.global_position
	var ya: Vector3 = kn.tekne.global_transform.basis.x
	var il: Vector3 = -kn.tekne.global_transform.basis.z
	await dis("9_yandan", p + ya * 5.0 + Vector3(0, 1.4, 0) + il * 3.5, p + Vector3(0, 0.3, 0), 50.0)
	Engine.time_scale = 1.0
	# sol kürek suda tutuluyor
	kn.girdi_disari = {"sol": true}
	await sn(1.0)
	one(kn)
	await goz("10_donus")
	kn.girdi_disari = {"yok": true}
	# devriye
	var g := Kayik.devriye_kur(ch, o, [p + Vector3(45, 0, 16), p + Vector3(8, 0, 20), p + Vector3(45, 0, 60)], {"hiz": 3.0})
	await sn(4.0)
	pl.face(g.global_position + Vector3(0, 1.5, 0))
	await sn(0.4)
	await goz("11_devriye")
	await dis("12_kadirga", g.global_position + Vector3(9, 4.0, 14), g.global_position + Vector3(0, 1.0, 0), 60.0)
	# suya düşme, sudan kayığa bakış
	kn.hiz = 0.0
	kn.suya_dus(1.0)
	await kadar(func() -> bool: return kn.durum == "suda", 4.0)
	await sn(1.0)
	pl.face(kn.tekne.global_position + Vector3(0, 0.4, 0))
	await sn(0.4)
	await goz("13_suda")
	kn.kayiga_cik()
	await kadar(func() -> bool: return kn.durum == "suruyor", 4.0)
	# kayıkçıyla
	kn.iskeleye_koy("UI_MAP_GALATA")
	await kn.in_()
	kc.girdi_disari = {"yok": true}
	await sn(0.4)
	await kc.bin_()
	await sn(0.6)
	if hud.is_choosing():
		await goz("14_soru")
	if kc._yol.is_empty():
		kc.gotur("UI_MAP_HORN")
	await sn(7.0)
	await goz("15_yolcu")
	b = kc.tekne.global_position
	ya = kc.tekne.global_transform.basis.x
	il = -kc.tekne.global_transform.basis.z
	await dis("16_yolda", b + ya * 4.4 + il * 2.4 + Vector3(0, 1.5, 0), b + Vector3(0, 0.6, 0), 50.0)
	kc._kalk(true)
	await sn(0.8)
	kc.denge = 0.62
	await sn(0.1)
	await goz("17_ayakta")
	print("KARE bitti durum=%s hiz=%.2f" % [kc.durum, kc.hiz])
	# Aynı açılışta mantık denemesi (bassiz.sh ile de tek başına koşar); çizim kapalı, sonunda kendisi kapatır
	ch.queue_free()
	kam.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	get_tree().root.add_child((load("res://tests/_cevre/acik_kayik.tscn") as PackedScene).instantiate())
