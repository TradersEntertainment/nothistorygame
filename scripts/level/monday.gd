class_name Monday
extends Node3D
## Bölüm 15: pazartesi sabahı. İki mekân:
##   Durak (x≈0): kaldırım, servis durağı, reklam panosu, dükkân tabelaları. Tabelalar dünya
##   sonucuna göre değişir (Leblebipolis, tavuk logolu sigorta, "düzeltildi" ama bir iz).
##   Ofis (x≈200): açık ofis, masalar, toplantı masası, beyaz tahta, müdür ve iş arkadaşları.

const Ofis := preload("res://scripts/level/ofis.gd")
const Durak := preload("res://scripts/level/durak26.gd")
const Esya := preload("res://scripts/level/buro_esya.gd")

const STOP := Vector3(0.0, 0.0, 0.0)
const OFFICE := Vector3(200.0, 0.0, 0.0)
const TOLGA_DESK := Vector3(203.0, 0.0, -2.0)
const MEET := Vector3(205.5, 0.0, 4.5)                 # toplantı masası
const MEET_CAM := Vector3(205.3, 0.0, 1.7)             # Tolga masanın bu ucunda

var world := "W1"
var fixed := false
var final_id := ""          # kuşatma finallerinin durak izleri (Bölüm 15 atar)
var wall_tape := true       # surda koli bandı var mı (Bölüm 15 atar): bantlanmadıysa durak bandın bulunduğunu söylemez
var manager: Person
var colleagues: Array = []
var bus: Node3D
var stop_sign: Label3D
var board: Label3D
var headline: Label3D


func _init(p_world := "W1", p_fixed := false) -> void:
	world = p_world
	fixed = p_fixed


func _ready() -> void:
	Audio.voice_space("room")
	_build_env()
	_build_city()
	_build_stop()
	_build_commuters()
	_build_office()


func _build_env() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("6a9ad0")
	sm.sky_horizon_color = Color("d8e0e4")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8a94a4")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.85
	e.fog_enabled = true
	e.fog_light_color = Color("d0d8e0")
	e.fog_density = 0.006
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 40, 0)
	sun.light_color = Color("fff0dc")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	add_child(sun)
	SkyBody.attach(self, sun)


## ASCI 44: cadde düz kutulardı (pencere levha, araba kutu, yaya silindir, tarihî yarımadada gökdelen). Eminönü'nde bir cadde:
## asfalt, kilit taşı kaldırım, apartmanlar, dükkânlar; batı ucunu selâtin camisi kapatır (durak26.gd).
func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	Durak.zemin(self)
	Durak.cepheler(self, rng)
	Durak.cami(self, Vector3(-104.0, 0, 1.6))      # meydanın ekseninde
	# Park etmiş ve bekleyen arabalar: sağdan trafik (güney şeridi doğuya, kuzey şeridi batıya bakar)
	for a: Array in [[Vector3(-17.0, 0, 4.15), 0.0, Color("8f1f1c"), 0, "34 KRN 26"], [Vector3(-23.6, 0, 4.15), 0.0, Color("e6e6e2"), 1, "34 LBL 77"],
			[Vector3(-31.5, 0, 4.15), 0.0, Color("2f4a63"), 0, "34 SGR 53"], [Vector3(-39.0, 0, 4.15), 0.0, Color("3a3d42"), 1, "34 FES 14"],
			[Vector3(9.0, 0, 4.15), 0.0, Color("c9c4b6"), 0, "34 TVK 45"], [Vector3(17.6, 0, 4.15), 0.0, Color("2b2f36"), 1, "34 URB 98"],
			[Vector3(-46.2, 0, 4.15), 0.0, Color("4a6b52"), 0, "34 DML 29"], [Vector3(25.6, 0, 4.15), 0.0, Color("a8adb2"), 1, "34 NHT 19"],      # park sırası: servisin yolundaydılar
			[Vector3(-46.0, 0, 0.6), PI, Color("d0a02c"), 1, "34 TAK 34"]]:
		Durak.araba(self, a[0], a[1], a[2], a[3], a[4])
	# Çınarlar ve lambalar
	for x: float in [-47.0, -34.0, -21.5, -14.4, 11.8, 23.0, 36.0]:
		Scenery.BitkiKit.ornek(self, "cinar", Vector3(x, 0.1, -1.95 if absf(x) > 12.0 else -5.0), rng.randf_range(4.6, 5.8), 0, rng.randf() * TAU)
		_agac_dibi(Vector3(x, 0.135, -1.95 if absf(x) > 12.0 else -5.0))
		Durak.Mutfak.kati(self, Vector3(0.28, 3.0, 0.28), Vector3(x, 1.6, -1.95 if absf(x) > 12.0 else -5.0))
	for x: float in [-41.0, -28.0, -15.0, 9.0, 20.0, 34.0]:
		Scenery.BitkiKit.ornek(self, "cinar", Vector3(x, 0.1, 6.3), rng.randf_range(4.6, 5.8), 0, rng.randf() * TAU)
		_agac_dibi(Vector3(x, 0.135, 6.3))
		Durak.Mutfak.kati(self, Vector3(0.28, 3.0, 0.28), Vector3(x, 1.6, 6.3))
	for q: Array in [[-40.0, -1.5], [-27.0, -1.5], [-15.6, -1.5], [9.6, -1.5], [22.0, -1.5], [-33.0, 5.7], [-20.0, 5.7], [-11.0, 5.7], [12.0, 5.7]]:
		var l := Durak.Mutfak.esya(self, "istanbul2026/istanbul2026_sokak_lambasi", Vector3(q[0], 0.13, q[1]), Vector3(0.62, 4.6, 0.62), 0.0)
		Durak.Mutfak.kati(self, Vector3(0.18, 3.0, 0.18), Vector3(q[0], 1.6, q[1]))
		if l == null:
			break


func _agac_dibi(p: Vector3) -> void:
	var o := Ofis.new()
	for k in 4:
		var y := Basis(Vector3.UP, k * PI * 0.5)
		o.kutu(Transform3D(y, p + y * Vector3(0, 0.0, 0.47)), Vector3(1.06, 0.03, 0.12), 0.008, Color("4a4d52"))
	o.kutu(Transform3D(Basis(), p + Vector3(0, -0.012, 0)), Vector3(0.9, 0.02, 0.9), 0.004, Color("4a3a2a"))
	o.kur(self)


