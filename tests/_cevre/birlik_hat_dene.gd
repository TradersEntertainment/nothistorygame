extends Node3D
## Tüfek hattı denemesi (scripts/kum/birlik_hat.gd). Ekransız: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/birlik_hat_dene.tscn
## Kareli: bash C:/oyun/arac/kum_kare.sh birlik_hat res://tests/_cevre/birlik_hat_dene.tscn  → C:/oyun/kare/kum/birlik_hat/
const TufekHatti := preload("res://scripts/kum/birlik_hat.gd")
const Veri := preload("res://scripts/kum/birlik_veri.gd")

var yer := ""
var kam: Camera3D
var say := {"ates": 0, "ciliz": 0, "cit": 0}
var komutlar: Array = []
var kusur: Array = []


func sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func kare(ad: String) -> void:
	if yer == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [yer, ad], 0.92)
	print("KARE ", ad)


func bak(c: Vector3, b: Vector3, fov := 55.0) -> void:
	kam.global_position = c
	kam.look_at(b)
	kam.fov = fov


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kare="):
			yer = a.substr(5)
	KumOva.kur(self)
	kam = Camera3D.new()
	add_child(kam)
	kam.current = true
	print("TURLER ", Veri.turler())
	await get_tree().physics_frame
	# 3. an: sekiz er, yedisi "çıt", sekizincisi cılız
	var hat = TufekHatti.kur(self, {"sayi": 8, "islak": 1.0, "sonuc": ["cit", "cit", "cit", "cit", "cit", "cit", "cit", "ciliz"]})
	hat.atti.connect(func(i: int, s: String, a: Vector3, y: Vector3) -> void:
		say[s] += 1
		print("ATTI %d %s agiz=%s yon=%s" % [i, s, a.snapped(Vector3.ONE * 0.01), y.snapped(Vector3.ONE * 0.01)])
		if a.y < 1.0 or a.y > 1.9 or y.z < 0.95:
			kusur.append("nisan %d" % i))
	hat.komut.connect(func(k: String) -> void: komutlar.append(k))
	bak(Vector3(3.4, 1.62, 6.2), Vector3(0, 1.15, 0))
	await sn(2.5)
	await kare("a1_tut")
	bak(Vector3(-0.2, 1.62, 2.6), Vector3(-1.2, 1.2, 0), 60.0)
	await sn(0.4)
	await kare("a2_tut_yakin")
	hat.hazir()
	await sn(0.9)
	await kare("a3_hazir")
	hat.nisan()
	await sn(1.1)
	bak(Vector3(4.6, 1.62, 1.9), Vector3(-1, 1.3, 0.3))
	await sn(0.2)
	await kare("a4_nisan")
	bak(Vector3(-4.3, 1.55, 0.9), Vector3(-2.2, 1.35, 0.1), 50.0)
	await sn(0.2)
	await kare("a5_nisan_yakin")
	bak(Vector3(-5.6, 1.62, 3.0), Vector3(-1.4, 1.15, 0.5))
	hat.ates()
	await sn(1.9)
	await kare("a6_dalga")
	while say["ciliz"] == 0:
		await get_tree().process_frame
	await sn(0.35)
	await kare("a7_ciliz")
	await sn(1.2)
	await kare("a8_bakis")
	hat.bosalt()
	await sn(1.7)
	await kare("a9_su")
	bak(Vector3(-1.6, 1.6, 2.9), Vector3(-1.2, 0.95, 0), 60.0)
	await sn(0.5)
	await kare("a10_su_yakin")
	await sn(1.5)
	hat.doldur()
	await sn(3.4)
	await kare("a11_doldur")
	await sn(1.3)
	await kare("a12_doldur2")
	print("SAYIM islak ", say, " komut=", komutlar)
	if say != {"ates": 0, "ciliz": 1, "cit": 7}:
		kusur.append("sayim")
	hat.queue_free()
	# Kuru yaylım: iki saf, birden
	say = {"ates": 0, "ciliz": 0, "cit": 0}
	var h2 = TufekHatti.kur(self, {"sayi": 16, "saf": 2, "aralik": 0.8, "islak": 0.0, "dalga": 0.0, "tohum": 5, "doldur_sn": 3.0, "tur": "yeniceri_tufek"})
	h2.position = Vector3(0, 0, 0)
	h2.atti.connect(func(_i: int, s: String, _a: Vector3, _y: Vector3) -> void: say[s] += 1)
	bak(Vector3(6.5, 1.65, 5.2), Vector3(-0.5, 1.2, 1.0))
	await sn(1.5)
	h2.hazir()
	await sn(1.0)
	h2.nisan()
	await sn(1.3)
	await kare("b1_nisan")
	h2.ates()
	await sn(0.16)
	await kare("b2_ates")
	await sn(0.5)
	await kare("b3_duman")
	await sn(2.2)
	await kare("b4_duman2")
	print("SAYIM kuru ", say)
	if say["ates"] < 12 or say["ciliz"] > 0:
		kusur.append("kuru yaylim")
	print("HATTEST ", "PASS" if kusur.is_empty() else "FAIL %s" % [kusur])
	_cik()


signal tamam

## Tek başına koşuyorsa çıkar; toplu karede sıradaki denemeye bırakır
func _cik() -> void:
	if get_tree().current_scene == self:
		get_tree().quit()
	else:
		tamam.emit()
		queue_free()
