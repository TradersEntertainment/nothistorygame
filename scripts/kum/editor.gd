extends Node3D
## KUM HAVUZU: bölüm editörü (gizli "yarat" menüsü → Kum Havuzu). Ova ya da tepeli arazide varlık koy, taşı, döndür, sil, çoğalt;
## sur ve siperi iki uçla çiz, sıra diz, fırçayla ağaç serp; adlı nokta ve tetik; dönem, saat, hava; kaydet/yükle; Oynat ile
## oyuncu gözünden dene. Sahne her zaman belgeden kurulur (KumSahne): her düzenleme belgeyi değiştirir, _esitle() yalnız
## değişen varlıkları yeniden kurar. Palet: editor_palet.gd, ayar denetimleri: editor_ayar.gd, yer hesapları: editor_yerles.gd.
##
## Tuşlar: WASD/oklar kaydır · tekerlek yakınlaş · Q/E döndür · orta tuş sürükle · F odaklan · G göz hizası (Esc geri)
##   sol tık: aracın işi (Seç: seç + sürükle taşı · Koy: koy, Shift ile art arda · Nokta: koy · Tetik: iki köşe/sürükle)
##   R / Shift+R ±15° · Del sil · Ctrl+Z / Ctrl+Y geri al / yinele (en az 50 adım) · F5 kaydet · F9 yükle · Esc geri/çık
##   Shift+tık ya da boş yerden kutu: çoklu seçim · Ctrl+D çoğalt · Ctrl+A hepsi · T yere oturt · F6 oynat (Esc editöre döner)
## belge=YOL: o dosyayı açar ve oraya kaydeder (bölüm yazarken: belge=C:/…/scripts/kum/bolum/ad.json)
## Dosyalar user://kum/ (F5/F9: deneme.kum; "Farklı kaydet / Aç" basit liste). Çıkışta kaydedilmemiş değişiklik sorulur.
## --autotest: bot 15 varlık + 2 nokta + 1 tetik koyar (gerçek girdi olaylarıyla), taşır, döndürür, siler, geri alır,
##   kaydeder (user://kum/_oto_<pid>.kum, sahibinin deneme.kum'una dokunmaz), temizler, yükler, karmayı karşılaştırır.
##   kare=KLASÖR: tam boy kareler (pencereli koşuda). Çıktı: KUMEDITOR PASS/FAIL + AUTOTEST PASS chapter=kum_editor.

const DIZIN := "user://kum/"
const VARSAYILAN := "user://kum/deneme.kum"
const GECMIS_SINIR := 200
const SOL_EN := 250.0
const SAG_EN := 270.0
const UST_BOY := 44.0
const Palet := preload("res://scripts/kum/editor_palet.gd")
const Ayar := preload("res://scripts/kum/editor_ayar.gd")
const Yerles := preload("res://scripts/kum/editor_yerles.gd")
const Senaryo := preload("res://scripts/kum/editor_senaryo.gd")
const BOLUM := "res://scripts/kum/bolum.gd"
const Donem := preload("res://scripts/kum/donem.gd")
const KumArazi := preload("res://scripts/kum/arazi.gd")
const KumHava := preload("res://scripts/kum/hava.gd")
const ZeminParca := preload("res://scripts/kum/zemin_parca.gd")
const BOLUMLER := "res://scripts/kum/bolum/"
const PAKET := "◆ "
const KOY_KIPLERI := ["tek", "dizi", "firca"]

const NOKTA_ADLARI := {"baslangic": "UI_KUM_ED_NOKTA_BASLANGIC", "konusmaci": "UI_KUM_ED_NOKTA_KONUSMACI",
	"bakis": "UI_KUM_ED_NOKTA_BAKIS", "dogma": "UI_KUM_ED_NOKTA_DOGMA"}

var belge := KumBelge.new()
var senaryo := {}                # bölümün adımları (belgenin yanındaki .senaryo.json)
var kum: KumSahne
var cam: KumKamera
var yol := VARSAYILAN
var kirli := false
var arac := "sec"                # sec | koy | nokta | tetik
var koy_kayit := ""
var koy_ayar := {}
var koy_yaw := 0.0
var koy_kip := "tek"             # tek | dizi | firca (çizgi kayıtlarda hep iki uç)
var dizi_aralik := 3.0
var dizi_don := true             # dizilenler çizgiye dönsün
var firca_yari := 8.0
var firca_adet := 5
var secili := {}                 # {"tur": "varlik"|"nokta"|"tetik", "id": kimlik ya da ad}
var _coklu: Array = []           # birden çok seçili varlığın kimlikleri (secili de içindedir)
var _cizgi_a: Variant = null     # çizginin / dizinin ilk ucu
var _firca := {}                 # süren fırça darbesi
var _cevre_iz := ""
var _zemin_bekle := -1.0         # arazi ağını yenilemeye kalan süre (sürüklerken her karede kurulmasın)
var _bag_bekle := -1.0
var _geri: Array = []            # belge metinleri (geri al)
var _ileri: Array = []
var _govde := {}                 # kimlik -> kayıt|tohum|ölçek|ayar (yeniden kurma gerekir mi)
var _satir := {}                 # kimlik -> belge satırı
var _hayalet: Node3D
var _hayalet_kap: Node3D
var _hayalet_mat: StandardMaterial3D
var _cerceve: MeshInstance3D
var _tetik_on: MeshInstance3D
var _tetik_a: Variant = null
var _surukle := {}
var _fare := Vector2(640, 360)
var _rng := RandomNumberGenerator.new()
var _cikiyor := false

# Arayüz
var _ui: CanvasLayer
var _sol: PanelContainer
var _sag: PanelContainer
var _ust: PanelContainer
var _sag_kutu: VBoxContainer
var _sag_kaydir: ScrollContainer
var _dosya_etiket: Label
var _durum: Label
var _arac_dugme := {}
var _palet: Palet
var _sen: Senaryo                # senaryo paneli (üst çubukta "Senaryo")
var _on: MeshInstance3D          # çizgi, dizi ve fırça önizlemesi
var _coklu_cer: MeshInstance3D
var _kutu_sec: ReferenceRect
var _oyun: Node3D                # süren deneme (KumBolum)
var player: Player:              # ortak parçalar oyuncuyu ve hud'u açık sahneden okur
	get:
		return _oyun.get("player") if _oyun != null else null
var hud: Hud:
	get:
		return _oyun.get("hud") if _oyun != null else null
var _yeni_ad: LineEdit
var _yeni_tur: OptionButton
var _dosya_panel: PanelContainer
var _dosya_liste: ItemList
var _dosya_ad: LineEdit
var _dosya_kip := "kaydet"
var _onay: ConfirmationDialog
var _onay_is := Callable()


func _ready() -> void:
	_rng.seed = 1453
	cam = KumKamera.new()
	cam.name = "Kamera"
	add_child(cam)
	cam.current = true
	kum = KumSahne.new()
	kum.name = "Kum"
	add_child(kum)
	if _arg("belge") != "":
		yol = _arg("belge")
		if FileAccess.file_exists(yol):
			belge = KumBelge.oku(yol)
	kum.kur(belge, true)
	_cevre_kur()
	_hayalet_kap = Node3D.new()
	_hayalet_kap.name = "Hayalet"
	add_child(_hayalet_kap)
	_hayalet_mat = StandardMaterial3D.new()
	_hayalet_mat.albedo_color = Color(0.3, 0.72, 1.0, 0.42)
	_hayalet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hayalet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hayalet_mat.no_depth_test = false
	_cerceve = MeshInstance3D.new()
	_cerceve.name = "SecimCercevesi"
	_cerceve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cerceve.visible = false
	add_child(_cerceve)
	_tetik_on = MeshInstance3D.new()
	_tetik_on.name = "TetikOnizleme"
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.95, 0.55, 0.15, 0.25)
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tetik_on.material_override = tm
	_tetik_on.mesh = BoxMesh.new()
	_tetik_on.visible = false
	add_child(_tetik_on)
	_on = MeshInstance3D.new()
	_on.name = "Onizleme"
	_on.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_on)
	_coklu_cer = MeshInstance3D.new()
	_coklu_cer.name = "CokluCerceve"
	_coklu_cer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_coklu_cer)
	_arayuz()
	for v: Dictionary in belge.varliklar:
		_satir[String(v["kimlik"])] = KumBelge.varlik_satir(v)
		_govde[String(v["kimlik"])] = _govde_anahtar(v)
	kum.bagla(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _arg("arayuz") == "yok":
		_ui.visible = false
	if GameState.autotest:
		yol = DIZIN + "_oto_%d.kum" % OS.get_process_id()
		_otomatik.call_deferred()
	_durum_yaz(tr("UI_KUM_ED_IPUCU2"))


# --- Belge ↔ sahne ---------------------------------------------------------------------------------------------------

func _govde_anahtar(v: Dictionary) -> String:
	return "%s|%d|%s|%s|%.3f" % [v["kayit"], int(v["tohum"]), KumBelge._f(v["olcek"]), KumBelge._deger_s(v["ayar"]), KumSahne.boy(v)]


## Zemini ve göğü belgeden kurar; kamera arazinin üstünde yürür
func _cevre_kur() -> void:
	kum.cevre_kur()
	_cevre_iz = _cevre_metni()
	_kamera_zemin()


func _cevre_metni() -> String:
	return "%s|%s|%s|%s|%s" % [belge.set_ad, belge.donem, str(belge.hava), str(belge.zemin), belge.ufuk]


func _kamera_zemin() -> void:
	cam.zemin = Callable() if kum.arazi.duz_mu() else kum.zemin_y
	cam.guncelle_konum()


func _adlar() -> Array:
	var out: Array = []
	for n: Dictionary in belge.noktalar:
		out.append(String(n["ad"]))
	for v: Dictionary in belge.varliklar:
		if String(v.get("ad", "")) != "":
			out.append(String(v["ad"]))
	return out


## Sahneyi belgeye eşitler: yalnız yeri değişen varlık taşınır, kaydı/ayarı değişen yeniden kurulur, silinen kalkar.
func _esitle() -> void:
	kum.belge = belge
	var arazi_yeni := kum.arazi_hesapla()
	if _cevre_iz != _cevre_metni():
		_cevre_kur()
	elif arazi_yeni:
		_zemin_bekle = 0.25
		_kamera_zemin()
	_bag_bekle = 0.3
	var kap := kum.get_node("Varliklar")
	var varolan := {}
	for c in kap.get_children():
		varolan[String(c.name)] = c
	var sira := 0
	for v: Dictionary in belge.varliklar:
		var k := String(v["kimlik"])
		var n: Node3D = varolan.get(k)
		var satir := KumBelge.varlik_satir(v)
		var bagli := arazi_yeni and bool(KumKatalog.kayit(String(v["kayit"])).get("zemin_bagli", false))
		if n != null and _satir.get(k, "") == satir and not arazi_yeni:
			pass
		elif n != null and _govde.get(k, "") == _govde_anahtar(v) and not bagli:
			kum.varlik_yerlestir(n, v)
		else:
			if n != null:
				kap.remove_child(n)
				n.free()
			n = kum.varlik_kur(v)
		_satir[k] = satir
		_govde[k] = _govde_anahtar(v)
		varolan.erase(k)
		if n != null:
			kap.move_child(n, sira)
			sira += 1
	for k: String in varolan:
		kap.remove_child(varolan[k])
		(varolan[k] as Node).free()
		_satir.erase(k)
		_govde.erase(k)
	for kn: String in ["Noktalar", "Tetikler"]:
		for c in kum.get_node(kn).get_children():
			kum.get_node(kn).remove_child(c)
			c.free()
	for n: Dictionary in belge.noktalar:
		kum.nokta_kur(n)
	for t: Dictionary in belge.tetikler:
		kum.tetik_kur(t)
	if not secili.is_empty() and _secili_veri().is_empty():
		secili = {}
	_coklu = _coklu.filter(func(x: String) -> bool: return not belge.varlik(x).is_empty())
	_sag_yenile()
	_baslik_yaz()


func _tam_kur() -> void:
	kum.kur(belge, true)
	_cevre_kur()
	kum.bagla(false)
	_coklu = []
	_satir.clear()
	_govde.clear()
	for v: Dictionary in belge.varliklar:
		_satir[String(v["kimlik"])] = KumBelge.varlik_satir(v)
		_govde[String(v["kimlik"])] = _govde_anahtar(v)
	secili = {}
	_sag_yenile()
	_baslik_yaz()


## Geri alınabilir düzenleme: önce belgenin metni geçmişe yazılır
func _kayit_al(onceki := "") -> void:
	_geri.append(onceki if onceki != "" else belge.metin())
	if _geri.size() > GECMIS_SINIR:
		_geri.pop_front()
	_ileri.clear()
	kirli = true


func _degistir(is_: Callable) -> void:
	_kayit_al()
	is_.call()
	_esitle()


func geri_al() -> void:
	if _geri.is_empty():
		return
	_ileri.append(belge.metin())
	belge = KumBelge.coz(String(_geri.pop_back()))
	kirli = true
	_esitle()


func yinele() -> void:
	if _ileri.is_empty():
		return
	_geri.append(belge.metin())
	belge = KumBelge.coz(String(_ileri.pop_back()))
	kirli = true
	_esitle()


# --- Düzenleme işlemleri ---------------------------------------------------------------------------------------------

func koy(kayit: String, p: Vector3, yaw := 0.0, ayar := {}) -> String:
	_kayit_al()
	var k := _ekle(kayit, p, yaw, ayar)
	_esitle()
	return k


## Belgeye varlık yazar (geçmişe adım atmaz). p.y: zeminin üstündeki yükseklik
func _ekle(kayit: String, p: Vector3, yaw := 0.0, ayar := {}, olcek := 1.0) -> String:
	var a := KumKatalog.ayar_tam(kayit, ayar)
	if bool(KumKatalog.kayit(kayit).get("yasla", false)):
		var y := Yerles.duvara_yasla(kum, p)
		if not y.is_empty():
			a.merge(y["ayar"], true)
			return belge.varlik_ekle(kayit, y["konum"], y["yaw"], 1.0, _rng.randi() % 100000, a)
	return belge.varlik_ekle(kayit, p, yaw, olcek, _rng.randi() % 100000, a)


## İki uçlu varlık (sur, siper, hendek): boy tam sayı parçaya oturur, uçlar yakındaki uca yapışır
func cizgi_koy(kayit: String, a: Vector3, b: Vector3, ayar := {}) -> String:
	a = Yerles.uca_yapis(belge, a)
	b = Yerles.uca_yapis(belge, b)
	_kayit_al()
	var k := belge.varlik_ekle(kayit, Vector3(a.x, 0, a.z), 0.0, 1.0, _rng.randi() % 100000, KumKatalog.ayar_tam(kayit, ayar))
	belge.varlik(k)["uc"] = Yerles.uc_oturt(kayit, belge.varlik(k)["konum"], b)
	_esitle()
	return k


## A'dan B'ye eşit aralıkla aynı varlıktan dizer (çit, asker sırası, direk)
func dizi_koy(kayit: String, a: Vector3, b: Vector3, ayar := {}) -> Array:
	_kayit_al()
	var out: Array = []
	var yaw := koy_yaw
	if dizi_don:
		yaw = KumBelge.yuv_aci(koy_yaw + rad_to_deg(atan2(-(b.z - a.z), b.x - a.x)))
	for p: Vector3 in Yerles.dizi(Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z), dizi_aralik):
		out.append(_ekle(kayit, p, yaw, ayar))
	_esitle()
	return out


