extends Node
## GÖREVE GÖTÜREN TARİF: oyuncudan hedefe yol ağı (yol_agi.gd) üstünden en kısa yol. Mini haritada ve büyük haritada ince altın
## iz; dünyada yalnız yaklaşılan dönemeçte küçük bir işaret (kırda ucu bezli kazık, sokakta üst üste konmuş üç yassı taş);
## dönemeç görüşün dışındaysa ekranın kenarında küçük yön. Oyuncu yoldan saparsa yol yeniden hesaplanır (iş parçacığında).
## ARAYÜZ:
##   var t = preload("res://scripts/acikdunya/yol_tarifi.gd").new(); bolum.add_child(t); t.baslat(hud)
##   hedef_ver(Vector3 | Node3D | Callable, varis_m := 6.0) · hedef_isaretten() (hud.marker'ın hedefini izler) · dur()
##   kip = "yaya" | "at" | "kayik" | "yaya_kayik" (yaya, karadan yol yoksa kendiliğinden kayıkçıyı katar) · taraf("osmanli" | "bizans" | "fetih" | "hepsi") · kapi(ad, acik)
##   yol_ekle(PackedVector3Array sahne noktaları, en) → bölümün kendi kurduğu sokak (yalnız v2 şehrinde)
##   alan_kapat(ad, Rect2 dünya) / alan_ac(ad) · kalan_m() · kalan_sn() · yol_var() · siradaki() → {p, aci, uzak} | {}
##   ag() → bu tarifin kapı ve alan kararlarını taşıyan yol_agi (yalnız okunur; ilk yoldan önce null)
##   sinyaller: yol_hazir(boy_m, sure_sn) · saptin · dondun(aci) · vardi · kapi_kapali(ad) · yol_yok
## Oyuncu ve hedef durunca yalnız 0,15 sn'de bir konum bakılır; çizim yenilenmez.

signal yol_hazir(boy: float, sure: float)
signal saptin
signal dondun(aci: float)
signal vardi
signal kapi_kapali(ad: String)
signal yol_yok

const KAYNAK := preload("res://scripts/acikdunya/yol_kaynak.gd")
const AG := preload("res://scripts/acikdunya/yol_agi.gd")
const KIR := preload("res://scripts/level/kir_esya.gd")

const GOLD := Color("ffd24a")
const INK := Color(0.16, 0.12, 0.09, 0.75)
const ADIM := 0.15               # sn: konum denetimi
const SAPMA_SOKAK := 12.0        # m: bu kadar uzaklaşınca (0,6 sn) yol yeniden aranır
const SAPMA_KIR := 24.0
const ISARET_UZAK := 38.0        # m: dönemecin işareti bu yakınlıkta belirir
const IZ_EN := 3.2               # mini haritadaki izin kalınlığı (piksel)
## Mini haritanın dairesi: iz bir kez çizilir, her karede yalnız döndürülüp kaydırılır; daire dışını gölgelendirici keser
const IZ_KIRP := "shader_type canvas_item;
uniform vec2 merkez;
uniform float r = 100.0;
varying vec2 yer;
void vertex() { yer = VERTEX; }
void fragment() { COLOR.a *= 1.0 - smoothstep(r - 1.5, r, distance(yer, merkez)); }
"

var kip := "yaya":               # ata, kayığa binince değişir: yol yeniden aranır
	set(v):
		if v != kip:
			kip = v
			_kuyruk = true
var kayikci := true              # yürüyerek yol yoksa iskeleden kayıkla tarif et
var isaretler := true:           # dünyadaki dönemeç işaretleri
	set(v):
		isaretler = v
		if not v:
			_isaret_gizle()
var hud: Hud

var _hedef: Variant = null
var _izle := false               # hud.marker'ı izle
var _varis := 6.0
var _ag: RefCounted              # bu tarifin kopyası; iş parçacığında ayarlanır, bittikten sonra yalnız okunur
var _ag_asil: RefCounted         # kopyanın alındığı ortak ağ (yol_kaynak)
var _ag_no := -1                 # kopyaya işlenmiş kararların sırası
var _dunya := ""
var _alan_no := 0                # yolun hesaplandığı dünyanın düğümü
var _taraf := "hepsi"
var _kapilar := {}               # bölümün kararları: ad → açık mı
var _alanlar := {}               # ad → Rect2
var _karar_no := 0
var _is := -1
var _kutu: Array = []            # [yol, ağ, asıl ağ, karar sırası]; dur() boş dizi koyarak süren hesabı geçersiz kılar
var _kuyruk := false             # hesap bitince yeniden hesapla