## Tabelalar: dünya sonucuna göre.
## Dünyanın gazete ön sayfası (assets/art/newspapers/wN[_en].png); yoksa null (Label3D manşete düşülür).
func news_texture() -> Texture2D:
	var w := "W1" if fixed else world
	var base := "res://assets/art/newspapers/" + w.to_lower()
	var path := base + ("_en.png" if TranslationServer.get_locale().begins_with("en") else ".png")
	if not ResourceLoader.exists(path):
		path = base + ".png"
	return load(path) if ResourceLoader.exists(path) else null


func _texts() -> Dictionary:
	var t := {"stop": "EMİNÖNÜ", "board": "GELECEĞİNİZİ GÜVENCEYE ALIN · Karınca Sigorta", "shop": "BÜFE · Simit, Çay", "logo": "",
		"news": "HAFTAYA YAĞMUR BEKLENİYOR"}
	var w := world
	if fixed:
		w = "W1"
	match final_id:
		"one_evening":
			t["board"] = "KARA SURLARI RESTORASYONU · Mesoteichion'da taşların arasından 573 yıllık bir bant çıktı"
			t["news"] = "SURLARDA ŞAŞIRTAN BULUNTU: 'KOLİ BANDI MI BU?'"
			if not wall_tape:
				t["board"] = "KARA SURLARI RESTORASYONU · Mesoteichion"
				t["news"] = "SURLARDA ŞAŞIRTAN BULUNTU"
		"eaves_child":
			t["shop"] = "SAÇAK KAFE · Yağmurda kapımız açık"
			t["news"] = "HODEGETRİA SERGİSİ AÇILDI: SELDE KURTULAN ÇOCUĞUN HİKÂYESİ"
		"water_bearer":
			t["board"] = "SAKABAŞI ÇEŞMESİ · 1453 · 'Fesli bir saka yaptırdı' derler"
			t["news"] = "TOPKAPI'DAKİ SAKABAŞI ÇEŞMESİ RESTORE EDİLDİ"
	match w:
		"W2":
			t = {"stop": "LEBLEBİPOLİS · MERKEZ", "board": "LEBLEBİPOLİS BELEDİYESİ · Çıtır Bir Şehir", "shop": "BÜFE · Leblebi, Leblebi, Leblebi", "logo": "",
				"news": "LEBLEBİPOLİS'TE LEBLEBİ FİYATLARI ZİRVEDE"}
		"W3":
			t["board"] = "TAVUK SİGORTA · Kuruluş: Galata, 1453"
			t["logo"] = "chicken"
			t["news"] = "TAVUK SİGORTA HALKA ARZ OLUYOR"
		"W4":
			t["board"] = "ZAMAN TAMİR · 'Benden iyi tamir etmiş.'"
			t["news"] = "FATİH'İN ZAMAN MAKİNESİ ÇİZİMLERİ SERGİDE"
		"W5":
			t["stop"] = "GALATA"
			t["board"] = "GALATA ŞARAPÇILIK · Gülle geçirmez fıçılar · 1453'ten beri"
			t["news"] = "GALATA'DA 573 YILLIK ŞARAP DAVASI SONUÇLANDI"
		"W5B":
			t["board"] = "ASKERÎ MÜZE · Urban'ın Büyük Topu (parçaları) · Olay yerinde bir fes bulunmuştur"
			t["news"] = "URBAN'IN TOPU MÜZEDE: OLAY YERİNDEN BİR FES"
		"W13":
			t["board"] = "YENİKAPI KAZISI · Marmaray · Ziyaretçi girişi"
			t["news"] = "MARMARAY'DA SİNYAL ARIZASI: TREN 1454'E BAĞLANDI"
		"W8":
			t["board"] = "BİZANS ARŞİVİ SERGİSİ · Renk kodlu 1453 dosyaları"
			t["news"] = "ARŞİVDE KAYIP DOSYA 572 YIL SONRA BULUNDU: İÇİ BOŞ"
		"W6":
			t["board"] = "VENEDİK TURLARI · Calle del Turco col Capello Rosso'yu görün"
			t["news"] = "GONDOLCULAR GREVDE: KANALLAR SESSİZ"
		"W7":
			t["shop"] = "ESNAF LOKANTASI · Kadri Usulü Leblebili Pilav"
			t["board"] = "MATBAH-I ÂMİRE · 1453'ten beri aynı tarif"
			t["news"] = "SARAY MUTFAĞI LEBLEBİ STOKUNU İKİYE KATLADI"
		"W10":
			t["board"] = "FETİH 1454 · 572. YIL KUTLAMALARI"
			t["shop"] = "1454 SİMİT SARAYI"
			t["news"] = "İSTANBUL'UN FETHİ'NİN 572. YILI · 29 MAYIS 1454"
		"W11":
			t["board"] = "UZUN BEKLEYİŞ SERGİSİ · 1454–1455"
			t["news"] = "UZUN BEKLEYİŞ'İN 571. YILI ANILDI"
		"W12":
			t["board"] = "FETİH 570 YAŞINDA · Evrakı tamamdır"      # bu dünyada 1456
			t["news"] = "FORM Z-1453'ÜN ASLI İLK KEZ SERGİLENDİ"
	return t


var sapkali: Person      # W8: durakta selam veren fötr şapkalı