## Seçili varlıklar (çoklu seçim ya da tek)
func secilenler() -> Array:
	if String(secili.get("tur", "")) != "varlik":
		return []
	return _coklu.duplicate() if _coklu.has(secili["id"]) else [secili["id"]]


func sec_kimlikler(k: Array) -> void:
	_coklu = k if k.size() > 1 else []
	secili = {"tur": "varlik", "id": k.back()} if not k.is_empty() else {}
	_sag_yenile()


## Seçilenleri kopyalar, kopyaları seçer (Ctrl+D)
func cogalt() -> void:
	var ks := secilenler()
	if ks.is_empty():
		return
	_kayit_al()
	var kay := Vector3(2.0, 0, 2.0)
	if ks.size() == 1:
		var n := kum.varlik_dugum(ks[0])
		var ab: AABB = n.get_meta("kum_aabb", AABB()) if n else AABB()
		kay = Vector3(clampf(minf(ab.size.x, ab.size.z) + 0.5, 1.0, 12.0), 0, 0).rotated(Vector3.UP, n.rotation.y if n else 0.0)
	var yeni: Array = []
	for k: String in ks:
		var v: Dictionary = belge.varlik(k).duplicate(true)
		var y := belge.varlik_ekle(String(v["kayit"]), (v["konum"] as Vector3) + kay, v["yaw"], v["olcek"], _rng.randi() % 100000, v["ayar"])
		if v.has("uc"):
			belge.varlik(y)["uc"] = KumBelge.yuv_v3((v["uc"] as Vector3) + kay)
		yeni.append(y)
	_esitle()
	sec_kimlikler(yeni)


## Seçilenler yere basar (konum.y = 0); merdiven yakındaki duvara yeniden yaslanır
func yere_oturt() -> void:
	var ks := secilenler()
	if ks.is_empty():
		return
	_degistir(func() -> void:
		for k: String in ks:
			var v := belge.varlik(k)
			v["konum"] = KumBelge.yuv_v3(Vector3((v["konum"] as Vector3).x, 0.0, (v["konum"] as Vector3).z))
			if bool(KumKatalog.kayit(String(v["kayit"])).get("yasla", false)):
				var y := Yerles.duvara_yasla(kum, v["konum"], _govde_rid(k))
				if not y.is_empty():
					v["konum"] = y["konum"]
					v["yaw"] = y["yaw"]
					(v["ayar"] as Dictionary).merge(y["ayar"], true))


func _govde_rid(k: String) -> RID:
	var n := kum.varlik_dugum(k)
	if n:
		for c in n.find_children("*", "CollisionObject3D", true, false):
			return (c as CollisionObject3D).get_rid()
	return RID()


func nokta_koy(ad: String, tur: String, p: Vector3, yaw := 0.0) -> String:
	ad = _benzersiz(ad if ad.strip_edges() != "" else tur)
	_degistir(func() -> void:
		belge.noktalar.append({"ad": ad, "tur": tur, "konum": KumBelge.yuv_v3(Vector3(p.x, 0.0, p.z)), "yaw": KumBelge.yuv_aci(yaw)}))
	return ad


func tetik_koy(ad: String, a: Vector3, b: Vector3) -> String:
	ad = _benzersiz(ad if ad.strip_edges() != "" else "tetik")
	var m := (a + b) * 0.5
	var bo := Vector3(maxf(absf(a.x - b.x), 0.5), 3.0, maxf(absf(a.z - b.z), 0.5))
	_degistir(func() -> void:
		belge.tetikler.append({"ad": ad, "konum": KumBelge.yuv_v3(Vector3(m.x, 0.0, m.z)), "boyut": KumBelge.yuv_v3(bo), "yaw": 0.0}))
	return ad


func _benzersiz(ad: String) -> String:
	ad = ad.strip_edges()
	var adlar := {}
	for n: Dictionary in belge.noktalar + belge.tetikler:
		adlar[String(n["ad"])] = true
	for v: Dictionary in belge.varliklar:
		adlar[String(v.get("ad", ""))] = true
	if not adlar.has(ad):
		return ad
	var i := 2
	while adlar.has("%s_%d" % [ad, i]):
		i += 1
	return "%s_%d" % [ad, i]


func _secili_veri() -> Dictionary:
	if secili.is_empty():
		return {}
	match String(secili["tur"]):
		"varlik":
			return belge.varlik(String(secili["id"]))
		"nokta":
			for n: Dictionary in belge.noktalar:
				if String(n["ad"]) == String(secili["id"]):
					return n
		"tetik":
			for n: Dictionary in belge.tetikler:
				if String(n["ad"]) == String(secili["id"]):
					return n
	return {}


func secili_dondur(derece: float) -> void:
	if secili.is_empty():
		return
	var ks := secilenler()
	_degistir(func() -> void:
		if ks.is_empty():
			var d := _secili_veri()
			d["yaw"] = KumBelge.yuv_aci(float(d["yaw"]) + derece)
			return
		# Çoklu seçim ortak merkez çevresinde döner; çizginin öteki ucu ilk ucun çevresinde
		var m := Vector3.ZERO
		for k: String in ks:
			m += (belge.varlik(k)["konum"] as Vector3) / ks.size()
		var b := Basis(Vector3.UP, deg_to_rad(derece))
		for k: String in ks:
			var v := belge.varlik(k)
			var eski: Vector3 = v["konum"]
			if ks.size() > 1:
				var f := eski - m
				v["konum"] = KumBelge.yuv_v3(Vector3(m.x, eski.y, m.z) + b * Vector3(f.x, 0, f.z))
			if v.has("uc"):
				v["uc"] = KumBelge.yuv_v3((v["konum"] as Vector3) + b * ((v["uc"] as Vector3) - eski))
			else:
				v["yaw"] = KumBelge.yuv_aci(float(v["yaw"]) + derece))


func secili_sil() -> void:
	if secili.is_empty():
		return
	var s := secili.duplicate()
	var ks := secilenler()
	secili = {}
	_coklu = []
	_kayit_al()
	match String(s["tur"]):
		"varlik":
			for k: String in ks:
				belge.varliklar.erase(belge.varlik(k))
		"nokta":
			belge.noktalar.erase(_ad_bul("nokta", String(s["id"])))
		"tetik":
			belge.tetikler.erase(_ad_bul("tetik", String(s["id"])))
	_esitle()


func temizle_hepsi() -> void:
	_kayit_al()
	belge = KumBelge.new()
	_tam_kur()


# --- Kaydet / yükle --------------------------------------------------------------------------------------------------

func kaydet(p := "") -> bool:
	if p != "":
		yol = p
	var e := belge.yaz(yol)
	if e == OK:
		e = Senaryo.yaz_dosya(yol, senaryo)
	if e != OK:
		_durum_yaz(tr("UI_KUM_ED_KAYIT_HATA") % yol)
		return false
	kirli = false
	_durum_yaz(tr("UI_KUM_ED_KAYDEDILDI") % yol)
	_baslik_yaz()
	return true


func yukle(p := "") -> bool:
	if p != "":
		yol = p
	if not FileAccess.file_exists(yol):
		_durum_yaz(tr("UI_KUM_ED_DOSYA_YOK") % yol)
		return false
	var b := KumBelge.oku(yol)
	belge = b
	senaryo = Senaryo.oku(yol)
	_sen.goster(senaryo)
	if _palet.donem != belge.donem:
		_palet.kur(belge.donem)
	_geri.clear()
	_ileri.clear()
	kirli = false
	_tam_kur()
	if not b.hatalar.is_empty() or not kum.eksik_kayitlar.is_empty():
		_durum_yaz(tr("UI_KUM_ED_BELGE_HATA") % (b.hatalar.size() + kum.eksik_kayitlar.size()))
	else:
		_durum_yaz(tr("UI_KUM_ED_YUKLENDI") % yol)
	return true


# --- Döngü ve girdi --------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _oyun != null:
		return
	if _zemin_bekle > 0.0 and _surukle.is_empty():
		_zemin_bekle -= delta
		if _zemin_bekle <= 0.0:
			kum.zemin_yenile()
	if _bag_bekle > 0.0 and _surukle.is_empty():
		_bag_bekle -= delta
		if _bag_bekle <= 0.0:
			kum.bagla(false)
	if not _yazi_odakta():
		cam.guncelle(delta)
	_sag_boy()
	_hayalet_guncelle()
	_onizleme_guncelle()
	_cerceve_guncelle()
	if _tetik_a != null:
		var b: Variant = cam.zemin_noktasi(_fare)
		if b != null:
			_tetik_on_goster(_tetik_a, b)


func _yazi_odakta() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit or f is SpinBox


func _ui_ustunde(p: Vector2) -> bool:
	if not _ui.visible:
		return false
	for c: Control in [_sol, _sag, _ust, _dosya_panel, _sen]:
		if c and c.visible and c.get_global_rect().has_point(p):
			return true
	return _onay != null and _onay.visible


