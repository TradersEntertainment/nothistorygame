extends Node
## AÇIK DÜNYA · GÜNÜN AKIŞI: görevler arasında saat yürür; güneş, ay (gerçek evresi, 22 Mayıs tutulması), yıldızlar, pus, gölge, meşaleler,
## pencereler ve kalabalık ona uyar. Sahne yeniden kurulmaz: bölümün kendi göğü ve ışığı devralınır, oradan yumuşakça ilerler.
## const Akis := preload("res://scripts/acikdunya/gun_akisi.gd")
##   Akis.kur(bölüm, {bolum: "11", bas: true, saat, gun: [25, 4], hiz, ak, kuzey, ses: {gunduz, gece}}) → düğüm · Akis.ornek
##     saat verilmezse bölümün BİTTİĞİ an (bas: true → açıldığı an). Kurulumun ağır yanı sonraki karelere bölünür: hazir_mi() · hazirla() hemen bitirir
##   ak(hiz) saat yürür · dur() · yola_bagla(oyuncu, hedef, gün, saat) gün batımı yolda olur (yol kısaysa false) · yol_kalan()
##   plan("12", hedefe kaç metre) sonraki göreve ne kadar var
##   await gecir(gün, saat, {saniye}) hızlanan gök · await ates_basi(oyuncu, ateş) · await uyu(oyuncu, yatak) · dinlenme_yeri(...) E ile dinlenme
##   kalabalik_ekle(kişiler, {gece, uyur}) · mesale_ekle(ışık, alevler) · gece_dugumu_ekle(n) · gunduz_dugumu_ekle(n)
##   esitle(gün, saat) görev kendi vaktini değiştirdiyse · gece_mi() · dilim() · gunduz_payi() · kalabalik_payi() · ay_evresi() · saat_yazi() · vakit() / vakit_yukle(d) (kayıt için)

signal saat_degisti(saat: float)            # oyun saatiyle her çeyrekte
signal dilim_degisti(dilim: String)         # gece safak sabah ogle ikindi aksam alaca
signal gun_degisti(gun: int)
signal tutulma_basladi
signal gecis_basladi
signal gecis_bitti
signal yol_vardi(kalan: float)              # hedefe varıldı; kalan: gök hedef saatin kaç saat gerisinde

const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")
const Palet := preload("res://scripts/acikdunya/gun_palet.gd")
const Gok := preload("res://scripts/acikdunya/gun_gok.gd")
const Cevre := preload("res://scripts/acikdunya/gun_cevre.gd")
const Gecis := preload("res://scripts/acikdunya/gun_gecis.gd")

const ADIM := 0.25                 # sn: bundan sık iş yapılmaz
const HIZ := 0.5                   # oyun dakikası / saniye (bir gün 48 dakika)
const YOL_HIZ := 6.0               # yolda göğün en hızlı akışı (oyun dakikası / sn); 1 saat ≈ 52 m koşu
const YOL_HIZ_EN := 12.0           # geride kalınca (at, kayık yayadan hızlı)
const TARA_US := 220               # kurulumun kare başına payı; oyuncu otururken (gecisde) TARA_US_GECIS
const TARA_US_GECIS := 2500
const YILDIZ_ISIGI := 0.24         # aysız gecede yön veren en az ışık (şekiller seçilsin)
const AY_RENK := Color("9fb4ff")
const ARA_RENK := Color("b4a6b8")
const GOLGE_GECE := 22.0           # Night ile aynı (ay gölgesinin dişi)

static var ornek: Node = null

var gun := 0
var saat := 12.0
var hiz := HIZ
var kip := "dur"                   # dur · ak · yol
var y := 0.0                       # güneşin yüksekliği (derece)
var g := {}                        # göğün hâli, sahne takımında
var kuzey := Basis.IDENTITY        # kuzey −Z, doğu +X → sahne
var gok: Node3D
var cevre: RefCounted
var isik: DirectionalLight3D
var ortam: WorldEnvironment
var gecisde := false
var us_son := 0                    # son adımın süresi (µs)

var _o := {}
var _sahne: Node
var _t := 0.0
var _env: Environment
var _sm: ProceduralSkyMaterial
var _gm: ShaderMaterial
var _gm_ilk := {}
var _isik_s: GDScript
var _fark: Array = []
var _bulut0 := Color.TRANSPARENT   # bölümün kendi bulut rengi
var _iz: Array = []                # son yazılan görünüş (bölüm sonradan değiştirdiyse yeniden devralınır)
var _guc_fark := 0.0
var _guc0 := 0.0                   # bölümün kendi ışık gücü
var _y0 := 0.0
var _sabah0 := false
var _z0 := 0.0                     # başlangıç anı (saat, sürekli)
var _yon0 := Vector3.ZERO          # bölümün ışığının yönü
var _q := Quaternion.IDENTITY
var _yon := Vector3.UP
var _yon_hedef := Vector3.UP
var _kaynak := ""
var _kaynak0 := ""
var _kk := 1.0                     # ışık kaynağı değişirken sönme payı
var _guc := 0.0
var _renk := Color.WHITE
var _golge_g := 55.0
var _golge_o := 0.92
var _py := 999.0
var _hz := -1.0
var _grad: Gradient
var _grad_k := -1.0
var _kd0 := 0.0
var _yan: Array = []
var _yan0 := 1.0
var _eski_ay: Array = []
var _yildiz_eski: Array = []
var _kam_p := Vector3.ZERO
var _kam_y := Vector3.FORWARD
var _dilim := ""
var _ceyrek := -1
var _yol := {}
var _yol_v := 0.0                  # yolda o anki akış (oyun dakikası / sn)
var _kuyruk: Array = []            # daha gezilmemiş düğümler
var _su0 := Color.BLACK            # devralınan andaki tablo değerleri: suyun kendi rengi bundan farkıyla saklanır
var _su0_g := 0.0
var _tut := false
var _v1: Node3D                    # eski dünya (World1453 bölgesi) / v2: kuzey bunlardan
var _v2: Node3D
var ay_perde := 1.0                # hızlı geçiş: gün atlarken ay görünmez


