class_name Items
## Garajdaki 10 eşyanın tanımları ve low-poly modelleri (GDD §8).
## Eşyalar gerçek boyutlarından biraz büyük yapılır: uzaktan okunur, komik durur.

const IDS: Array[String] = [
	"phone", "lighter", "book", "chickpeas", "powerbank",
	"tape", "thermos", "selfie", "cologne", "cube",
]

## Cepteki 1453 eşyaları (çantanın beş gözüne girmez, docs/BRANCHING_V2.md §2.3): Haliç'te bulunan yedek fes,
## Theodoros'un Misafir İzni, Sultan'ın tezkiresi.
const POCKET_IDS: Array[String] = ["spare_fez", "guest_pass", "tezkire"]

## Bölümün eli (Player.default_item): oyuncu bu bölümde kendisi seçmediyse elde ne durur. Sıra önceliktir, çantada
## olan ilk eşya. Liste bölümün kodunun gerçekten kullandığı eşyalardan çıkarıldı (duvar onarımında bant, kule
## yakmada çakmak, gece nöbetinde termos...). Leblebi yalnız işe yaradığı bölümlerde: Hasan ile Hüseyin'i yatıştırma
## (4), ordugâhta yem (6), lağımcılarla paylaşma (10l, 21o), leblebinin icadı (10z), tavuklar (16). Listede yoksa ya
## da çantada uyan eşya kalmadıysa Büro'nun kumandası elde durur. Telefon hiç yok: yalnız kullanıldığı an çıkar.
## (Eskiden leblebi her bölümde varsayılandı ve seçim bölümden bölüme taşınıyordu: fragman ve kesitlerde her karede
## elde leblebi.)
const CHAPTER_HOLD := {
	"chapter1": ["tape"],
	"chapter4": ["chickpeas", "cologne", "cube"],
	"chapter6": ["chickpeas", "cologne"],
	"chapter7": ["lighter", "tape"],
	"chapter9": ["cube", "thermos"],
	"chapter10": ["selfie", "thermos"],
	"chapter10a": ["book"],
	"chapter10b": ["tape", "lighter", "powerbank"],
	"chapter10h": ["tape", "powerbank"],
	"chapter10l": ["chickpeas"],
	"chapter10z": ["chickpeas", "thermos"],
	"chapter11": ["thermos", "cologne"],
	"chapter12": ["cube", "book"],
	"chapter12b": ["lighter"],
	"chapter13": ["lighter", "thermos"],
	"chapter15": ["thermos", "lighter"],
	"chapter16": ["chickpeas"],
	"chapter17o": ["thermos"],
	"chapter18": ["tape"],
	"chapter21": ["thermos", "powerbank"],
	"chapter21o": ["chickpeas"],
	"chapter22": ["cologne"],
	"chapter24o": ["thermos", "tape"],
	# Kuşatma ve Osmanlı tarafı (v0.99.107): bunlarda tanım yoktu, Tolga savaşta, merdivende, gece baskınında hep Büro
	# kumandasını tutuyordu. Gece bölümlerinde çakmak, saray/antlaşmada kitap, soğuk yolda termos. 43O'da kumanda
	# zaten oyunun kendisi (drone), tanımsız kalır. Savaş bölümleri artık EMPTY_HAND'de (el boş).
	"chapter17": ["lighter", "tape"], "chapter18b": ["tape", "thermos"], "chapter19": ["lighter", "thermos"],
	"chapter19o": ["lighter", "chickpeas"], "chapter22o": ["tape", "chickpeas"], "chapter23": ["book", "cologne"],
	"chapter24": ["book", "lighter"], "chapter25": ["thermos", "book"], "chapter27": ["book", "cologne"],
	"chapter31o": ["cologne", "chickpeas"], "chapter32o": ["chickpeas", "thermos"], "chapter33o": ["tape", "cube"],
	"chapter34o": ["thermos", "lighter"], "chapter35o": ["chickpeas", "thermos"], "chapter38o": ["lighter", "thermos"],
	"chapter39o": ["lighter", "book"], "chapter41o": ["chickpeas", "cube"], "chapter42b": ["thermos", "chickpeas"],
	"chapter44b": ["lighter", "tape"],          # Sarnıç: karanlıkta çakmak (telefon yalnız fener olarak çıkar)
}


## Savaş bölümleri: el boş başlar (oyuncu çarktan seçerse ya da sahne verirse eşya çıkar). Sahibi (27 Kasım, fragman
## ön kaydı): top doldururken elde bant, tüfekçinin karşısında leblebi, merdiveni iterken bant "çok saçma". Bu
## bölümlerde Büro kumandası da kendiliğinden çıkmaz.
const EMPTY_HAND := ["chapter20", "chapter20o", "chapter26", "chapter26o", "chapter28o", "chapter29", "chapter29o",
	"chapter30", "chapter30o", "chapter36b", "chapter37o", "arena"]

const BolumBilgisi := preload("res://scripts/veri/bolum_bilgisi.gd")


## Bölümün eli: önce sahnenin kendi bilgisi (veri/bolum_bilgisi.gd "hold", "el_bos"), sonra yukarıdaki tablolar.
## sc: sahne adı ("chapter7"); sahne: açıksa kendisi (metası okunur)
static func bolum_eli(sc: String, sahne: Node = null) -> Array:
	var yedek: Array = CHAPTER_HOLD.get(sc, [])
	return BolumBilgisi.sahneden(sahne, "hold", yedek) if sahne != null else BolumBilgisi.yoldan(sc, "hold", yedek)


static func el_bos(sc: String, sahne: Node = null) -> bool:
	var yedek := sc in EMPTY_HAND
	return bool(BolumBilgisi.sahneden(sahne, "el_bos", yedek) if sahne != null else BolumBilgisi.yoldan(sc, "el_bos", yedek))


## Çanta arayüzünde eşyanın rengi.
const COLORS := {
	"phone": Color("2b2f3a"),
	"lighter": Color("d8342c"),
	"book": Color("2f5fa8"),
	"chickpeas": Color("e2b85a"),
	"powerbank": Color("1c1c1c"),
	"tape": Color("c98a3a"),
	"thermos": Color("b8322b"),
	"selfie": Color("8a8f99"),
	"cologne": Color("b9e3a8"),
	"cube": Color("f2c230"),
}