func _unhandled_input(e: InputEvent) -> void:
	if _oyun != null or (_onay and _onay.visible):
		return
	if e is InputEventMouse:
		_fare = (e as InputEventMouse).position
	if cam.girdi(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().gui_release_focus()
			_sol_tik(mb)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_vazgec()
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and not _firca.is_empty():
		_firca_sur()
	elif e is InputEventMouseMotion and not _surukle.is_empty():
		_surukle_hareket()
	elif e is InputEventKey and e.pressed and not e.is_echo():
		_tus(e as InputEventKey)


func _tus(k: InputEventKey) -> void:
	var ctrl := k.ctrl_pressed or k.meta_pressed
	var h := true
	match k.keycode:
		KEY_Z when ctrl:
			if k.shift_pressed:
				yinele()
			else:
				geri_al()
		KEY_Y when ctrl:
			yinele()
		KEY_D when ctrl:
			cogalt()
		KEY_A when ctrl:
			sec_kimlikler(belge.varliklar.map(func(v: Dictionary) -> String: return String(v["kimlik"])))
		KEY_T when not ctrl:
			yere_oturt()
		KEY_F6:
			oynat()
		KEY_R when not ctrl:
			if arac == "koy":
				koy_yaw = KumBelge.yuv_aci(koy_yaw + (-15.0 if k.shift_pressed else 15.0))
			else:
				secili_dondur(-15.0 if k.shift_pressed else 15.0)
		KEY_DELETE, KEY_BACKSPACE:
			secili_sil()
		KEY_F:
			_odaklan()
		KEY_G:
			var p: Variant = cam.zemin_noktasi(_fare)
			cam.goz_ac(p if p != null else cam.odak)
		KEY_F5:
			kaydet()
		KEY_F9:
			_kirliyse_sor(func() -> void: yukle())
		KEY_ESCAPE:
			_esc()
		KEY_1:
			arac_sec("sec")
		KEY_2:
			arac_sec("nokta")
		KEY_3:
			arac_sec("tetik")
		_:
			h = false
	if h:
		get_viewport().set_input_as_handled()


func _esc() -> void:
	if _dosya_panel.visible:
		_dosya_panel.visible = false
	elif _sen.visible:
		senaryo_ac(false)
	elif _cizgi_a != null:
		_vazgec()
	elif _tetik_a != null or arac != "sec":
		_vazgec()
		arac_sec("sec")
	elif not secili.is_empty():
		sec_kimlikler([])
	else:
		cik()


func _vazgec() -> void:
	_tetik_a = null
	_tetik_on.visible = false
	_surukle = {}
	_cizgi_a = null
	_firca = {}
	if _kutu_sec:
		_kutu_sec.visible = false


func _cizgi_mi() -> bool:
	return bool(KumKatalog.kayit(koy_kayit).get("cizgi", false))


## Varlığın konacağı yer: zemin; suda kayıt su düzeyinde; küçük şey ve kişi bir varlığın düz üstüne (sur yolu, masa, sahanlık) çıkar.
## y: zeminin üstündeki yükseklik
func _yer(ekran: Vector2, kayit: String, haric: Array = []) -> Variant:
	var k := KumKatalog.kayit(kayit)
	if bool(k.get("suda", false)) and kum.arazi.su_var():
		var su: Variant = Plane(Vector3.UP, kum.arazi.su_y()).intersects_ray(cam.project_ray_origin(ekran), cam.project_ray_normal(ekran))
		return Vector3((su as Vector3).x, 0, (su as Vector3).z) if su != null else null
	var p: Variant = cam.zemin_noktasi(ekran)
	if bool(k.get("cizgi", false)) or bool(k.get("yasla", false)) or String(k.get("kategori", "")) in ["yapi", "sur", "bitki"]:
		return p
	var o := cam.project_ray_origin(ekran)
	var q := PhysicsRayQueryParameters3D.create(o, o + cam.project_ray_normal(ekran) * 600.0, 1)
	q.exclude = haric
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or (h["normal"] as Vector3).y < 0.85 or not (kum.get_node("Varliklar") as Node).is_ancestor_of(h["collider"]):
		return p
	var hp: Vector3 = h["position"]
	var y := hp.y - kum.zemin_y(hp.x, hp.z)
	return Vector3(hp.x, y if y > 0.25 else 0.0, hp.z)


func _sol_tik(mb: InputEventMouseButton) -> void:
	var p: Variant = cam.zemin_noktasi(mb.position)
	match arac:
		"koy":
			_koy_tik(mb)
		"nokta":
			if mb.pressed and p != null:
				var ad := nokta_koy(_yeni_ad.text if _yeni_ad else "", _secilen_nokta_turu(), p)
				secili = {"tur": "nokta", "id": ad}
				_sag_yenile()
		"tetik":
			if p == null:
				return
			if mb.pressed:
				if _tetik_a == null:
					_tetik_a = p
				else:
					_tetik_bitir(p)
			elif _tetik_a != null and ((p as Vector3) - (_tetik_a as Vector3)).length() > 0.6:
				_tetik_bitir(p)        # sürükleyerek çizildi
		_:
			if mb.pressed:
				_sec_bas(mb, p)
			else:
				_sec_birak(mb)


func _tetik_bitir(b: Vector3) -> void:
	var ad := tetik_koy(_yeni_ad.text if _yeni_ad else "", _tetik_a, b)
	_tetik_a = null
	_tetik_on.visible = false
	secili = {"tur": "tetik", "id": ad}
	_sag_yenile()


## Seç aracı: çizgi ucu tutulur, varlık seçilir (Shift: seçime ekler/çıkarır), boş yerden kutu başlar
func _sec_bas(mb: InputEventMouseButton, p: Variant) -> void:
	var uc := _uc_altinda(mb.position)
	if uc != "" and p != null:
		_surukle = {"onceki": belge.metin(), "uc": uc, "oldu": false}
		return
	var yeni := _isin_sec(mb.position)
	if String(yeni.get("tur", "")) == "varlik":
		var k := String(yeni["id"])
		if mb.shift_pressed:
			var ks := secilenler()
			if ks.has(k):
				ks.erase(k)
			else:
				ks.append(k)
			sec_kimlikler(ks)
			return
		if not secilenler().has(k):
			sec_kimlikler([k])
	else:
		_coklu = []
		secili = yeni
		_sag_yenile()
	var d := _secili_veri()
	if d.is_empty():
		_surukle = {"kutu": mb.position, "oldu": false}
	elif p != null:
		var yerler := {}
		for k: String in secilenler():
			yerler[k] = [belge.varlik(k)["konum"], belge.varlik(k).get("uc")]
		_surukle = {"onceki": belge.metin(), "tut": p, "yerler": yerler, "konum": d["konum"], "oldu": false}


func _sec_birak(mb: InputEventMouseButton) -> void:
	var s := _surukle
	_surukle = {}
	if s.has("kutu"):
		_kutu_sec.visible = false
		var rk := Rect2(s["kutu"], Vector2.ZERO).expand(mb.position)
		if rk.size.length() > 8.0:
			var ks: Array = []
			for c in kum.get_node("Varliklar").get_children():
				var m := (c as Node3D).global_transform * (c.get_meta("kum_aabb", AABB()) as AABB).get_center()
				if not cam.is_position_behind(m) and rk.has_point(cam.unproject_position(m)):
					ks.append(String(c.name))
			sec_kimlikler(ks)
	elif bool(s.get("oldu", false)):
		_kayit_al(String(s["onceki"]))
		var d := _secili_veri()
		if s.has("yerler") and (s["yerler"] as Dictionary).size() == 1 and bool(KumKatalog.kayit(String(d.get("kayit", ""))).get("yasla", false)):
			var y := Yerles.duvara_yasla(kum, d["konum"], _govde_rid(String(d["kimlik"])))
			if not y.is_empty():
				d["konum"] = y["konum"]
				d["yaw"] = y["yaw"]
				(d["ayar"] as Dictionary).merge(y["ayar"], true)
		_esitle()


## Seçili çizgi varlığın ucu farenin altında mı ("konum" / "uc" / "")
func _uc_altinda(ekran: Vector2) -> String:
	var d := _secili_veri()
	if not d.has("uc") or secilenler().size() != 1:
		return ""
	for u: String in ["konum", "uc"]:
		var q := kum.zemine(d[u]) + Vector3.UP * 0.4
		if not cam.is_position_behind(q) and cam.unproject_position(q).distance_to(ekran) < 16.0:
			return u
	return ""


func _surukle_hareket() -> void:
	if _surukle.has("kutu"):
		var rk := Rect2(_surukle["kutu"], Vector2.ZERO).expand(_fare)
		_kutu_sec.visible = rk.size.length() > 8.0
		_kutu_sec.position = rk.position
		_kutu_sec.size = rk.size
		return
	var p: Variant = cam.zemin_noktasi(_fare)
	var d := _secili_veri()
	if p == null or d.is_empty():
		return
	if _surukle.has("uc"):
		var u := String(_surukle["uc"])
		var q := Yerles.uca_yapis(belge, p, String(d["kimlik"]))
		if u == "uc":
			d["uc"] = Yerles.uc_oturt(String(d["kayit"]), d["konum"], q)
		else:
			d["konum"] = Yerles.uc_oturt(String(d["kayit"]), d["uc"], q)
		_surukle["oldu"] = true
		kirli = true
		return
	var kay: Vector3 = (p as Vector3) - (_surukle["tut"] as Vector3)
	kay.y = 0.0
	if kay.length() < 0.02 and not bool(_surukle["oldu"]):
		return
	_surukle["oldu"] = true
	# Sürüklerken yalnız düğüm taşınır (yeniden kurma yok); bırakınca geçmişe tek adım yazılır
	match String(secili["tur"]):
		"varlik":
			var yerler: Dictionary = _surukle["yerler"]
			for k: String in yerler:
				var v := belge.varlik(k)
				var y0: Vector3 = yerler[k][0]
				var yeni := y0 + kay
				if yerler.size() == 1 and not v.has("uc"):
					var ust: Variant = _yer(_fare, String(v["kayit"]), _ridler(k))
					yeni.y = (ust as Vector3).y if ust != null else 0.0
				v["konum"] = KumBelge.yuv_v3(yeni)
				if v.has("uc"):
					v["uc"] = KumBelge.yuv_v3((yerler[k][1] as Vector3) + kay)
				var n := kum.varlik_dugum(k)
				if n:
					kum.varlik_yerlestir(n, v)
				_satir[k] = KumBelge.varlik_satir(v)
		_:
			d["konum"] = KumBelge.yuv_v3((_surukle["konum"] as Vector3) + kay)
			var n := _secili_dugum()
			if n:
				n.position = kum.zemine(d["konum"])
	kirli = true
	_baslik_yaz()


func _ridler(k: String) -> Array:
	var n := kum.varlik_dugum(k)
	return n.find_children("*", "CollisionObject3D", true, false).map(func(c: Node) -> RID: return (c as CollisionObject3D).get_rid()) if n else []


## Koy aracı: tek tık koyar; çizgi ve dizi iki tıkla (ya da sürükleyerek); fırça basılı sürükleyerek serper
func _koy_tik(mb: InputEventMouseButton) -> void:
	if koy_kayit == "":
		return
	var p: Variant = _yer(mb.position, koy_kayit)
	if koy_kip == "firca" and not _cizgi_mi():
		if mb.pressed and p != null:
			var dolu: Array = belge.varliklar.map(func(v: Dictionary) -> Vector3: return v["konum"])
			_firca = {"onceki": belge.metin(), "son": Vector3(INF, 0, 0), "dolu": dolu}
			_firca_sur()
		elif not mb.pressed and not _firca.is_empty():
			var o := String(_firca["onceki"])
			_firca = {}
			if belge.metin() != o:
				_kayit_al(o)
				_esitle()
		return
	if p == null:
		return
	if koy_kip == "tek" and not _cizgi_mi():
		if mb.pressed:
			var k := koy(koy_kayit, p, koy_yaw, koy_ayar)
			if not mb.shift_pressed:
				arac_sec("sec")
				sec_kimlikler([k])
		return
	if mb.pressed and _cizgi_a == null:
		_cizgi_a = Yerles.uca_yapis(belge, p) if _cizgi_mi() else p
	elif _cizgi_a != null and (mb.pressed or (p as Vector3).distance_to(_cizgi_a) > 1.5):
		var a: Vector3 = _cizgi_a
		_cizgi_a = null
		if _cizgi_mi():
			var k := cizgi_koy(koy_kayit, a, p, koy_ayar)
			if mb.shift_pressed:
				_cizgi_a = belge.varlik(k)["uc"]      # zincir: yeni parça öncekinin ucundan başlar
			else:
				arac_sec("sec")
				sec_kimlikler([k])
		else:
			var ks := dizi_koy(koy_kayit, a, p, koy_ayar)
			if mb.shift_pressed:
				_cizgi_a = p
			else:
				arac_sec("sec")
				sec_kimlikler(ks)


func _firca_sur() -> void:
	var p: Variant = cam.zemin_noktasi(_fare)
	if p == null or (p as Vector3).distance_to(_firca["son"]) < firca_yari * 0.8:
		return
	_firca["son"] = p
	var k := KumKatalog.kayit(koy_kayit)
	var iz: Vector2 = k["ayak_izi"]
	var ar: Array = k.get("olcek_aralik", [0.8, 1.25])
	for q: Vector3 in Yerles.serp(_rng, p, firca_yari, firca_adet, _firca["dolu"], maxf(maxf(iz.x, iz.y) * 0.8, 0.8)):
		var o := 1.0 if bool(k.get("olcek_kilit", false)) else snappedf(_rng.randf_range(maxf(float(ar[0]), 0.8), minf(float(ar[1]), 1.25)), 0.05)
		var kim := belge.varlik_ekle(koy_kayit, q, snappedf(_rng.randf() * 360.0, 1.0), o, _rng.randi() % 100000, KumKatalog.ayar_tam(koy_kayit, koy_ayar))
		(_firca["dolu"] as Array).append(q)
		var v := belge.varlik(kim)
		kum.varlik_kur(v)
		_satir[kim] = KumBelge.varlik_satir(v)
		_govde[kim] = _govde_anahtar(v)


## Işın testi: önce katı gövdeler (gerçek yüzey), onun önündeki kutulardan en küçüğü; büyük kutunun (sur, oba) içindeki seçilebilir
## kalır. Tetik ancak başka bir şey vurulmazsa
func _isin_sec(ekran: Vector2) -> Dictionary:
	var o := cam.project_ray_origin(ekran)
	var d := cam.project_ray_normal(ekran)
	var out := {}
	var kati := INF
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 900.0, 1))
	if not h.is_empty():
		kati = (h["position"] as Vector3).distance_to(o) + 0.3
		var c: Node = h["collider"]
		while c != null and not c.has_meta("kum_kimlik"):
			c = c.get_parent()
		if c != null:
			out = {"tur": "varlik", "id": String(c.name)}
	var hacim := INF
	if not out.is_empty():
		hacim = ((h["collider"] as Node).get_meta("kum_aabb", kum.varlik_dugum(String(out["id"])).get_meta("kum_aabb", AABB())) as AABB).get_volume()
	for c in kum.get_node("Varliklar").get_children():
		var ab: AABB = c.get_meta("kum_aabb", AABB())
		var t := _isin_kutu(c as Node3D, ab, o, d)
		if t < kati and ab.get_volume() < hacim:
			hacim = ab.get_volume()
			out = {"tur": "varlik", "id": String(c.name)}
	var en := kati
	for c in kum.get_node("Noktalar").get_children():
		var t := _isin_kutu(c as Node3D, AABB(Vector3(-0.45, 0, -0.45), Vector3(0.9, 2.8, 0.9)), o, d)
		if t < en:
			en = t
			out = {"tur": "nokta", "id": String(c.get("ad"))}
	if out.is_empty():
		for c in kum.get_node("Tetikler").get_children():
			var b: Vector3 = c.get("boyut")
			var t := _isin_kutu(c as Node3D, AABB(Vector3(-b.x * 0.5, 0, -b.z * 0.5), b), o, d)
			if t < en:
				en = t
				out = {"tur": "tetik", "id": String(c.get("ad"))}
	return out