var _yol := PackedVector2Array()
var _tur := PackedByteArray()
var _s := PackedFloat32Array()
var _sure := 0.0
var _tam := true
var _don: Array = []
var _ciz := PackedVector2Array() # haritadaki yumuşatılmış iz
var _cs := PackedFloat32Array()  # _ciz noktalarının ASIL yoldaki yeri (m): _yer ile aynı ölçü
var _yer := 0.0                  # yol üstünde kaçıncı metrede
var _son := Vector2.INF          # son denetlenen konum
var _hedef_son := Vector2.INF
var _t := 0.0
var _sap_t := 0.0
var _son_hesap := -99.0
var _varildi := false
var _sira := 0                   # sıradaki dönemeç

var _mini: Control
var _iz: Node2D                  # mini haritadaki iz; noktalar ilk noktaya göre, kuzey yukarı, piksel
var _iz_mat: ShaderMaterial
var _mp := PackedVector2Array()
var _ms := PackedFloat32Array()  # _mp noktalarının yol üstündeki yeri (m)
var _iz_olcek := 0.0
var _iz_yer := -99.0
var _harita: Control
var _yon: Control
var _mini_im := Vector4.INF
var _yon_im := 0.0
var _isaret: Array = []          # [kırdaki kazık, sokaktaki taşlar]; tarifin çocuğu, dünya değişince silinmez
var _isaret_is := -1             # ağları iş parçacığında örülür
var _isaret_kutu: Array = []
var _isaret_i := -1              # işareti duran dönemeç
var _dene_i := -1                # son denenen dönemeç ve denendiği yer (m)
var _dene_yer := 0.0
var _isin: PhysicsRayQueryParameters3D
var _dip: Node3D                 # taşın dip gölgesi: yerin eğimine yatar
var _egim := Vector3.UP          # son bakılan zeminin dikmesi


func baslat(h: Hud) -> void:
	hud = h
	if hud.minimap:
		_mini = Control.new()
		_mini.name = "YolIzi"
		_mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_iz = Node2D.new()
		_iz_mat = ShaderMaterial.new()
		_iz_mat.shader = Shader.new()
		_iz_mat.shader.code = IZ_KIRP
		_iz.material = _iz_mat
		_iz.draw.connect(_ciz_mini)
		_mini.add_child(_iz)
		hud.minimap.add_child(_mini)
		hud.minimap.move_child(_mini, 1)              # dokunun üstünde, okun ve hedefin altında
	_yon = Control.new()
	_yon.name = "YolYonu"
	_yon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_yon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_yon.visible = false
	_yon.draw.connect(_ciz_yon)
	hud.add_child(_yon)
	hud.child_entered_tree.connect(_hud_cocuk)
	_isaret_hazirla()


func hedef_ver(h: Variant, varis_m := 6.0) -> void:
	_izle = false
	_hedef = h
	_varis = varis_m
	_varildi = false
	_hedef_son = Vector2.INF
	_son = Vector2.INF
	_kuyruk = true


## Görev işaretinin (hud.marker) hedefini izler: bölüm hedefi değiştirince yol da değişir
func hedef_isaretten(varis_m := 6.0) -> void:
	hedef_ver(null, varis_m)
	_izle = true


func dur() -> void:
	_izle = false
	_hedef = null
	_kutu = []
	_temizle()


func taraf(ad: String) -> void:
	_taraf = ad
	_karar()


func kapi(ad: String, acik: bool) -> void:
	_kapilar[ad] = acik
	_karar()


func yol_ekle(noktalar: PackedVector3Array, en := 6.0) -> void:
	var alan := MapView.field(get_tree())
	if alan == null or not MapView.v2 or noktalar.size() < 2:
		return
	var pl := PackedVector2Array()
	for q in noktalar:
		pl.append(MapView.to_world(alan, q))
	KAYNAK.yol_ekle(pl, en)
	_kuyruk = true


func alan_kapat(ad: String, r: Rect2) -> void:
	_alanlar[ad] = r
	_karar()


func alan_ac(ad: String) -> void:
	_alanlar.erase(ad)
	_karar()


func ag() -> RefCounted:
	return _ag


func yol_var() -> bool:
	return _yol.size() > 1


func kalan_m() -> float:
	return maxf(0.0, _s[_s.size() - 1] - _yer) if yol_var() else 0.0


func kalan_sn() -> float:
	return _sure * kalan_m() / maxf(_s[_s.size() - 1], 1.0) if yol_var() else 0.0


func siradaki() -> Dictionary:
	if _sira >= _don.size():
		return {}
	return {"p": _don[_sira]["p"], "aci": _don[_sira]["aci"], "uzak": float(_don[_sira]["s"]) - _yer}


## Şu anki yol, dünya (x, z)
func yol() -> PackedVector2Array:
	return _yol


