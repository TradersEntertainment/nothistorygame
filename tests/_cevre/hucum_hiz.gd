extends Node3D
## SON HÜCUM (level/assault.gd) HIZ SINAMASI. İki kip:
##   --kip=olc  --chapter=26 --deneme [--sirasn=25] [--kare=600]: bölüm açılır, Assault'un alt işlevleri tek tek süreyle çağrılır (yayın motoru)
##   --kip=esit [--kare=600] [--gece=1] [--tohum=0]: eski yol (HUCUM_ESKI) ile yeni yol yan yana, aynı adımlarla; koşanların yeri, pozu, kutusu,
##              düşme anı ve rastgele sıra kare kare karşılaştırılır (pencereli: örnek dönüşümleri başsızda saklanmaz)
##   --kip=kare --chapter=26 --deneme [--sirasn=25,45] [--kayit=C:/oyun/kare/gece28/HIZ/k]: bölümde oyun durdurulur, oyuncunun gözünden dört yöne
##              yeni ve eski yolla çizilmiş kare (…_yeni.png, …_eski.png) ve aralarındaki piksel farkı
const ALT := ["_update_runners", "_update_climbers", "_update_archers", "_update_trebuchets", "_update_teams", "_update_guns", "_update_flying", "_update_stuck"]
var ar := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			ar[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	if ar.get("kip", "olc") == "esit":
		_esit()
		return
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		get_tree().current_scene = null
		var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		kok.add_child(b)
		get_tree().current_scene = b
		if ar.get("kip", "olc") == "kare":
			_kare()
		else:
			_olc()).call_deferred()


func _bul() -> Assault:
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n is Assault:
			return n
	return null


func _kare() -> void:
	while get_tree().current_scene == null or not get_tree().current_scene.scene_file_path.contains("chapter"):
		await get_tree().process_frame
	var once := 0.0
	for sn: String in str(ar.get("sirasn", "25")).split(","):
		await get_tree().create_timer(float(sn) - once).timeout
		once = float(sn)
		var a := _bul()
		var cam := get_viewport().get_camera_3d()
		if a == null or cam == null:
			print("HK assault ya da kamera yok")
			break
		get_tree().paused = true
		var ilk := cam.global_transform
		print("HK sn %s kamera %s %s | dusen %d kosan %d hizli %s" % [sn, cam.get_path(), str(ilk.origin), a._down.size(), a._run.size(), str(a._k_hazir)])
		# 0: olduğu yerden; 1, 2: dış surun yolunda ayakta, mazgaldan ovaya (düz, sağa); 3, 4: gedikte ayakta, ovaya ve sola
		var su := a.sur
		var bk: Array[Transform3D] = [ilk]
		var sy := Vector3(su.mazgal_x(-12.0), su.dis_yol_y() + 1.65, su.dis_yol_on_z())
		var gy := su.gedik_onu()
		gy.y = su.zemin_y(gy.x, gy.z) + 1.65
		for q: Array in [[sy, 0.0, -0.28], [sy, 0.6, -0.4], [gy, 0.0, -0.05], [gy, -0.9, -0.05]]:
			bk.append(a.global_transform * Transform3D(Basis(Vector3.UP, PI + float(q[1])) * Basis(Vector3.RIGHT, float(q[2])), q[0]))
		for k in bk.size():
			cam.global_transform = bk[k]
			var r: Array[Image] = []
			for y in 2:      # yeni yere geçişin ilk kareleri (gölge, örtme) sayılmaz
				await get_tree().process_frame
			for y in 3:      # yeni, yeni (denetim: durmuş oyunda kendiliğinden oynayan: su, kumaş), eski
				_gec(a, y == 2)
				a._update_runners(0.0)
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				r.append(get_viewport().get_texture().get_image())
			_gec(a, false)
			a._update_runners(0.0)
			var ad := "%s_%s_%d" % [ar.get("kayit", "C:/oyun/kare/gece28/HIZ/k"), sn, k]
			r[0].save_png(ad + "_yeni.png")
			r[2].save_png(ad + "_eski.png")
			print("HK %s fark yeni-yeni %s yeni-eski %s" % [ad.get_file(), _ayri(r[0], r[1]), _ayri(r[1], r[2])])
		cam.global_transform = ilk
		get_tree().paused = false
	print("HK bitti")
	get_tree().quit()


