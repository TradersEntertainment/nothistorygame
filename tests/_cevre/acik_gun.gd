extends Node3D
## Günün akışı mantık denemesi (gun_akisi.gd): devir, bir günün sürekliliği, gölge kıpırtısı, meşaleler, yol kipi, hızlı geçiş, tutulma, süre.
const Akis := preload("res://scripts/acikdunya/gun_akisi.gd")
const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")
const IsikS := preload("res://scripts/level/isik.gd")
var lambalar: Array = []
var player: Player
var hud: Hud
var a: Node
var we: WorldEnvironment
var coklu: Array = []
var fener: StandardMaterial3D
var hata := 0
var _tm := 0.0


## Süre dolup koşu kesilirse çıktı kaybolmasın: her satır dosyaya da yazılır
func _yaz(t: String) -> void:
	print(t)
	var f := FileAccess.open("user://acik_gun.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://acik_gun.txt") else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line("%6.1f %s" % [Time.get_ticks_msec() / 1000.0, t])
		f.close()


func _de(ad: String, ok: bool, ek := "") -> void:
	_yaz("GUN %s %s %s" % ["OK  " if ok else "HATA", ad, ek])
	hata += 0 if ok else 1


func _process(dt: float) -> void:
	_tm += dt
	Night.flicker(lambalar, _tm)


func _say(i: int) -> int:
	return (coklu[i] as MultiMeshInstance3D).multimesh.visible_instance_count


func _kuresel() -> Array:
	var e := we.environment
	var v: Array = IsikS.kuresel(e, IsikS.ornek_tur(e), [a.isik.light_energy, a.isik.global_basis.z.y, a.isik.light_color])
	var o: Array = []
	var c: Vector3 = IsikS.v3(a.isik.light_color) * a.isik.light_energy
	for x: Array in v:
		for i in 4:
			var d: float = (x[1] as Vector4)[i]
			o.append(d * c[i] if x[0] == "is_gun" and i < 3 else d)      # güneşin çarpanı değil, yere düşen ışığı
	var b := (e.sky.sky_material as ProceduralSkyMaterial).sky_cover_modulate
	o.append_array([b.r, b.g, b.b, b.a])
	return o


func _adim(sn: float, hareket := true) -> void:
	if a._kk < 1.0:
		a._kaynak_adim(sn)
	a._uygula(sn, false, hareket)