func _isin_kutu(n: Node3D, ab: AABB, o: Vector3, d: Vector3) -> float:
	var inv := n.global_transform.affine_inverse()
	var lo := inv * o
	var ld := inv.basis * d
	var hit: Variant = ab.intersects_ray(lo, ld)
	if hit == null:
		return INF
	return (n.global_transform * (hit as Vector3) - o).length()


func _odaklan() -> void:
	var n := _secili_dugum()
	if n:
		var ab: AABB = n.get_meta("kum_aabb", AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2)))
		cam.odakla(n.global_transform * ab)
	elif _hayalet and _hayalet.visible:
		cam.odakla(_hayalet.global_transform * KumKatalog.gorsel_aabb(_hayalet, false))


func _secili_dugum() -> Node3D:
	if secili.is_empty():
		return null
	match String(secili["tur"]):
		"varlik":
			return kum.varlik_dugum(String(secili["id"]))
		"nokta":
			return kum.nokta_dugum(String(secili["id"]))
		"tetik":
			return kum.tetik_dugum(String(secili["id"]))
	return null


func arac_sec(a: String) -> void:
	arac = a
	_vazgec()
	if a != "koy":
		koy_kayit = ""
		_hayalet_kaldir()
	if a != "koy":
		_palet.isaretle("")
	for k: String in _arac_dugme:
		(_arac_dugme[k] as Button).set_pressed_no_signal(k == a)
	_sag_yenile()


func palet_sec(kayit: String, ayar := {}, anahtar := "") -> void:
	arac_sec("koy")
	koy_kayit = kayit
	koy_ayar = KumKatalog.ayar_tam(kayit, ayar)
	# Seçilmemiş liste ayarı (rol, taraf, model) sahnenin döneminden başlar
	var tablo: Dictionary = KumKatalog.kayit(kayit).get("ayarlar", {})
	for a: String in tablo:
		var t: Dictionary = tablo[a]
		if belge.donem != "" and String(t.get("tur", "")) == "liste" and not ayar.has(a):
			var uyan := Donem.suz(t["secenek"], belge.donem, String(t["alan"]))
			if not uyan.is_empty() and not uyan.has(koy_ayar[a]):
				koy_ayar[a] = uyan[0]
	var iz: Vector2 = KumKatalog.kayit(kayit)["ayak_izi"]
	dizi_aralik = snappedf(maxf(iz.x, iz.y) * 1.15 + 0.3, 0.1)
	_palet.isaretle(anahtar if anahtar != "" else kayit)
	_hayalet_kur(kayit)
	_sag_yenile()


# --- Hayalet, çerçeve -------------------------------------------------------------------------------------------------

func _hayalet_kaldir() -> void:
	for c in _hayalet_kap.get_children():
		_hayalet_kap.remove_child(c)
		c.free()
	_hayalet = null


func _hayalet_kur(kayit: String) -> void:
	_hayalet_kaldir()
	if _cizgi_mi():
		return
	_hayalet = KumKatalog.kur(_hayalet_kap, kayit, koy_ayar, 0)
	if _hayalet == null:
		return
	_hayalet.process_mode = Node.PROCESS_MODE_DISABLED
	# Yarı saydam ton: material_overlay (gölgelendiricili malzemelerde override görünüşü bozardı); çarpışma kapalı
	for n in _hayalet.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).material_overlay = _hayalet_mat
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in _hayalet.find_children("*", "CollisionObject3D", true, false):
		(n as CollisionObject3D).collision_layer = 0
		(n as CollisionObject3D).collision_mask = 0
		if n is Area3D:
			(n as Area3D).monitoring = false
	_hayalet.visible = false


func _hayalet_guncelle() -> void:
	if _hayalet == null:
		return
	var p: Variant = null if (arac != "koy" or koy_kip != "tek" or _ui_ustunde(_fare) or cam.goz) else _yer(_fare, koy_kayit)
	_hayalet.visible = p != null
	if p != null:
		_hayalet.transform = kum.yer({"kayit": koy_kayit, "konum": KumBelge.yuv_v3(p), "yaw": koy_yaw, "olcek": 1.0})


## Çizgi, dizi ve fırça önizlemesi: çizgi kutusu / dizilecek yerler / fırça dairesi
func _onizleme_guncelle() -> void:
	_on.visible = false
	var d := _secili_veri()
	if arac == "sec" and d.has("uc") and secilenler().size() == 1:
		_on.visible = true
		_on.mesh = _cizgi_mesh([], [[kum.zemine(d["konum"]), 0.7], [kum.zemine(d["uc"]), 0.7]], [[d["konum"], d["uc"]]], Color(1.0, 0.6, 0.15))
		return
	if arac != "koy" or _ui_ustunde(_fare) or cam.goz or (koy_kip == "tek" and not _cizgi_mi()):
		return
	var p: Variant = cam.zemin_noktasi(_fare)
	if p == null:
		return
	_on.visible = true
	var mavi := Color(0.35, 0.78, 1.0)
	if koy_kip == "firca" and not _cizgi_mi():
		_on.mesh = _cizgi_mesh([], [[kum.zemine(p), firca_yari]], [], mavi)
		return
	if _cizgi_mi():
		p = Yerles.uca_yapis(belge, p)
	if _cizgi_a == null:
		_on.mesh = _cizgi_mesh([], [[kum.zemine(p), 0.6]], [], mavi)
		return
	var a: Vector3 = _cizgi_a
	if _cizgi_mi():
		var b := Yerles.uc_oturt(koy_kayit, a, p)
		var on: Vector2 = KumKatalog.kayit(koy_kayit).get("onizleme", Vector2(2, 1))
		var boy := a.distance_to(b)
		var xf := Transform3D(Basis(Vector3.UP, atan2(-(b.z - a.z), b.x - a.x)), kum.zemine(Vector3(a.x, 0, a.z)))
		_on.mesh = _cizgi_mesh([[xf, AABB(Vector3(0, 0, -on.y * 0.5), Vector3(boy, on.x, on.y))]], [[kum.zemine(a), 0.6], [kum.zemine(b), 0.6]], [], mavi)
		_durum_yaz(tr("UI_KUM_ED_CIZGI_BOY") % [KumKatalog.ad(KumKatalog.kayit(koy_kayit)), boy])
	else:
		var yerler := Yerles.dizi(a, Vector3((p as Vector3).x, 0, (p as Vector3).z), dizi_aralik)
		_on.mesh = _cizgi_mesh([], yerler.map(func(q: Vector3) -> Array: return [kum.zemine(q), 0.4]), [[a, p]], mavi)
		_durum_yaz(tr("UI_KUM_ED_DIZI_ADET") % yerler.size())


## kutular: [[Transform3D, AABB]], daireler: [[merkez, yarıçap]], cizgiler: [[a, b]] (zemine oturur)
func _cizgi_mesh(kutular: Array, daireler: Array, cizgiler: Array, renk: Color) -> ImmediateMesh:
	var im := ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	im.surface_begin(Mesh.PRIMITIVE_LINES, m)
	for k: Array in kutular:
		_kutu_cizgi(im, k[0], k[1])
	for d: Array in daireler:
		var c: Vector3 = d[0]
		for i in 24:
			for t: int in [i, i + 1]:
				var q := c + Vector3(cos(TAU * t / 24.0), 0, sin(TAU * t / 24.0)) * float(d[1])
				q.y = kum.zemin_y(q.x, q.z) + 0.06
				im.surface_add_vertex(q)
	for z: Array in cizgiler:
		var n := maxi(int((z[0] as Vector3).distance_to(z[1]) / 2.0), 1)
		for i in n:
			for t: int in [i, i + 1]:
				im.surface_add_vertex(kum.zemine((z[0] as Vector3).lerp(z[1], float(t) / n)) + Vector3.UP * 0.08)
	im.surface_end()
	return im


static func _kutu_cizgi(im: ImmediateMesh, xf: Transform3D, ab: AABB) -> void:
	for e: Array in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
		im.surface_add_vertex(xf * ab.get_endpoint(e[0]))
		im.surface_add_vertex(xf * ab.get_endpoint(e[1]))


func _cerceve_guncelle() -> void:
	var ks := secilenler()
	_coklu_cer.visible = ks.size() > 1
	if ks.size() > 1:
		var kutular: Array = []
		for k: String in ks:
			var c := kum.varlik_dugum(k)
			if c:
				kutular.append([c.global_transform, (c.get_meta("kum_aabb", AABB()) as AABB).grow(0.05)])
		_coklu_cer.mesh = _cizgi_mesh(kutular, [], [], Color(1.0, 0.85, 0.2))
	var n := _secili_dugum() if ks.size() < 2 else null
	if n == null:
		_cerceve.visible = false
		return
	var ab: AABB
	match String(secili["tur"]):
		"varlik":
			ab = n.get_meta("kum_aabb", AABB())
		"nokta":
			ab = AABB(Vector3(-0.45, 0, -0.45), Vector3(0.9, 2.8, 0.9))
		_:
			var b: Vector3 = n.get("boyut")
			ab = AABB(Vector3(-b.x * 0.5, 0, -b.z * 0.5), b)
	ab = ab.grow(0.05)
	if _cerceve.get_meta("ab", AABB()) != ab:
		_cerceve.mesh = _cizgi_kutu(ab, Color(1.0, 0.85, 0.2))
		_cerceve.set_meta("ab", ab)
	_cerceve.global_transform = n.global_transform
	_cerceve.visible = true