func _ayri(x: Image, y: Image) -> String:
	var b := x.get_data()
	var c := y.get_data()
	var n := 0
	var en := 0
	for i in range(0, mini(b.size(), c.size()), 3):
		var f := absi(b[i] - c[i])
		if f > 6:
			n += 1
		en = maxi(en, f)
	return "%d piksel (en %d)" % [n, en]


func _olc() -> void:
	while get_tree().current_scene == null or not get_tree().current_scene.scene_file_path.contains("chapter"):
		await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await get_tree().create_timer(float(ar.get("sirasn", "25"))).timeout
	var a := _bul()
	if a == null:
		print("HH assault yok")
		get_tree().quit()
		return
	a.set_process(false)
	var s := {}
	var en := {}
	var N := int(ar.get("kare", "500"))
	var yer := {}
	var kosan := [[0, 0, 0], [0, 0, 0]]      # yeni/eski: us, kare, en uzun
	for k in N:
		await get_tree().process_frame
		var d := get_process_delta_time()
		a._t += d
		if k % 50 == 0 and a._run[0].size() > 4:
			_gec(a, k % 100 == 50)
		for ad: String in ALT:
			var t := Time.get_ticks_usec()
			a.call(ad, d)
			t = Time.get_ticks_usec() - t
			s[ad] = int(s.get(ad, 0)) + t
			en[ad] = maxi(int(en.get(ad, 0)), t)
			if ad == "_update_runners":
				var q: Array = kosan[0 if a._k_hazir else 1]
				q[0] += t
				q[1] += 1
				q[2] = maxi(q[2], t)
		if k % 50 == 0:
			yer["dusen"] = int(yer.get("dusen", 0)) + a._down.size()
			yer["sirada"] = int(yer.get("sirada", 0)) + a._sirada.size()
			yer["yatan"] = int(yer.get("yatan", 0)) + a._yatan.size()
			yer["ucan"] = int(yer.get("ucan", 0)) + a._flying.size()
	for m in 2:
		if kosan[m][1] > 0:
			print("HH kosanlar %s yol: %.0f us/kare, en uzun %d us (%d kare)" % [["YENI", "ESKI"][m], float(kosan[m][0]) / kosan[m][1], kosan[m][2], kosan[m][1]])
	var top := 0
	for ad: String in ALT:
		top += int(s[ad])
		print("HH %7.1f us/kare  en uzun %6d us  %s" % [float(s[ad]) / N, en[ad], ad])
	print("HH toplam %.2f ms/kare (%d kare) | kosan %d tirmanan %d takim %d top %d | ortalama dusen %.1f sirada %.1f yatan %.1f ucan %.1f" % [
		top / 1000.0 / N, N, a._run.size(), a._climb.size(), a._teams.size(), a._guns.size(),
		yer["dusen"] / ceilf(N / 50.0), yer["sirada"] / ceilf(N / 50.0), yer["yatan"] / ceilf(N / 50.0), yer["ucan"] / ceilf(N / 50.0)])
	await _tirman_olc(a)
	_zemin_olc(a)
	get_tree().quit()