# ------------------------------------------------------------------ kurulum

static func kur(sahne: Node, o := {}) -> Node:
	if is_instance_valid(ornek) and ornek._sahne == sahne and not ornek.is_queued_for_deletion():
		return ornek
	var n: Node = load("res://scripts/acikdunya/gun_akisi.gd").new()
	n.name = "GunAkisi"
	n._o = o
	n._sahne = sahne
	sahne.add_child(n)
	return n


func _ready() -> void:
	ornek = self
	process_priority = 50
	var b := str(_o.get("bolum", ""))
	if b == "" and _sahne.scene_file_path != "":
		b = _sahne.scene_file_path.get_file().get_basename().trim_prefix("chapter")
	var v := Takvim.bolum_vakti(b, not bool(_o.get("bas", false)))
	gun = v[0] if not v.is_empty() else Takvim.gun(24, 4)
	saat = v[1] if not v.is_empty() else 12.0
	if _o.get("gun") is Array:
		gun = Takvim.gun(_o["gun"][0], _o["gun"][1])
	elif _o.get("gun") is int:
		gun = _o["gun"]
	saat = float(_o.get("saat", saat))
	hiz = float(_o.get("hiz", HIZ))
	cevre = Cevre.new()
	_isik_s = load("res://scripts/level/isik.gd")
	_ara()
	_hesapla()
	_kuzey_bul()
	_hesapla()
	_devral()
	gok = Gok.new()
	gok.name = "GunGok"
	add_child(gok)
	gok.kur(_sm != null)
	cevre.kur(self)
	_kuyruk = [_sahne]
	if _o.get("ak", false):
		kip = "ak"
	_dilim = Takvim.dilim(saat, y)
	_ceyrek = int(saat * 4.0)
	_uygula(ADIM, true, false)


## Tek karede yalnız göğü, güneşi ve dünyayı arar (gök üst katlardadır). Ağacın kalanını _topla_adim sonraki karelerde gezer
func _ara() -> void:
	ortam = null
	isik = null
	_yan.clear()
	var gezilen := {}
	var kat: Array = [_sahne]
	while not kat.is_empty() and ortam == null:
		var alt: Array = []
		for n: Node in kat:
			if n is SubViewport or n == self:
				continue
			_gok_dugumu(n, [])
			if not (n is GeometryInstance3D or n is CollisionObject3D or n is CanvasLayer or n is Light3D or n is Skeleton3D):
				gezilen[n] = true
				alt.append_array(n.get_children())
		kat = alt
	var isiklar: Array = []
	for l in _sahne.find_children("*", "DirectionalLight3D", true, false):
		if l.get_viewport() != _sahne.get_viewport():      # konuşma kartının portre stüdyosu: 1,25'lik ışığı güneş sanılıyor, ordugâhın güneşi 0,09'a iniyordu
			continue
		_gok_dugumu(l, isiklar)
		var ust := l.get_parent()
		if not gezilen.has(ust) and not (gok != null and gok.is_ancestor_of(l)):      # diski, yıldızları ışığın yanındadır
			gezilen[ust] = true
			for c in ust.get_children():
				_gok_dugumu(c, [])
	if _v1 == null and _v2 == null and not is_instance_valid(IstBaglama.dunya):      # eski dünya daha derinde olabilir: sahnenin kuzeyi ondan
		for n in _sahne.find_children("*", "SiegeField", true, false):
			_v1 = n
			break
	_env = null
	_sm = null
	_gm = null
	if ortam:
		_env = ortam.environment
		_env.set_meta("kendi_tonu", true)      # Look.apply_env kalite değişince baştan yazmasın
		if _env.background_mode == Environment.BG_SKY and _env.sky:
			_sm = _env.sky.sky_material as ProceduralSkyMaterial
			_gm = _env.sky.sky_material as ShaderMaterial
			_env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL      # gök renklenirken yansıma küpü tek karede değil parça parça süzülür
	for l: DirectionalLight3D in isiklar:
		if isik == null or l.light_energy > isik.light_energy:
			isik = l
	if _o.get("isik") is DirectionalLight3D:
		isik = _o["isik"]
	for l: DirectionalLight3D in isiklar:
		if l != isik:
			_yan.append([l, l.light_energy])


func _gok_dugumu(n: Node, isiklar: Array) -> void:
	if n is DirectionalLight3D:
		var l := n as DirectionalLight3D
		if not l.has_meta("sky_body_only") and l.is_visible_in_tree() and l.sky_mode != DirectionalLight3D.SKY_MODE_SKY_ONLY and not l in isiklar:
			isiklar.append(l)
	elif n is WorldEnvironment:
		if ortam == null and (n as WorldEnvironment).environment:
			ortam = n
	elif n.get_script() == null:
		return
	elif n is SkyBody:
		if n in _eski_ay:
			return
		if n.is_moon and n.visible and bool(_o.get("devir", true)) and Takvim.gunes_y(gun, saat) < -3.0:
			_eski_ay.append(n)      # bölümün kendi ayı, oyuncu başka yöne bakınca yerini gerçeğine bırakır
		else:
			n.visible = false
			n.set_process(false)
	elif n is MultiMeshInstance3D:
		if (n.get_script() as Script).resource_path.ends_with("star_field.gd") and not n in _yildiz_eski:
			_yildiz_eski.append(n)      # yenisi pişince (gun_gok) gizlenir
	elif n is IstDunya:
		_v2 = n
	elif n is SiegeField and _v1 == null:
		_v1 = n
	elif n.has_method("stop_dawn"):
		n.stop_dawn()               # surun kendi ağarma tween'i sürüyorsa gök iki elden boyanmasın


