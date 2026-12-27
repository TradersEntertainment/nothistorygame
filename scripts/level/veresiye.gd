extends Node3D
## DEFTERE YAZAN KİŞİ: masada kapalı duran defter ve kalem. Kişi sağ eliyle kapağı kaldırır, kalemi alır, satır satır yazar; sol eli
## sayfayı tutar, gözü kâğıttadır, arada karşısındakine bakar. Veresiye, kayıt, tutanak, muhasebe yazan herkes için.
## Kurulum: Defter.kur(host, yer, kisi, {"yazi": "KAYIT", "yon": PI * 0.5})   yer: masa yüzeyinde sırtın ortası; yerel +x kişiye bakar
##   Defter.kur(masa, yer, null, {"kilik": {"coat": Color("3a4a5a")}, "masa": 0.98})   kişisini de kurar, durmadan yazar (kâtip, memur)
##   ac()  kapak açılır, kalem ele gelir    yaz()  satırlar dolar    birak()  satır bitince kalem iner, el çekilir    mesgul()
## Ayarlar (AYAR): yazi (kapak etiketi), bez, kosebent, kagit, cizgi, murek (renk), yon (rad), eski (dolu satır), yeni (yazılacak satır),
## tohum, karsi (kaç satırda bir başını kaldırır, 0 = hiç), surekli (sayfa dolunca yenisine geçer), kilik (kendi kurduğu kişinin
## Person ayarı), masa (o kişinin ayağından masa yüzeyine, m). Kapalıyken defter yerel -z'dedir (yazanın sağı). class_name YOK: preload ile.

const Ofis := preload("res://scripts/level/ofis.gd")
const Ik := preload("res://scripts/level/el_ik.gd")

const EN := 0.185         # bir sayfanın eni (z)
const BOY := 0.245        # boyu (x)
const KAL := 0.013        # yarım destenin kalınlığı
const SATIR := 0.0155     # satır aralığı
const YAZI_BOY := 0.100
const SN := 1.75          # bir satırın süresi
const KALEM := 0.142
const KALEM_YER := Vector3(0.075, 0.0048, -0.232)      # tezgâhta: defterin sağında

const AYAR := {"yazi": "VERESİYE", "bez": Color("22406e"), "kosebent": Color("7a2a26"), "kagit": Color("efe6cc"), "cizgi": Color("8ea3bd"),
	"murek": Color("26386e"), "yon": 0.0, "eski": 5, "yeni": 5, "tohum": 1983, "karsi": 2, "surekli": false, "kilik": {}, "masa": 1.107}

var kim: Person
var ayar := AYAR
var _bakis := Vector3.ZERO
var _bakti := false
var _kendi := false
var _uc := Vector3.INF            # kalem ucunun yeri (yerel); INF: kalem elde değil
var _avuc := Vector3.ZERO         # kalem yokken parmak uçlarının hedefi (yerel)
var acik := false
var yaziyor := false
var _asama := ""          # "" | ac | al | bekle | yaz | koy
var _t := 0.0
var _w := 0.0
var _wl := 0.0
var _dt := 0.0
var _kare := 0
var _buk := {}
var _kapak: Node3D
var _kalem: Node3D
var _satirlar: Array = []      # her satır: [MeshInstance3D, ...] (sözcük sözcük)
var _son_satir := 99
var _kayma := Vector3.ZERO     # kavrama hatası: parmak uçları kalemin üstüne gelsin


static func kur(ebeveyn: Node3D, yer: Vector3, kisi: Person, ozel := {}) -> Node3D:
	var d: Node3D = load("res://scripts/level/veresiye.gd").new()
	d.name = "Veresiye"
	d.position = yer
	d.set("kim", kisi)
	var a := AYAR.merged(ozel, true)
	if kisi == null:
		a.surekli = true
		kisi = Person.new(a.kilik)
		kisi.position = yer + Vector3(0.43, -float(a.masa), -0.06).rotated(Vector3.UP, a.yon)
		kisi.rotation.y = float(a.yon) - PI * 0.5
		ebeveyn.add_child(kisi)
		d.set("kim", kisi)
		d.set("_kendi", true)
	d.set("ayar", a)
	d.rotation.y = a.yon
	ebeveyn.add_child(d)
	return d