# ---------------------------------------------------------------- izleme

func _karar() -> void:
	_karar_no += 1
	_kuyruk = true


## Dünya ya da hedef (bir an) yok: yol silinir, dönünce yeniden aranır
func _ertele() -> void:
	_kuyruk = true
	if yol_var():
		_temizle()


func _hedef_dunya(alan: Node3D) -> Vector2:
	var h: Variant = hud.marker.target_position() if _izle and hud and hud.marker else ObjectiveMarker._pos_of(_hedef, 0.0)
	return MapView.to_world(alan, h) if h is Vector3 else Vector2.INF


func _process(delta: float) -> void:
	_t += delta
	if _t >= ADIM:
		_denetle(_t)
		_t = 0.0
	if is_instance_valid(hud) and yol_var():
		_yenile()


func _denetle(gecen: float) -> void:
	if _isaret_is >= 0:
		_isaret_al()
	if _isaret_i >= 0 and not _isaret_acik():
		_isaret_gizle()                                  # ayarlardan kapatıldı (oyuncu dursa da kalkar)
	var sonuc: Array = []
	if _is >= 0:
		if not WorkerThreadPool.is_task_completed(_is):
			return
		WorkerThreadPool.wait_for_task_completion(_is)
		_is = -1
		sonuc = _kutu
		_kutu = []
		if not sonuc.is_empty():
			_ag = sonuc[1]
			_ag_asil = sonuc[2]
			_ag_no = sonuc[3]
	if _hedef == null and not _izle:
		return
	var alan := MapView.field(get_tree())
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if alan == null or pl == null:
		_ertele()
		return
	if alan.get_instance_id() != _alan_no:
		_alan_no = alan.get_instance_id()                # yeni dünya: eldeki yol eskisinin koordinatında
		_ertele()
	var q := MapView.to_world(alan, pl.global_position)
	var h := _hedef_dunya(alan)
	if h == Vector2.INF:
		_ertele()
		return
	# Hedef yer değiştirdiyse
	if _hedef_son == Vector2.INF or h.distance_to(_hedef_son) > 8.0:
		if _hedef_son != Vector2.INF and h.distance_to(_hedef_son) > 25.0:
			_varildi = false
		_hedef_son = h
		_kuyruk = true
	if q.distance_to(h) < _varis:
		if not _varildi:
			_varildi = true
			_temizle()
			vardi.emit()
		return
	if _varildi:
		if q.distance_to(h) < _varis + 12.0:
			return
		_varildi = false
		_kuyruk = true
	if not sonuc.is_empty() and not _kuyruk:
		_al(sonuc[0])
	if yol_var() and not _kuyruk:
		if _son != Vector2.INF and q.distance_to(_son) < 0.3 and _sap_t <= 0.0:
			return                                       # oyuncu duruyor: iş yok
		_son = q
		_ilerle(q, gecen)
	if _kuyruk:
		_hesapla(q, h)


func _hesapla(q: Vector2, h: Vector2) -> void:
	var simdi := Time.get_ticks_msec() * 0.001
	if simdi - _son_hesap < 0.8:
		return
	_dunya = KAYNAK.dunya(get_tree())
	var asil := KAYNAK.hazir(_dunya)
	if asil == null:
		KAYNAK.iste(_dunya)
		return
	_kuyruk = false
	_son_hesap = simdi
	_kutu = []
	var kutu := _kutu
	var no := _karar_no
	var yeni := asil != _ag_asil or no != _ag_no
	var ag: RefCounted = asil.call("kopya") if yeni else _ag
	var kararlar := [_taraf, _kapilar.duplicate(), _alanlar.duplicate()]
	var k := kip
	var kay := kayikci
	_is = WorkerThreadPool.add_task(func() -> void:
		if yeni:
			ag.callv("ayarla", kararlar)
		var y: Dictionary = ag.call("yol_bul", q, h, k)
		if kay and k == "yaya" and not y["tam"]:                   # karadan yol yoksa iskeledeki kayıkçıyla
			var y2: Dictionary = ag.call("yol_bul", q, h, "yaya_kayik")
			if y2["tam"] or (y["nokta"] as PackedVector2Array).is_empty():
				y = y2
		kutu.append_array([y, ag, asil, no]), true, "yol_tarifi")