## Ağacı verilen süre kadar gezer; bitince ışıklar alevleriyle eşlenir (cevre.is_adim)
func _topla_adim(us: int) -> void:
	var son := Time.get_ticks_usec() + us
	var gec: Array = []
	while not _kuyruk.is_empty() and Time.get_ticks_usec() < son:
		var n = _kuyruk.pop_back()
		if not is_instance_valid(n) or not (n as Node).is_inside_tree() or n is SubViewport or n == self:
			continue
		_gok_dugumu(n, gec)
		# Kişinin iskeletinde aranan tek şey elindeki meşale (gece dolgusunu cevre kendi gezer)
		if not cevre.topla(n) or (n.is_in_group("persons") and (n as Node).find_children("*", "OmniLight3D", true, false).is_empty()):
			continue
		_kuyruk.append_array(n.get_children())
	for l: DirectionalLight3D in gec:      # derindeki dolgu ışığı
		if l != isik and not _yan.any(func(a: Array) -> bool: return a[0] == l):
			_yan.append([l, l.light_energy])
	if _kuyruk.is_empty():
		cevre.bitir()
		_py = 999.0      # yeni bulunan su ve ışıklar da boyansın


func hazir_mi() -> bool:
	return cevre != null and cevre.hazir


func hazirla() -> void:
	while not cevre.hazir:
		if _kuyruk.is_empty():
			cevre.is_adim(100000)
		else:
			_topla_adim(100000)
	_uygula(ADIM, true, false)
	cevre.is_adim(1000000)


## Sahnenin kuzeyi: v2 (kuzey −Z), eski dünya (kuzey yerel −X), yoksa bölümün kendi güneşi o saatteki güneş sayılır
func _kuzey_bul() -> void:
	var d := _duz(Vector3.FORWARD)
	if _o.get("kuzey") is Vector3:
		d = _duz(_o["kuzey"])
	else:
		if _v2 == null and is_instance_valid(IstBaglama.dunya) and IstBaglama.dunya.is_inside_tree():
			_v2 = IstBaglama.dunya
		if _v2:
			d = _duz(-_v2.global_basis.z)
		elif _v1:
			d = _duz(-_v1.global_basis.x)
		elif isik:
			var a: Vector3 = g["gunes"] if y > -2.0 else g["ay"]
			var b := isik.global_basis.z
			if Vector2(a.x, a.z).length() > 0.05 and Vector2(b.x, b.z).length() > 0.05:
				d = Vector3.FORWARD.rotated(Vector3.UP, atan2(b.x, b.z) - atan2(a.x, a.z))
	kuzey = Basis(d.cross(Vector3.UP), Vector3.UP, -d)


static func _duz(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z).normalized() if Vector2(v.x, v.z).length() > 0.01 else Vector3.FORWARD


## Bölümün o anki görünüşü ile tablonun farkı saklanır; güneş uzaklaştıkça fark söner, aynı yüksekliğe dönünce geri gelir
func _devral() -> void:
	_y0 = y
	_sabah0 = saat < 12.0
	_z0 = _an()
	_kd0 = _kd()
	_kaynak = _kaynak_sec()
	_kaynak0 = _kaynak
	_grad_k = -1.0      # renk eğrisinin dokusu yeniden kurulur (eskisi bu Gradient'e bağlı değildir)
	_gm_ilk.clear()
	var p := Palet.satir(y, _sabah0)
	_su0 = p[Palet.AD.SU]
	_su0_g = p[Palet.AD.SU_G]
	var b := p.duplicate()
	var A := Palet.AD
	if _env:
		b[A.ORTAM] = _env.ambient_light_color
		b[A.ORTAM_G] = _env.ambient_light_energy
		b[A.SIS] = _env.fog_light_color
		b[A.POZ] = _env.tonemap_exposure
		if _env.fog_enabled and _env.fog_mode == Environment.FOG_MODE_EXPONENTIAL:
			b[A.SIS_Y] = _env.fog_density
		if _env.adjustment_enabled:
			b[A.DOYGUN] = minf(_env.adjustment_saturation, 1.12)
			b[A.KARSIT] = _env.adjustment_contrast
			_grad = Gradient.new()
			_grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		if _sm:
			b[A.TEPE] = _sm.sky_top_color
			b[A.UFUK] = _sm.sky_horizon_color
			b[A.YER_UFUK] = _sm.ground_horizon_color
			b[A.YER_DIP] = _sm.ground_bottom_color
			b[A.EGRI] = _sm.sky_curve
			b[A.YER_EGRI] = _sm.ground_curve
		elif _gm:
			for ad: String in IstGok.renk("gunduz").keys() + BICIM_AD.keys() + ["ortam_carpan"]:
				var x = _gm.get_shader_parameter(ad)
				if x != null:
					_gm_ilk[ad] = x
	cevre.su_tazele()
	if isik:
		b[A.GUNES] = isik.light_color if (_kaynak == "gunes") == (isik.light_color.r > isik.light_color.b) else p[A.GUNES]
		isik.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY      # göğün güneş parıltısı artık kubbede; bulut kayınca güneş kaymaz
		_yon0 = isik.global_basis.z.normalized()
		_golge_o = isik.shadow_opacity
		if _kaynak == "gunes":
			_golge_g = clampf(isik.directional_shadow_max_distance, 30.0, 120.0)
		_yon = _yon0
	if _sm and _sm.sky_cover != null and _bulut0 == Color.TRANSPARENT:
		_bulut0 = _sm.sky_cover_modulate
	_fark = Palet.fark(b, p)
	_fark[A.GUC] = 0.0
	_yan0 = _parlak(p)
	if isik:
		_guc0 = isik.light_energy
		_guc_fark = _guc0 - _guc_hesap(p)
		var a := _kaynak_yon()
		_q = Quaternion(a, _yon0) if bool(_o.get("devir", true)) and a.dot(_yon0) > -0.98 else Quaternion.IDENTITY


func _exit_tree() -> void:
	if ornek == self:
		ornek = null
	if cevre:
		cevre.birak(get_tree())
	if _sm:
		_sm.remove_meta("bulutsuz")
	if _isik_s:      # ortak denge tablosu bütün oyunun: kendi değerlerine döner
		for t in ["gunduz", "gece"]:
			_isik_s.denge[t] = (_isik_s.DENGE[t] as Dictionary).duplicate()


