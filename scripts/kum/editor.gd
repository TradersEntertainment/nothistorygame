extends Node3D
## KUM HAVUZU D1: mini editör (gizli "yarat" menüsü → Kum Havuzu (deneme)). Player yok; düz ovada (KumOva) varlık koy,
## taşı, döndür, sil; adlı nokta ve tetik hacmi; .kum v1 kaydet/yükle. Sahne her zaman belgeden kurulur (KumSahne):
## her düzenleme belgeyi değiştirir, _esitle() yalnız değişen varlıkları yeniden kurar.
##
## Tuşlar: WASD/oklar kaydır · tekerlek yakınlaş · Q/E döndür · orta tuş sürükle · F odaklan · G göz hizası (Esc geri)
##   sol tık: aracın işi (Seç: seç + sürükle taşı · Koy: koy, Shift ile art arda · Nokta: koy · Tetik: iki köşe/sürükle)
##   R / Shift+R ±15° · Del sil · Ctrl+Z / Ctrl+Y geri al / yinele (en az 50 adım) · F5 kaydet · F9 yükle · Esc geri/çık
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

const NOKTA_ADLARI := {"baslangic": "UI_KUM_ED_NOKTA_BASLANGIC", "konusmaci": "UI_KUM_ED_NOKTA_KONUSMACI",
	"bakis": "UI_KUM_ED_NOKTA_BAKIS", "dogma": "UI_KUM_ED_NOKTA_DOGMA"}
const KATEGORI_ADLARI := {"yapi": "UI_KUM_ED_KAT_YAPI", "bitki": "UI_KUM_ED_KAT_BITKI", "esya": "UI_KUM_ED_KAT_ESYA",
	"canli": "UI_KUM_ED_KAT_CANLI", "savas": "UI_KUM_ED_KAT_SAVAS"}

var belge := KumBelge.new()
var kum: KumSahne
var cam: KumKamera
var yol := VARSAYILAN
var kirli := false
var arac := "sec"                # sec | koy | nokta | tetik
var koy_kayit := ""
var koy_yaw := 0.0
var secili := {}                 # {"tur": "varlik"|"nokta"|"tetik", "id": kimlik ya da ad}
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
var _dosya_etiket: Label
var _durum: Label
var _arac_dugme := {}
var _palet_dugme := {}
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
	KumOva.kur(self)
	cam = KumKamera.new()
	cam.name = "Kamera"
	add_child(cam)
	cam.current = true
	kum = KumSahne.new()
	kum.name = "Kum"
	add_child(kum)
	kum.kur(belge, true)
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
	_arayuz()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _arg("arayuz") == "yok":
		_ui.visible = false
	if GameState.autotest:
		yol = DIZIN + "_oto_%d.kum" % OS.get_process_id()
		_otomatik.call_deferred()
	else:
		_simgeler.call_deferred()
	_durum_yaz(tr("UI_KUM_ED_IPUCU"))


# --- Belge ↔ sahne ---------------------------------------------------------------------------------------------------

func _govde_anahtar(v: Dictionary) -> String:
	return "%s|%d|%s|%s" % [v["kayit"], int(v["tohum"]), KumBelge._f(v["olcek"]), KumBelge._deger_s(v["ayar"])]


## Sahneyi belgeye eşitler: yalnız yeri değişen varlık taşınır, kaydı/ayarı değişen yeniden kurulur, silinen kalkar.
func _esitle() -> void:
	var kap := kum.get_node("Varliklar")
	var varolan := {}
	for c in kap.get_children():
		varolan[String(c.name)] = c
	var sira := 0
	for v: Dictionary in belge.varliklar:
		var k := String(v["kimlik"])
		var n: Node3D = varolan.get(k)
		var satir := KumBelge.varlik_satir(v)
		if n != null and _satir.get(k, "") == satir:
			pass
		elif n != null and _govde.get(k, "") == _govde_anahtar(v):
			KumSahne.varlik_yerlestir(n, v)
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
	_sag_yenile()
	_baslik_yaz()


func _tam_kur() -> void:
	kum.kur(belge, true)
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

func koy(kayit: String, p: Vector3, yaw := 0.0) -> String:
	var tohum := _rng.randi() % 100000
	_kayit_al()
	var k := belge.varlik_ekle(kayit, Vector3(p.x, 0.0, p.z), yaw, 1.0, tohum, KumKatalog.ayar_tam(kayit, {}))
	_esitle()
	return k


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
	_degistir(func() -> void:
		var d := _secili_veri()
		d["yaw"] = KumBelge.yuv_aci(float(d["yaw"]) + derece))


func secili_sil() -> void:
	if secili.is_empty():
		return
	var s := secili.duplicate()
	secili = {}
	_kayit_al()
	match String(s["tur"]):
		"varlik":
			belge.varliklar.erase(belge.varlik(String(s["id"])))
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
	if not _yazi_odakta():
		cam.guncelle(delta)
	_hayalet_guncelle()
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
	for c: Control in [_sol, _sag, _ust, _dosya_panel]:
		if c and c.visible and c.get_global_rect().has_point(p):
			return true
	return _onay != null and _onay.visible