func _ready() -> void:
	var bez: Color = ayar.bez
	var sirt: Color = ayar.kosebent
	var kag: Color = ayar.kagit
	var cizgi: Color = ayar.cizgi
	var murek: Color = ayar.murek
	var rng := RandomNumberGenerator.new()
	rng.seed = ayar.tohum
	var o := Ofis.new()
	o.golge(Vector3(0, 0.001, -EN * 0.5), 0.0, BOY + 0.03, EN + 0.03, 0.40, 0.05)
	o.kutu(Transform3D(Basis(), Vector3(0, 0.0015, -EN * 0.5)), Vector3(BOY + 0.008, 0.003, EN + 0.004), 0.001, bez)
	_sayfa(o, Transform3D(Basis(), Vector3(0, 0.003, 0)), kag, cizgi)
	# Üstteki satırlar önceki kayıtlar: dolu; altı boş, kişi oraya yazar
	for k: int in ayar.eski:
		_satir(o, k, rng, murek)
	o.kur(self)
	for k: int in ayar.yeni:
		var l: Array = []
		var z := -0.030
		var n := 3 + k % 2
		for s in n:      # sözcükler: kalem geçtikçe görünür
			var b := rng.randf_range(0.013, 0.030)
			if z - b < -0.030 - YAZI_BOY:
				break
			var q := Ofis.new()
			_sozcuk(q, Vector3(_satir_x(k + int(ayar.eski)), 0.003 + KAL + 0.0006, z), b, rng, murek)
			var ev := Node3D.new()
			ev.visible = false
			add_child(ev)
			q.kur(ev)
			ev.set_meta("z", z - b)
			l.append(ev)
			z -= b + 0.007
		_satirlar.append(l)
	# Kapak: yarım desteyle birlikte sırttan döner
	_kapak = Node3D.new()
	_kapak.name = "Kapak"
	_kapak.position = Vector3(0, 0.003 + KAL, 0)
	add_child(_kapak)
	var p := Ofis.new()
	p.kutu(Transform3D(Basis(), Vector3(0, KAL + 0.0015, -EN * 0.5)), Vector3(BOY + 0.008, 0.003, EN + 0.004), 0.001, bez)
	_sayfa(p, Transform3D(Basis(Vector3.BACK, PI), Vector3(0, KAL, 0)), kag, cizgi, true)
	for k in 13:      # sol sayfa: eski kayıtlar
		_satir(p, k, rng, murek, true)
	for x: float in [-1.0, 1.0]:      # kapağın bez köşeleri
		p.kutu(Transform3D(Basis(), Vector3(x * (BOY * 0.5 - 0.012), KAL + 0.0033, -EN + 0.012)), Vector3(0.034, 0.0008, 0.030), 0.0003, sirt)
	p.kutu(Transform3D(Basis(), Vector3(-0.045, KAL + 0.0034, -EN * 0.5)), Vector3(0.062, 0.0010, 0.112), 0.0004, Color("f2ead2"))
	p.kutu(Transform3D(Basis(), Vector3(0, KAL + 0.0034, -0.010)), Vector3(BOY + 0.008, 0.0008, 0.026), 0.0003, sirt)
	p.kur(_kapak)
	var yz := Props.label(_kapak, ayar.yazi, Vector3(-0.045, KAL + 0.0046, -EN * 0.5), 30, Color("7a2a26"), Vector3.ZERO, 0.095)
	yz.basis = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)) * Basis.from_scale(yz.scale)      # yazanın yönünden okunur
	yz.double_sided = false
	yz.outline_size = 0
	# Kalem: mavi tükenmez; kökü ucunda, gövdesi +y
	_kalem = Node3D.new()
	_kalem.name = "Kalem"
	add_child(_kalem)
	var t := Ofis.new()
	t.torna(Transform3D.IDENTITY, [[0.0, 0.0], [0.0009, 0.002], [0.0038, 0.016], [0.0042, 0.022], [0.0042, KALEM - 0.022]], Color("e9e4d4"), 12, "parlak")
	t.torna(Transform3D(Basis(), Vector3(0, KALEM - 0.048, 0)), [[0.0046, 0.0], [0.0050, 0.002], [0.0050, 0.042], [0.0040, 0.047], [0.0, 0.048]], Color("2350a8"), 12, "parlak")
	t.kutu(Transform3D(Basis(), Vector3(0.0062, KALEM - 0.024, 0)), Vector3(0.0018, 0.036, 0.0034), 0.0006, Color("2350a8"), "parlak")
	t.torna(Transform3D.IDENTITY, [[0.0, 0.0], [0.0010, 0.002], [0.0024, 0.009]], Color("2a2c30"), 10, "parlak")
	t.kur(_kalem)
	_kalem.transform = _kalem_yatik()
	if _kendi:
		ac()
		yaz()


