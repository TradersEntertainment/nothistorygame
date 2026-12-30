extends Trespass
## YER KURALI: açık dünyada kim nereye girebilir. Bölge (ordugâh, otağ, kapı, saray, sur üstü, Galata, Haliç kıyısı), Tolga'nın
## tarafı, kılığı, cebindeki kâğıt, saat ve davranışı (koşma, çekili kılıç, çalma) şüpheyi (0–100) belirler; şüphe yükseldikçe
## bakarlar → "Dur!" derler → dışarı kadar eşlik ederler → kovalarlar → yakalayınca nöbetçi çadırından salarlar. Ölüm, can kaybı,
## görev kaybı yok. Kalabalığa karışmak, sırada oturmak, saman arabasına girmek göz önünden siler. Dışarısı uzaksa (ordugâhın,
## şehrin ortası) eşlik edilmez: uyarıp salarlar, o ziyaret boyunca bir daha durdurmazlar.
## Kullanım (Trespass'ın üstüne kurulu; onun yerine de geçer):
##   const YerKurali := preload("res://scripts/acikdunya/yer_kurali.gd")
##   var yk := YerKurali.kur(self, player, hud)                      # bölgeler kurulu dünyadan (v2 ya da eski) kendiliğinden gelir
##   var yk := YerKurali.kur(self, player, hud, {"bolgeler": [...], "saat": func(): return 21.5, "cadir": {"O": Vector3(...)}})
##   var yk := YerKurali.trespass_gibi(self, player, hud, içeride_mi, güvenli_yer, muhafız_çıkışı)      # Trespass.attach ile aynı
##   var yk := YerKurali.ordugah(self, player, hud, ["otag"])      # ordugâhlı bölüm (CampDay): tek satır; dizi: görevin gerektirdiği yer
##   yk.olay("calma") · yk.gorev_izni(["otag"]) · yk.saman_arabasi(yer, aci) · yk.bank(yer, aci)
##   yk.sustur() (ara sahneden ÖNCE) · yk.enabled = false: ikisi de saklananı kaldırır, çubuğu, uyarıyı, istemi ve müziği toplar
## ops: bolgeler, saat (func -> 0..24), donem ("once"|"kusatma"|"fetih"), taraf ("O"|"B"|""), cerceve (Transform3D yerel → bölge
##   koordinatı), cadir ({sahip: Vector3} yerel), kalabalik (func(p) -> int), sessiz (true: nöbetçi konuşmaz)

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
signal kademe_degisti(eski: int, yeni: int, bolge: String)
signal bolgeye_girdi(id: String)
signal bolgeden_cikti(id: String)
signal durduruldu(nobetci: Node3D, bolge: String)
signal kagit_gosterildi(kagit: String, bolge: String)
signal eslik_basladi(bolge: String)
signal kovalama_basladi(bolge: String)
signal kovalama_bitti(kacti: bool)
signal yakalandi(bolge: String)
signal serbest(bolge: String, yer: Vector3, cadirdan: bool)      # cadirdan: kart "birkaç saat sonra" der (saat ilerletilebilir)
signal gizlendi(tur: String)
signal ortaya_cikti

const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")
const Goz := preload("res://scripts/acikdunya/kusku_gozu.gd")
const Sakla := preload("res://scripts/acikdunya/saklanma.gd")
const SurOnu := preload("res://scripts/acikdunya/sur_onu.gd")

enum {SAKIN, BAKIS, DUR, ESLIK, KOVALAMA, ARAMA}

const ESIK_BAK := 20.0
const ESIK_DUR := 45.0
const ESIK_KOV := 80.0
const UYARI_SN := 3.0           # yasak yerde "Dur!"dan kovalamaya kadar en az bu kadar (koşan beklemez): geri dönmeye vakit kalır
const ETKILESIM := "yer_kurali:gizle"
const ACIK_M := 0.5              # nöbetçinin bir kerede denediği yol (m); ince duvar da atlanamaz (gövde 0,22)
const KOV_HIZ := 4.7            # oyuncunun koşusundan (5.2) az: kaçılabilir
const ORDUGAH_YERI := ["ordugah", "otag", "cephane", "halic_osmanli"]
const NOBET := {"JAN": "O", "OSMSOL": "O", "AZAP": "O", "BYZSOL": "B", "GENMERC": "G"}
const AF := 12.0                # salındıktan sonra kimse üstüne gelmez (sn)
const ESLIK_M := 90.0           # çıkış bundan uzaksa nöbetçi götürmez, uyarıp salar (yavaş yürüyüşle bir dakikayı bulur)
const KACMA_SN := 90.0          # düşman yerinin ortasında salınan (dışarısı uzak): çıkmaya yetecek süre
const UNUTMA_SN := 60.0         # yerden bu kadar uzak kalınca kâğıdı da salındığını da unuturlar
## Olayın şüphesi (yalnız gören varsa)
const OLAY := {"calma": 60.0, "vurma": 90.0, "itme": 15.0, "kirma": 40.0, "tirmanma": 30.0}
## Nöbetçi sözleri: hepsi oyunda seslendirilmiş satırlar. [konuşan, adı, satır]
const SOZ := {
	"O": {"dur": ["SPK_JANISSARY", "UI_STREET_JAN", "CL_BARK_J_HALT"], "kagit": ["SPK_JANISSARY", "UI_STREET_JAN", "D19_P_TEZKIRE"],
		"silah": ["SPK_JANISSARY", "UI_STREET_JAN", "DST_ODD_SWORD_O_1"], "kosma": ["SPK_SOLDIER", "UI_STREET_JAN", "DST_ODD_BUMP_O_1"],
		"uyari": ["SPK_SOLDIER", "UI_STREET_JAN", "DST_WARN_O_1"], "eslik": ["SPK_SOLDIER", "UI_STREET_JAN", "DST_WARN_O_2"],
		"eslik_sehir": ["SPK_JANISSARY", "UI_STREET_JAN", "CL_BARK_J_QUARTER"], "salma": ["SPK_SOLDIER", "UI_STREET_JAN", "DST_WARN_O_3"],
		"kova": ["SPK_SOLDIER", "UI_STREET_JAN", "D2_S_14"]},
	"B": {"dur": ["SPK_CITY_GUARD", "UI_STREET_BYZSOL", "CL_BARK_HALT"], "dur_gece": ["SPK_CITY_GUARD", "UI_STREET_BYZSOL", "CL_BARK_CURFEW"],
		"kagit": ["SPK_CITY_GUARD", "UI_STREET_BYZSOL", "DST_BYZSOL_IDLE_7"], "silah": ["SPK_CITY_GUARD", "UI_STREET_BYZSOL", "DST_ODD_SWORD_B_1"],
		"uyari": ["SPK_CITY_GUARD", "UI_STREET_BYZSOL", "DST_WARN_B_1"], "eslik": ["SPK_CITY_GUARD", "UI_STREET_BYZSOL", "DST_WARN_B_3"],
		"salma": ["SPK_CITY_GUARD", "UI_STREET_BYZSOL", "DST_WARN_B_2"]},
	"G": {"uyari": ["SPK_GENOESE", "UI_STREET_GENMERC", "DST_WARN_G_1"]}}

var bolgeler: Array = []
var bolge := {}                 # şu anki bölge ({}: kuralsız)
var kademe := SAKIN
var kusku := 0.0
var izin := {"kademe": 0, "neden": "", "kagit": ""}
var karisti := false            # kalabalığın içinde
var olc := false                # ölçüm: kare başına mikrosaniye us_l'de birikir
var us_l := PackedInt32Array()

var _ops := {}
var _cadir_on := {}            # taraf -> çadırın önü (arkası doluysa orada salınır)
var _cerceve := Transform3D.IDENTITY
var _cerceve_oto := true
var _kisi := {}
var _gorevli := {}              # görev boyunca serbest bölge türleri ve kimlikleri
var _gosterildi := {}           # tür -> gösterildiği an
var _temiz := {}                # tür -> ne zamana dek (sorgudan geçip salındı: göz üstünde ama durdurulmaz)
var _temiz_an := {}             # tür -> salındığı ya da oradan çıktığı an
var _temiz_sayac := false       # süresi işleyen var: duran oyuncuda da bakılır
var _zaman := 0.0
var _tik := 0.0
var _kisi_t := 0.0
var _cerceve_t := 0.0
var _af := 0.0
var _eski := Vector3.INF        # son tikteki yer
var _bolge_p := Vector3.INF
var _kimildadi := 0.0           # son kımıldamadan bu yana
var _hiz := 0.0
var _goz: Control
# gözler
var _liste: Array = []
var _li := 0
var _yeni: Array = []
var _yeni_kal := 0
var _gozcu: Array = []          # yakındaki sahne nöbetçileri (bölgenin sahibinden)
var _kalabalik := 0
var _tarama_t := 0.0
var _goren: Node3D
var _goren_u := INF
var _son_gor := Vector3.INF
var _gor_t := 0.0
# kendi nöbetçilerimiz: sahip -> [kayıt]; kayıt: {n, gorev, yon, y, yol_t, yan, yan_t, kon, kon_t, dogdu}
var _kadro := {}
var _kadro_t := 0.0
var _yer_i := 0
var _bos_t := 0.0
# kademe süreleri
var _k_t := 0.0
var _durus := 0.0
var _yuru_t := 0.0
var _kos_t := 0.0
var _kayip := 0.0
var _tut := 0.0
var _cikis := Vector3.INF
var _ayri_t := 0.0
var _cagri := 0
var _soz_t := 0.0
var _uyari_t := -99.0
var _is_no := 0                 # toplanınca artar: yarım kalan yakalanma kaldığı yerden sürmez
var _kapali := false
var _qte := false
var _kov_kutu := false
var _davranis_n := ""
# saklanma
var _yerler: Array = []
var _yakin := {}
var _gizli := {}
var _gizli_gorundu := false
var _giz_t := 0.0
var _it_t := 0.0
var _kalk := false
var _istem := ""
var _sur: RefCounted            # sur önü: uyarı ve ok surun üstünden (sur_onu.gd)


