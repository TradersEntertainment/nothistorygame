extends Node3D
## 1815, ÜÇ SEKME: Büro'nun 1815 kapısının ardındaki kısa bölüm (scripts/kapi_bolumu.gd açar, kapatır).
##   Waterloo sabahı, oyuncu Tolga, Nihat yanında (senaryo: sonuc/NAPOLYON_SENARYO_2.md). Tolga çamura düşer, Nihat iner; sekiz tüfek
##   doğrulur, ıslak barut ateş almaz. İmparatorun topunu çamurdan çıkarır, üç sekmeyi su dolu tekerlek izlerinde yaptırır, saldırı erken
##   başlar; ıslak barutla imparatoru çamura bulayıp sapmayı düzeltir, saat dolana dek bekler, ilk topu atar.
## Yerleşim scripts/kum/bolum/uc_sekme_1815.json belgesinden okunur: noktalar (top, sandalye, kapi…), "su_*" birikintiler, "tumsek_*" tümsekler.
## Çarpışma, yaralı ve ölü gösterilmez.

const Belge := preload("res://scripts/kum/belge.gd")
const Yukleyici := preload("res://scripts/kum/yukleyici.gd")
const Camur := preload("res://scripts/level/camur.gd")
const TopIsi := preload("res://scripts/combat/top_isi.gd")
const SahraTopu := preload("res://scripts/combat/sahra_topu.gd")
const FitilCubugu := preload("res://scripts/level/fitil_cubugu.gd")
const Efekt := preload("res://scripts/kum/birlik_efekt.gd")
const BuroKapisi := preload("res://scripts/acikdunya/buro_kapisi.gd")
const TufekHatti := preload("res://scripts/kum/birlik_hat.gd")
const ZeminParca := preload("res://scripts/kum/zemin_parca.gd")
const IkiKisiTasi := preload("res://scripts/level/iki_kisi_tasi.gd")
const Veri := preload("res://scripts/kum/birlik_veri.gd")
const Canli := preload("res://scripts/kum/varlik_canli.gd")
const BayrakDalga := preload("res://scripts/level/bayrak_dalga.gd")
const SahaCevre := preload("res://scripts/level/saha_cevre.gd")
const Karsilasma := preload("res://scripts/level/nisan_karsilasma.gd")
const Refakat := preload("res://scripts/level/refakat.gd")
const Eslikci := preload("res://scripts/npc/eslikci.gd")
const Konusmacilar := preload("res://scripts/veri/konusmacilar.gd")
const KapiUgrak := preload("res://scripts/level/kapi_ugrak.gd")
const BakisYardimi := preload("res://scripts/player/bakis_yardimi.gd")

const YERLESIM := "res://scripts/kum/bolum/uc_sekme_1815.json"
const KAPI_AYAR := {"yil": "1815", "ambiyans": "amb_wall_day", "muzik": "", "adim": "mud", "modeller": ["tahta_sandalye_1977"],
	"dosyalar": ["res://assets/models/g/kadro/napolyon.glb", "res://assets/models/g/kadro/fr_piyade.glb", "res://assets/models/g/esya/esya_fr_top_12lik.glb"]}

const TO := "SPK_TOLGA"
const NI := "SPK_NIHAT"
const NA := "SPK_NAPOLEON"
const CA := "SPK_FR_CAVUS"
const ER := "SPK_FR_ER"
## SÖZLER: an → [[konuşan, anahtar], …]. Yazı yalnız çeviri dosyasındadır: söz değişince burada bir şey değişmez. Çeviride olmayan satır
## atlanır; K16_01 yoksa (metin daha onaylanmadı) kapı zaten içeri çekmez, yalnız bakılır.
const SOZ := {
	"kapida": [[TO, "K16_01"], [NI, "K16_02"]],
	"cekilirken": [[TO, "K16_03"], [NI, "K16_04"]],
	"dustu": [[TO, "K16_05"], [NI, "K16_06"], [TO, "K16_07"], [NI, "K16_08"]],
	"dur": [[CA, "K16_09"], [TO, "K16_10"], [CA, "K16_11"], [TO, "K16_12"]],
	"soru": [[ER, "K16_13"], [TO, "K16_14"], [NI, "K16_15"]],
	"kimlik": [[NI, "K16_16"]],
	"nisan": [[CA, "K16_17"], [TO, "K16_18"], [NI, "K16_19"], [TO, "K16_20"], [NI, "K16_21"]],
	"sec0": [[NI, "K16_22A"]], "sec1": [[TO, "K16_22B"]], "sec2": [[CA, "K16_22C"]],
	"ates": [[CA, "K16_23"]],
	"ciliz": [[ER, "K16_24"], [NI, "K16_25"], [CA, "K16_26"]],
	"yol": [[TO, "K16_27"], [NI, "K16_28"], [ER, "K16_29"], [TO, "K16_30"], [NI, "K16_31"]],
	"karsila": [[NA, "K16_32"], [CA, "K16_33"], [NA, "K16_34"], [NI, "K16_35"]],
	"it_tut": [[TO, "K16_36"]], "it_ilk": [[NI, "K16_37"]], "it_kay": [[TO, "K16_38"], [NI, "K16_39"]],
	"kural": [[NA, "K16_40"]],
	"saplandi": [[NA, "BUR_FG_NAP_4"], [TO, "K16_41"], [NI, "K16_42"]],
	"bos1": [[TO, "K16_43"]], "bos2": [[TO, "K16_44"]], "suya": [[NI, "K16_45"]], "sekiyor": [[TO, "K16_46"]],
	"batti": [[NA, "BUR_AMB_G1_3_2"]], "cok_atis": [[NA, "BUR_AMB_G1_5_2"]], "bes_sekme": [[NA, "BUR_AMB_G1_2_3"]], "omuz": [[NA, "BUR_FG_NAP_4"]],
	"sekti": [[NA, "K16_47"]], "suda": [[NI, "K16_48"]], "yakindan": [[NA, "K16_49"]],
	"sapma": [[NI, "K16_50"]], "duzelt": [[TO, "K16_51"], [NI, "K16_52"]],
	"fikir": [[TO, "K16_53"]], "sapka": [[TO, "K16_54"], [NI, "K16_55"]], "islak": [[NA, "K16_56"]],
	"bekle": [[NI, "K16_57"]], "mide": [[NA, "BUR_AMB_G1_6_1"]],
	"er": [[ER, "K16_58"], [TO, "K16_59"], [ER, "K16_60"], [NI, "K16_61"], [TO, "K16_62"], [NI, "K16_63"]],
	"kurudu": [[NA, "K16_64"], [NI, "K16_65"]], "kalk": [[CA, "K16_66"], [ER, "K16_67"]],
	"koridorda": [[TO, "K16_68"], [NI, "K16_69"]],
	"kabinde": [[NI, "K16_70"], [TO, "K16_71"], [NI, "K16_72"], [TO, "K16_73"], [NI, "K16_74"]],
}
## Söz başlarken oynayan jest: anahtar → [kişinin değişken adı, jest] ya da [kişi, "bak", kime]; saftaki er gövdesini çevirmez, yalnız
## başını çevirir: [talimi, "goz", kime]
const JEST := {
	"K16_08": ["nihat", "hat"], "K16_09": ["cavus", "point"], "K16_11": ["cavus", "shrug"], "K16_13": ["er_t", "goz", "cavus"],
	"K16_15": ["nihat", "bak", "pl"], "K16_19": ["nihat", "nod"], "K16_21": ["nihat", "bak", "hat"], "K16_22C": ["cavus", "point"],
	"K16_24": ["er_t", "goz", "cavus"], "K16_25": ["nihat", "write"], "K16_26": ["cavus", "wave"], "K16_28": ["nihat", "bak", "pl"], "K16_29": ["er", "bak", "pl"],
	"K16_32": ["nap", "bak", "pl"], "K16_33": ["cavus", "bow"], "K16_34": ["nap", "point"], "K16_35": ["nihat", "offer"], "K16_39": ["nihat", "write"],
	"K16_40": ["nap", "point"], "BUR_FG_NAP_4": ["nap", "nod"], "K16_42": ["nihat", "write"], "K16_47": ["nap", "cheer"], "K16_48": ["nihat", "shrug"],
	"K16_49": ["nap", "point"], "K16_52": ["nihat", "nod"], "K16_56": ["nap", "shrug"], "K16_57": ["nihat", "nod"], "K16_60": ["er", "nod"],
	"K16_58": ["nihat", "bak", "er"], "K16_59": ["er", "bak", "pl"], "K16_62": ["nihat", "bak", "pl"],
	"K16_64": ["nap", "point"], "K16_65": ["nihat", "nod"], "K16_66": ["cavus", "point"], "K16_67": ["er", "shrug"],
}
## Aynı sözde dinleyenin tepkisi (jest gibi, sözün ortasında)
const TEPKI := {"K16_58": ["nihat", "nod"], "K16_60": ["nihat", "nod"], "K16_62": ["er", "nod"], "K16_63": ["er", "bak", "nihat"]}
const TEPKI_SN := 1.5
const DIZ := 0.48                  # doğrulmanın yarısı: dizlerinin üstünde
const HAT_SAYI := 8
const ER_SIRA := 7                 # konuşan er: tüfeği "pıf" eden (sağ baş, çavuşun yanı)
const YOL := [Vector3(-9.0, 0, 9.5), Vector3(-3.0, 0, 9.8), Vector3(2.2, 0, 8.6), Vector3(5.6, 0, 6.6)]      # çavuşun yolu: su kıyısından topun arkasına; sonunda yana çekilir, imparatorun önünü kapatmaz
const CAVUS_IS := Vector3(8.6, 0, 5.6)      # teslim ettikten sonra durduğu yer
const NIHAT_YER := {"basta": Vector3(1.25, 0, -2.0), "kimlik": Vector3(0.85, 0, -2.35),      # düşülen noktaya göre
	"it": Vector3(2.7, 0, 3.7), "top": Vector3(2.6, 0, 4.4)}      # sahanın yereli
