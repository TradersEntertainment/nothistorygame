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
var isaretler := true            # dünyadaki dönemeç işaretleri
var hud: Hud

var _hedef: Variant = null
var _izle := false               # hud.marker'ı izle
var _varis := 6.0
var _ag: RefCounted
var _dunya := ""
var _taraf := "hepsi"
var _bekleyen: Array = []        # ağa uygulanacak değişiklikler (ağ iş parçacığında okunurken yazılmaz)
var _is := -1
var _kutu: Array = []
var _kuyruk := false             # hesap bitince yeniden hesapla

var _yol := PackedVector2Array()
var _tur := PackedByteArray()
var _s := PackedFloat32Array()
var _sure := 0.0
var _tam := true
var _don: Array = []
var _ciz := PackedVector2Array() # haritadaki yumuşatılmış iz
var _cs := PackedFloat32Array()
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
var _isaret: Array = []          # [kırdaki kazık, sokaktaki taşlar]
var _isaret_i := -1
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
	_temizle()


func taraf(ad: String) -> void:
	_taraf = ad
	_degistir(func(a: RefCounted) -> void: a.call("taraf_ayarla", ad))


func kapi(ad: String, acik: bool) -> void:
	_degistir(func(a: RefCounted) -> void: a.call("kapi_ayarla", ad, acik))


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
	_degistir(func(a: RefCounted) -> void: a.call("alan_kapat", ad, r))


func alan_ac(ad: String) -> void:
	_degistir(func(a: RefCounted) -> void: a.call("alan_ac", ad))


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

func _degistir(f: Callable) -> void:
	_bekleyen.append(f)
	_kuyruk = true


func _hedef_dunya(alan: Node3D) -> Vector2:
	var h: Variant = hud.marker.target_position() if _izle and hud and hud.marker else ObjectiveMarker._pos_of(_hedef, 0.0)
	return MapView.to_world(alan, h) if h is Vector3 else Vector2.INF


func _process(delta: float) -> void:
	_t += delta
	if _t >= ADIM:
		_denetle(_t)
		_t = 0.0
	if hud and yol_var():
		_yenile()


func _denetle(gecen: float) -> void:
	if _is >= 0:
		if not WorkerThreadPool.is_task_completed(_is):
			return
		WorkerThreadPool.wait_for_task_completion(_is)
		_is = -1
		if not _kutu.is_empty() and not _kuyruk:
			_al(_kutu[0])
	if _hedef == null and not _izle:
		return
	var alan := MapView.field(get_tree())
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if alan == null or pl == null:
		if yol_var():
			_temizle()
		return
	var q := MapView.to_world(alan, pl.global_position)
	var h := _hedef_dunya(alan)
	if h == Vector2.INF:
		if yol_var():
			_temizle()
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
	var d := KAYNAK.dunya(get_tree())
	if d != _dunya:
		_dunya = d
		_ag = null
	var yeni := KAYNAK.hazir(d)
	if yeni == null:
		KAYNAK.iste(d)
		return
	if yeni != _ag:
		_ag = yeni
		var ad := _taraf
		_bekleyen.push_front(func(a: RefCounted) -> void: a.call("taraf_ayarla", ad))
	for f: Callable in _bekleyen:
		f.call(_ag)
	_bekleyen.clear()
	_kuyruk = false
	_son_hesap = simdi
	_kutu = []
	var kutu := _kutu
	var ag := _ag
	var k := kip
	var kay := kayikci
	_is = WorkerThreadPool.add_task(func() -> void:
		var y: Dictionary = ag.call("yol_bul", q, h, k)
		if kay and k == "yaya" and not y["tam"]:                   # karadan yol yoksa iskeledeki kayıkçıyla
			var y2: Dictionary = ag.call("yol_bul", q, h, "yaya_kayik")
			if y2["tam"] or (y["nokta"] as PackedVector2Array).is_empty():
				y = y2
		kutu.append(y), true, "yol_tarifi")