## Destenin yarısı ve üst yaprağın çizgileri; sırttan -z'ye uzanır. sol: kenar çizgisi dışta (sırtın öbür yanındaki sayfa)
func _sayfa(o: Ofis, xf: Transform3D, kag: Color, cizgi: Color, sol := false) -> void:
	for k in 3:      # yaprak yığını: kenarları hafif kaçık
		o.kutu(xf * Transform3D(Basis(), Vector3(0, KAL * (k + 0.5) / 3.0, -EN * 0.5 + 0.0008 * k)), Vector3(BOY - 0.002 * k, KAL / 3.0, EN - 0.003), 0.0008, kag.darkened(0.05 * (2 - k)))
	for k in 13:
		o.kutu(xf * Transform3D(Basis(), Vector3(-BOY * 0.5 + 0.030 + k * SATIR + 0.0045, KAL + 0.0002, -EN * 0.5)), Vector3(0.0007, 0.0004, EN - 0.016), 0.0001, cizgi)
	for z: float in [0.020, 0.140]:      # kenar ve tutar sütunu
		o.kutu(xf * Transform3D(Basis(), Vector3(0, KAL + 0.0002, z - EN if sol else -z)), Vector3(BOY - 0.010, 0.0004, 0.0008), 0.0001, Color("c06a5e"))


func _satir_x(k: int) -> float:
	return -BOY * 0.5 + 0.030 + k * SATIR


## Bir borç: mal adı ve sütununda tutarı. sol: açılan kapaktaki sayfa (kapalıyken yüzü aşağı bakar, açılınca z'si döner)
func _satir(o: Ofis, k: int, rng: RandomNumberGenerator, renk: Color, sol := false) -> void:
	var y := -0.0006 if sol else 0.003 + KAL + 0.0006
	var z := -0.030
	while z > -0.030 - YAZI_BOY + 0.02:
		var b := rng.randf_range(0.012, 0.030)
		_sozcuk(o, Vector3(_satir_x(k), y, z), b, rng, renk, sol)
		z -= b + 0.007
	_sozcuk(o, Vector3(_satir_x(k), y, -0.148), 0.018, rng, renk, sol)


## El yazısı: inip çıkan ince çizgi (yazanın yönünden soldan sağa: +z'den -z'ye)
func _sozcuk(o: Ofis, p: Vector3, boy: float, rng: RandomNumberGenerator, renk: Color, sol := false) -> void:
	var st := o._al("mat")
	var n := maxi(3, int(boy / 0.0030))
	var nr := Vector3.DOWN if sol else Vector3.UP
	var a := p
	for i in n:
		var b := Vector3(p.x + (0.0026 if i % 2 == 0 else -0.0022) * rng.randf_range(0.4, 1.4), p.y, p.z - boy * (i + 1) / n)
		var yan := (b - a).cross(Vector3.UP).normalized() * 0.00055
		var k: Array = []
		for q: Vector3 in [a - yan, a + yan, b + yan, b - yan]:
			k.append(Vector3(q.x, q.y, -EN - q.z) if sol else q)      # sol sayfa açılınca da soldan sağa okunur
		o._ucgen(st, [k[0], k[1], k[2]], [nr, nr, nr], renk)
		o._ucgen(st, [k[0], k[2], k[3]], [nr, nr, nr], renk)
		a = b