func _al(y: Dictionary) -> void:
	var n: PackedVector2Array = y["nokta"]
	if n.size() < 2:
		_temizle()
		yol_yok.emit()
		return
	var duran: Dictionary = _don[_isaret_i] if _isaret_i >= 0 else {}
	_yol = n
	_tur = y["tur"]
	_s = AG.birikim(n)
	_sure = y["sure"]
	_tam = y["tam"]
	_don = AG.donemecler(n)
	_sira = 0
	_yer = 0.0
	_sap_t = 0.0
	_son = Vector2.INF
	_yumusat()
	_iz_olcek = 0.0
	_mini_im = Vector4.INF
	# Yol yenilendi (sapma, yürüyen hedef) ama dönemeç aynı: işareti yanıp sönmesin
	_isaret_i = -1
	for i in _don.size() if not duran.is_empty() else 0:
		if (_don[i]["p"] as Vector2).distance_to(duran["p"]) < 2.0 and (_don[i]["cikis"] as Vector2).dot(duran["cikis"]) > 0.9:
			_isaret_i = i
	if _isaret_i < 0:
		_isaret_gizle()
	yol_hazir.emit(_s[_s.size() - 1], _sure)
	if not _tam:
		kapi_kapali.emit(str(y["kapali"]))
	if is_instance_valid(_harita):
		_harita.queue_redraw()


## Yol üstündeki yer: son yerin biraz gerisinden 70 m ilerisine kadar en yakın nokta
func _ilerle(q: Vector2, gecen: float) -> void:
	var en := INF
	var yer := _yer
	var tur := 0
	var i := maxi(1, _s.bsearch(maxf(0.0, _yer - 15.0)))
	while i < _yol.size() and _s[i - 1] < _yer + 70.0:
		var c := Geometry2D.get_closest_point_to_segment(q, _yol[i - 1], _yol[i])
		var d := c.distance_to(q)
		if d < en - 0.05:
			en = d
			yer = _s[i - 1] + c.distance_to(_yol[i - 1])
			tur = _tur[i - 1]
		i += 1
	var sinir := SAPMA_KIR if tur in [AG.PATIKA, AG.ORDUGAH, AG.SU, AG.KIZAK, AG.DOGRUDAN] else SAPMA_SOKAK
	if en > sinir:
		_sap_t += gecen
		if _sap_t > 0.6:
			_sap_t = 0.0
			_kuyruk = true
			saptin.emit()
		return
	_sap_t = 0.0
	_yer = yer
	while _sira < _don.size() and float(_don[_sira]["s"]) < _yer - 2.0:
		dondun.emit(float(_don[_sira]["aci"]))
		_sira += 1
	_isaret_bak()


func _temizle() -> void:
	_yol = PackedVector2Array()
	_ciz = PackedVector2Array()
	_don = []
	_sira = 0
	_yer = 0.0
	_mini_im = Vector4.INF
	_isaret_gizle()
	_yon_im = 0.0
	if is_instance_valid(_yon):
		_yon.visible = false
	_mp = PackedVector2Array()
	for c: Variant in [_iz, _harita]:                    # Variant: kapanmış harita silinmiş düğümdür, türlü döngü değişkeni çöker
		if is_instance_valid(c):
			c.queue_redraw()


## Haritadaki iz: köşeler bir kez yuvarlanır (Chaikin), uçlar yerinde. Yuvarlanan çizgi daha kısadır; noktalarının yeri kendi
## boyunda değil asıl yolunkinde tutulur, yoksa iz uzun yolda oyuncunun onlarca metre önünden başlar.
func _yumusat() -> void:
	var son := _yol.size() - 1
	_ciz = PackedVector2Array([_yol[0]])
	_cs = PackedFloat32Array([0.0])
	for i in range(1, son):
		var g := minf(5.0, (_s[i] - _s[i - 1]) * 0.45)
		var c := minf(5.0, (_s[i + 1] - _s[i]) * 0.45)
		var a := _yol[i].move_toward(_yol[i - 1], g)
		var b := _yol[i].move_toward(_yol[i + 1], c)
		_ciz.append_array([a, (a + b + _yol[i] * 2.0) * 0.25, b])
		_cs.append_array([_s[i] - g, _s[i], _s[i] + c])
	_ciz.append(_yol[son])
	_cs.append(_s[son])


# ---------------------------------------------------------------- haritalar

## Mini harita: oyuncu ya da kamera kıpırdayınca yalnız dönüşüm değişir; geride kalan parça 1,5 m'de bir silinir
func _yenile() -> void:
	if is_instance_valid(_iz) and hud.minimap.visible:
		var m := hud.minimap
		if m.size.x * 0.5 / MiniMap.RANGE_M != _iz_olcek:
			_iz_hazirla(m.size.x * 0.5 / MiniMap.RANGE_M)
		var im := Vector4(m._pos.x, m._pos.y, m._heading, _iz_olcek)
		if im != _mini_im:
			_mini_im = im
			var c := _harita_ekseni(m._pos - _ciz[0]) * _iz_olcek
			_iz.transform = Transform2D(-m._heading, m.size * 0.5 - c.rotated(-m._heading))
			_iz_mat.set_shader_parameter("merkez", c)
			if absf(_yer - _iz_yer) > 1.5:
				_iz.queue_redraw()
	if is_instance_valid(_harita):
		_harita.queue_redraw()                    # büyük harita açıkken oyun duraklı; yalnız o zaman
	_yon_bak()