func _unhandled_input(e: InputEvent) -> void:
	if _onay and _onay.visible:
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
	elif _tetik_a != null or arac != "sec":
		_vazgec()
		arac_sec("sec")
	elif not secili.is_empty():
		secili = {}
		_sag_yenile()
	else:
		cik()


func _vazgec() -> void:
	_tetik_a = null
	_tetik_on.visible = false
	_surukle = {}


func _sol_tik(mb: InputEventMouseButton) -> void:
	var p: Variant = cam.zemin_noktasi(mb.position)
	match arac:
		"koy":
			if mb.pressed and p != null and koy_kayit != "":
				var k := koy(koy_kayit, p, koy_yaw)
				if not mb.shift_pressed:
					arac_sec("sec")
					secili = {"tur": "varlik", "id": k}
					_sag_yenile()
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
				secili = _isin_sec(mb.position)
				_sag_yenile()
				var d := _secili_veri()
				if not d.is_empty() and p != null:
					_surukle = {"onceki": belge.metin(), "fark": (d["konum"] as Vector3) - (p as Vector3), "oldu": false}
			else:
				if not _surukle.is_empty() and bool(_surukle["oldu"]):
					_kayit_al(String(_surukle["onceki"]))
					_esitle()
				_surukle = {}


func _tetik_bitir(b: Vector3) -> void:
	var ad := tetik_koy(_yeni_ad.text if _yeni_ad else "", _tetik_a, b)
	_tetik_a = null
	_tetik_on.visible = false
	secili = {"tur": "tetik", "id": ad}
	_sag_yenile()


func _surukle_hareket() -> void:
	var p: Variant = cam.zemin_noktasi(_fare)
	var d := _secili_veri()
	if p == null or d.is_empty():
		return
	var yeni := KumBelge.yuv_v3((p as Vector3) + (_surukle["fark"] as Vector3))
	yeni.y = 0.0 if String(secili["tur"]) != "nokta" else float((d["konum"] as Vector3).y)
	if yeni.is_equal_approx(d["konum"]):
		return
	d["konum"] = yeni
	_surukle["oldu"] = true
	# Sürüklerken yalnız düğüm taşınır (yeniden kurma yok); bırakınca geçmişe tek adım yazılır
	match String(secili["tur"]):
		"varlik":
			var n := kum.varlik_dugum(String(d["kimlik"]))
			if n:
				KumSahne.varlik_yerlestir(n, d)
			_satir[String(d["kimlik"])] = KumBelge.varlik_satir(d)
		"nokta":
			var n := kum.nokta_dugum(String(d["ad"]))
			if n:
				n.position = yeni
		"tetik":
			var n := kum.tetik_dugum(String(d["ad"]))
			if n:
				n.position = yeni
	kirli = true
	_baslik_yaz()


## Işın testi: varlıklar ve noktalar kendi AABB'leriyle; tetik ancak başka bir şey vurulmazsa
func _isin_sec(ekran: Vector2) -> Dictionary:
	var o := cam.project_ray_origin(ekran)
	var d := cam.project_ray_normal(ekran)
	var en := INF
	var out := {}
	for c in kum.get_node("Varliklar").get_children():
		var t := _isin_kutu(c as Node3D, c.get_meta("kum_aabb", AABB()), o, d)
		if t < en:
			en = t
			out = {"tur": "varlik", "id": String(c.name)}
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
	for k: String in _palet_dugme:
		(_palet_dugme[k] as Button).set_pressed_no_signal(a == "koy" and k == koy_kayit)
	for k: String in _arac_dugme:
		(_arac_dugme[k] as Button).set_pressed_no_signal(k == a)
	_sag_yenile()


func palet_sec(kayit: String) -> void:
	arac_sec("koy")
	koy_kayit = kayit
	for k: String in _palet_dugme:
		(_palet_dugme[k] as Button).set_pressed_no_signal(k == kayit)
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
	_hayalet = KumKatalog.kur(_hayalet_kap, kayit, {}, 0)
	if _hayalet == null:
		return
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
	var p: Variant = null if (arac != "koy" or _ui_ustunde(_fare) or cam.goz) else cam.zemin_noktasi(_fare)
	_hayalet.visible = p != null
	if p != null:
		var q := KumBelge.yuv_v3(p)
		_hayalet.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(koy_yaw)), Vector3(q.x, 0.0, q.z))