func _al(y: Dictionary) -> void:
	var n: PackedVector2Array = y["nokta"]
	if n.size() < 2:
		_temizle()
		yol_yok.emit()
		return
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
	_ciz = _yumusat(n)
	_cs = AG.birikim(_ciz)
	_iz_olcek = 0.0
	_mini_im = Vector4.INF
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
	if _yon:
		_yon.visible = false
	_mp = PackedVector2Array()
	for c: CanvasItem in [_iz, _harita]:
		if is_instance_valid(c):
			c.queue_redraw()


## Köşeleri bir kez yuvarlar (Chaikin); uçlar yerinde
static func _yumusat(n: PackedVector2Array) -> PackedVector2Array:
	if n.size() < 3:
		return n
	var o := PackedVector2Array([n[0]])
	for i in range(1, n.size() - 1):
		var a := n[i].move_toward(n[i - 1], minf(5.0, n[i].distance_to(n[i - 1]) * 0.45))
		var b := n[i].move_toward(n[i + 1], minf(5.0, n[i].distance_to(n[i + 1]) * 0.45))
		o.append(a)
		o.append((a + b + n[i] * 2.0) * 0.25)
		o.append(b)
	o.append(n[n.size() - 1])
	return o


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


## Dünya farkı → mini haritanın ekseni (sağ, aşağı). MiniMap._to_screen yalnız eski dünyanınkini bilir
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
	for n: Node3D in _isaret:
		if is_instance_valid(n):
			n.visible = false


func _isaret_bak() -> void:
	if not isaretler or _sira >= _don.size() or not GameState.settings.get("markers", true):
		return
	var uz := float(_don[_sira]["s"]) - _yer
	if _isaret_i >= 0:
		# Geçilen dönemecin işareti biraz arkada kalınca kalkar
		if _isaret_i < _sira and _yer - float(_don[_isaret_i]["s"]) > 14.0:
			_isaret_gizle()
		if _isaret_i >= 0:
			return
	if uz > ISARET_UZAK or uz < 4.0:
		return
	_isaret_i = _sira
	_isaret_koy(_don[_sira])


## Dönemecin dış köşesine, yere oturur; zemin bulunmazsa (dam, su, çok dik) hiç konmaz
func _isaret_koy(d: Dictionary) -> void:
	var alan := MapView.field(get_tree())
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if alan == null or pl == null:
		return
	var i: int = d["i"]
	var tur := _tur[mini(i, _tur.size() - 1)]
	if tur in [AG.SU, AG.ISKELE, AG.KOPRU, AG.DOGRUDAN]:          # DOGRUDAN: tezgâh dolanan ilk/son metreler dönemeç değil
		return
	var sokakta := tur in [AG.MESE, AG.YOL, AG.SOKAK, AG.BASAMAK, AG.KAPI]
	if _isaret.is_empty():
		_isaret_kur(alan)
	var n: Node3D = _isaret[1 if sokakta else 0]
	var p: Vector2 = d["p"]
	var gir := (p - _yol[i - 1]).normalized()
	var dis := (gir - (d["cikis"] as Vector2)).normalized()
	if dis.length() < 0.5:
		dis = gir
	var uzay := pl.get_world_3d().direct_space_state
	var ty := alan.to_local(pl.global_position).y
	for m: float in ([1.7, 1.2, 2.4] if sokakta else [2.2, 1.4, 3.2]):
		var orta := alan.to_global(Vector3(p.x, ty, p.y))
		var g0: Variant = _zemin(uzay, orta, pl)
		if g0 == null:
			return
		var yon3 := (alan.global_transform.basis * Vector3(dis.x, 0, dis.y)).normalized()
		# Yanındaki duvar: işaret duvarın 0,35 m önünde kalır
		var u := m
		var is_ := PhysicsRayQueryParameters3D.create((g0 as Vector3) + Vector3(0, 0.7, 0), (g0 as Vector3) + Vector3(0, 0.7, 0) + yon3 * (m + 0.5))
		is_.exclude = [(pl as CollisionObject3D).get_rid()] if pl is CollisionObject3D else []
		var v := uzay.intersect_ray(is_)
		if not v.is_empty():
			u = (g0 as Vector3).distance_to(v["position"] - Vector3(0, 0.7, 0)) - 0.4
		if u < 0.7:
			continue
		var g: Variant = _zemin(uzay, (g0 as Vector3) + yon3 * u, pl)
		if g == null or absf((g as Vector3).y - (g0 as Vector3).y) > 0.8:
			continue
		var cik := alan.global_transform.basis * Vector3((d["cikis"] as Vector2).x, 0, (d["cikis"] as Vector2).y)
		n.global_position = g
		n.global_rotation = Vector3(0, atan2(cik.x, cik.z), 0)
		if is_instance_valid(_dip):
			_dip.global_basis = Basis(Quaternion(Vector3.UP, _egim))
		n.visible = true
		return