## Dünya farkı → mini haritanın ekseni (sağ, aşağı); MiniMap._to_screen'in dönmemiş hâli
static func _harita_ekseni(f: Vector2) -> Vector2:
	return f if MapView.v2 else Vector2(-f.y, f.x)


func _iz_hazirla(olcek: float) -> void:
	_iz_olcek = olcek
	_iz_yer = -99.0
	_iz_mat.set_shader_parameter("r", MiniMap.RANGE_M * olcek - 9.0)
	_mp = PackedVector2Array()
	_ms = PackedFloat32Array()
	for i in _ciz.size():
		var q := _harita_ekseni(_ciz[i] - _ciz[0]) * olcek
		if _mp.is_empty() or q.distance_to(_mp[_mp.size() - 1]) > 0.8:
			_mp.append(q)
			_ms.append(_cs[i])
	_iz.queue_redraw()


func _ciz_mini() -> void:
	_iz_yer = _yer
	if _mp.size() < 2 or _ciz.size() < 2:
		return
	var i := maxi(1, _ms.bsearch(_yer + 0.01))
	var j := mini(_mp.size(), _ms.bsearch(_yer + MiniMap.RANGE_M * 4.0) + 1)
	if i >= j:
		return
	var pl := PackedVector2Array([_harita_ekseni(AG.boyda(_ciz, _cs, _yer) - _ciz[0]) * _iz_olcek])
	pl.append_array(_mp.slice(i, j))
	_iz.draw_polyline(pl, INK, IZ_EN + 2.4, true)
	_iz.draw_polyline(pl, GOLD, IZ_EN, true)


static func _serit(c: Control, pl: PackedVector2Array, kay: Vector2, w: float) -> void:
	if pl.size() < 2:
		return
	var o := PackedVector2Array()
	for q in pl:
		if o.is_empty() or o[o.size() - 1].distance_to(q + kay) > 0.6:
			o.append(q + kay)
	if o.size() < 2:
		return
	c.draw_polyline(o, INK, w + 2.4, true)
	c.draw_polyline(o, GOLD, w, true)


## M ile açılan büyük harita hud'a çocuk olarak girer: izin katmanı onun görüntüsüne eklenir
func _hud_cocuk(n: Node) -> void:
	if not n is WorldMap:
		return
	await n.ready
	if not is_instance_valid(n) or not is_instance_valid((n as WorldMap)._view):
		return
	_harita = Control.new()
	_harita.name = "YolIzi"
	_harita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_harita.process_mode = Node.PROCESS_MODE_ALWAYS
	_harita.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_harita.draw.connect(_ciz_harita.bind(n))
	(n as WorldMap)._view.draw.connect(_harita.queue_redraw)
	(n as WorldMap)._view.add_child(_harita)


func _ciz_harita(w: WorldMap) -> void:
	if _ciz.size() < 2 or not is_instance_valid(w):
		return
	var pl := PackedVector2Array([w._to_view(MapView.world_pixel(AG.boyda(_ciz, _cs, _yer)))])
	for i in range(maxi(1, _cs.bsearch(_yer)), _ciz.size()):
		var q := w._to_view(MapView.world_pixel(_ciz[i]))
		if q.distance_to(pl[pl.size() - 1]) > 1.5 or i == _ciz.size() - 1:
			pl.append(q)
	_serit(_harita, pl, Vector2.ZERO, 3.0)


# ---------------------------------------------------------------- ekran kenarında yön

func _yon_bak() -> void:
	var kam := get_viewport().get_camera_3d()
	var ac := 0.0
	if kam and _sira < _don.size() and GameState.settings.get("markers", true) and hud.map_free() and not hud.cinematic and not hud.is_faded():
		var uz := float(_don[_sira]["s"]) - _yer
		var alan := MapView.field(get_tree())
		if alan and uz < 30.0:
			var p: Vector2 = _don[_sira]["p"] + (_don[_sira]["cikis"] as Vector2) * 8.0
			var g := alan.to_global(Vector3(p.x, alan.to_local(kam.global_position).y, p.y))
			var y := kam.global_transform.affine_inverse() * g
			ac = atan2(y.x, -y.z)
			var yari := atan(tan(deg_to_rad(kam.fov) * 0.5) * _yon.get_viewport_rect().size.aspect()) if kam.keep_aspect == Camera3D.KEEP_HEIGHT else deg_to_rad(kam.fov) * 0.5
			if absf(ac) < yari * 0.92:
				ac = 0.0
	var im := signf(ac)
	if im != _yon_im:
		_yon_im = im
		_yon.visible = im != 0.0
		_yon.queue_redraw()