## Dünya uyutulup (ortulu_gecis: gizli pencerede bekler) geri getirildiyse kaldığı yerden sürer
func _enter_tree() -> void:
	if gok != null and (ornek == null or not is_instance_valid(ornek)) and get_viewport() == get_tree().root:
		ornek = self
		_uyandi.call_deferred()


func _uyandi() -> void:
	if not is_inside_tree() or not _yerinde():
		return
	cevre.uyan(get_tree())
	_py = 999.0
	_uygula(ADIM, true, false)


## Bölümün göğü ve güneşi ağaçta mı (dünya emanete alınırken bir an değildir)
func _yerinde() -> bool:
	return not is_instance_valid(isik) or isik.is_inside_tree()


# ------------------------------------------------------------------ saat

func ak(yeni_hiz := -1.0) -> void:
	_tazele()
	if yeni_hiz >= 0.0:
		hiz = yeni_hiz
	kip = "ak"


func dur() -> void:
	kip = "dur"


## Saat, oyuncu hedefe yaklaştıkça ilerler: yolda güneş batar, varınca sonraki görevin saatidir. Duran oyuncuda saat de durur.
## Ara 9 saatten uzunsa ya da yol o kadar saate yetmeyecek kadar kısaysa (yol_yeter) false döner: ateş başı ya da yatak gerekir
func yola_bagla(oyuncu: Node3D, hedef: Variant, hg: int, hs: float) -> bool:
	var fark := (hg - gun) * 24.0 + hs - saat
	if fark < 0.0 or oyuncu == null:
		return false
	var yol := {"o": oyuncu, "h": hedef, "p": oyuncu.global_position}
	if not yol_yeter(fark, _uzaklik(yol)):
		return false
	_tazele()
	yol.merge({"z0": _an(), "z1": _an() + fark, "u0": maxf(_uzaklik(yol), 1.0), "k": 0.0})
	_yol = yol
	_yol_v = 0.0
	kip = "yol"
	return true


## Koşan oyuncu bu kadar metrede bu kadar saati göğü sıçratmadan geçirebilir mi (kuş uçuşu ölçülür: gerçek yol daha uzundur)
static func yol_yeter(fark: float, metre: float) -> bool:
	return fark <= 9.0 and fark * 60.0 / YOL_HIZ <= maxf(metre - 6.0, 0.0) / Player.RUN + 0.5


## Yolda gök hedef saatin kaç saat gerisinde (0: tamam). Varışta büyükse görevden önce await gecir(...) / ates_basi(...)
func yol_kalan() -> float:
	return maxf(float(_yol["z1"]) - _an(), 0.0) if _yol.has("z1") else 0.0


func _uzaklik(yol: Dictionary) -> float:
	var h = yol["h"]
	var p: Vector3 = h if h is Vector3 else ((h as Node3D).global_position if is_instance_valid(h) else Vector3.INF)
	return (yol["o"] as Node3D).global_position.distance_to(p) if is_instance_valid(yol["o"]) and p.is_finite() else 0.0


## Sonraki görevin günü ve saatine göre ne gerekir: {tur: "ayni" | "yol" | "bekle" | "geri", fark: saat, gun, saat}
## metre: görevin yerine kuş uçuşu uzaklık. Verilmezse yalnız araya bakılır ("yol" sözü yola_bagla'da yeniden sınanır)
## "geri": görev takvimde daha erken (dosya sırası): bu Büro'nun girdabıdır, günün akışıyla geçilmez
func plan(bolum: String, metre := INF) -> Dictionary:
	var v := Takvim.bolum_vakti(bolum)
	if v.is_empty():
		return {"tur": "ayni", "fark": 0.0, "gun": gun, "saat": saat}
	var f := (int(v[0]) - gun) * 24.0 + float(v[1]) - saat
	return {"tur": "geri" if f < -1.0 else ("ayni" if f < 0.5 else ("yol" if yol_yeter(f, metre) else "bekle")), "fark": f, "gun": v[0], "saat": v[1]}


func ayarla(yeni_gun: int, yeni_saat: float) -> void:
	var z := float(yeni_gun) * 24.0 + yeni_saat
	var j := floori(z / 24.0)
	var dg := j != gun
	gun = j
	saat = z - j * 24.0
	if dg:
		gun_degisti.emit(gun)


func _an() -> float:
	return (gun - 2251000) * 24.0 + saat


func _process(dt: float) -> void:
	if gok == null:
		return
	if not _yerinde():
		return
	gok.kamera(get_viewport().get_camera_3d())
	if not _yildiz_eski.is_empty() and gok.yildiz_hazir():
		for n in _yildiz_eski:
			if is_instance_valid(n):
				n.visible = false
				n.set_process(false)
		_yildiz_eski.clear()
	var us := TARA_US_GECIS if gecisde else TARA_US
	if _kuyruk.is_empty():
		cevre.is_adim(us)
	else:
		_topla_adim(us)
	if gecisde:
		return
	if _kk < 1.0:
		_kaynak_adim(dt)
	_t += dt
	# Gök hızlı akarken adım sıklaşır: bir adımda yarım oyun dakikasından çok geçmesin, ışık basamaklanmasın
	var akan := _yol_v if kip == "yol" else (hiz if kip == "ak" else 0.0)
	if _t < (ADIM if akan < 2.4 else clampf(0.6 / akan, 0.05, ADIM)):
		return
	var t0 := Time.get_ticks_usec()
	if kip == "ak":
		ayarla(gun, saat + hiz * _t / 60.0)
	elif kip == "yol":
		_yol_adim(_t)
	_uygula(_t, false, true)
	_t = 0.0
	us_son = Time.get_ticks_usec() - t0