## Tırmananlar durum durum: kaç µs
func _tirman_olc(a: Assault) -> void:
	var u := {}
	for k in 300:
		await get_tree().process_frame
		var d := get_process_delta_time()
		a._t += d
		a._update_runners(d)
		var goz: Vector3 = a._kam.global_position if a._kam else Vector3.INF
		var dunya := a.global_transform
		for c: Dictionary in a._climb:
			var s: Soldier = c["node"]
			var ad := "tirman" if float(c["fall"]) < 0.0 and float(c["a"]) >= 1.0 else ("yaklas" if float(c["fall"]) < 0.0 else ("yatan" if s.position.y <= Assault.ground_y(s.position.x, s.position.z) + 0.16 else "dusus"))
			var yer: Vector3 = c["lp"] if c.has("lp") else s.position
			var t := Time.get_ticks_usec()
			a._climber_step(c, s, d, goz, dunya)
			var t1 := Time.get_ticks_usec()
			if a._tirmanis(c) == null:
				c["lp"] = s.position
			a._too_close(c, c["lp"], yer)
			var t2 := Time.get_ticks_usec()
			var q: Array = u.get_or_add(ad, [0, 0, 0])
			q[0] += t1 - t
			q[1] += t2 - t1
			q[2] += 1
	for ad: String in u:
		print("HH tirmanan %-7s %6.1f kisi/kare adim %.1f us  yakinlik %.1f us" % [ad, u[ad][2] / 300.0, float(u[ad][0]) / u[ad][2], float(u[ad][1]) / u[ad][2]])
	var s: Soldier = a._climb[0]["node"]
	var p := s.position
	var t := Time.get_ticks_usec()
	for k in 200:
		s.position = p + Vector3(0, 0.0001 * (k % 2), 0)
	print("HH asker yeri yazma %.2f us (alt dugum %d)" % [(Time.get_ticks_usec() - t) / 200.0, s.find_children("*", "", true, false).size()])
	s.position = p
	t = Time.get_ticks_usec()
	for k in 200:
		a._goz_onunde(p)
	print("HH _goz_onunde %.2f us" % [(Time.get_ticks_usec() - t) / 200.0])
	t = Time.get_ticks_usec()
	var g := 0
	for k in 100:
		a._k_say[g][0] = -1
		a._poz_ver(g, 0, 20, Vector3.ZERO, Vector3.ONE)
	print("HH _poz_ver %.2f us" % [(Time.get_ticks_usec() - t) / 100.0])
	t = Time.get_ticks_usec()
	for k in 100:
		a._run_flames.buffer = a._k_fa
	print("HH alev dizisi verme %.2f us (%d ornek)" % [(Time.get_ticks_usec() - t) / 100.0, a._k_alev_acik.size()])


## Aynı oyunda iki yol arasında geçiş (koşanların ilerlemesi taşınır)
func _gec(a: Assault, eski: bool) -> void:
	if eski == not a._k_hazir:
		return
	for i in a._run.size():
		if eski:
			a._run[i][3] = a._k_t[i]
		else:
			a._k_t[i] = a._run[i][3]
	a._k_hazir = not eski
	if not eski:
		a._k_yat.fill(0)
		for g in a._runners.size():      # eski yol ağlara kendisi yazdı: hepsi yeniden verilir
			a._k_say[g].fill(-1)
			a._k_yuva[g].fill(-1)
		for g in a._runners.size():
			for i in a._k_ids[g]:
				a._parca_kur(i, a._k_t[i] * a._k_boy[i], a._k_kutu[g])


## Zemin sorusunun kendisi: koşanların o anki yerlerinde çağrı başına süre
func _zemin_olc(a: Assault) -> void:
	var p: Array[Vector3] = []
	for i in a._run.size():
		for k in 8:
			p.append(a._run_pos(a._run[i], k / 8.0))
	var t := Time.get_ticks_usec()
	for q in p:
		Assault.ground_y(q.x, q.z)
	print("HH zemin %.2f us/cagri (%d nokta)" % [float(Time.get_ticks_usec() - t) / p.size(), p.size()])
	var g := SurSet.etkin
	if g:
		var ova := 0
		var hen := 0
		var ter := 0
		for q in p:
			if q.z > g.hendek_z1() + 0.9:
				ova += 1
			elif q.z >= g.hendek_z0():
				hen += 1
			else:
				ter += 1
		print("HH yer payi: ova %d hendek %d teras %d | ova_y %.3f teras_y %.3f dip %.3f z0 %.2f z1 %.2f sur_z1 %.2f gecis %s" % [ova, hen, ter, g.ova_y(), g.teras_y(), g.hendek_dip_y(), g.hendek_z0(), g.hendek_z1(), g.dis_sur_z1(), str(g.gecisler())])


# ------------------------------------------------------------------ eşitlik

var sur: SurSet
var _en := {}            # ölçü -> en büyük fark
var _say := {}


## --once=1: eski olarak dosyanın son kayıttaki hâli (tests/_cevre/_hucum_once.gd: `git show`dan class_name'siz kopya) kurulur
func _hucum(eski: bool) -> Node3D:
	var a: Node3D
	if eski and ar.get("once", "0") == "1":
		a = (load("res://tests/_cevre/_hucum_once.gd") as GDScript).new()
	else:
		a = Assault.new()
		a.eski_yol = eski
	a.icten = ar.get("icten", "1") == "1"
	a.sur = sur
	a.night = ar.get("gece", "1") == "1"
	a.keep = Rect2(-40.0, -10.0, 80.0, 36.0 + sur.ova_ofs().z)
	a.live_span = 30.0
	a.intensity = 1.5
	add_child(a)
	a.set_process(false)
	a.build()
	return a