func _build_stop() -> void:
	var s := STOP
	var tx := _texts()
	# Durak: sundurma, bank, tabela
	var st := s + Vector3(-2.0, 0, -2.4)
	Durak.durak(self, st)
	stop_sign = Props.label(self, tx["stop"], st + Vector3(2.75, 2.91, 0.45), 30, Color("1d2330"), Vector3.ZERO, 1.6)
	# Reklam panosu (iş hanının önünde): zemin ve şerit rengi dünyaya göre
	var bp := s + Vector3(6.8, 0, -5.2)
	var bz: Array = {"W2": ["f3e3b4", "a8642c"], "W3": ["f7e9c0", "d08a1c"], "W5": ["efe2d0", "6a1f34"], "W5B": ["e6e2d2", "3f4a3a"], "W6": ["dfe9ec", "1f5a6a"],
		"W8": ["ece4d0", "5a2a6a"], "W13": ["e4ecf2", "23486e"]}.get("W1" if fixed else world, ["f4f1ea", "23486e"])
	Durak.pano(self, bp, Color(bz[0]), Color(bz[1]))
	var btxt := (tx["board"] as String).replace(" · ", "\n")
	board = Props.label(self, btxt, bp + Vector3(0, 3.98, 0.06), 64, Color("b3262d"))
	# En uzun satır panoya sığsın (Props.label'ın ölçüsü çok satırı tek satır sayar)
	var widest := 0.0
	for ln in btxt.split("\n"):
		widest = maxf(widest, Props.text_width(ln, board.font_size, board.pixel_size))
	if widest > 4.2:
		board.pixel_size *= 4.2 / widest
	if tx["logo"] == "chicken":
		var c := Chicken.new()
		c.position = bp + Vector3(-1.9, 5.03, 0.05)      # panonun üst kenarına tünemiş
		c.scale = Vector3(1.6, 1.6, 1.6)
		add_child(c)
	# Büfe
	Durak.bufe(self, s + Vector3(-9.0, 0, -4.2), tx["shop"])
	# W8: durakta fötr şapkalı, takım elbiseli bir adam (Büro'dan). Tolga selamı kendine sanmaz.
	if world == "W8" and not fixed:
		var agent := Person.new({"coat": Color("3a3a42"), "pants": Color("3a3a42"), "hat": "fedora", "mustache": true, "skin": Color("e0b08a")})
		agent.set_meta("gderi_tip", "buro_ajan")      # G25b: kadro modeli tipi
		agent.position = s + Vector3(-4.9, 0.13, -2.9)
		add_child(agent)
		sapkali = agent
	# Gazete standı: manşet dünyaya göre (EXPANSION §2.4)
	var np := s + Vector3(-6.2, 0, -3.6)
	Durak.stant(self, np)
	var paper := news_texture()
	if paper != null:
		# Kimi'nin gazete ön sayfası standa asılı
		var page := Sprite3D.new()
		page.texture = paper
		page.pixel_size = 0.85 / float(paper.get_height())
		page.shaded = false
		page.position = np + Vector3(0, 1.5, 0.1)
		page.rotation_degrees = Vector3(-12, 0, 0)
		add_child(page)
	else:
		Props.box(self, Vector3(0.7, 0.7, 0.01), np + Vector3(0, 1.5, 0.09), Color("f4f1ea"), Vector3(-12, 0, 0))
		Props.label(self, "GÜNDEM", np + Vector3(0, 1.77, 0.055), 22, Color("1d2330"), Vector3(-12, 0, 0), 0.6)
		headline = Props.label(self, tx["news"], np + Vector3(0, 1.47, 0.115), 16, Color("b3262d"), Vector3(-12, 0, 0), 0.62)
		headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		headline.width = 500.0          # piksel (yazı iki kat çözünürlükte çizilir)
	# "Düzeltildi ama..." dünyası: tek bir iz kalır
	if fixed and world in ["W2", "W3", "W4", "W5", "W5B", "W6", "W7", "W8", "W13", "W10", "W11", "W12"]:
		var trace: String = {"W2": "LEBLEBİPOLİS ← 3 km", "W3": "Tavuk Sigorta · Şube", "W4": "Fatih Tamir Atölyesi · 1453'ten beri",
			"W5": "Galata Şarapçılık · Şube", "W5B": "Askerî Müze ← 800 m", "W8": "Bizans Arşivi ← 200 m", "W7": "Leblebili Pilav · Günün Menüsü", "W6": "Venedik → Kırmızı Şapkalı Türk Sokağı", "W13": "Kazı Alanı · Tünel Turu",
			"W10": "Fetih 1454 Sokağı", "W11": "Bekleme Salonu Kafe", "W12": "Evrak Müzesi ← 500 m"}.get(world, "")      # "şu tabela hariç": düzeltilmiş W10-12'de tabela yoktu
		var tb := Ofis.new()      # sokak tabelası: galvaniz direk, kelepçe, beyaz kenarlı bükme sac
		var tp := s + Vector3(-5.0, 0, -1.6)
		tb.golge(tp, 0.0, 0.16, 0.16, 0.5, 0.08)
		var ty := Basis(Vector3.UP, PI * 0.25)      # yola dik duruyordu, duraktan yalnız kenarı görünüyordu: yüzü durağa
		tb.torna(Transform3D(Basis.IDENTITY, tp), [[0.0, 0.0], [0.075, 0.0], [0.075, 0.012], [0.036, 0.020], [0.030, 0.05], [0.030, 2.32], [0.026, 2.335], [0.0, 2.34]], Color("8e949a"), 18, "parlak")
		tb.kutu(Transform3D(ty, tp + ty * Vector3(0, 2.1, 0.028)), Vector3(1.62, 0.37, 0.012), 0.005, Color("f4f1ea"), "parlak")
		tb.kutu(Transform3D(ty, tp + ty * Vector3(0, 2.1, 0.0305)), Vector3(1.58, 0.33, 0.012), 0.004, Color("2a6a3a"), "parlak")
		for ky: float in [1.99, 2.21]:
			tb.kutu(Transform3D(ty, tp + ty * Vector3(0, ky, 0.004)), Vector3(0.085, 0.03, 0.07), 0.006, Color("7a8086"), "parlak")
		tb.kur(self)
		Props.label(self, trace, tp + ty * Vector3(0, 2.1, 0.039), 22, Color("f4f1ea"), Vector3(0, 45, 0), 1.5)
	# Sakabaşı: durağın yanında mermer bir çeşme (1453, Topkapı yolu)
	if final_id == "water_bearer":
		Durak.cesme(self, s + Vector3(3.2, 0, -5.4), "SAKABAŞI ÇEŞMESİ · 1453")
	# Servis: caddenin sağından gelir, kapısı kaldırıma bakar (burnu batıya; eskiden sol şeritten gelip geri geri gidiyordu)
	bus = Node3D.new()
	bus.position = s + Vector3(30.0, 0, 0.45)
	bus.rotation.y = PI
	add_child(bus)
	Durak.servis(bus)