# ================================================================ kurulum

static func kur(sahne: Node, p_player: Player, p_hud: Hud, ops := {}) -> Node:
	var t: Node = load("res://scripts/acikdunya/yer_kurali.gd").new()
	t.name = "YerKurali"
	t.player = p_player
	t.hud = p_hud
	t._ops = ops
	t.bolgeler = ops.get("bolgeler", [])
	if ops.has("cerceve"):
		t._cerceve = ops["cerceve"]
		t._cerceve_oto = false
	elif not t.bolgeler.is_empty():
		t._cerceve_oto = false
	sahne.add_child(t)
	return t


## Trespass.attach ile aynı bağlantı: tek, düşman bölge (içeri giren görülünce kovalanır, güvenli yere bırakılır).
static func trespass_gibi(sahne: Node, p_player: Player, p_hud: Hud, p_inside := Callable(), p_safe := Callable(), from := Vector3.INF) -> Node:
	var ic: Callable = p_inside if p_inside.is_valid() else Callable(Trespass, "byz_side")
	var y3 := [Yer.YASAK, Yer.YASAK]
	var t := kur(sahne, p_player, p_hud, {"bolgeler": [Yer.yap("dusman", "dusman", ic, 100,
		{"kural": {"sahip": "B", "O": y3, "B": y3, "": y3, "kagit": [], "kilik": false}})], "taraf": "O"})
	t.inside = ic
	t.safe = p_safe
	t.guards_from = from
	return t


## ORDUGÂH (sahnesinde CampDay olan bölümler): otağın çevresi ve topun barut fıçıları izinsiz girilmez, gerisi serbesttir. Serbest
## yerde koşana karışılmaz (görev tıkanmasın), elinde çekili kılıçla dolaşana "Dur!" denir, kılıcı kınına sokturulur.
## izinli: görevin oyuncuyu yolladığı yerler ("otag", "cephane"). Bölüm bitip yol açılınca otağ da serbesttir (sıradaki görev orada olabilir)
## ek: ops'un geri kalanı; "kapi_z": otağın önünde kapı ya da iş varsa yasak yer bu z'nin ardından başlar (otağın yanı ve arkası)
static func ordugah(sahne: Node3D, p_player: Player, p_hud: Hud, izinli := [], ek := {}) -> Node:
	var izin2 := [Yer.IZIN, Yer.IZIN]
	var acik := [Yer.SERBEST, Yer.SERBEST]
	var ot := CampDay.OTAG_POS
	var kz := float(ek.get("kapi_z", INF))
	var bf := Vector3(3.0, 0, -21.0) + CampDay.BARUT_FICI
	var y := func(k: Array) -> Dictionary: return {"sahip": "O", "O": k, "B": k, "": k, "kagit": ["tezkire"] if k == izin2 else [], "kilik": false}
	var t := kur(sahne, p_player, p_hud, {"taraf": "O", "donem": "kusatma", "bolum": true, "bolgeler": [
		Yer.yap("otag", "otag", func(p: Vector3) -> bool: return p.z < kz and Vector2(p.x - ot.x, p.z - ot.z).length() < 15.5, 90, {"cikis": Vector3(0, 0, ot.z + 26.0), "kural": y.call(izin2)}),
		Yer.yap("cephane", "cephane", Yer.daire(Vector2(bf.x, bf.z), 2.1), 80, {"cikis": Vector3(0.0, 0, bf.z + 9.0), "kural": y.call(izin2)}),
		Yer.yap("ordugah", "ordugah", func(p: Vector3) -> bool: return absf(p.x) < 75.0 and p.z > -100.0 and p.z < 50.0, 20, {"kural": y.call(acik)})]}.merged(ek, true))
	t.gorev_izni(izinli)
	var yol: Node = load("res://scripts/acikdunya/yol.gd").dugum()
	if yol != null:
		yol.serbest.connect(func(_m: Node) -> void:
			if is_instance_valid(t):
				t.gorev_izni(["otag"] + izinli), CONNECT_ONE_SHOT)
	return t


## ORDUGÂHTAN SURA KOŞAN (CampDay'in dünyası): surdakiler dünyadaki sur önü kuralıyla karşılar. Bölümün kendi ordugâh kuralı varsa
## bölge ona eklenir (iki kural birden koşmaz), yoksa yalnız bu bölgeyle kurulur. Çağıran: CampDay.oyuncu_geldi
static func ordugah_suru(sahne: Node, p_player: Player, p_hud: Hud) -> Node:
	var xf := World1453.region("camp")
	var geri := xf.affine_inverse()
	var hep := [Yer.YASAK, Yer.YASAK]      # Osmanlı ordugâhından koşup gelen düşmandır: yan seçmemiş Tolga da (6. bölüm). Hendeğin dibindekine atılmaz
	var b := Yer.yap("sur_onu", "sur_onu", func(p: Vector3) -> bool:
		var w: Vector3 = xf * p
		return w.y < 6.0 and w.y > -1.5 and w.z > 16.7 and w.z < 43.0 and w.x > World1453.WALL_N_X and w.x < 700.0, -1,
		{"uzaktan": true, "it": true, "okcu": func() -> bool: return p_player.has_meta("sur_okculari"), "gozcu": func(p: Vector3) -> Vector3:
			var w: Vector3 = xf * p
			return geri * Vector3(w.x, 10.0, 19.0),
		"kural": {"sahip": "B", "O": hep, "B": hep, "": hep, "kagit": [], "kilik": false}})
	for y in p_player.get_tree().get_nodes_in_group("yer_kurali"):
		if y.player == p_player and y.enabled and not y._cerceve_oto and not y.is_queued_for_deletion():
			if y.bolgeler.filter(func(k: Dictionary) -> bool: return k["id"] == "sur_onu").is_empty():
				y.bolgeler.append(b)
			return y
	return kur(sahne, p_player, p_hud, {"taraf": "O", "donem": "kusatma", "bolum": true, "bolgeler": [b]})


## SUR ÖNÜ (kuşatmada ovadaki bölümler, yeni sur seti): hendeğe sokulana surun üstünden seslenilir, uyarı oku düşer, dinlemeyen
## yaylımla geri çekilir. sur: SurSet.sec("…"); gozcu_x: seslenenin x'i (func() -> float), verilmezse oyuncunun hizası
static func sur_onu(sahne: Node3D, p_player: Player, p_hud: Hud, sur, gozcu_x := Callable()) -> Node:
	if sur == null or sur.eski_mi:
		return null
	return kur(sahne, p_player, p_hud, {"taraf": "O", "donem": "kusatma", "bolum": true, "bolgeler": [Yer.yap("sur_onu", "sur_onu",
		func(p: Vector3) -> bool: return p.z < sur.hendek_z1() + 9.0 and p.z > sur.dis_sur_z1() - 1.0 and p.y > sur.ova_y() - 1.5, -1,
		{"uzaktan": true, "it": true, "gozcu": func(p: Vector3) -> Vector3: return Vector3(gozcu_x.call() if gozcu_x.is_valid() else p.x, sur.dis_yol_y() + 1.6, sur.dis_sur_z1() - 0.4)})]})


func _ready() -> void:      # Trespass'ın üç hazır savunucusu kurulmaz: nöbetçi bölgenin sahibine göre, gerekince kurulur
	for y in get_tree().get_nodes_in_group("yer_kurali"):      # yolun kendi kuralı kurulunca biten bölümünki susar
		if bool(y._ops.get("bolum", false)):
			y.enabled = false
	add_to_group("yer_kurali")
	_goz = Goz.new()
	hud.add_child(_goz)
	hud.move_child(_goz, hud._fade.get_index())      # karartmanın ve kartın altında (siyah ekranda parlak kalıyordu)
	player.interacted.connect(_etkilesim)
	player.focus_changed.connect(_odak_degisti)
	_cerceve_bak(0.0)      # bölgeler yükleme perdesinin altında kurulsun (v2'de bir kez ~100 ms)


func _exit_tree() -> void:
	_topla()
	for g in _guards:
		if is_instance_valid(g) and not g.is_queued_for_deletion():
			g.queue_free()
	if is_instance_valid(_goz):
		_goz.queue_free()


## Yarım kalan her şeyi bırakır: kovalama çubuğu (müziğiyle), uyarı, istem, göz, saklanma, süren yakalanmanın kararması.
## Kural susturulurken, kapatılırken, sahneden kalkarken: oyuncu sabit ya da donuk, ekran karanlık kalmasın.
func _topla() -> void:
	_is_no += 1
	var yarim := _busy
	_busy = false
	kusku = 0.0
	_davranis_n = ""
	if is_instance_valid(_goz):
		_goz.visible = false
	var ekran := is_instance_valid(hud) and hud.is_inside_tree()
	if ekran:
		_qte_yaz("")
		_kov_yaz(0.0, false)
	if _sur != null:
		_sur.birak()
	if is_instance_valid(player) and player.is_inside_tree():
		_gizliden_al()
		if player.zone_focus == ETKILESIM:
			player.zone_focus = ""
		if yarim:
			player.frozen = false
	_yakin = {}
	if ekran:
		_istem_yaz("")
		if yarim:
			hud.clear_card()
			hud.fade_to(0.0, 0.3)


# ================================================================ dışarıya açık

## Oyuncunun yaptığı bir iş: "calma", "vurma", "itme", "kirma", "tirmanma". Gören yoksa sayılmaz (kesin: true hep sayılır).
func olay(tur: String, kesin := false) -> bool:
	if not enabled or _busy or _af > 0.0 or bolge.is_empty() or not is_instance_valid(player) or not player.is_inside_tree():
		return false
	if not kesin:
		# Serbest yerde kimse taranmıyor (iş yok): gören var mı diye çevreye o anda bakılır
		_tara_basla()
		while _li < _liste.size():
			_tara_adim()
		if _bakan() == null:
			return false
	_davranis_n = tur
	kusku = minf(100.0, kusku + float(OLAY.get(tur, 20.0)))
	return true