static func name_key(id: String) -> String:
	return "ITEM_" + id.to_upper()


## Eşyanın ekranda görünen adı. Telefonun adında pili de yazar ("Telefon (%14)"); bölüm pili akıttıysa (44b'de sıfırlanıyor)
## gerçek yüzdesi yazar: "Yüzde sıfır, artık tuğla" dedikten sonra çanta hâlâ "%14" diyordu.
static func gorunen_ad(id: String, n: Node) -> String:
	var ad := String(TranslationServer.translate(name_key(id)))
	return ad.replace("14", str(ceili(PhoneScreen.pil_yuzde(n)))) if id == "phone" else ad


static func comment_key(id: String) -> String:
	return "HIKMET_ITEM_" + id.to_upper()


## Eşyanın modelini kurar. Dönen düğümün kökeni eşyanın tabanıdır.
## G28: yeni karakter modelleri açıkken (GDeri.acik) Tripo modeli eski eşyanın kutusuna oturtulmuş olarak döner
## (EsyaModel); kök adı, kökeni, eksenleri ve boyu aynı, kökte "esya_tur" metası (katalog adı). Kapalıyken bugünkü yol.
static func build(id: String) -> Node3D:
	var g: Node3D = EsyaModel.esya(id) if EsyaModel.acik() else null
	if g == null:
		g = prosedurel(id)
	# Kişinin elinde: gövdesinden/sapından sarılanlar (Kavrama.TABLO) ve dolu gövdeli kutular (avuç tabanın altında)
	if TUTUS.has(id):
		g.set_meta("kavra", TUTUS[id])
	elif id in ["cube", "chickpeas"]:
		g.set_meta("dolu_taban", true)
	return g

const TUTUS := {"thermos": "termos", "cologne": "kolonya", "selfie": "cubuk"}