const NIHAT_ACI := [27.0, -27.0, 32.0, -32.0, 23.0, -23.0]      # saatin başındaki oyuncudan bakınca er ile Nihat'ın arası (derece): ikisi de kadrajda, üst üste binmez
const NIHAT_UZAK := [3.1, 2.8, 3.5]            # ve uzaklığı (m); yer boş değilse sıradaki
const SAATTE_GOZ := 1.22            # er oturunca oyuncu da masaya dayanıp eğilir: göz hizası (m)
const KISISEL := 2.1                # taşınan sandalye oyuncuya bundan yakın geçmez (m)
const SAAT_IN := Vector3(-0.08, -0.17, 0.02)      # söz sırasında saat aşağı iner: konuşanın yüzü açılır
const HAT_TOPTA := Vector3(-7.3, 0, 0.9)      # saat dolarken hattın yeni yeri: topun solu, tarlaya dönük; konuşan er topa en yakın uçta
const CAVUS_TOPTA := Vector3(-5.9, 0, 3.3)     # çavuş hattın arkasında: eri örtmez
const ANAHTAR := Vector3(0.0118, -0.0092, 0.002)      # kurma anahtarı kadranın sağ altındaki delikte (dönemin saatleri kadrandan kurulur): ibreler ve rakamlar açık
const ER_OTURUR := Vector3(4.0, 0, 3.7)       # er saatin başındaki oyuncunun yanına oturur
## Konuşana bakış: konuşan → görüş açısı çarpanı (küçük: yaklaşır). Karşılaşmada hepsi, imparatorun önünde yalnız o
const YAKIN := {CA: 0.80, ER: 0.74, NI: 0.84, NA: 0.72, TO: 0.86}
## Toplardan ve arabalardan kalan tekerlek izleri (saha yereli: x, z → x, z)
const TEKERLEK := [[-34.0, 17.0, -17.0, 11.5], [-17.0, 11.5, -4.0, 11.0], [-4.0, 11.0, 0.2, 7.4], [-14.0, 15.0, -13.2, 1.0], [-13.2, 1.0, -15.5, -13.0],
	[0.2, 7.4, 0.35, 5.2], [-3.0, 13.0, 14.0, 9.0], [14.0, 9.0, 34.0, 11.0], [9.4, 12.5, 8.6, -6.0]]
const ELDE_CAMUR := {"renk": Vector3(0.125, 0.090, 0.060), "leke": 1.0, "sinir": Vector2(-0.02, 0.03), "yalniz": "kol_model"}      # düştükten sonra oyuncunun elleri
const ARA := 0.75                  # 11.15: anahtar durur, konuşulur

const IT_YER := Vector3(0.86, 0, 1.38)      # topun yerelinde: sağ tekerin arkası, oyuncu burada iter
const IT_SOL := Vector3(0.31, 0.98, 0.70)      # sol el kundağın yanağında
const NISAN_YON := 14.0           # derece: namlu iki yana bu kadar döner
const YARDIM_ATIS := 3            # bu kadar boş atıştan sonra flama dikilir
const YARDIM := {3: [7.0, 5.0], 6: [5.0, 2.0]}      # boş atış → namlunun kalan oynama payı [yan, yükseklik]: topçular kabaca ayarlar
const SAAT := Vector2(630.0, 690.0)      # 10.30 → 11.30 (dakika)
const MASA_SAAT := Vector3(0.42, 0.781, 0.16)      # masanın yerelinde
const TORBA_ELDE := Vector3(0, -0.11, -0.56)      # iki avuçta: kameranın yereli (Player.iki_kolla)
const TORBA_SUDA := Vector3(0.0, -0.10, -0.74)       # göz çömelip suya bakarken
const TORBA_YON := 0.07                              # avuçta hafif çapraz (radyan)
const GULLE_ELDE := Vector3(0, -0.115, -0.52)
const SAAT_SN := 9.0               # anahtarı bu kadar çevirince bir saat geçer
const BATIK := 0.26                # topun çamura gömülü derinliği (m)
const ISLAK_GUC := 0.23           # ıslak barutun gücü

var kapi: Node                    # kapi_bolumu.gd
var pl: Player
var hud: Hud
var belge: KumBelge
var saha: KumSahne
var camur: Node3D
var dunya: Node3D                 # efektlerin ebeveyni: saha uzağa kurulur, bu düğümün yereli dünyadır (Vfx yerel konum bekler)
var top: Node3D
var crew: CannonCrew
var buro: Node3D
var hat: Node3D
var kol: Node3D
var nap: Person
var soult: Person
var drouot: Person
var cavus: Person
var topcular: Array[Person] = []
var nihat: Person                 # sahadaki Nihat (Büro'daki uyur)
var nihat_e: Node                 # eslikci.gd
var er: Person                    # konuşan er
var er_t: Node                    # onun talimi
var karsi: Node                   # nisan_karsilasma.gd
var refakat: Node                 # refakat.gd
var _ayri: Array[Dictionary] = []      # saftan ayrılanlar (hat.ayir)
var _sira: Array[String] = []     # sırada bekleyen akan sözler
var _suya := false
var _ara_oldu := false
var sandalye: Node3D
var tasiyici: Node3D
var an := ""                      # süren an (deneme ve ipucu okur)
var atis := 0
var bos_atis := 0
var en_iyi := 0
var son := 0                      # son atışın sekmesi
var barut_islak := false
var _bitti := false
var _an_t := 0.0
var _ipucu: Array = []            # [[sn, yazı anahtarı], …] bu anın ipuçları
var _ipucu_yazi := ""             # ekrandaki son ipucu
var _basili := 0.0
var _dal: Node3D
var _torba: Node3D
var _yuru := false
var _isaret: Array[Node3D] = []
var saat: Node3D                  # masadaki cep saati
var batarya: Array[Node3D] = []   # hattaki öbür toplar (x sırasıyla)
var _gunes: DirectionalLight3D
var _cubuk: Node3D                # oyuncunun elindeki fitil çubuğu
var _camurlu: Array[ShaderMaterial] = []
var atla := ""                    # deneme: bu andan başla (sahayı öncekiler oynanmış gibi kurar)


static func ortam() -> Environment:
	var h := Node3D.new()
	var r: Dictionary = preload("res://scripts/kum/hava.gd").kur(h, {"saat": 9.5, "hava": "bulutlu", "sis": 0.05})
	var e := (r["ortam"] as WorldEnvironment).environment.duplicate(true) as Environment
	h.free()
	return e


## Bölüm bağlaması: chapter3 tek satırla çağırır
static func kapi_ayari(ek := {}) -> Dictionary:
	return KAPI_AYAR.merged({"ortam": ortam, "saha": func(k: Node) -> Node3D:
		var s: Node3D = (load("res://scripts/uc_sekme_1815.gd") as GDScript).new()
		s.name = "UcSekme1815"
		s.set("kapi", k)
		return s,
		"donus_bak": Vector3(-0.6, 0.0, -58.0)}, true).merged(ek, true)      # kapıdan çıkınca koridordaki izleri görür


## Bölüm 17: asansöre yürürken isteğe bağlı uğrak. Dönüşte izler ıslanır, minyatürde küçük bir er eğilmiş durur
static func ugrak_kur(host: Node3D, p_buro: Node3D, o: Player, h: Hud, nihat_: Person, ek := {}) -> Node:
	var izler := izleri_kur(p_buro)
	var u: Node = KapiUgrak.kur(host, p_buro, o, h, nihat_, kapi_ayari({"donus_bak": null, "sozler": {"kapida": SOZ["kapida"], "cekilirken": SOZ["cekilirken"],
		"koridorda": SOZ["koridorda"], "kabinde": SOZ["kabinde"]}}).merged(ek, true))
	if u.kapi:
		u.kapi.connect("cikildi", func(s: Dictionary) -> void:
			for iz in izler:
				iz.islak = 1.0
			if bool(s.get("bitti", false)):
				_kucuk_er(kapi_yeri(p_buro)))
	return u


static func kapi_yeri(p_buro: Node) -> Node3D:
	for st: Node3D in p_buro.get_tree().get_nodes_in_group("kapi_sahnesi"):
		if String(st.get_meta("yil", "")) == String(KAPI_AYAR["yil"]) and p_buro.is_ancestor_of(st):
			return st
	return null


## Koridorda kapıdan asansöre uzanan iki çift kurumuş çamurlu iz, biri kundura, biri lastik taban: kapıdan iki kişi çıkmış
static func izleri_kur(p_buro: Node3D) -> Array:
	var st := kapi_yeri(p_buro)
	if st == null:
		return []
	var son := Vector3(-1.9, 0.0, -34.0)
	var p: Vector3 = p_buro.to_local(st.global_position)
	var yan := signf(p.x)
	var out := []
	for q: Array in [["kundura", 0.0, 1815], ["spor", 0.52, 1444]]:      # taban, yana kayma (m), tohum
		var k := -yan * float(q[1])
		out.append(preload("res://scripts/level/camurlu_iz.gd").kur(p_buro, [Vector3(yan * 1.75, 0, p.z + absf(k) * 0.6), Vector3(yan * 1.0 + k, 0, lerpf(p.z, son.z, 0.05)),
			Vector3(yan * 0.45 + k, 0, lerpf(p.z, son.z, 0.35)), Vector3(lerpf(yan * 0.45, son.x, 0.5) + k, 0, lerpf(p.z, son.z, 0.85)), son + Vector3(0, 0, k)],
			{"tohum": q[2], "taban": q[0], "zemin": func(r: Vector3) -> float: return 0.034 if absf(r.x) < 0.76 else 0.0}))      # koridor kiliminin üstü
	return out


const KUCUK_ER := {"yer": Vector3(0.10, 0.02, 0.36), "olcek": 0.23}      # kapı sahnesinin yereli

static func _kucuk_er(st: Node3D) -> void:
	if st == null:
		return
	var p := Canli.kisi_yap(st, "fr_piyade", 77)
	for m in ["no_talk", "no_chat", "no_yield"]:
		p.set_meta(m, true)
	p.position = KUCUK_ER["yer"]
	p.scale = Vector3.ONE * float(KUCUK_ER["olcek"])
	p.set_activity("crouch")


# ---------------------------------------------------------------- kuruluş

func hazirla() -> void:
	pl = get_tree().get_first_node_in_group("player") as Player
	hud = get_tree().get_first_node_in_group("hud") as Hud
	belge = Belge.oku(YERLESIM)
	dunya = Node3D.new()
	dunya.name = "Dunya"
	dunya.top_level = true
	add_child(dunya)
	dunya.global_transform = Transform3D.IDENTITY
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, 38, 0)
	g.light_color = Color("eef0ee")
	g.light_energy = 0.62
	g.shadow_enabled = true
	g.shadow_blur = 2.0
	g.directional_shadow_max_distance = 45.0
	add_child(g)
	_gunes = g
	_zemin()
	saha = Yukleyici.new()
	saha.name = "Saha"
	add_child(saha)
	saha.kur(belge)
	for v: Dictionary in belge.varliklar:
		var d := saha.varlik_adli(String(v.get("ad", "")))
		if d:
			d.position.y = camur._y(v["konum"].x, v["konum"].z) + (v["konum"] as Vector3).y
	SahaCevre.kur(self, "res://scripts/kum/bolum/waterloo_cevre.json", func(x: float, z: float) -> float: return camur._y(x, z))
	await get_tree().process_frame
	_top_kur()
	_batarya_kur()
	await get_tree().process_frame
	_kisiler()
	_saat_kur()
	buro = BuroKapisi.kur(self, global_transform * _n("kapi"), "", {"yil": "1977", "toprak": Color("4a3826")})
	buro.girdi.connect(func(_y: Node) -> void: _cik())
	await get_tree().process_frame
	pl.global_position = to_global(_n("dusus").origin) + Vector3(0, 0.05, 0)
	pl.velocity = Vector3.ZERO
	pl.face(to_global(_n("hat").origin) + Vector3(0, 1.3, 0))
	pl.eye_height = 0.34
	pl.camera.rotation.z = 0.32
	nihat_e = Eslikci.kur(self, nihat, pl)
	nihat_e.yasak.append(_top_onu)
	nihat_e.yerinde(nihat.global_position, pl)