## Ofis dolu görünsün: sandalyeler, klavyeler, kâğıt yığınları, bitkiler, dolaplar, sebil, yazıcı, saat,
## motivasyon posterleri ve pencereden İstanbul silüeti (Galata Kulesi dahil).
func _office_decor(o: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var of := Ofis.new()
	# Süpürgelik
	for w: Array in [[Vector3(0, 0.05, -7.885), Vector3(19.8, 0.1, 0.03)], [Vector3(0, 0.05, 7.885), Vector3(19.8, 0.1, 0.03)],
			[Vector3(-9.885, 0.05, 0), Vector3(0.03, 0.1, 15.8)], [Vector3(9.885, 0.05, 0), Vector3(0.03, 0.1, 15.8)]]:
		of.kutu(Transform3D(Basis.IDENTITY, o + w[0]), w[1], 0.008, Color("70757e"))
	# Pencere: alüminyum doğrama, denizlik, yarı inik stor perdeler; dışarıda şehir
	Ofis.manzara(self, o + Vector3(0, 1.80, -7.89), 18.0, 2.02)      # geniş pencere: göz hizası Boğaz'da (bant dar ve yüksekteydi)
	of.kutu(Transform3D(Basis.IDENTITY, o + Vector3(0, 0.77, -7.78)), Vector3(18.3, 0.05, 0.26), 0.016, Color("e6e4de"))
	of.kutu(Transform3D(Basis.IDENTITY, o + Vector3(0, 2.83, -7.85)), Vector3(18.2, 0.08, 0.1), 0.012, Color("b8bcc2"), "parlak")
	for k in 11:
		of.kutu(Transform3D(Basis.IDENTITY, o + Vector3(-9.0 + k * 1.8, 1.80, -7.85)), Vector3(0.07 if k % 2 == 0 else 0.045, 2.04, 0.09), 0.012, Color("b8bcc2"), "parlak")
		if k % 2 == 1:      # açılır kanadın kolu
			of.kutu(Transform3D(Basis.IDENTITY, o + Vector3(-9.0 + k * 1.8, 1.45, -7.798)), Vector3(0.022, 0.11, 0.016), 0.006, Color("8a8e94"), "parlak")
	of.kutu(Transform3D(Basis.IDENTITY, o + Vector3(0, 0.82, -7.85)), Vector3(18.2, 0.06, 0.09), 0.012, Color("b8bcc2"), "parlak")
	# Pencere altında panel radyatörler (denizlikle süpürgelik arası boş duvardı)
	for k in 5:
		var rx := o + Vector3(-7.2 + k * 3.6, 0.43, -7.82)
		of.kutu(Transform3D(Basis.IDENTITY, rx), Vector3(1.9, 0.48, 0.05), 0.012, Color("eceae4"), "parlak")
		for q in 23:
			of.kutu(Transform3D(Basis.IDENTITY, rx + Vector3(-0.88 + q * 0.08, 0, 0.027)), Vector3(0.05, 0.42, 0.014), 0.006, Color("f4f2ec"))
		of.kutu(Transform3D(Basis.IDENTITY, rx + Vector3(0, 0.245, 0.0)), Vector3(1.92, 0.02, 0.08), 0.006, Color("e0ded8"))
		of.boru(rx + Vector3(0.93, -0.18, 0.02), rx + Vector3(1.02, -0.18, 0.02), 0.012, Color("b8bcc2"), "parlak")
		of.boru(rx + Vector3(1.02, -0.18, 0.02), rx + Vector3(1.02, -0.43, 0.02), 0.012, Color("b8bcc2"), "parlak")
		of.torna(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), rx + Vector3(0.96, 0.18, 0.02)), [[0.0, 0.0], [0.022, 0.0], [0.024, 0.05], [0.0, 0.055]], Color("f4f2ec"), 14)
	for k in 5:
		var bo: float = [0.32, 0.5, 0.18, 0.42, 0.26][k]
		of.kutu(Transform3D(Basis.IDENTITY, o + Vector3(-7.2 + k * 3.6, 2.80 - bo * 0.5, -7.79)), Vector3(3.44, bo, 0.008), 0.003, Color("e9e4d8"))
		of.boru(o + Vector3(-8.92 + k * 3.6, 2.80 - bo, -7.79), o + Vector3(-5.48 + k * 3.6, 2.80 - bo, -7.79), 0.013, Color("c4c8cc"), "parlak")
	# Denizlikte küçük saksılar
	for k in 4:
		var sx: float = [-7.4, -2.6, 2.3, 6.9][k]
		of.torna(Transform3D(Basis.IDENTITY, o + Vector3(sx, 0.795, -7.76)), [[0.0, 0.0], [0.05, 0.0], [0.065, 0.1], [0.07, 0.11], [0.058, 0.11], [0.0, 0.1]], [Color("b0623c"), Color("d9d4ca"), Color("5a7a8a"), Color("b0623c")][k], 16)
		var yk := Color("4f8a46").lerp(Color("7aa85a"), rng.randf())      # yaprak kümesi (düz bir toptu)
		for y in 26:
			var ya := y * 2.4
			var yu := 0.35 + 0.65 * fmod(y * 0.618, 1.0)
			var yd := Vector3(cos(ya) * (1.15 - yu * 0.6), yu, sin(ya) * (1.15 - yu * 0.6) * 0.8).normalized() * (0.10 + 0.075 * yu)
			var yp := o + Vector3(sx, 0.89, -7.76)
			of.boru(yp, yp + yd, 0.0022, yk.darkened(0.25), "mat", 5)
			of.kutu(Transform3D(Basis.looking_at(yd.normalized(), Vector3(0.1, 1, 0.05)) * Basis(Vector3.RIGHT, 0.35), yp + yd), Vector3(0.036, 0.004, 0.066), 0.002, yk.darkened(0.12 * (y % 3)))
	# Masaların üstü: klavye, evrak, kupa, kalemlik
	for i in 6:
		var dp := o + Vector3(-6.0 + (i % 3) * 4.5, 0, -2.0 + (i / 3) * 4.0)
		of.koltuk(dp + Vector3([0.05, -0.12, 0.0, 0.2, -0.05, 0.1][i], 0, [0.72, 0.8, 0.95, 0.7, 0.86, 0.74][i]), 180.0 + [12.0, -24.0, 38.0, -8.0, 30.0, -16.0][i], [Color("3a4252"), Color("2b2d33")][i % 2])
		of.klavye(dp + Vector3(-0.04, 0.749, 0.16), rng.randf_range(-3, 3))
		for k in rng.randi_range(2, 5):
			of.kagit(dp + Vector3(-0.56 + rng.randf_range(-0.015, 0.015), 0.751 + k * 0.0024, 0.06), rng.randf_range(-14, 14), Color("f6f3ec"), true)
		if i != 1:
			of.kupa(dp + Vector3(0.62, 0.749, 0.04), [40.0, 10.0, 20.0, 160.0, -30.0, 75.0][i], [Color("b3262d"), Color("2f5fa8"), Color("f4f1ea")][i % 3])
		if i % 2 == 1:
			of.kalemlik(dp + Vector3(0.52, 0.749, -0.24))
	# Köşelerde salon bitkileri
	for bp: Array in [[Vector3(-9.2, 0, -7.1), 1.25], [Vector3(9.2, 0, -7.1), 1.1], [Vector3(-9.2, 0, 7.1), 1.3], [Vector3(1.5, 0, -7.2), 0.95]]:
		of.bitki(o + bp[0], bp[1], int(bp[1] * 100))
	# Dosya dolapları, sebil, yazıcı (gövdeleri görünmez)
	for k in 3:
		Props.solid(self, Vector3(0.5, 1.3, 0.9), o + Vector3(-9.64, 0.65, -3.0 + k * 0.92), Color.WHITE).get_child(0).visible = false
		of.dolap(o + Vector3(-9.64, 0, -3.0 + k * 0.92), 90.0, [Color("d4d6d4"), Color("d4d6d4"), Color("8fa0b2")][k])
	Props.solid(self, Vector3(0.4, 1.4, 0.4), o + Vector3(9.66, 0.7, -5.0), Color.WHITE).get_child(0).visible = false
	of.sebil(o + Vector3(9.66, 0, -5.0), -90.0)
	Props.solid(self, Vector3(0.62, 1.05, 0.62), o + Vector3(9.55, 0.52, -1.5), Color.WHITE).get_child(0).visible = false
	of.yazici(o + Vector3(9.55, 0, -1.5), -90.0)
	of.saat(o + Vector3(-9.89, 2.55, 0.6), 90.0, 0.19)      # pencere büyüdü: saat batı duvarında
	_office_life(of, o)
	# Panolar
	for pp: Array in [[Vector3(-9.88, 1.9, 3.0), "RİSK = FIRSAT", Color("2f5fa8")], [Vector3(-9.88, 1.9, 6.0), "SİNERJİ", Color("b3262d")],
			[Vector3(9.88, 1.9, 2.5), "HER PAZARTESİ YENİ BİR BAŞLANGIÇTIR", Color("3a6b3a")]]:
		var face := 90.0 if pp[0].x < 0.0 else -90.0
		of.cerceve(o + pp[0], face, 1.5, 1.0)
		var bt := Transform3D(Basis(Vector3.UP, deg_to_rad(face)), o + pp[0])
		of.kutu(bt * Transform3D(Basis.IDENTITY, Vector3(0, -0.32, 0.008)), Vector3(1.4, 0.24, 0.004), 0.001, pp[2])
		Props.label(self, pp[1], o + pp[0] + Vector3(0.03 if face > 0.0 else -0.03, 0.08, 0), 20, pp[2], Vector3(0, face, 0), 1.3)
	of.kur(self)