func _ready() -> void:
	DirAccess.remove_absolute("user://acik_gun.txt")
	_yaz("GUN basla")
	Night.environment(self)
	for c in get_children():
		if c is WorldEnvironment:
			we = c
	Look.refresh(we)
	# Başsız sunucuda bulut pişmez: renginin saate uyması denensin diye boş doku
	var gm := we.environment.sky.sky_material as ProceduralSkyMaterial
	gm.sky_cover = ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))
	gm.sky_cover_modulate = Color(0.12, 0.16, 0.34, 0.16)
	var yer := StaticBody3D.new()
	var s := CollisionShape3D.new()
	s.shape = WorldBoundaryShape3D.new()
	yer.add_child(s)
	add_child(yer)
	for i in 6:
		lambalar.append(Night.torch(self, Vector3(i * 4.0 - 10.0, 0, -8)))
	lambalar.append(Night.campfire(self, Vector3(0, 0, -3)))
	# Şenlik kandilleri: iplerde küçük alev ve hale, kâğıt fener; bir de boylu ordugâh ateşi
	var kx: Array = []
	var bx: Array = []
	for i in 40:
		kx.append(Transform3D(Basis.from_scale(Vector3(0.15, 0.3, 0.15)), Vector3(i - 20.0, 2.0, -20)))
		bx.append(Transform3D(Basis.from_scale(Vector3(1.2, 2.2, 1.2)), Vector3(i * 4.0 - 80.0, 0.1, -60)))
	coklu = [Flame.scatter_flames(self, kx), Flame.scatter_glows(self, kx), Flame.scatter_flames(self, bx)]
	fener = StandardMaterial3D.new()
	fener.emission_enabled = true
	fener.emission = Color("ffb850")
	fener.emission_energy_multiplier = 1.3
	var fg := MeshInstance3D.new()
	fg.mesh = CylinderMesh.new()
	fg.material_override = fener
	fg.position = Vector3(3, 3, -20)
	add_child(fg)
	player = Player.new()
	add_child(player)
	player.global_position = Vector3(0, 0.05, 2)
	hud = Hud.new()
	add_child(hud)
	var kisiler: Array = []
	for i in 10:
		var p := Node3D.new()
		p.position = Vector3(i * 3.0 - 15.0, 0, 30)
		add_child(p)
		kisiler.append(p)
	for i in 5:
		await get_tree().physics_frame
	_yaz("GUN sahne hazir")
	var e := we.environment
	var ust0 := (e.sky.sky_material as ProceduralSkyMaterial).sky_top_color
	var amb0 := e.ambient_light_color
	var sis0 := e.fog_density
	var poz0 := e.tonemap_exposure
	var isik0: DirectionalLight3D = null
	for c in get_children():
		if c is DirectionalLight3D:
			isik0 = c
	var guc0 := isik0.light_energy
	var yon0 := isik0.global_basis.z
	var t0 := Time.get_ticks_usec()
	a = Akis.kur(self, {"bolum": "11"})
	_yaz("GUN kurulum %.1f ms · %s · %s · %s · %s" % [(Time.get_ticks_usec() - t0) / 1000.0, Takvim.tarih_yazi(a.gun), a.saat_yazi(), a.dilim(), a.cevre.durum()])
	a.kalabalik_ekle(kisiler, {"uyur": 0.7})
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	_de("devir: bolumun gorunusu ayni", ust0.is_equal_approx(sm.sky_top_color) and amb0.is_equal_approx(e.ambient_light_color) and absf(sis0 - e.fog_density) < 1e-4 and absf(poz0 - e.tonemap_exposure) < 0.01
		and absf(guc0 - a.isik.light_energy) < 0.02 and rad_to_deg(yon0.angle_to(a.isik.global_basis.z)) < 0.5, "guc %.2f>%.2f sis %.4f>%.4f yon %.2f" % [guc0, a.isik.light_energy, sis0, e.fog_density, rad_to_deg(yon0.angle_to(a.isik.global_basis.z))])
	_de("alti mesale, bir ocak bulundu", a.cevre.mesaleler.size() == 7, str(a.cevre.mesaleler.size()))
	var hk: String = a.gok.hale_kodu()
	var pl: Array = []
	for u: Dictionary in a.gok._hale_m.shader.get_shader_uniform_list():
		pl.append(u["name"])
	_de("ay halesi golgelendiricisi yamandi", hk.contains("uniform vec2 yan") and hk.contains("a *= pay") and hk.find("a *= pay") < hk.find("float n = fract"), str(pl))

	if not "iki" in OS.get_cmdline_user_args():
		await _bir_gun(sm)
	if not "bir" in OS.get_cmdline_user_args():
		await _ikinci(kisiler)
	_yaz("GUN bitti hata=%d" % hata)
	get_tree().quit()


