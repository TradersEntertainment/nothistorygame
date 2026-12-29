class_name Kalite
extends Node
## KALİTE: 3B görüntü 720 satırda çizilir (yazılar tam boyda). Kare ağırsa basamak iner: önce kenar yumuşatma (kk 4 → 2 → yok), sonra ölçek
## 1 → 0,85 → 0,7, gölge kısalır, puf azalır. sinir: o basamakta katlanılan kare süresi (ms); çok aşılırsa iki basamak birden iner.
## Son basamakta hâlâ ağırsa kabuğa haber verir ("Bu bilgisayarda ağır çalışıyor").

const BAS := [
	{"kk": Viewport.MSAA_4X, "ol": 1.0, "golge": 1.0, "puf": 1.0, "sinir": 20.0}, {"kk": Viewport.MSAA_2X, "ol": 1.0, "golge": 1.0, "puf": 1.0, "sinir": 22.0},
	{"kk": Viewport.MSAA_DISABLED, "ol": 1.0, "golge": 1.0, "puf": 0.9, "sinir": 26.0}, {"kk": Viewport.MSAA_DISABLED, "ol": 0.85, "golge": 1.0, "puf": 0.85, "sinir": 30.0},
	{"kk": Viewport.MSAA_DISABLED, "ol": 0.7, "golge": 0.7, "puf": 0.7, "sinir": 30.0}, {"kk": Viewport.MSAA_DISABLED, "ol": 0.6, "golge": 0.45, "puf": 0.55, "sinir": 30.0},
]

var golge := 1.0

var d: Demo
var basamak := 0
var acik := false
var _bek := 0.0
var _agir := 0


func kur(p: Demo) -> void:
	d = p
	get_viewport().size_changed.connect(_uygula)
	basamak = int(d.kopru.param("kalite", "0"))
	_uygula()


func _uygula() -> void:
	var h := maxf(1.0, float(DisplayServer.window_get_size().y))
	var b: Dictionary = BAS[basamak]
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = clampf(720.0 / h, 0.25, 1.0) * float(b["ol"])
	get_viewport().msaa_3d = b["kk"]
	d.efekt.yogunluk = b["puf"]
	golge = b["golge"]      # gölgeyi kapatmak bütün malzemeleri yeniden derletir (1 sn donma): uzaklığı kısalır, kapanmaz
	d.saha.gunes.directional_shadow_max_distance = d.saha.golge_menzil * golge


func _process(dt: float) -> void:
	if not acik:
		return
	_bek -= dt / maxf(Engine.time_scale, 0.05)
	if _bek > 0.0:
		return
	_bek = 0.5
	var sinir: float = BAS[basamak]["sinir"]
	_agir = _agir + 1 if d.olcer.canli > sinir else maxi(0, _agir - 1)
	if _agir >= (2 if basamak < 2 else 4):
		_agir = 0
		_bek = 1.2
		if basamak < BAS.size() - 1:
			basamak = mini(BAS.size() - 1, basamak + (2 if d.olcer.canli > sinir * 1.7 else 1))
			print("OLC KALITE basamak=%d kare=%.1f" % [basamak, d.olcer.canli])
			_uygula()
		elif d.olcer.canli > 50.0:
			d.kopru.agir()
			acik = false