func _yol_adim(dt: float) -> void:
	if not is_instance_valid(_yol["o"]):
		kip = "dur"
		return
	var p := (_yol["o"] as Node3D).global_position
	var oynadi := p.distance_to(_yol["p"]) > 0.02
	_yol["p"] = p
	var k0: float = _yol["k"]
	var k := clampf(maxf(k0, 1.0 - maxf(_uzaklik(_yol) - 6.0, 0.0) / maxf(float(_yol["u0"]) - 6.0, 1.0)), 0.0, 1.0)
	_yol["k"] = k
	var geri := maxf(lerpf(_yol["z0"], _yol["z1"], k) - _an(), 0.0) * 60.0      # oyun dakikası
	# Gök yalnız oyuncu yürürken akar; durunca yarım saniyede yavaşlayıp durur
	var v := minf(geri * 2.0, YOL_HIZ if geri < 15.0 else YOL_HIZ_EN) if oynadi else 0.0
	_yol_v = move_toward(_yol_v, v, 12.0 * dt)
	ayarla(gun, saat + (geri if k >= 1.0 and geri < 0.6 else minf(_yol_v * dt, geri)) / 60.0)
	if k >= 1.0 and k0 < 1.0:
		yol_vardi.emit(yol_kalan())
	if k >= 1.0 and geri < 0.6:
		kip = "dur"


# ------------------------------------------------------------------ gök ve ışık

func _hesapla() -> void:
	var r := Takvim.gok(gun, saat)
	r["gunes"] = kuzey * (r["gunes"] as Vector3)
	r["ay"] = kuzey * (r["ay"] as Vector3)
	r["golge"] = kuzey * (r["golge"] as Vector3)
	g = r
	y = r["gunes_y"]


func _kd() -> float:      # gündüz payı: ışık dengesi ve renk eğrisi
	return smoothstep(-7.0, 1.0, y)


func _parlak(p: Array) -> float:
	return (p[Palet.AD.ORTAM] as Color).get_luminance() * float(p[Palet.AD.ORTAM_G])


func _kaynak_sec() -> String:
	if y > (-1.5 if _kaynak == "gunes" else -0.9):
		return "gunes"
	return "ay" if float(g["ay_y"]) > (-0.5 if _kaynak == "ay" else 0.5) and float(g["evre"]) > 0.08 else "yildiz"


func _guc_hesap(p: Array) -> float:
	if _kaynak == "gunes":
		return float(p[Palet.AD.GUC]) * smoothstep(-1.2, 5.0, y)
	if _kaynak == "ay":
		return maxf(0.55 * smoothstep(0.0, 9.0, g["ay_y"]) * lerpf(0.4, 1.0, g["evre"]) * (1.0 - 0.7 * minf(g["tutulma"], 1.0)), YILDIZ_ISIGI) * _alaca_pay()
	return YILDIZ_ISIGI * _alaca_pay()


## Alacada ayın ve yıldızların ışığı göğün yanında solar: kaynak değişirken sönecek az ışık kalır
func _alaca_pay() -> float:
	return lerpf(1.0, 0.3, smoothstep(-10.0, -2.5, y))


func _kaynak_yon() -> Vector3:
	if _kaynak == "gunes":
		return g["gunes"]
	if _kaynak == "ay":
		return g["ay"]
	return _yon0 if _kaynak0 != "gunes" and _yon0.y > 0.3 else (kuzey * Vector3(0.35, 0.9, 0.25)).normalized()


## Bölümün kendi görünüşünün payı: güneş başladığı yüksekliğe ne kadar yakınsa
func _pay0() -> float:
	var a := clampf(y, Palet.GECE_Y, Palet.OGLE_Y)
	var b := clampf(_y0, Palet.GECE_Y, Palet.OGLE_Y)
	var w := 1.0 - smoothstep(1.0, 11.0, absf(a - b))
	if (saat < 12.0) == _sabah0:
		return w
	return w * lerpf(0.3, 1.0, smoothstep(15.0, 23.0, absf(a - 11.0)))      # öbür yarının alacasında pay az; derin gecede ve öğlede tam


func _uygula(dt: float, hizli: bool, hareket: bool) -> void:
	var z := _an()
	if hizli or absf(z - _hz) > (0.0028 if y < 10.0 else 0.008):
		var dh := z - _hz if _hz > 0.0 else 0.0
		_hz = z
		_hesapla()
		var k := _kaynak_sec()
		if k != _kaynak and _kk >= 1.0:
			_kk = 0.999
		if hizli or absf(y - _py) > (0.04 if absf(y) < 10.0 else 0.1):      # güneş ufuktayken ışık çabuk değişir: ince adım
			_palet_yaz()
		_gok_yaz(dh)
		_bildir()
	if hizli and _kk < 1.0:
		_kaynak_adim(dt)
	_yon_adim(hizli, hareket)
	cevre.adim(self, dt, hizli)