func _buyuk(ad: String, x: float) -> void:
	_en[ad] = maxf(float(_en.get(ad, 0.0)), x)


func _artir(ad: String, n := 1) -> void:
	_say[ad] = int(_say.get(ad, 0)) + n


func _esit() -> void:
	sur = SurSet.yeni()
	SurSet.etkin = sur
	var dk := Node3D.new()
	add_child(dk)
	var rn := RandomNumberGenerator.new()
	rn.seed = 77 + int(ar.get("tohum", "0"))
	load("res://scripts/level/savas_alani.gd")._dokuntu(dk, sur, rn, [])
	_zemin_esit(rn)
	var a := _hucum(true)
	var b := _hucum(false)
	if ar.has("tohum"):
		a.rng.seed = 991 + int(ar["tohum"])
		b.rng.seed = a.rng.seed
	a._ok_rn.seed = 7
	b._ok_rn.seed = 7
	print("HE kosan %d hizli %s | eski yol hizli %s" % [b._run.size(), b._k_hazir, str(a.get("_k_hazir"))])
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	var N := int(ar.get("kare", "900"))
	var ta := 0
	var tb := 0
	for k in N:
		await get_tree().process_frame
		# göz: surun üstünden ovaya, sonra terasa ve gediğe, sonra şehre (yatanlar kalkabilsin), sonra ovada yürüyenlerin arasından
		var ev := (k / 150) % 5
		if ev == 0:
			cam.look_at_from_position(Vector3(6, sur.dis_yol_y() + 1.6, sur.dis_yol_z()), Vector3(-4, -6, 60))
		elif ev == 1:
			cam.look_at_from_position(Vector3(5, 2.6, sur.dis_sur_z1() + 7.0), Vector3(-1, 0.5, sur.dis_sur_z1()))
		elif ev == 2:
			cam.look_at_from_position(Vector3(0, 1.7, 4), Vector3(0, 1.7, -30))
		elif ev == 3:
			cam.look_at_from_position(Vector3(20, sur.ova_y() + 1.7, sur.ova_z0() + 4.0), Vector3(48, sur.ova_y() + 1.0, sur.ova_z0() + 14.0))
		else:
			cam.look_at_from_position(Vector3(0, 1.7, 4), Vector3(0, 1.7, 30))
		var dt := rn.randf_range(0.008, 0.05)
		if k > 0:
			_kiyas_govde(a, b)
		if k % 90 == 20:
			for h: Node3D in [a, b]:
				seed(5)
				h.volley(Vector3(4, sur.teras_y(), sur.dis_sur_z1() + 5.0), 6.0, 18)
		if k == N / 2:      # gedik kapanır gibi: zemin bölüm sırasında değişir
			sur._moloz = []
		if k == N / 2 + 60:
			sur._moloz = _mol
		var t := Time.get_ticks_usec()
		a._t += dt
		a._update_runners(dt)
		ta += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		b._t += dt
		b._update_runners(dt)
		tb += Time.get_ticks_usec() - t
		for ad: String in ALT.slice(1):
			t = Time.get_ticks_usec()
			a.call(ad, dt)
			var t1 := Time.get_ticks_usec()
			b.call(ad, dt)
			var u: Array = _alt_us.get_or_add(ad, [0, 0])
			u[0] += t1 - t
			u[1] += Time.get_ticks_usec() - t1
		_kiyas(a, b, k)
	print("HE sure: eski %.0f us/kare, yeni %.0f us/kare (yalniz kosanlar, %d kare)" % [float(ta) / N, float(tb) / N, N])
	for ad: String in _alt_us:
		print("HE sure %-22s eski %6.0f yeni %6.0f us/kare" % [ad, float(_alt_us[ad][0]) / N, float(_alt_us[ad][1]) / N])
	for ad: String in _en:
		print("HE en buyuk fark  %-34s %.7f" % [ad, _en[ad]])
	for ad: String in _say:
		print("HE say  %-40s %d" % [ad, _say[ad]])
	print("HE bitti")
	get_tree().quit()