static func _cizgi_kutu(ab: AABB, renk: Color) -> ImmediateMesh:
	var im := ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	im.surface_begin(Mesh.PRIMITIVE_LINES, m)
	var k: Array = []
	for i in 8:
		k.append(ab.get_endpoint(i))
	for e: Array in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
		im.surface_add_vertex(k[e[0]])
		im.surface_add_vertex(k[e[1]])
	im.surface_end()
	return im


func _tetik_on_goster(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var bo := Vector3(maxf(absf(a.x - b.x), 0.5), 3.0, maxf(absf(a.z - b.z), 0.5))
	(_tetik_on.mesh as BoxMesh).size = bo
	_tetik_on.position = Vector3(m.x, 1.5 + kum.zemin_y(m.x, m.z), m.z)
	_tetik_on.visible = true


# --- Çıkış -----------------------------------------------------------------------------------------------------------

func _kirliyse_sor(is_: Callable) -> void:
	if not kirli or GameState.autotest:
		is_.call()
		return
	_onay_is = is_
	_onay.dialog_text = tr("UI_KUM_ED_KIRLI_SORU")
	_onay.popup_centered()


func cik() -> void:
	_kirliyse_sor(func() -> void:
		_cikiyor = true
		GameState.change_scene("res://scenes/main.tscn"))


# --- Arayüz ----------------------------------------------------------------------------------------------------------

func _arayuz() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.07, 0.08, 0.09, 0.86)
	stil.set_content_margin_all(8)
	# Üst çubuk
	_ust = PanelContainer.new()
	_ust.add_theme_stylebox_override("panel", stil)
	_ust.anchor_right = 1.0
	_ust.offset_bottom = UST_BOY
	_ui.add_child(_ust)
	var ust := HBoxContainer.new()
	ust.add_theme_constant_override("separation", 6)
	_ust.add_child(ust)
	_dosya_etiket = Label.new()
	_dosya_etiket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dosya_etiket.clip_text = true
	_dosya_etiket.custom_minimum_size = Vector2(120, 0)
	ust.add_child(_dosya_etiket)
	for d: Array in [["UI_KUM_ED_OYNAT", func() -> void: oynat()], ["UI_KUM_ED_SENARYO", func() -> void: senaryo_ac(not _sen.visible)], ["UI_KUM_ED_KAYDET", func() -> void: kaydet()], ["UI_KUM_ED_YUKLE", func() -> void: _kirliyse_sor(func() -> void: yukle())],
			["UI_KUM_ED_FARKLI", func() -> void: _dosya_ac("kaydet")], ["UI_KUM_ED_AC", func() -> void: _dosya_ac("ac")],
			["UI_KUM_ED_GERI", func() -> void: geri_al()], ["UI_KUM_ED_YINELE", func() -> void: yinele()],
			["UI_KUM_ED_CIK", func() -> void: cik()]]:
		var b := Button.new()
		b.text = tr(String(d[0]))
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(d[1])
		ust.add_child(b)
	# Sol: araçlar + palet
	_sol = PanelContainer.new()
	_sol.add_theme_stylebox_override("panel", stil)
	_sol.anchor_bottom = 1.0
	_sol.offset_top = UST_BOY + 4
	_sol.offset_right = SOL_EN
	_sol.offset_bottom = -34
	_ui.add_child(_sol)
	var sol := VBoxContainer.new()
	_sol.add_child(sol)
	var araclar := HBoxContainer.new()
	sol.add_child(araclar)
	for a: Array in [["sec", "UI_KUM_ED_SEC"], ["nokta", "UI_KUM_ED_NOKTA"], ["tetik", "UI_KUM_ED_TETIK"]]:
		var b := Button.new()
		b.text = tr(String(a[1]))
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.custom_minimum_size = Vector2(40, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ad := String(a[0])
		b.pressed.connect(func() -> void: arac_sec(ad))
		araclar.add_child(b)
		_arac_dugme[ad] = b
	_palet = Palet.new()
	_palet.simge_ac = not GameState.autotest or _arg("kare") != ""
	_palet.secildi.connect(func(kayit: String, ay: Dictionary, anahtar: String) -> void: palet_sec(kayit, ay, anahtar))
	sol.add_child(_palet)
	_palet.kur(belge.donem)
	_kutu_sec = ReferenceRect.new()
	_kutu_sec.editor_only = false
	_kutu_sec.border_color = Color(1.0, 0.85, 0.2)
	_kutu_sec.border_width = 2.0
	_kutu_sec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kutu_sec.visible = false
	_ui.add_child(_kutu_sec)
	# Sağ: seçili
	_sag = PanelContainer.new()
	_sag.add_theme_stylebox_override("panel", stil)
	_sag.anchor_left = 1.0
	_sag.anchor_right = 1.0
	_sag.offset_left = -SAG_EN
	_sag.offset_top = UST_BOY + 4
	_ui.add_child(_sag)
	_sag_kaydir = ScrollContainer.new()
	_sag_kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_sag.add_child(_sag_kaydir)
	_sag_kutu = VBoxContainer.new()
	_sag_kutu.custom_minimum_size = Vector2(SAG_EN - 28, 0)
	_sag_kaydir.add_child(_sag_kutu)
	_sen = Senaryo.new()
	_sen.add_theme_stylebox_override("panel", stil)
	_sen.anchor_left = 1.0
	_sen.anchor_right = 1.0
	_sen.offset_left = -Senaryo.EN
	_sen.offset_top = UST_BOY + 4
	_sen.visible = false
	_ui.add_child(_sen)
	_sen.kur(func() -> Dictionary:
		var out := {}
		for n: Dictionary in belge.noktalar:
			out[String(n["ad"])] = "nokta"
		for t: Dictionary in belge.tetikler:
			out[String(t["ad"])] = "tetik"
		for v: Dictionary in belge.varliklar:
			if String(v.get("ad", "")) != "":
				out[String(v["ad"])] = "varlik"
		return out)
	_sen.goster(senaryo)
	_sen.degisti.connect(func() -> void:
		kirli = true
		_baslik_yaz()
		_sen.uyar(load(BOLUM).call("denetle", belge, senaryo, yol.get_base_dir())))
	# Alt durum satırı
	var alt := PanelContainer.new()
	alt.add_theme_stylebox_override("panel", stil)
	alt.anchor_top = 1.0
	alt.anchor_right = 1.0
	alt.offset_top = -30
	_ui.add_child(alt)
	_durum = Label.new()
	_durum.clip_text = true
	alt.add_child(_durum)
	# Farklı kaydet / Aç
	_dosya_panel = PanelContainer.new()
	_dosya_panel.add_theme_stylebox_override("panel", stil)
	_dosya_panel.anchor_left = 0.5
	_dosya_panel.anchor_right = 0.5
	_dosya_panel.anchor_top = 0.5
	_dosya_panel.anchor_bottom = 0.5
	_dosya_panel.offset_left = -220
	_dosya_panel.offset_right = 220
	_dosya_panel.offset_top = -170
	_dosya_panel.offset_bottom = 170
	_dosya_panel.visible = false
	_ui.add_child(_dosya_panel)
	var dk := VBoxContainer.new()
	_dosya_panel.add_child(dk)
	_dosya_liste = ItemList.new()
	_dosya_liste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dosya_liste.item_selected.connect(func(i: int) -> void: _dosya_ad.text = _dosya_liste.get_item_text(i))
	_dosya_liste.item_activated.connect(func(_i: int) -> void: _dosya_tamam())
	dk.add_child(_dosya_liste)
	_dosya_ad = LineEdit.new()
	_dosya_ad.placeholder_text = tr("UI_KUM_ED_DOSYA_AD")
	_dosya_ad.text_submitted.connect(func(_t: String) -> void: _dosya_tamam())
	dk.add_child(_dosya_ad)
	var dd := HBoxContainer.new()
	dk.add_child(dd)
	var tamam := Button.new()
	tamam.text = tr("UI_KUM_ED_TAMAM")
	tamam.pressed.connect(_dosya_tamam)
	dd.add_child(tamam)
	var iptal := Button.new()
	iptal.text = tr("UI_KUM_ED_IPTAL")
	iptal.pressed.connect(func() -> void: _dosya_panel.visible = false)
	dd.add_child(iptal)
	_onay = ConfirmationDialog.new()
	_onay.ok_button_text = tr("UI_KUM_ED_CIK_EVET")
	_onay.cancel_button_text = tr("UI_KUM_ED_IPTAL")
	_onay.confirmed.connect(func() -> void:
		if _onay_is.is_valid():
			_onay_is.call())
	_ui.add_child(_onay)
	arac_sec("sec")
	_baslik_yaz()


func _simgeler() -> void:
	_palet._suz()
	await _palet.bekle()


## Sağ panel içeriği kadar uzar, ekrana sığmayınca kayar (karede bir kez bakılır: boy değişimi sinyali kendini çağırırdı)
func _sag_boy() -> void:
	var en_cok := get_viewport().get_visible_rect().size.y - UST_BOY - 60.0
	var b := minf(_sag_kutu.get_combined_minimum_size().y + 4.0, en_cok)
	if absf(_sag_kaydir.custom_minimum_size.y - b) > 1.0:
		_sag_kaydir.custom_minimum_size = Vector2(SAG_EN - 16, b)
		_sag.size = Vector2(SAG_EN, 0)


## Sahne ayarları (seçim yokken sağ panelde): dönem, zemin, saat, hava. Belgenin donem/zemin/hava alanlarına yazılır
static func _sahne_tablo() -> Dictionary:
	var K := KumKatalog
	return {"donem": K._sec([""] + Donem.liste(), ""), "tur": K._sec(KumArazi.TURLER + ZeminParca.adlar("zemin"), "duz"), "ufuk": K._sec([""] + ZeminParca.adlar("ufuk"), ""), "yukseklik": K._sayi(1.0, 40.0, 0.5, 5.0), "siklik": K._sayi(20.0, 200.0, 5.0, 70.0),
		"tohum": K._sayi(1, 999, 1, 1), "saat": K._sayi(0.0, 23.5, 0.5, 13.0), "hava": K._sec(KumHava.HAVALAR, "acik"), "sis": K._sayi(0.0, 1.0, 0.05, 0.0)}


func _sahne_paneli() -> void:
	_etiket(tr("UI_KUM_ED_SAHNE"), true)
	var z := kum.zemin_ayari()
	var deger := {"donem": belge.donem}
	deger.merge(z)
	deger.merge(belge.hava)
	deger["ufuk"] = belge.ufuk
	Ayar.kur(_sag_kutu, _sahne_tablo(), deger, {}, sahne_ayarla)
	for b: OptionButton in _sag_kutu.find_children("*", "OptionButton", false, false):      # dönem adları paketten
		for i in b.item_count:
			for d: String in Donem.liste():
				if b.get_item_text(i) == Ayar.secenek_ad(d):
					b.set_item_text(i, Donem.ad(d))
			for alan: String in ["zemin", "ufuk"]:
				for x: String in ZeminParca.adlar(alan):
					if b.get_item_text(i) == Ayar.secenek_ad(x):
						b.set_item_text(i, ZeminParca.ad(alan, x))


func sahne_ayarla(ad: String, deger: Variant) -> void:
	_degistir(func() -> void:
		if ad == "donem":
			belge.donem = String(deger)
		elif ad == "ufuk":
			belge.ufuk = String(deger)
		elif ad in ["saat", "hava", "sis"]:
			belge.hava[ad] = deger
		else:
			belge.zemin[ad] = deger
			if ad == "tur" and deger == "duz":
				belge.zemin = {})
	if ad == "donem":
		_palet.kur(belge.donem)


# --- Oynat -----------------------------------------------------------------------------------------------------------

## Belgeyi (ve yanındaki .senaryo.json'u) oyuncu gözünden oynatır; Esc editöre döner
func senaryo_ac(ac: bool) -> void:
	_sen.visible = ac
	_sag.visible = not ac
	if ac:
		_sen.goster(senaryo)       # adlar bu arada değişmiş olabilir
		_sen.uyar(load(BOLUM).call("denetle", belge, senaryo, yol.get_base_dir()))


func oynat() -> void:
	if _oyun != null:
		return
	_vazgec()
	_hayalet_kaldir()
	arac_sec("sec")
	_ui.visible = false
	for n: Node3D in [_cerceve, _coklu_cer, _on]:
		n.visible = false
	remove_child(kum)
	kum.free()
	_oyun = load(BOLUM).new()
	_oyun.set("belge", belge.kopya())
	_oyun.set("senaryo", senaryo.duplicate(true))
	_oyun.set("senaryo_yolu", Senaryo.dosya(yol) if not senaryo.is_empty() else "")
	_oyun.set("deneme", true)
	_oyun.connect("kapandi", oynat_bitir)
	add_child(_oyun)


func oynat_bitir() -> void:
	if _oyun == null:
		return
	remove_child(_oyun)
	_oyun.queue_free()
	_oyun = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	kum = KumSahne.new()
	kum.name = "Kum"
	add_child(kum)
	_tam_kur()
	cam.current = true
	_ui.visible = true


func _baslik_yaz() -> void:
	if _dosya_etiket:
		_dosya_etiket.text = "%s%s · %d %s · %d / %d" % [yol.get_file(), " *" if kirli else "", belge.varliklar.size(),
			tr("UI_KUM_ED_VARLIK"), belge.noktalar.size(), belge.tetikler.size()]


func _durum_yaz(s: String) -> void:
	if _durum:
		_durum.text = s
		# Tek satıra sığmayan ipucunun sonu kesiliyordu: punto sığana dek küçülür
		var en := get_viewport().get_visible_rect().size.x - 16.0
		var fs := 16
		while fs > 12 and _durum.get_theme_font("font").get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > en:
			fs -= 1
		_durum.add_theme_font_size_override("font_size", fs)


func _secilen_nokta_turu() -> String:
	if _yeni_tur == null or _yeni_tur.selected < 0:
		return "baslangic"
	return String(KumBelge.NOKTA_TURLERI[_yeni_tur.selected])


## Sağ panel: seçili varlığın tohumu, ölçeği ve ayarları; nokta/tetik adı ve türü; araçta yeni nokta/tetik adı
func _sag_yenile() -> void:
	if _sag_kutu == null:
		return
	for c in _sag_kutu.get_children():
		_sag_kutu.remove_child(c)
		c.queue_free()
	_yeni_ad = null
	_yeni_tur = null
	if arac in ["nokta", "tetik"]:
		_etiket(tr("UI_KUM_ED_NOKTA_YENI") if arac == "nokta" else tr("UI_KUM_ED_TETIK_YENI"), true)
		_etiket(tr("UI_KUM_ED_AD"))
		_yeni_ad = LineEdit.new()
		_yeni_ad.placeholder_text = arac
		_sag_kutu.add_child(_yeni_ad)
		if arac == "nokta":
			_etiket(tr("UI_KUM_ED_TUR"))
			_yeni_tur = _nokta_tur_secici("baslangic")
			_sag_kutu.add_child(_yeni_tur)
		else:
			_etiket(tr("UI_KUM_ED_TETIK_IPUCU"))
	elif arac == "koy" and koy_kayit != "":
		_koy_paneli()
	var d := _secili_veri()
	if d.is_empty():
		if arac == "sec":
			_etiket(tr("UI_KUM_ED_SECIM_YOK"))
			_sahne_paneli()
		return
	if arac == "koy":
		return
	if secilenler().size() > 1:
		_etiket(tr("UI_KUM_ED_COKLU") % secilenler().size(), true)
		_islem_dugmeleri()
		return
	match String(secili["tur"]):
		"varlik":
			var k := KumKatalog.kayit(String(d["kayit"]))
			_etiket("%s · %s" % [KumKatalog.ad(k), d["kimlik"]], true)
			_etiket("%s %.1f°  ·  %s" % [tr("UI_KUM_ED_YON"), KumSahne.yon(d), KumBelge._v3_s(d["konum"])])
			_etiket(tr("UI_KUM_ED_AD"))
			var ae := LineEdit.new()
			ae.text = String(d.get("ad", ""))
			ae.placeholder_text = tr("UI_KUM_ED_AD_IPUCU")
			ae.text_submitted.connect(func(t: String) -> void: _varlik_adla(d, t))
			_sag_kutu.add_child(ae)
			if not d.has("uc"):
				_etiket(tr("UI_KUM_ED_YUKSEKLIK"))
				var ys := SpinBox.new()
				ys.min_value = -3.0
				ys.max_value = 40.0
				ys.step = 0.05
				ys.value = (d["konum"] as Vector3).y
				ys.value_changed.connect(func(x: float) -> void: _alan_degis(d, "konum", KumBelge.yuv_v3(Vector3((d["konum"] as Vector3).x, x, (d["konum"] as Vector3).z))))
				_sag_kutu.add_child(ys)
			_etiket(tr("UI_KUM_ED_TOHUM"))
			var th := HBoxContainer.new()
			_sag_kutu.add_child(th)
			var ts := SpinBox.new()
			ts.max_value = 99999
			ts.value = int(d["tohum"])
			ts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ts.value_changed.connect(func(x: float) -> void: _alan_degis(d, "tohum", int(x)))
			th.add_child(ts)
			var zar := Button.new()
			zar.text = tr("UI_KUM_ED_ZAR")
			zar.focus_mode = Control.FOCUS_NONE
			zar.pressed.connect(func() -> void: _alan_degis(d, "tohum", _rng.randi() % 100000))
			th.add_child(zar)
			if not bool(k.get("olcek_kilit", false)):
				_etiket(tr("UI_KUM_ED_OLCEK"))
				var os_ := SpinBox.new()
				var ar: Array = k.get("olcek_aralik", [0.5, 2.0])
				os_.min_value = float(ar[0])
				os_.max_value = float(ar[1])
				os_.step = 0.05
				os_.value = float(d["olcek"])
				os_.value_changed.connect(func(x: float) -> void: _alan_degis(d, "olcek", KumBelge._yuv(x)))
				_sag_kutu.add_child(os_)
			var ay: Dictionary = k.get("ayarlar", {})
			Ayar.kur(_sag_kutu, ay, d["ayar"], {"donem": belge.donem, "adlar": _adlar()}, func(a: String, x: Variant) -> void:
				var yeni := (d["ayar"] as Dictionary).duplicate()
				yeni[a] = x
				_alan_degis(d, "ayar", KumBelge._ayar_yuv(yeni)))
			if String(k.get("not", "")) != "":
				var nt := _etiket(String(k["not"]))
				nt.add_theme_font_size_override("font_size", 12)
				nt.modulate = Color(0.8, 0.8, 0.8)
		"nokta", "tetik":
			_etiket("%s · %s" % [tr("UI_KUM_ED_NOKTA") if String(secili["tur"]) == "nokta" else tr("UI_KUM_ED_TETIK"), d["ad"]], true)
			_etiket(tr("UI_KUM_ED_AD"))
			var le := LineEdit.new()
			le.text = String(d["ad"])
			le.text_submitted.connect(func(t: String) -> void: _yeniden_adlandir(d, t))
			_sag_kutu.add_child(le)
			if String(secili["tur"]) == "nokta":
				_etiket(tr("UI_KUM_ED_TUR"))
				var ob := _nokta_tur_secici(String(d["tur"]))
				ob.item_selected.connect(func(i: int) -> void: _alan_degis(d, "tur", String(KumBelge.NOKTA_TURLERI[i])))
				_sag_kutu.add_child(ob)
			else:
				_etiket("%s %s" % [tr("UI_KUM_ED_BOYUT"), KumBelge._v3_s(d["boyut"])])
	_islem_dugmeleri()


func _islem_dugmeleri() -> void:
	var varlik := String(secili.get("tur", "")) == "varlik"
	for d: Array in ([["UI_KUM_ED_COGALT", cogalt], ["UI_KUM_ED_OTURT", yere_oturt]] if varlik else []) + [["UI_KUM_ED_SIL", secili_sil]]:
		var b := Button.new()
		b.text = tr(String(d[0]))
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(d[1])
		_sag_kutu.add_child(b)


## Koy aracı: kip (tek, dizi, fırça) ve konacak varlığın ayarları (önce ayarla, sonra koy)
func _koy_paneli() -> void:
	var k := KumKatalog.kayit(koy_kayit)
	_etiket(KumKatalog.ad(k), true)
	_etiket(tr("UI_KUM_ED_CIZGI_IPUCU") if _cizgi_mi() else tr("UI_KUM_ED_KOY_IPUCU"))
	if not _cizgi_mi():
		var sr := HBoxContainer.new()
		_sag_kutu.add_child(sr)
		for kp: String in KOY_KIPLERI:
			var b := Button.new()
			b.text = tr("UI_KUM_ED_KIP_" + kp.to_upper())
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.button_pressed = koy_kip == kp
			b.pressed.connect(func() -> void: kip_sec(kp))
			sr.add_child(b)
		var K := KumKatalog
		var t := {}
		var dg := {}
		if koy_kip == "dizi":
			t = {"aralik": K._sayi(0.4, 60.0, 0.1, 3.0), "cizgiye_don": K._sec([true, false], true)}
			dg = {"aralik": dizi_aralik, "cizgiye_don": dizi_don}
		elif koy_kip == "firca":
			t = {"yaricap": K._sayi(1.0, 40.0, 0.5, 8.0), "adet": K._sayi(1, 30, 1, 5)}
			dg = {"yaricap": firca_yari, "adet": firca_adet}
		Ayar.kur(_sag_kutu, t, dg, {}, _kip_ayarla)
	_sag_kutu.add_child(HSeparator.new())
	Ayar.kur(_sag_kutu, k.get("ayarlar", {}), koy_ayar, {"donem": belge.donem, "adlar": _adlar()}, func(a: String, x: Variant) -> void:
		koy_ayar[a] = x
		_hayalet_kur(koy_kayit))
	if String(k.get("not", "")) != "":
		var nt := _etiket(String(k["not"]))
		nt.add_theme_font_size_override("font_size", 12)
		nt.modulate = Color(0.8, 0.8, 0.8)


func _kip_ayarla(a: String, x: Variant) -> void:
	match a:
		"aralik":
			dizi_aralik = float(x)
		"cizgiye_don":
			dizi_don = bool(x)
		"yaricap":
			firca_yari = float(x)
		"adet":
			firca_adet = int(x)


func kip_sec(kp: String) -> void:
	koy_kip = kp
	_cizgi_a = null
	_sag_yenile()


## Varlığa ad verir (senaryo, bakış, gezinti bu adla bulur). Boş yazı adı siler
func _varlik_adla(d: Dictionary, t: String) -> void:
	t = t.strip_edges()
	if t == String(d.get("ad", "")):
		return
	var id := String(d["kimlik"])
	_degistir(func() -> void:
		var v := belge.varlik(id)
		v.erase("ad")
		if t != "":
			v["ad"] = _benzersiz(t))
	get_viewport().gui_release_focus()


func _etiket(s: String, kalin := false) -> Label:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if kalin:
		l.add_theme_color_override("font_color", Color("ffd870"))
	_sag_kutu.add_child(l)
	return l


func _nokta_tur_secici(cur: String) -> OptionButton:
	var ob := OptionButton.new()
	ob.focus_mode = Control.FOCUS_NONE
	for i in KumBelge.NOKTA_TURLERI.size():
		var t := String(KumBelge.NOKTA_TURLERI[i])
		ob.add_item(tr(String(NOKTA_ADLARI[t])))
		if t == cur:
			ob.select(i)
	return ob


## Sağ paneldeki bir alanın değişimi (seçili kayıt sözlüğü d; belge kopyalanınca d eskir: kimlikle yeniden bulunur)
func _alan_degis(d: Dictionary, alan: String, deger: Variant) -> void:
	var tur := String(secili.get("tur", ""))
	var id := String(d.get("kimlik", d.get("ad", "")))
	_degistir(func() -> void:
		var hedef := belge.varlik(id) if tur == "varlik" else _ad_bul(tur, id)
		if not hedef.is_empty():
			hedef[alan] = deger)


func _ad_bul(tur: String, ad: String) -> Dictionary:
	for n: Dictionary in (belge.noktalar if tur == "nokta" else belge.tetikler):
		if String(n["ad"]) == ad:
			return n
	return {}


func _yeniden_adlandir(d: Dictionary, t: String) -> void:
	var tur := String(secili.get("tur", ""))
	var eski := String(d["ad"])
	t = t.strip_edges()
	if t == "" or t == eski:
		return
	var yeni := _benzersiz(t)
	_degistir(func() -> void:
		var h := _ad_bul(tur, eski)
		if not h.is_empty():
			h["ad"] = yeni)
	secili = {"tur": tur, "id": yeni}
	_sag_yenile()
	get_viewport().gui_release_focus()


func _dosya_ac(kip: String) -> void:
	_dosya_kip = kip
	_dosya_liste.clear()
	DirAccess.make_dir_recursive_absolute(DIZIN)
	var da := DirAccess.open(DIZIN)
	if da:
		var dosyalar := Array(da.get_files())
		dosyalar.sort()
		for f: String in dosyalar:
			if f.ends_with(".kum") and not f.begins_with("_oto_"):
				_dosya_liste.add_item(f)
	if kip == "ac":      # oyunla gelen bölüm sahaları: açılınca kullanıcı klasörüne kopya olarak kaydedilir
		var pk := DirAccess.open(BOLUMLER)
		if pk:
			for f: String in pk.get_files():
				if f.ends_with(".json") and not f.contains("senaryo"):
					_dosya_liste.add_item(PAKET + f.get_basename())
	_dosya_ad.text = yol.get_file()
	_dosya_panel.visible = true


func _dosya_tamam() -> void:
	var ad := _dosya_ad.text.strip_edges().get_file()
	if ad == "":
		return
	if ad.begins_with(PAKET):
		_dosya_panel.visible = false
		var pk := ad.trim_prefix(PAKET)
		_kirliyse_sor(func() -> void:
			yukle(BOLUMLER + pk + ".json")
			yol = DIZIN + pk + ".kum"          # paketteki örnek değişmez: kaydedince (senaryosuyla) oyuncunun klasörüne yazılır
			_baslik_yaz())
		return
	if not ad.ends_with(".kum"):
		ad += ".kum"
	_dosya_panel.visible = false
	if _dosya_kip == "kaydet":
		kaydet(DIZIN + ad)
	else:
		_kirliyse_sor(func() -> void: yukle(DIZIN + ad))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _arg(ad: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return ""


# --- Otomatik test ---------------------------------------------------------------------------------------------------

var _oto_ok := true
var _oto_not: Array = []


func _bak(kosul: bool, ad: String) -> void:
	print("KUMEDITOR %s %s" % ["ok" if kosul else "FAIL", ad])
	if not kosul:
		_oto_ok = false
		_oto_not.append(ad)


## Gerçek girdi olayı: fare dünya noktasının ekran izdüşümüne gider, tıklar (sürükleme: bas → hareket → bırak)
func _fare_git(p: Vector3) -> Vector2:
	var s := cam.unproject_position(p)
	var mm := InputEventMouseMotion.new()
	mm.position = s
	mm.global_position = s
	get_viewport().push_input(mm, true)
	return s


func _tikla(p: Vector3, shift := false, bas := true, birak := true) -> void:
	var s := _fare_git(p)
	for durum: bool in [true, false]:
		if (durum and not bas) or (not durum and not birak):
			continue
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = durum
		mb.position = s
		mb.global_position = s
		mb.shift_pressed = shift
		get_viewport().push_input(mb, true)


func _tus_bas(kc: Key, ctrl := false, shift := false) -> void:
	var k := InputEventKey.new()
	k.keycode = kc
	k.physical_keycode = kc
	k.pressed = true
	k.ctrl_pressed = ctrl
	k.shift_pressed = shift
	get_viewport().push_input(k, true)
	var r := k.duplicate() as InputEventKey
	r.pressed = false
	get_viewport().push_input(r, true)


func _bak_kamera(p: Vector3, uzak := 26.0) -> void:
	cam.odak = Vector3(p.x, 0, p.z)
	cam.uzak = uzak
	cam.aci = 0.0
	cam.guncelle_konum()


func _bekle(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _otomatik() -> void:
	await _bekle(3)
	if _arg("kare") != "" and DisplayServer.get_name() != "headless":
		await _simgeler()
	var kayitlar := KumKatalog.kayitlar().slice(0, 15)      # ilk 15: temel işlemler; genişleyen katalog aşağıda ayrı denenir
	var yerler: Array = []
	for i in kayitlar.size():
		yerler.append(Vector3(-30.0 + float(i % 5) * 15.0, 0.0, -18.0 + float(i / 5) * 16.0))
	# 1. 15 varlık: palet düğmesi + gerçek tıklama (Shift ile art arda; sonuncusu Shift'siz → Seç aracına döner)
	for i in kayitlar.size():
		var kim := String(kayitlar[i]["kimlik"])
		if i == 0 or not (arac == "koy"):
			_palet.dugme(kim).pressed.emit()
		else:
			palet_sec(kim)
		_bak_kamera(yerler[i])
		_fare_git(yerler[i])
		await _bekle(1)
		if i == 0:
			await _kare("01_palet_hayalet", true)
		_tikla(yerler[i], i < kayitlar.size() - 1)
		await _bekle(1)
	_bak(belge.varliklar.size() == 15 and kum.get_node("Varliklar").get_child_count() == 15, "koy_15 n=%d" % belge.varliklar.size())
	var yer_ok := true
	for i in belge.varliklar.size():
		var v: Dictionary = belge.varliklar[i]
		if (v["konum"] as Vector3).distance_to(yerler[i]) > 0.01 or String(v["kayit"]) != String(kayitlar[i]["kimlik"]):
			yer_ok = false
	_bak(yer_ok, "koy_konumlar")
	_bak(arac == "sec" and String(secili.get("id", "")) == "v0015", "shiftsiz_secime_doner")
	# 2. İki nokta, bir tetik (iki tık)
	(_arac_dugme["nokta"] as Button).pressed.emit()
	_yeni_ad.text = "baslangic"
	_bak_kamera(Vector3(-4, 0, 30))
	_tikla(Vector3(-4, 0, 30))
	await _bekle(1)
	_yeni_ad.text = "pasa_yeri"
	_yeni_tur.select(1)
	_bak_kamera(Vector3(4, 0, 30))
	_tikla(Vector3(4, 0, 30))
	await _bekle(1)
	(_arac_dugme["tetik"] as Button).pressed.emit()
	_yeni_ad.text = "kapi_onu"
	_bak_kamera(Vector3(0, 0, 36))
	_tikla(Vector3(-5, 0, 34))
	await _bekle(1)
	_fare_git(Vector3(5, 0, 38))
	await _bekle(1)
	_tikla(Vector3(5, 0, 38))
	await _bekle(1)
	_bak(belge.noktalar.size() == 2 and belge.tetikler.size() == 1, "nokta_2_tetik_1")
	_bak(belge.noktalar.size() == 2 and String(belge.noktalar[1]["tur"]) == "konusmaci", "nokta_turu")
	_bak(belge.tetikler.size() == 1 and (belge.tetikler[0]["boyut"] as Vector3).distance_to(Vector3(10, 3, 4)) < 0.02, "tetik_boyut")
	arac_sec("sec")
	# 3. Taşı: fıçıyı (v0007) tıkla ve sürükle
	var fp: Vector3 = belge.varlik("v0007")["konum"]
	_bak_kamera(fp, 14.0)
	_tikla(fp, false, true, false)
	await _bekle(1)
	_fare_git(fp + Vector3(1.5, 0, 1.0))
	await _bekle(1)
	_fare_git(fp + Vector3(3.0, 0, 2.0))
	await _bekle(1)
	_tikla(fp + Vector3(3.0, 0, 2.0), false, false, true)
	await _bekle(1)
	var yeni: Vector3 = belge.varlik("v0007")["konum"]
	_bak(String(secili.get("id", "")) == "v0007" and absf(yeni.x - fp.x - 3.0) < 0.15 and absf(yeni.z - fp.z - 2.0) < 0.15 and yeni.y == 0.0,
		"tasi %s" % KumBelge._v3_s(yeni))
	_bak(kum.varlik_dugum("v0007").position.is_equal_approx(yeni), "tasi_dugum")
	# 4. Döndür (R)
	_tus_bas(KEY_R)
	await _bekle(1)
	_bak(is_equal_approx(float(belge.varlik("v0007")["yaw"]), 15.0), "dondur_R")
	_tus_bas(KEY_R, false, true)
	_tus_bas(KEY_R, false, true)
	await _bekle(1)
	_bak(is_equal_approx(float(belge.varlik("v0007")["yaw"]), 345.0), "dondur_shiftR")
	# 5. Sil (Del) ve geri al (Ctrl+Z)
	var sp: Vector3 = belge.varlik("v0009")["konum"]
	var satir := KumBelge.varlik_satir(belge.varlik("v0009"))
	_bak_kamera(sp, 14.0)
	_tikla(sp)
	await _bekle(1)
	_tus_bas(KEY_DELETE)
	await _bekle(1)
	_bak(belge.varliklar.size() == 14 and kum.varlik_dugum("v0009") == null, "sil")
	_tus_bas(KEY_Z, true)
	await _bekle(1)
	_bak(belge.varliklar.size() == 15 and kum.varlik_dugum("v0009") != null and KumBelge.varlik_satir(belge.varlik("v0009")) == satir, "geri_al")
	# 6. En az 50 adım geri al / yinele
	secili = {"tur": "varlik", "id": "v0012"}
	var once := belge.metin()
	for i in 55:
		_tus_bas(KEY_R)
	_bak(is_equal_approx(float(belge.varlik("v0012")["yaw"]), fposmod(55.0 * 15.0, 360.0)), "55_adim")
	for i in 55:
		_tus_bas(KEY_Z, true)
	_bak(belge.metin() == once, "geri_al_55")
	_tus_bas(KEY_Y, true)
	_bak(is_equal_approx(float(belge.varlik("v0012")["yaw"]), 15.0), "yinele")
	_tus_bas(KEY_Z, true)
	await _bekle(2)
	await _oto_araclar()
	# Sahne belgeyle aynı mı (geri al sahneyi de geri getirdi mi)
	var taze := KumSahne.new()
	add_child(taze)
	taze.kur(belge, true)
	await _bekle(1)
	_bak(taze.karma() == kum.karma(), "sahne_belgeye_esit" + _karma_fark(taze, kum))
	taze.free()
	# Kareler: tepeden, göz hizası, yakından, nokta/tetik
	await _kareler()
	# 7. Kaydet (F5) → temizle → yükle (F9) → karma
	_tus_bas(KEY_F5)
	await _bekle(1)
	_bak(FileAccess.file_exists(yol) and not kirli, "kaydet_F5")
	var f := FileAccess.open(yol, FileAccess.READ)
	_bak(f != null and f.get_as_text() == belge.metin(), "dosya_metni")
	var k1 := kum.karma()
	var m1 := belge.metin()
	temizle_hepsi()
	await _bekle(1)
	_bak(belge.varliklar.is_empty() and kum.get_node("Varliklar").get_child_count() == 0, "temizle")
	_tus_bas(KEY_F9)
	await _bekle(2)
	var k2 := kum.karma()
	_bak(belge.metin() == m1 and k1 == k2, "yukle_F9_karma %s" % k1.substr(0, 12))
	var oyun := KumSahne.new()
	add_child(oyun)
	oyun.kur(KumBelge.oku(yol))
	await _bekle(1)
	_bak(oyun.karma() == k1, "oyun_kurulumu_karma" + _karma_fark(oyun, kum))
	_bak(oyun.find_children("*", "Label3D", true, false).is_empty(), "oyun_kurulumunda_etiket_yok")
	oyun.free()
	if _arg("kare") != "":
		_bak_kamera(Vector3(0, 0, -2), 46.0)
		cam.aci = deg_to_rad(20.0)
		cam.guncelle_konum()
		await _kare("40_yuklendi_tepeden")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(yol))
	kirli = false
	print("KUMEDITOR %s %s" % ["PASS" if _oto_ok else "FAIL", " ".join(_oto_not)])
	print("AUTOTEST %s chapter=kum_editor" % ("PASS" if _oto_ok else "FAIL"))
	get_tree().quit(0 if _oto_ok else 1)


## İki kurulumun ayrıldığı ilk satırlar (aynıysa boş)
func _karma_fark(a: KumSahne, b: KumSahne) -> String:
	var out := ""
	for c in a.get_node("Varliklar").get_children():
		var d := b.get_node("Varliklar").get_node_or_null(String(c.name)) as Node3D
		if d == null:
			out += " %s:yok" % c.name
			continue
		var x := KumKatalog.karma_metin(c as Node3D).split("\n")
		var y := KumKatalog.karma_metin(d).split("\n")
		for i in maxi(x.size(), y.size()):
			var p := x[i] if i < x.size() else "-"
			var q := y[i] if i < y.size() else "-"
			if p != q:
				out += " %s(%s) satir=%d/%d %s != %s" % [c.name, c.get_meta("kum_kayit", ""), i, x.size(), p, q]
				break
	return out


## Yeni araçlar: çizgi (sur), dizi, fırça, çoklu seçim, çoğalt, yere oturt, merdiven yaslama, tepeli zemin. Sonunda hepsi geri alınır
func _oto_araclar() -> void:
	var once := belge.metin()
	var n0 := belge.varliklar.size()
	palet_sec("sur")
	_bak_kamera(Vector3(-10, 0, -60), 60.0)
	_tikla(Vector3(-25, 0, -60))
	await _bekle(1)
	_tikla(Vector3(8.4, 0, -60))
	await _bekle(2)
	var sv: Dictionary = belge.varliklar.back()
	_bak(belge.varliklar.size() == n0 + 1 and sv.has("uc") and is_equal_approx(KumSahne.boy(sv), roundf(KumSahne.boy(sv))), "cizgi_sur boy=%.2f" % KumSahne.boy(sv))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var mk := koy("merdiven", Vector3(-12, 0, -55))
	var mv := belge.varlik(mk)
	_bak(float(mv["ayar"]["egim"]) < 30.0 and float(mv["ayar"]["boy"]) > 4.0, "merdiven_yaslandi %s %s" % [KumBelge._deger_s(mv["ayar"]), KumBelge._v3_s(mv["konum"])])
	palet_sec("fici")
	kip_sec("dizi")
	dizi_aralik = 2.0
	_bak_kamera(Vector3(0, 0, 50), 40.0)
	_tikla(Vector3(-6, 0, 50))
	await _bekle(1)
	_tikla(Vector3(4, 0, 50))
	await _bekle(1)
	_bak(secilenler().size() == 6, "dizi n=%d" % secilenler().size())
	cogalt()
	_bak(secilenler().size() == 6 and belge.varliklar.size() == n0 + 14, "cogalt n=%d" % (belge.varliklar.size() - n0))
	secili_dondur(90.0)
	secili_sil()
	_bak(belge.varliklar.size() == n0 + 8, "coklu_sil")
	palet_sec("agac")
	kip_sec("firca")
	_bak_kamera(Vector3(40, 0, 50), 60.0)
	_tikla(Vector3(35, 0, 50), false, true, false)
	for i in 4:
		_fare_git(Vector3(35 + i * 7, 0, 50))
		await _bekle(1)
	_tikla(Vector3(56, 0, 50), false, false, true)
	await _bekle(1)
	_bak(belge.varliklar.size() >= n0 + 8 + 8, "firca n=%d" % (belge.varliklar.size() - n0 - 8))
	kip_sec("tek")
	arac_sec("sec")
	sahne_ayarla("tur", "tepeli")
	sahne_ayarla("saat", 18.5)
	await _bekle(3)
	var fark := 0.0
	for v: Dictionary in belge.varliklar:
		if not v.has("uc"):
			var p: Vector3 = v["konum"]
			fark = maxf(fark, absf(kum.varlik_dugum(String(v["kimlik"])).position.y - p.y - kum.arazi.y(p.x, p.z)))
	_bak(not kum.arazi.duz_mu() and fark < 0.01, "tepeli_yerlesme fark=%.3f" % fark)
	await _oto_kareler()
	var ks: Array = belge.varliklar.map(func(v: Dictionary) -> String: return String(v["kayit"]))
	await _oto_adli_zemin()
	belge = KumBelge.coz(once)
	_esitle()
	await _bekle(2)
	_bak(kum.arazi.duz_mu() and belge.metin() == once and ks.size() > n0, "araclar_geri")
	await _oto_palet()
	await _oto_senaryo()
	# Oynat: oyuncu gözünden dener, kapanınca editöre döner
	oynat()
	var t0 := Time.get_ticks_msec()
	while _oyun != null and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	_bak(_oyun == null and kum.get_node("Varliklar").get_child_count() == belge.varliklar.size() and cam.current, "oynat_ve_don sn=%.1f" % ((Time.get_ticks_msec() - t0) / 1000.0))


## Senaryo panelden kurulur, dosyaya gidip gelir; hemen ardından Oynat bu senaryoyu bota oynatır
func _oto_senaryo() -> void:
	senaryo_ac(true)
	var nk := String(belge.noktalar[0]["ad"])
	var tt := String(belge.tetikler[0]["ad"])
	_sen.ekle("bitir")
	_sen.secili = 0
	_sen.ekle("git")
	_sen.yaz(_sen.adimlar()[0], "yer", "yer", tt)
	_sen.yaz(_sen.adimlar()[0], "hedef", "metin", "Kapının önüne git")
	_sen.ekle("git", {"nokta": nk, "kayit": true})
	_sen.ekle("bekle", {"sn": 0.5})
	_sen.kaydir(-1)
	_sen.goster(senaryo)
	var turler: Array = senaryo["adimlar"].map(func(a: Dictionary) -> String: return String(a["tur"]))
	_bak(turler == ["git", "bekle", "git", "bitir"] and String(senaryo["adimlar"][0].get("tetik", "")) == tt, "senaryo_paneli %s" % str(turler))
	_bak((load(BOLUM).call("denetle", belge, senaryo, "") as Array).is_empty(), "senaryo_denetim")
	var d := yol.get_base_dir().path_join("_oto_sen_%d.kum" % OS.get_process_id())
	var ym := Senaryo.yaz_dosya(d, senaryo)
	_bak(ym == OK and Senaryo.metin(Senaryo.oku(d)) == Senaryo.metin(JSON.parse_string(Senaryo.metin(senaryo))), "senaryo_gidisdonus")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Senaryo.dosya(d)))
	await _bekle(2)
	await _kare("52_senaryo_paneli", true)
	senaryo_ac(false)