## Görev oyuncuyu kurallı bir yere yolluyorsa (otağda huzur, surda nöbet): bölge türü ya da kimliği. Boş dizi: izin kalkar.
func gorev_izni(turler: Array) -> void:
	_gorevli.clear()
	for t in turler:
		_gorevli[String(t)] = true
	_bolge_p = Vector3.INF


func kovaliyor() -> bool:
	return kademe == KOVALAMA


func gizli() -> bool:
	return not _gizli.is_empty()


## Harita ve sınama için: {"bolge", "ad", "izin", "neden", "kusku", "kademe", "karisti", "gizli"}
func durum() -> Dictionary:
	return {"bolge": String(bolge.get("id", "")), "ad": String(bolge.get("ad", "")), "izin": int(izin["kademe"]), "neden": izin["neden"],
		"kusku": kusku, "kademe": kademe, "karisti": karisti, "gizli": String(_gizli.get("tur", ""))}


## Bir noktanın kuralı (haritada kırmızı/sarı alan, görev yönlendirmesi): 0 serbest … 3 yasak. p sahne koordinatında.
func nokta_izni(p: Vector3) -> int:
	return int(_izin_of(Yer.bul(bolgeler, _cerceve * p))["kademe"])


## Saklanma yeri: hazır bir sıraya ya da samana (sahnenin kendi eşyası) saklanma ekler. s: {"tur": "bank"|"saman", "yer", "yon", "goz", "giris"}
func gizle_ekle(s: Dictionary) -> void:
	_yerler.append(s)


func bank(yer: Vector3, aci := 0.0) -> Dictionary:
	var s := Sakla.bank(get_parent() as Node3D, yer, aci)
	gizle_ekle(s)
	return s


func saman_arabasi(yer: Vector3, aci := 0.0) -> Dictionary:
	var s := Sakla.saman_arabasi(get_parent() as Node3D, yer, aci)
	gizle_ekle(s)
	return s


## Nöbetçi çadırı kurar; yakalanan o tarafın çadırının önünde salınır.
func nobetci_cadiri(sahip: String, yer: Vector3, aci := 0.0) -> Node3D:
	var s := Sakla.nobetci_cadiri(get_parent() as Node3D, yer, aci)
	var c: Dictionary = _ops.get("cadir", {})
	c[sahip] = s["arka"]      # karanlıktaki yazı "Nöbetçi çadırının arkası" der; arkası doluysa önünde salınır
	_cadir_on[sahip] = s["on"]
	_ops["cadir"] = c
	return s["dugum"]


## Kovalamayı ve şüpheyi keser, saklananı ayağa kaldırır (ara sahne, görev başlangıcı). Sahne oyuncuyu yerinden oynatmadan önce çağır.
func sustur() -> void:
	_topla()
	_kademe_ol(SAKIN)
	_hepsi_don()


# ================================================================ kare

func _process(delta: float) -> void:
	if not olc:
		_kare(delta)
		return
	var t0 := Time.get_ticks_usec()
	_kare(delta)
	var u := Time.get_ticks_usec() - t0
	us_l.append(u)


func _kare(delta: float) -> void:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	if not enabled:      # kapatıldı: bir kez toplanır; görünen nöbetçi olduğu yerde donmaz, yürüyüp gider
		if not _kapali:
			_kapali = true
			sustur()
		if _acik_kadro:
			_zaman += delta
			_kadro_yurut(delta)
		return
	_kapali = false
	if _busy:
		_goz.visible = false
		return
	_zaman += delta
	if player.frozen or hud.is_faded() or hud.cinematic or player.is_down or player.combat \
			or not get_tree().get_nodes_in_group("active_duel").is_empty() \
			or (player.powers != null and (player.powers.cloaked or player.powers.flying)):
		if _qte:
			_qte_yaz("")
		if _kov_kutu:
			_kov_yaz(0.0, false)
		_goz.visible = false
		# Ara sahnenin ve düellonun içinde bizim nöbetçimiz dikilip durmaz, Tolga sırada sabit kalmaz; iş baştan başlar
		if hud.cinematic or player.combat:
			kusku = 0.0
			_gizliden_al()
			if kademe != SAKIN or _acik_kadro:
				_kademe_ol(SAKIN)
				_hepsi_sil()
		return
	_af = maxf(0.0, _af - delta)
	if not _gizli.is_empty():
		_gizli_kare(delta)
	if kademe != SAKIN or _acik_kadro:
		_kadro_yurut(delta)
	_tik += delta
	# Tek karede bir iş: duran ve kimsenin takmadığı oyuncuda hiçbir şey yapılmaz
	if _li < _liste.size():
		_tara_adim()
	if _tik < 0.1:
		return
	var dt := _tik
	_tik = 0.0
	var p := player.global_position
	var yol := 0.0 if _eski == Vector3.INF else Vector2(p.x - _eski.x, p.z - _eski.z).length()
	_eski = p
	_hiz = yol / dt if yol < 3.0 else 0.0
	if yol > 0.02:
		_kimildadi = 0.0
	else:
		_kimildadi += dt
		if kademe == SAKIN and kusku <= 0.0 and _bos_t <= 0.0 and _kimildadi > 0.5 and not _acik_kadro and not _temiz_sayac and int(izin["kademe"]) < Yer.IZIN and _bolge_p != Vector3.INF:
			return      # kâğıt soran yerde duran da görülür: konuşurken girip duran Tolga'yı kimse fark etmiyordu
	_dusun(dt, p)


func _dusun(dt: float, p: Vector3) -> void:
	_cerceve_bak(dt)
	_kisi_t -= dt
	if _kisi_t <= 0.0:
		_kisi_t = 0.7
		_kisi_yenile()
	if _temiz_sayac:
		_temiz_bak()
	if _bolge_p == Vector3.INF or _bolge_p.distance_squared_to(p) > 1.0:
		_bolge_p = p
		_bolge_bak(p)
	var kk := int(izin["kademe"])
	if _uzaktan():
		if kademe < ESLIK:      # kapalı kapının önü: nöbetçi surdan inmez
			if _sur == null:
				_sur = SurOnu.new(self)
			_sur.isle(dt, p, kk)
			_goz.goster(kusku / 100.0, kademe, false)
			_soz_t -= dt
			return
		kk = Yer.SERBEST        # kovalayan ordugâh nöbetçisi için burası dışarısıdır
	var kizgin := _davranis(kk)
	if kk > Yer.SERBEST or kizgin > 0.0 or kusku > 0.0 or kademe != SAKIN:
		_tarama_t -= dt
		if _tarama_t <= 0.0 and _li >= _liste.size():
			_tarama_t = 0.5
			_tara_basla()
		_gor_t -= dt
		if _gor_t <= 0.0:
			_gor_t = 0.2
			_goren = _bakan()
		_kadro_hazirla(dt, kk)
	else:
		_goren = null
		_bos_t = 0.0
	_supheyi_isle(dt, kk, kizgin)
	_kademe_isle(dt, p, kk)
	if not _yerler.is_empty() and _gizli.is_empty():
		_gizle_bak(p)
	_goz.goster(kusku / 100.0, kademe, not _gizli.is_empty() and kademe != KOVALAMA)
	_soz_t -= dt


# ---------------------------------------------------------------- yer, kişi

func _cerceve_bak(dt: float) -> void:
	if not _cerceve_oto:
		return
	_cerceve_t -= dt
	if _cerceve_t > 0.0:
		return
	_cerceve_t = 3.0
	if IstBaglama.aktif():
		_cerceve = IstBaglama.xf
		if bolgeler.is_empty():
			bolgeler = Yer.v2()
			_bolge_p = Vector3.INF
		return
	var f: Node3D = load("res://scripts/ui/map_view.gd").field(get_tree())
	if f != null:
		_cerceve = f.global_transform.affine_inverse()
		if bolgeler.is_empty():
			bolgeler = Yer.v1()
			_bolge_p = Vector3.INF


func _kisi_yenile() -> void:
	var ctx := SideEvents.street_ctx(get_tree(), gece())
	var donem := String(_ops.get("donem", {"pre": "once", "conq": "fetih"}.get(ctx["era"], "kusatma")))
	var taraf: String = _ops["taraf"] if _ops.has("taraf") else (BolumSirasi.side() if GameState.flags.has("siege_side") else "")
	var tolga := player.hand_style == "tolga"
	var kilik := "sade"
	if tolga and hud.tolga_wears_kaftan():
		kilik = "osmanli"
	elif tolga and hud.tolga_wears_fez():
		kilik = "fesli"
	var kagit: Array = []
	if tolga:
		for x: String in ["tezkire", "guest_pass"]:
			if GameState.in_pocket(x):
				kagit.append(x)
	var y := {"taraf": taraf, "kilik": kilik, "kagit": kagit, "gece": ctx["night"], "donem": donem}
	if y != _kisi:
		if String(_kisi.get("taraf", taraf)) != taraf:
			_temiz.clear()
		_kisi = y
		izin = _izin_of(bolge)


func gece() -> bool:
	if _ops.has("saat"):
		var s := float((_ops["saat"] as Callable).call())
		return s < 5.5 or s > 20.0
	var se := hud.street_eye
	return se != null and is_instance_valid(se) and bool(se.call("is_night"))


func _izin_of(b: Dictionary) -> Dictionary:
	if b.is_empty() or _gorevli.has(String(b["id"])) or _gorevli.has(String(b["tur"])):
		return {"kademe": Yer.SERBEST, "neden": "", "kagit": ""}
	if _kisi.is_empty():
		_kisi_yenile()
	var y := Yer.izin(b, _kisi, _gosterildi.has(String(b["tur"])))
	if int(y["kademe"]) > Yer.GOZ and _zaman < float(_temiz.get(String(b["tur"]), -1.0)):
		return {"kademe": Yer.GOZ, "neden": "", "kagit": ""}
	return y