func _kalem_yatik() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.16) * Basis(Vector3.BACK, PI * 0.5), KALEM_YER)


## Kapalıyken sağ kapağın serbest kenarı (el buradan tutar)
func _kenar(a: float) -> Vector3:
	return Vector3(0.045, 0.003 + KAL + (EN - 0.012) * sin(a) + KAL * cos(a), -(EN - 0.012) * cos(a))


func mesgul() -> bool:
	return _asama != ""


func ac() -> void:
	if acik:
		return
	acik = true
	if Stage.fast():
		_kapak.rotation.x = PI
		return
	_asama = "ac"
	_t = 0.0


func yaz() -> void:
	yaziyor = true
	if Stage.fast():
		_goster(0, 99)
		return
	if _asama == "bekle":
		_gec("yaz")


func birak() -> void:
	# Yarım satır bırakmaz; oyuncu sözü hızlı geçtiyse kapak daha açılıyordur: yine iki satır yazar
	_son_satir = mini(int(_t / SN) + 1, _satirlar.size()) if _asama == "yaz" else 2


func _gec(a: String) -> void:
	_asama = a
	_t = 0.0


func _goster(satir: int, sozcuk: int) -> void:
	for k in (_satirlar.size() if satir == 0 and sozcuk == 0 else mini(satir + 1, _satirlar.size())):
		var l: Array = _satirlar[k]
		for s in l.size():
			(l[s] as Node3D).visible = k < satir or s < sozcuk


func _process(dt: float) -> void:
	if _asama == "" and _w <= 0.0 and _wl <= 0.0:
		return
	_dt += dt
	_t += dt
	_adim()
	if not RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.connect(_son, CONNECT_ONE_SHOT)
	if is_instance_valid(kim) and kim.rig != null and _asama != "" and not (_asama == "ac" and _t < 0.2):      # gözü yazdığında
		_bak(dt)
	else:
		_bakti = false


## Yazarken gözü kâğıtta, her "karsi" satırda bir karşısındakine kalkar. Kişi konuşurken baş jestle döner ve bakış yerini
## dinlemez: baş burada, kişinin süreç adımından sonra çevrilir.
func _bak(dt: float) -> void:
	var n := int(ayar.karsi)
	if _asama == "yaz" and n > 0 and int(_t / SN) % (n + 1) == n:
		_bakti = false
		return
	kim.rig.stare_t = 0.3
	kim.rig.bak_yer = to_global(Vector3(0.0, 0.03, -0.06))
	var h: Node3D = kim.rig.head
	var b: Vector3 = kim.rig._player_glance()
	if h == null or b == Vector3.INF:
		return
	if not _bakti:
		_bakis = h.rotation
	_bakti = true
	_bakis = _bakis.lerp(b, 1.0 - exp(-7.0 * dt))
	h.rotation = _bakis


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.disconnect(_son)