func _zemin() -> void:
	var su: Array = []
	var tum: Array = []
	for t: Dictionary in belge.tetikler:
		var ad := String(t["ad"])
		var p: Vector3 = t["konum"]
		var b: Vector3 = t["boyut"]
		if ad.begins_with("su_"):
			su.append({"c": Vector2(p.x, p.z), "yari": Vector2(b.x, b.z) * 0.5, "yaw": t["yaw"], "derin": 0.12, "kose": 0.95 if ad.begins_with("su_iz") else 0.8})
		elif ad.begins_with("tumsek_"):
			tum.append({"c": Vector2(p.x, p.z), "r0": b.x * 0.5, "r1": b.z * 0.5, "h": p.y})
	var ortak: Dictionary = ZeminParca.tablo("zemin")["camur_1815"]["ayar"]      # sırtlar, dalga, ayak izi: Kum Havuzu'yla aynı kayıt (kum/veri/zeminler.json)
	camur = Camur.kur(self, Vector3.ZERO, ortak.merged({"su": su, "tumsek": tum, "tekerlek": TEKERLEK}, true))


## Belgedeki nokta, zemine oturmuş (sahanın yerelinde)
func _n(ad: String) -> Transform3D:
	for n: Dictionary in belge.noktalar:
		if String(n["ad"]) == ad:
			var p: Vector3 = n["konum"]
			return Transform3D(Basis(Vector3.UP, deg_to_rad(float(n["yaw"]))), Vector3(p.x, camur._y(p.x, p.z) + p.y, p.z))
	push_error("1815 nokta yok: " + ad)
	return Transform3D.IDENTITY


func _kisi(model: Array, nokta: String, tohum: int, ata: Node3D = self) -> Person:
	var ad := ""
	for m: String in model:
		if preload("res://scripts/npc/g_deri_esleme.gd").var_mi(m):
			ad = m
			break
	var p := Canli.kisi_yap(ata, ad, tohum)
	var t := _n(nokta)
	if ata == self:
		p.transform = t
	return p


func _kisiler() -> void:
	preload("res://scripts/kum/donem.gd").konusanlar_ver(self, "1815")
	# Napolyon sandalyenin üstünde: ikisi tek düğüm, birlikte batar ve taşınır
	sandalye = Node3D.new()
	sandalye.name = "Sandalye"
	add_child(sandalye)
	sandalye.transform = _n("sandalye")
	GModel.koy(sandalye, "tahta_sandalye_1977", Vector3.ZERO, 0.0, {"boy": 0.92})
	nap = _kisi(["napolyon"], "sandalye", 1769, sandalye)
	nap.position = Vector3(0, 0.45, 0.02)
	nap.set_meta("spk", "SPK_NAPOLEON")
	preload("res://scripts/npc/esya_ustunde.gd").kur(nap)      # ayakları oturağa basar, sandalyenin içinden yere uzanmaz
	soult = _kisi(["fr_subay", "fr_subay1", "fr_piyade"], "soult", 1769 + 1)
	drouot = _kisi(["fr_subay1", "fr_topcu", "fr_piyade"], "drouot", 1774)      # topçunun generali; yüzü Soult'unkiyle aynı olmasın
	drouot.set_meta("spk", "SPK_DROUOT")
	cavus = _kisi(["fr_cavus", "fr_piyade"], "cavus", 77)
	cavus.set_meta("spk", CA)
	for i in 3:
		topcular.append(_kisi(_topcu(i), "topcu%d" % (i + 1), 300 + i * 17))
	nihat = Person.new(Konusmacilar.KISI[NI]["gorunus"])      # Büro'dakinin aynısı, üstü başı temiz
	nihat.name = "NihatSahada"
	add_child(nihat)
	nihat.set_meta("spk", NI)
	nihat.set_meta("eller_onde", "iki")      # dinlerken elleri önünde bağlı; konuşurken, yürürken, elinde eşya varken kendiliğinden çözülür
	nihat.position = _yer(_n("dusus").origin + NIHAT_YER["basta"])
	for p: Person in [nap, soult, drouot, cavus, nihat] + topcular:
		for m in ["no_talk", "no_chat", "no_yield"]:
			p.set_meta(m, true)
	hat = TufekHatti.kur(self, {"sayi": HAT_SAYI, "aralik": 0.72, "islak": 1.0, "sungu": true, "sonuc": ["cit", "cit", "cit", "cit", "cit", "cit", "cit", "ciliz"], "yer": _n("hat"), "komutan": cavus})
	er = hat.erler[ER_SIRA]
	er_t = hat.talimler[ER_SIRA]
	er.set_meta("spk", ER)
	er.scale = Vector3.ONE * 0.94      # saftakilerden biraz kısa: sonra da tanınsın
	tasiyici = IkiKisiTasi.kur(sandalye, [topcular[0], topcular[1]])
	tasiyici.binen = nap      # taşınırken sandalyesine oturur, ayakta gitmez
	karsi = Karsilasma.kur(self, pl, hud, hat, cavus, {"zemin": camur.yer_y, "yaricap": 1.0, "sinir": 1.5})
	bakis = BakisYardimi.kur(self, pl)
	Props.interactable(nap, "k15_nap", Vector3(1.0, 2.2, 1.0), Vector3(0, 0.7, 0))


## Topçuların yarısı öbür yüzle (model varsa)
func _topcu(i: int) -> Array:
	return ["fr_topcu2", "fr_topcu", "fr_piyade"] if i % 2 else ["fr_topcu", "fr_piyade"]


## Zemine oturmuş nokta (sahanın yereli)
func _yer(p: Vector3) -> Vector3:
	return Vector3(p.x, camur._y(p.x, p.z), p.z)


## Top işlerken namlunun önü ve nişancının gözü boş kalır (dünya noktası; eşlikçi burada durmaz)
func _top_onu(p: Vector3) -> bool:
	if not an in ["ilk", "sekme", "islak", "ilktop"]:
		return false
	var q := to_local(p)
	return absf(q.x) < 2.0 and q.z < 3.4


func _top_kur() -> void:
	var yer := _n("top_batik").origin + Vector3(0, -BATIK, 0)
	if SahraTopu.var_mi():
		top = SahraTopu.kur(self, yer)
	else:
		top = TopIsi.kucuk_top(self, yer, 0.0)
	top.rotation.x = deg_to_rad(-4.0)
	(top.get_node("Pivot") as Node3D).rotation.x = deg_to_rad(9.0)
	Props.interactable(top, "k15_top", Vector3(2.3, 1.5, 1.7), Vector3(0, 0.8, 1.0))


## Hattaki altı top: saldırı başlayınca sırayla ateş eder
func _batarya_kur() -> void:
	if not SahraTopu.var_mi():
		return
	for i in 6:
		var t := _n("batarya%d" % (i + 1))
		batarya.append(SahraTopu.kur(self, t.origin, 0.0, {"aci": 1.5 + 0.6 * (i % 3), "carpisma": false}))
		var p := _kisi(_topcu(i), "batarya%d" % (i + 1), 500 + i)
		p.transform = Transform3D(Basis(Vector3.UP, PI + 0.5), _yere(to_global(t.origin + Vector3(1.35, 0, 1.5))) - global_position)
		p.set_meta("no_talk", true)
		p.set_meta("no_chat", true)


## Harita masasındaki cep saati (yatık; kadran yukarı), haritanın sağında
func _saat_kur() -> void:
	BayrakDalga.kur(saha.varlik_adli("bayrak"), {"genlik": 0.045})
	var masa := saha.varlik_adli("masa")
	saat = _esya("esya_fr_saat")
	add_child(saat)
	saat.global_transform = Transform3D(masa.global_basis.orthonormalized() * Basis(Vector3.UP, deg_to_rad(-12.0)) * Basis(Vector3.RIGHT, -PI * 0.5), masa.to_global(MASA_SAAT))
	var an_ := saat.find_child("Anahtar", true, false) as Node3D
	if an_:
		an_.position = ANAHTAR
		Props.cyl(saat, 0.0032, 0.0006, Vector3(ANAHTAR.x, ANAHTAR.y, 0.0012), Color("2a2420"), Vector3(90, 0, 0), 14)      # anahtar deliği
	_saat_yaz(SAAT.x)


## İbreler ve anahtar: dk gece yarısından dakika
func _saat_yaz(dk: float) -> void:
	for q: Array in [["Yelkovan", dk / 60.0], ["Akrep", dk / 720.0], ["Anahtar", dk / 60.0]]:
		var n := saat.find_child(q[0], true, false) as Node3D
		if n:
			n.rotation.z = -TAU * float(q[1])


## Top tümseğe oturunca mürettebat parçası kurulur (dinlenme yeri o andaki yerdir)
func _crew_kur() -> void:
	crew = CannonCrew.new()
	dunya.add_child(crew)
	crew.player = pl
	crew.hud = hud
	crew.pivot = top.get_node("Pivot")
	crew.muzzle = top.get_node("Pivot/Muzzle")
	crew.recoil_node = top
	crew.falya = top.get_node_or_null("Pivot/Falya")
	var y := func(p: Vector3) -> Vector3: return Vector3(p.x, camur.yer_y(p.x, p.z), p.z)
	crew.aim_spot = y.call(top.to_global(Vector3(0.7, 0, 2.6)))
	crew.supplies = {"powder": saha.varlik_adli("sandik").global_position, "ball": saha.varlik_adli("yigin").global_position}
	crew.target = func() -> Vector3: return to_global(Vector3(2.7, 0, -38.0))
	crew.ground_y = global_position.y
	crew.aim_mark = false
	crew.ball_cam = true
	crew.cam_bekle = 1.1
	crew.adimlar = ["powder", "ball"]
	crew.yamak_adim = ["powder"]
	crew.sekme_yuzey = camur.yuzey
	crew.sekme_izi = _iz
	crew.esya_yap = _malzeme_yap
	crew.ucan_yap = func(r: float) -> Node3D:
		var g := _esya("esya_fr_gulle")
		g.scale = Vector3.ONE * maxf(r * 0.7, 0.0588) / 0.0588      # gözle izlensin diye gerçeğinden iri
		return g
	crew.tutus = {"powder": [TORBA_ELDE, {}], "ball": [GULLE_ELDE, {}]}      # iki avuçta (Player.iki_kolla)
	crew.nisan_fov = 34.0
	crew.nisan_goz = 0.55
	crew.hiz_carp = 0.4
	crew.yaw_limit = NISAN_YON
	crew.pitch_min = -2.0
	crew.pitch_max = 12.0
	crew.setup()
	crew.sekti.connect(_sekti)
	crew.alindi.connect(_alindi)
	crew.yuklendi.connect(func(ne: String) -> void:
		if ne == "powder" and an == "islak":
			crew.power = ISLAK_GUC if barut_islak else 1.0
			if barut_islak:
				_miril("sapka")
				_sapka())
	crew.on_blast = _patladi
	crew.agiz_halka = 0.30      # halka namlu ağzını sarar
	crew.on_help = _yamak


