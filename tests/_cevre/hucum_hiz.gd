extends Node3D
## SON HÜCUM (level/assault.gd) HIZ SINAMASI.
##   --kip=olc  --chapter=26 --deneme [--sirasn=25] [--kare=600]: bölüm açılır, Assault'un alt işlevleri tek tek süreyle çağrılır (yayın motoru)
## (Eski ve yeni yolu kıyaslayan esit ve kare kipleri, koşanlar npc/kosu_agi.gd'ye geçince kalktı)
const ALT := ["_update_runners", "_update_climbers", "_update_archers", "_update_trebuchets", "_update_teams", "_update_guns", "_update_flying", "_update_stuck"]
var ar := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			ar[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		get_tree().current_scene = null
		var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		kok.add_child(b)
		get_tree().current_scene = b
		_olc()).call_deferred()


func _bul() -> Assault:
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n is Assault:
			return n
	return null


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
	var kosan := [0, 0]      # us, en uzun
	a.agi.set_process(false)
	for k in N:
		await get_tree().process_frame
		var d := get_process_delta_time()
		a._t += d
		for ad: String in ALT:
			var t := Time.get_ticks_usec()
			a.call(ad, d)
			t = Time.get_ticks_usec() - t
			s[ad] = int(s.get(ad, 0)) + t
			en[ad] = maxi(int(en.get(ad, 0)), t)
		var tk := Time.get_ticks_usec()
		a.agi.isle()
		a.agi._process(d)
		tk = Time.get_ticks_usec() - tk
		kosan[0] += tk
		kosan[1] = maxi(kosan[1], tk)
		if k % 50 == 0:
			yer["dusen"] = int(yer.get("dusen", 0)) + a._down.size()
			yer["sirada"] = int(yer.get("sirada", 0)) + a._sirada.size()
			yer["yatan"] = int(yer.get("yatan", 0)) + a._yatan.size()
			yer["ucan"] = int(yer.get("ucan", 0)) + a._flying.size()
	print("HH kosanlar (kosu_agi) %.0f us/kare, en uzun %d us (%d kare)" % [float(kosan[0]) / N, kosan[1], N])
	var top: int = kosan[0]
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