## Bugünkü (prosedürel) eşya. EsyaModel modelin oturacağı kutuyu bundan ölçer.
static func prosedurel(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Item_" + id
	match id:
		"phone":
			Props.box(n, Vector3(0.16, 0.02, 0.3), Vector3(0, 0.01, 0), Color("2b2f3a"))
			Props.box(n, Vector3(0.14, 0.004, 0.26), Vector3(0, 0.022, 0), Color("7fd3ff"), Vector3.ZERO, 1.2)
		"lighter":
			Props.box(n, Vector3(0.06, 0.16, 0.03), Vector3(0, 0.08, 0), Color("d8342c"))
			Props.box(n, Vector3(0.06, 0.03, 0.032), Vector3(0, 0.175, 0), Color("c9ccd1"))
		"book":
			Props.box(n, Vector3(0.3, 0.06, 0.4), Vector3(0, 0.03, 0), Color("2f5fa8"))
			Props.box(n, Vector3(0.28, 0.05, 0.02), Vector3(0.01, 0.03, 0.195), Color("f1ead8"))
			Props.box(n, Vector3(0.302, 0.062, 0.06), Vector3(0, 0.03, -0.1), Color("e8e3d3"))
		"chickpeas":
			# Leblebici kesesi: kahverengi kese kağıdı, ağzı dışa kıvrık, üstünde tepeleme leblebi; önüne mürekkeple
			# basılmış yazı (düz yüze). Eskisi sarı, basık bir toptu, kırmızı etiket eğri yüzün önünde havada duruyordu
			# ("limon" gibi; fragmanlarda her karede elde).
			var kraft := Color("c49a6c")
			Props.box(n, Vector3(0.15, 0.2, 0.09), Vector3(0, 0.1, 0), kraft)
			Props.box(n, Vector3(0.152, 0.012, 0.092), Vector3(0, 0.006, 0), kraft.darkened(0.12))           # dip katı
			for sx: float in [-1.0, 1.0]:
				Props.box(n, Vector3(0.004, 0.188, 0.05), Vector3(sx * 0.0755, 0.1, 0), kraft.darkened(0.1))   # yan körük
			Props.box(n, Vector3(0.158, 0.024, 0.098), Vector3(0, 0.206, 0), kraft.lightened(0.12))       # kıvrık ağız
			var rng := RandomNumberGenerator.new()
			rng.seed = 1453
			for k in 11:
				var gp := Vector3(rng.randf_range(-0.055, 0.055), 0.218 + rng.randf_range(0.0, 0.016) - absf(k - 5) * 0.001,
					rng.randf_range(-0.028, 0.028))
				Props.ball(n, 0.017, gp, Color("e3c27c").lerp(Color("c99a4e"), rng.randf()), Vector3(1.0, 0.88, 1.0), 6)
			var ink := Color("6e2a1c")
			Props.label(n, "LEBLEBİ", Vector3(0, 0.125, 0.0456), 15, ink, Vector3.ZERO, 0.12)
			Props.box(n, Vector3(0.1, 0.003, 0.001), Vector3(0, 0.1, 0.0455), ink)
			Props.label(n, "ÇORUM", Vector3(0, 0.083, 0.0456), 8, ink, Vector3.ZERO, 0.07)
		"powerbank":
			Props.box(n, Vector3(0.12, 0.04, 0.22), Vector3(0, 0.02, 0), Color("1c1c1c"))
			Props.box(n, Vector3(0.02, 0.005, 0.02), Vector3(0.03, 0.043, 0.08), Color("3dff6a"), Vector3.ZERO, 3.0)
		"tape":
			Props.ring(n, 0.07, 0.14, Vector3(0, 0.05, 0), Color("c98a3a"))
		"thermos":
			Props.cyl(n, 0.08, 0.4, Vector3(0, 0.2, 0), Color("b8322b"), Vector3.ZERO, 10)
			Props.cyl(n, 0.085, 0.08, Vector3(0, 0.44, 0), Color("9aa0a8"), Vector3.ZERO, 10)
		"selfie":
			Props.cyl(n, 0.015, 0.8, Vector3(0, 0.02, 0), Color("8a8f99"), Vector3(0, 0, 90), 6)
			Props.box(n, Vector3(0.05, 0.08, 0.1), Vector3(0.42, 0.03, 0), Color("2b2f3a"))
			# Ucundaki kutu Hikmet'in koli bandıyla tutturduğu eski bir kamera: objektif ve iki bant şeridi
			Props.cyl(n, 0.022, 0.03, Vector3(0.42, 0.04, -0.062), Color("1c1c1c"), Vector3(90, 0, 0), 12)
			Props.cyl(n, 0.016, 0.004, Vector3(0.42, 0.04, -0.078), Color("4a6a8a"), Vector3(90, 0, 0), 12, -1.0, 0.5)
			for bz in [-0.03, 0.03]:
				Props.box(n, Vector3(0.056, 0.086, 0.014), Vector3(0.42, 0.03, bz), Color("c98a3a"))
			Props.cyl(n, 0.025, 0.12, Vector3(-0.42, 0.02, 0), Color("1c1c1c"), Vector3(0, 0, 90), 6)
		"cologne":
			Props.cyl(n, 0.07, 0.26, Vector3(0, 0.13, 0), Color(0.72, 0.9, 0.66, 0.75), Vector3.ZERO, 8)
			Props.cyl(n, 0.03, 0.06, Vector3(0, 0.29, 0), Color("e3c35a"), Vector3.ZERO, 8)
			Props.box(n, Vector3(0.09, 0.08, 0.005), Vector3(0, 0.13, 0.07), Color("f7f2d8"))
		"cube":
			var faces := [Color("f2c230"), Color("2e7d32"), Color("c62828"), Color("1565c0"), Color("ffffff"), Color("ef6c00")]
			var rng := RandomNumberGenerator.new()
			rng.seed = 1453
			for x in 3:
				for y in 3:
					for z in 3:
						var c: Color = faces[rng.randi_range(0, 5)]
						Props.box(n, Vector3(0.058, 0.058, 0.058), Vector3((x - 1) * 0.062, 0.062 + y * 0.062, (z - 1) * 0.062), c)
		# Cep eşyaları. Kâğıtlar dik durur (yüzü +Z): elde tutulunca okunur
		"spare_fez":
			Props.cyl(n, 0.11, 0.14, Vector3(0, 0.07, 0), Color("b3262d"), Vector3.ZERO, 10, 0.085)
			Props.cyl(n, 0.014, 0.012, Vector3(0, 0.146, 0), Color("1a1a1a"), Vector3.ZERO, 6)
			Props.cyl(n, 0.006, 0.1, Vector3(0.05, 0.115, 0.0), Color("1a1a1a"), Vector3(0, 0, -40), 4)
		"guest_pass":
			# Theodoros'un tek mühürlü izni: parşömen, üç satır Rumca, sağ altta kırmızı balmumu mühür
			Props.box(n, Vector3(0.15, 0.1, 0.004), Vector3(0, 0.05, 0), Color("ead9b0"))
			for k in 3:
				Props.box(n, Vector3(0.1 - k * 0.02, 0.006, 0.001), Vector3(-0.015 - k * 0.01, 0.08 - k * 0.018, 0.0025), Color("5a4a3a"))
			Props.cyl(n, 0.017, 0.006, Vector3(0.045, 0.025, 0.004), Color("a8182a"), Vector3(90, 0, 0), 12)
		"tezkire":
			# Sultan'ın tezkiresi: uzun kâğıt, başında altın tuğra (iki ilmek, üç dikey çizgi), altında satırlar ve mühür
			Props.box(n, Vector3(0.11, 0.19, 0.004), Vector3(0, 0.095, 0), Color("f2e8d0"))
			var gold := Color("c8a040")
			Props.ring(n, 0.011, 0.019, Vector3(-0.022, 0.155, 0.003), gold, Vector3(90, 0, 0))
			Props.ring(n, 0.007, 0.013, Vector3(-0.022, 0.155, 0.003), gold, Vector3(90, 0, 0))
			for k in 3:
				Props.box(n, Vector3(0.003, 0.04, 0.001), Vector3(0.0 + k * 0.009, 0.165, 0.003), gold)
			Props.box(n, Vector3(0.05, 0.003, 0.001), Vector3(0.012, 0.142, 0.003), gold)
			for k in 4:
				Props.box(n, Vector3(0.08, 0.004, 0.001), Vector3(0, 0.11 - k * 0.016, 0.003), Color("3a3028"))
			Props.cyl(n, 0.013, 0.005, Vector3(0.03, 0.03, 0.004), Color("8a1a20"), Vector3(90, 0, 0), 12)
	return n


## Eşyanın etkileşim kutusunun boyutu.
static func hit_size(id: String) -> Vector3:
	match id:
		"selfie":
			return Vector3(0.95, 0.25, 0.3)
		"thermos":
			return Vector3(0.3, 0.55, 0.3)
		"book":
			return Vector3(0.4, 0.2, 0.5)
		_:
			return Vector3(0.35, 0.35, 0.35)


## Açık lise tarih kitabı (Bölüm 12 ve fragman: Fatih'in sorusunda Tolga kitabı karıştırır). Sırt yerel Z ekseninde,
## sayfalar +Y'ye bakar. "Flip" düğümü sırt çevresinde döndürülünce bir sayfa soldan sağa çevrilir (flip_pages).
## renk "kirmizi": açık kırmızı meşin kitap modeli (İskendernâme, 17e); model yoksa ya da kapalıysa eski kitap.
## Modelde Flip sayfası yok (flip_pages sessizce geçer): düz bir kâğıt kutusu eğri sayfaların üstünde ayrı görünürdü.
static func open_book(renk := "") -> Node3D:
	if renk == "kirmizi" and EsyaModel.acik() and EsyaModel.var_mi("esya_acik_kitap_kirmizi"):
		# Modelde açık sayfaların eni Z (en uzun), boy X, yükseklik Y: eşyada en X'e, boy Z'ye (eski açık kitap gibi)
		var m := EsyaModel.kur("esya_acik_kitap_kirmizi", AABB(Vector3(-0.2, -0.005, -0.135), Vector3(0.4, 0.06, 0.27)),
			{"e": [Vector3(0, 0, 1), Vector3(0, 1, 0)], "k": Vector3(1, 0, 1)})
		m.name = "OpenBookRed"
		return m
	var n := Node3D.new()
	var cover := Color("2f5fa8") if not EsyaModel.acik() else EsyaModel.KITAP_KAPAK      # G28: kapak kapalı kitap modeliyle aynı renk
	for sx: float in [-1.0, 1.0]:
		Props.box(n, Vector3(0.2, 0.008, 0.27), Vector3(sx * 0.1, 0.0, 0), cover, Vector3(0, 0, sx * -4.0))
		Props.box(n, Vector3(0.19, 0.022, 0.26), Vector3(sx * 0.097, 0.014, 0), Color("f1ead8"), Vector3(0, 0, sx * -4.0))
		# Satırlar ve bir resim (fetih gravürü) sayfada
		for k in 9:
			Props.box(n, Vector3(0.14 - (k % 3) * 0.02, 0.001, 0.006), Vector3(sx * 0.1, 0.027, -0.1 + k * 0.022), Color("5a5048"))
	Props.box(n, Vector3(0.07, 0.001, 0.06), Vector3(0.1, 0.028, 0.085), Color("8a6a4a"))
	Props.box(n, Vector3(0.012, 0.03, 0.27), Vector3(0, 0.0, 0), cover.darkened(0.3))
	var flip := Node3D.new()
	flip.name = "Flip"
	n.add_child(flip)
	flip.position = Vector3(0, 0.03, 0)
	Props.box(flip, Vector3(0.185, 0.003, 0.255), Vector3(-0.094, 0, 0), Color("f7f1e2"))
	# G38: açık tarih kitabı modeli (sayfa sağı model -Z, üstü -X, yüzü +Y; Player.show_prop "book" ile aynı); çevrilen yaprak kalır
	EsyaModel.k38(n, "esya_acik_tarih_kitabi", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 0, 1), "keep": ["Flip"]})
	Props.strip_outlines(n)
	return n