var _mol: Array = []


var _alt_us := {}


## Karenin sonunda (tırmanma animasyonu işledikten sonra) çizilen kökler
func _kiyas_govde(a: Node3D, b: Node3D) -> void:
	for i in a._climb.size():
		var x: Node3D = a._climb[i]["node"]
		var y: Node3D = b._climb[i]["node"]
		_buyuk("tirmanan govde yer m", x.global_position.distance_to(y.global_position))
		_buyuk("tirmanan govde donus", x.global_basis.y.distance_to(y.global_basis.y))
		var cx := x.get_node_or_null("ClimbAnim")
		var cy := y.get_node_or_null("ClimbAnim")
		if (cx == null) != (cy == null):
			_artir("TIRMANMA DUGUMU AYRI")
		elif cx:
			_buyuk("tirmanma adimi", absf(cx.s - cy.s))
			# bağlandığı an rig'in nefesi kalça boyunu değiştirir (iki ayrı asker, rastgele evre: iki yolda da olur): o pay düşülür
			_buyuk("tirmanan govde yer m (kalca payi dusuk)", x.global_position.distance_to(y.global_position + cx._u * (cx._root_off - cy._root_off) * smoothstep(0.0, 1.0, cx._blend)))
			_artir("tirmanan-kare")
			if cx.full != cy.full:
				_artir("TIRMANMA SURUMU AYRI")
	for i in a._teams.size():
		for j in 3:
			var x: Node3D = a._teams[i]["men"][j]
			var y: Node3D = b._teams[i]["men"][j]
			_buyuk("takim adam donus (asker adimindan sonra)", x.global_basis.z.distance_to(y.global_basis.z))
	for i in mini(a._flying.size(), b._flying.size()):
		if not is_instance_valid(a._flying[i][0]) or not is_instance_valid(b._flying[i][0]):
			continue
		var x: Transform3D = (a._flying[i][0] as Node3D).global_transform
		var y: Transform3D = (b._flying[i][0] as Node3D).global_transform
		if a._flying[i].size() > 3:
			_buyuk("ucan ok yer m", x.origin.distance_to(y.origin))
			_buyuk("ucan ok donus", maxf(x.basis.x.distance_to(y.basis.x), x.basis.z.distance_to(y.basis.z)))
			_artir("ucan ok-kare")