func _palet_yaz() -> void:
	_py = y
	var A := Palet.AD
	var w := _pay0()
	var p := Palet.satir(y, saat < 12.0)
	var o := _parlak(p) / maxf(_yan0, 0.001)      # yan ışıkların payı: tablonun kendisinden (gökten aydınlanan sahnenin ortam rengi siyahtır)
	p = Palet.ekle(p, _fark, w)
	var kd := _kd()
	if isik:
		var gu := _guc_hesap(p)
		if (_kaynak == "gunes") == (_kaynak0 == "gunes"):
			gu = minf(gu + _guc_fark * w, maxf(gu, _guc0)) if _guc_fark > 0.0 else gu + _guc_fark * w
		_guc = maxf(gu, 0.0)
		_renk = p[A.GUNES] if _kaynak == "gunes" else AY_RENK.lerp(Color("c86a4a"), 0.5 * minf(g["tutulma"], 1.0))
		_isik_yaz()
	for a: Array in _yan:
		if is_instance_valid(a[0]):
			a[0].light_energy = float(a[1]) * clampf(o, 0.08, 1.8)
	# Işık dengesi (isik.gd) gök eşiği geçilince bir karede geceden gündüze atlardı: iki satır da aynı ara değeri taşır
	for ad: String in _isik_s.DENGE["gece"]:
		var d := lerpf(_isik_s.DENGE["gece"][ad], _isik_s.DENGE["gunduz"][ad], kd)
		if ad == "kisi" and not cevre._dolgu:
			d *= 1.0 + 0.9 * (1.0 - kd)      # gündüz kurulan sahnenin kişilerinde gece dolgusu yok: karanlıkta seçilsinler
		_isik_s.denge["gece"][ad] = d
		_isik_s.denge["gunduz"][ad] = d
	cevre.su_yaz(p[A.SU], _su0, p[A.SU_G], _su0_g, w)
	if _env == null:
		return
	_env.set_meta("gun_payi", smoothstep(-3.0, 10.0, y))      # Flame.update_day: gölgelendirici gökte alev halesinin gündüz payı
	_env.ambient_light_color = p[A.ORTAM]
	_env.ambient_light_energy = p[A.ORTAM_G]
	_env.tonemap_exposure = p[A.POZ]
	_env.fog_light_color = p[A.SIS]
	if _env.fog_enabled and _env.fog_mode == Environment.FOG_MODE_EXPONENTIAL:
		var s := minf(p[A.SIS_Y], float(ortam.get_meta("fog_cap", 1.0)))      # v2: IstBaglama'nın sis tavanı
		_env.set_meta("is_pus", [s / 0.62, s])      # Isik gündüz pusunu kendisi inceltir: hesaplanmış hâli verilir, titremez
		_env.fog_density = s
	if _env.adjustment_enabled:
		_env.adjustment_saturation = p[A.DOYGUN]
		_env.adjustment_contrast = p[A.KARSIT] if y < -9.0 else minf(p[A.KARSIT], 1.0)
		if absf(kd - _kd0) > 0.05 and absf(kd - _grad_k) > 0.06 or (_grad_k >= 0.0 and kd != _grad_k and (kd == 0.0 or kd == 1.0)):
			if _grad_k < 0.0:
				var t := GradientTexture1D.new()
				t.width = 64
				t.gradient = _grad
				_env.adjustment_color_correction = t
			_grad_k = kd
			Palet.ayar(_grad, kd)
	if _sm:
		_sm.sky_top_color = p[A.TEPE]
		_sm.sky_horizon_color = p[A.UFUK]
		_sm.ground_horizon_color = p[A.YER_UFUK]
		_sm.ground_bottom_color = p[A.YER_DIP]
		_sm.sky_curve = p[A.EGRI]
		_sm.ground_curve = p[A.YER_EGRI]
		if _sm.sky_cover != null:
			if _bulut0 == Color.TRANSPARENT:      # bulut dokusu kurulumdan sonra piştiyse o anki renk bölümünki sayılmaz
				_bulut0 = _sm.sky_cover_modulate if w > 0.9 else Palet.bulut(_y0, Palet.satir(_y0, _sabah0)[A.UFUK])
			_sm.set_meta("bulutsuz", true)      # Gok.guncelle'nin iki basamaklı bulut rengi yerine güneşe göre sürekli renk
			_sm.sky_cover_modulate = Palet.bulut(y, p[A.UFUK]).lerp(_bulut0, w)
	elif _gm:
		_shader_gok(w)
	_iz = _gorunus()


func _gorunus() -> Array:
	return [_env.ambient_light_color if _env else null, _env.tonemap_exposure if _env else 0.0, _sm.sky_top_color if _sm else null, isik.global_basis.z if isik and kip == "dur" else null]


## Bölüm, kurulumdan sonra kendi ışığını değiştirmişse (görevin içindeki şafak, fırtına) akış oradan sürer
func _tazele() -> void:
	if _env == null or _iz.is_empty():
		return
	var s := _gorunus()
	for i in s.size():
		if s[i] is Color and not (s[i] as Color).is_equal_approx(_iz[i]) or s[i] is float and absf(s[i] - _iz[i]) > 0.005 or s[i] is Vector3 and _iz[i] is Vector3 and (s[i] as Vector3).angle_to(_iz[i]) > 0.01:
			_hesapla()
			_bulut0 = Color.TRANSPARENT
			_devral()
			return


## Görevin içinde vakit değiştiyse (bölümün kendi şafağı): saati söyler, görünüşe dokunmaz
func esitle(yeni_gun: int, yeni_saat: float) -> void:
	ayarla(yeni_gun, yeni_saat)
	if not is_instance_valid(isik) or not is_instance_valid(ortam):      # bölüm göğünü baştan kurmuş (CampDay.gunduz)
		_ara()
	_hesapla()
	_bulut0 = Color.TRANSPARENT
	_devral()


const IstGok := preload("res://assets/models/g/halic/gok/ist_gok.gd")
const BICIM_AD := {"hale": "hale", "ufuk_ates": "ates", "ufuk_isi": "ufuk_isi", "kume": "kume", "sirus": "sirus", "obek": "obek", "yildiz": "yildiz", "pus_boy": "pus_boy"}
static var _renkler := {}

func _shader_gok(w: float) -> void:
	var k := Palet.gok_kip(y, saat < 12.0)
	for a: String in [k[0], k[1]]:
		if not _renkler.has(a):
			var r := IstGok.renk(a)
			for ad: String in BICIM_AD:
				r[ad] = float((IstGok.BICIM[a] as Dictionary).get(BICIM_AD[ad], 0.0))
			r["ortam_carpan"] = IstGok.ORTAM[a]
			_renkler[a] = r
	for ad: String in _gm_ilk:
		var a = _renkler[k[0]].get(ad)
		if a == null:
			continue
		var v = lerp(a, _renkler[k[1]][ad], k[2])
		_gm.set_shader_parameter(ad, lerp(v, _gm_ilk[ad], w))