## Kitabın sayfalarını hızla çevirir (count sayfa, her biri dur saniye): Flip sayfası soldan sağa döner.
static func flip_pages(book: Node3D, count: int, dur := 0.32, rustle := false) -> void:
	var flip := book.get_node_or_null("Flip") as Node3D
	if flip == null:
		return
	var tw := book.create_tween()
	for k in count:
		tw.tween_callback(func(): flip.rotation.z = 0.0)
		if rustle:      # her sayfada kısa bir hışırtı (tek gazete sesiyle dokuz sayfa çevriliyordu)
			tw.tween_callback(Audio.sfx.bind("newspaper", -18.0, 1.5 + 0.08 * (k % 3)))
		tw.tween_property(flip, "rotation:z", -PI, dur).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(0.12 if k % 3 != 2 else 0.45)


## Büro'nun tespit makinesi (Z-0): anlık baskılı, krem gövde, siyah deri kuşak, objektif, flaş penceresi, kırmızı
## deklanşör, altta baskı yuvası. Objektif -Z'ye bakar, vizör arkada; gerçek boyda (16 x 10 x 8,5 cm).
## Nihat Büro'da verir (Bölüm 17 önsözü), tespit karelerinde elde durur (Player.camera_hold).
static func bureau_camera() -> Node3D:
	var n := Node3D.new()
	n.name = "BureauCamera"
	Props.box(n, Vector3(0.16, 0.105, 0.085), Vector3.ZERO, Color("e9dfc6"))
	Props.box(n, Vector3(0.162, 0.046, 0.087), Vector3(0, -0.014, 0), Color("2a2622"))
	Props.box(n, Vector3(0.15, 0.012, 0.075), Vector3(0, 0.058, 0.002), Color("cfc5ad"))
	# Vizör (üstte, arkaya açılır) ve gözlük camı
	Props.box(n, Vector3(0.036, 0.026, 0.032), Vector3(-0.045, 0.072, 0.03), Color("2a2622"))
	Props.box(n, Vector3(0.024, 0.015, 0.004), Vector3(-0.045, 0.073, 0.047), Color("6f9fc4"), Vector3.ZERO, 0.4)
	# Objektif: siyah halka, mavi cam, cam üstünde parlama
	Props.cyl(n, 0.034, 0.03, Vector3(0.012, -0.008, -0.055), Color("1c1c1c"), Vector3(90, 0, 0), 18)
	Props.cyl(n, 0.025, 0.006, Vector3(0.012, -0.008, -0.071), Color("3d5a78"), Vector3(90, 0, 0), 18, -1.0, 0.6)
	Props.cyl(n, 0.009, 0.002, Vector3(0.004, 0.0, -0.0745), Color("dcecff"), Vector3(90, 0, 0), 10, -1.0, 1.4)
	# Flaş penceresi (önde, üst köşe)
	var flash := Props.box(n, Vector3(0.05, 0.022, 0.006), Vector3(-0.042, 0.03, -0.0445), Color("f4f1ea"), Vector3.ZERO, 0.25)
	flash.name = "Flash"
	# Deklanşör (üstte sağ)
	Props.cyl(n, 0.009, 0.01, Vector3(0.055, 0.068, -0.015), Color("c8262e"), Vector3.ZERO, 10)
	# Baskı yuvası (önde altta) ve yazılar
	Props.box(n, Vector3(0.11, 0.005, 0.004), Vector3(0, -0.048, -0.0445), Color("111111"))
	Props.label(n, "Z-0", Vector3(0.05, 0.031, -0.0436), 28, Color("8a2b22"), Vector3(0, 180, 0), 0.03)
	Props.label(n, "ZAMAN BÜROSU", Vector3(0.0, -0.016, -0.0436), 18, Color("e9dfc6"), Vector3(0, 180, 0), 0.075)
	Props.label(n, "Z-0 · TESPİT", Vector3(0.02, 0.031, 0.0436), 18, Color("6a5230"), Vector3.ZERO, 0.06)
	EsyaModel.buro_makinesi(n)        # G28: yeni modeller açıkken Tripo modeli (Flash, yazılar, eksenler aynı)
	n.set_meta("dolu_taban", true)    # elde: avuç altından tutar (GDeri._kavrama)
	return n


## Makineden çıkan baskı: beyaz çerçeveli kare, ortası koyu (henüz banyo olmamış film).
static func camera_print() -> Node3D:
	var n := Node3D.new()
	n.name = "CameraPrint"
	Props.box(n, Vector3(0.088, 0.002, 0.106), Vector3.ZERO, Color("f4f1ea"))
	Props.box(n, Vector3(0.076, 0.0025, 0.076), Vector3(0, 0, -0.008), Color("3a3530"))
	EsyaModel.k38_el(n, "fotograf")
	return n