func _bir_gun(sm: ProceduralSkyMaterial) -> void:
	var e := we.environment
	# Bir gün: 22.00 → ertesi 22.00, yarım oyun dakikası adımla; oyuncu hep hareketli
	var once := _kuresel()
	var bas := once.duplicate()
	var en := 0.0
	var en_ne := ""
	var don := 0
	var don_en := 0.0
	var yn: Vector3 = a.isik.global_basis.z
	var tablo := {}
	var us := 0
	var us_en := 0
	var us_ne := ""
	var usl := PackedInt32Array()
	var guc_en := 0.0
	var guc_o: float = a.isik.light_energy
	for i in 2880:
		player.global_position.x = 0.5 * float(i % 2)
		a.ayarla(a.gun, a.saat + 0.5 / 60.0)
		for k in 4:
			var u0 := Time.get_ticks_usec()
			_adim(0.25)
			var u1 := Time.get_ticks_usec() - u0
			us += u1
			usl.append(u1)
			if u1 > us_en:
				us_en = u1
				us_ne = a.saat_yazi()
			var y2: Vector3 = a.isik.global_basis.z
			var d := rad_to_deg(yn.angle_to(y2))
			if d > 0.6 and a.isik.light_energy > 0.02:
				don += 1
			don_en = maxf(don_en, d if a.isik.light_energy > 0.02 else 0.0)
			yn = y2
		guc_en = maxf(guc_en, absf(a.isik.light_energy - guc_o))
		guc_o = a.isik.light_energy
		var s2 := _kuresel()
		for j in s2.size():
			var d := absf(s2[j] - once[j]) / maxf(absf(once[j]), 1.6 if j in [12, 13, 14] else 0.12)      # 12-14 güneşin yere düşen ışığı: tam güneş ≈ 1,6
			if d > en:
				en = d
				en_ne = "%s deger %d %.4f>%.4f" % [a.saat_yazi(), j, once[j], s2[j]]
		once = s2
		if i % 120 == 119:
			tablo[a.saat_yazi()] = "y%5.1f %s guc%.2f %s ust%.2f sis%.4f poz%.2f %s" % [a.y, a.dilim(), a.isik.light_energy, a._kaynak, sm.sky_top_color.get_luminance(), e.fog_density, e.tonemap_exposure, a.cevre.durum().left(20)]
	for k in tablo:
		_yaz("GUN   %s %s" % [k, tablo[k]])
	_de("bir gun boyunca isik surekli (yarim dakikada en cok %8)", en < 0.08, "%.3f %s" % [en, en_ne])
	_de("gunes/ay gucu surekli (saniyede en cok 0,15)", guc_en < 0.15, "%.3f" % guc_en)
	_de("gorunen isik adimi 0,6 dereceyi asmaz", don == 0, "asan %d, en buyuk %.2f" % [don, don_en])
	var son := _kuresel()
	var fk := 0.0
	for j in son.size():
		fk = maxf(fk, absf(son[j] - bas[j]))
	_de("ayni saatte ayni gorunus", fk < 0.12, "%.3f" % fk)
	usl.sort()
	_de("sure ortanca < 0,3 ms", usl[5760] < 300, "ortalama %.0f us, ortanca %d us, %%99 %d us, en cok %d us %s (ceyrek saniyede bir)" % [us / 11520.0, usl[5760], usl[11404], us_en, us_ne])