## İki ince kıvrım (» «): hedefin altın okundan ayrı, daha küçük
func _ciz_yon() -> void:
	var b := _yon.size
	var x := b.x - 104.0 if _yon_im > 0.0 else 104.0
	for k in 2:
		var o := Vector2(x + _yon_im * k * 13.0, b.y * 0.44)
		var pl := PackedVector2Array([o + Vector2(-_yon_im * 6.0, -13.0), o + Vector2(_yon_im * 6.0, 0), o + Vector2(-_yon_im * 6.0, 13.0)])
		_yon.draw_polyline(pl, INK, 7.0, true)
		_yon.draw_polyline(pl, GOLD, 3.4, true)


# ---------------------------------------------------------------- dünyadaki işaret

func _isaret_gizle() -> void:
	_isaret_i = -1
	_dene_i = -1
	for n: Node3D in _isaret:
		n.visible = false


func _isaret_acik() -> bool:
	return isaretler and GameState.settings.get("markers", true)


func _isaret_bak() -> void:
	if not _isaret_acik() or _isaret.is_empty():
		return
	if _isaret_i >= 0:
		# Geçilen dönemecin işareti biraz arkada kalınca kalkar; sıradaki dönemeç yakınsa daha erken
		var ara := 14.0
		if _isaret_i + 1 < _don.size():
			ara = minf(ara, (float(_don[_isaret_i + 1]["s"]) - float(_don[_isaret_i]["s"])) * 0.3)
		if _isaret_i >= _sira or _yer - float(_don[_isaret_i]["s"]) < ara:
			return
		_isaret_gizle()
	if _sira >= _don.size():
		return
	var uz := float(_don[_sira]["s"]) - _yer
	# Yer bulunmadıysa (zemin daha yüklenmemiş, önü kapalı) 6 m'de bir yeniden bakılır
	if uz > ISARET_UZAK or uz < 4.0 or (_dene_i == _sira and absf(_yer - _dene_yer) < 6.0):
		return
	_dene_i = _sira
	_dene_yer = _yer
	if _isaret_koy(_don[_sira]):
		_isaret_i = _sira


## Dönemecin dış köşesine, yere oturur; zemin bulunmazsa (dam, su, çok dik) konmaz, false döner
func _isaret_koy(d: Dictionary) -> bool:
	var alan := MapView.field(get_tree())
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if alan == null or pl == null:
		return false
	var i: int = d["i"]
	var tur := _tur[mini(i, _tur.size() - 1)]
	if tur in [AG.SU, AG.ISKELE, AG.KOPRU, AG.DOGRUDAN]:          # DOGRUDAN: tezgâh dolanan ilk/son metreler dönemeç değil
		return false
	var sokakta := tur in [AG.MESE, AG.YOL, AG.SOKAK, AG.BASAMAK, AG.KAPI]
	var n: Node3D = _isaret[1 if sokakta else 0]
	var p: Vector2 = d["p"]
	var gir := (p - _yol[i - 1]).normalized()
	var dis := (gir - (d["cikis"] as Vector2)).normalized()
	if dis.length() < 0.5:
		dis = gir
	var uzay := pl.get_world_3d().direct_space_state
	_isin = PhysicsRayQueryParameters3D.new()
	_isin.exclude = [(pl as CollisionObject3D).get_rid()] if pl is CollisionObject3D else []
	# Yokuşta dönemeç oyuncudan metrelerce yukarıda ya da aşağıdadır: zemin yol boyunca 4 m'de bir izlenerek oraya varılır
	var orta := pl.global_position
	var s := _yer
	while s < float(d["s"]):
		s = minf(s + 4.0, d["s"])
		var q := AG.boyda(_yol, _s, s)
		var y := orta.y
		orta = alan.to_global(Vector3(q.x, 0, q.y))
		orta.y = y
		var z: Variant = _zemin(uzay, orta)
		if z != null:
			orta.y = (z as Vector3).y
	var g0: Variant = _zemin(uzay, orta)
	if g0 == null:
		return false
	var yon3 := (alan.global_transform.basis * Vector3(dis.x, 0, dis.y)).normalized()
	for m: float in ([1.7, 1.2, 2.4] if sokakta else [2.2, 1.4, 3.2]):
		# Yanındaki duvar: işaret duvarın 0,35 m önünde kalır
		var u := m
		_isin.from = (g0 as Vector3) + Vector3(0, 0.7, 0)
		_isin.to = _isin.from + yon3 * (m + 0.5)
		var v := uzay.intersect_ray(_isin)
		if not v.is_empty():
			u = _isin.from.distance_to(v["position"]) - 0.4
		if u < 0.7:
			continue
		var g: Variant = _zemin(uzay, (g0 as Vector3) + yon3 * u)
		if g == null or absf((g as Vector3).y - (g0 as Vector3).y) > 0.8:
			continue
		var cik := alan.global_transform.basis * Vector3((d["cikis"] as Vector2).x, 0, (d["cikis"] as Vector2).y)
		n.global_position = g
		n.global_rotation = Vector3(0, atan2(cik.x, cik.z), 0)
		_dip.global_basis = Basis(Quaternion(Vector3.UP, _egim))
		n.visible = true
		return true
	return false