## Masalarda çalışanların izi: yapışkan notlar, fotoğraf, su şişesi, sırt çantası, koltukta ceket; toplantı köşesinde portmanto,
## bitki ve çerçeveli belgeler. Oyuncu bu odaya üç açıdan bakar (masa, toplantı, kupa)
func _office_life(of: Ofis, o: Vector3) -> void:
	var notlar := [Color("f6e27a"), Color("f2a7b8"), Color("a8dca0"), Color("9fd0ee")]
	for i in 6:
		var dp := o + Vector3(-6.0 + (i % 3) * 4.5, 0, -2.0 + (i / 3) * 4.0)
		# Bölmenin iç yüzünde notlar (alt ucu hafif kalkık)
		for k in 3 + i % 3:
			var nx := -0.70 + 0.095 * k + (0.98 if (k + i) % 4 == 3 else 0.0)
			var t := Transform3D(Basis(Vector3.BACK, 0.09 * sin(k * 2.3 + i)) * Basis(Vector3.RIGHT, -0.10), dp + Vector3(nx, 1.075 - 0.085 * ((k * 2 + i) % 3), -0.402))
			of.kutu(t, Vector3(0.074, 0.074, 0.0012), 0.0005, notlar[(k + i) % 4])
			for q in 3:
				of.kutu(t * Transform3D(Basis.IDENTITY, Vector3(-0.006 * (q % 2), 0.018 - q * 0.016, 0.0009)), Vector3(0.050 - 0.012 * (q % 2), 0.0035, 0.0006), 0.0002, Color("4a5060"))
		if i % 2 == 0:      # çerçeveli fotoğraf: sahil, güneş
			var f := Transform3D(Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, -0.20), dp + Vector3(-0.42, 0.822, -0.24))
			of.kutu(f, Vector3(0.120, 0.150, 0.010), 0.004, Color("6a4a30"))
			of.kutu(f * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0048)), Vector3(0.098, 0.128, 0.003), 0.001, Color("f4efe2"))
			of.kutu(f * Transform3D(Basis.IDENTITY, Vector3(0, 0.012, 0.0062)), Vector3(0.080, 0.076, 0.002), 0.0005, Color("8fc4e0"))
			of.kutu(f * Transform3D(Basis.IDENTITY, Vector3(0, -0.036, 0.0062)), Vector3(0.080, 0.022, 0.002), 0.0005, Color("e2c890"))
			of.torna(f * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.018, 0.030, 0.0070)), [[0.010, 0.0], [0.0, 0.0006]], Color("f6d060"), 14)
			of.boru(f * Vector3(0, -0.01, -0.004), dp + Vector3(-0.42, 0.751, -0.30), 0.003, Color("3a2a20"))
		else:      # su şişesi
			var s := dp + Vector3(0.40, 0.749, -0.10)
			of.torna(Transform3D(Basis.IDENTITY, s), [[0.0, 0.0], [0.034, 0.0], [0.036, 0.008], [0.036, 0.135], [0.030, 0.160], [0.016, 0.180], [0.016, 0.190]], Color("a8cfe0"), 20, "parlak")
			of.torna(Transform3D(Basis.IDENTITY, s + Vector3(0, 0.188, 0)), [[0.018, 0.0], [0.019, 0.018], [0.0, 0.021]], Color("2f5fa8"), 16)
			of.torna(Transform3D(Basis.IDENTITY, s + Vector3(0, 0.060, 0)), [[0.0366, 0.0], [0.0366, 0.045]], Color("f0f2f4"), 20)
		if i % 3 != 1:      # masanın yanına yaslı sırt çantası
			var c := Transform3D(Basis(Vector3.UP, 0.5 - i * 0.4) * Basis(Vector3.RIGHT, -0.14), dp + Vector3(1.02, 0.205, -0.10))
			var cr: Color = [Color("3f5f4c"), Color("6a3f3a"), Color("34465e")][i % 3]
			of.golge(dp + Vector3(1.02, 0.004, -0.08), 0.0, 0.36, 0.26, 0.55, 0.10)
			of.kutu(c, Vector3(0.31, 0.41, 0.165), 0.070, cr)
			of.kutu(c * Transform3D(Basis.IDENTITY, Vector3(0, -0.065, 0.088)), Vector3(0.245, 0.200, 0.075), 0.034, cr.lightened(0.07))
			of.kutu(c * Transform3D(Basis.IDENTITY, Vector3(0, 0.022, 0.127)), Vector3(0.200, 0.008, 0.006), 0.002, Color("c8b070"), "parlak")
			of.kutu(c * Transform3D(Basis.IDENTITY, Vector3(0, 0.125, 0.0815)), Vector3(0.255, 0.008, 0.008), 0.002, Color("c8b070"), "parlak")
			var on := c * Vector3(-0.045, 0.200, -0.02)
			for q in 6:
				var g := PI * (q + 1) / 6.0
				var u := c * Vector3(-0.045 * cos(g), 0.200 + 0.045 * sin(g), -0.02)
				of.boru(on, u, 0.007, cr.darkened(0.35))
				on = u
	# Toplantı köşesi: portmanto (iki mont), büyük bitki, çerçeveli belgeler
	var pm := o + Vector3(8.95, 0, 7.30)
	of.golge(pm, 0.0, 0.45, 0.45, 0.5, 0.12)
	of.torna(Transform3D(Basis.IDENTITY, pm), [[0.0, 0.0], [0.19, 0.0], [0.20, 0.014], [0.06, 0.030], [0.020, 0.050], [0.018, 1.70], [0.030, 1.74], [0.0, 1.77]], Color("2f3238"), 22, "parlak")
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var v := Vector3(cos(a), 0, sin(a))
		of.boru(pm + Vector3(0, 1.60, 0), pm + v * 0.13 + Vector3(0, 1.63, 0), 0.008, Color("2f3238"), "parlak")
		of.boru(pm + v * 0.13 + Vector3(0, 1.63, 0), pm + v * 0.15 + Vector3(0, 1.70, 0), 0.008, Color("2f3238"), "parlak")
	for k in 3:
		var bx := o + Vector3(2.95, 2.15 - k * 0.52, 7.88)
		of.cerceve(bx, 180.0, 0.56, 0.42, Color("f6f1e2"), Color("7a5a3a"))
		of.kutu(Transform3D(Basis.IDENTITY, bx + Vector3(0, 0.125, -0.0075)), Vector3(0.30, 0.030, 0.003), 0.001, [Color("2a4a8a"), Color("8a2a2c"), Color("3a6b3a")][k])
		for q in 4:
			of.kutu(Transform3D(Basis.IDENTITY, bx + Vector3(0, 0.060 - q * 0.032, -0.0075)), Vector3(0.40 - 0.09 * (q % 2), 0.009, 0.003), 0.001, Color("8a8676"))
		of.torna(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), bx + Vector3(-0.17, -0.125, -0.0065)), [[0.030, 0.0], [0.026, 0.004], [0.0, 0.005]], Color("c49a3a"), 18, "parlak")
	of.bitki(o + Vector3(8.0, 0, 7.25), 1.15, 41)