func _gok_yaz(dh: float) -> void:
	if not _eski_ay.is_empty():
		var cam := get_viewport().get_camera_3d()
		var s = _eski_ay[0]
		if not is_instance_valid(s) or not s.visible or gecisde or cam == null or cam.global_basis.z.dot(-(s.global_position - cam.global_position).normalized()) < 0.35:
			for x in _eski_ay:
				if is_instance_valid(x):
					x.visible = false
					x.set_process(false)
			_eski_ay.clear()
	var c := g
	if _kaynak == "gunes" and _kaynak0 == "gunes":
		c = g.duplicate()
		c["gunes"] = _sapma(g["gunes"], 1.5)      # güneş ile gölgesi aynı yönden
	var sabah := saat < 12.0
	var sicak := Color("ff9a78") if sabah else Color("ff7f42")
	gok.yaz(c, kuzey * Takvim.dondur(gun, saat), {
		"renk": isik.light_color if isik and _kaynak == "gunes" else Color("ff9a5a"),
		"ay": lerpf(1.0, 0.42, smoothstep(-6.0, 6.0, y)) * ay_perde if _eski_ay.is_empty() else 0.0,
		"yildiz": (1.0 - smoothstep(-13.0, -5.0, y)) * (1.0 - 0.35 * float(g["evre"]) * smoothstep(0.0, 20.0, g["ay_y"])),
		"kubbe": 0.62 * smoothstep(-13.0, -2.5, y) * (1.0 - smoothstep(1.0, 12.0, y)),
		"kubbe_renk": sicak.lerp(Color("c06a86"), smoothstep(-1.0, -10.0, y)),
		"hale": lerpf(0.55, 0.3, smoothstep(2.0, 25.0, y))})
	if dh > 0.0 and dh < 3.0:
		if _sm and _env:
			_env.sky_rotation.y = fposmod(_env.sky_rotation.y + dh * 0.035, TAU)      # bulutlar rüzgârla kayar; hızlı geçişte görünür
		elif _gm and gecisde:
			_gm.set_shader_parameter("yon_kayma", fposmod(float(_gm.get_shader_parameter("yon_kayma")) + dh * 0.005, 1.0))


## Bölümün ışık yönünden gerçeğine: sapma, oyun saatiyle birkaç saatte kapanır
func _sapma(d: Vector3, sure: float) -> Vector3:
	var w := 1.0 - smoothstep(0.0, sure, absf(_an() - _z0))
	return (Quaternion.IDENTITY.slerp(_q, w) * d).normalized() if w > 0.0 else d


func _kaynak_adim(dt: float) -> void:
	var h := _kaynak_sec()
	var v := dt / (0.25 if gecisde else 4.0)
	if h != _kaynak:
		_kk = maxf(_kk - v, 0.0)
		if _kk <= 0.0:      # ışık sıfırken yön ve gölge menzili değişir: gölge zıplamaz
			_kaynak = h
			_yon = _isik_yon()
			_yon_hedef = _yon
			if isik:
				isik.directional_shadow_max_distance = _golge_g if h == "gunes" else GOLGE_GECE
				Gok.yone(isik, _yon)
			_palet_yaz()
	else:
		_kk = minf(_kk + v, 1.0)
	_isik_yaz()


## Kaynak değişirken güç sıfıra, renk ara renge iner: yerden seken ışığın rengi de zıplamaz
func _isik_yaz() -> void:
	if isik:
		isik.light_energy = _guc * _kk
		isik.light_color = ARA_RENK.lerp(_renk, _kk)


func _isik_yon() -> Vector3:
	var d := _kaynak_yon()
	if _kaynak == _kaynak0 and _kaynak != "yildiz":
		d = _sapma(d, 1.5 if _kaynak == "gunes" else 3.0)
	if d.y < 0.07:      # ufuktaki güneşin gölgesi sonsuza uzamaz
		d = Vector3(d.x, 0.0, d.z).normalized() * 0.9975 + Vector3(0, 0.07, 0)
	return d.normalized()


## Gölge haritası ışık her döndüğünde yeniden örneklenir ve kenarlar kıpırdar. Bu yüzden ışık yalnız oyuncu bakışını ya da yerini
## değiştirirken, küçük adımlarla döner; duran oyuncunun önünde gölge kıpırdamaz (çok beklerse çok yavaş yürür).
func _yon_adim(hizli: bool, hareket: bool) -> void:
	if isik == null:
		return
	_yon_hedef = _isik_yon()
	var s := rad_to_deg(_yon.angle_to(_yon_hedef))
	if hizli:
		if s > 0.02:
			_yon = _yon_hedef
			Gok.yone(isik, _yon)
		return
	var oynadi := false
	var cam := get_viewport().get_camera_3d()
	if cam:
		oynadi = cam.global_position.distance_to(_kam_p) > 0.06 or cam.global_basis.z.angle_to(_kam_y) > 0.02
		_kam_p = cam.global_position
		_kam_y = cam.global_basis.z
	if s < 0.3 or not hareket or (not oynadi and s < 8.0):
		return
	_yon = _yon.slerp(_yon_hedef, minf((0.35 if oynadi else 0.06) / s, 1.0)).normalized()
	Gok.yone(isik, _yon)


func _bildir() -> void:
	var c := int(saat * 4.0)
	if c != _ceyrek:
		_ceyrek = c
		saat_degisti.emit(saat)
	var d := Takvim.dilim(saat, y)
	if d != _dilim:
		var once := gece_mi(_dilim)
		_dilim = d
		dilim_degisti.emit(d)
		if gece_mi(d) != once and _o.get("ses") is Dictionary:
			var ses := str(_o["ses"].get("gece" if gece_mi(d) else "gunduz", ""))
			if ses != "":
				Audio.ambience(ses)
	var t := float(g["tutulma"]) > 0.0 and float(g["ay_y"]) > 0.0
	if t and not _tut:
		tutulma_basladi.emit()
	_tut = t


# ------------------------------------------------------------------ hızlı geçiş

## Kararma yok: oyuncunun gözünden 8–12 saniyede gök döner. o: oyuncu, ates / yatak (Node3D ya da Vector3), saniye, boy, bak (Vector3 yön)
func gecir(hg: int, hs: float, o := {}) -> void:
	if gecisde or (hg - gun) * 24.0 + hs - saat < 0.05:
		return
	_tazele()
	gecisde = true
	gecis_basladi.emit()
	var n: Node = Gecis.new()
	n.name = "GunGecis"
	add_child(n)
	await n.yurut(self, hg, hs, o)
	if not is_inside_tree():
		return
	n.queue_free()
	ay_perde = 1.0
	gecisde = false
	if kip == "yol":
		kip = "dur"
	_t = 0.0
	_uygula(ADIM, true, false)
	gecis_bitti.emit()