## Yerin noktası: verilen hizanın 2,6 m üstünden 9 m altına; çok dikse ya da biri duruyorsa null
func _zemin(uzay: PhysicsDirectSpaceState3D, p: Vector3) -> Variant:
	_isin.from = p + Vector3(0, 2.6, 0)
	_isin.to = p - Vector3(0, 9.0, 0)
	var v := uzay.intersect_ray(_isin)
	if v.is_empty() or (v["normal"] as Vector3).y < 0.75 or v["collider"] is CharacterBody3D:
		return null
	_egim = v["normal"]
	return v["position"]


## İki işaretin ağı iş parçacığında örülür (ana parçacıkta tek karede 26 ms tutuyordu); bitince yalnız sahneye eklenir.
## Ortak malzemeler burada, ana parçacıkta kurulur: iş parçacığı onları yalnız okur.
func _isaret_hazirla() -> void:
	KIR.Mutfak.bez_mat(true)
	KIR.Mutfak.damar_mat()
	var tas_mat := Nature.rock_material().duplicate() as StandardMaterial3D
	tas_mat.uv1_scale = Vector3.ONE * 4.5                                             # el kadar taş: tane sık
	tas_mat.albedo_color = Color(0.8, 0.78, 0.75)
	var kutu := _isaret_kutu
	_isaret_is = WorkerThreadPool.add_task(func() -> void: kutu.append_array(isaret_kur(tas_mat)), false, "yol_isareti")


func _isaret_al() -> void:
	if _isaret_is < 0 or not WorkerThreadPool.is_task_completed(_isaret_is):
		return
	WorkerThreadPool.wait_for_task_completion(_isaret_is)
	_isaret_is = -1
	for n: Node3D in _isaret_kutu:
		n.visible = false
		add_child(n)
	if _isaret_kutu.size() == 2:
		_dip = Node3D.new()
		(_isaret_kutu[1] as Node3D).add_child(_dip)
		KIR.dip_golgesi(_dip, [[Vector3(0, 0.014, 0), 1.25, 1.35, 0.0]])
		_isaret = _isaret_kutu.duplicate()
	_isaret_kutu.clear()


## [kırdaki kazık, sokaktaki taşlar]: bir kez kurulur, sonra yalnız taşınır. Önleri (yerel +Z) gidilecek yön; çarpışmaları yok.
static func isaret_kur(tas_mat: Material) -> Array:
	var kok := Node3D.new()
	var kir := KIR.bezli_kazik(kok, Vector3.ZERO)
	for c: Node in kir.get_children():
		if c is Node3D:
			(c as Node3D).rotation.y -= atan2(0.8, 0.6)          # uzun ucun uçuştuğu yön +Z
	kir.scale = Vector3.ONE * 0.78
	kok.remove_child(kir)
	kok.free()
	var tas := Node3D.new()
	tas.name = "Yon_Tasi"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n0 := [0]
	KIR.kaya(st, n0, Vector3(0, 0.02, 0), Vector3(0.4, 0.2, 0.44), 1453)             # alttaki taş yarısına kadar gömülü
	KIR.kaya(st, n0, Vector3(0.02, 0.23, 0.01), Vector3(0.29, 0.1, 0.32), 1454)
	KIR.kaya(st, n0, BEZLI, BEZLI_R, 1456)
	KIR.kaya(st, n0, Vector3(0.01, 0.523, 0.01), Vector3(0.17, 0.08, 0.2), 1457)
	KIR.kaya(st, n0, Vector3(0, 0.628, 0.05), Vector3(0.1, 0.06, 0.25), 1455)        # üstteki uzun taş yönü gösterir
	var kose: PackedVector3Array = st.commit_to_arrays()[Mesh.ARRAY_VERTEX]
	KIR._ag(tas, st, tas_mat, "Tas")
	_tas_bezi(tas, kose.slice(2 * 19 * 29, 3 * 19 * 29))
	for c: Node in kir.find_children("*", "CollisionObject3D", true, false):
		c.free()
	return [kir, tas]


