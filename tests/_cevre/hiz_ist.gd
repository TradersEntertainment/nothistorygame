extends Node3D
## Bütün şehrin (İstanbul v2: 23, 24, 6, 10h, 12b…) kurulum süresi ve öğe kaydının (oge_kayit.gd) eşitlik sınaması, görüntüsüz.
## UZUN=1 SURE=600 N=900 bash arac/bassiz.sh res://tests/_cevre/hiz_ist.tscn
##   ilk koşu kayıtları yazar; ikinci koşu onlardan serer. BOLUM=24: başka bölümün şehri
##   OZET=1: her öğenin her katmanının içerik özeti (ağ, malzeme, katı, yer): kayıtsız (IST_OGE_KAYIT=0) ve kayıtlı koşunun OGEOZET satırları aynı olmalı


func _ready() -> void:
	_kos.call_deferred()


func _kos() -> void:
	var b := OS.get_environment("BOLUM")
	var yol := "res://tests/_cevre/v2/chapter%s.gd" % (b if b != "" else "23")
	var sah: Node3D = (load(yol) as GDScript).new()
	get_tree().root.add_child(sah)
	IstSehir.parcalar_acik = OS.get_environment("PARCA") != "0"
	IstSehir.on_pisirme = OS.get_environment("ONPIS") != "0"      # 0: yalnız uzak katmanlar (hızlı koşu)
	var t := Time.get_ticks_msec()
	var bolge := OS.get_environment("BOLGE")
	if bolge == "camp":
		World1453.build(sah, "camp", [], false)
	else:
		var sr := ByzCity.SUR_RECT
		sr.size.x = IstBaglama.SurHub.HUB_IC_X - sr.position.x
		World1453.build(sah, "byz_walls", [sr, ByzCity.saray_rect()], OS.get_environment("GECE") != "")
	print("HIZIST kurulum_ms=%d dugum=%d kayit=%s" % [Time.get_ticks_msec() - t, get_tree().get_node_count(), IstSehir.OGE.say])
	for a: String in IstSehir.OGE.neden:
		print("HIZIST sigmadi %s · %s" % [a, IstSehir.OGE.neden[a]])
	if OS.get_environment("OZET") != "":
		_ozetle(IstSehir.active)
	if OS.get_environment("HUCRE") != "":
		_hucreler(IstMahalleDoku.aktif, int(OS.get_environment("HUCRE")))
	await _gurultu_ayni()
	IstSokak.onbellek_bekle()
	get_tree().quit()


## İş parçacığında çizilen gürültü dokusu ile _avg'nin hemen çizdiği aynı mı
func _gurultu_ayni() -> void:
	for ad: String in ["wood", "dust", "concrete"]:
		var gd := Props._noise(ad)
		var hemen := World1453._gurultu_resmi(gd)
		if gd.get_image() == null:
			await gd.changed
		var asil := gd.get_image().duplicate() as Image
		asil.clear_mipmaps()
		print("HIZIST gurultu %s ayni=%s" % [ad, hemen.get_data() == asil.get_data()])


## HUCRE=n: her n'inci mahalle hücresi iki yolla kurulur (ağ yerinde / iş parçacığında): aynı mı, ana iş parçacığını en çok ne kadar tutuyor
func _hucreler(m: IstMahalleDoku, her: int) -> void:
	m.set_process(false)
	m._is_kuyrugu.clear()
	var say := 0
	var hata := 0
	var en := [0.0, 0.0]
	var top := [0.0, 0.0]
	var adlar := m._cells.keys()
	for i in range(0, adlar.size(), her):
		for h: int in [1, 2]:
			var iz: Array = []
			for yol in 2:
				IstMahalleDoku.ayri_pisir = yol == 1
				m._cells[adlar[i]]["durum"] = -1
				m._is_basla([adlar[i], h])
				while not m._is_acik.is_empty():
					if m._is_acik.has("ayri") and m._is_acik["tmp"] == null:
						while not World1453.ayri_bitti(m._is_acik["ayri"]):
							OS.delay_usec(200)
					var t := Time.get_ticks_usec()
					var kur: bool = m._is_acik["i"] < (m._cells[adlar[i]]["oge"] as Array).size()
					m._is_adim()
					var ms := (Time.get_ticks_usec() - t) / 1000.0
					if not kur:
						en[yol] = maxf(en[yol], ms)
						top[yol] += ms
				iz.append(_gorunen(m._cells[adlar[i]]["node"]) + _gorunen(m._cells[adlar[i]]["body"]))
			say += 1
			if iz[0] != iz[1]:
				hata += 1
				for j in maxi(iz[0].size(), iz[1].size()):
					var a: String = iz[0][j] if j < iz[0].size() else "yok"
					var b: String = iz[1][j] if j < iz[1].size() else "yok"
					if a != b:
						print("HUCRE FARK %s/%d %s | %s" % [adlar[i], h, a.left(300), b.left(300)])
						break
	print("HUCRE bitti sinanan=%d hata=%d pisirme adimlari ana is parcaciginda: yerinde toplam=%d en=%d ms, ayri toplam=%d en=%d ms" % [say, hata, top[0], en[0], top[1], en[1]])