# ---------------------------------------------------------------- iş aletleri (yayma P0)
# Kimse işini havaya yapmasın: iş pozundaki (Rig.activity) figürün elinde gerçek alet. Modelin kökü avucun ortası
# (tutuş noktası); yerel +Z sapın elden işe doğru gittiği yön; vuran ağız -Y'de. İkinci el noktası (iki elle tutulan
# kürek, süpürge, kazma, tokmak) "grip2" meta'sında (aletin yerelinde).

## Aletin varsayılan işi (Rig.activity) ve tutuş biçimi: "fix" önkolla birlikte döner (çekiç, balta, kazma), "aim" sapı
## her karede kişinin önündeki iş noktasına bakar (kepçe kazana), "fwd" ileri ve biraz aşağı (fırça, testere), "hang"
## dik asılı (kova), "two" iki elle: alet kişinin önünde bir iş çizgisinde devinir (kürek bastırır-kaldırır-savurur,
## süpürge iki yana gider, top tokmağı namluya iner çıkar), iki el (Rig.reach) her karede sapın üstünde.
const TOOLS := {
	"hammer": ["hammer", "fix"], "mallet": ["hammer", "fix"], "axe": ["chop", "fix"], "cleaver": ["chop", "fix"],
	"knife": ["chop", "fix"], "pickaxe": ["chop", "fix"], "shovel": ["dig", "two"], "broom": ["sweep", "two"],
	"ladle": ["stir", "aim"], "paddle": ["stir", "aim"], "brush": ["paint", "fwd"], "saw": ["saw", "fwd"],
	"bucket": ["", "hang"], "rammer": ["", "two"], "chisel": ["hammer", "fix"], "powder_ladle": ["", "two"],
	"handspike": ["", "two"],
}
## Önkolun uzantısında tutulan "fix" aletleri (öbürleri önkola dik)
const TOOL_ALONG := ["axe", "cleaver", "knife", "pickaxe"]
## "aim" aletlerinin varsayılan iş noktası (kişinin yerelinde, ölçeksiz): kazanın içi. "two" aletlerinde iş noktası
## (kürek: palanın yere girdiği yer; tokmak: namlu ağzı).
const TOOL_AIM := {"ladle": Vector3(0.05, 0.78, 0.8), "paddle": Vector3(0.05, 0.7, 0.8), "shovel": Vector3(0.08, 0.0, 0.95),
	"broom": Vector3(0.1, 0.02, 0.85), "rammer": Vector3(0.0, 1.1, 2.0), "powder_ladle": Vector3(0.0, 1.1, 2.0),
	"handspike": Vector3(0.0, 0.3, 1.2)}