## Sorgudan geçip salındı: o türdeki yerde bir daha durdurulmaz. Düşman yerinde yalnız çıkmasına yetecek kadar
func _temize(tur: String, yasak: bool) -> void:
	_temiz[tur] = _zaman + KACMA_SN if yasak else INF
	_temiz_an[tur] = _zaman
	_temiz_sayac = _temiz_sayac or yasak
	izin = _izin_of(bolge)


func _temiz_bak() -> void:
	_temiz_sayac = false
	for t: String in _temiz.keys():
		if _zaman >= float(_temiz[t]):
			_temiz.erase(t)
			izin = _izin_of(bolge)
		elif _temiz[t] != INF:
			_temiz_sayac = true


## Bölge değişince: gösterilen kâğıt da salınmış olmak da o yerin ziyareti boyunca geçer; bir dakika uzak kalınca yeniden sorarlar
func _ziyaret(eski_tur: String) -> void:
	for d: Dictionary in [_gosterildi, _temiz_an]:
		if d.has(eski_tur):
			d[eski_tur] = _zaman
		for t: String in d.keys():
			if _zaman - float(d[t]) > UNUTMA_SN:
				d.erase(t)
				if is_same(d, _temiz_an):
					_temiz.erase(t)


## Kurallı ama nöbetçisi yalnız surun üstünde olan yer
func _uzaktan() -> bool:
	return bool(bolge.get("uzaktan", false)) and int(izin["kademe"]) > Yer.SERBEST


func _sahip() -> String:
	if _uzaktan():
		return _son_sahip
	return String(Yer.satir(bolge, String(_kisi.get("donem", "kusatma"))).get("sahip", _son_sahip))


var _son_sahip := "O"
var _acik_kadro := false        # görünen nöbetçimiz var


func _bolge_bak(p: Vector3) -> void:
	var y := Yer.bul(bolgeler, _cerceve * p)
	var eski := String(bolge.get("id", ""))
	var yeni := String(y.get("id", ""))
	if yeni != eski:
		_ziyaret(String(bolge.get("tur", "")))
	bolge = y
	izin = _izin_of(y)
	if int(izin["kademe"]) <= Yer.GOZ and player.is_on_floor():
		_last_safe = p + Vector3(0, 0.05, 0)
	if yeni == eski:
		return
	if _sur != null and not _uzaktan():
		_sur.cik()
	if not y.is_empty():
		_son_sahip = _sahip()
	if eski != "":
		bolgeden_cikti.emit(eski)
	if yeni != "":
		bolgeye_girdi.emit(yeni)


## Kötü davranışın şüphe hızı (1/sn): çekili kılıç, koşma, tırmanma
func _davranis(kk: int) -> float:
	var s := 0.0
	if bolge.is_empty():
		return s
	if player.has_kept_blade():
		s += 22.0
		_davranis_n = "silah"
	if _hiz > 4.2 and kk >= Yer.GOZ:
		s += 9.0
		if _davranis_n != "silah":
			_davranis_n = "kosma"
	if kk >= Yer.GOZ and player.traversal != null and player.traversal.state != "":
		s += 26.0
		_davranis_n = "tirmanma"
	return s


# ================================================================ gözler

## Yakındaki nöbetçi ve kalabalık: kişiler grubu birkaç karede taranır (kare başına 24 kişi)
func _tara_basla() -> void:
	_liste = get_tree().get_nodes_in_group("persons")
	_liste.append_array(get_tree().get_nodes_in_group("soldiers"))
	_li = 0
	_yeni = []
	_yeni_kal = 0


func _tara_adim() -> void:
	var pp := player.global_position
	var son := mini(_li + 24, _liste.size())
	var sahip := _sahip()
	var ctx := {"place": "CAMP" if String(bolge.get("tur", "")) in ORDUGAH_YERI else "BYZ"}
	while _li < son:
		var n = _liste[_li]
		_li += 1
		if not is_instance_valid(n):
			continue
		var d := (n as Node3D).global_position - pp
		if absf(d.y) > 7.0 or d.x * d.x + d.z * d.z > 484.0 or not (n as Node3D).is_visible_in_tree() or n.has_meta("yer_kurali") or n.has_meta("corpse"):
			continue
		if String(NOBET.get(SideEvents.street_role(n, ctx), "")) != sahip:
			if d.x * d.x + d.z * d.z < 7.3:
				_yeni_kal += 1      # yerin kendi askeri kalabalık sayılmaz: nöbetçilerin arasında yürüyen gizlenmiş olmaz
		elif n.get("rig") != null and not n.has_meta("no_react"):
			_yeni.append(n)
	if _li >= _liste.size():
		_gozcu = _yeni
		_kalabalik = _yeni_kal
		_liste = []
		_li = 0


## Oyuncuyu gören en yakın nöbetçi (sahnenin askeri ya da bizimki); görüş: uzaklık, yüzünün döndüğü yan, aradaki duvar
func _bakan() -> Node3D:
	_goren_u = INF
	if _samanda():
		return null
	var adaylar: Array = []
	var pp := player.global_position
	var menzil := 11.0 if bool(_kisi.get("gece", false)) else 18.0
	if kademe >= KOVALAMA:
		menzil += 8.0
	var hepsi: Array = _gozcu.duplicate()
	for k: Dictionary in _kadro.get(_son_sahip, []):
		if String(k["gorev"]) != "yok" and is_instance_valid(k["n"]) and (k["n"] as Node3D).visible:
			hepsi.append(k["n"])
	for n in hepsi:
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
			continue
		var to: Vector3 = pp - (n as Node3D).global_position
		to.y = 0.0
		var u := to.length()
		if u > menzil or (u > 3.5 and kademe < KOVALAMA and (n as Node3D).global_basis.z.dot(to / u) < 0.2):
			continue
		adaylar.append([u, n])
	adaylar.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(3, adaylar.size()):
		if _goruyor(adaylar[i][1]):
			_goren_u = adaylar[i][0]
			_son_gor = pp
			return adaylar[i][1]
	return null


## Samana görülmeden girdi mi
func _samanda() -> bool:
	return not _gizli.is_empty() and String(_gizli["tur"]) == "saman" and not _gizli_gorundu


