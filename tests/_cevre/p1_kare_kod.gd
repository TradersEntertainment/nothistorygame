extends RefCounted
## Ortak parçaların oyun içi kareleri, oyuncunun gözünden (26o'nun ilk dalgası):
##   ET=p1_26o SURE=400 bash C:/oyun/arac/kapak.sh 26o --bekle=4 --adet=0 --kodbekle=150 --kod=C:/oyun/ot/tests/_cevre/p1_kare_kod.gd
## Kareler: C:/oyun/kare/gece28/P1/26o_<an>.jpg
const VarisIsi := preload("res://scripts/combat/varis_isi.gd")
const Yakalanma := preload("res://scripts/level/yakalanma.gd")
const DIZIN := "C:/oyun/kare/gece28/P1/"
var ch: Node3D
var pl: Player
var hud: Hud


func _sn(s: float) -> void:
	await ch.get_tree().create_timer(s).timeout


func _cek(ad: String) -> void:
	pl.camera.make_current()
	await ch.get_tree().process_frame
	await RenderingServer.frame_post_draw
	ch.get_viewport().get_texture().get_image().save_jpg(DIZIN + "26o_" + ad + ".jpg", 0.9)
	print("P1KARE ", ad)


func kos(p_ch: Node, p_pl: Node) -> void:
	ch = p_ch
	pl = p_pl
	hud = ch.get("hud")
	pl.camera.make_current()
	var t := 0.0
	while (ch.get("attackers") as Array).is_empty() and t < 90.0:
		await ch.get_tree().process_frame
		t += ch.get_process_delta_time()
	var at: Array = ch.get("attackers")
	print("P1KARE dalga %d kişi, %.0f sn" % [at.size(), t])
	var sur = ch.get("sur")
	var gedik: Vector3 = sur.gedik() + Vector3(0, 3, 0)
	var m: Node3D = ch.get("climb_ladder")
	m.visible = true
	var ust: float = sur.dis_yol_y() + 1.0
	var mazgal: Array = []
	for x: float in [-6.0, -2.0, 3.0, 7.0]:
		mazgal.append(Vector3(x, ust, sur.dis_sur_z1()))
	pl.frozen = true
	var zemin := Callable(ch, "_zemin_o")
	# 1. Yakından, düz ovada: her iş bir askerde
	var orta: Vector3 = ch.call("_ova", Vector3(18.0, 0.0, 50.0))
	for i in at.size():
		var a: Node3D = at[i]
		a.set_meta("donuyor", true)      # bölümün kendi yürüyüşü bırakır
		a.remove_meta("stage_walk")
		var yer := orta + Vector3((i - 2.5) * 1.5, 0, 0)
		a.global_position = Vector3(yer.x, zemin.call(yer.x, yer.z), yer.z)
	var ayar := {"bak": gedik, "oyuncu": pl, "hedefler": mazgal, "zemin": zemin, "siner": Vector2(2.0, 3.0), "nisanci": {"menzil": 120.0, "bekle": Vector2(0.8, 1.6)}}
	var isler: Array = VarisIsi.dagit(at, ["kalkan", "ok", "siper", "tas"], ayar)
	_yerles(orta + Vector3(2.5, 0, -4.6), orta + Vector3(0, 1.2, 0))
	for i in 6:
		await _sn(1.3)
		await _cek("yakin_%d" % i)
	print("P1KARE isler ", isler.map(func(v: Node) -> String: return "%s:%d" % [v.is_adi, v.sayi] if is_instance_valid(v) else "-"))
	# 2. Merdiven: çıkar, geri atılır, kalkar
	var t0: Node3D = at[0]
	var ayak := m.global_position
	VarisIsi.birak(t0)
	t0.global_position = Vector3(ayak.x, zemin.call(ayak.x, ayak.z + 1.2), ayak.z + 1.2)
	var v0: Node = VarisIsi.ver(t0, "tirman", {"merdiven": m, "zemin": zemin, "oyuncu": pl})
	_yerles(ayak + Vector3(-4.6, 0, 2.2), ayak + Vector3(0, 3.6, -0.8))
	for i in 14:
		await _sn(1.2)
		await _cek("merdiven_%d" % i)
	print("P1KARE merdiven atildi=", v0.sayi if is_instance_valid(v0) else -1, " kisi=", t0.global_position, " zemin=", zemin.call(t0.global_position.x, t0.global_position.z))
	# 3. Yakalanma: kısa yol, kolundan tutulup götürülür (düz ova)
	var tutan: Node3D = at[2]
	VarisIsi.birak(tutan)
	_yerles(orta + Vector3(0, 0, 7.0), gedik)
	var p := pl.global_position
	tutan.global_position = Vector3(p.x + 1.0, zemin.call(p.x + 1.0, p.z - 1.6), p.z - 1.6)
	pl.frozen = false
	Yakalanma.geri(ch, p + Vector3(0, 0, 9), {"tutan": tutan, "zemin": zemin, "bak": tutan.global_position})
	for i in 9:
		await _sn(0.5)
		await _cek("yakala_%d" % i)
	print("P1KARE yakala oyuncu ", p, " -> ", pl.global_position)
	print("P1KARE bitti")


func _yerles(yer: Vector3, bak: Vector3) -> void:
	pl.global_position = Vector3(yer.x, float(ch.call("_zemin_o", yer.x, yer.z)) + 0.05, yer.z)
	pl.velocity = Vector3.ZERO
	pl.face(bak)