## Adı yazan her zemin ve ufuk (zeminler.json) seçilince geliyor mu, varlıklar yeni zemine oturuyor mu, belgede adıyla mı yazılıyor
func _oto_adli_zemin() -> void:
	for x: String in ZeminParca.adlar("zemin"):
		sahne_ayarla("tur", x)
		await _bekle(3)
		var fark := 0.0
		for v: Dictionary in belge.varliklar:
			if not v.has("uc"):
				var p: Vector3 = v["konum"]
				fark = maxf(fark, absf(kum.varlik_dugum(String(v["kimlik"])).position.y - p.y - kum.arazi.y(p.x, p.z)))
		_bak(kum.get_node_or_null("ZeminParca") != null and fark < 0.01, "adli_zemin %s fark=%.3f" % [x, fark])
		_bak(KumBelge.coz(belge.metin()).zemin.get("tur", "") == x, "adli_zemin_yazim " + x)
	for x: String in ZeminParca.adlar("ufuk"):
		sahne_ayarla("ufuk", x)
		await _bekle(3)
		_bak(kum.get_node_or_null("Cevre/Ufuk") != null and KumBelge.coz(belge.metin()).ufuk == x, "ufuk " + x)
		if x == ZeminParca.adlar("ufuk")[0]:
			_bak_kamera(Vector3(0, 0, 20), 60.0)
			await _bekle(10)
			await _kare("55_adli_zemin", true)