## Dönemin malzemesi: bez kartuş ve on iki librelik demir gülle
func _malzeme_yap(ne: String) -> Node3D:
	var ad := String({"powder": "esya_fr_kartus", "ball": "esya_fr_gulle"}.get(ne, ""))
	if ad == "" or not EsyaModel.var_mi(ad):
		return null
	var n := _esya(ad)
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ne == "powder":
		(n.get_child(0) as Node3D).rotation.y = TORBA_YON      # avuçlarda boyuna yatar: dibi namluya, bağı topçuya
	return n


## Gerçek ölçüsünde eşya modeli (dönem üretim hattından)
func _esya(ad: String) -> Node3D:
	var n := Node3D.new()
	n.name = ad.trim_prefix("esya_")
	if EsyaModel.var_mi(ad):
		var m := EsyaModel._sahne(ad).instantiate() as Node3D
		n.add_child(m)
		EsyaModel._malzeme(m, ad, {})
	return n


## Barutu topçu sürer: ağza yürür, eğilir
func _yamak(ad: String) -> void:
	if ad != "powder" or an == "islak":
		return
	var w := topcular[0]
	Walker.go(w, _yere(crew.muzzle.global_position + Vector3(-1.0, 0, 0.1)), 1.9)
	await _sn(1.6)
	if is_instance_valid(w):
		w.emote("lean")
	await _sn(1.3)
	if is_instance_valid(w) and an != "sapma":      # nişan ve atış yolundan çekilir
		Walker.go(w, _yere(to_global(_n("topcu1").origin)), 1.6)


# ---------------------------------------------------------------- akış

func basla() -> void:
	_akis()


func birak() -> void:
	_bitti = true
	if crew:
		crew.end()
	if is_instance_valid(pl):
		pl.release_both()
		for e: Variant in [saat, _cubuk]:      # elde kalan eşya kameranın çocuğudur, sahayla birlikte gitmez (tür yazılmaz: çubuk silinmiş olabilir)
			if is_instance_valid(e) and e.get_parent() == pl.camera:
				e.queue_free()
		pl.camera.rotation.z = 0.0
		pl.eye_height = pl.eye_rest
		for ad in ["yerde", "nisan"]:
			pl.hiz_al(ad)
	hud.zincir_birak()


func _cik() -> void:
	if not _bitti:
		_bitti = true
		kapi.don({"sekme": en_iyi, "atis": atis, "bitti": an == "kapi"})


func _basla_an(ad: String, ipuclari := []) -> void:
	an = ad
	_an_t = 0.0
	_ipucu = ipuclari.duplicate()
	if _ipucu_yazi != "":            # geçen anın ipucu ekranda kalmasın
		for p in hud.find_children("*", "Label", true, false):
			if (p as Label).text == _ipucu_yazi and p.get_parent() in hud._toasts:
				p.get_parent().queue_free()
		_ipucu_yazi = ""
	hud.set_objective("")
	print("K15 AN ", ad)


func _akis() -> void:
	var adimlar := [["dogrul", _an_dogrul], ["hat", _an_hat], ["yol", _an_yol], ["kimlik", _an_kimlik], ["it", _an_it], ["ilk", _an_ilk], ["sekme", _an_sekme],
		["sapma", _an_sapma], ["islak", _an_islak], ["saat", _an_saat], ["ilktop", _an_ilktop], ["kapi", _an_kapi]]
	var ad := adimlar.map(func(q: Array) -> String: return q[0])
	var bas := maxi(0, ad.find(atla))
	if bas > 0:
		_atla_kur(bas, ad)
	for i in range(bas, adimlar.size()):
		if _bitti or not is_inside_tree():
			return
		await (adimlar[i][1] as Callable).call()


func _atla_kur(bas: int, ad: Array) -> void:
	pl.eye_height = pl.eye_rest
	pl.camera.rotation.z = 0.0
	pl.frozen = false
	if bas > ad.find("hat"):
		_ayri = [hat.ayir(ER_SIRA), hat.ayir(0)]
		er.position = _yer(Vector3(-1.4, 0, 8.6))
		cavus.position = _yer(CAVUS_IS)
		hat.katil(_ayri.pop_back())
		pl.global_position = _yere(to_global(Vector3(2.0, 0, 6.4)))
		nihat_e.yaninda()
	if bas > ad.find("it"):
		_topa_otur()
	if bas > ad.find("ilk"):
		_crew_kur()
	if bas > ad.find("sapma"):
		var h := _n("sandalye_su")
		sandalye.transform = h
		son = 4
		en_iyi = 4
		buro.acik = false
	if bas > ad.find("islak"):
		_camura_bula(to_global(_su("su_buyuk")))