func _goruyor(n: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(n.global_position + Vector3(0, 1.6, 0), player.global_position + Vector3(0, maxf(0.6, player.eye_height - 0.1), 0), 1)
	q.exclude = [player.get_rid()]
	var h := player.get_world_3d().direct_space_state.intersect_ray(q)
	return h.is_empty() or (h["position"] as Vector3).distance_to(q.to) < 1.0


# ================================================================ şüphe

func _supheyi_isle(dt: float, kk: int, kizgin: float) -> void:
	karisti = false
	if _hiz < 3.6 and kademe < KOVALAMA and kizgin <= 0.0:
		var n: int = int((_ops["kalabalik"] as Callable).call(player.global_position)) if _ops.has("kalabalik") else _kalabalik
		karisti = n >= 3
	if kademe == KOVALAMA or kademe == ESLIK:
		kusku = maxf(kusku, ESIK_KOV if kademe == KOVALAMA else ESIK_DUR + 5.0)
		return
	if _af > 0.0:
		kusku = maxf(0.0, kusku - 30.0 * dt)
		return
	if kademe <= BAKIS and (hud.line_open or hud.is_choosing()):      # biriyle konuşurken üstüne gelinmez
		return
	var art := 0.0
	if _goren != null:
		art = [0.0, 4.0, 16.0, 45.0][kk] + kizgin
		art *= lerpf(1.25, 0.5, clampf(_goren_u / 18.0, 0.0, 1.0))
		# Kâğıt sorulan yerde uslu uslu duran: soru gelir ama kovalama gelmez
		var tavan := 100.0
		if kizgin <= 0.0:
			tavan = [0.0, 32.0, 74.0, 100.0][kk]
			if kademe == DUR and _hiz < 0.6 and kk < Yer.YASAK:
				art = 0.0
			elif kademe == DUR and kk == Yer.YASAK and _k_t < UYARI_SN:
				tavan = ESIK_KOV - 1.0
		elif kk == Yer.SERBEST:
			tavan = 60.0
		if karisti:
			art *= 0.3
			if kk < Yer.YASAK:
				tavan = minf(tavan, 40.0)
		if not _gizli.is_empty() and String(_gizli["tur"]) == "bank":
			art *= 0.1
		if kusku < tavan:
			kusku = minf(tavan, kusku + art * dt)
		elif art <= 0.0 or kusku > tavan + 1.0:
			kusku = maxf(tavan, kusku - 6.0 * dt)
		_bos_t = 0.0
	else:
		kusku = maxf(0.0, kusku - (18.0 if not _gizli.is_empty() or karisti else 7.0) * dt)
		# Kimse yok ama yer kurallı: bir süre sonra devriye gelir
		_bos_t = _bos_t + dt if kk >= Yer.IZIN and _gizli.is_empty() else 0.0
	if kizgin <= 0.0 and kusku < ESIK_BAK:
		_davranis_n = ""


func _kademe_ol(y: int) -> void:
	if y == kademe:
		return
	var e := kademe
	kademe = y
	_k_t = 0.0
	_durus = 0.0
	_yuru_t = 0.0
	_kos_t = 0.0
	_kayip = 0.0
	_tut = 0.0
	_ayri_t = 0.0
	_cagri = 0
	if e == KOVALAMA:
		_kov_yaz(0.0, false)
	if _qte:
		_qte_yaz("")
	kademe_degisti.emit(e, y, String(bolge.get("id", "")))


func _kademe_isle(dt: float, p: Vector3, kk: int) -> void:
	_k_t += dt
	match kademe:
		SAKIN, BAKIS:
			if _bos_t > (2.5 if kk == Yer.YASAK else 5.0):
				_devriye(p)
			if kusku >= ESIK_KOV:
				_kovala()
			elif kusku >= ESIK_DUR and _goren != null:
				_dur_de()
			elif kusku >= ESIK_BAK:
				_kademe_ol(BAKIS)
				_baktir()
			elif kusku < ESIK_BAK * 0.6:
				_kademe_ol(SAKIN)
				if _bos_t <= 0.0 and _goren == null:
					_hepsi_don()
		DUR:
			_dur_isle(dt, p, kk)
		ESLIK:
			_eslik_isle(dt, p, kk)
		KOVALAMA:
			_kov_isle(dt, p, kk)
		ARAMA:
			if _goren != null and _k_t > 0.6 and (_goren_u < 14.0 or kk == Yer.YASAK):
				_kovala()
			elif _k_t > 9.0:
				kovalama_bitti.emit(true)
				kusku = 24.0
				_kademe_ol(BAKIS)
				_hepsi_don()


## Yakındaki nöbetçiler başını çevirip bakar
func _baktir() -> void:
	for n in _gozcu.slice(0, 4):
		if is_instance_valid(n) and n.get("rig") != null:
			(n.rig as Rig).stare_t = maxf((n.rig as Rig).stare_t, 0.8)


# ---------------------------------------------------------------- "Dur!"

func _dur_de() -> void:
	_kademe_ol(DUR)
	var g := _goren
	var s := "dur_gece" if bool(_kisi.get("gece", false)) and _sahip() == "B" else "dur"
	if int(izin["kademe"]) <= Yer.GOZ and _davranis_n == "silah":
		s = "silah"
	elif int(izin["kademe"]) <= Yer.GOZ and _davranis_n == "kosma":
		s = "kosma"
	_soyle(g, s)
	if g is Person and _kayit_of(g).is_empty():
		(g as Person).emote("point")
	var k := _kayit_of(g)
	if k.is_empty():
		k = _bos_nobetci()
	if not k.is_empty():
		k["gorev"] = "dur"
	durduruldu.emit(g, String(bolge.get("id", "")))


func _dur_isle(dt: float, p: Vector3, kk: int) -> void:
	_baktir()
	if kusku >= ESIK_KOV:
		_kovala()
		return
	if kk <= Yer.GOZ and _davranis_n == "" and _k_t > 1.0:      # yerden çıktı: peşine düşülmez
		kusku = minf(kusku, 30.0)
		_kademe_ol(BAKIS)
		_hepsi_don()
		return
	if _goren == null and _k_t > 1.0:
		_kayip += dt
		if _kayip > 5.0:
			kusku = minf(kusku, 30.0)
			_kademe_ol(BAKIS)
			_hepsi_don()
			return
	else:
		_kayip = 0.0
	if _hiz > 4.2:
		_kos_t += dt
		if _kos_t > 1.0:      # "Dur!" denince koşan kovalanır
			kusku = 100.0
	elif _hiz > 0.6:
		_yuru_t += dt
		_durus = 0.0
		if _yuru_t > 4.0:
			kusku += 14.0 * dt
	else:
		_durus += dt
	if _durus < 0.8 or kk == Yer.YASAK:
		return
	# Durdu: sormaya gelen yanına varınca sorgu
	for k: Dictionary in _kadro.get(_son_sahip, []):
		if String(k["gorev"]) == "dur" and _yatay(k["n"], p) < 2.7:
			_sorgu(k["n"])
			return
	if _goren != null and _kayit_of(_goren).is_empty() and (_goren_u < 5.0 or _durus > 7.0):
		_sorgu(_goren)


func _sorgu(g: Node3D) -> void:
	if kademe != DUR:
		return
	izin = _izin_of(bolge)
	var kagit := String(izin["kagit"])
	var kk := int(izin["kademe"])
	if kk >= Yer.IZIN and kagit != "":
		_gosterildi[String(bolge["tur"])] = _zaman
		player.show_prop(kagit, 2.6)
		if g is Person:
			(g as Person).emote("bow" if kagit == "tezkire" and _sahip() == "O" else "nod")
		_soyle(g, "kagit", true)
		izin = _izin_of(bolge)
		kagit_gosterildi.emit(kagit, String(bolge["id"]))
		_salver(4.0)
	elif kk >= Yer.IZIN:
		_eslik_et(g)
	else:
		# Yalnız davranışı kötüydü: uyarır, kılıcı kınına sokturur, gider
		if player.has_kept_blade():
			player.sheathe_blade()
		if _zaman - _uyari_t > 6.0 and _davranis_n != "silah" and _davranis_n != "kosma":
			_soyle(g, "uyari", true)
		_uyari_t = _zaman
		_salver(5.0)


## Bırakır: şüphe düşer, bir süre üstüne gelinmez
func _salver(af_sn: float) -> void:
	kusku = 8.0
	_davranis_n = ""
	_af = maxf(_af, af_sn)
	_kademe_ol(SAKIN)
	_hepsi_don(3.0)


# ---------------------------------------------------------------- eşlik

func _eslik_et(g: Node3D) -> void:
	var id := String(bolge.get("id", ""))
	var s := "eslik_sehir" if _sahip() == "O" and String(bolge.get("tur", "")) not in ORDUGAH_YERI else "eslik"
	_soyle(g, s, true)
	_cikis = _cikis_bul()
	if not _yakin_mi(_cikis):
		# Otağın, sarayın kapısında dışarısı da kâğıt soruyor (gece ordugâh, şehir): oraya kadar götürür, orada karışmazlar
		var dis := _komsu_tur()
		if dis != "":
			_temize(dis, false)
			_cikis = _cikis_bul()
	if not _yakin_mi(_cikis):      # yerin ortası: uyarır, salar
		_temize(String(bolge.get("tur", "")), int(izin["kademe"]) == Yer.YASAK)
		serbest.emit(id, player.global_position, false)
		_salver(AF)
		return
	_kademe_ol(ESLIK)
	var k := _kayit_of(g)
	if k.is_empty():
		k = _bos_nobetci()
	if not k.is_empty():
		k["gorev"] = "eslik"
		k["tak_n"] = 0
	eslik_basladi.emit(id)


func _yakin_mi(c: Vector3) -> bool:
	return c != Vector3.INF and _yatay_v(c, player.global_position) <= ESLIK_M


func _eslik_isle(dt: float, p: Vector3, kk: int) -> void:
	if kk <= Yer.GOZ:
		_soyle(_goren, "salma")
		serbest.emit(String(bolge.get("id", "")), p, false)
		_salver(AF)
		return
	var k := {}
	for x: Dictionary in _kadro.get(_son_sahip, []):
		if String(x["gorev"]) == "eslik":
			k = x
	if k.is_empty():
		k = _bos_nobetci()
		if not k.is_empty():
			k["gorev"] = "eslik"
			k["tak_n"] = 0
		elif _k_t > 12.0:      # götürecek kimse gelemedi
			_salver(AF)
		return
	var u := _yatay(k["n"], p)
	if _hiz > 4.2 and u > 7.0:
		_kos_t += dt
	elif _kos_t > 0.0:
		_kos_t -= dt * 0.5
	_ayri_t = _ayri_t + dt if u > 13.0 and _k_t > 6.0 else 0.0
	if _kos_t > 1.4 or _ayri_t > 3.0:
		kusku = 90.0
		_kovala()
		return
	# Yerinden kıpırdamıyor: üç kez çağırır, sonra tutup götürür (nöbetçi 4,2 m'de durup bekler)
	if u > 3.6 and _hiz < 0.6:
		_durus += dt
		if _durus > 9.0:
			_durus = 0.0
			_cagri += 1
			if _cagri >= 3:
				_catch(true)
				return
			else:
				_soyle(k["n"], "dur")
	else:
		_durus = maxf(0.0, _durus - dt)
	# Yol kapalıysa (nöbetçi takıldı) kolundan tutup çıkarır
	if int(k.get("tak_n", 0)) >= 3 and _yatay(k["n"], _cikis) > 3.0 and _k_t > 10.0:
		_catch(true)


## Dışarısı: bölgenin çıkışı, yoksa oyuncunun girdiği yer, yoksa çevrede izinli en yakın nokta (hiç yoksa INF). Sınırın birkaç
## metre ötesi alınır: nöbetçi tam sınırda durursa arkasından gelen Tolga hâlâ içeride kalıyordu
func _cikis_bul() -> Vector3:
	if bolge.has("cikis"):
		return _cerceve.affine_inverse() * (bolge["cikis"] as Vector3)
	var c := _cikis_ham()
	if c == Vector3.INF:
		return c
	var p := player.global_position
	var d := Vector3(c.x - p.x, 0, c.z - p.z)
	if d.length() < 0.5:
		return c
	for ek: float in [6.0, 4.0, 2.5]:
		var y := _basilir(c + d.normalized() * ek)
		if y != Vector3.INF:
			return y
	return c


func _cikis_ham() -> Vector3:
	var p := player.global_position
	var son := _last_safe != Vector3.INF and nokta_izni(_last_safe) <= Yer.GOZ
	if son and _last_safe.distance_to(p) < 140.0:
		return _last_safe
	var r0 := 0.0
	for r: float in [8.0, 16.0, 30.0, 55.0, 90.0, 140.0, 220.0, 340.0, 500.0, 750.0, 1100.0]:
		for i in 16:
			var y := Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0))
			var c := _basilir(p + y * r)
			if c == Vector3.INF:
				continue
			# Halkalar seyrek: sınır aynı yönde geriye doğru aranır, eşlik boşuna uzamaz
			var ic := r0
			var dis := r
			for j in 4:
				var o := (ic + dis) * 0.5
				var q := _basilir(p + y * o)
				if q == Vector3.INF:
					ic = o
				else:
					dis = o
					c = q
			return c
		r0 = r
	return _last_safe if son else Vector3.INF