const BEZLI := Vector3(-0.01, 0.368, 0.0)        # bezin sarıldığı üçüncü taş: yeri, yarıçapları
const BEZLI_R := Vector3(0.21, 0.09, 0.24)


## Yığının üçüncü taşına sarılı al bez (yalnız taş, moloz arasında uzaktan seçilmiyordu). kose: o taşın köşeleri (KIR.kaya:
## 19 sıra × 29 sütun); bez taşın kendi yüzünü izler. İki ucu gidilecek yöne, alttaki taşın üstünden sarkar.
static func _tas_bezi(tas: Node3D, kose: PackedVector3Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var al := Color("a83a28")
	var b0 := [0]
	var yama := func(nu: int, nv: int, uv: Vector2, f: Callable) -> void:
		for j in nv + 1:
			for i in nu + 1:
				var u := float(i) / nu
				var v := float(j) / nv
				st.set_color(al.darkened(0.16 + 0.12 * sin(u * uv.x * 26.0 + v * 5.0)))
				st.set_uv(Vector2(u, v) * uv)
				st.add_vertex(f.call(u, v))
		for j in nv:
			for i in nu:
				var q: int = int(b0[0]) + j * (nu + 1) + i
				for k: int in [q, q + 1, q + nu + 1, q + 1, q + nu + 2, q + nu + 1]:
					st.add_index(k)
		b0[0] = int(b0[0]) + (nu + 1) * (nv + 1)
	# taşın yüzünde, k. sütunda, y yüksekliğindeki nokta (dışa pay kadar)
	var yuz := func(k: int, y: float, pay: float) -> Vector3:
		for h in 18:
			var p := kose[h * 29 + k]
			var q := kose[(h + 1) * 29 + k]
			if p.y >= y and q.y <= y:
				var w := p.lerp(q, (p.y - y) / maxf(p.y - q.y, 0.0001))
				var d := Vector3(w.x - BEZLI.x, 0, w.z - BEZLI.z)
				return Vector3(w.x, y, w.z) + d.normalized() * pay
		return BEZLI
	yama.call(28, 6, Vector2(1.6, 0.13), func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var y := BEZLI.y - 0.046 + v * 0.088 + 0.008 * sin(a * 2.0 + 0.6)
		return yuz.call(int(round(u * 28.0)), y, 0.015 + 0.004 * sin(a * 5.0 + v * 9.0)))
	var on: Vector3 = yuz.call(7, BEZLI.y, 0.02)        # önü (+Z): düğümün yeri
	yama.call(10, 6, Vector2(0.12, 0.08), func(u: float, v: float) -> Vector3:
		return on + Vector3(sin(v * PI) * cos(u * TAU) * 0.034, cos(v * PI) * 0.03, sin(v * PI) * sin(u * TAU) * 0.022))
	var iz := [Vector2(0.0, 0.0), Vector2(0.05, 0.012), Vector2(0.072, 0.066), Vector2(0.106, 0.121), Vector2(0.143, 0.15), Vector2(0.225, 0.172)]
	for uc: Array in [[-0.13, 1.0, 0.4], [0.1, 0.78, 2.1]]:                   # yana, boyu, kıvrımı
		yama.call(8, 12, Vector2(0.14, 0.3), func(u: float, v: float) -> Vector3:
			var t := v * float(uc[1]) * (1.0 - 0.09 * absf(sin(u * 7.0 + float(uc[2])))) * (iz.size() - 1)
			var i := mini(int(t), iz.size() - 2)
			var p: Vector2 = (iz[i] as Vector2).lerp(iz[i + 1], t - i)
			var en := lerpf(0.022, 0.05, smoothstep(0.0, 0.45, v))
			return on + Vector3(float(uc[0]) * smoothstep(0.0, 1.0, v) + (u - 0.5) * 2.0 * en, -p.x, p.y + 0.008 + 0.007 * sin(u * 9.0 + v * 4.0 + float(uc[2])) * v))
	KIR._ag(tas, st, KIR.Mutfak.bez_mat(true), "Yon_Bezi")


func _exit_tree() -> void:
	if _is >= 0:
		WorkerThreadPool.wait_for_task_completion(_is)
		_is = -1
	if _isaret_is >= 0:
		WorkerThreadPool.wait_for_task_completion(_isaret_is)
		_isaret_is = -1
	for n: Variant in [_mini, _harita, _yon] + _isaret_kutu:      # işaretler tarifin çocuğu, onunla silinir
		if is_instance_valid(n):
			(n as Node).queue_free()
