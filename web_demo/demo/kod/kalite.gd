class_name Kalite
extends Node
## KALİTE: 3B görüntü 720 satırda başlar (yazılar hep tam boyda). Makine rahatsa 1080 satıra çıkar, kare ağırsa basamak iner, hafifleyince geri çıkar.
## İnerken sıra: satır (1080 → 720), kenar yumuşatma (kk 4 → 2 → yok), sonra uzaktaki ayrıntı, gölge, puf; satır en son ve en az 554'e (bulanık durmaz).
## YAVAŞ SAYMA KURALI: kare aralığı uzun VE karenin gerçek işi (Olcer.is_ms) de uzunsa. Tarayıcı kareyi kendisi 30'a kilitlemişse (pil tasarrufu)
## aralık 33 ms olur ama iş kısa kalır: basamak inmez. İnmek iki kez işe yaramadıysa (süre %8 bile kısalmadı) sebep görüntü değildir: geri çıkılır
## ve süre belirgin uzamadıkça bir daha denenmez.
## sinir: o basamakta katlanılan kare aralığı (ms). cik: bu basamağa ancak iş onun sınırının bu payından kısaysa çıkılır.
## Son basamakta hâlâ ağırsa kabuğa haber verir ("Bu bilgisayarda ağır çalışıyor").
## Sınama: ?kalite=n basamağı sabitler, ?kalite=oto botla da işletir · ?satir=2160 satır sayısı (afiş çekimi ve ekran kartı yükü denemesi)

const BAS := [
	{"satir": 1080, "kk": Viewport.MSAA_4X, "golge": 1.0, "harita": 2048, "puf": 1.0, "ayrinti": 1.0, "sinir": 18.0, "cik": 0.36},
	{"satir": 720, "kk": Viewport.MSAA_4X, "golge": 1.0, "harita": 2048, "puf": 1.0, "ayrinti": 1.0, "sinir": 20.0, "cik": 0.55},
	{"satir": 720, "kk": Viewport.MSAA_2X, "golge": 1.0, "harita": 2048, "puf": 1.0, "ayrinti": 1.0, "sinir": 22.0, "cik": 0.55},
	{"satir": 720, "kk": Viewport.MSAA_DISABLED, "golge": 1.0, "harita": 2048, "puf": 0.9, "ayrinti": 1.0, "sinir": 26.0, "cik": 0.55},
	{"satir": 662, "kk": Viewport.MSAA_DISABLED, "golge": 0.85, "harita": 1536, "puf": 0.8, "ayrinti": 2.0, "sinir": 30.0, "cik": 0.55},
	{"satir": 605, "kk": Viewport.MSAA_DISABLED, "golge": 0.65, "harita": 1024, "puf": 0.65, "ayrinti": 3.0, "sinir": 30.0, "cik": 0.55},
	{"satir": 554, "kk": Viewport.MSAA_DISABLED, "golge": 0.45, "harita": 1024, "puf": 0.5, "ayrinti": 4.0, "sinir": 30.0, "cik": 0.55},
]
const ILK := 1              # başlangıç basamağı
const IS_PAY := 0.70        # işin sınıra oranı bunun altındaysa bekleten görüntü değildir
const CIK_SAY := 8          # üst üste kaç yarım saniye rahat gitmeli

var golge := 1.0
var d: Demo
var basamak := ILK
var acik := false:
	set(v):
		var k: String = d.kopru.param("kalite")
		acik = v and k == "" or k == "oto"      # ?kalite=n sabitler, ?kalite=oto botla da işletir
		_bek = 1.5      # başlar başlamaz karar verme: sayfanın kendi geçişi sürüyor
var _bek := 0.0
var _agir := 0
var _rahat := 0
var _once := 0.0            # inmeden önceki süre (iş ölçülüyorsa iş, yoksa kare aralığı)
var _cikti := false         # son değişiklik yukarı mıydı
var _bosa := 0              # üst üste işe yaramayan inişler
var _donus := ILK           # o inişlerden önceki basamak
var _bos_kare := 0.0        # inmenin hızlandıramadığı süre: bu kadarına razı olunur
var _yasak := 0.0           # bu süre boyunca (sn) yukarı çıkılmaz
var _tavan := 0             # bundan yukarı çıkılmaz
var _harita := 0