## Bu noktaya bırakılabilir mi: izinli, karada, zemini var, katı değil, surun öte yanı değil. Zemine oturmuş hâli ya da INF
func _basilir(c: Vector3) -> Vector3:
	var uzak := _yatay_v(c, player.global_position) > 30.0
	if _cerceve_oto:
		var w := _cerceve * c
		var v2 := IstBaglama.aktif()
		if IstGeo.su(w.x, w.z) if v2 else World1453.is_water(w.x, w.z):
			return Vector3.INF
		if uzak:      # uzaktaki zemin bastığımız yerin yüksekliğinde değil
			w.y = IstGeo.h(w.x, w.z) if v2 else World1453.surface_h(w.x, w.z)
			c = _cerceve.affine_inverse() * w
	if not _birakilir(c):
		return Vector3.INF
	var fy := Unclip.floor_y(player, c, 6.0, 10.0)
	if is_nan(fy) or Unclip.in_solid(player, Vector3(c.x, fy + 0.9, c.z), 0.3):
		return Vector3.INF
	var y := Vector3(c.x, fy, c.z)
	return y if absf(fy - c.y) < 1.5 or _birakilir(y) else Vector3.INF


## Nöbetçi kimseyi karşı tarafın surunun, kapısının ardına koyamaz
func _birakilir(c: Vector3) -> bool:
	var b := Yer.bul(bolgeler, _cerceve * c)
	if int(_izin_of(b)["kademe"]) > Yer.GOZ:
		return false
	return String(b.get("tur", "")) not in ["sehir", "kapi", "saray", "sur_ustu", "halic_sehir", "galata"] \
		or String(Yer.satir(b, String(_kisi.get("donem", "kusatma"))).get("sahip", "")) == _son_sahip


## Bu yeri saran (önceliği düşük), kâğıt soran ama düşman olmayan yer: otağdan ordugâha, saraydan şehre; tersi olmaz ("": yok)
func _komsu_tur() -> String:
	var tur := String(bolge.get("tur", ""))
	for r: float in [8.0, 16.0, 30.0, 55.0]:
		for i in 8:
			var b := Yer.bul(bolgeler, _cerceve * (player.global_position + Vector3(sin(TAU * i / 8.0) * r, 0, cos(TAU * i / 8.0) * r)))
			if not b.is_empty() and String(b["tur"]) != tur and int(b["onc"]) < int(bolge.get("onc", 0)) and int(_izin_of(b)["kademe"]) == Yer.IZIN and String(Yer.satir(b, String(_kisi.get("donem", "kusatma"))).get("sahip", "")) == _son_sahip:
				return String(b["tur"])
	return ""


# ---------------------------------------------------------------- kovalama

func _kovala() -> void:
	var ilk := kademe != ARAMA
	_kademe_ol(KOVALAMA)
	kusku = maxf(kusku, ESIK_KOV)
	_son_gor = player.global_position
	for k: Dictionary in _kadro.get(_son_sahip, []):
		if String(k["gorev"]) != "yok":
			k["gorev"] = "kova"
	if ilk:
		Audio.sfx_at("bagir", _goren, 4.0, 1.05)
		_soyle(_goren, "kova")
		if _sahip() == "B" and String(_kisi.get("taraf", "")) == "O" and int(izin["kademe"]) == Yer.YASAK:
			_qte_yaz(tr("UI_TRESPASS_WARN"))
		kovalama_basladi.emit(String(bolge.get("id", "")))


func _kov_isle(dt: float, p: Vector3, kk: int) -> void:
	var en := 99.0
	var kac := 0
	for k: Dictionary in _kadro.get(_son_sahip, []):
		if String(k["gorev"]) == "yok":
			continue
		kac += 1
		en = minf(en, _yatay(k["n"], p))
	if kac < 3 and _k_t > 0.4 + kac * 0.9:
		var k := _bos_nobetci()
		if not k.is_empty():
			k["gorev"] = "kova"
	if _qte and _k_t > 2.6:
		_qte_yaz("")
	_kov_yaz(1.0 - clampf(en / 24.0, 0.0, 1.0), true)
	# Kaçtı mı: görünmüyor ve uzak; dışarıda peşinden fazla gelmezler
	var uzak := en > 13.0
	if (_goren == null or en > 24.0) and uzak:
		_kayip += dt * (2.0 if not _gizli.is_empty() else 1.0)
	elif _samanda():
		_kayip += dt * 2.0
	else:
		_kayip = maxf(0.0, _kayip - dt)
	_ayri_t = _ayri_t + dt if kk <= Yer.GOZ and String(bolge.get("tur", "")) != "" or bolge.is_empty() else 0.0
	if _kayip > 5.0 or (_ayri_t > 9.0 and en > 6.0):
		_ara()
		return
	if _samanda():      # yanından geçer, bulamaz
		_tut = 0.0
		return
	for k: Dictionary in _kadro.get(_son_sahip, []):
		if String(k["gorev"]) == "kova" and _yatay(k["n"], p) < 1.45 and absf((k["n"] as Node3D).global_position.y - p.y) < 1.4 and _goruyor(k["n"]):
			_tut += dt
			if _tut > 0.25:
				_catch()
			return
	_tut = 0.0


func _ara() -> void:
	_kademe_ol(ARAMA)
	kusku = 60.0
	var i := 0
	for k: Dictionary in _kadro.get(_son_sahip, []):
		if String(k["gorev"]) == "kova":
			k["gorev"] = "ara"
			k["hedef"] = (_son_gor if _son_gor != Vector3.INF else player.global_position) + Vector3(sin(i * 2.1) * 2.4, 0, cos(i * 2.1) * 2.4)
			i += 1


# ---------------------------------------------------------------- yakalanma (Trespass._catch'in yerine: dayak ve can kaybı yok)

## disari: eşlikte yürümedi ya da yol kapalı: kolundan tutulup dışarı bırakılır (nöbetçi çadırı yok, saat geçmez)
func _catch(disari := false) -> void:
	if _busy:
		return
	_busy = true
	caught += 1
	var no := _is_no
	var id := String(bolge.get("id", ""))
	var sahip := _son_sahip
	var yasak := int(izin["kademe"]) == Yer.YASAK
	_goz.visible = false
	_qte_yaz("")
	_kov_yaz(0.0, false)
	Audio.sfx("cloth", -2.0, 0.8)
	Fx.trauma(0.35)
	if player.zone_focus == ETKILESIM:
		player.zone_focus = ""
	player.frozen = true
	if player.has_kept_blade():
		player.sheathe_blade(true)
	yakalandi.emit(id)
	if GameState.autotest:
		print("YERKURALI yakalandi=%d bolge=%s" % [caught, id])
	await hud.fade_to(1.0, 0.35)
	if no != _is_no or not is_inside_tree():
		return
	if not _gizli.is_empty():
		_cik(false)
	_hepsi_sil()
	var cadirli := false
	var to := _cikis if disari else (safe.call() as Vector3 if safe.is_valid() else Vector3.INF)
	if to == Vector3.INF and not disari:
		var c: Dictionary = _ops.get("cadir", {})
		if c.has(sahip):
			to = c[sahip]
			if _cadir_on.has(sahip) and Unclip.in_solid(player, to + Vector3(0, 0.9, 0), 0.35):
				to = _cadir_on[sahip]
			cadirli = true
		elif bolge.get("cadir") is Vector3:
			to = _cerceve.affine_inverse() * (bolge["cadir"] as Vector3)
			cadirli = true
	if to == Vector3.INF:
		to = _cikis_bul()
	if to == Vector3.INF:      # çevrede izinli yer yok: olduğu yerde salınır (_eslik_et süre tanır)
		to = player.global_position
	var fy := Unclip.floor_y(player, to, 2.0, 6.0)
	if not is_nan(fy):
		to.y = fy + 0.05
	player.global_position = to
	player.velocity = Vector3.ZERO
	_eski = to
	var kart := _kart(cadirli, yasak, sahip)
	if kart != "":
		await hud.card([[kart, 24, Color("f2e6c9")]], 2.2 if not GameState.autotest else 0.3)
		if no != _is_no or not is_inside_tree():
			return
		hud.clear_card()
	kusku = 0.0
	_af = AF
	_davranis_n = ""
	_kademe_ol(SAKIN)
	_bolge_p = Vector3.INF
	_bolge_bak(to)
	await hud.fade_to(0.0, 0.35)
	if no != _is_no or not is_inside_tree():
		return
	player.frozen = false
	_busy = false
	serbest.emit(id, to, cadirli)
	# Çadır hâlâ kurallı bir yerin içindeyse nöbetçi dışarı kadar götürür (kapıda yeniden yakalanıp durmasın)
	if int(izin["kademe"]) >= Yer.IZIN and String(izin["kagit"]) == "":
		_eslik_et(null)


## Karanlıkta yazan: çadırdan salınan; düşmanın eline düşen; kâğıtsız yakalanıp dışarı bırakılan (yazısı tabloya girene dek kartsız)
func _kart(cadirli: bool, yasak: bool, sahip: String) -> String:
	if cadirli:
		return tr("UI_43O_CHAINED")
	if yasak and sahip == "B" and String(_kisi.get("taraf", "")) == "O":
		return tr("UI_TRESPASS_CAUGHT")
	return _yazi("UI_KURAL_DISARI", "")


# ================================================================ nöbetçiler

func _kadro_hazirla(dt: float, kk: int) -> void:
	_kadro_t -= dt
	if _kadro_t > 0.0 or bolge.is_empty() and kademe <= BAKIS:
		return
	var l: Array = _kadro.get(_son_sahip, [])
	var gerek := 3 if kk >= Yer.IZIN or kademe >= DUR else (1 if kusku > 10.0 else 0)
	if l.size() < gerek:
		_kadro_t = 0.6      # her seferinde bir kişi: kurulum tek kareye yığılmaz
		_nobetci_yap(_son_sahip)