## Dinlenince varılacak an: karanlıkta ve ikindiden sonra ertesi sabah (doğuştan 25 dk sonra), daha erkense akşam
func dinlenme_ani(uyku := false) -> Array:
	var d := Takvim.dogus_batis(gun)
	if saat < float(d[0]) - 0.7:
		return [gun, float(d[0]) + 0.42]
	if saat < (13.0 if uyku else 16.0):
		return [gun, float(d[1]) - 0.35]
	return [gun + 1, float(Takvim.dogus_batis(gun + 1)[0]) + 0.42]


func ates_basi(oyuncu: Node3D, ates: Variant, o := {}) -> void:
	var a := dinlenme_ani()
	var p: Dictionary = o.duplicate()
	p["oyuncu"] = oyuncu
	p["ates"] = ates
	await gecir(int(p.get("gun", a[0])), float(p.get("saat", a[1])), p)


func uyu(oyuncu: Node3D, yatak: Variant, o := {}) -> void:
	var a := dinlenme_ani(true)
	var p: Dictionary = o.duplicate()
	p["oyuncu"] = oyuncu
	p["yatak"] = yatak
	await gecir(int(p.get("gun", a[0])), float(p.get("saat", a[1])), p)


## Var olan bir ateşin ya da döşeğin başına "E: otur" yeri koyar. tur: "ates" | "yatak". an: [gün, saat] ya da onu veren Callable (boş: dinlenme_ani)
## an geçmişte kaldıysa (o vakit geldi) yer kapanır: istemi de çıkmaz, bakışı da tutmaz
func dinlenme_yeri(ebeveyn: Node3D, yer: Vector3, tur := "ates", an: Variant = null) -> StaticBody3D:
	var id := "gun_%s_%d" % [tur, ebeveyn.get_child_count()]
	var b := Props.interactable(ebeveyn, id, Vector3(1.5, 1.2, 1.5) if tur == "ates" else Vector3(1.2, 0.9, 2.0), yer + Vector3(0, 0.6, 0))
	var pl := get_tree().get_first_node_in_group("player") as Player
	if pl == null:
		return b
	var hedef := func() -> Array:
		var h: Variant = (an as Callable).call() if an is Callable else an
		return h if h is Array and (h as Array).size() > 1 else []
	var acik := func() -> bool:
		var h: Array = hedef.call()
		return h.is_empty() or (int(h[0]) - gun) * 24.0 + float(h[1]) - saat >= 0.05
	var kim := b.get_instance_id()      # işlevler düğümü değil kimliğini tutar: yer silinince motor her saatte hata yazmasın
	var bak := func(_s := 0.0) -> void:
		var yer_ := instance_from_id(kim) as StaticBody3D
		if yer_:
			yer_.collision_layer = 2 if acik.call() else 0
	bak.call()
	saat_degisti.connect(bak)
	gecis_bitti.connect(bak)
	pl.focus_changed.connect(func(f: String) -> void:
		var yer_ := instance_from_id(kim) as StaticBody3D
		var hud := get_tree().get_first_node_in_group("hud") as Hud
		if hud == null or yer_ == null:
			return
		if f == id and not gecisde and acik.call():
			hud.set_prompt(tr("UI_PROMPT39O_SIT" if tur == "ates" else "UI_YOL_SLEEP"))
			yer_.set_meta("istem", hud.prompt_text())
		elif yer_.has_meta("istem"):
			if hud.prompt_text() == str(yer_.get_meta("istem")):
				hud.set_prompt("")
			yer_.remove_meta("istem"))
	pl.interacted.connect(func(f: String) -> void:
		var yer_ := instance_from_id(kim) as StaticBody3D
		if f != id or gecisde or yer_ == null or not acik.call():
			return
		var h: Array = hedef.call()
		var o := {} if h.is_empty() else {"gun": h[0], "saat": h[1]}
		if tur == "ates":
			ates_basi(pl, yer_.global_position - Vector3(0, 0.6, 0), o)
		else:
			uyu(pl, yer_.global_position - Vector3(0, 0.6, 0), o))
	return b


# ------------------------------------------------------------------ sorular ve ekler

func gece_mi(d := "") -> bool:
	return (d if d != "" else Takvim.dilim(saat, y)) in ["gece", "alaca"]


func dilim() -> String:
	return Takvim.dilim(saat, y)


func gunduz_payi() -> float:
	return _kd()


func kalabalik_payi() -> float:
	return Cevre.pay(saat)


func ay_evresi() -> float:
	return g["evre"]


func saat_yazi() -> String:
	var d := int(saat * 60.0 + 0.01) % 1440      # 5,2999999 da 05.18'dir
	@warning_ignore("integer_division")
	return "%02d.%02d" % [d / 60, d % 60]


func kalabalik_ekle(kisiler: Array, o := {}) -> void:
	cevre.kalabalik_ekle(kisiler, o)


func mesale_ekle(l: Light3D, alevler: Array = [], ocak := false) -> void:
	cevre.mesale_ekle(l, alevler, 1 if ocak else 0)


func gece_dugumu_ekle(n: Node3D) -> void:
	cevre.gece_dugumu_ekle(n)


func gunduz_dugumu_ekle(n: Node3D) -> void:
	cevre.gunduz_dugumu_ekle(n)


func vakit() -> Dictionary:
	return {"gun": gun, "saat": saat}


func vakit_yukle(d: Dictionary) -> void:
	ayarla(int(d.get("gun", gun)), float(d.get("saat", saat)))
	_hesapla()
	if _kaynak_sec() != _kaynak:      # yüklenen anda ışık hemen yerinde: sönüp yanmaz
		_kk = 0.0
		_kaynak_adim(0.0)
	_kk = 1.0
	_uygula(ADIM, true, false)