func _build_office() -> void:
	var o := OFFICE
	# ASCI 44: oda ve eşya düz kutulardı. Karo halı, asma tavan (gömme panel ışık), doğramalı pencere, gerçek ofis mobilyası (ofis.gd)
	Props.solid(self, Vector3(20, 0.2, 16), o + Vector3(0, -0.1, 0), Color("6a7280")).set_meta("adim", "carpet")      # karo halı
	Ofis.hali(self, o, 20.0, 16.0)
	Props.box(self, Vector3(20, 0.2, 16), o + Vector3(0, 3.32, 0), Color("e8e8e4"))
	Ofis.tavan(self, o + Vector3(0, 3.21, 0), 20.0, 16.0)
	for w in [[Vector3(0, 1.6, -8), Vector3(20, 3.2, 0.2)], [Vector3(-10, 1.6, 0), Vector3(0.2, 3.2, 16)], [Vector3(10, 1.6, 0), Vector3(0.2, 3.2, 16)], [Vector3(0, 1.6, 8), Vector3(20, 3.2, 0.2)]]:
		Props.solid(self, w[1], o + w[0], Color("dcdcd4") if (w[0] as Vector3).x < 5.0 else Color("8fa6b8"))
	var of := Ofis.new()
	for x: float in [-7.2, -2.4, 2.4, 7.2]:
		for z: float in [-4.2, 0.0, 4.2]:
			of.kutu(Transform3D(Basis.IDENTITY, o + Vector3(x, 3.205, z)), Vector3(1.24, 0.03, 0.64), 0.01, Color("c8ccd0"))
			var l := Props.box(self, Vector3(1.18, 0.012, 0.58), o + Vector3(x, 3.186, z), Color("f4f8ff"))
			l.material_override = Props.mat(Color("f4f8ff"), 0.8, false, "", false)
	var ol := OmniLight3D.new()
	ol.position = o + Vector3(0, 1.75, 0)      # tavana yakınken ortada parlak leke yapıyordu
	ol.light_energy = 0.6
	ol.omni_range = 14.0
	add_child(ol)
	# Masalar ve ekranlar
	for i in 6:
		var dp := o + Vector3(-6.0 + (i % 3) * 4.5, 0, -2.0 + (i / 3) * 4.0)
		Props.solid(self, Vector3(1.6, 0.75, 0.8), dp + Vector3(0, 0.375, 0), Color.WHITE).get_child(0).visible = false
		of.masa(dp, [Color("6f8296"), Color("7f9a8c")][i / 3])
		of.ekran(self, dp + Vector3(0, 0.749, -0.2), [4.0, -6.0, 0.0, 8.0, -4.0, 5.0][i], [2, 0, 1, 3, 0, 1][i])
	_office_decor(o)
	Props.label(self, "DÜNYANIN EN İYİ SİGORTACISI", TOLGA_DESK + Vector3(0.62, 0.797, 0.0815), 8, Color("b3262d"), Vector3.ZERO, 0.062)
	# Toplantı köşesi: masa, beyaz tahta (Q2 risk grafiği), dizüstü, çay bardakları.
	# İş arkadaşları oturur; Tolga masanın bu ucundan müdüre bakar (kimse görüşü kapatmaz).
	var m := MEET
	Props.solid(self, Vector3(3.0, 0.75, 1.4), m + Vector3(0, 0.375, 0), Color.WHITE).get_child(0).visible = false
	of.kutu(Transform3D(Basis.IDENTITY, m + Vector3(0, 0.73, 0)), Vector3(3.0, 0.045, 1.4), 0.02, Color("8a6040"))
	for sx: float in [-1.0, 1.0]:
		of.kutu(Transform3D(Basis.IDENTITY, m + Vector3(sx * 0.98, 0.37, 0)), Vector3(0.09, 0.69, 0.5), 0.02, Color("4a4e56"))
		of.kutu(Transform3D(Basis.IDENTITY, m + Vector3(sx * 0.98, 0.02, 0)), Vector3(0.12, 0.04, 1.0), 0.014, Color("4a4e56"))
	of.kutu(Transform3D(Basis.IDENTITY, m + Vector3(0, 0.62, 0)), Vector3(1.9, 0.09, 0.05), 0.012, Color("4a4e56"))
	of.golge(m, 0.0, 2.7, 1.1, 0.42, 0.35)
	of.cerceve(o + Vector3(5.5, 1.7, 7.86), 180.0, 3.2, 1.6, Color("f7f8f6"), Color("b8bcc2"))
	of.kutu(Transform3D(Basis.IDENTITY, o + Vector3(5.5, 0.875, 7.82)), Vector3(1.5, 0.016, 0.08), 0.006, Color("b8bcc2"), "parlak")
	for k in 4:
		of.boru(o + Vector3(5.05 + k * 0.17, 0.893, 7.815), o + Vector3(5.18 + k * 0.17, 0.893, 7.82), 0.0085, [Color("1d2330"), Color("b3262d"), Color("2f5fa8"), Color("3a7a4a")][k], "parlak")
	of.kutu(Transform3D(Basis.IDENTITY, o + Vector3(5.98, 0.9, 7.815)), Vector3(0.13, 0.035, 0.05), 0.01, Color("4a5a7a"))
	Props.label(self, "PAZARTESİ TOPLANTISI · Q2 RİSK", o + Vector3(5.5, 2.3, 7.8), 26, Color("2a4a8a"), Vector3(0, 180, 0), 2.8)
	# Grafik: sütunlar ve ortada kocaman bir soru işareti
	for k in 4:
		var hgt: float = [0.35, 0.55, 0.42, 0.7][k]
		Props.box(self, Vector3(0.22, hgt, 0.01), o + Vector3(6.6 - k * 0.35, 1.15 + hgt * 0.5, 7.81), [Color("2f5fa8"), Color("2f5fa8"), Color("2f5fa8"), Color("b3262d")][k])
	Props.box(self, Vector3(1.5, 0.02, 0.01), o + Vector3(6.1, 1.14, 7.81), Color("1d2330"))
	Props.label(self, "?", o + Vector3(4.6, 1.6, 7.8), 120, Color("b3262d"), Vector3(0, 180, 0))
	of.dizustu(self, m + Vector3(0.95, 0.753, 0.12), -62.0, 0)
	for cp: Vector3 in [Vector3(-1.1, 0, -0.35), Vector3(1.12, 0, 0.48), Vector3(-0.2, 0, 0.45), Vector3(0.3, 0, -0.5)]:
		# İnce belli çay bardakları, tabaklarıyla (çaycı sabah turunu atmış)
		of.cay(m + cp + Vector3(0, 0.753, 0), cp.x * 90.0)
	for k in 3:
		of.kagit(m + Vector3(-0.62 + k * 0.42, 0.7545, -0.12), -8.0 + k * 9.0)
		of.boru(m + Vector3(-0.5 + k * 0.42, 0.759, -0.2), m + Vector3(-0.46 + k * 0.42, 0.759, -0.06), 0.0042, Color("2f5fa8"), "parlak")
	manager = Person.new({"coat": Color("3a3a42"), "pants": Color("2a2a30"), "glasses": true, "hair": Color("6a6a6a"), "mustache": true, "skin": Color("e0b08a")})
	manager.set_meta("spk", "SPK_MANAGER")
	manager.position = m + Vector3(0, 0, 1.4)
	manager.rotation.y = PI
	add_child(manager)
	# İş arkadaşları: masanın iki uzun kenarında oturur, müdüre bakar
	var looks := [
		{"coat": Color("5a7a9a"), "pants": Color("2a2a30"), "hair": Color("3a2a1e"), "skin": Color("e8b894")},
		{"coat": Color("9a5a6a"), "pants": Color("2a2a30"), "skirt": true, "hair": Color("3a2a1e"), "skin": Color("e8b894")},
		{"coat": Color("6a8a5a"), "pants": Color("3a3a42"), "glasses": true, "hair": Color("1a1410"), "skin": Color("d8a880")},
		{"coat": Color("c8a060"), "pants": Color("2a2a30"), "skirt": true, "hair": Color("6a3a20"), "skin": Color("f0c8a0")}]
	# Uçlarda otururlar: Tolga'nın müdürü görüşünü kapatmasınlar
	var seats := [Vector3(-1.95, 0, -0.25), Vector3(1.95, 0, -0.25), Vector3(-1.95, 0, 0.55), Vector3(1.95, 0, 0.55)]
	for k in 4:
		var sp: Vector3 = m + seats[k]
		of.koltuk(sp, -90.0 * signf(seats[k].x), Color("3a4252"), false)
		var p := Person.new(looks[k])
		p.set_meta("gderi_tip", "s2026_kadin" if looks[k].get("skirt", false) else "s2026_erkek")      # G25b: kadro modeli tipi
		p.set_meta("gderi_model", ["s2026_erkek_c", "s2026_kadin", "s2026_erkek", "s2026_kadin_b"][k])
		p.position = sp
		p.set_meta("no_talk", true)
		# Toplantıda konuşan ikisi: tatil fotoğraflarını paylaşan (A) ve gözlüklü yanındaki (B); kartta masadaki kendileri
		if k == 1:
			p.set_meta("spk", "SPK_COWORKER_A")
		elif k == 2:
			p.set_meta("spk", "SPK_COWORKER_B")
		add_child(p)
		p.face_toward(m + Vector3(0, 0, sp.z - m.z))
		p.set_activity("sit")
		p.look_target = manager
		colleagues.append(p)
	of.kur(self)