func _nobetci_yap(sahip: String) -> Dictionary:
	var i: int = (_kadro.get(sahip, []) as Array).size()
	var g: Person
	match sahip:
		"O":      # yeniçeri: kızıl çuha, börk, mızrak
			g = Person.new({"coat": [Color("b3262d"), Color("9e2a2a"), Color("a83232")][i % 3], "pants": Color("2f4a63"), "hat": "bork",
				"mustache": true, "beard": i == 1, "skin": [Color("d9a47a"), Color("e0b08a"), Color("cf9a70")][i % 3]})
		"G":      # Galata muhafızı: örme zırh, düz miğfer
			g = Person.new({"coat": [Color("5a6a7a"), Color("6a5a4a"), Color("4a5a52")][i % 3], "pants": Color("3a3a40"), "hat": "helm",
				"armor": "mail", "mustache": i != 1, "skin": Color("e8bd98")})
			g.set_meta("gderi_tip", "ceneviz_asker")      # city_life'taki Galata muhafızı: Bizans askerinin giysisini giyiyordu
		_:        # Trespass'ın savunucusuyla aynı
			g = Person.new({"coat": [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96")][i % 3], "pants": Color("3a3a40"), "hat": "helm",
				"mustache": i != 1, "beard": i == 0, "skin": Color("e0b08a")})
	g.name = "YerNobetci_%s%d" % [sahip, i]
	for m: String in ["no_talk", "no_rally", "no_react", "yer_kurali"]:
		g.set_meta(m, true)
	g.visible = false
	g.ready.connect(func(): g.equip("spear" if sahip == "O" else "spear_shield", Color("5a2a24")), CONNECT_ONE_SHOT)
	get_parent().add_child(g)
	g.global_position = player.global_position + Vector3(0, -40, 0)
	var k := {"n": g, "gorev": "yok", "yon": Vector3.ZERO, "y": 0.0, "yol_t": 0.0, "yan": 0.0, "yan_t": 0.0, "kon": Vector3.ZERO, "kon_t": 0.0,
		"hedef": Vector3.INF, "i": i, "takildi": false}
	var l: Array = _kadro.get(sahip, [])
	l.append(k)
	_kadro[sahip] = l
	_guards.append(g)
	_home.append(Vector3.ZERO)
	get_tree().create_timer(1.5, false).timeout.connect(_uyut.bind(k))
	return k


## Görünmeyen nöbetçi kare harcamaz
func _uyut(k: Dictionary) -> void:
	if is_instance_valid(k["n"]) and not (k["n"] as Node3D).visible:
		(k["n"] as Node).process_mode = Node.PROCESS_MODE_DISABLED


func _kayit_of(g) -> Dictionary:
	if g != null:
		for k: Dictionary in _kadro.get(_son_sahip, []):
			if k["n"] == g:
				return k
	return {}


## Boştaki bir nöbetçiyi oyuncunun görmediği bir yerden çıkarır ({}: şimdilik yer yok; sonraki tikte yeniden denenir)
func _bos_nobetci() -> Dictionary:
	var don := {}
	for k: Dictionary in _kadro.get(_son_sahip, []):
		if String(k["gorev"]) == "don" and _yatay(k["n"], player.global_position) < 25.0:
			don = k
		if String(k["gorev"]) != "yok":
			continue
		var y := _gorunmez_yer()
		if y == Vector3.INF:
			break
		var g: Person = k["n"]
		g.process_mode = Node.PROCESS_MODE_INHERIT
		g.global_position = y
		g.discount_move(Vector3.ZERO)
		g.face_toward(player.global_position)
		g.visible = true
		k["y"] = y.y
		k["yol_t"] = 0.0
		k["takildi"] = false
		k["kon"] = y
		k["kon_t"] = 0.0
		k["gorev"] = "geldi"
		_home[_guards.find(g)] = y
		_acik_kadro = true
		return k
	return don


## Kamera görmeyen, zemini olan, katı olmayan yer (12–24 m); her çağrıda dört aday denenir
func _gorunmez_yer() -> Vector3:
	if guards_from != Vector3.INF:
		return guards_from + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.0, 0.0))
	var cam := player.camera
	var pp := player.global_position
	var geri := player.global_basis.z
	for j in 4:
		_yer_i = (_yer_i + 1) % 36
		var a: float = [0.0, 0.5, -0.5, 0.95, -0.95, 1.4, -1.4, 2.0, -2.0][_yer_i % 9]
		var r: float = [13.0, 17.0, 9.0, 23.0][(_yer_i / 9) % 4]
		var c := pp + geri.rotated(Vector3.UP, a) * r
		var fy := Unclip.floor_y(player, c, 3.0, 5.0)
		if is_nan(fy):
			continue
		c.y = fy
		if Unclip.in_solid(player, c + Vector3(0, 0.9, 0), 0.32) or (_cerceve_oto and not _sahibinin_yeri(c)):
			continue
		if cam.is_position_in_frustum(c + Vector3(0, 1.0, 0)) or cam.is_position_in_frustum(c + Vector3(0, 1.9, 0)):
			var q := PhysicsRayQueryParameters3D.create(cam.global_position, c + Vector3(0, 1.7, 0), 1)
			q.exclude = [player.get_rid()]
			if player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				continue
		return c
	return Vector3.INF


## Nöbetçi kendi tarafının yerinden çıkar: kapalı kapının önünde, hendekte, düşman ovasında bitmez
func _sahibinin_yeri(c: Vector3) -> bool:
	var b := Yer.bul(bolgeler, _cerceve * c)
	return not b.is_empty() and not bool(b.get("uzaktan", false)) \
		and String(Yer.satir(b, String(_kisi.get("donem", "kusatma"))).get("sahip", "")) == _son_sahip


## Kurallı ama nöbetçisi görünmeyen yere devriye yollar
func _devriye(p: Vector3) -> void:
	for k: Dictionary in _kadro.get(_son_sahip, []):
		if String(k["gorev"]) in ["devriye", "dur"]:
			return
	var k := _bos_nobetci()
	if not k.is_empty():
		k["gorev"] = "devriye"
		k["hedef"] = p


func _hepsi_don(bekle := 0.0) -> void:
	for l: Array in _kadro.values():
		for k: Dictionary in l:
			if String(k["gorev"]) != "yok":
				k["gorev"] = "don"
				k["bekle"] = bekle


func _hepsi_sil() -> void:
	for l: Array in _kadro.values():
		for k: Dictionary in l:
			_yerine(k)
	_acik_kadro = false


func _yerine(k: Dictionary) -> void:
	k["gorev"] = "yok"
	var g: Person = k["n"]
	if is_instance_valid(g):
		g.visible = false
		g.look_target = null
		g.process_mode = Node.PROCESS_MODE_DISABLED


func _kadro_yurut(delta: float) -> void:
	var p := player.global_position
	var acik := false
	for l: Array in _kadro.values():
		for k: Dictionary in l:
			var is_: String = k["gorev"]
			if is_ == "yok" or not is_instance_valid(k["n"]):
				continue
			acik = true
			var g: Person = k["n"]
			match is_:
				"kova":
					var h := p if _goren != null or _yatay(g, p) < 6.0 else _son_gor
					if h == Vector3.INF:
						h = p
					# Yan yana gelsinler: ikinci ve üçüncü iki yandan sarar
					var u := _yatay(g, h)
					if int(k["i"]) > 0 and u > 5.0:
						h += (h - g.global_position).normalized().rotated(Vector3.UP, PI * 0.5 if int(k["i"]) == 1 else -PI * 0.5) * minf(2.2, u * 0.25)
					_yuru(k, h, KOV_HIZ, 1.0, delta)
				"dur":
					_yuru(k, p, 2.6 if _yatay(g, p) > 6.0 else 1.7, 2.1 if String(izin["neden"]) != "yasak" else 1.2, delta)
				"devriye":
					if _yuru(k, k["hedef"], 1.7, 3.0, delta):
						k["bekle"] = float(k.get("bekle", 0.0)) + delta
						if float(k["bekle"]) > 6.0:
							k["bekle"] = 0.0
							if int(izin["kademe"]) >= Yer.IZIN and _gizli.is_empty():
								k["hedef"] = p
							else:
								k["gorev"] = "don"
				"eslik":
					# Önden yürür, arkasına bakar; Tolga geride kalınca bekler, çok geride kalınca yanına döner
					var u := _yatay(g, p)
					if u > 8.0:
						_yuru(k, p, 2.8, 3.0, delta)
					elif u > 4.2 and _yatay(g, _cikis) < _yatay_v(p, _cikis):
						_dursun(k)
					else:
						_yuru(k, _cikis, 2.5, 0.4, delta)
				"ara":
					if _yuru(k, k["hedef"], 2.2, 0.8, delta):
						g.rotation.y += sin(_zaman * 1.3 + int(k["i"]) * 2.0) * delta * 1.1
				"geldi":
					_dursun(k)
				"don":
					_don(k, delta, p)
	_acik_kadro = acik


func _don(k: Dictionary, delta: float, p: Vector3) -> void:
	var g: Person = k["n"]
	k["bekle"] = float(k.get("bekle", 0.0)) - delta
	if float(k["bekle"]) > 0.0:
		_dursun(k)
		return
	# Geldiği yere yürür; oyuncu görmüyorken gözden çıkar
	var ev: Vector3 = _home[_guards.find(g)]
	if _yuru(k, ev, 1.5, 0.6, delta):
		g.look_target = null
	k["kon_t2"] = float(k.get("kon_t2", 0.0)) - delta
	if float(k["kon_t2"]) <= 0.0:
		k["kon_t2"] = 0.4
		var cam := get_viewport().get_camera_3d()
		if _yatay(g, p) > 32.0 or cam == null or not (cam.is_position_in_frustum(g.global_position + Vector3(0, 1.0, 0)) or cam.is_position_in_frustum(g.global_position + Vector3(0, 1.8, 0))):
			_yerine(k)