## İşin adımı: kapak, kalem ucunun ve avucun hedefi, görünen sözcükler (çizimden bağımsız: ekran çizilmese de iş ilerler)
func _adim() -> void:
	var uc := Vector3.INF
	var avuc := Vector3.ZERO
	match _asama:
		"ac":      # el kapağın kenarına, sonra kapak açılır
			var a := PI * smoothstep(0.55, 1.45, _t)
			_kapak.rotation.x = a
			avuc = _kenar(a) + Vector3(0, 0.012, 0)
			if _t >= 1.5:
				Audio.sfx_at("newspaper", self, -20.0, 1.6)
				_gec("al")
		"al":      # kaleme uzanır, alır, ilk satırın başına götürür
			var k := smoothstep(0.0, 0.55, _t)
			if _t < 0.62:
				avuc = _kenar(PI).lerp(KALEM_YER + Vector3(-0.045, 0.014, 0), k) + Vector3(0, 0.07 * sin(PI * k), 0)
			else:
				var g := smoothstep(0.62, 1.25, _t)
				uc = KALEM_YER.lerp(_uc_yer(0, 0.0), g) + Vector3(0, 0.050 * sin(PI * g) + 0.006 * g, 0)
			if _t >= 1.3:
				_gec("yaz" if yaziyor else "bekle")
		"bekle":
			uc = _uc_yer(0, 0.0) + Vector3(0, 0.006 + 0.002 * sin(_t * 3.0), 0)
		"yaz":
			var s := int(_t / SN)
			if s >= _satirlar.size() and ayar.surekli and _son_satir > s:      # sayfa doldu: yeni sayfa
				_goster(0, 0)
				_t = 0.0
				uc = _uc_yer(0, 0.0) + Vector3(0, 0.03, 0)
			elif s >= mini(_satirlar.size(), _son_satir):
				_gec("koy")
				uc = _uc_yer(s - 1, 1.0)
			else:
				var u := fmod(_t, SN) / SN
				var y := clampf(u / 0.80, 0.0, 1.0)
				uc = _uc_yer(s, y)
				if y < 1.0:      # harfler: uç küçük küçük oynar
					uc += Vector3(0.0024 * sin(_t * 31.0), 0.0, 0.0)
				elif s < _satirlar.size() - 1:      # alt satırın başına
					var d := smoothstep(0.80, 1.0, u)
					uc = _uc_yer(s, 1.0).lerp(_uc_yer(s + 1, 0.0), d) + Vector3(0, 0.010 * sin(PI * d), 0)
				var l: Array = _satirlar[s]
				var n := 0
				for ev: Node3D in l:
					if uc.z <= float(ev.get_meta("z")) + 0.010 or y >= 1.0:
						n += 1
				_goster(s, n)
		"koy":
			var g := smoothstep(0.0, 0.6, _t)
			uc = _kalem.get_meta("son", KALEM_YER)
			uc = uc.lerp(KALEM_YER, g) + Vector3(0, 0.045 * sin(PI * g), 0)
			if _t >= 0.7:
				_asama = ""
	if uc != Vector3.INF and _asama != "koy":
		_kalem.set_meta("son", uc)
	_uc = uc
	_avuc = avuc


## Çizimden hemen önce: derinin son yazımından sonra iki kol yerine gider, kalem parmakların arasına oturur
func _son() -> void:
	var dt := minf(_dt, 0.1)
	_dt = 0.0
	_kare += 1
	if not is_inside_tree() or not is_instance_valid(kim):
		return
	var uc := _uc
	var avuc := _avuc
	_w = move_toward(_w, 1.0 if _asama != "" else 0.0, dt * 2.4)
	_wl = move_toward(_wl, 1.0 if _asama in ["bekle", "yaz"] or (_asama == "al" and _t > 0.4) else 0.0, dt * 1.8)
	var gd: Node = kim.get_node_or_null("GDeri")
	var ks := Ik.kol(gd, Ik.taraf(kim, "sag"))
	var kl := Ik.kol(gd, Ik.taraf(kim, "sol"))
	if ks.is_empty() or kl.is_empty():      # model yoksa (çizim bebeği) kalem yine de yazar
		if uc != Vector3.INF:
			_kalem.transform = Transform3D(Basis(Vector3.BACK, -0.6), uc)
		return
	var geri := -kim.global_transform.basis.z      # dirsek arkaya, biraz yukarı ve dışa
	var dis := kim.global_transform.basis.x.normalized() * 0.35      # kişinin soluna
	if _w > 0.0:
		var w := smoothstep(0.0, 1.0, _w)
		var f: Vector3
		var n: Vector3
		var hedef: Vector3
		if uc != Vector3.INF:      # yazan el: yumruk yana yatık, serçe kâğıtta; parmaklar sola öne
			f = Vector3(-0.80, -0.16, 0.42).normalized()
			n = Vector3(0.10, -0.62, 0.78)
			hedef = uc + Vector3(0.018, 0.034, -0.012)
		else:
			f = Vector3(-0.86, -0.30, 0.10).normalized()
			n = Vector3(-0.20, -0.95, 0.10)
			hedef = avuc
		n = (n - f * n.dot(f)).normalized()
		var bilek := hedef - f * 0.128 - n * 0.046 + _kayma
		_uygula(ks, bilek, f, n, geri + Vector3.UP * 0.25 - dis, w)
		_parmak(ks, "yaz", n, f, [0.62, 0.78, 0.40] if uc != Vector3.INF else [0.45, 0.60, 0.35], uc != Vector3.INF)
		Ik.bitir(ks)
		var i1 := Ik.uc(ks, "Index")
		var i2 := Ik.uc(ks, "Thumb")
		if i1 != Vector3.INF and i2 != Vector3.INF and w > 0.95:
			var kav := to_local((i1 + i2) * 0.5)
			_kayma = (_kayma + (hedef - kav) * 0.25).limit_length(0.05)
			if uc != Vector3.INF:
				var y := (kav - uc).normalized()
				if y.y < 0.35:
					y = Vector3(0.45, 0.82, -0.30).normalized()
				var x := y.cross(Vector3.FORWARD).normalized()
				var son := Transform3D(Basis(x, y, x.cross(y)), uc)
				_kalem.transform = _kalem.transform.interpolate_with(son, clampf(dt * 14.0, 0.0, 1.0)) if _asama == "al" else son
	if uc == Vector3.INF and _asama in ["", "ac"] or _asama == "":
		_kalem.transform = _kalem.transform.interpolate_with(_kalem_yatik(), clampf(dt * 12.0, 0.0, 1.0))
	elif _asama == "koy" and _t > 0.45:
		_kalem.transform = _kalem.transform.interpolate_with(_kalem_yatik(), clampf(dt * 10.0, 0.0, 1.0))
	if _wl > 0.0:      # sol el sol sayfanın alt köşesinde düz durur
		var f := Vector3(-0.94, 0.0, -0.34).normalized()
		var n := Vector3.DOWN
		_uygula(kl, Vector3(0.085, 0.003 + KAL, 0.115) - f * 0.085 + Vector3.UP * 0.026, f, n, geri + Vector3.UP * 0.30 + dis, smoothstep(0.0, 1.0, _wl))
		if _wl > 0.4 and _kare - int(_buk.get("tut", -999)) > 45:
			_buk["tut"] = _kare
			for ad: String in ["Index", "Middle", "Ring", "Pinky"]:
				Ik.buk(kl, ad, [0.14, 0.18, 0.10], global_transform.basis * n)
			Ik.buk(kl, "Thumb", [0.08, 0.10], global_transform.basis * (n + f * 0.2).normalized())
		Ik.bitir(kl)


func _uc_yer(satir: int, k: float) -> Vector3:
	return Vector3(_satir_x(satir + int(ayar.eski)), 0.003 + KAL + 0.0010, -0.030 - YAZI_BOY * k)


func _uygula(k: Dictionary, bilek: Vector3, f: Vector3, n: Vector3, kutup: Vector3, w: float) -> void:
	var b := global_transform.basis
	var fw := (b * f).normalized()
	var nw := (b * n).normalized()
	var sol := (Ik.omuz(k) - kim.global_position).dot(kim.global_transform.basis.x) > 0.0
	Ik.uygula(k, to_global(bilek), kutup.normalized(), fw, nw.cross(fw) if sol else fw.cross(nw), w)


## Parmaklar yarım saniyede bir yazılır (deri onları her kare ezmez)
func _parmak(k: Dictionary, ad0: String, n: Vector3, f: Vector3, isaret: Array, kalemli: bool) -> void:
	var anahtar := ad0 + ("k" if kalemli else "a")
	if _kare - int(_buk.get(anahtar, -999)) < 30:
		return
	_buk[anahtar] = _kare
	var nw := (global_transform.basis * n).normalized()
	var fw := (global_transform.basis * f).normalized()
	Ik.buk(k, "Index", isaret, nw)
	Ik.buk(k, "Middle", [0.78, 0.95, 0.50] if kalemli else isaret, nw)
	Ik.buk(k, "Ring", [0.95, 1.10, 0.60] if kalemli else [0.55, 0.70, 0.40], nw)
	Ik.buk(k, "Pinky", [1.00, 1.15, 0.60] if kalemli else [0.60, 0.75, 0.40], nw)
	Ik.buk(k, "Thumb", [0.35, 0.50] if kalemli else [0.25, 0.35], (nw + fw * 0.35).normalized())