func _sn(t: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(t, false).timeout


func _kare() -> void:
	if is_inside_tree():
		await get_tree().process_frame


## Sözleri sırayla söyler (beklenebilir). Oyuncu serbesttir, elindeki işi sürdürür; E işindir. Jestler satır başlarken (JEST)
func _soz(ad: String, opts := {}) -> void:
	await _sussun()
	if _bitti or not is_inside_tree():
		return
	var l: Array = []
	for s: Array in SOZ[ad]:
		if tr(s[1]) != s[1]:
			l.append([s[0], s[1], _jest.bind(String(s[1]), String(s[0]))])
	if not l.is_empty():
		await hud.soz_akisi(l, {"is": true}.merged(opts, true))


## Akan sözler bitsin
func _sussun() -> void:
	while not _bitti and is_inside_tree() and (hud.chain_busy() or not _sira.is_empty()):
		await _kare()


## Bakış yardımı kimlere kayar: [] kapalı
var _bakilan: Array = []
var bakis: Node

func _konusana(spk: String) -> void:
	if spk not in _bakilan or not is_instance_valid(bakis):
		return
	var k: Node3D = {CA: cavus, ER: er, NI: nihat, NA: nap, TO: hat}.get(spk)
	bakis.bak(k, {"yakin": YAKIN[spk], "cerceve": hat if _bakilan.size() > 1 else null})


func _jest(anahtar: String, spk := "") -> void:
	_konusana(spk)
	_jest_yap(JEST.get(anahtar, []))
	if TEPKI.has(anahtar):
		await _sn(TEPKI_SN)
		if not _bitti:
			_jest_yap(TEPKI[anahtar])


func _jest_yap(j: Array) -> void:
	if j.is_empty():
		return
	var k: Variant = get(j[0])
	if not is_instance_valid(k):
		return
	if j[1] == "bak":
		k.look_target = get(j[2])
	elif j[1] == "goz":
		hat.goz(k, get(j[2]), 3.0)
	else:
		k.emote(j[1])


## İşin arasında akan söz: sıraya girer, kimseyi bekletmez
func _miril(ad: String) -> void:
	_sira.append(ad)
	if _sira.size() > 1:
		return
	while not _sira.is_empty() and not _bitti and is_inside_tree():
		while hud.chain_busy() and not _bitti:
			await _kare()
		if _bitti:
			return
		var l: Array = []
		for s: Array in SOZ[_sira[0]]:
			if tr(s[1]) != s[1]:
				l.append([s[0], s[1], _jest.bind(String(s[1]), String(s[0]))])
		if not l.is_empty():
			await hud.soz_akisi(l, {"is": true})
		_sira.pop_front()


func _process(delta: float) -> void:
	if _bitti or pl == null:
		return
	_an_t += delta
	if not _ipucu.is_empty() and _an_t > float(_ipucu[0][0]):
		var ip: Array = _ipucu.pop_front()
		if ip[1] is Callable:
			(ip[1] as Callable).call()
		else:
			_ipucu_yazi = tr(ip[1])
			hud._toast(_ipucu_yazi, Color("ffe6a0"), 5.0)
	if _yuru and is_instance_valid(kol):
		kol.position.z -= 1.05 * delta
	if an == "islak":
		_islat(delta)
	elif an == "sekme":
		_suya_bak(delta)
	elif an in ["yol", "kimlik"] and nap.global_position.distance_to(pl.global_position) < 6.0:      # yaklaşana sandalyenin üstünde döner
		nap.rotation.y += clampf(_nap_aci(), -2.6 * delta, 2.6 * delta)


## 2. Yüzüstü çamurda: W basılıyken iki elini çamurdan söküp dizlerinin, sonra ayaklarının üstüne kalkar; bakışı hep serbesttir.
## Nihat yanında ayakta. İlk sözler bitince çavuş bağırır, süngüler iner: namlular aşağıdan görünür
func _an_dogrul() -> void:
	_basla_an("dogrul")
	pl.frozen = false
	pl.hiz_ver("yerde", 0.0)
	pl.ritim_tusu = true            # yerdeyken zıplanmaz
	_eller_camurlu()
	_miril("dustu")
	var k := 0.0
	var durdu := false
	var cam := pl.camera
	while k < 1.0 and not _bitti:
		var d := get_process_delta_time()
		if not durdu and _an_t > 1.5 and _sira.is_empty():
			durdu = true
			karsi.ihtar()
			_bakilan = [CA, ER, NI, TO]
			_miril("dur")
		var tavan := 1.0 if durdu else DIZ
		var tut := Input.is_action_pressed("move_forward") or Input.is_action_pressed("interact")
		k = clampf(k + (d / 1.9 if tut else -d / 3.0), DIZ if k >= DIZ else 0.0, tavan)
		if _an_t > 0.5:
			hud.set_prompt(tr("UI_K15_DOGRUL") if k < tavan else "")
		var s := smoothstep(0.0, 1.0, k)
		pl.eye_height = lerpf(0.34, pl.eye_rest, s)
		cam.rotation.z = lerpf(0.32, 0.0, clampf(k / DIZ, 0.0, 1.0))
		# Avuçlar çamurda: gövde kalktıkça altta kalır, sonunda sökülür
		if s < 0.7 and cam.rotation.x < 0.35:
			var o := pl.global_position - pl.global_basis.z * 0.42
			var sag := pl.global_basis.x * 0.26
			pl.dayan(cam.to_local(Vector3(o.x, camur.yer_y(o.x, o.z) + 0.04, o.z) - sag), cam.to_local(Vector3(o.x, camur.yer_y(o.x, o.z) + 0.04, o.z) + sag))
		elif pl._both_l != Vector3.INF:
			pl.release_both()
			Audio.sfx("camur", -6.5, 0.90)
			Vfx.water_drops(dunya, pl.global_position - pl.global_basis.z * 0.5, pl.global_position.y, 8, 1.6, 0.016)
		await _kare()
	hud.set_prompt("")
	pl.release_both()
	pl.hiz_al("yerde")
	pl.ritim_tusu = false


## Çamura dayanan eller çamurlu kalır, saat dolarken kurur; sahadan çıkınca temizdir
func _eller_camurlu() -> void:
	var maske: Texture2D = load("res://scripts/level/el_camur.res")
	for h: Node3D in [pl.hand, pl.free_hand]:
		if not is_instance_valid(h):
			continue
		var r: HandRig = pl.rig if h == pl.hand else pl.free_rig
		var ek := {}
		if r != null and HandRig.EL_KOLU.get(r.kol, r.kol) == "kol_tolga":      # maske bu kolun dokusuna göre pişti
			ek = {"maske": maske, "maske_sec": Vector2(1, 0) if h == pl.hand else Vector2(0, 1)}
		_camurlu.append(Camur.islat(h, 0.90, 0.05, ELDE_CAMUR.merged(ek)))


func _exit_tree() -> void:
	if is_instance_valid(pl):
		for h: Node3D in [pl.hand, pl.free_hand]:
			if is_instance_valid(h):
				Camur.temizle(h)


## 3. Sekiz tüfek. Oyuncu ayakta ve serbest, dar bir alanda; namlular onu izler. Kimliği Nihat gösterir, nişan alınır, son anda bir karşılık
## seçilir. Ateş emri: yedisi çıt der, sekizincisi cılız kalır
func _an_hat() -> void:
	_basla_an("hat")
	karsi.sinirla(true)
	await _soz("soru")
	if _bitti:
		return
	nihat_e.yerinde(to_global(_yer(_n("dusus").origin + NIHAT_YER["kimlik"])), cavus)
	_kimlik_goster()
	await _soz("kimlik")
	if _bitti:
		return
	karsi.nisan()
	await _soz("nisan")
	if _bitti:
		return
	var s: int = await karsi.sec(["UI_K16_SEC_A", "UI_K16_SEC_B", "UI_K16_SEC_C"], 3.0)
	if _bitti:
		return
	match s:
		0:
			karsi.arkasina(nihat)
		1:
			pl.show_prop("card", 2.4)
		2:
			pl.duck(0.75, 3.6)
	if s >= 0:
		await _soz("sec%d" % s)
	await _soz("ates")
	if _bitti:
		return
	await karsi.ates()
	if s != 0 and s != 2:      # açıkta kalana bir şey olmaz: önüne düşen kurşun yüzüne çamur sıçratır
		var o := pl.global_position - pl.global_basis.z * 0.9
		Vfx.water_drops(dunya, o, o.y, 14, 2.6, 0.02)
		Audio.sfx("camur", -8.5, 0.93)
		pl.shake(0.12)
	await _sn(1.5)      # sessizlik: herkes tüfeğine bakar
	if _bitti:
		return
	hat.bosalt()
	await _soz("ciliz")
	karsi.birak()
	_bakilan = []
	bakis.birak()


## Büro kartı: Nihat çavuşa doğru uzatır, sözü bitince cebine koyar
func _kimlik_goster() -> void:
	await _sn(0.7)
	if _bitti:
		return
	var k := Node3D.new()
	Props.box(k, Vector3(0.105, 0.07, 0.006), Vector3.ZERO, Color("4a3020"))
	EsyaModel.k38_el(k, "buro_kimligi")
	nihat.hold_item(k, false, false)
	await _sn(4.6)
	if is_instance_valid(nihat):
		nihat.release_item()


## 4. İmparatora yürüyüş: çavuş önde, iki süngülü yanlarda; oyuncu serbest, geride kalırsa beklerler
func _an_yol() -> void:
	_basla_an("yol")
	_ayri = [hat.ayir(ER_SIRA), hat.ayir(0)]
	hat.tut()
	cavus.look_target = null
	refakat = Refakat.kur(self, pl, cavus, YOL.map(func(p: Vector3) -> Vector3: return to_global(_yer(p))), {"damla": 1.1,
		"yanlar": [{"kisi": er, "talim": er_t, "yer": Vector2(-1.45, -0.75)}, {"kisi": _ayri[1]["kisi"], "talim": _ayri[1]["talim"], "yer": Vector2(1.9, 0.9)}]})
	nihat_e.a["yerler"] = [Vector2(1.75, -1.5), Vector2(1.5, 0.5), Vector2(0.4, 1.8)]      # önde sağda: konuşurken görünür, yüzü kadrajı doldurmaz
	nihat_e.yaninda()
	hud.set_objective(tr("UI_K16_H_IZLE"), cavus, 1.9)
	nap.look_target = pl
	await _soz("yol", {"bekle": func() -> bool: return is_instance_valid(refakat) and refakat.bekliyor})
	var isaret := false
	while not _bitti and is_inside_tree() and not (refakat.bitti and pl.global_position.distance_to(nap.global_position) < 5.2):
		if refakat.bitti and not isaret:      # çavuş yana çekildi: son adımlar imparatora
			isaret = true
			refakat.arkaya()
			hud.set_objective(tr("UI_K16_H_IZLE"), nap, 2.4)
		await _kare()
	hud.set_objective("")


## 5. Napolyon: "Kim bunlar?" Oyuncu serbestçe dinler; refakat dağılır
func _an_kimlik() -> void:
	_basla_an("kimlik")
	if is_instance_valid(refakat):
		refakat.arkaya()
	cavus.look_target = nap
	_bakilan = [NA]
	_konusana(NA)
	await _soz("karsila", {"konusan": nap, "menzil": 8.0})
	_bakilan = []
	bakis.birak()
	if _bitti:
		return
	if is_instance_valid(refakat):
		refakat.bitir()
	if _ayri.size() > 1:
		hat.katil(_ayri.pop_back(), true)
	cavus.look_target = null
	Walker.go(cavus, to_global(_yer(CAVUS_IS)), 1.5)
	_er_git(Vector3(-1.4, 0, 8.6), 1.3)
	nap.look_target = null
	nap.create_tween().tween_property(nap, "rotation:y", 0.0, 0.7).set_trans(Tween.TRANS_SINE)      # yeniden tarlaya döner


## Er tüfeğiyle bir yere yürür, orada durur (sahanın yereli)
func _er_git(p: Vector3, hiz: float) -> void:
	er_t.yuru(true)
	er_t.yap("capraz", 0.4)
	er.look_target = null
	var w := Walker.go(er, to_global(_yer(p)), hiz)
	w.ground = true
	await w.arrived
	if is_instance_valid(er_t) and er.activity == "":
		er_t.yuru(false)
		er_t.yap("dayali", 0.6)


## Napolyon'un oyuncuya göre dönüklüğü (rad; 0: yüz yüze)
func _nap_aci() -> float:
	var d := pl.global_position - nap.global_position
	return angle_difference(nap.global_rotation.y, atan2(d.x, d.z))


## E ile bakılan yer: istem görünür, basılınca döner
func _bekle_e(id: String, istem: String) -> void:
	while not _bitti and is_inside_tree():
		var o: bool = pl.focus_id == id and not pl.frozen
		if o:
			hud.set_prompt(tr(istem))
			if Input.is_action_just_pressed("interact"):
				hud.set_prompt("")
				return
		await _kare()


## 5. Topu çamurdan çıkar: iki el kundakta; topçular bağırınca E basılı. İlk yükleniş geri kayar, ikincisi çıkar
func _an_it() -> void:
	_basla_an("it", [[25.0, "UI_K15_H_IT"]])
	hud.set_objective(tr("UI_K15_H_IT"), top, 1.2)
	await _bekle_e("k15_top", "UI_K15_TUT")
	if _bitti:
		return
	hud.set_objective("")
	_miril("it_tut")
	nihat_e.yerinde(to_global(_yer(NIHAT_YER["it"])), top)
	var a := top.position
	var b := _n("top").origin
	var ar := top.rotation.x
	pl.frozen = true
	_top_koy(a, b, ar, 0.0)
	pl.face(top.to_global(Vector3(IT_YER.x - 0.1, 0.9, 0)))
	var yer := [Vector3(-1.1, 0, 1.25), Vector3(-0.75, 0, 2.45), Vector3(-1.45, 0, 0.25)]
	for i in 3:
		Walker.go(topcular[i], _yere(top.to_global(yer[i])), 1.6)
	await _sn(1.0)
	var u := 0.0                   # yolun kaçta kaçı
	var tur := 0
	var tavan := 0.16
	while u < 1.0 and not _bitti:
		# Bağırış: 1,4 sn çekiş penceresi, 1 sn soluk
		Audio.sfx("heave_shout", -4.0, 0.95 + tur * 0.03)
		for p in topcular:
			p.rotation.y = PI            # yüzleri namlu yönünde: topla birlikte ileri yüklenirler
			p.emote("lean")
		var t := 0.0
		var tuttu := false
		while t < 2.3 and u < 1.0 and not _bitti:
			var d := get_process_delta_time()
			t += d
			var cek := t < 1.5
			hud.set_prompt(tr("UI_K15_IT") if cek else "")
			if cek and Input.is_action_pressed("interact"):
				if not tuttu and tur == 0:
					_miril("it_ilk")
				tuttu = true
				u = minf(tavan, u + d * (0.13 if tavan < 1.0 else 0.42))
				pl.shake(0.02)
			else:
				u = maxf(0.0, u - d * (0.10 if tavan < 1.0 else 0.05))
			_top_koy(a, b, ar, u)
			for i in 3:      # topçular topun solunda onunla yürür; oyuncu sağda, aralarında top var
				var h := _yere(top.to_global(yer[i])) - global_position
				topcular[i].position = topcular[i].position.move_toward(h, 1.9 * d)
			await _kare()
		if tuttu:
			tur += 1
			if tavan < 1.0:      # ilk yükleniş: geri kayar
				Audio.sfx("camur", -4.5, 0.84)
				tavan = 1.0
				_miril("it_kay")
	hud.set_prompt("")
	Audio.sfx("camur", 1.5, 0.86)
	Audio.sfx("agir_otur", -1.5, 0.93)
	Vfx.water_drops(dunya, top.global_position + Vector3(0, 0, 1.4), top.global_position.y, 16, 2.4, 0.02)
	pl.shake(0.25)
	pl.release_both()
	pl.frozen = false
	_topa_otur()
	for i in 3:      # görüşü ve cephane yolunu açarlar
		topcular[i].emote("cheer")
		Walker.go(topcular[i], _yere(to_global(_n("topcu%d" % (i + 1)).origin)), 1.4)


func _topa_otur() -> void:
	top.position = _n("top").origin
	top.rotation.x = 0.0
	(top.find_child("Interact_k15_top", true, false) as CollisionObject3D).collision_layer = 0


func _yere(p: Vector3) -> Vector3:
	return Vector3(p.x, camur.yer_y(p.x, p.z), p.z)


func _top_koy(a: Vector3, b: Vector3, ar: float, u: float) -> void:
	var p := a.lerp(b, u)
	p.y = camur._y(p.x, p.z) - BATIK * (1.0 - smoothstep(0.1, 0.6, u))
	if top.has_method("yuvarla"):
		top.yuvarla(top.position.z - p.z)
	top.position = p
	# Kundak tümseğin eğimine yatar
	var egim := atan2(camur._y(p.x, p.z - 0.8) - camur._y(p.x, p.z + 0.8), 1.6)
	top.rotation.x = lerpf(ar, egim, smoothstep(0.0, 0.4, u)) if u < 1.0 else 0.0
	if pl.frozen and an == "it":
		# İki el tekerin çemberinde: çember döndükçe onunla yükselir, sonra alttan yeniden kavrar
		var d := fposmod(rad_to_deg((a.z - p.z) / 0.765), 34.0)
		if top.has_method("jant"):
			pl.hold_both(IT_SOL, top.jant(1.0, 32.0 + d) + Vector3(0.0, 0, 0.02), top)
		else:
			pl.hold_both(Vector3(-0.3, 0.55, 1.12), Vector3(0.3, 0.55, 1.12), top)
		var g := top.to_global(IT_YER)
		pl.global_position = Vector3(g.x, camur.yer_y(g.x, g.z), g.z)
		pl.velocity = Vector3.ZERO


## 6. İlk atış: namlu dokuz derecede kurulu, oyuncu gülleyi koyar ve ateşler. Gülle dik iner, saplanır
func _an_ilk() -> void:
	_basla_an("ilk", [[40.0, "UI_K15_IP_GULLE"]])
	_crew_kur()
	crew.yon_kilit = true
	crew.yaw_limit = 0.0
	crew.pitch_min = crew.elev
	crew.pitch_max = crew.elev
	_miril("kural")
	nihat_e.yerinde(to_global(_yer(NIHAT_YER["top"])), top)
	await _at("UI_K15_H_ILK")
	_miril("saplandi")


## Bir atış: doldur, nişan al, ateşle, gülle dursun
func _at(baslik: String, guc := 1.0) -> void:
	crew.objective_head = tr(baslik)
	crew.begin(guc)
	son = int(await crew.finished)
	atis += 1
	pl.frozen = false
	if not _bitti:
		_bat()


## 7. ANA İŞ: üç sekme
func _an_sekme() -> void:
	_basla_an("sekme", [[35.0, "UI_K15_IP_SU"], [80.0, "UI_K15_IP_ALCAK"]])
	crew.yon_kilit = false
	crew.yaw_limit = NISAN_YON
	crew.pitch_min = -2.0
	crew.pitch_max = 12.0
	while son < 3 and not _bitti:
		await _at("UI_K15_H_SEK")
		if _bitti:
			return
		en_iyi = maxi(en_iyi, son)
		if son >= 3:
			break
		bos_atis += 1
		hud._toast(tr("UI_K15_SEKME") % son if son > 0 else tr("UI_K15_SAPLANDI"), Color("ffe6a0"), 2.4)
		if bos_atis == YARDIM_ATIS:
			_bayrak()
		if YARDIM.has(bos_atis):
			crew.yaw_limit = YARDIM[bos_atis][0]
			crew.pitch_max = YARDIM[bos_atis][1]
			crew.elev = minf(crew.elev, crew.pitch_max)
		if bos_atis <= 2:
			_miril("bos%d" % bos_atis)
		elif bos_atis == 4:
			_miril("batti")
		elif bos_atis == 6:
			_miril("cok_atis")
		elif bos_atis % 2 == 1:
			_miril("omuz")
	if en_iyi >= 5:
		await _soz("bes_sekme")


## Nişan ilk kez suya gelince Nihat uyarır
func _suya_bak(delta: float) -> void:
	if _suya or crew == null or not crew._aiming or crew.sekme_yol.is_empty():
		return
	var dg: Array = crew.sekme_yol["degis"]
	_basili = _basili + delta if not dg.is_empty() and String(dg[0]["tur"]) == "su" else 0.0
	if _basili > 0.35:
		_suya = true
		_basili = 0.0
		_miril("suya")


## Her atışta sandalye biraz daha batar; Soult ondan uzun durmamaya çalışır
func _bat() -> void:
	if an == "islak":
		return
	var tw := create_tween()
	tw.tween_property(sandalye, "position:y", sandalye.position.y - (0.045 if atis < 7 else 0.0), 0.5).set_trans(Tween.TRANS_BOUNCE)
	soult.emote("bow")


func _sekti(no: int, _d: Dictionary) -> void:
	if an != "sekme":      # sayı yalnız sayılırken yazılır
		return
	hud._toast(tr("UI_K15_SEKME") % no, Color("9fe0ff"), 1.6)
	if no == 1 and en_iyi == 0 and tr("K16_46") != "K16_46":      # ilk sekme: gülle havadayken
		en_iyi = 1
		hud.bark(TO, "K16_46", 2.0, true)
	nap.emote("point" if no < 3 else "cheer")


## Gülle yere değdi: suda sütun ve bir perde yükselen ses, çamurda gömülme
func _iz(d: Dictionary, no: int) -> void:
	var p: Vector3 = d["p"]
	if String(d["tur"]) == "su":
		if is_instance_valid(crew._bcam):      # gülle kamerası sütunun içinden geçer: iri perde yerine damlalar
			Vfx.splash(dunya, p, 1.3)
			Vfx.water_drops(dunya, p, p.y, 26, 5.5, 0.045)
		else:
			preload("res://scripts/level/donanma.gd").su_sutunu(dunya, p, 2.6 if d["sekti"] else 3.6)
		Vfx.water_ring(dunya, p, p.y + 0.02, 0.6, 3.2, 1.6, 0.6)
		Audio.sfx_at("sutun", p, 2.5, 1.0 + 0.04 * no)
		Audio.sfx("zil_kucuk", -9.0, lerpf(1.0, pow(2.0, (no - 1) * 2.0 / 12.0), 0.35))
	else:
		preload("res://scripts/level/gulle_izi.gd").toprak(dunya, p, 0.9, not d["sekti"])
		Audio.sfx_at("gulle_yer", p, 0.5, 0.84)
		Audio.sfx("camur", -2.5, 0.82)
	if an == "islak" and barut_islak:
		_camura_bula(p)


## Üç boş atıştan sonra: su izlerinin iki yanına flama dikilir
func _bayrak() -> void:
	for t: Dictionary in belge.tetikler:
		if String(t["ad"]) == "su_iz1a" or String(t["ad"]) == "su_iz2a":
			for s: float in [-2.1, 2.1]:
				var p: Vector3 = t["konum"] + Vector3(s, 0, 0)
				var b := _esya("esya_fr_bayrak")
				add_child(b)
				BayrakDalga.kur(b, {"genlik": 0.045})
				b.position = Vector3(p.x, camur._y(p.x, p.z) - 0.25, p.z)
				b.rotation.y = 0.25 * s
				_isaret.append(b)
	hud._toast(tr("UI_K15_IP_BAYRAK"), Color("ffe6a0"), 5.0)
	crew.target = func() -> Vector3: return to_global(Vector3(2.65, 0.5, -38.0))
	crew.aim_mark = true


## 8. Üç sekme: Napolyon toprağı kurudu sanır, kol yürür, Büro kapısı kapanır. Sandalyesini büyük birikintinin kıyısına taşıtır
func _an_sapma() -> void:
	_basla_an("sapma")
	crew.end()
	await _soz("sekti")
	Audio.sfx("drum_boom", -3.0)
	kol = TufekHatti.kur(self, {"sayi": 12, "saf": 3, "aralik": 0.9, "islak": 1.0, "tohum": 7, "yer": _n("kol")})
	_yuru = true
	_trampet()
	buro.acik = false
	buro.kapat()
	Audio.sfx("door_metal", -4.0)
	await _soz("suda")
	await _soz("yakindan")
	await _tasi()


func _trampet() -> void:
	var i := 0
	while _yuru and not _bitti and is_inside_tree():
		Audio.sfx("trampet", -9.0 if i % 4 else -4.0, lerpf(1.0, 1.7 if i % 4 else 1.4, 0.35))
		i += 1
		await _sn(0.52)


## Yolu oyuncunun dibinden geçiyorsa yana kayma payı: çevresinde KISISEL yarıçaplı bir yay çizer (sahanın yereli)
func _genis_gec(p: Vector3, yon: Vector2) -> Vector3:
	var o := to_local(pl.global_position)
	var v := Vector2(p.x - o.x, p.z - o.z)
	var dik := Vector2(-yon.y, yon.x)
	var boyuna := v.dot(yon)
	var yana := v.dot(dik)
	if absf(boyuna) >= KISISEL:
		return Vector3.ZERO
	var ist := sqrt(KISISEL * KISISEL - boyuna * boyuna)
	if absf(yana) >= ist:
		return Vector3.ZERO
	var ek := dik * ((ist if yana >= 0.0 else -ist) - yana)
	return Vector3(ek.x, 0, ek.y)


## İki topçu sandalyeyi Napolyon üstündeyken kaldırıp taşır; Soult yanında yürür
func _tasi() -> void:
	var a := sandalye.position
	var h := _n("sandalye_su")
	Walker.go(soult, _yere(to_global(h.origin + Vector3(-1.5, 0, 0.5))), 1.2)
	await tasiyici.kaldir(_yere)
	if _bitti:
		return
	var ara := Vector3(3.6, 0, -6.4)      # topun önünden değil, sağından dolanır
	var yol: Array[Vector3] = [a, ara, h.origin]
	var kay := Vector3.ZERO
	for j in 2:
		var p0 := yol[j]
		var p1 := yol[j + 1]
		var uz := Vector2(p1.x - p0.x, p1.z - p0.z).length()
		var t := 0.0
		while t < uz and not _bitti:
			var d := get_process_delta_time()
			t += d * 1.15
			var p := p0.lerp(p1, minf(t / uz, 1.0))
			kay = kay.lerp(_genis_gec(p, Vector2(p1.x - p0.x, p1.z - p0.z) / uz), clampf(d * 4.0, 0.0, 1.0))
			p += kay
			sandalye.position = Vector3(p.x, camur._y(p.x, p.z) + tasiyici.yuksek + 0.02 * sin(t * 7.0), p.z)
			var yon := h.basis.get_euler().y if j == 1 and t > uz - 1.6 else atan2(p1.x - p0.x, p1.z - p0.z)      # son adımlarda yerindeki yönüne döner
			sandalye.rotation.y = lerp_angle(sandalye.rotation.y, yon, d * 3.0)
			tasiyici.bas(tasiyici.yuksek)
			if t > 1.0:
				hud.set_objective(tr("UI_K15_H_TOP"), top, 1.2)
			await _kare()
	if _bitti:
		return
	sandalye.position = Vector3(h.origin.x, camur._y(h.origin.x, h.origin.z) - 0.03 + tasiyici.yuksek, h.origin.z)
	create_tween().tween_property(sandalye, "rotation:y", sandalye.rotation.y + angle_difference(sandalye.rotation.y, h.basis.get_euler().y), 0.4)
	await tasiyici.indir()
	if _bitti:
		return
	for i in 2:
		Walker.go(topcular[i], _yere(to_global(h.origin + Vector3(-0.6 - i * 0.9, 0, 1.6 + i * 0.4))), 1.2)
	Audio.sfx("camur", -4.5, 0.90)


## 9. Islak barut: topu tek başına doldurur. Barut torbası birikintiye batırılırsa atış cılız kalır, gülle Napolyon'un önüne düşer
func _an_islak() -> void:
	hud._toast(tr("UI_K15_H_ISLAK"), Color("ffe6a0"), 6.0)      # ne için: topun başındaki hedef yalnız işi söyler
	_basla_an("islak", [[18.0, _miril.bind("fikir")], [30.0, _dusur], [46.0, "UI_K15_IP_ISLAT"], [75.0, "UI_K15_IP_ISLAT2"]])
	_miril("sapma")
	crew.yamak_adim = []
	crew.yon_kilit = true
	crew.sekme_hiz = 62.0
	crew.pitch_min = 2.0
	crew.pitch_max = 10.0
	crew.aim_mark = false
	crew.ball_cam = false
	crew.nisan_fov = 52.0
	while not _bitti:
		barut_islak = false
		await _at("UI_K15_H_SU")
		if _bitti:
			return
		if barut_islak and son == 0:
			break
		nap.emote("cheer")            # kuru barut: gülle yine sekti, imparator memnun
		hud._toast(tr("UI_K15_KURU"), Color("ffe6a0"), 3.0)
	crew.end()
	await _sn(2.0)
	await _soz("islak")
	_yuru = false
	hat.tut()
	await _sn(0.6)


## Yakındaki topçu elindeki torbayı suya düşürür (sözsüz ipucu)
func _dusur() -> void:
	if _dal == null:
		var s := _su("su_kova")
		_dal = Node3D.new()
		add_child(_dal)
		_dal.position = s + Vector3(0.35, 0.05, 0.2)
		_dal.add_child(crew._item_mesh("powder"))
		Vfx.splash(dunya, to_global(s), 0.4)
		Audio.sfx("splash", -8.0, 1.1)


func _su(ad: String) -> Vector3:
	for t: Dictionary in belge.tetikler:
		if String(t["ad"]) == ad:
			var p: Vector3 = t["konum"]
			return Vector3(p.x, camur._y(p.x, p.z), p.z)
	return Vector3.ZERO


var _duzelt := false


func _alindi(ne: String) -> void:
	if an == "islak" and ne == "powder":
		barut_islak = false
		_basili = 0.0
		if not _duzelt:
			_duzelt = true
			_miril("duzelt")


## Islak torba namluya girince Nihat şapkasını tutar, başka yana bakar
func _sapka() -> void:
	nihat_e.yerinde(nihat.global_position, to_global(Vector3(14.0, 0, 9.0)))
	await _sn(2.4)
	if not _bitti:
		Stage.reach(nihat, nihat.global_position + nihat.global_basis.x * -0.12 + Vector3(0, 1.80, 0), 4.5)


## Torba eldeyken birikintinin başında E basılı: torba suya iner, 1,2 sn'de ıslanır, damlayarak kalkar
func _islat(delta: float) -> void:
	if crew == null or crew.carrying != "powder" or barut_islak or not is_instance_valid(crew._held):
		if _torba and not barut_islak:
			_torba = null
		return
	var s := to_global(_su("su_kova"))
	var o := pl.global_position
	var yakin: bool = Vector2(o.x - s.x, o.z - s.z).length() < 1.7 or camur.altta() == "su"
	if not yakin:
		if _basili > 0.0:
			_basili = 0.0
			crew._held.position.y += 0.0
		return
	hud.set_prompt(tr("UI_K15_ISLAT"))
	if _torba != crew._held:
		_torba = crew._held
		_torba.set_meta("y0", _torba.position)
	var tut := Input.is_action_pressed("interact")
	_basili = clampf(_basili + (delta if tut else -delta * 2.0), 0.0, 1.2)
	var k := smoothstep(0.0, 0.45, _basili)
	pl.eye_height = lerpf(pl.eye_rest, 0.62, k)
	if tut and _basili <= delta * 1.5:
		_torba.set_meta("egim", pl.camera.rotation.x)
	if _basili > 0.0:            # göz de torba da suya iner
		pl.camera.rotation.x = lerpf(float(_torba.get_meta("egim", 0.0)), -0.72, k)
	_torba.position = (_torba.get_meta("y0") as Vector3).lerp(TORBA_SUDA, k)
	if tut and fmod(_basili, 0.4) < delta:
		var q := pl.global_position - pl.global_basis.z * 0.6
		Vfx.water_ring(dunya, q, camur.yer_y(q.x, q.z) + 0.02, 0.15, 0.8, 0.9, 0.5)
		Audio.sfx("splash", -14.0, 1.3)
	if _basili >= 1.2:
		barut_islak = true
		hud.set_prompt("")
		Camur.islat(_torba)
		Vfx.drip(_torba, 6.0)
		var tw := create_tween().set_parallel()
		tw.tween_property(pl, "eye_height", pl.eye_rest, 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_torba, "position", _torba.get_meta("y0"), 0.5)
		hud._toast(tr("UI_K15_ISLANDI"), Color("9fe0ff"), 2.5)


## Namlu patladı: ıslak barutta patlama yerine cılız bir puf ve duman halkası
func _patladi() -> void:
	if an == "ilktop":      # "top sesi duyunca eğil"
		er_t.yuru(true)
		er_t.yap("kucak", 0.25)
		er.set_activity("crouch")
		_goz(er.global_position + Vector3(0, 0.7, 0), 0.45)      # "eğil" sözünün karşılığı: göz gülleyi değil, eğilen eri görür
	if an == "islak" and barut_islak:
		Vfx.smoke_ring(dunya, crew.muzzle.global_position)


## Cılız gülle büyük birikintiye düştü: çamur sütunu Napolyon'u, Soult'u kaplar
func _camura_bula(p: Vector3) -> void:
	preload("res://scripts/level/donanma.gd").su_sutunu(dunya, p, 5.0)
	preload("res://scripts/level/gulle_izi.gd").toprak(dunya, p, 1.1, false)
	Vfx.dust_puff(dunya, p + Vector3(0, 0.8, 0), 4.0, Color(0.24, 0.17, 0.1, 0.9))
	Audio.sfx("camur", 2.5, 0.84)
	for q: Array in [[sandalye, 0.8], [nap, 0.8], [soult, 0.3], [topcular[0], 0.25], [topcular[1], 0.25]]:
		var m := Camur.sivan(q[0], 0.0, {"kaynak": p})
		_camurlu.append(m)
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("oran", v), 0.0, float(q[1]), 0.4)
	soult.emote("surprise")


