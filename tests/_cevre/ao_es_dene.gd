extends Node3D
## Ağız yamasının gölge eşlemesi eski/yeni: aynı kişide iki yol da aynı baytları yazmalı (g_deri_yuz_yama.ao_esle iş parçacığına alındı).
##   bash C:/oyun/arac/sahne_kare.sh ao_es ao_es_dene.tscn [--kim=fatih,tolga2]   (eskisi: _yama_eski.gd)
const Yeni := preload("res://scripts/npc/g_deri_yuz_yama.gd")
const Eski := preload("res://tests/_cevre/_yama_eski.gd")
const KisiAo := preload("res://scripts/npc/kisi_ao.gd")


func _ready() -> void:
	var kim := "fatih,tolga2,nihat2,vezir,zaganos,hikmet,halil2,biz_kadin,osm_cocuk,biz_erkek"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kim="): kim = a.substr(6)
	GameState.autotest = true
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(0, 1.6, 4), Vector3(0, 1.5, 0))
	var bozuk := 0
	var yamali := 0
	var i := 0
	for ad in kim.split(","):
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": 3})
		p.set_meta("gderi_model", ad)
		p.set_meta("no_chat", true)
		add_child(p)
		i += 1
		p.position = Vector3(0, 0, 0)
		await _bekle(20)
		var mi := Yeni.dugum(p)
		if mi == null:
			print("AOES %s yama yok" % ad)
			p.queue_free()
			continue
		yamali += 1
		var sonuc: Array = []
		var sure: Array = []
		for yol: int in 3:      # yeni, eski, yeni
			var Y: Variant = Eski if yol == 1 else Yeni
			for t in 200:
				if _dokular(mi).size() > 0:
					break
				await _bekle(1)
			for e: Array in _dokular(mi):
				var b := FileAccess.get_file_as_bytes(KisiAo.DIZIN.path_join(e[0] + ".bin"))
				b.resize(KisiAo.EN * (e[1] as ImageTexture).get_height() * 2)
				(e[1] as ImageTexture).update(Image.create_from_data(KisiAo.EN, (e[1] as ImageTexture).get_height(), false, Image.FORMAT_RG8, b))
			(Y._ao_es as Dictionary).clear()
			var en := 0
			for t in 300:
				var u := Time.get_ticks_usec()
				var tamam: bool = Y.ao_esle(mi)
				en = maxi(en, Time.get_ticks_usec() - u)
				if tamam:
					break
				await _bekle(1)
			await _bekle(30)
			sonuc.append(_dokular(mi).map(func(e: Array) -> int: return hash((e[1] as ImageTexture).get_image().get_data())))
			sure.append(en / 1000.0)
		var ham := _dokular(mi).map(func(e: Array) -> int:
			var b := FileAccess.get_file_as_bytes(KisiAo.DIZIN.path_join(e[0] + ".bin"))
			b.resize(KisiAo.EN * (e[1] as ImageTexture).get_height() * 2)
			return hash(b))
		var ayni: bool = sonuc[0] == sonuc[1] and sonuc[1] == sonuc[2]
		bozuk += int(not ayni)
		print("AOES %s doku=%d degisen=%s en uzun kare payi ms yeni=%.1f eski=%.1f yeni=%.1f %s" % [ad, ham.size(), str(sonuc[1] != ham), sure[0], sure[1], sure[2], "AYNI" if ayni else "FARKLI " + str(sonuc)])
		p.queue_free()
		await _bekle(3)
	print("AOES yamali=%d bozuk=%d %s" % [yamali, bozuk, "PASS" if bozuk == 0 and yamali > 0 else "FAIL"])
	OS.kill(OS.get_process_id())


func _dokular(mi: MeshInstance3D) -> Array:
	var l: Array = []
	for q in mi.get_parent().get_children():
		var g := q as MeshInstance3D
		if g == null or g.mesh == null:
			continue
		for i in g.mesh.get_surface_count():
			var bm := g.get_active_material(i)
			if bm != null and bm.has_meta("kisi_ao"):
				if KisiAo.doku(bm) == null:
					return []
				l.append([str(bm.get_meta("kisi_ao")), KisiAo.doku(bm)])
	return l


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame
