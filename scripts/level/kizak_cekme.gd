extends Node3D
## Kızak çekme işi: iki sıra halatçı, davulcu ve oyuncu ağır yükü (top, taş, direk) davulun ritmiyle makara kütükleri üstünde çeker.
## Kurulur: `var k := KizakCekme.kur(self, yer, {"yon": 90.0, "mesafe": 12.0})`; oyuncu halata asılınca iş başlar (ya da `k.basla()`),
## biterken `cekildi` sinyali gelir. Ayarlar aşağıdaki AYAR tablosunda (yön, yol, kütük aralığı, yük, ekip, ses, söz, yazı).
##
## İşin kendisi: davul vurunca Space → bölük asılır, kızak bir adım yürür. Her "kutuk_ara" metrede en arkadaki kütük kızağın
## altından çıkar, kızağın burnu boşta kalır; kütük arkadan alınıp (E) öne konur (E). Kütüksüz çekilirse kızak burnunu gömer,
## geri kayar (`kaydi`). Oyuncu işi bırakırsa usta seslenir, yardımcı kütüğü kendisi taşır.
## Kızağı başkası da çekebilir (bölüm isterse, kendiliğinden başlamaz): `cekici_tak(m/sn)` koşumlu hayvan (level/cekici_takim.gd), bölük
## halatla dengede tutar · `bensiz(true)` bölük oyuncusuz çeker, bakılmayan ilk kütükte kızak bir kez kayar; oyuncu halata dönünce biter.
## Otomatik testte (GameState.autotest) kendi botu çeker; "bot_kayar": bir kez kütüksüz çeker.

const PATH := "res://scripts/level/kizak_cekme.gd"
const Mutfak := preload("res://scripts/level/mutfak.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const YukTasi := preload("res://scripts/player/yuk_tasi.gd")
const YerSor := preload("res://scripts/level/yer_sor.gd")

signal ilerledi(metre: float)      # iyi bir çekişten sonra (şimdiye kadarki yol)
signal kutuk_cikti
signal kutuk_kondu
signal kaydi                       # kütüksüz çekildi, kızak geri kaydı
signal cekildi                     # yol bitti

const AYAR := {
	"yon": 0.0,                    # derece: 0 iken kızak +X'e çekilir
	"mesafe": 12.0,                # yolun boyu (m)
	"adim": 1.0,                   # iyi bir "hey-yap" başına yol (m)
	"tam_carpan": 1.3,             # tam vaktinde basışta adım çarpanı
	"kutuk_ara": 4.0,              # kaç metrede bir kütük çıkar
	"zemin": Callable(),           # (x, z) -> y; verilmezse yere ışın atılır
	"yuk": "esya_bombard_namlu",   # kızağın üstündeki: EsyaModel adı (uzun, yatay) ya da Callable(kizak: Node3D) kendi yükünü kurar
	"halatci": 6,                  # her halatta kaç kişi
	"halatci_renk": [Color("b3262d"), Color("6a4a3a"), Color("e8e0d0"), Color("2f5fa8")],
	"halatci_baslik": ["bork", "turban", "azap"],
	"halatci_yap": Callable(),     # (sira: int, yan: float) -> Soldier: başka üniforma, başka ordu
	"davulcu": {"renk": Color("8a2b22"), "baslik": "turban", "davul": Color("c8a070")},      # boş sözlük: davulcu yok; "yap": Callable() -> Person (başka ordu)
	"yardimci": {"renk": Color("6a5040"), "baslik": "turban"},      # hazır Person da verilir; "yap": Callable() -> Person; boş sözlük: yok
	"usta": null,                  # Person: sıranın yanında yürür, bağırır (bölümün ustası)
	"yol_doseme": true,            # yağlı kalas yol
	"kendiliginden": true,         # oyuncu halata asılınca iş başlar; false: basla() beklenir
	"bot_kayar": false,
	"bot_durur": false,            # test botu çekmez (kızağı başkası çekecek)
	"once": Callable(),            # oyuncu halatı ya da kütüğü tutmadan hemen önce (bölüm elindekini bıraktırır)
	"hedef_yaz": true,             # görev yazısını bu parça yazar
	"hedef_al": Callable(),        # (yazı, yer): görev yazısı ekrana konmaz, bölüme verilir (o an ekranda başka yazı kalmalıysa)
	"ses": {"hey": "heave_shout", "cekis": "ship_haul", "gicirti": "wood_creak", "dusme": "land_thud", "davul": "drum_boom"},
	"soz": {},                     # "kutuk", "kayma", "kondu" -> [konuşan, söz, sn]; kondu bir kez söylenir
	"yazi": {"cek": "UI_KIZAK_CEK", "asil": "UI_KIZAK_ASIL", "kutuk": "UI_KIZAK_KUTUK", "kutuk_koy": "UI_KIZAK_KUTUK_KOY", "yardimci": "UI_KIZAK_YARDIMCI",
		"e_asil": "UI_KIZAK_E_ASIL", "e_al": "UI_KIZAK_E_AL", "e_koy": "UI_KIZAK_E_KOY", "e_birak": "UI_KIZAK_E_BIRAK",
		"iyi": "UI_HAUL_GOOD", "tam": "UI_HAUL_PERFECT", "erken": "UI_HAUL_EARLY", "gec": "UI_HAUL_LATE", "kaydi": "UI_HAUL_SLIP",
		"cikiyor": "UI_HAUL_ROLLER_OUT", "kondu": "UI_HAUL_ROLLER_OK",
		"cekici": "", "cekici_kutuk": "", "bensiz": ""},      # kızağı hayvan ya da oyuncusuz bölük çekerken (boşsa "cek" ve "kutuk")
}
const BENSIZ_ARA := 2.6        # bölük oyuncusuz çekerken iki "hey-yap" arası (sn)
const BENSIZ_UZAK := 12.0      # oyuncu bundan uzaksa çekişin yazısı çıkmaz, sarsıntısı duyulmaz (m)
const KANGAL := Vector2(1.6, 2.4)
const KANGAL_GERI := Vector2(-2.8, 2.9)      # öne koşulan hayvanın yolunda durmasın: son halatçının yanında
const CEKICI_ADIM := 0.3       # kızak sürekli yürürken halatçı bu kadar geride kalınca adım atar (m)
const KUTUK_YERI := [-3.0, 0.0, 3.0]      # kızağın altındaki kütükler (kızağa göre x)
const KUTUK_R := 0.26
const DAVUL_HEY := 0.47        # hazırlık vuruşu ("hey"), asıl vuruştan yarım saniye önce
const DAVUL_AN := 0.8          # asıl vuruş yeşil bölgenin ortasında: davulla basan tam vaktindedir
const YARI := 2.35             # kızağın ortasından yana: oyuncu bundan içeri giremez
const HALKA := Vector3(4.45, 0.82, 1.05)      # halatın kızağa bağlandığı yer (z: iki yanda)
const HALAT_SON := Vector3(17.8, 0.92, 1.75)  # halatın boş ucu
const IYI := Color("9fe08a")
const KOTU := Color("ff9a6a")

static var _sayac := 0         # bir sahnede iki kızak: etkileşim adları karışmasın

var a := {}
var _no := ""
var player: Player
var hud: Hud
var meter: RowMeter
var usta: Person
var yardimci: Person
## Okunur
var yol := 0.0                 # çekilen (m)
var calisiyor := false
var bitti := false
var need_roller := false       # kızağın burnu boşta: öne kütük gerek
var roller_held := false
var yardimci_tasiyor := false  # öne götürülen kütük yardımcının omzunda
var on_rope := false           # oyuncunun iki eli halatta
var slips := 0
var rollers_set := 0
var basis_n := 0               # davula kaç kez basıldı (iyi kötü): oyuncunun emeği
var sled: Node3D
var free_roller: Node3D        # arkadan çıkmış, yerde bekleyen kütük
var haulers: Array[Dictionary] = []   # {"s": Soldier, "ox": kızağa göre x, "oz": z, "fx": izlediği yol, "wait": -1, "side": yan}
var _rollers: Array[Node3D] = []      # kızağın altındakiler (arkadan öne)
var _nose := 0.0                      # kızağın burnunun eğikliği (önde kütük yokken)
var _next_roller := 4.0
var _ropes: Array[MeshInstance3D] = []
var _coils: Array[MeshInstance3D] = []
var _side := 1.0
var _yuru := 0.0                      # halattayken yürüme tuşu ne kadar basılı (kısa dokunuş halatı bıraktırmaz)
var _tutma: Node3D
var _davulcu: Person
var _davul: DrumBeat
var _davul_x := 0.0
var _davul_evre := 0.0
var _doseme: Node3D
var _yuk: Node3D
var _isi: Node
var _yardimci_is := false
var _hazir := false
var _gorunur := true
var _kondu_soz := false
var _istem_yazi := ""
var _bot := 0.0
# Kızağı oyuncudan başkası çekiyor
var cekici := 0.0                     # m/sn: koşumlu hayvan çekiyor (0: hayır)
var cekici_m := 0.0                   # onun çektiği yol
var cekici_bekle := false             # hayvan yolda: halat verilmez, bölük bekler
var bensiz_mi := false                # bölük oyuncusuz çekiyor
var bensiz_kaydi := false             # oyuncu yokken kızak bir kez kaydı
var bensiz_m := 0.0                   # bölüğün oyuncusuz çektiği yol
var _tw_yol: Tween                    # süren adım ya da kayma: bitmeden başka çekiş başlamaz (kızak geri sıçrar)
var _bensiz_t := 0.0
var _kutuk_bos := 0.0                 # kütük kaç sn'dir alınmadı
var _cekici_ses := 0.0
var _son_kalan := -1
var _kangal := KANGAL                 # halatın boş ucundaki kangal (halat ucuna göre); hayvan gelince geri çekilir
var _zemin_onbellek := {}
var _yf := func(x: float, z: float) -> float: return zemin(x, z)


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var n: Node3D = load(PATH).new()
	var d := AYAR.duplicate()
	for k in ayar:
		if AYAR.get(k) is Dictionary and ayar[k] is Dictionary and not (ayar[k] as Dictionary).is_empty():
			var ic: Dictionary = (AYAR[k] as Dictionary).duplicate()
			ic.merge(ayar[k], true)
			d[k] = ic
		else:
			d[k] = ayar[k]
	n.set("a", d)
	n.name = "KizakCekme"
	n.position = host.to_local(yer) if host.is_inside_tree() else yer
	n.rotation.y = -deg_to_rad(float(d["yon"]))
	host.add_child(n)
	return n


## Ekipten biri: "yap" verildiyse onun kurduğu kişi, yoksa renk ve başlıkla
func _kisi(q: Dictionary) -> Person:
	var f: Callable = q.get("yap", Callable())
	if not f.is_valid():
		return Stage._st_person(self, q["renk"], q["baslik"], Vector3.ZERO)
	var p: Person = f.call()
	if p.get_parent() == null:
		add_child(p)
	return p


func _ready() -> void:
	_sayac += 1
	_no = str(_sayac)
	player = get_tree().get_first_node_in_group("player") as Player
	hud = get_tree().get_first_node_in_group("hud") as Hud
	usta = a["usta"] as Person
	_next_roller = float(a["kutuk_ara"])
	meter = RowMeter.new()
	meter.sound = ""
	meter.show_noise = false
	if hud:
		hud.add_child(meter)
	else:
		var kat := CanvasLayer.new()
		add_child(kat)
		kat.add_child(meter)
	_tutma = Node3D.new()
	add_child(_tutma)
	_tutma.rotation.y = PI * 0.5       # -Z kızağa (geriye) bakar
	_kizak()
	if not (a["davulcu"] as Dictionary).is_empty():
		_davulcu = _kisi(a["davulcu"])
		_davulcu.set_meta("no_yield", true)
		_davul = DrumBeat.attach(_davulcu, a["davulcu"]["davul"], false)
		_davulcu_yeri(true)
	if a["yardimci"] is Person:
		yardimci = a["yardimci"]
	elif a["yardimci"] is Dictionary and not (a["yardimci"] as Dictionary).is_empty():
		yardimci = _kisi(a["yardimci"])
		yardimci_yeri()
	if player:
		player.focus_changed.connect(_odak)
		player.interacted.connect(_kullan)


func _exit_tree() -> void:
	if on_rope and is_instance_valid(player):
		halat_birak()
	if is_instance_valid(meter):
		meter.queue_free()


# ================================================================ yerler

## Yolun çerçevesinde bir nokta (ileri: kızağın başladığı yerden, yan: +Z), dünya; y zemin + yuk
func yerde(ileri: float, yan := 0.0, yuk := 0.0) -> Vector3:
	var p := to_global(Vector3(ileri, 0, yan))
	p.y = zemin(p.x, p.z) + yuk
	return p


func zemin(x: float, z: float) -> float:
	var f := YerSor.bic(a["zemin"])      # ayar, yoksa bölümün zemini
	if f.is_valid():
		return float(f.call(x, z))
	var k := Vector2i(roundi(x * 4.0), roundi(z * 4.0))
	if not _zemin_onbellek.has(k):
		if not is_inside_tree():
			return global_position.y
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, global_position.y + 6.0, z), Vector3(x, global_position.y - 12.0, z), 1)
		var disla: Array[RID] = []
		for c in find_children("*", "CollisionObject3D", true, false):
			disla.append((c as CollisionObject3D).get_rid())
		if player:
			disla.append(player.get_rid())
		q.exclude = disla
		var v := get_world_3d().direct_space_state.intersect_ray(q)
		if v.is_empty():
			return global_position.y
		_zemin_onbellek[k] = (v["position"] as Vector3).y
	return _zemin_onbellek[k]


func yardimci_yeri() -> void:
	if yardimci == null:
		return
	yardimci.set_activity("")
	yardimci.rig.is_dinlen = false
	yardimci.rig.is_hedef = Vector3.INF
	yardimci.remove_meta("no_yield")
	yardimci.global_position = yerde(yol - 3.0, 3.2)
	yardimci.face_toward(sled.global_position)


# ================================================================ kuruluş

func _kizak() -> void:
	sled = Node3D.new()
	add_child(sled)
	_govde()
	for x: float in KUTUK_YERI:
		_rollers.append(_kutuk(sled, Vector3(x, KUTUK_R, 0)))
	# İki halat kızağın ön köşelerinden çıkar; adamlar iki halatın arasında, yüzleri kızağa dönük, kendi yanlarındaki halatı iki
	# elle tutar. Zeminin çocuğudurlar: kızakla kaymaz, kendi adımlarıyla izlerler
	var ip := Color("b89a6a")
	var yap: Callable = a["halatci_yap"]
	for side: float in [-1.0, 1.0]:
		var ha := Vector3(HALKA.x, HALKA.y, side * HALKA.z)
		var hb := Vector3(HALAT_SON.x, 1.0, side * HALAT_SON.z)
		Props.cyl(sled, 0.06, 0.5, ha + Vector3(0.05, -0.05, 0), ip.darkened(0.2), Vector3(0, 0, 90), 6)
		var r := Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.036, ip)
		r.top_level = true      # noktaları dünyada verilir
		r.global_transform = Transform3D.IDENTITY
		_ropes.append(r)
		_coils.append(Stage.rope_coil(self, Vector3.ZERO, 0.34, 3.5, 0.036, ip))
		for k in int(a["halatci"]):
			var s: Soldier
			if yap.is_valid():
				s = yap.call(k, side)
			else:
				var renk: Array = a["halatci_renk"]
				var bas: Array = a["halatci_baslik"]
				s = Soldier.new(renk[(k + int(side + 1.0)) % renk.size()], "haul", bas[k % bas.size()])
			s.set_meta("no_talk", true)
			s.set_meta("climber", true)
			var x := 6.6 + k * 1.8
			var on := ha.lerp(hb, (x - ha.x) / (hb.x - ha.x))
			add_child(s)
			s.rotation.y = -PI * 0.5 + side * (Soldier.HALAT_DON if Soldier.HALAT else 0.25)
			s.set("_t", randf() * 20.0)      # her biri kendi soluğunda
			haulers.append({"s": s, "ox": x + 0.25 + randf_range(-0.15, 0.15),
				"oz": on.z - side * (Soldier.HALAT_YAN + randf_range(-0.02, 0.02) if Soldier.HALAT else 0.32 + randf_range(-0.06, 0.08)),
				"fx": yol, "wait": -1.0, "side": side})
	Props.interactable(sled, "kizak_on" + _no, Vector3(1.4, 1.2, 3.0), Vector3(5.3, 0.6, 0))
	for hz: float in [-1.75, 1.75]:
		Props.interactable(sled, "kizak_halat" + _no, Vector3(2.4, 1.5, 1.1), Vector3(5.5, 0.9, hz))
	_yerlestir()
	if a["yol_doseme"]:
		_yagli_yol()


## Gövde: iki ağır kiriş (burunları yukarı yontulu), enine traversler; üstünde takozlarla sıkılı, halatla bağlı yük
func _govde() -> void:
	var ks: Array = []
	var mese := Color("6a4a2c")
	for s: float in [-1.0, 1.0]:
		ks.append([Vector3(8.2, 0.44, 0.42), Vector3(-0.2, 0.75, s * 0.92), mese])
		ks.append([Vector3(0.95, 0.36, 0.4), Vector3(4.2, 0.84, s * 0.92), mese.darkened(0.06), Vector3(0, 0, 14)])      # burun
		ks.append([Vector3(7.6, 0.2, 0.36), Vector3(-0.2, 0.69, s * 0.46), mese.darkened(0.2)])
	for x: float in [-3.7, -2.2, -0.6, 1.0, 2.5, 3.75]:
		ks.append([Vector3(0.34, 0.26, 2.7), Vector3(x, 1.04, 0), mese.darkened(0.12 + 0.05 * (int(absf(x) * 2.0) % 3)), Vector3(0, randf_range(-1.0, 1.0), 0)])
	if a["yuk"] is Callable:
		Mutfak.kalaslar(sled, ks)
		if (a["yuk"] as Callable).is_valid():
			(a["yuk"] as Callable).call(sled)
		return
	_yuk = Node3D.new()
	_yuk.name = "Yuk"
	_yuk.position = Vector3(0, 1.75, 0)
	_yuk.rotation.y = -PI * 0.5        # ağzı çekiş yönünde
	sled.add_child(_yuk)
	Props.cyl(_yuk, 0.62, 8.2, Vector3.ZERO, Color("8c5e26"), Vector3(90, 0, 0), 16)
	var yc := 0.62
	if EsyaModel.degistir(_yuk, String(a["yuk"]), {"e": [Vector3(-1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1), "y": "merkez"}) != null:
		var ab := EsyaModel.kutu(_yuk)
		yc = ab.size.x * 0.5
		_yuk.position.y = 1.12 - ab.position.y      # en kalın yeri traverslere oturur
	for x: float in [-2.9, 0.2, 3.1]:
		for s: float in [-1.0, 1.0]:      # yükü iki yandan sıkan takozlar
			ks.append([Vector3(0.5, 0.3, 0.42), Vector3(x, 1.27, s * minf(yc * 0.86, 1.1)), mese.lightened(0.08), Vector3(s * 32.0, 0, 0)])
	Mutfak.kalaslar(sled, ks)
	# bağ halatları: yükün üstünden iki kirişe (takozların ve traverslerin arasından), yükün o yerdeki kalınlığına oturur
	for x: float in [-3.36, -0.97, 1.74]:
		var rx := _yaricap(x, yc) + 0.028
		var ip: Array = []
		for i in 21:
			var an := lerpf(-0.45, PI + 0.45, i / 20.0)
			ip.append(Vector3(x, _yuk.position.y + sin(an) * rx, cos(an) * rx))
		# kirişin dış yüzünden aşağı, altından içeri
		for q: Vector2 in [Vector2(1.012, 1.13), Vector2(0.95, 1.172), Vector2(0.75, 1.172), Vector2(0.52, 1.165), Vector2(0.495, 1.09), Vector2(0.495, 0.75)]:
			ip.push_front(Vector3(x, q.x, q.y))
			ip.append(Vector3(x, q.x, -q.y))
		for o: float in [0.0, 0.075]:
			var r := Stage.rope(sled, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.03, Color("a8895a"))
			Stage.rope_to(r, ip.map(func(q: Vector3) -> Vector3: return q + Vector3(o, 0, 0)))


## Yükün kızak x'indeki yarıçapı: ağın o dilimdeki köşelerinden (ince kuşak ve kulp çıkıntıları sayılmasın diye %85'lik)
func _yaricap(x: float, yoksa: float) -> float:
	var rs: Array[float] = []
	for n in _yuk.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != sled:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		for v: Vector3 in mi.mesh.get_faces():
			var q := t * v
			if absf(q.x - x) < 0.22 and q.y > _yuk.position.y:
				rs.append(Vector2(q.y - _yuk.position.y, q.z).length())
	if rs.size() < 8:
		return yoksa
	rs.sort()
	return rs[int((rs.size() - 1) * 0.85)]


## Yağlı yol: kütüklerin üstünde döndüğü, don yağı sürülmüş iki sıra kalas (ağır yük çamura gömülmesin)
func _yagli_yol() -> void:
	_doseme = Node3D.new()
	add_child(_doseme)
	var ks: Array = []
	var x := -7.0
	while x < float(a["mesafe"]) + 6.5:
		var L := randf_range(2.6, 3.4)
		for s: float in [-1.0, 1.0]:
			for k in 2:
				var p := to_local(yerde(x + L * 0.5 + randf_range(-0.1, 0.1), s * (0.72 + k * 0.4), -0.005))
				ks.append([Vector3(L - 0.04, 0.07, 0.36), p, Color("4a3826").lightened(randf() * 0.14), Vector3(0, randf_range(-0.7, 0.7), 0)])
		ks.append([Vector3(0.24, 0.1, 3.1), to_local(yerde(x, 0, -0.05)), Color("5a4430").darkened(randf() * 0.2), Vector3(0, randf_range(-3.0, 3.0), 0)])
		x += L
	Mutfak.kalaslar(_doseme, ks)


## Makara kütüğü: ekseni kızağın enine (z), kabuklu, iki ucunda çakılı çember; budakları dönüşü gösterir
func _kutuk(ata: Node3D, pos: Vector3) -> Node3D:
	var r := Node3D.new()
	ata.add_child(r)
	r.position = pos
	Props.cyl(r, KUTUK_R, 3.0, Vector3.ZERO, Color("8a6a44"), Vector3(90, 0, 0), 10)
	if EsyaModel.k38_el(r, "kutuk", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.18, 1.875, 1.18)), Vector3.ZERO)) != null:
		for z: float in [-1.36, 1.36]:
			var cb := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.245
			tm.outer_radius = 0.285
			tm.rings = 24
			tm.ring_segments = 6
			cb.mesh = tm
			cb.material_override = Props.mat(Color("3a3634"))
			cb.position = Vector3(0, 0, z)
			cb.rotation.x = PI * 0.5
			cb.scale = Vector3(1, 1.6, 1)
			r.add_child(cb)
		return r
	Props.box(r, Vector3(0.07, 0.05, 2.9), Vector3(0, 0.25, 0), Color("4a3622"))
	Props.box(r, Vector3(0.07, 0.05, 2.9), Vector3(0, -0.25, 0), Color("4a3622"))
	for z: float in [-1.42, 1.42]:
		Props.cyl(r, 0.275, 0.08, Vector3(0, 0, z), Color("3a3634"), Vector3(90, 0, 0), 10)
	if r.is_inside_tree():
		Props.bake_static(r, r.get_children())
	return r


# ================================================================ akış

func goster(on: bool) -> void:
	_gorunur = on
	sled.visible = on
	for n: Node3D in [_doseme, _davulcu]:
		if n:
			n.visible = on
	if yardimci and yardimci.get_parent() == self:
		yardimci.visible = on
	for d: Dictionary in haulers:
		(d["s"] as Node3D).visible = on
	for r in _ropes:
		r.visible = on
	for c in _coils:
		c.visible = on
	if free_roller:
		free_roller.visible = on and need_roller and not roller_held and not yardimci_tasiyor


## Boşa çıkan bir halatçı (iş bittikten sonra bölüm onu başka yerde kullanır); bu düğüm silinene dek yaşar
func halatci_al() -> Soldier:
	if haulers.is_empty():
		return null
	var s: Soldier = haulers.pop_back()["s"]
	s.rope = []
	s.pose = "stand"
	s.visible = true
	return s


## Kızağı yolun bu metresine koyar (sahne kurulurken)
func yere(metre: float) -> void:
	yol = metre
	for d: Dictionary in haulers:
		d["fx"] = metre
	_yerlestir()


## İşten önce: eller boşalır (çantadaki eşya cebe), halat gerilir
func hazirla() -> void:
	if _hazir:
		return
	_hazir = true
	_davulcu_yeri(true)
	if player:
		player.stow_hands(true)
		player.show_remote(false)
	_halat_ser()


func basla() -> void:
	if calisiyor or bitti:
		return
	hazirla()
	_next_roller = float(a["kutuk_ara"])
	meter.stroke.connect(_basis)
	meter.enabled = GameState.autotest      # gösterge halat eldeyken görünür
	calisiyor = true
	_hedef_yaz()
	# Boş durulursa: usta bağırır; sonra yardımcı kütüğü öne kendisi koyar, kütük yerindeyse bölük davulsuz asılır ama kızak
	# yerinden oynamaz. Kayma sayısı boş durmaktan değişmez
	_isi = IsDurumu.tak(self, {"ad": "kizak", "say": func() -> int: return floori(yol), "bitti": func() -> bool: return yol >= float(a["mesafe"]) - 0.01,
		"iz": func() -> Array: return [basis_n, roller_held, on_rope],
		"yer": func() -> Vector3: return free_roller.global_position if kutuk_yerde() else (sled.to_global(Vector3(5.3, 0, 0)) if roller_held or not on_rope else Vector3.INF),
		"yuklu": func() -> bool: return roller_held,
		"kademeler": [
			[10.0, func() -> void:
				if _hayvanda() or bensiz_mi:
					return
				IsDurumu.seslen([usta if usta else yardimci], player)
				if need_roller and not yardimci_tasiyor:
					_soz("kutuk", true)],
			[20.0, func() -> void:
				if _hayvanda() or bensiz_mi:
					return
				if kutuk_yerde():
					_yardimci_kutuk()
				elif not need_roller:
					_asil_hepsi(0.25)
					_ses("gicirti", -8.0, 0.7)
					meter.say(_y("gec"), KOTU)]],
		"tekrar": 9.0,
		"erken": func() -> void:
			need_roller = false
			_ilerlet(float(a["mesafe"]))})
	if GameState.autotest and a["bot_kayar"]:
		halata_asil()


func _bitir() -> void:
	calisiyor = false
	bitti = true
	cekici = 0.0
	cekici_bekle = false
	bensiz_mi = false
	if is_instance_valid(_isi) and not _isi.bitti:
		_isi.dur()
	meter.enabled = false
	meter.bekle = false
	meter.stroke.disconnect(_basis)
	_yuk_birak()
	halat_birak()
	if player:
		player.stow_hands(false)
		player.show_remote(true)
	_hazir = false
	_halat_ser()
	_hedef("")
	_istem("")
	cekildi.emit()


func _process(delta: float) -> void:
	if not _gorunur:
		return
	_halatcilar(delta)
	_kizaktan_it(delta)
	if calisiyor:
		_davul_vur()
		if GameState.autotest:
			_bot_oyna(delta)
		else:
			meter.enabled = on_rope      # Space yalnız halat eldeyken çeker
			if on_rope and player and not player.frozen and Input.is_action_just_pressed("jump"):
				meter.press()
		meter.bekle = need_roller      # kütük öne konana dek yeşil bölge söner
		if usta:      # usta halatçı sırasının yanında yürür (öne koşulan hayvana ve sürücüsüne yer açar)
			usta.global_position = usta.global_position.move_toward(yerde(yol + 10.5, 2.8 if _hayvanda() else 3.6), delta * 2.4)
		_halatta(delta)
		if _hayvanda():
			_kangal = _kangal.move_toward(KANGAL_GERI, delta * 1.6)
		if cekici > 0.0:
			_cekici_yuru(delta)
		elif bensiz_mi and not cekici_bekle:
			_bensiz_yuru(delta)
	if (calisiyor or _hazir) or on_rope:
		_halat_ser()
	if calisiyor and yol >= float(a["mesafe"]) - 0.01:
		_bitir()


## Bot: kütük gerekince ibreyi durdurur, kütüğü arkadan alıp öne koyar. "bot_kayar": ilk seferde halatı bırakmaz, çeker
func _bot_oyna(delta: float) -> void:
	if a["bot_durur"] or _hayvanda() or bensiz_mi:
		meter.enabled = false
		return
	meter.enabled = on_rope if a["bot_kayar"] and slips == 0 else not need_roller
	_bot -= delta
	if _bot <= 0.0 and need_roller and not meter.enabled:
		_bot = 0.5
		if kutuk_yerde():
			player.global_position = free_roller.global_position + Vector3(0, 0.05, 1.2)
			_kutuk_al()
		elif roller_held:
			player.global_position = sled.to_global(Vector3(5.6, 0.05, 2.2))
			_kutuk_birak()


# ================================================================ kızağı başkası çekiyor

func _hayvanda() -> bool:
	return cekici > 0.0 or cekici_bekle


## Hayvan çağrıldı, yolda: halat verilmez, bölük onu bekler (oyuncusuz çekiyorduysa da durur)
func cekici_cagir() -> void:
	if bitti:
		return
	bensiz(false)
	halat_birak()
	cekici_bekle = true
	_istem("")


## Koşumlu hayvan kızağı m/sn hızla çeker; bölük halatı bırakmaz, hafif asılır. Süren çekiş biter, sonra yürür
func cekici_tak(hiz: float) -> void:
	bensiz(false)
	halat_birak()
	cekici_bekle = true
	while _tw_yol and _tw_yol.is_running():
		await get_tree().process_frame
	cekici_bekle = false
	if bitti:
		return
	cekici = hiz
	_kutuk_bos = 0.0
	_cekici_ses = 0.0
	_istem("")
	_hedef_yaz()


func cekici_birak() -> void:
	cekici = 0.0
	cekici_bekle = false
	_hedef_yaz()


func _cekici_yuru(delta: float) -> void:
	if need_roller:      # hayvan durur; kütüğü oyuncu koymazsa yardımcı koyar
		_kutuk_bos += delta
		if _kutuk_bos > 3.0 and kutuk_yerde():
			_yardimci_kutuk()
		elif roller_held and _kutuk_bos > (15.0 if _oyuncu_uzak() else 60.0):      # kütüğü alıp giden işi durdurmasın
			kutuk_dusur()
		return
	_kutuk_bos = 0.0
	var son := float(a["mesafe"])
	var to := minf(yol + cekici * delta, son)
	if son - to < 0.02:      # son santimde "vardı" sayılıp bir parmak geride duruyordu
		to = son
	cekici_m += to - yol
	_ilerlet(to)
	_cekici_ses -= delta
	if _cekici_ses <= 0.0:
		_cekici_ses = 2.2
		_asil_hepsi(0.25)
		_ses("cekis", -12.0, 0.9)
		for z: float in [-1.1, 1.1]:
			_toz(sled.to_global(Vector3(-4.2, 0.1, z)), 0.3)
	if to >= _next_roller and to < son - 0.5:
		_next_roller += float(a["kutuk_ara"])
		need_roller = true
		_kutuk_cik()
		_hedef_yaz()
	elif ceili(son - to) != _son_kalan:
		_hedef_yaz()


## Oyuncu işi bıraktı: bölük onsuz çeker. Halata dönünce (ya da false verilince) biter; kızak daha kaymadıysa kaymış sayılmaz
func bensiz(acik: bool) -> void:
	if acik == bensiz_mi or bitti or (acik and (not calisiyor or _hayvanda())):
		return
	bensiz_mi = acik
	_bensiz_t = 1.4
	_kutuk_bos = 0.0
	if acik:
		halat_birak()
		kutuk_dusur()
	_hedef_yaz()


func _bensiz_yuru(delta: float) -> void:
	if roller_held or (_tw_yol and _tw_yol.is_running()):
		return
	if need_roller:
		_kutuk_bos += delta
		if not kutuk_yerde():
			return
		if slips == 0 and _kutuk_bos > 1.3:      # kütüğe bakan yok: bölük yine asılır, kızak burnunu gömer
			bensiz_kaydi = true
			_kutuk_bos = 0.0
			_cek(false)
		elif slips > 0 and _kutuk_bos > 1.6:
			_yardimci_kutuk()
		return
	_kutuk_bos = 0.0
	_bensiz_t -= delta
	if _bensiz_t <= 0.0:
		_bensiz_t = BENSIZ_ARA
		_cek(false)


func _once() -> void:
	var f: Callable = a["once"]
	if f.is_valid():
		f.call()


func _oyuncu_uzak() -> bool:
	return player != null and player.global_position.distance_to(sled.global_position) > BENSIZ_UZAK


## Çekişin yazısı: bölük oyuncusuz çekerken övgü yazılmaz, uyarı yalnız yanında duranadır
func _soyle(k: String, yazi: String, renk: Color, sn := 1.1) -> void:
	if bensiz_mi and (k in ["iyi", "tam"] or _oyuncu_uzak()):
		return
	meter.say(yazi, renk, sn)


func _sars(v: float) -> void:
	if not (bensiz_mi and _oyuncu_uzak()):
		Fx.trauma(v)


# ================================================================ halat ve ritim

