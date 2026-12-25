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
var pisirme: Array = []
var imli: Node3D
var kume: Node3D
var kisi_m: StandardMaterial3D
var mum: StandardMaterial3D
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
	a.cevre.is_adim(Akis.TARA_US)      # oyunda _process her karede bir dilim işler


func _ready() -> void:
	DirAccess.remove_absolute("user://acik_gun.txt")
	_yaz("GUN basla")
	Night.environment(self)
	for c in get_children():
		if c is WorldEnvironment:
			we = c
	Look.refresh(we)
	we.environment.adjustment_enabled = true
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
	# Pişirme ateşleri: üç mutfak kazanı ve yol_durak'ın 0,72'lik ateşi (iç içe alçak diller); gündüz de yanar
	for i in 3:
		var kz := Node3D.new()
		kz.position = Vector3(i * 2.0 + 10.0, 0, 6)
		add_child(kz)
		load("res://scripts/level/mutfak.gd").ates_kume(kz, 0.06, 0.33, [0.63, 0.55, 0.3][i], 1.15)
		pisirme.append(kz.get_child(0))
	var kucuk := Node3D.new()
	add_child(kucuk)
	lambalar.append(Night.campfire(kucuk, Vector3(-14, 0, 6), 0.72))
	for n in kucuk.find_children("*", "MultiMeshInstance3D", true, false):
		if (n as MultiMeshInstance3D).multimesh.mesh == Flame._flame_mesh:
			pisirme.append(n)
	imli = Flame.add(self, Vector3(20, 2, -8), 0.2, 0.3)      # IstHalicKit.gece_alevi
	imli.set_meta("gece_alevi", true)
	kume = Flame.add(self, Vector3(22, 2, -8), 0.2, 0.3)      # Dressing'in duvar kandili
	kume.add_to_group(Flame.GECE_ALEV)
	kisi_m = StandardMaterial3D.new()      # gece kurulmuş kişinin ortak malzemesi (GDeri._malz)
	kisi_m.emission_enabled = true
	kisi_m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	kisi_m.emission_energy_multiplier = 0.32
	load("res://scripts/npc/g_deri.gd")._malz["deneme"] = kisi_m
	mum = Props.mat(Color("ffc860"), 3.0)
	var mg := MeshInstance3D.new()
	mg.mesh = SphereMesh.new()
	mg.material_override = mum
	mg.position = Vector3(5, 1, -20)
	add_child(mg)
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
	var ms0 := (Time.get_ticks_usec() - t0) / 1000.0
	var kr0 := 0
	while not a.hazir_mi() and kr0 < 2000:
		await get_tree().process_frame
		kr0 += 1
	_yaz("GUN kurulum %.1f ms, gerisi %d karede · %s · %s · %s · %s" % [ms0, kr0, Takvim.tarih_yazi(a.gun), a.saat_yazi(), a.dilim(), a.cevre.durum()])
	for i in 200:
		if a.gok.yildiz_hazir():
			break
		await get_tree().process_frame
	_de("yildizlar is parcaciginda pisti", a.gok._yildiz.multimesh != null and a.gok._yildiz.multimesh.instance_count > 2100)
	a.kalabalik_ekle(kisiler, {"uyur": 0.7})
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	_de("devir: bolumun gorunusu ayni", ust0.is_equal_approx(sm.sky_top_color) and amb0.is_equal_approx(e.ambient_light_color) and absf(sis0 - e.fog_density) < 1e-4 and absf(poz0 - e.tonemap_exposure) < 0.01
		and absf(guc0 - a.isik.light_energy) < 0.02 and rad_to_deg(yon0.angle_to(a.isik.global_basis.z)) < 0.5, "guc %.2f>%.2f sis %.4f>%.4f yon %.2f" % [guc0, a.isik.light_energy, sis0, e.fog_density, rad_to_deg(yon0.angle_to(a.isik.global_basis.z))])
	_de("alti mesale, iki ocak bulundu", a.cevre.mesaleler.size() == 8, str(a.cevre.mesaleler.size()))
	var hk: String = a.gok.hale_kodu()
	var pl: Array = []
	for u: Dictionary in a.gok._hale_m.shader.get_shader_uniform_list():
		pl.append(u["name"])
	_de("ay halesi golgelendiricisi yamandi", hk.contains("uniform vec2 yan") and hk.contains("a *= pay") and hk.find("a *= pay") < hk.find("float n = fract"), str(pl))

	if not "iki" in OS.get_cmdline_user_args():
		await _bir_gun(sm)
	if not "bir" in OS.get_cmdline_user_args():
		await _ikinci(kisiler)
		await _bulgular()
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
	var us_ne: Array = []      # en uzun adımlar: hep aynı saatte mi (iş) yoksa rastgele mi (makine)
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
			us_en = maxi(us_en, u1)
			if u1 > 3000:
				us_ne.append("%s=%d" % [a.saat_yazi(), u1])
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
	_de("gunes/ay gucu surekli (saniyede en cok 0,12)", guc_en < 0.12, "%.3f" % guc_en)
	_de("gorunen isik adimi 0,6 dereceyi asmaz", don == 0, "asan %d, en buyuk %.2f" % [don, don_en])
	var son := _kuresel()
	var fk := 0.0
	for j in son.size():
		fk = maxf(fk, absf(son[j] - bas[j]))
	_de("ayni saatte ayni gorunus", fk < 0.12, "%.3f" % fk)
	usl.sort()
	_de("sure ortanca < 0,3 ms", usl[5760] < 300, "ortalama %.0f us, ortanca %d us, %%99 %d us, en cok %d us %s (ceyrek saniyede bir)" % [us / 11520.0, usl[5760], usl[11404], us_en, " ".join(us_ne.slice(0, 12))])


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
	_de("oglen mesale sonuk, yer ocaklari yanik", yan == 2, "yanan isik %d" % yan)
	_de("oglen pisirme atesleri yanik", pisirme.size() == 4 and pisirme.all(func(n: MultiMeshInstance3D) -> bool: return n.multimesh.visible_instance_count == -1 and n.visible), str(pisirme.size()))
	_de("oglen gece imli alev, kandil kumesi ve kisi dolgusu sonuk", not imli.visible and not kume.visible and kisi_m.emission_energy_multiplier < 0.01 and mum.emission_energy_multiplier < 0.2, "%s %s %.2f %.2f" % [imli.visible, kume.visible, kisi_m.emission_energy_multiplier, mum.emission_energy_multiplier])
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
	_de("gece hepsi yanik", yan == 8 and imli.visible and kume.visible and kisi_m.emission_energy_multiplier > 0.31 and mum.emission_energy_multiplier > 2.9, "%d %s %s %.2f %.2f" % [yan, imli.visible, kume.visible, kisi_m.emission_energy_multiplier, mum.emission_energy_multiplier])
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
		player.global_position.z = 399.0 - i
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