## Her dönemin paleti: dönemin hazır girdileri ve eşya kütüphanesinde ona uyan her model düğme olarak çıkıyor mu
func _oto_palet() -> void:
	var eski := _palet.donem
	for d: String in Donem.liste():
		_palet.kur(d)
		var yok: Array = []
		var n := 0
		for k: Dictionary in KumKatalog.kayitlar():
			if String(k.get("model", "")).begins_with("esya_") and KumKatalog.donemde(k, d):
				n += 1
				if _palet.dugme(String(k["kimlik"])) == null:
					yok.append(k["kimlik"])
		var h: int = (Donem.oku(d).get("hazir", []) as Array).size()
		for i in h:
			if _palet.dugme("hazir:%d" % i) == null:
				yok.append("hazir:%d" % i)
		_bak(yok.is_empty() and (d != "1815" or n >= 13), "palet_%s esya=%d hazir=%d %s" % [d, n, h, " ".join(yok)])
	_palet.kur("1815")
	_palet._ara.text = "es_fr"
	_palet._suz()
	await _bekle(2)
	await _palet.bekle()
	await _kare("53_palet_1815", true)
	_palet._ara.text = ""
	_palet.kur(eski)


func _oto_kareler() -> void:
	if _arg("kare") == "" or DisplayServer.get_name() == "headless":
		return
	_zemin_bekle = 0.01
	await _bekle(4)
	_bak_kamera(Vector3(0, 0, 0), 95.0)
	cam.aci = deg_to_rad(25.0)
	cam.guncelle_konum()
	await _kare("50_tepeli_araclar", true)
	cam.goz_bak(Vector3(-8, 0, -38), Vector3(-10, 4.0, -60))
	await _kare("51_sur_merdiven")
	cam.goz_kapat()
	# Ocakta pişen kazan: aşçının gözünden, içi ve altındaki alev
	var kz := KumKatalog.kur(kum, "ates", {"tur": "kazan"})
	kz.position = Vector3(-14, kum.zemin_y(-14, 14), 14)
	await _bekle(20)
	cam.goz_ac(kz.position + Vector3(0.9, 1.68, 1.3), false)
	cam.global_position = kz.position + Vector3(0.9, 1.68, 1.3)
	cam.look_at(kz.position + Vector3(0, 0.75, 0), Vector3.UP)
	await _kare("54_kazan")
	cam.goz_kapat()
	kz.free()