func _dursun(k: Dictionary) -> void:
	var g: Person = k["n"]
	if g.look_target != player:
		g.look_target = player


## Bir adım; vardıysa true. Yön en geç 0,12 sn'de bir ve denenen yol (ACIK_M) bitince yeniden bulunur (katıların çevresinden),
## zemin de o sırada ölçülür: takılan karede nöbetçi denenmemiş yere, duvarın ötesine sıçramaz.
func _yuru(k: Dictionary, hedef: Vector3, hiz: float, dur: float, delta: float) -> bool:
	var g: Person = k["n"]
	var to := hedef - g.global_position
	to.y = 0.0
	var u := to.length()
	if u <= dur + (0.35 if g.look_target == player else 0.0):
		_dursun(k)
		k["tak_n"] = 0
		k["kon"] = g.global_position
		k["kon_t"] = 0.0
		return true
	if g.look_target != null:
		g.look_target = null
	k["yol_t"] = float(k["yol_t"]) - delta
	k["yan_t"] = float(k["yan_t"]) - delta
	k["kon_t"] = float(k["kon_t"]) + delta
	if float(k["kon_t"]) > 1.0:      # bir saniyede yarım metre gidemediyse yanından dolaşır
		k["takildi"] = _yatay_v(g.global_position, k["kon"]) < 0.5
		k["tak_n"] = int(k.get("tak_n", 0)) + 1 if bool(k["takildi"]) else 0
		if bool(k["takildi"]):
			k["yan"] = (1.5 if randf() < 0.5 else -1.5)
			k["yan_t"] = 0.9
		k["kon"] = g.global_position
		k["kon_t"] = 0.0
	var adim := minf(minf(hiz * delta, u), ACIK_M)
	if float(k["yol_t"]) <= 0.0 or float(k.get("acik", 0.0)) < adim:
		k["yol_t"] = 0.12
		var d := to / u
		if float(k["yan_t"]) > 0.0:
			d = d.rotated(Vector3.UP, float(k["yan"]))
		k["yon"] = Unclip.free_step(g, d * ACIK_M).normalized()
		var fy := Unclip.floor_y(g, g.global_position + (k["yon"] as Vector3) * ACIK_M * 0.6, 0.9, 2.5)
		if not is_nan(fy):
			k["y"] = fy
		k["acik"] = ACIK_M
	k["acik"] = float(k["acik"]) - adim
	var np: Vector3 = g.global_position + (k["yon"] as Vector3) * adim
	np.y = move_toward(g.global_position.y, float(k["y"]), 5.0 * delta)
	g.global_position = np
	return false


func _yatay(n: Node3D, p: Vector3) -> float:
	return _yatay_v(n.global_position, p)


func _yatay_v(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ================================================================ söz ve ekran

func _soyle(kim: Node3D, ne: String, kesin := false) -> void:
	if kim == null or not is_instance_valid(kim) or bool(_ops.get("sessiz", false)) or (_soz_t > 0.0 and not kesin) or hud.street_busy():
		return
	var s: Array = (SOZ.get(_sahip(), {}) as Dictionary).get(ne, [])
	if s.is_empty():
		return
	if ne == "kova" and String(_kisi.get("kilik", "sade")) != "sade":      # "Frenk casusu!": yalnız Frenk kılığındayken
		return
	_soz_t = 3.0
	# Altyazıdaki ad konuşanın kendisi: gören sarıklı azapsa "Yeniçeri" yazılmaz (kendi nöbetçimizin adı tablodaki gibi)
	var ad: String = s[1]
	if _kayit_of(kim).is_empty():
		var rol: String = SideEvents.street_role(kim, SideEvents.street_ctx(get_tree(), gece()))
		if String(NOBET.get(rol, "")) == _sahip():
			ad = SideEvents.role_label(rol)
	hud.witness_bark(kim, ad, s[0], s[2])


## Yeni ekran yazısı metin tablosuna girene dek eldeki en yakın yazı
func _yazi(yeni: String, eldeki: String) -> String:
	var t := tr(yeni)
	return t if t != yeni else (tr(eldeki) if eldeki.begins_with("UI_") else eldeki)


func _qte_yaz(t: String) -> void:
	if t == "" and not _qte:
		return
	_qte = t != ""
	hud.set_qte(t)


func _kov_yaz(v: float, ac: bool) -> void:
	if ac:
		if not _kov_kutu and hud._chase_box.visible:
			return      # bölümün kendi sayacı açık
		_kov_kutu = true
		hud.set_chase(tr("UI_CH11_T_RUN"), v)
	elif _kov_kutu:
		_kov_kutu = false
		hud.set_chase("", 0.0)


# ================================================================ saklanma

func _gizle_bak(p: Vector3) -> void:
	var en := {}
	var u0 := 1.9
	if _elverir():
		for s: Dictionary in _yerler:
			var u: float = minf(_yatay_v(p, s["yer"]), _yatay_v(p, s["giris"]))
			if u < u0 and absf((s["giris"] as Vector3).y - p.y) < 1.2:
				u0 = u
				en = s
	if en == _yakin and (en.is_empty() or player.zone_focus == ETKILESIM):
		if not en.is_empty() and hud.prompt_text() == "":      # karartma istemi silmiş olabilir
			_istem_geri()
		return
	_yakin = en
	if en.is_empty():
		if player.zone_focus == ETKILESIM:
			player.zone_focus = ""
		_istem_yaz("")
	elif player.zone_focus in ["", ETKILESIM]:      # yan yana iki yer: istem yenisinin yazısına geçer
		player.zone_focus = ETKILESIM
		_istem_yaz(_yazi("UI_KURAL_SAMAN", "E") if String(en["tur"]) == "saman" else tr("UI_PROMPT31O_SIT"))


## Atta, kayıkta (pinned), donukken, merdivende, havada saklanılmaz: E o işindir
func _elverir() -> bool:
	return not player.pinned and not player.frozen and player.move_mode == "walk" and player.is_on_floor() and player.ladder == null


## Bölümün _on_focus'u tanımadığı kimlikte istemi siler (17o, 37o): hepsi yazdıktan sonra bizimki geri konur
func _odak_degisti(id: String) -> void:
	if id == ETKILESIM and _istem != "":
		_istem_geri.call_deferred()


func _istem_geri() -> void:
	if _istem != "" and is_instance_valid(player) and player.focus_id == ETKILESIM:
		_istem_yaz(_istem)


## Ekrandaki istem (bölüm kendi istemini her kare yazıyorsa bunu da okusun)
func istem() -> String:
	return _istem


func _istem_yaz(t: String) -> void:
	var benim := _istem != "" and hud._istem_ham == _istem      # ekrandaki yazı kolda tuş adıyla değişir, ham hâline bakılır
	_istem = t
	if t != "" or benim:      # başkasının yazdığı istem silinmez
		hud.set_prompt(t)


func _etkilesim(id: String) -> void:
	if id != ETKILESIM or _busy or not enabled:
		return
	if not _gizli.is_empty():
		if _giz_t > 0.4:
			_cik(true)
	elif not _yakin.is_empty():
		_gir(_yakin)


func _gir(s: Dictionary) -> void:
	if not _elverir():
		return
	_gizli_gorundu = kademe >= DUR and _bakan() != null and _goren_u < 9.0
	_gizli = s
	_giz_t = 0.0
	_it_t = 0.0
	_kalk = false
	player.velocity = Vector3.ZERO
	player.pinned = true
	player.global_position = s["yer"]
	player.face((s["yer"] as Vector3) + (s["yon"] as Vector3) * 4.0)
	if String(s["tur"]) == "saman":
		player.eye_height = float(s["goz"])
		player.tuck_hand(true)
		Audio.sfx("footstep_grass", -4.0, 0.8)
	else:
		player.sit_view(true)
	_istem_yaz(_yazi("UI_KURAL_CIK", "E"))
	_kimildadi = 0.0
	gizlendi.emit(String(s["tur"]))


## Saklanırken: E ya da zıplama ya da yürüme tuşu çıkarır
func _gizli_kare(delta: float) -> void:
	if not player.pinned or not _yerinde():      # sahne onu başka yere aldı: saklanma biter, geri ışınlanmaz
		_cik(false)
		return
	_giz_t += delta
	var it := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() if InputMap.has_action("move_left") else 0.0
	_it_t = _it_t + delta if it > 0.5 else 0.0
	# Zıplama tuşu bırakılınca kalkar: basılıyken serbest kalsa kalkmakla kalmaz, bir de zıplar
	if _giz_t > 0.4 and Input.is_action_just_pressed("jump"):
		_kalk = true
	if (_kalk and not Input.is_action_pressed("jump")) or (_giz_t > 0.4 and _it_t > 0.35):
		_cik(true)


func _yerinde() -> bool:
	return player.is_inside_tree() and _yatay_v(player.global_position, _gizli["yer"]) < 0.6


## Saklanmayı dışarıdan bitirir: hâlâ yerindeyse yanına çıkar, sahne onu taşımışsa olduğu yerde serbest kalır
func _gizliden_al() -> void:
	if not _gizli.is_empty():
		_cik(_yerinde())


func _cik(duzgun: bool) -> void:
	var s := _gizli
	if s.is_empty():
		return
	_gizli = {}
	_gizli_gorundu = false
	if String(s["tur"]) == "saman":
		player.eye_height = player.eye_rest
		player.tuck_hand(false)
	else:
		player.sit_view(false)
	player.pinned = false
	if duzgun:
		var c: Vector3 = s["giris"]
		var fy := Unclip.floor_y(player, c, 1.0, 2.0)
		player.global_position = Vector3(c.x, (c.y if is_nan(fy) else fy) + 0.05, c.z)
	player.velocity = Vector3.ZERO
	if player.zone_focus == ETKILESIM:
		player.zone_focus = ""
	_yakin = {}
	_istem_yaz("")
	ortaya_cikti.emit()