func _ikinci(kisiler: Array) -> void:
	var yn: Vector3
	# Öğle ve gece meşaleler
	a.vakit_yukle({"gun": Takvim.gun(27, 4), "saat": 12.0})
	for i in 60:
		_adim(0.25)
	await get_tree().process_frame
	var yan := 0
	for m: Array in a.cevre.mesaleler:
		yan += 1 if m[0] != null and m[0].visible else 0
	_de("oglen mesale sonuk, yer ocagi yanik", yan == 1, "yanan isik %d" % yan)
	var bo := (we.environment.sky.sky_material as ProceduralSkyMaterial).sky_cover_modulate
	_de("oglen bulut ak", bo.a > 0.68 and bo.get_luminance() > 0.6, str(bo))
	_de("oglen ipteki kandiller ve fener sonuk, ordugah atesi yanik", _say(0) == 0 and _say(1) == 0 and _say(2) != 0 and fener.emission_energy_multiplier < 0.1, "%d %d %d fener %.2f" % [_say(0), _say(1), _say(2), fener.emission_energy_multiplier])
	var gorunen := 0
	for p: Node3D in kisiler:
		gorunen += 1 if p.visible else 0
	a.vakit_yukle({"gun": Takvim.gun(27, 4), "saat": 23.9})
	for i in 60:
		_adim(0.25)
	yan = 0
	for m: Array in a.cevre.mesaleler:
		yan += 1 if m[0] != null and m[0].visible else 0
	var gece_g := 0
	for p: Node3D in kisiler:
		gece_g += 1 if p.visible else 0
	_de("gece hepsi yanik", yan == 7, str(yan))
	var bg := (we.environment.sky.sky_material as ProceduralSkyMaterial).sky_cover_modulate
	_de("gece bulut soluk", bg.a < 0.25, str(bg))
	_de("gece kandiller ve fener yanik", _say(0) == -1 and _say(1) == -1 and fener.emission_energy_multiplier > 1.2, "%d %d fener %.2f" % [_say(0), _say(1), fener.emission_energy_multiplier])
	_de("gece kalabalik azalir", gece_g < gorunen, "%d > %d" % [gorunen, gece_g])

	# Duran oyuncu: gölge kıpırdamaz
	a.vakit_yukle({"gun": Takvim.gun(28, 4), "saat": 10.0})
	_adim(0.25)
	var oyn := 0
	yn = a.isik.global_basis.z
	for i in 2:      # kameranın son yeri okunsun
		_adim(0.25)
	for i in 80:
		a.ayarla(a.gun, a.saat + 0.125 / 60.0 * 2.0)
		_adim(0.25)
		oyn += 1 if not a.isik.global_basis.z.is_equal_approx(yn) else 0
		yn = a.isik.global_basis.z
	_de("duran oyuncunun golgesi kipirdamaz", oyn == 0, "%d" % oyn)

	# Yol: 400 m, 16.30 → 19.10 (gün batımı yolda)
	a.vakit_yukle({"gun": Takvim.gun(24, 4), "saat": 16.5})
	player.frozen = true
	player.global_position = Vector3(0, 0.05, 400)
	_de("yol kurulur, 14 saatlik ara kurulmaz", a.yola_bagla(player, Vector3.ZERO, a.gun, 19.2) and not a.yola_bagla(player, Vector3.ZERO, a.gun + 1, 6.5))
	var dur0: float = a.saat
	for i in 20:
		a._yol_adim(0.25)
	var dur1: float = a.saat
	var once_y: float = a.y
	for i in 100 * 4:
		player.global_position.z = 400.0 - i
		a._yol_adim(0.25)
		_adim(0.25)
	_de("duran oyuncuda saat durur", absf(dur1 - dur0) < 0.02, "%.3f" % (dur1 - dur0))
	_de("varinca hedef saat, gunes batmis", absf(a.saat - 19.2) < 0.02 and once_y > 20.0 and a.y < 0.0 and a.kip == "dur", "%s y %.1f>%.1f" % [a.saat_yazi(), once_y, a.y])
	_yaz("GUN plan %s %s %s %s" % [a.plan("12"), a.plan("11"), a.plan("9"), a.plan("28o")])

	# Tutulma: 22 Mayıs akşamı ay tutuk doğar
	var tt := [0]
	a.tutulma_basladi.connect(func() -> void: tt[0] += 1)
	a.vakit_yukle({"gun": Takvim.gun(22, 5), "saat": 19.0})
	for i in 200:
		a.ayarla(a.gun, a.saat + 1.0 / 60.0)
		player.global_position.x = 0.5 * float(i % 2)
		_adim(0.25)
	_de("22 Mayis tutulmasi", tt[0] == 1 and a.g["tutulma"] == 0.0, "isaret %d, saat %s" % [tt[0], a.saat_yazi()])

	# Hızlı geçiş: 25 Nisan 22.00 → 26 Nisan 05.20
	player.global_position = Vector3(0, 0.05, 2)
	player.frozen = false
	a.vakit_yukle({"gun": Takvim.gun(25, 4), "saat": 22.0})
	var ms := Time.get_ticks_msec()
	var kam := [false, 0.0]
	var izle := func() -> void:
		var c := get_viewport().get_camera_3d()
		kam[0] = kam[0] or c != player.camera
		kam[1] = maxf(kam[1], c.global_rotation.x)
	get_tree().process_frame.connect(izle)
	await a.ates_basi(player, Vector3(0, 0, -3))
	get_tree().process_frame.disconnect(izle)
	var sn := (Time.get_ticks_msec() - ms) / 1000.0
	var kr: int = Akis.Gecis.kare      # makine boğulup kare 0,15 sn'yi aşınca süre uzar: kare sayısına da bakılır
	_de("hizli gecis 8-12 sn", sn >= 7.9 and (sn <= 13.0 or sn / kr > 0.1), "%.1f sn, %d kare, %s %s" % [sn, kr, Takvim.tarih_yazi(a.gun), a.saat_yazi()])
	_de("sabah oldu, goz ve kontrol geri geldi", a.gun == Takvim.gun(26, 4) and a.y > 2.0 and get_viewport().get_camera_3d() == player.camera and not player.frozen and not hud.cinematic, "y %.1f" % a.y)
	_de("gecis gozden, goge bakarak", kam[0] and kam[1] > 0.3, "en dik %.0f derece" % rad_to_deg(kam[1]))
	var ej := Akis.Gecis.egri(Takvim.gun(7, 5), 22.5, Takvim.gun(12, 5), 21.0)
	_de("bes gunluk ara tek gecede", ej["gun"] == 4 and ej["t"] < 38.0, "%s gun, %.1f saat" % [ej["gun"], ej["t"]])
	a.free()
	_de("cikinca ortak denge eski degerinde", IsikS.denge["gunduz"]["gunes"] == IsikS.DENGE["gunduz"]["gunes"] and IsikS.denge["gece"]["kisi"] == IsikS.DENGE["gece"]["kisi"])