## Bir düğümün altındaki her şeyin satır satır izi: sınıf, yer, ağın yüzey verisi, malzemenin rengi ve dokusu, katı kutular
func _gorunen(n: Node) -> Array:
	var r: Array = []
	if n == null:
		return r
	for c: Node in [n] + n.find_children("*", "", true, false):
		var s := c.get_class()
		if c is Node3D:
			s += var_to_str((c as Node3D).transform)
		var ag: Mesh = null
		if c is MeshInstance3D:
			ag = (c as MeshInstance3D).mesh
		elif c is MultiMeshInstance3D:
			ag = (c as MultiMeshInstance3D).multimesh.mesh
			s += IstSehir.OGE._ozet([(c as MultiMeshInstance3D).multimesh.instance_count])
		elif c is CollisionShape3D:
			s += var_to_str(((c as CollisionShape3D).shape as BoxShape3D).size) if (c as CollisionShape3D).shape is BoxShape3D else (c as CollisionShape3D).shape.get_class()
		if ag is ArrayMesh:
			for y: Dictionary in ag.get("_surfaces"):
				var mt: Material = y.get("material")
				y.erase("material")
				s += " " + IstSehir.OGE._ozet([y]) + ("/%s%s" % [(mt as BaseMaterial3D).albedo_color, (mt as BaseMaterial3D).albedo_texture] if mt is BaseMaterial3D else "")
		r.append(s)
	return r


func _ozetle(s: IstSehir) -> void:
	for it: Dictionary in s.items:
		for lod in 3:
			var n: Node3D = it["have"][lod]
			if n == null and it.get("pre") != null:
				n = it["pre"][lod]
			if n == null:
				continue
			var k := IstSehir.OGE.al(n)
			if OS.get_environment("DOKUM") != "" and String(it["id"]) in OS.get_environment("DOKUM").split(","):
				_dok(it["id"], lod, k)
			print("OGEOZET %s %d %s" % [it["id"], lod, _iz(k) if not k.is_empty() else "-"])


## DOKUM=<öğe,öğe>: o öğelerin kaydı satır satır (iki koşunun farkı hangi düğümde, hangi özellikte)
func _dok(id: String, lod: int, k: Dictionary) -> void:
	for i in (k.get("k", []) as Array).size():
		var e: Array = k["k"][i]
		if e[0] == "oz":
			for a: String in e[2]:
				var v: Variant = e[2][a]
				if a == "_surfaces":
					for y: Dictionary in v:
						print("DOKUM %s/%d kaynak %d yuz %s" % [id, lod, i, y.keys().map(func(q: String) -> String: return "%s=%s" % [q, IstSehir.OGE._ozet([y[q]]).left(6) if y[q] is PackedByteArray or y[q] is Array else str(y[q])])])
				else:
					print("DOKUM %s/%d kaynak %d %s %s=%s" % [id, lod, i, e[1], a, str(v).left(120)])
		else:
			print("DOKUM %s/%d kaynak %d %s" % [id, lod, i, str(e).left(200)])
	for e: Array in k.get("d", []):
		print("DOKUM %s/%d dugum %s" % [id, lod, str(e).left(400)])


## Kaydın içerik özeti: paylaşılan kaynağın sırası değil değeri girer (seride aynı değerli malzemeler tek nesnedir)
func _iz(k: Dictionary) -> String:
	var h: Array = []
	for e: Array in k["k"]:
		if e[0] == "oz":
			var oz: Dictionary = (e[2] as Dictionary).duplicate(true)
			for y: Dictionary in oz.get("_surfaces", []):
				if y.get("material") != null:
					y["material"] = h[y["material"]]
			h.append(IstSehir.OGE._ozet([e[1], _cevir(oz, h)]))
		else:
			h.append(IstSehir.OGE._ozet([e[0], e[1], e.slice(2)]))
	var d: Array = []
	for e: Array in k["d"]:
		d.append([e[0], e[1], e[2], _cevir(e[3], h)])
	return IstSehir.OGE._ozet(d)


func _cevir(oz: Dictionary, h: Array) -> Dictionary:
	var r := {}
	for a: String in oz:
		var v: Variant = oz[a]
		r[a] = h[v[1]] if v is Array and v.size() == 2 and v[0] is String and v[0] == "#" else v
	return r