## Pazartesi sabahı durak: servis bekleyen insanlar (telefonda, bankta, sırt çantalı öğrenci), simitçi ve martılar.
func _build_commuters() -> void:
	var s := STOP
	var ppl := [
		[Vector3(-3.0, 0, -2.35), {"coat": Color("3a3a42"), "pants": Color("2a2a30"), "hair": Color("2a1e14"), "skin": Color("e0b08a")}, "phone"],
		[Vector3(-1.4, 0, -2.75), {"coat": Color("b3262d"), "pants": Color("2a2a30"), "skirt": true, "hair": Color("5a3a20"), "skin": Color("f0c8a0")}, "sit"],
		[Vector3(1.7, 0, -1.8), {"coat": Color("2f5fa8"), "pants": Color("4a5a6a"), "hair": Color("1a1410"), "skin": Color("d8a880")}, "bag"],
		[Vector3(-4.3, 0, -1.7), {"coat": Color("6a5a40"), "pants": Color("3a3a42"), "hair": Color("8a8a8a"), "mustache": true, "skin": Color("e0b08a")}, "paper"],
	]
	for e in ppl:
		var p := Person.new(e[1])
		p.set_meta("gderi_tip", "s2026_kadin" if e[1].get("skirt", false) else "s2026_erkek")      # G25b: kadro modeli tipi
		p.set_meta("gderi_model", ["s2026_erkek_b", "s2026_kadin", "s2026_erkek", "s2026_erkek_c"][ppl.find(e)])
		p.position = s + (e[0] as Vector3) + Vector3(0, 0.13, 0)
		p.set_meta("no_talk", true)
		add_child(p)
		p.face_toward(s + Vector3(14.0, 0, (e[0] as Vector3).z + 1.6))    # servisin geleceği yöne
		match e[2]:
			"phone":
				var ph := Node3D.new()
				Props.box(ph, Vector3(0.075, 0.15, 0.012), Vector3.ZERO, Color("1d1f24"))
				Props.box(ph, Vector3(0.065, 0.13, 0.004), Vector3(0, 0, 0.008), Color("dff4ff"), Vector3.ZERO, 2.0).name = "Ekran"
				EsyaModel.k38(ph, "esya_telefon", EsyaModel.TELEFON)
				p.hold_item(ph, true)
			"sit":
				p.position.z = s.z - 2.8
				p.rotation.y = 0.0
				p.face_toward(s + Vector3(-2.0, 0, 3.0))
				p.set_meta("no_unclip", true)      # bankın katısı onu camın arkasına itiyordu: bankın dışında havada oturuyordu
				p.set_activity("sit")      # yalnız rig'e yazınca ayakta sayılıyor, yanındakiyle laflarken bankta yan dönüyordu
			"bag":
				# Koltuğunun altında dosya (sarı kutu göğsünün önünde havada duruyordu)
				var ds := Node3D.new()
				Props.box(ds, Vector3(0.32, 0.03, 0.24), Vector3.ZERO, Color("c8a040"))
				EsyaModel.k38_el(ds, "dosya")
				p.tuck(ds)
			"paper":
				var pp := Node3D.new()
				Esya.gazete_el(pp, 26)
				p.hold_item(pp, true)
	# Simitçi: camlı arabası, yanında kendisi
	var sc := s + Vector3(-12.6, 0, -2.3)
	Durak.simitci(self, sc)
	var seller := Person.new({"coat": Color("f0ece4"), "pants": Color("3a3a42"), "hair": Color("2a2a2a"), "mustache": true, "skin": Color("d8a070")})
	seller.set_meta("gderi_tip", "s2026_erkek")      # G25b: kadro modeli tipi
	seller.set_meta("gderi_model", "s1977_dayi")
	seller.position = sc + Vector3(0.95, 0.13, -0.35)
	seller.set_meta("no_talk", true)
	add_child(seller)
	seller.face_toward(s + Vector3(0, 0, 3))
	# Martılar: durağın üstünde tembel daireler
	Gulls.make(self, s + Vector3(-14.0, 0, -2.0), 6, 16.0, 13.0, 7)