func _kareler() -> void:
	if _arg("kare") == "" or DisplayServer.get_name() == "headless":
		return
	secili = {}
	_sag_yenile()
	# Editör görünüşü (arayüzlü, kapak adayı)
	_bak_kamera(Vector3(-4, 0, -8), 34.0)
	cam.aci = deg_to_rad(18.0)
	cam.guncelle_konum()
	await _kare("02_editor_arayuzlu", true)
	_bak_kamera(Vector3(0, 0, -2), 46.0)
	cam.aci = deg_to_rad(20.0)
	cam.guncelle_konum()
	await _kare("10_tepeden")
	cam.goz_bak(Vector3(-2, 0, 30), Vector3(-2, 1.5, -10))
	await _kare("11_goz_hizasi")
	cam.goz_kapat()
	cam.goz_bak(Vector3(8, 0, 22), Vector3(-25, 2.0, -18))
	await _kare("12_goz_hizasi_2")
	cam.goz_kapat()
	# Her varlık yakından (0,5–3 m), göz hizasına yakın ve zemin teması görünür
	for v: Dictionary in belge.varliklar:
		var n := kum.varlik_dugum(String(v["kimlik"]))
		var ab: AABB = n.global_transform * (n.get_meta("kum_aabb") as AABB)
		var c := ab.get_center()
		var yari := maxf(ab.size.x, ab.size.z) * 0.5
		var uz := clampf(yari + 1.2, 1.2, 3.0) + yari
		var yon := Vector3(0.55, 0, 1.0).normalized()
		var goz := Vector3(c.x, 0, c.z) + yon * uz
		goz.y = clampf(ab.size.y * 0.45, 0.6, 1.7)
		cam.goz_ac(goz, false)
		cam.global_position = goz
		cam.look_at(Vector3(c.x, minf(ab.size.y * 0.3, 1.2), c.z), Vector3.UP)
		await _kare("2%s_yakin_%s" % [v["kimlik"].substr(3), v["kayit"]])
		cam.goz_kapat()
		# Tam çerçeve: bütün varlık, göz hizasından (en çok 1,7 m)
		var r := maxf(ab.size.length() * 0.5, 0.6)
		var goz2 := Vector3(c.x, 0, c.z) + yon * (r / tan(deg_to_rad(cam.fov * 0.5)) * 1.1)
		goz2.y = minf(1.7, maxf(ab.size.y * 0.5, 0.8))
		cam.goz_ac(goz2, false)
		cam.global_position = goz2
		cam.look_at(Vector3(c.x, ab.size.y * 0.45, c.z), Vector3.UP)
		await _kare("2%s_tam_%s" % [v["kimlik"].substr(3), v["kayit"]])
		cam.goz_kapat()
	# Noktalar ve tetik
	_bak_kamera(Vector3(0, 0, 34), 13.0)
	cam.aci = deg_to_rad(25.0)
	cam.guncelle_konum()
	await _kare("30_noktalar_tetik")
	cam.goz_bak(Vector3(2, 0, 44), Vector3(0, 1.0, 32))
	await _kare("31_noktalar_tetik_goz")
	cam.goz_kapat()


func _kare(ad: String, arayuzlu := false) -> void:
	var dir := _arg("kare")
	if dir == "" or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	_ui.visible = arayuzlu
	# Look ertelenmiş uygulanır: en az iki kare bekle
	for i in 3:
		await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))
	_ui.visible = true