## 10. Beklemek de iştir: masadaki saati alır, anahtarını çevirir. Çevirdikçe saat 11.30'a yürür; gölgeler koşar, birikinti küçülür,
## imparatorun çamuru kurur, sandalyesi batar, erler yer değiştirir. Bırakınca zaman durur
func _an_saat() -> void:
	_basla_an("saat", [[25.0, "UI_K15_H_SAAT"]])
	_miril("bekle")
	nihat_e.yerinde(_nihat_saatte(), saat)
	Props.interactable(saat, "k15_saat", Vector3(0.5, 0.5, 0.5), Vector3.ZERO)
	hud.set_objective(tr("UI_K15_H_SAAT"), saat, 0.35)
	await _bekle_e("k15_saat", "UI_K15_SAAT_AL")
	if _bitti:
		return
	hud.set_objective("")
	(saat.find_child("Interact_k15_saat", true, false) as CollisionObject3D).collision_layer = 0
	pl.frozen = true
	pl.face(nap.global_position + Vector3(0, 0.5, 0))
	var masada := saat.global_transform
	var cam := pl.camera
	saat.reparent(cam)
	Audio.sfx("demir_kucuk", -8.5, 1.14)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(saat, "position", Vector3(0.0, -0.04, -0.30), 0.5)      # söz kutusunun üstünde kalır
	tw.tween_property(saat, "quaternion", Quaternion.from_euler(Vector3(-0.17, 0.0, 0.0)), 0.5)
	tw.tween_callback(func() -> void: pl.avucta_cevir(saat)).set_delay(0.22)      # sol avuca yatar, sağ iki parmak anahtarda (noktalar: avuc_isi.gd ESYA)
	await tw.finished
	var y0 := sandalye.position.y
	var g0 := _gunes.rotation
	var k := 0.0
	var adim := 0
	var tik := 0.0
	_an_t = 0.0
	_ipucu = [[8.0, "UI_K15_SAAT_KUR"]]
	while k < 1.0 and not _bitti:
		var d := get_process_delta_time()
		if k >= ARA and not _ara_oldu:      # 11.15
			hud.set_prompt("")
			await _er_yaninda()
			continue
		var tut := Input.is_action_pressed("interact")
		hud.set_prompt("" if tut else tr("UI_K15_SAAT_KUR"))
		if tut:
			k = minf(1.0, k + d / SAAT_SN)
			_ipucu.clear()
			# Anahtar bir turda yelkovanı bir saat yürütür; parmaklar yeniden tutarken ibreler durur
			var tur := (SAAT.y - SAAT.x) / 60.0 * 360.0
			_saat_yaz(SAAT.x + pl.avucta_cevir(saat, Vector3.INF, Vector3.INF, k * tur) / 360.0 * 60.0)
			camur.islak = lerpf(1.0, 0.3, k)
			camur.bulut = Vector2(smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.93, 1.0, k)), k * 900.0)
			_gunes.rotation = g0 + Vector3(-0.16, -0.30, 0) * k
			_gunes.light_energy = 0.62 + 0.38 * k
			sandalye.position.y = y0 - 0.34 * smoothstep(0.0, 1.0, k)
			for m in _camurlu:
				m.set_shader_parameter("kuru", k)
			tik += d
			if tik > 0.16:
				tik = 0.0
				Audio.sfx("saat", -20.0, 1.31)
			if int(k * 8.0) > adim:
				adim = int(k * 8.0)
				_zaman_gec(adim)
		await _kare()
	hud.set_prompt("")
	if _bitti:
		return
	Audio.sfx("zil_kucuk", -9.0, 1.10)
	hud._toast(tr("UI_K15_SAAT_11"), Color("9fe0ff"), 2.6)
	await _sn(0.7)
	pl.release_both()
	saat.reparent(self)
	var td := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	td.tween_property(saat, "global_position", masada.origin, 0.45)
	td.tween_property(saat, "quaternion", masada.basis.get_rotation_quaternion(), 0.45)
	pl.frozen = false