func kur(p: Demo) -> void:
	d = p
	get_viewport().size_changed.connect(_uygula)
	var k := d.kopru.param("kalite")
	basamak = clampi(int(k), 0, BAS.size() - 1) if k.is_valid_int() else ILK
	_uygula()


func _uygula() -> void:
	var h := maxf(1.0, float(DisplayServer.window_get_size().y))
	var b: Dictionary = BAS[basamak]
	var v := get_viewport()
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var elle := d.kopru.param("satir")
	var satir := float(b["satir"]) if elle == "" else float(elle) * minf(1.0, float(b["satir"]) / 720.0)
	v.scaling_3d_scale = clampf(satir / h, 0.25, 1.0 if elle == "" else 2.0)
	v.msaa_3d = b["kk"]
	v.mesh_lod_threshold = b["ayrinti"]
	if _harita != int(b["harita"]):
		_harita = b["harita"]
		RenderingServer.directional_shadow_atlas_set_size(_harita, true)
	d.efekt.yogunluk = b["puf"]
	golge = b["golge"]      # gölgeyi kapatmak bütün malzemeleri yeniden derletir (1 sn donma): uzaklığı kısalır, kapanmaz
	d.saha.gunes.directional_shadow_max_distance = d.saha.golge_menzil * golge


func _gec(yeni: int, neden: String) -> void:
	basamak = clampi(yeni, 0, BAS.size() - 1)
	print("OLC KALITE basamak=%d %s kare=%.1f is=%.1f" % [basamak, neden, d.olcer.canli, d.olcer.is_ms])
	_agir = 0
	_rahat = 0
	_bek = 1.6
	_uygula()


func _process(dt: float) -> void:
	if not acik:
		return
	var g := dt / maxf(Engine.time_scale, 0.05)
	_yasak -= g
	_bek -= g
	if _bek > 0.0:
		return
	_bek = 0.5
	var kare: float = d.olcer.canli
	var isi: float = d.olcer.is_ms
	var sinir: float = BAS[basamak]["sinir"]
	if _once > 0.0:      # az önce inildi: işe yaradı mı?
		_bosa = _bosa + 1 if (isi if isi >= 0.0 else kare) > _once * 0.92 else 0
		_once = 0.0
		if _bosa >= 2:
			_bosa = 0
			_yasak = 0.0
			_bos_kare = kare
			_gec(_donus, "geri (inmek hizlandirmadi)")
			return
	if kare < _bos_kare * 0.6:
		_bos_kare = 0.0      # bekleten şey kalktı
	var agir := kare > maxf(sinir, _bos_kare * 1.2) and (isi < 0.0 or isi > sinir * IS_PAY)
	_agir = _agir + 1 if agir else maxi(0, _agir - 1)
	if _agir >= (2 if basamak <= 2 else 4):
		if basamak < BAS.size() - 1:
			_once = isi if isi >= 0.0 else kare
			if _bosa == 0:
				_donus = basamak
			if _cikti:      # yeni çıkılmıştı, tutmadı: o basamak bu oyunda bir daha denenmez (görüntü gidip gelmesin)
				_tavan = basamak + 1
			_cikti = false
			_yasak = 12.0
			_gec(basamak + (2 if kare > sinir * 1.7 and basamak > 0 else 1), "asagi")
		elif kare > 50.0:
			d.kopru.agir()
			acik = false
		return
	if basamak > _tavan and _yasak <= 0.0:
		var ust: float = BAS[basamak - 1]["sinir"]
		_rahat = _rahat + 1 if (isi >= 0.0 and isi < ust * float(BAS[basamak - 1]["cik"])) or kare < ust * (0.8 if isi < 0.0 else 0.45) else maxi(0, _rahat - 2)
		if _rahat >= CIK_SAY:
			_cikti = true
			_yasak = 2.0
			_gec(basamak - 1, "yukari")