## Kızağın burnunun yanında, ilk halatçının önünde iki elle halata asılır; kızak yürüdükçe onunla geri geri adımlar
func halata_asil() -> void:
	if on_rope or roller_held or player == null or _hayvanda():
		return
	bensiz(false)
	_once()
	on_rope = true
	_side = 1.0 if sled.to_local(player.global_position).z >= 0.0 else -1.0
	_yuru = -0.6      # E'ye basarken basılı kalan yürüme tuşu sayılmaz
	player.hiz_ver("kizak", 0.0)
	player.show_remote(true)
	player.stow_hands(true)
	_istem("")
	meter.phase = 0.0
	meter._pressed_this = false
	_davul_evre = 0.0
	_ses("cekis", -14.0, 1.1)
	var ileri := player.camera.global_position - player.camera.global_basis.z * 3.0
	var bak := func(k: float): player.face(ileri.lerp(sled.to_global(Vector3(-0.5, 0.55, _side * 0.75)), k))      # iki yumruk ve halat kadrajda
	create_tween().tween_method(bak, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	_hedef_yaz()


func halat_birak() -> void:
	if not on_rope:
		return
	on_rope = false
	_istem("")
	player.release_both()
	player.stow_hands(false)
	player.show_remote(false)
	player.hiz_al("kizak")
	if is_instance_valid(meter):
		meter.enabled = GameState.autotest
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_halat_ser()
	if calisiyor:
		_hedef_yaz()
		player.odak_yenile()


## Halat eldeyken oyuncu kızakla birlikte geri adımlar; yürümek isterse (tuş çeyrek saniye basılı) halatı bırakır
func _halatta(delta: float) -> void:
	if not on_rope:
		return
	if roller_held or player.is_down:
		halat_birak()
		return
	var y := sled.to_global(Vector3(5.75, 0, _side * 1.42))
	var p := player.global_position
	var h := Vector3(y.x, p.y, y.z)
	player.global_position = p.move_toward(h, delta * maxf(2.5, p.distance_to(h) * 7.0))
	var tus := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if absf(tus.x) > 0.3 or tus.y < -0.3:      # geri tuşu halatı bıraktırmaz: asılan geri geri yürür
		_yuru += delta
	else:
		_yuru = maxf(0.0, minf(_yuru, 0.0))
	if _yuru > 0.25:
		halat_birak()


## Çekilen kızağın içinden, yükün altından geçilmez: oyuncu yana itilir. Halatçıların önü açık kalır
func _kizaktan_it(delta: float) -> void:
	if GameState.autotest or player == null or on_rope:
		return
	var p := sled.to_local(player.global_position)
	if p.x < -4.9 or p.x > 6.3 or absf(p.z) >= YARI or absf(p.y) > 3.0:
		return
	var z := move_toward(p.z, YARI if p.z >= 0.0 else -YARI, delta * 7.0)
	var g := sled.to_global(Vector3(p.x, p.y, z))
	player.global_position = Vector3(g.x, player.global_position.y, g.z)


func _basis(good: bool) -> void:
	if not calisiyor:
		return
	basis_n += 1
	if not good and need_roller:      # davul sustu, vakit yok: uyarı yinelenir (çekiş sayılmaz)
		meter.say(_y("cikiyor"), Color("ffb45a"), 2.0)
		return
	if not good:
		meter.say(_y("erken") if meter.phase < RowMeter.WIN_A else _y("gec"), KOTU)
		_asil_hepsi(0.25)
		_ses("gicirti", -16.0, 0.7)
		return
	var mid := (RowMeter.WIN_A + RowMeter.WIN_B) * 0.5
	_cek(absf(meter.phase - mid) < (RowMeter.WIN_B - RowMeter.WIN_A) * 0.2)


## Bir "hey-yap": bölük asılır, kızak ilerler (tam vaktinde daha çok). Kütük öne konmadan çekilirse burnunu gömer, geri kayar
func _cek(tam: bool) -> void:
	_asil_hepsi(1.0)
	if on_rope:
		player.shake(0.06)
	_ses("hey", -4.0, randf_range(0.96, 1.04))
	if need_roller:
		slips += 1
		var tw0 := create_tween()
		_tw_yol = tw0
		tw0.tween_method(_ilerlet, yol, maxf(0.0, yol - 1.0), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_sars(0.45)
		_ses("dusme", -2.0, 0.7)
		_ses("gicirti", -6.0, 0.55)
		_toz(sled.to_global(Vector3(4.6, 0.1, 0)), 1.4)
		_soyle("kaydi", _y("kaydi"), Color("ff5a4a"), 1.6)
		_soz("kayma")
		halat_birak()      # kızak geri kayarken halat elden kurtulur: sıradaki iş kütük
		kaydi.emit()
		return
	var to := minf(yol + float(a["adim"]) * (float(a["tam_carpan"]) if tam else 1.0), float(a["mesafe"]))
	if bensiz_mi:
		bensiz_m += to - yol
	_soyle("tam" if tam else "iyi", _y("tam" if tam else "iyi") % (to - yol), IYI if tam else Color("fff3d6"))
	_ses("cekis", -8.0, randf_range(0.9, 1.1))
	_sars(0.12)
	var tw := create_tween()
	_tw_yol = tw
	tw.tween_method(_ilerlet, yol, to, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for z: float in [-1.1, 1.1]:      # kızağın kayakları, sonra halatçıların topukları toz kaldırır
		_toz(sled.to_global(Vector3(-4.2, 0.1, z)), 0.5)
	for i in 3:
		if not haulers.is_empty():
			var hs: Soldier = haulers.pick_random()["s"]
			_toz(hs.global_position - global_basis.x * 0.35 + Vector3(0, 0.05, 0), 0.32)
	if to >= _next_roller and to < float(a["mesafe"]) - 0.5:
		_next_roller += float(a["kutuk_ara"])
		need_roller = true
		_soyle("cikiyor", _y("cikiyor"), Color("ffb45a"), 2.0)
		tw.tween_callback(_kutuk_cik)
	_hedef_yaz()
	ilerledi.emit(to)


func _ilerlet(m: float) -> void:
	yol = m
	_yerlestir()


func _burun(v: float) -> void:
	_nose = v
	_yerlestir()


func _yerlestir() -> void:
	sled.global_position = yerde(yol)
	sled.rotation.z = -_nose      # önde kütük yokken burun öne eğilir (ön ucu toprağa değer)
	for r in _rollers:
		if is_instance_valid(r) and r.get_parent() == sled:
			r.rotation = Vector3(0, 0, -yol / KUTUK_R)
	_halat_ser()


## Halatların yeri: kızak halkasından halatçıların elleri hizasında (Soldier.rope bu çizgi: eller ona uzanır) sona; oyuncu
## asılıyorsa iki yumruğunun içinden geçer; boş uç son halatçının elinden sarkıp yere iner, ucu kangal
func _halat_ser() -> void:
	if _ropes.size() < 2 or not is_inside_tree():
		return
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var ha := sled.to_global(Vector3(HALKA.x, HALKA.y, side * HALKA.z))
		var hb := sled.to_global(Vector3(HALAT_SON.x, HALAT_SON.y, side * HALAT_SON.z))
		var boy := HALAT_SON.x - HALKA.x
		var p1 := ha
		if Soldier.HALAT:
			p1 = ha.lerp(hb, (5.5 - HALKA.x) / boy)
			p1.y = zemin(p1.x, p1.z) + Soldier.HALAT_Y
			if Soldier.HALAT_GOVDE:
				var son := -INF
				for d: Dictionary in haulers:
					if float(d["side"]) == side:
						son = maxf(son, float(d["fx"]) - yol + float(d["ox"]))
				if son > 0.0:
					hb = ha.lerp(hb, clampf((son + Soldier.HALAT_SON - HALKA.x) / boy, 0.0, 1.0))
			hb.y = zemin(hb.x, hb.z) + Soldier.HALAT_Y
		var kangal := sled.to_global(Vector3(HALAT_SON.x + _kangal.x, 0, side * _kangal.y))
		kangal.y = zemin(kangal.x, kangal.z)
		_coils[i].global_position = kangal
		var bas: Array = [ha] if p1 != ha else []
		var uc := p1
		if on_rope and side == _side:
			var q := sled.to_global(Vector3(5.2, 0, side * 1.13))
			_tutma.global_position = Vector3(q.x, zemin(q.x, q.z) + 1.3, q.z)
			var on := Vector3(0, 0, -0.17)
			var geri := Vector3(0, 0, 0.15)
			player.hold_both(on if side > 0.0 else geri, geri if side > 0.0 else on, _tutma)
			var el := player._hold_both_points()
			bas.append(player.camera.to_global(el[0 if side > 0.0 else 1]))
			bas.append(player.camera.to_global(el[1 if side > 0.0 else 0]))
			uc = ha.lerp(hb, (6.35 - HALKA.x) / boy)
			uc.y = hb.y
		var pts: Array = bas + Stage.sag_points(uc, hb, 0.0 if Soldier.HALAT else 0.03, 10)
		var g := sled.to_global(Vector3(HALAT_SON.x + 0.8, 0, side * 2.0))
		g.y = zemin(g.x, g.z) + 0.04
		if Soldier.HALAT:      # son elden yere sarkarak iner
			if Soldier.HALAT_GOVDE:
				g = hb + (hb - p1).normalized() * 0.75
				g.y = zemin(g.x, g.z) + 0.04
			var bk := hb + (hb - p1).normalized() * (0.3 if Soldier.HALAT_GOVDE else 0.45)
			for t: float in [0.2, 0.4, 0.6, 0.8]:
				pts.append(hb.lerp(bk, t).lerp(bk.lerp(g, t), t))
		pts.append_array([g, kangal + Vector3(0, 0.1, 0)])
		Stage.rope_to(_ropes[i], pts)
		for d: Dictionary in haulers:
			if float(d["side"]) == side:
				# Halatın iki ucu halatçının ebeveynine göre (Soldier.rope): dünya yeri verilince eller kızağın tersine uzanıyordu
				var ust := (d["s"] as Soldier).get_parent_node_3d()
				(d["s"] as Soldier).rope = [ust.to_local(p1), ust.to_local(hb)] if ust else [p1, hb]


func _asil_hepsi(amp: float) -> void:
	for d: Dictionary in haulers:
		var s: Soldier = d["s"]
		var dl := randf_range(0.0, 0.24)
		var am := amp * randf_range(0.78, 1.0)
		if dl < 0.03:
			s.heave = maxf(s.heave, am)
		else:
			get_tree().create_timer(dl, false).timeout.connect(func():
				if is_instance_valid(s):
					s.heave = maxf(s.heave, am))


## Halatçılar kızağı kendi adımlarıyla izler: her biri kendi gecikmesiyle geri adım atar, tabanı her karede zemine basar
func _halatcilar(delta: float) -> void:
	for d: Dictionary in haulers:
		var s: Soldier = d["s"]
		if not is_instance_valid(s) or not s.visible:
			continue
		var fx: float = d["fx"]
		# Kızak durmadan yürürken (hayvan çekiyor) her karede santim santim değil, adım adım izlenir
		if absf(yol - fx) > (CEKICI_ADIM if cekici > 0.0 and not need_roller and not d.get("moving", false) else 0.004):
			if not d.get("moving", false):
				if float(d["wait"]) < 0.0:
					d["wait"] = randf_range(0.02, 0.3)
				d["wait"] = float(d["wait"]) - delta
				if float(d["wait"]) <= 0.0:
					d["moving"] = true
					s.heave = maxf(s.heave, 0.85)       # adım: bacaklar oynar
			if d.get("moving", false):
				fx = move_toward(fx, yol, delta * (1.1 if cekici > 0.0 else 2.6))
				d["fx"] = fx
		else:
			d["moving"] = false
			d["wait"] = -1.0
		s.global_position = yerde(fx + float(d["ox"]), float(d["oz"]))
		Stage.plant_feet(s, _yf)


# ================================================================ davul

func _davulcu_yeri(hemen := false) -> void:
	if _davulcu == null:
		return
	_davul_x = yol + 0.6 if hemen else move_toward(_davul_x, yol + 0.6, get_process_delta_time() * 1.5)
	_davulcu.global_position = yerde(_davul_x, 4.4)
	_davulcu.rotation.y = PI * 0.5 + 0.35      # yüzü çekenlere


## Hazırlık ("hey"), yarım saniye sonra asıl vuruş, yeşilin ortasında. Kütük beklenirken ve halat eldeyken değilse susar
func _davul_vur() -> void:
	if _davul == null or not _davulcu.visible:
		return
	_davulcu_yeri()
	var p := meter.phase
	if bensiz_mi and not need_roller:      # davul bölüğe vurur: asıl vuruş çekişin anında
		p = fposmod(DAVUL_AN - _bensiz_t / BENSIZ_ARA, 1.0)
	elif not meter.enabled or need_roller:
		_davul._t = 1.25
		_davul_evre = p
		return
	var u := fposmod(p - DAVUL_AN, 1.0)
	var hey := fposmod(DAVUL_HEY - DAVUL_AN, 1.0)
	_davul._t = 1.0 + 0.5 * u / hey if u < hey else 1.5 + 0.5 * (u - hey) / (1.0 - hey)
	if _davul_evre < DAVUL_HEY and p >= DAVUL_HEY:
		_ses("davul", -16.0, 1.6)
	if _davul_evre < DAVUL_AN and p >= DAVUL_AN:
		_ses("davul", -6.0, randf_range(0.97, 1.03))
	_davul_evre = p


# ================================================================ makara kütüğü

## Çıkan kütük yerde, kimse almamış
func kutuk_yerde() -> bool:
	return calisiyor and need_roller and not roller_held and not yardimci_tasiyor and is_instance_valid(free_roller) and free_roller.visible


## En arkadaki kızağın altından yuvarlanıp çıkar, öbür ikisi bir yer geri kayar, burun öne eğilir. Halat elde kalır: yürüyen
## bırakır, kütüğe koşar; dinlemeyip bir daha çeken kızağı kaydırır
func _kutuk_cik() -> void:
	if _rollers.is_empty():
		return
	var r: Node3D = _rollers.pop_front()
	if on_rope:
		_istem(_y("e_birak"))
	_soz("kutuk", true)
	var tw := create_tween().set_parallel()
	tw.tween_property(r, "position:x", -5.4, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "rotation:z", r.rotation.z + 9.0, 0.7)
	for i in _rollers.size():
		tw.tween_property(_rollers[i], "position:x", KUTUK_YERI[i], 0.7)
	tw.tween_method(_burun, _nose, 0.035, 0.7)
	tw.chain().tween_callback(func():
		# Yere düşen kütük kızaktan ayrılır, dünyada kalır (kızak ilerlese de yerinde)
		var xf := r.global_transform
		sled.remove_child(r)
		add_child(r)
		r.global_transform = xf
		r.global_position.y = zemin(r.global_position.x, r.global_position.z) + KUTUK_R
		Props.interactable(r, "kizak_kutuk" + _no, Vector3(1.0, 1.0, 3.2), Vector3.ZERO)
		free_roller = r
		_ses("dusme", -10.0, 1.3)
		_hedef_yaz()
		kutuk_cikti.emit())


func _kutuk_kaldir() -> void:
	free_roller.visible = false
	for c in free_roller.get_children():
		if c is StaticBody3D:
			c.queue_free()


func _kutuk_al() -> void:
	if not kutuk_yerde():
		return
	halat_birak()
	bensiz(false)
	_once()
	roller_held = true
	_kutuk_kaldir()
	_elde = YukTasi.al(player, "kutuk")
	_istem("")
	_hedef_yaz()


var _elde: Node3D


func _yuk_birak() -> void:
	if is_instance_valid(_elde):
		_elde.birak()
	_elde = null
	roller_held = false


## Oyuncu elindeki kütüğü önüne bırakır (kızağın önüne değil): yeniden alınabilir, yardımcı da alabilir
func kutuk_dusur() -> void:
	if not roller_held or not is_instance_valid(free_roller):
		return
	_yuk_birak()
	var p := player.global_position - player.global_basis.z * 0.9
	free_roller.global_position = Vector3(p.x, zemin(p.x, p.z) + KUTUK_R, p.z)
	free_roller.visible = true
	Props.interactable(free_roller, "kizak_kutuk" + _no, Vector3(1.0, 1.0, 3.2), Vector3.ZERO)
	_ses("dusme", -10.0, 1.3)
	_hedef_yaz()


func _kutuk_birak() -> void:
	var bas := Transform3D.IDENTITY
	if is_instance_valid(_elde) and not GameState.autotest:      # elden iner, sonra kızağın altına yuvarlanır
		bas = _elde.yer()
	_yuk_birak()
	_kutuk_koy(bas)
	_istem("")      # "kütüğü öne koy" ekranda kalıyordu; bakılan yerin yeni istemi hemen yazılır
	player.odak_yenile()
	if not _kondu_soz:
		_kondu_soz = true
		_soz("kondu")


## Kütük kızağın önüne kondu (oyuncu ya da yardımcı): kızak yeniden çekilir
func _kutuk_koy(bas := Transform3D.IDENTITY) -> void:
	need_roller = false
	if on_rope:
		_istem("")
	rollers_set += 1
	_kutuk_gir(free_roller, bas)
	free_roller = null
	_ses("dusme", -8.0, 1.2)
	_soyle("kondu", _y("kondu"), IYI, 1.4)
	_hedef_yaz()
	kutuk_kondu.emit()


func _kutuk_gir(r: Node3D, bas: Transform3D) -> void:
	r.visible = true
	if r.get_parent():
		r.get_parent().remove_child(r)
	sled.add_child(r)
	for c in r.get_children():
		if c is StaticBody3D:
			c.queue_free()                    # yerde alınma alanı: artık kızağın altında
	r.position = Vector3(5.8, KUTUK_R, 0)
	r.rotation = Vector3.ZERO
	_rollers.append(r)
	if bas != Transform3D.IDENTITY:      # elden, omuzdan yere iner, sonra kızağın altına yuvarlanır
		r.global_transform = bas.orthonormalized()
		var ti := r.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		ti.tween_property(r, "position", Vector3(5.8, KUTUK_R, 0), 0.45)
		ti.tween_property(r, "rotation", Vector3.ZERO, 0.45)
		await ti.finished
		if not is_instance_valid(r):
			return
	var tw := create_tween().set_parallel()
	tw.tween_property(r, "position:x", KUTUK_YERI[_rollers.size() - 1], 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "rotation:z", 7.0, 0.6)
	tw.tween_method(_burun, _nose, 0.0, 0.6)


## Kütük arkada bekliyor, oyuncu almıyor: yardımcı omuzlayıp öne götürür. Oyuncu ondan önce alırsa bırakır
func _yardimci_kutuk() -> void:
	if yardimci == null or _yardimci_is or not kutuk_yerde():
		return
	_yardimci_is = true
	await _yardimci_git([free_roller.global_position + global_basis * Vector3(0.2, 0, 1.9)], 2.4)
	if kutuk_yerde():
		yardimci_tasiyor = true
		_kutuk_kaldir()
		YukTasi.omuzla(yardimci, "kutuk")
		_hedef_yaz()
		await _yardimci_git([yerde(yol - 3.0, 3.0), yerde(yol + 5.6, 2.5)], 1.7)
		Stage.face(yardimci, sled.to_global(Vector3(5.6, 0, 0)))
		var y := yardimci.drop_carry()
		var bas := y.global_transform if y else Transform3D.IDENTITY
		if y:
			y.queue_free()
		yardimci_tasiyor = false
		if calisiyor and need_roller:
			_kutuk_koy(bas)
	await _yardimci_git([yerde(yol - 3.0, 3.2)])
	yardimci.face_toward(sled.global_position)
	_yardimci_is = false


func _yardimci_git(noktalar: Array, hiz := 1.9) -> void:
	for p: Vector3 in noktalar:
		await Stage.walk_on_ground(yardimci, p, _yf, hiz)


# ================================================================ etkileşim ve yazı

func _etkin() -> bool:
	return _gorunur and not bitti and (calisiyor or a["kendiliginden"])


func _odak(id: String) -> void:
	if not _etkin():
		return
	var k := ""
	if id == "kizak_kutuk" + _no and kutuk_yerde():
		k = "e_al"
	elif id in ["kizak_on" + _no, "kizak_halat" + _no]:
		if roller_held:
			k = "e_koy"
		elif not on_rope and not need_roller and not GameState.autotest and not _hayvanda():
			k = "e_asil"      # kütük öne konmadan halat işe yaramaz: istem oyuncuyu kütükten ayırıyordu
	# Bölümün kendi odak işleyicisi aynı anda istemi silebilir: yazı onlardan sonra konur
	if k != "":
		_istem.call_deferred(_y(k))
	elif _istem_yazi != "" and hud and hud.prompt_text() == _istem_yazi and not on_rope:
		_istem("")


func _kullan(id: String) -> void:
	if not _etkin():
		return
	if id == "kizak_kutuk" + _no:
		_kutuk_al()
	elif id in ["kizak_on" + _no, "kizak_halat" + _no]:
		if roller_held:
			_kutuk_birak()
		elif not need_roller and not on_rope and not GameState.autotest and not _hayvanda():
			basla()
			halata_asil()


## Görev yazısı işin o anki hâlinden. Halat eldeyken gidilecek yer yok: işaret oyuncuyu halattan ayırıyordu
func _hedef_yaz() -> void:
	if not calisiyor or (cekici_bekle and not need_roller):      # hayvan gelirken yazıyı bölüm koyar
		return
	_son_kalan = ceili(float(a["mesafe"]) - yol)
	if need_roller and roller_held:
		_hedef(_y("kutuk_koy"), sled.to_global(Vector3(5.3, 0.8, 0)))
	elif yardimci_tasiyor:
		_hedef(_y("yardimci"), sled.to_global(Vector3(5.3, 0.8, 0)))
	elif bensiz_mi:
		_hedef(_kalanli("bensiz", "cek"), sled.global_position + Vector3(0, 2.0, 0))
	elif cekici > 0.0 and need_roller and is_instance_valid(free_roller):
		_hedef(_y("cekici_kutuk") if _y("cekici_kutuk") != "" else _y("kutuk"), free_roller.global_position + Vector3(0, 0.6, 0))
	elif cekici > 0.0:
		_hedef(_kalanli("cekici", "cek"))
	elif need_roller:
		_hedef(_y("kutuk"), free_roller.global_position + Vector3(0, 0.6, 0) if is_instance_valid(free_roller) else sled.to_global(Vector3(-5.4, 0.8, 0)))
	elif not on_rope and not GameState.autotest:
		_hedef(_y("asil"), sled.to_global(Vector3(5.5, 1.2, 1.5 if player == null or sled.to_local(player.global_position).z >= 0.0 else -1.5)))
	else:
		_hedef(_kalanli("cek", "cek"), sled.global_position + Vector3(0, 2.0, 0) if GameState.autotest else null)


## Bölüm araya kendi yazısını koyduysa kızağın hedef satırını geri getirir
func hedef_tazele() -> void:
	_hedef_yaz()


## Kalan metreyi yazan hedef satırı; k boşsa yedek
func _kalanli(k: String, yedek: String) -> String:
	var s := _y(k) if _y(k) != "" else _y(yedek)
	return s % maxi(0, _son_kalan) if s.contains("%d") else s


func _hedef(yazi: String, at: Variant = null) -> void:
	if hud == null or not a["hedef_yaz"]:
		return
	var al: Callable = a["hedef_al"]
	if al.is_valid():
		al.call(yazi, at)
	else:
		hud.set_objective(yazi, at)


func _istem(yazi: String) -> void:
	_istem_yazi = yazi
	if hud:
		hud.set_prompt(yazi)


func _y(k: String) -> String:
	return tr(String((a["yazi"] as Dictionary).get(k, "")))


func _soz(k: String, kes := false) -> void:
	var s: Array = (a["soz"] as Dictionary).get(k, [])
	if hud and s.size() >= 2:
		hud.bark(s[0], s[1], float(s[2]) if s.size() > 2 else 3.0, kes)


func _ses(k: String, db: float, perde := 1.0) -> void:
	var s: String = (a["ses"] as Dictionary).get(k, "")
	if s != "" and bensiz_mi:      # bölük ötede çekiyor: ses kızaktan gelir
		Audio.sfx_at(s, sled, db + 4.0, perde)
	elif s != "":
		Audio.sfx(s, db, perde)


func _toz(p: Vector3, boy: float) -> void:
	Vfx.dust(self, to_local(p), boy)