## Denetimde bulunan kusurlar: her biri kendi olayıyla
func _bulgular() -> void:
	# Kısa yol: göğün sıçramadan geçemeyeceği ara yola bağlanmaz
	a.vakit_yukle({"gun": Takvim.gun(25, 4), "saat": 15.5})
	player.frozen = true
	player.global_position = Vector3(0, 0.05, 11)
	var p1: Dictionary = a.plan("11", 11.0)
	var p2: Dictionary = a.plan("11", 700.0)
	_de("10 > 11: 11 m'de ates basi, 700 m'de yol", p1["tur"] == "bekle" and p2["tur"] == "yol" and not a.yola_bagla(player, Vector3.ZERO, p1["gun"], p1["saat"]), "%s %s %.1f saat" % [p1["tur"], p2["tur"], p1["fark"]])
	# At: 12 m/sn ile 300 m, 5 saatlik ara; varınca saat yerinde ya da duran oyuncuda kıpırdamaz
	var vardi := [-1.0]
	a.yol_vardi.connect(func(k: float) -> void: vardi[0] = k, CONNECT_ONE_SHOT)
	player.global_position = Vector3(0, 0.05, 300)
	var ok: bool = a.yola_bagla(player, Vector3.ZERO, a.gun, 20.0)
	for i in 100:
		player.global_position.z = 297.0 - i * 3.0
		a._yol_adim(0.25)
		_adim(0.25)
	for i in 8:
		a._yol_adim(0.25)
	var s1: float = a.saat
	for i in 40:
		a._yol_adim(0.25)
	_de("atla varis: isaret gelir, sonra duran oyuncuda saat durur", ok and vardi[0] >= 0.0 and absf(a.saat - s1) < 0.001, "varista kalan %.2f saat, simdi %s (kalan %.2f)" % [vardi[0], a.saat_yazi(), a.yol_kalan()])
	a.dur()

	# Dinlenme yeri: vakti gelince kapanır
	a.vakit_yukle({"gun": Takvim.gun(25, 4), "saat": 21.0})
	var yer: StaticBody3D = a.dinlenme_yeri(self, Vector3(0, 0, -6), "ates", [Takvim.gun(25, 4), 21.5])
	var acik0 := yer.collision_layer
	await a.gecir(Takvim.gun(25, 4), 21.5, {"test_hizli": true})
	_de("dinlenme yeri vakti gelince kapanir", acik0 == 2 and yer.collision_layer == 0 and a.saat_yazi() == "21.30", "%d > %d %s" % [acik0, yer.collision_layer, a.saat_yazi()])
	yer.queue_free()

	# Duraklatınca gök durur
	player.frozen = false
	a.gecir(Takvim.gun(26, 4), 5.3, {"saniye": 8.0})
	await get_tree().create_timer(2.5).timeout
	get_tree().paused = true
	await get_tree().process_frame
	var sd: float = a.saat
	await get_tree().create_timer(1.5, true).timeout
	var sd2: float = a.saat
	get_tree().paused = false
	await a.gecis_bitti
	_de("duraklatinca gecis durur, sonra surer", is_equal_approx(sd, sd2) and sd != 21.5 and a.saat_yazi() == "05.18", "%.3f %.3f > %s" % [sd, sd2, a.saat_yazi()])

	# Renk eğrisi: esitle'den sonra da ortama bağlı
	var e := we.environment
	for sa: float in [12.0, 23.0]:
		a.vakit_yukle({"gun": Takvim.gun(26, 4), "saat": sa})
		_adim(0.25)
	a.esitle(Takvim.gun(26, 4), 23.0)
	for sa: float in [5.0, 9.0, 12.0]:
		a.vakit_yukle({"gun": Takvim.gun(27, 4), "saat": sa})
		_adim(0.25)
	var gt := e.adjustment_color_correction as GradientTexture1D
	var gd := Gradient.new()
	gd.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	Akis.Palet.ayar(gd, 1.0)
	_de("renk egrisi esitle'den sonra da gunduze doner", gt != null and gt.gradient == a._grad and gt.gradient.colors == gd.colors)

	# Kamp ateşi silinince öbür meşaleler yanmayı sürdürür
	a.vakit_yukle({"gun": Takvim.gun(27, 4), "saat": 12.0})
	for i in 40:
		_adim(0.25)
	var l: Node = lambalar[6]
	lambalar.remove_at(6)
	l.get_parent().free()
	a.vakit_yukle({"gun": Takvim.gun(27, 4), "saat": 23.0})
	for i in 60:
		_adim(0.25)
	var yan := 0
	for m: Array in a.cevre.mesaleler:
		yan += 1 if m[0] != null and m[0].visible else 0
	_de("silinen kamp atesi listeden cikar, otekiler yanar", yan == 7 and a.cevre.mesaleler.size() == 7, "%d / %d" % [yan, a.cevre.mesaleler.size()])

	# Uyutulup geri getirilen dünya (ortulu_gecis): akış kaldığı yerden
	a.vakit_yukle({"gun": Takvim.gun(28, 4), "saat": 12.0})
	for i in 40:
		_adim(0.25)
	for i in 30:
		a.cevre.is_adim(5000)
	remove_child(a)
	var uyur := [Akis.ornek == null, kisi_m.emission_energy_multiplier, mum.emission_energy_multiplier, kume.is_in_group(Flame.GECE_ALEV)]
	add_child(a)
	await get_tree().process_frame
	await get_tree().process_frame
	a.cevre.is_adim(50000)
	_de("uyuyan dunya: malzemeler geri doner, uyaninca yine gunduz", uyur[0] and is_equal_approx(uyur[1], 0.32) and is_equal_approx(uyur[2], 3.0) and uyur[3] and Akis.ornek == a and kisi_m.emission_energy_multiplier < 0.01 and mum.emission_energy_multiplier < 0.2, "%s > %.2f %.2f" % [uyur, kisi_m.emission_energy_multiplier, mum.emission_energy_multiplier])

	# Taşınan dünya (Emanet): kişisi kendi kopyasını alır, ortak malzeme eskisine döner, bakıcı geceyi izler
	const EMANET := preload("res://scripts/acikdunya/emanet.gd")
	var kok := Node3D.new()
	add_child(kok)
	var km := MeshInstance3D.new()
	km.mesh = QuadMesh.new()
	kok.add_child(km)
	km.set_surface_override_material(0, kisi_m)
	EMANET._d = kok
	EMANET.tasiyor = true
	a.free()
	EMANET.tasiyor = false
	EMANET._d = null
	var kopya := km.get_surface_override_material(0) as StandardMaterial3D
	var b := kok.get_node_or_null("GunBakici")
	var once := kopya.emission_energy_multiplier
	Flame._day = 0.0
	if b:
		b._t = 9.0
		b._process(0.1)
	_de("tasinan dunyanin kisisi: gunduz sonuk, gece dolgulu; ortak malzeme eski hâlinde", kopya != kisi_m and once < 0.01 and is_equal_approx(kopya.emission_energy_multiplier, 0.32) and is_equal_approx(kisi_m.emission_energy_multiplier, 0.32) and is_equal_approx(mum.emission_energy_multiplier, 3.0), "%.2f > %.2f, ortak %.2f, mum %.2f" % [once, kopya.emission_energy_multiplier, kisi_m.emission_energy_multiplier, mum.emission_energy_multiplier])
	_de("cikinca ortak denge eski degerinde", IsikS.denge["gunduz"]["gunes"] == IsikS.DENGE["gunduz"]["gunes"] and IsikS.denge["gece"]["kisi"] == IsikS.DENGE["gece"]["kisi"])

	# Kurulum anı: bölümün BİTTİĞİ saat
	var sahne2 := Node3D.new()
	add_child(sahne2)
	var son := []
	for bl: String in ["32o", "24o", "38o"]:
		var n: Node = Akis.kur(sahne2, {"bolum": bl})
		son.append("%s %s" % [Takvim.tarih_yazi(n.gun).left(8), n.saat_yazi()])
		if bl == "32o":
			son.append(n.plan("26", 51.0)["tur"])
			son.append("%.1f" % n.plan("26", 51.0)["fark"])
		n.free()
	_de("kurulum: bolumun bittigi an", son[0].begins_with("28 Mayıs") and son[0].ends_with("21.00") and son[1] == "bekle" and son[2] == "4.5" and son[3].begins_with("25 Mayıs") and son[4].ends_with("12.00"), str(son))
	load("res://scripts/npc/g_deri.gd")._malz.erase("deneme")