## Yerin noktası: oyuncunun hizasından aşağı; çok dik ya da oyuncudan 9 m'den çok farklıysa null
func _zemin(uzay: PhysicsDirectSpaceState3D, p: Vector3, pl: Node3D) -> Variant:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 2.6, p.z), Vector3(p.x, p.y - 9.0, p.z))
	if pl is CollisionObject3D:
		q.exclude = [(pl as CollisionObject3D).get_rid()]
	var v := uzay.intersect_ray(q)
	if v.is_empty() or (v["normal"] as Vector3).y < 0.75 or v["collider"] is CharacterBody3D:
		return null
	_egim = v["normal"]
	return v["position"]


## İki işaret bir kez kurulur, sonra yalnız taşınır. Önleri (yerel +Z) gidilecek yön; çarpışmaları yok.
func _isaret_kur(alan: Node3D) -> void:
	var kir := KIR.bezli_kazik(alan, Vector3.ZERO)
	for c: Node in kir.get_children():
		if c is Node3D:
			(c as Node3D).rotation.y -= atan2(0.8, 0.6)          # uzun ucun uçuştuğu yön +Z
	kir.scale = Vector3.ONE * 0.78
	var tas := Node3D.new()
	tas.name = "Yon_Tasi"
	alan.add_child(tas)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n0 := [0]
	KIR.kaya(st, n0, Vector3(0, 0.02, 0), Vector3(0.4, 0.2, 0.44), 1453)             # alttaki taş yarısına kadar gömülü
	KIR.kaya(st, n0, Vector3(0.02, 0.23, 0.01), Vector3(0.29, 0.1, 0.32), 1454)
	KIR.kaya(st, n0, BEZLI, BEZLI_R, 1456)
	KIR.kaya(st, n0, Vector3(0.01, 0.523, 0.01), Vector3(0.17, 0.08, 0.2), 1457)
	KIR.kaya(st, n0, Vector3(0, 0.628, 0.05), Vector3(0.1, 0.06, 0.25), 1455)        # üstteki uzun taş yönü gösterir
	var tm := Nature.rock_material().duplicate() as StandardMaterial3D
	tm.uv1_scale = Vector3.ONE * 4.5                                                  # el kadar taş: tane sık
	tm.albedo_color = Color(0.8, 0.78, 0.75)
	var kose: PackedVector3Array = st.commit_to_arrays()[Mesh.ARRAY_VERTEX]
	KIR._ag(tas, st, tm, "Tas")
	_tas_bezi(tas, kose.slice(2 * 19 * 29, 3 * 19 * 29))
	_dip = Node3D.new()
	tas.add_child(_dip)
	KIR.dip_golgesi(_dip, [[Vector3(0, 0.014, 0), 1.25, 1.35, 0.0]])
	_isaret = [kir, tas]
	for n: Node3D in _isaret:
		n.visible = false
		for c: Node in n.find_children("*", "CollisionObject3D", true, false):
			c.queue_free()


const BEZLI := Vector3(-0.01, 0.368, 0.0)        # bezin sarıldığı üçüncü taş: yeri, yarıçapları
const BEZLI_R := Vector3(0.21, 0.09, 0.24)


## Yığının üçüncü taşına sarılı al bez (yalnız taş, moloz arasında uzaktan seçilmiyordu). kose: o taşın köşeleri (KIR.kaya:
## 19 sıra × 29 sütun); bez taşın kendi yüzünü izler. İki ucu gidilecek yöne, alttaki taşın üstünden sarkar.
func _tas_bezi(tas: Node3D, kose: PackedVector3Array) -> void:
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
	for n: Variant in [_mini, _harita, _yon] + _isaret:
		if is_instance_valid(n):
			(n as Node).queue_free()