func _kiyas(a: Node3D, b: Node3D, k: int) -> void:
	if a.rng.state != b.rng.state:
		_artir("RNG AYRI")
	if a._down != b._down:
		_artir("DUSEN AYRI")
	if a._sirada != b._sirada:
		_artir("SIRADA AYRI")
	if a._yatan != b._yatan:
		_artir("YATAN AYRI")
	_artir("dusen kosan-kare", a._down.size())
	_artir("bekleyen kosan-kare", a._sirada.size())
	_artir("yatan kosan-kare", a._yatan.size())
	for i in a._run.size():
		if float(a._run[i][3]) != b._k_t[i]:
			_artir("ILERLEME AYRI")
	for g in a._runners.size():
		var ma: Array = a._runners[g][0]
		var mb: Array = b._runners[g][0]
		for m in ma.size():
			var x: MultiMesh = ma[m].multimesh
			var y: MultiMesh = mb[m].multimesh
			if x.visible_instance_count != y.visible_instance_count or ma[m].visible != mb[m].visible:
				_artir("POZ SAYISI AYRI")
				continue
			_buyuk("kutu kosesi m", maxf((x.custom_aabb.position - y.custom_aabb.position).abs()[(x.custom_aabb.position - y.custom_aabb.position).abs().max_axis_index()],
				(x.custom_aabb.end - y.custom_aabb.end).abs()[(x.custom_aabb.end - y.custom_aabb.end).abs().max_axis_index()]))
			for j in x.visible_instance_count:
				_kiyas_xf("poz%d" % m, x.get_instance_transform(j), _oku(b._k_ornek[g][m], j), k)
				_artir("kiyaslanan ornek")
	if a._run_flames:
		for e: Array in [["alev", a._run_flames, b._k_fa], ["hale", a._run_hale, b._k_fh], ["sap", a._run_sap, b._k_fs]]:
			for j in (e[1] as MultiMesh).instance_count:
				var u: Transform3D = (e[1] as MultiMesh).get_instance_transform(j)
				var v := _oku(e[2], j)
				if (u.origin.y < -100.0) != (v.origin.y < -100.0):
					# eski yol: yatan toprağa gömülüp sıraya girdiği tek karede meşalesini yerde yakıyordu
					var ki: int = a._run_flame.find_key(j)
					_artir("mesale: eskide tek kare yerde yaniyor" if a._sirada.has(ki) and u.origin.y > -100.0 else "MESALE AYRI")
				else:
					_kiyas_xf(e[0], u, v, k)
	for i in a._climb.size():
		_buyuk("tirmanan mantik yeri m", (a._climb[i].get("lp", Vector3.ZERO) as Vector3).distance_to(b._climb[i].get("lp", Vector3.ZERO)))
		if a._climb[i]["t"] != b._climb[i]["t"] or a._climb[i]["fall"] != b._climb[i]["fall"] or a._climb[i]["a"] != b._climb[i]["a"]:
			_artir("TIRMANAN AYRI")
	for i in a._teams.size():
		for j in 3:
			_buyuk("takim m", (a._teams[i]["men"][j] as Node3D).position.distance_to((b._teams[i]["men"][j] as Node3D).position))
			_buyuk("takim adam yonu (verildigi an)", (a._teams[i]["men"][j] as Node3D).basis.z.distance_to((b._teams[i]["men"][j] as Node3D).basis.z))
		_buyuk("takim merdiveni m", (a._teams[i]["lad"] as Node3D).position.distance_to((b._teams[i]["lad"] as Node3D).position))
	if a._flying.size() != b._flying.size() or a._stuck.size() != b._stuck.size():
		_artir("OK SAYISI AYRI")


func _oku(b: PackedFloat32Array, j: int) -> Transform3D:
	j *= 12
	return Transform3D(Vector3(b[j], b[j + 4], b[j + 8]), Vector3(b[j + 1], b[j + 5], b[j + 9]), Vector3(b[j + 2], b[j + 6], b[j + 10]), Vector3(b[j + 3], b[j + 7], b[j + 11]))


func _kiyas_xf(ad: String, u: Transform3D, v: Transform3D, k: int) -> void:
	var f := u.origin.distance_to(v.origin)
	_buyuk(ad + " yer m", f)
	if f > 0.01:
		_artir(ad + " 1 CM'DEN COK")
		if int(_say[ad + " 1 CM'DEN COK"]) < 4:
			print("HE ornek %s kare %d eski %s yeni %s" % [ad, k, u, v])
	_buyuk(ad + " donus", maxf(u.basis.x.distance_to(v.basis.x), maxf(u.basis.y.distance_to(v.basis.y), u.basis.z.distance_to(v.basis.z))))


# ---- zemin: SurSet.zemin_y'nin 28 Aralık öncesi hâli (HEAD ce) ile bit bit kıyas

func _eski_taban(g: SurSet, z: float) -> float:
	if z < g.dis_sur_z1():
		return 0.0
	if z < g.hendek_z0():
		return g.teras_y()
	if z < g.hendek_z1():
		return g.hendek_dip_y()
	return g.ova_y()


func _eski_profil(g: SurSet, z: float) -> float:
	for i in g._moloz.size() - 1:
		var p: Vector2 = g._moloz[i]
		var q: Vector2 = g._moloz[i + 1]
		if z >= p.x and z <= q.x:
			return lerpf(p.y, q.y, (z - p.x) / maxf(q.x - p.x, 0.001))
	return (g._moloz[0] as Vector2).y if z < (g._moloz[0] as Vector2).x else (g._moloz[g._moloz.size() - 1] as Vector2).y