## Alet modeli (düşük poligon, dış çizgili). Kök: avucun ortası (iki elli aletlerde üst elin yeri); +Z sap yönü, -Y
## vuran ağız; "len" meta'sı: kökten iş ucuna uzunluk. Örnek: var m := Items.tool_model("pickaxe"). Türler: TOOLS.
static func tool_model(kind: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Tool_" + kind
	var wood := Color("7a5634")
	var iron := Color("5a5c62")
	var steel := Color("b8bec8")
	var ln := 0.4
	match kind:
		"hammer", "chisel":
			Props.cyl(n, 0.017, 0.36, Vector3(0, 0, 0.12), wood, Vector3(90, 0, 0), 6)
			Props.box(n, Vector3(0.055, 0.15, 0.055), Vector3(0, -0.01, 0.31), iron)
			Props.box(n, Vector3(0.06, 0.03, 0.06), Vector3(0, -0.085, 0.31), steel)
			ln = 0.34
		"mallet":
			Props.cyl(n, 0.02, 0.4, Vector3(0, 0, 0.14), wood, Vector3(90, 0, 0), 6)
			Props.cyl(n, 0.065, 0.2, Vector3(0, -0.01, 0.36), Color("9a7448"), Vector3.ZERO, 8)
		"axe":
			Props.cyl(n, 0.02, 0.62, Vector3(0, 0, 0.24), wood, Vector3(90, 0, 0), 6)
			Props.box(n, Vector3(0.025, 0.1, 0.07), Vector3(0, 0.0, 0.5), iron)
			Props.prism(n, Vector3(0.02, 0.1, 0.13), Vector3(0, -0.1, 0.5), steel, Vector3(180, 0, 0))
			ln = 0.55
		"cleaver":
			Props.cyl(n, 0.018, 0.13, Vector3(0, 0, 0.02), Color("3a2a1e"), Vector3(90, 0, 0), 6)
			Props.box(n, Vector3(0.008, 0.12, 0.2), Vector3(0, -0.045, 0.18), steel)
			ln = 0.28
		"knife":
			Props.cyl(n, 0.015, 0.11, Vector3(0, 0, 0.01), Color("3a2a1e"), Vector3(90, 0, 0), 6)
			Props.box(n, Vector3(0.006, 0.032, 0.17), Vector3(0, -0.006, 0.15), steel)
			ln = 0.24
		"pickaxe":
			Props.cyl(n, 0.02, 0.74, Vector3(0, 0, 0.28), wood, Vector3(90, 0, 0), 6)
			Props.cyl(n, 0.035, 0.2, Vector3(0, -0.1, 0.64), iron, Vector3(180, 0, 0), 5, 0.004)
			Props.cyl(n, 0.032, 0.17, Vector3(0, 0.085, 0.64), iron, Vector3.ZERO, 5, 0.012)
			Props.box(n, Vector3(0.06, 0.06, 0.06), Vector3(0, 0, 0.64), iron)
			ln = 0.64
		"shovel":
			Props.cyl(n, 0.02, 0.92, Vector3(0, 0, 0.42), wood, Vector3(90, 0, 0), 6)
			Props.box(n, Vector3(0.12, 0.035, 0.035), Vector3(0, 0, -0.04), wood)
			Props.box(n, Vector3(0.22, 0.012, 0.26), Vector3(0, -0.01, 0.98), iron, Vector3(-10, 0, 0))
			n.set_meta("grip2", Vector3(0, 0, 0.42))
			ln = 1.05
		"broom":
			Props.cyl(n, 0.018, 1.0, Vector3(0, 0, 0.46), wood, Vector3(90, 0, 0), 6)
			Props.cyl(n, 0.045, 0.3, Vector3(0, 0, 1.08), Color("c8a860"), Vector3(90, 0, 0), 7, 0.11)
			Props.cyl(n, 0.05, 0.04, Vector3(0, 0, 0.94), Color("8a6a3a"), Vector3(90, 0, 0), 7)
			n.set_meta("grip2", Vector3(0, 0, 0.42))
			ln = 1.2
		"ladle", "paddle":
			ln = 0.62 if kind == "ladle" else 0.75
			Props.cyl(n, 0.013, ln, Vector3(0, 0, ln * 0.5 - 0.06), Color("8a6a40") if kind == "paddle" else iron, Vector3(90, 0, 0), 5)
			if kind == "ladle":
				Props.ball(n, 0.065, Vector3(0, -0.02, ln - 0.04), Color("6a6c72"), Vector3(1, 0.6, 1), 8)
			else:
				Props.box(n, Vector3(0.09, 0.014, 0.2), Vector3(0, 0, ln - 0.02), Color("9a7448"))
		"brush":
			Props.cyl(n, 0.013, 0.2, Vector3(0, 0, 0.04), wood, Vector3(90, 0, 0), 5)
			Props.box(n, Vector3(0.05, 0.022, 0.03), Vector3(0, 0, 0.15), Color("b8b0a0"))
			Props.box(n, Vector3(0.048, 0.018, 0.06), Vector3(0, 0, 0.19), Color("3a3028"))
			ln = 0.22
		"saw":
			Props.box(n, Vector3(0.04, 0.1, 0.09), Vector3(0, -0.02, 0.0), wood)
			Props.box(n, Vector3(0.006, 0.1, 0.58), Vector3(0, -0.04, 0.33), steel)
			Props.box(n, Vector3(0.007, 0.02, 0.58), Vector3(0, -0.095, 0.33), Color("8a8e96"))
			ln = 0.62
		"bucket":
			Props.cyl(n, 0.006, 0.26, Vector3(0, -0.04, 0), iron, Vector3(0, 0, 90), 4)
			Props.cyl(n, 0.12, 0.24, Vector3(0, -0.2, 0), Color("7a5634"), Vector3.ZERO, 9, 0.135)
			Props.cyl(n, 0.127, 0.025, Vector3(0, -0.12, 0), iron, Vector3.ZERO, 9)
			Props.cyl(n, 0.12, 0.025, Vector3(0, -0.28, 0), iron, Vector3.ZERO, 9)
			ln = 0.3
		"rammer":
			Props.cyl(n, 0.022, 1.9, Vector3(0, 0, 0.9), wood, Vector3(90, 0, 0), 6)
			Props.cyl(n, 0.075, 0.18, Vector3(0, 0, 1.85), Color("8a6440"), Vector3(90, 0, 0), 9)
			n.set_meta("grip2", Vector3(0, 0, 0.45))
			ln = 1.94
		"powder_ladle":
			# Barut kepçesi: uzun sap, ucunda yarım silindir bakır kepçe (namluya barut sürer)
			Props.cyl(n, 0.02, 1.8, Vector3(0, 0, 0.85), wood, Vector3(90, 0, 0), 6)
			Props.cyl(n, 0.07, 0.34, Vector3(0, -0.02, 1.82), Color("b87333"), Vector3(90, 0, 0), 8)
			Props.box(n, Vector3(0.15, 0.08, 0.34), Vector3(0, 0.05, 1.82), Color("6a3a20"))
			n.set_meta("grip2", Vector3(0, 0, 0.45))
			ln = 1.99
		"handspike":
			# Manivela (topun kuyruğunu çevirir): kalın, ucu demir kaplı kısa sırık
			Props.cyl(n, 0.03, 1.2, Vector3(0, 0, 0.56), wood, Vector3(90, 0, 0), 6, 0.022)
			Props.cyl(n, 0.034, 0.16, Vector3(0, 0, 1.1), iron, Vector3(90, 0, 0), 6)
			n.set_meta("grip2", Vector3(0, 0, 0.35))
			ln = 1.18
		_:
			Props.cyl(n, 0.018, 0.4, Vector3(0, 0, 0.14), wood, Vector3(90, 0, 0), 6)
	n.set_meta("len", ln)
	n.set_meta("tool_kind", kind)
	_alet_modeli(n, kind)
	return n


## G38 (KUTU YASAĞI): alet ilkel silindir ve kutulardan değil gerçek modelden (Kavrama.ARAC, ARAC38; kova katalogdan). Eskiden
## model yalnız GDeri giyen kişinin tek elle tuttuğu alete takılıyordu: iki elli alet (kürek, süpürge, tokmak) ve tezgâhtaki
## alet ilkeldi. GDERI_ESYA380=1: eskisi
static func _alet_modeli(n: Node3D, kind: String) -> void:
	if not EsyaModel.acik() or not EsyaModel.K38:
		return
	if kind == "bucket":
		# Kulp avuçta (y 0), gövde altında asılı
		EsyaModel.k38_el(n, "kova")          # katalogdaki kovanın ipi yana düşmüş (yerde duran kova); elde asılı kova kodla yapıldı
		return
	if kind in ["shovel", "handspike"]:
		# Dönemin aleti kodla: çelik ağızlı kürek ve demir D tutamaklı manivela bugünün bahçe aletiydi
		for c in n.get_children():
			c.free()
		var ln := float(n.get_meta("len", 1.05))
		var tk: GDScript = load("res://scripts/level/tahta_kurek.gd")
		var m: Node3D = tk.elde(n, ln) if kind == "shovel" else tk.manivela(n, ln)
		n.set_meta("gderi_silah", [m, []])      # Kavrama ikinci bir model takmasın
		return
	EsyaModel.Kavrama.model_tak(n, "arac")


## Kişinin (Person, Soldier: Rig'i olan) eline alet verir; döner: alet düğümü. Person/Soldier.give_tool bunu çağırır
## (etkinlik değişince alet kalkar). Tek elli aletler dirseğe bağlanır (avuçta); "two" aletleri kişinin çocuğudur, her
## karede iş çizgisinde devinir ve iki el sapa uzanır.
## opts: "hand" ("r"/"l"), "aim" (iş noktası, kişinin yerelinde; "aim_world": true ise dünya), "mode", "scale",
## "ram" (tokmak: namluya girip çıkar), "phase" (0..1 faz; verilmezse rastgele: yan yana iki işçi aynı anda inmez).
static func attach_tool(who: Node3D, kind: String, opts := {}) -> Node3D:
	var rg := Handover.rig_of(who)
	if rg == null:
		return null
	var left: bool = str(opts.get("hand", "r")) == "l"
	var el: Node3D = rg.elbow_l if left else rg.elbow_r
	if el == null:
		return null
	var t := tool_model(kind)
	var spec: Array = TOOLS.get(kind, ["", "fix"])
	var mode: String = opts.get("mode", spec[1])
	t.set_meta("tool_kind", kind)
	t.set_meta("tool_mode", mode)
	t.set_meta("tool_left", left)
	t.set_meta("tool_ph0", float(opts.get("phase", randf())))
	t.set_meta("tool_ram", bool(opts.get("ram", false)))
	if opts.get("frozen", false):
		t.set_meta("tool_frozen", true)          # donuk (Crowd pişirme): faz zamanla ilerlemez
	if opts.has("aim") or TOOL_AIM.has(kind):
		t.set_meta("tool_aim", opts.get("aim", TOOL_AIM.get(kind, Vector3(0, 0.5, 1.0))))
		if opts.get("aim_world", false):
			t.set_meta("tool_aim_world", true)     # aim dünya noktası (top namlusu, kazan): kişi dönse de oraya bakar
	if mode == "two":
		who.add_child(t)
		t.scale = Vector3.ONE * float(opts.get("scale", 1.0))
		_tool_pose(who, t)
	else:
		el.add_child(t)
		var hp: Vector3 = el.get_meta("hand", Vector3(0, -0.27, 0.01))
		t.position = hp + Vector3(0, -0.005, 0.015)
		if kind in TOOL_ALONG:
			# Doğrama aletleri önkolun uzantısında, ağız aşağıda (önkol yatayken bıçak tahtaya / kütüğe iner); çekiç
			# türleri önkola dik (kol inerken baş vurur)
			t.basis = Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3(0, -1, 0))
		if opts.has("sap_aci"):
			# W20 FX-E (3. tur, #3c): sapın önkola dikten sapması (rad). Sap önkolun uzantısındayken yumruk 87-88° kırık
			# duruyordu (20 hamal-2 baltası); gerçek yumrukta sap önkola dike yakındır
			# sap_don: aletin sapı çevresinde dönüşü (kol dışa açıkken tokmağın yüzü kazığa düz insin)
			t.basis = Basis(Vector3.RIGHT, float(opts["sap_aci"])) * Basis(Vector3.BACK, float(opts.get("sap_don", 0.0)))
			t.set_meta("sap", [float(opts["sap_aci"]), float(opts.get("sap_don", 0.0))])
		t.scale = Vector3.ONE * float(opts.get("scale", 1.0))
	if mode != "fix":
		_tool_loop(who, t)
	return t