## Saatin başında Nihat'ın yeri: erin oturacağı yerin yanında görünür, oyuncuyla erin arasına girmez, arkasında kalmaz
func _nihat_saatte() -> Vector3:
	var o := to_local(pl.global_position)
	var e := Vector2(ER_OTURUR.x - o.x, ER_OTURUR.z - o.z)
	var dolu := [[Vector3.ZERO, 2.5], [Vector3(5.2, 0, 2.6), 1.2], [ER_OTURUR, 1.1]]      # top, masa, oturak
	for k: Node3D in [sandalye, soult, drouot, topcular[0], topcular[1]]:
		if is_instance_valid(k):
			dolu.append([to_local(k.global_position), 0.9])
	var ilk := Vector3.INF
	for m: float in NIHAT_UZAK:
		for aci: float in NIHAT_ACI:
			var v := e.normalized().rotated(deg_to_rad(aci)) * m
			var q := Vector3(o.x + v.x, 0, o.z + v.y)
			if ilk == Vector3.INF:
				ilk = q
			if dolu.all(func(w: Array) -> bool: return Vector2(q.x - w[0].x, q.z - w[0].z).length() > float(w[1])):
				return to_global(_yer(q))
	return to_global(_yer(ilk))


## 11.15: anahtar durur, zaman olağan akar. Er gelir, saatin başındaki oyuncunun yanına oturur; ortam sesi kısılır. Sonra bir an kimse konuşmaz
func _er_yaninda() -> void:
	_ara_oldu = true
	await _sussun()
	if _bitti:
		return
	var ses: AudioStreamPlayer = Audio.get("_ambience")
	var db := ses.volume_db
	create_tween().tween_property(ses, "volume_db", db - 14.0, 1.5)
	er.position = _yer(ER_OTURUR + Vector3(-2.0, 0, 1.9))
	er_t.yuru(true)
	er_t.yap("capraz", 0.0)
	er.look_target = null
	var ny := _nihat_saatte()
	nihat_e.yerinde(ny, er)
	var in0 := saat.position
	var egil := pl.camera.position.y - SAATTE_GOZ      # Tolga masaya dayanır: erle göz göze
	var te := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	te.tween_property(pl, "eye_height", SAATTE_GOZ, 1.6)
	te.tween_property(pl.camera, "position:y", SAATTE_GOZ, 1.6)
	create_tween().tween_property(saat, "position", in0 + SAAT_IN, 0.9).set_trans(Tween.TRANS_SINE)
	var w := Walker.go(er, to_global(_yer(ER_OTURUR)), 1.1)
	w.ground = true
	_goz(to_global(_yer(ER_OTURUR)).lerp(ny, 0.2) + Vector3(0, 0.98, 0), 1.6, egil)
	await w.arrived
	if _bitti:
		return
	er.position = _yer(ER_OTURUR)
	var f := pl.global_position - er.global_position
	er.global_rotation.y = atan2(f.x, f.z) - 0.7      # yan yana sayılır: yarı tarlaya, yarı oyuncuya dönük
	er.set_activity("otur_sandik")
	er_t.yap("kucak", 0.8)
	nihat.set_activity("hands_behind")
	pl.free_look = true
	await _sn(0.8)
	er.look_target = pl
	await _soz("er")
	await _sn(3.4)
	pl.free_look = false
	if _bitti:
		return
	er.look_target = null
	nihat.set_activity("")
	create_tween().tween_property(saat, "position", in0, 0.8).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(ses, "volume_db", db, 1.2)
	te = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	te.tween_property(pl, "eye_height", pl.eye_rest, 0.9)
	te.tween_property(pl.camera, "position:y", pl.eye_rest, 0.9)
	_goz(nap.global_position + Vector3(0, 0.5, 0), 0.9, pl.camera.position.y - pl.eye_rest)
	await _sn(0.9)