func _cerceve_guncelle() -> void:
	var n := _secili_dugum()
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
	_tetik_on.position = Vector3(m.x, 1.5, m.z)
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
	for d: Array in [["UI_KUM_ED_KAYDET", func() -> void: kaydet()], ["UI_KUM_ED_YUKLE", func() -> void: _kirliyse_sor(func() -> void: yukle())],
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
	var baslik := Label.new()
	baslik.text = tr("UI_KUM_ED_PALET")
	sol.add_child(baslik)
	var kaydir := ScrollContainer.new()
	kaydir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sol.add_child(kaydir)
	var palet := VBoxContainer.new()
	palet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	palet.custom_minimum_size = Vector2(SOL_EN - 30, 0)
	kaydir.add_child(palet)
	for kat: String in KumKatalog.KATEGORILER:
		var kl := Label.new()
		kl.text = tr(String(KATEGORI_ADLARI[kat]))
		kl.add_theme_color_override("font_color", Color("8fd0a8"))
		palet.add_child(kl)
		for k: Dictionary in KumKatalog.kayitlar():
			if String(k["kategori"]) != kat:
				continue
			var b := Button.new()
			b.text = KumKatalog.ad(k)
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.custom_minimum_size = Vector2(0, 44)
			b.expand_icon = true
			var kim := String(k["kimlik"])
			b.pressed.connect(func() -> void: palet_sec(kim))
			palet.add_child(b)
			_palet_dugme[kim] = b
	# Sağ: seçili
	_sag = PanelContainer.new()
	_sag.add_theme_stylebox_override("panel", stil)
	_sag.anchor_left = 1.0
	_sag.anchor_right = 1.0
	_sag.offset_left = -SAG_EN
	_sag.offset_top = UST_BOY + 4
	_ui.add_child(_sag)
	_sag_kutu = VBoxContainer.new()
	_sag_kutu.custom_minimum_size = Vector2(SAG_EN - 16, 0)
	_sag.add_child(_sag_kutu)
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
	for k: Dictionary in KumKatalog.kayitlar():
		if not is_inside_tree():
			return
		var kim := String(k["kimlik"])
		var tx: Texture2D = await KumKatalog.simge(self, kim)
		if tx and _palet_dugme.has(kim):
			(_palet_dugme[kim] as Button).icon = tx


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
		_etiket(KumKatalog.ad(KumKatalog.kayit(koy_kayit)), true)
		_etiket(tr("UI_KUM_ED_KOY_IPUCU"))
	var d := _secili_veri()
	if d.is_empty():
		if arac == "sec":
			_etiket(tr("UI_KUM_ED_SECIM_YOK"))
		return
	_sag_kutu.add_child(HSeparator.new())
	match String(secili["tur"]):
		"varlik":
			var k := KumKatalog.kayit(String(d["kayit"]))
			_etiket("%s · %s" % [KumKatalog.ad(k), d["kimlik"]], true)
			_etiket("%s %.1f°  ·  %s" % [tr("UI_KUM_ED_YON"), float(d["yaw"]), KumBelge._v3_s(d["konum"])])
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
			for a: String in ay.keys():
				var sec: Array = (ay[a] as Dictionary)["secenek"]
				_etiket(a)
				var ob := OptionButton.new()
				ob.focus_mode = Control.FOCUS_NONE
				var cur: Variant = (d["ayar"] as Dictionary).get(a, (ay[a] as Dictionary)["varsayilan"])
				for i in sec.size():
					ob.add_item(str(sec[i]))
					if str(sec[i]) == str(cur) or (sec[i] is float and cur is float and is_equal_approx(sec[i], cur)):
						ob.select(i)
				ob.item_selected.connect(func(i: int) -> void:
					var yeni := (d["ayar"] as Dictionary).duplicate()
					yeni[a] = sec[i]
					_alan_degis(d, "ayar", KumBelge._ayar_yuv(yeni)))
				_sag_kutu.add_child(ob)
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
	var sil := Button.new()
	sil.text = tr("UI_KUM_ED_SIL")
	sil.focus_mode = Control.FOCUS_NONE
	sil.pressed.connect(secili_sil)
	_sag_kutu.add_child(sil)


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
	_dosya_ad.text = yol.get_file()
	_dosya_panel.visible = true


func _dosya_tamam() -> void:
	var ad := _dosya_ad.text.strip_edges().get_file()
	if ad == "":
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
	var kayitlar := KumKatalog.kayitlar()
	var yerler: Array = []
	for i in kayitlar.size():
		yerler.append(Vector3(-30.0 + float(i % 5) * 15.0, 0.0, -18.0 + float(i / 5) * 16.0))
	# 1. 15 varlık: palet düğmesi + gerçek tıklama (Shift ile art arda; sonuncusu Shift'siz → Seç aracına döner)
	for i in kayitlar.size():
		var kim := String(kayitlar[i]["kimlik"])
		if i == 0 or not (arac == "koy"):
			(_palet_dugme[kim] as Button).pressed.emit()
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
	# Sahne belgeyle aynı mı (geri al sahneyi de geri getirdi mi)
	var taze := KumSahne.new()
	add_child(taze)
	taze.kur(belge, true)
	await _bekle(1)
	_bak(taze.karma() == kum.karma(), "sahne_belgeye_esit")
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
	_bak(oyun.karma() == k1, "oyun_kurulumu_karma")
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