## Aletin her kare güncellenmesi. Kişinin kendi pozundan SONRA çalışır (Tween'ler düğümlerin _process'inden sonra
## işler; Stage.grip_hold gibi); rig'i kilitlemez (iş sürer, bacaklar ve gövde işin devinimini yapar).
static func _tool_loop(who: Node3D, t: Node3D) -> void:
	var tw := who.create_tween().set_loops()
	tw.tween_method(func(_k: float) -> void:
		if not is_instance_valid(t) or not is_instance_valid(who):
			tw.kill()
			return
		if t.is_visible_in_tree():
			_tool_pose(who, t), 0.0, 1.0, 1.0)
	t.set_meta("tool_tw", tw)


## "two" aletinin iş çizgisi (kişinin yerelinde, ölçeksiz): [üst el noktası, iş ucu]. ph: 0..1 iş evresi.
static func _tool_line(kind: String, ph: float, aim: Vector3, ram: bool) -> Array:
	match kind:
		"shovel":
			# bastır (pala yere), kaldır (toprakla), yana savur, geri
			var push := smoothstep(0.0, 0.3, ph) * (1.0 - smoothstep(0.42, 0.62, ph))
			var lift := smoothstep(0.42, 0.62, ph) * (1.0 - smoothstep(0.86, 1.0, ph))
			var toss := smoothstep(0.66, 0.8, ph) * (1.0 - smoothstep(0.86, 1.0, ph))
			var top := Vector3(0.0, 1.04 - push * 0.08 + toss * 0.08, 0.3 - push * 0.05)
			var tip := aim + Vector3(0, 0.12 - push * 0.14, -0.05) + Vector3(0, 0.42, -0.15) * lift + Vector3(0.45, 0.2, -0.1) * toss
			return [top, tip]
		"broom":
			var sw := sin(ph * TAU)
			return [Vector3(0.0 + sw * 0.05, 1.0, 0.26), aim + Vector3(sw * 0.38, 0, cos(ph * TAU) * 0.06)]
		"rammer", "powder_ladle":
			var r := surus_yol(ph) if ram else 0.0
			var top := Vector3(0.06, 1.1, 0.42)
			var d := (aim - top).normalized()
			return [top + d * r * 0.45, aim + d * r * 0.45]
		_:
			return [Vector3(0.06, 1.05, 0.42), aim]


## Namluya sürüş (tokmak, barut kepçesi): 0 çekili, 1 dipte. Hafif gerilir, gövdesiyle yüklenir, dipte tutar, geri çeker
static func surus_yol(ph: float) -> float:
	return -0.10 * smoothstep(0.0, 0.18, ph) * (1.0 - smoothstep(0.18, 0.30, ph)) + smoothstep(0.20, 0.44, ph) * (1.0 - smoothstep(0.60, 0.98, ph))


const SURUS_EGIM := 0.46             # rad: yüklenince belden eğilme (Rig.bel_egim)
const SURUS_COK := 0.10              # m: kalçanın alçalması
const SURUS_UZAK := 2.9              # m: ağza bundan uzaktayken (yolda) sürmez