## Hat topun soluna geçer, tarlaya döner
func _hat_topta() -> void:
	hat.transform = Transform3D(Basis(Vector3.UP, PI), _yer(HAT_TOPTA))
	hat.yere_otur()
	cavus.position = _yer(CAVUS_TOPTA)
	cavus.rotation.y = PI - 0.3
	cavus.look_target = null


## Hızlı geçen saatin bir dilimi: herkes başka bir yerde, başka bir işte
func _zaman_gec(i: int) -> void:
	var c := _su("su_buyuk")
	var yer := [Vector3(-3.6, 0, 6.2), Vector3(-5.0, 0, 5.0), Vector3(-1.4, 0, 6.8), Vector3(-6.2, 0, 3.2), Vector3(0.6, 0, 7.4)]
	var is_ := ["shrug", "nod", "lean", "point"]
	for j in 2:
		var p := topcular[j]
		p.position = _yere(to_global(c + yer[(i * 2 + j * 3) % yer.size()])) - global_position
		p.rotation.y = 0.7 * i + 2.1 * j
		p.emote(is_[(i + j) % is_.size()])
	match i:
		1:
			hat.bosalt()
		2:
			_miril("mide")
		3:
			hat.doldur()
		4:
			_hat_topta()
		5:
			drouot.emote("shrug")
			hat.tut()
		7:
			er.set_activity("")
			if not _ayri.is_empty():
				hat.katil(_ayri.pop_back())      # er safa döner
	soult.rotation.y += 0.5
	nap.emote("shrug" if i % 2 else "nod")


## 11. İlk top: sandalye kuruyan toprağa kaynamış; Napolyon ilk atışı denetçiye verir. Fitili topçudan alır, falyaya değdirir
func _an_ilktop() -> void:
	_basla_an("ilktop", [[25.0, "UI_K15_H_FITIL"]])
	var t := topcular[2]
	var falya: Node3D = top.get_node_or_null("Pivot/Falya")
	if falya == null:
		falya = top.get_node("Pivot")
	(top.get_node("Pivot") as Node3D).rotation.x = deg_to_rad(1.0)
	t.position = _yere(top.to_global(Vector3(1.75, 0, 1.5))) - global_position
	t.look_at(Vector3(pl.global_position.x, t.global_position.y, pl.global_position.z), Vector3.UP, true)
	FitilCubugu.ver(t, {"aim": falya.global_position, "aim_world": true})
	Props.is_kutusu(t, "k15_fitil", Vector3(1.2, 2.0, 1.2), Vector3(0, 1.0, 0))
	hud.set_objective(tr("UI_K15_H_FITIL"), t, 1.9)
	_miril("kurudu")
	nihat_e.yerinde(to_global(_yer(NIHAT_YER["top"])), top)
	await _bekle_e("k15_fitil", "UI_K15_FITIL_AL")
	if _bitti:
		return
	(t.find_child("Interact_k15_fitil", true, false) as CollisionObject3D).collision_layer = 0
	t.drop_tools()
	Walker.go(t, _yere(top.to_global(Vector3(3.1, 0, 3.0))), 1.3)      # yolu açar
	_cubuk = FitilCubugu.yap(pl.camera, 0.95)
	_cubuk.position = Vector3(0.17, -0.27, -0.34)
	_cubuk.rotation = Vector3(deg_to_rad(8.0), PI + deg_to_rad(9.0), 0)
	pl.hold_both(Vector3(0, 0, 0.27), Vector3(0, 0, 0.02), _cubuk)
	hud.set_objective(tr("UI_K15_H_DEGDIR"), falya, 0.2)
	while not _bitti:
		var yakin: bool = Vector2(pl.global_position.x - falya.global_position.x, pl.global_position.z - falya.global_position.z).length() < 1.75
		hud.set_prompt(tr("UI_K15_DEGDIR") if yakin else "")
		if yakin and Input.is_action_just_pressed("interact"):
			break
		await _kare()
	hud.set_prompt("")
	hud.set_objective("")
	if _bitti:
		return
	# Kor falyaya iner: çubuğun ucu deliğe değer
	pl.frozen = true
	pl.face(falya.global_position)
	var uc := pl.camera.to_local(falya.global_position)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var q := Basis.looking_at(uc - Vector3(0.14, -0.24, -0.10), Vector3.UP, true)
	var sap := uc - q * Vector3(0.003, 0.022, 0.99)      # fitilin koru (çubuğun yerelinde) falyanın üstüne gelir
	tw.tween_property(_cubuk, "position", sap, 0.4)
	tw.tween_property(_cubuk, "quaternion", q.get_rotation_quaternion(), 0.4)
	await tw.finished
	await _ilk_top()
	if _bitti:
		return
	pl.frozen = false


func _ilk_top() -> void:
	crew.adimlar = ["hazir"]              # doldurulmuş geldi: bütün doldurma adımları geçilir
	crew.yamak_adim = []
	crew.yon_kilit = true
	crew.yaw_limit = 0.0
	crew.pitch_min = 0.0
	crew.pitch_max = 3.0
	crew.aim_mark = false
	crew.nisan_fov = 0.0
	crew.nisan_goz = 0.0
	crew.ball_cam = false
	crew.sekme_hiz = 62.0
	crew.objective_head = ""
	crew.begin(1.0)
	hud.set_objective("")
	crew.at_dogrudan(0.0, 1.0, true)
	get_tree().create_timer(0.5, false).timeout.connect(func() -> void:
		if is_instance_valid(_cubuk):
			_cubuk.queue_free()
		pl.release_both())
	son = int(await crew.finished)
	crew.end()
	if _bitti:
		return
	# Safta yalnız o er eğilmiş
	_goz(er.global_position + Vector3(0, 0.75, 0), 0.6)
	await _sn(0.7)
	await _soz("kalk")
	if _bitti:
		return
	er.set_activity("")
	er_t.yuru(false)
	er_t.yap("dayali", 0.7)
	for i in batarya.size():
		if _bitti:
			return
		_goz(to_global(batarya[i].position + Vector3(0, 1.0, -6.0)), 0.5)      # göz ateşi hat boyunca izler
		_batarya_at(batarya[i], i)
		await _sn(0.62)


## Göz bir noktaya yumuşak döner (kısa, oyuncu donukken)
## (alcal: bu sırada kamera bu kadar iner, m)
func _goz(p: Vector3, sn: float, alcal := 0.0) -> void:
	var yon := p - pl.camera.global_position + Vector3(0, alcal, 0)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(pl, "rotation:y", pl.rotation.y + angle_difference(pl.rotation.y, atan2(-yon.x, -yon.z)), sn)
	tw.tween_property(pl.camera, "rotation:x", atan2(yon.y, Vector2(yon.x, yon.z).length()), sn)


## Hattan bir top: alev, duman, geri tepme; sesi uzaklığına göre
func _batarya_at(t: Node3D, i: int) -> void:
	var a: Node3D = t.get_node("Pivot/Muzzle")
	var yon := -a.global_basis.z.normalized()
	var uz := a.global_position.distance_to(pl.global_position)
	Audio.sfx_at("top", a, 1.0, 0.97 + 0.02 * (i % 3))
	Efekt.namlu(dunya, a.global_position, yon, {"duman": 3.2, "ses": 99.0})
	Vfx.dust_puff(dunya, a.global_position + yon * 3.0, 6.0, Color(0.93, 0.93, 0.91, 0.75))
	pl.shake(clampf(6.0 / uz, 0.05, 0.4))
	var y := t.position
	var tw := t.create_tween()
	tw.tween_property(t, "position", y + Vector3(0, 0, 0.7), 0.08)
	tw.tween_property(t, "position", y, 1.6).set_trans(Tween.TRANS_SINE)


## İki topçu, kuruyan toprağa kaynamış sandalyeyi imparator üstündeyken sökmeye uğraşır
func _sok() -> void:
	var y0 := sandalye.rotation
	for i in 2:
		topcular[i].position = _yere(tasiyici.yeri(i)) - global_position
		topcular[i].rotation.y = sandalye.rotation.y
	tasiyici.tut(true)
	while not _bitti and is_inside_tree():
		var tw := create_tween()
		for j in 4:
			tw.tween_property(sandalye, "rotation", y0 + Vector3(0, 0, 0.035 if j % 2 else -0.035), 0.18)
		tw.tween_property(sandalye, "rotation", y0, 0.15)
		await _sn(2.4)


## Dönüş: Büro kapısı yeniden açık
func _an_kapi() -> void:
	_basla_an("kapi", [[30.0, "UI_K15_H_KAPI"]])
	buro.acik = true
	nihat_e.yaninda()
	_sok()
	hud.set_objective(tr("UI_K15_H_KAPI"), buro, 2.4)
	while not _bitti and is_inside_tree():
		await _kare()