func _eski_moloz(g: SurSet, x: float, z: float) -> float:
	if g._moloz.is_empty() or z < (g._moloz[0] as Vector2).x or z > (g._moloz[g._moloz.size() - 1] as Vector2).x:
		return -INF
	var yc := _eski_profil(g, z)
	var tb := _eski_taban(g, z)
	var dx := absf(x)
	if dx <= 1.05:
		return yc
	var f := SurSet.AG.yelpaze_f(yc - tb)
	var omuz := lerpf(yc, tb, lerpf(0.35, 0.05, f))
	var dis := lerpf(tb, yc, 0.72 * f)
	if dx <= 3.0:
		return lerpf(yc, omuz, (dx - 1.05) / 1.95)
	if dx <= 4.6:
		return lerpf(omuz, dis, (dx - 3.0) / 1.6)
	if f > 0.0 and dx <= 4.6 + SurSet.AG.YELPAZE:
		return lerpf(dis, tb, (dx - 4.6) / SurSet.AG.YELPAZE)
	return -INF


func _eski_zemin(g: SurSet, x: float, z: float) -> float:
	var yy := _eski_taban(g, z)
	var zm0 := g.hendek_z0()
	var zm1 := g.hendek_z1()
	if z >= g.dis_sur_z1() and z < zm0:
		if z >= zm0 - 1.8 and z < zm0 - 0.9 and not g._gecis_onunde(x, 0.3):
			yy = g.teras_y() + 1.6 + 0.12
		elif z >= zm0 - 0.9:
			yy = g.teras_y() + 0.12
	elif z >= zm0 and z <= zm1:
		for q: Dictionary in g.gecisler():
			var hw := float(q["en"]) * 0.5
			var dxg := absf(x - float(q["x"]))
			if String(q["tur"]) == "dolgu" and dxg <= hw + 2.0:
				var top := g.ova_y() + 0.06
				yy = maxf(yy, top if dxg <= hw else lerpf(top, g.hendek_dip_y(), (dxg - hw) / 2.0))
			elif String(q["tur"]) == "kalas" and dxg <= 0.8 and (not g.kalas_takili.is_valid() or bool(g.kalas_takili.call())):
				yy = maxf(yy, g.ova_y() + 0.04)
	elif z > zm1 and z < zm1 + 0.9:
		yy = g.ova_y() + 0.02
	if g.dokuntu_y.is_valid():
		yy = maxf(yy, g.dokuntu_y.call(x, z))
	var m := _eski_moloz(g, x, z)
	return maxf(yy, m) if m > -INF else yy


func _zemin_esit(rn: RandomNumberGenerator) -> void:
	_mol = sur._moloz
	var takili := [true]
	sur.kalas_takili = func() -> bool: return takili[0]
	for tur in 3:
		if tur == 1:
			sur._moloz = []
			takili[0] = false
		if tur == 2:
			sur._moloz = _mol
			takili[0] = true
		var ayri := 0
		var en := 0.0
		var pts: Array[Vector2] = []
		for i in 60000:
			var dar := i % 3 == 0
			pts.append(Vector2(rn.randf_range(-12.0, 12.0) if dar else rn.randf_range(-75.0, 75.0), rn.randf_range(-5.0, 75.0)))
		for z: float in [sur.dis_sur_z1(), sur.hendek_z0(), sur.hendek_z1(), sur.hendek_z0() - 0.9, sur.hendek_z0() - 1.8, sur.hendek_z1() + 0.9]:
			for i in 200:
				pts.append(Vector2(-50.0 + i * 0.5, z))
		for q: Vector2 in _mol:
			for i in 100:
				pts.append(Vector2(-10.0 + i * 0.2, q.x))
		var e: PackedFloat64Array = []
		var y: PackedFloat64Array = []
		var t0 := Time.get_ticks_usec()
		for q in pts:
			e.append(_eski_zemin(sur, q.x, q.y))
		var t1 := Time.get_ticks_usec()
		for q in pts:
			y.append(sur.zemin_y(q.x, q.y))
		var t2 := Time.get_ticks_usec()
		for i in pts.size():
			if e[i] != y[i]:
				ayri += 1
				en = maxf(en, absf(e[i] - y[i]))
				if ayri < 4:
					print("HE zemin ayri %s eski %f yeni %f" % [pts[i], e[i], y[i]])
		print("HE zemin tur %d: %d nokta, ayri %d (en %.6f m), eski %.2f us yeni %.2f us/cagri" % [tur, pts.size(), ayri, en, float(t1 - t0) / pts.size(), float(t2 - t1) / pts.size()])
	sur.kalas_takili = Callable()