## Sürerken gövde de çalışır: eskiden alet kollarla gidip geliyor, kişi kazık gibi dik duruyordu. Yürürken ve iş bitince
## doğrulur. Döner: sürüş evresi (0..1)
static func _surus(who: Node3D, t: Node3D, aim: Vector3, is_: bool, tempo: float) -> float:
	var rg := Handover.rig_of(who)
	var now := GameState.play_time
	var dt := clampf(now - float(t.get_meta("surus_t", now)), 0.0, 0.1)
	var yer: Vector3 = t.get_meta("surus_yer", who.global_position)
	t.set_meta("surus_t", now)
	t.set_meta("surus_yer", who.global_position)
	var ph: float = t.get_meta("surus_ph", 0.0)
	if dt <= 0.0 or rg == null:
		return ph
	var yuruyor := Vector2(who.global_position.x - yer.x, who.global_position.z - yer.z).length() / dt > 0.35
	is_ = is_ and not yuruyor and Vector2(aim.x, aim.z).length() < SURUS_UZAK
	if is_ or ph > 0.0:                                   # yarıda kalan sürüş çabuk toplanır
		ph += dt * tempo * (1.0 if is_ else 2.5)
		if ph >= 1.0:
			ph = fmod(ph, 1.0) if is_ else 0.0
		t.set_meta("surus_ph", ph)
	var e: float = t.get_meta("surus_e", 0.0)
	var h := (0.10 + surus_yol(ph) * (SURUS_EGIM - 0.10)) if is_ else 0.0
	if h != 0.0 or e != 0.0:                              # başkasının verdiği eğime (yerden eşya alma) işi yokken dokunmaz
		if not t.has_meta("surus_bag"):
			t.set_meta("surus_bag", true)
			t.tree_exiting.connect(func() -> void:       # alet elden alınırsa eğik kalmasın
				if is_instance_valid(rg) and float(t.get_meta("surus_e", 0.0)) != 0.0:
					rg.bel_egim = 0.0
					rg.bel_cok = 0.0)
		e = lerpf(e, h, 1.0 - exp(-14.0 * dt))
		if absf(e) < 0.004 and h == 0.0:
			e = 0.0
		t.set_meta("surus_e", e)
		rg.bel_egim = e
		rg.bel_cok = maxf(e, 0.0) / SURUS_EGIM * SURUS_COK
	return ph


static func _tool_pose(who: Node3D, t: Node3D) -> void:
	var mode: String = t.get_meta("tool_mode", "fix")
	if mode == "fix":
		return
	var wb := who.global_transform.basis.orthonormalized()
	var sc := t.global_transform.basis.get_scale()
	var z: Vector3
	if mode == "two":
		var kind: String = t.get_meta("tool_kind", "")
		var tempo := {"shovel": 0.45, "broom": 0.43, "rammer": 0.3}.get(kind, 0.4) as float
		var now := 0.0 if t.has_meta("tool_frozen") else GameState.play_time      # duraklatmada akmaz
		var ph := fmod(now * tempo + float(t.get_meta("tool_ph0", 0.0)), 1.0)
		var aim: Vector3 = t.get_meta("tool_aim", Vector3(0, 0.3, 1.0))
		if t.has_meta("tool_aim_world"):
			aim = who.to_local(aim)
		var surer: bool = kind in ["rammer", "powder_ladle"] and not t.has_meta("tool_frozen")
		if surer:      # dünya noktası verilmişse alet namlunun ağzındadır: sürer. Dik taşırken (yerel nokta) sürmez
			ph = _surus(who, t, aim, t.has_meta("tool_aim_world") or t.get_meta("tool_ram", false), float(t.get_meta("surus_tempo", tempo)))
		var line := _tool_line(kind, ph, aim, surer)
		var ucu: Vector3 = line[0]
		ucu.z = maxf(ucu.z, float(t.get_meta("tool_on_z", 0.0)))      # öne eğilenin karnı sapın ucunu ve elleri yutmasın (GDeri._iki_el_on ölçer)
		var a := who.to_global(ucu)
		var b := who.to_global(line[1])
		z = b - a
		if z.length() < 0.05:
			return
		z = z.normalized()
		var x := Vector3.UP.cross(z)
		x = x.normalized() if x.length() > 0.05 else wb.x
		t.global_transform = Transform3D(Basis(x, z.cross(x).normalized(), z).scaled(sc), a)
		_two_hands(who, t)
		return
	if mode == "aim":
		var aim: Vector3 = t.get_meta("tool_aim", Vector3(0, 0.5, 1))
		var target := aim if t.has_meta("tool_aim_world") else who.global_transform * aim
		z = target - t.global_position
	elif mode == "fwd":
		z = wb.z * 1.0 + Vector3.DOWN * 0.3
	else:
		# hang: dik asılı, kişiyle aynı yöne bakar
		t.global_basis = wb.scaled(sc)
		return
	if z.length() < 0.01:
		return
	z = z.normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.05 else wb.x
	var y := z.cross(x).normalized()
	t.global_basis = Basis(x, y, z).scaled(sc)


## İki el sapta: üst el (sağ; "hand": "l" ise sol) kökte, öbür el sapın omza en yakın noktasında (grip2 ile sap boyu
## arasında kayar). Kollar çaprazlanmaz; dirsekler aşağı-dışa.
static func _two_hands(who: Node3D, t: Node3D) -> void:
	var rg := Handover.rig_of(who)
	if rg == null or rg.arm_l == null or rg.arm_r == null:
		return
	var left: bool = t.get_meta("tool_left", false)
	var top_arm: Node3D = rg.arm_l if left else rg.arm_r
	var top_el: Node3D = rg.elbow_l if left else rg.elbow_r
	var low_arm: Node3D = rg.arm_r if left else rg.arm_l
	var low_el: Node3D = rg.elbow_r if left else rg.elbow_l
	var miss := 0.0
	for pr: Array in [[top_arm, top_el, t.global_position], [low_arm, low_el, _grip2_point(t, low_arm.global_position)]]:
		var arm: Node3D = pr[0]
		var out := arm.global_position - who.global_position
		out.y = 0.0
		miss = maxf(miss, Rig.reach(arm, pr[1], pr[2], Vector3.DOWN + (out.normalized() * 0.6 if out.length() > 0.01 else Vector3.ZERO)))
	t.set_meta("tool_miss", miss)


## İkinci elin sapta tuttuğu nokta: sap ekseninin omza en yakın noktası, grip2 ile sap boyunun yarısı arasında.
static func _grip2_point(t: Node3D, shoulder: Vector3) -> Vector3:
	var g2: Vector3 = t.get_meta("grip2", Vector3(0, 0, 0.4))
	var a := t.global_position
	var u := t.global_basis.z
	var sc := u.length()
	u = u.normalized()
	var s := clampf((shoulder - a).dot(u), 0.12 * sc, g2.z * sc * 1.5)
	return a + u * s
