extends Node
## KENDİNİ KORUMA (oyuncunun altında bir tane; Player._ready kurar). Oyuncuya nişan alan görünen nişancıya (Nisanci) karşı:
##   · Kalkan: elde kalkan varken "dive" tuşu (Ctrl / C, kolda LT) basılı tutulunca kalkan kalkar ve atıcıya döner. Ok kalkanda
##     saplı kalır, ses ve sarsıntı verir. Kalkan yukarıdayken yavaş yürünür. Yalnız baktığın yanı örter: arkandan gelen ok geçer.
##   · Yana atılma: nişan ve okun uçuşu süresince Player.dive_ready açılır (Boşluk + A/D). Dosta nişan alınırken açılmaz.
## Kalkan iki yoldan elde olur: dövüşten sonra kılıçla birlikte elde kalan (Player.keep_drawn_blade) ya da bölümün verdiği:
##   player.kalkan.ver("osm")      # hasır kalkan sırtta; tuşa basınca sol kola gelir ("biz": Bizans kalkanı)
##   player.kalkan.al()            # geri alınır
## "kalkan_yukari" metasını (Nisanci okur) yalnız burası yazar. Düelloda kalkanı Duel yönetir (sağ tık); meta ondan yazılır.

const YAVAS := 0.6                # kalkan yukarıdayken yürüme hızı çarpanı (koşulmaz)
const KALKIS := 7.5               # kalkışın hızı (1/sn): ≈0,16 sn'de korur
const EN_COK_OK := 6
const ORTU := 75.0                # bakış yönünün iki yanında örtülen açı (derece)
const TEPE := 55.0                # bundan dik gelen her yönden tutulur (surun dibi)
## Bu bölümlerde aynı tuş kendi çömelmesidir: dövüşten kalan kalkan yalnız üstüne nişan alınırken kalkar
const COMELEN := ["chapter31o", "chapter38o", "chapter39o"]

## Kalkan bir oku ya da taşı tuttu
signal tuttu(tur: String)

var oyuncu: Player
var yukari := false               # kalkan koruyacak kadar kalkmış
var tehdit := false               # biri oyuncuya nişan alıyor ya da oku havada
var tutulan := 0

var _verilen: Node3D              # bölümün verdiği kalkan (kameranın altında; indiğinde görünmez: sırtta)
var _k := 0.0                     # 0 inik .. 1 kalkık
var _sars := Vector3.ZERO         # darbenin geri itmesi (yerel konum)
var _sars_v := Vector3.ZERO
var _agir := 0.0                  # taş yedi: bir süre kaldırılamaz
var _yon := Vector2(0.0, 0.12)    # tehdidin yönü (sağ, yukarı; radyan, kameraya göre), yumuşatılmış
var _bagli := {}                  # Nisanci kimliği -> true
var _ucan: Array = []             # havadaki oklar: {"yer": Vector3 (atanın yeri), "t": kalan sn}
var _tutan := 0                   # "kalkan" sonucunu veren nişancı (ardından gelen dustu saplama yerini söyler)
var _dalis := false
var _dovus: Node
## İlk nişanlarda ne yapılacağı yazılır; oyuncu bir kez yapınca (ya da üç kez görünce) o yazı bir daha çıkmaz
static var _gorus := {"atil": 0, "kalkan": 0}
var _yazi: Label
var _yazi_ad := ""
var _tehdit_tas := false


func _init(p: Player = null) -> void:
	oyuncu = p


func _exit_tree() -> void:
	_dalis_ac(false)


# ------------------------------------------------------------------ kalkanın kendisi

func ver(tur := "osm") -> void:
	al()
	if oyuncu == null or oyuncu.camera == null:
		return
	var pv := Node3D.new()
	pv.name = "SirtKalkani"
	oyuncu.camera.add_child(pv)
	# Modeli ve onu tutan kolu düellonunkiyle aynı yer kurar (Duel._model_kalkan): iki ayrı kalkan görünüşü olmasın
	var d := Duel.new()
	d.player = oyuncu
	d.blade = "spathion" if tur == "biz" else "kilij"
	var sh := Blades.shield(pv, Color("7a2a24") if tur == "biz" else Color("2f5a4a"))
	sh.rotation_degrees = Vector3(0, 180, 0)
	Props.strip_outlines(pv)
	pv.scale = Vector3.ONE * Duel.KALKAN_OLCEK
	d.shield_pivot = pv
	d._model_kalkan(sh)
	d.free()
	pv.visible = false
	_verilen = pv


func al() -> void:
	if is_instance_valid(_verilen):
		_verilen.queue_free()
	_verilen = null


func var_mi() -> bool:
	return _elde() != null


## Kaldırılacak kalkan: dövüşten elde kalan, yoksa sırttaki
func _elde() -> Node3D:
	var k = oyuncu._kept.get("shield")
	if k != null and is_instance_valid(k):
		return k
	return _verilen if is_instance_valid(_verilen) else null


## Yürüme hızı çarpanı (Player okur). Kalkanın altında koşulmaz.
func hiz() -> float:
	if _k < 0.25 or _dovus != null:
		return 1.0
	return YAVAS * (Player.WALK / Player.RUN if Input.is_action_pressed("sprint") else 1.0)


## Sol kol ve tuş boşta mı
func _olur() -> bool:
	var p := oyuncu
	return not p.frozen and not p.is_down and not p.pinned and not p.floating and not p.combat and p.ladder == null \
		and not p.diving() and p.free_hold == Vector3.INF and p._both_r == Vector3.INF and not p._grab \
		and not (is_instance_valid(p._prop_item) and p._prop_item.is_inside_tree() and (p._sag_kip == "" or p._sol_esya_tutar())) \
		and not (p.traversal != null and p.traversal.state != "") and not (p.powers != null and p.powers.flying)


func _tus_baskasinin() -> bool:
	if tehdit or is_instance_valid(_verilen):
		return false
	var s := get_tree().current_scene
	return s != null and COMELEN.has(s.scene_file_path.get_file().get_basename())


# ------------------------------------------------------------------ döngü

func _process(delta: float) -> void:
	if oyuncu == null or oyuncu.camera == null:
		return
	_dovus = get_tree().get_first_node_in_group("active_duel")
	_nisancilar(delta)
	_agir = maxf(0.0, _agir - delta)
	var pv := _elde() if _dovus == null else null
	var istek: bool = pv != null and _agir <= 0.0 and Input.is_action_pressed("dive") and _olur() and not _tus_baskasinin()
	if istek and _k == 0.0:
		oyuncu._cam_yield_hand()      # makine cebe: sol el kalkanın
		Audio.sfx("cloth", -14.0, 0.8)
	_k = move_toward(_k, 1.0 if istek else 0.0, delta * KALKIS)
	yukari = istek and _k > 0.6
	if pv != null:
		_poz(pv, delta)
	if is_instance_valid(_verilen) and (_dovus != null or pv != _verilen):
		_verilen.visible = false
	var ortulu := yukari
	if _dovus != null:
		ortulu = bool(_dovus.get("blocking"))
	elif yukari and not _ucan.is_empty():
		ortulu = _kapsar(_ucan[0]["yer"])
	if bool(oyuncu.get_meta("kalkan_yukari", false)) != ortulu:
		oyuncu.set_meta("kalkan_yukari", ortulu)
	_ipucu(delta)


## Kalkanın yeri: inikken dövüş sonrası tutuş (Player.keep_drawn_blade) ya da kadrajın altı (sırttan geliyor); kalkıkken
## atıcının yönünde, üst kenarı göz hizasında (üstünden bakılır), yüzü atıcıya dönük.
func _poz(pv: Node3D, delta: float) -> void:
	var sirt := pv == _verilen
	if _k <= 0.0:
		if sirt:
			pv.visible = false
		if _yerinde:
			return
	var e := smoothstep(0.0, 1.0, _k)
	var az := _yon.x * 0.7 - 0.15
	var el := _yon.y * 0.78 - 0.35
	var ust := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)) * 0.55
	var ust_r := Vector3(rad_to_deg(_yon.y) * 0.85, 18.0 - rad_to_deg(_yon.x) * 0.8, 0.0)
	var alt := Vector3(-0.42, -0.85, -0.42) if sirt else Vector3(-0.46, -0.64, -0.55)
	var alt_r := Vector3(-35, 40, 10) if sirt else Vector3(-10, 0, 8)
	# Darbe: kalkan kola gömülür, yayla döner
	_sars_v += (-_sars * 260.0 - _sars_v * 22.0) * minf(delta, 0.033)
	_sars += _sars_v * minf(delta, 0.033)
	pv.position = alt.lerp(ust, e) + _sars
	pv.rotation_degrees = alt_r.lerp(ust_r, e) + Vector3(_sars.y * 60.0, _sars.x * 60.0, 0)
	pv.visible = true
	var kol := pv.get_node_or_null("KalkanEl") as HandRig
	if kol != null:
		Duel.kalkan_kolu(kol, pv, oyuncu.camera, pv.get_meta("kalkan_tut", Vector3.ZERO), pv.get_meta("kalkan_eksen", Vector3(-1, 0, 0)))
		if _k > 0.0 and oyuncu.free_hand != null:
			oyuncu.free_hand.visible = false      # sol kol kalkanda: ikinci bir sol el çıkmasın (zıplarken açılıyor)
	_yerinde = _k <= 0.0 and _sars.length() < 0.002


var _yerinde := true


# ------------------------------------------------------------------ tehdit

func _nisancilar(delta: float) -> void:
	for i in range(_ucan.size() - 1, -1, -1):
		_ucan[i]["t"] = float(_ucan[i]["t"]) - delta
		if float(_ucan[i]["t"]) <= 0.0:
			_ucan.remove_at(i)
	var yer := Vector3.INF
	var en := -1.0
	_tehdit_tas = false
	for n in get_tree().get_nodes_in_group("nisanci"):
		if not _bagli.has(n.get_instance_id()):
			_bagla(n)
		var d := float(n.call("bana_nisan"))
		if d <= 0.0 and _tas_bana(n):
			d = 0.5
		if d > en and d > 0.0:
			en = d
			yer = (n.get("kisi") as Node3D).global_position + Vector3(0, 1.5, 0)
			_tehdit_tas = str(n.get("silah")) == "tas"
	if not _ucan.is_empty():
		yer = _ucan[0]["yer"]
		_tehdit_tas = bool(_ucan[0].get("tas", false))
	tehdit = yer != Vector3.INF
	_dalis_ac(tehdit)
	var hedef := Vector2(0.0, 0.12)
	if tehdit:
		var y := oyuncu.camera.global_basis.inverse() * (yer - oyuncu.camera.global_position)
		hedef = Vector2(clampf(atan2(y.x, -y.z), -0.9, 0.6), clampf(atan2(y.y, Vector2(y.x, y.z).length()), -0.2, 1.05))
	_yon = _yon.lerp(hedef, clampf(delta * 9.0, 0.0, 1.0))


func _ipucu(delta: float) -> void:
	if tehdit and oyuncu.diving():
		_gorus["atil"] = 9
	if tehdit and yukari:
		_gorus["kalkan"] = 9
	var ad := ""
	# Yalnız yapılabilecekse yazılır: iki eli ipte olan kalkan kaldıramaz; taşta kalkan değil yer değiştirmek kurtarır
	if tehdit and not _tehdit_tas and not GameState.autotest and _dovus == null and not yukari:
		if var_mi() and _olur():
			ad = "kalkan"
		elif not oyuncu.frozen and not oyuncu.is_down and not oyuncu.pinned and not oyuncu.floating and oyuncu.ladder == null \
				and not oyuncu.diving() and oyuncu.move_mode != "script" and oyuncu._both_r == Vector3.INF:
			ad = "atil"
		if ad != "" and int(_gorus[ad]) >= 3 and _yazi_ad != ad:
			ad = ""
	if ad != "" and ad != _yazi_ad:
		_gorus[ad] = int(_gorus[ad]) + 1
		if _yazi == null:
			var kat := CanvasLayer.new()
			kat.layer = 4
			add_child(kat)
			_yazi = Label.new()
			_yazi.set_anchors_preset(Control.PRESET_FULL_RECT)
			_yazi.anchor_top = 0.62
			_yazi.anchor_bottom = 0.62
			_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_yazi.add_theme_font_size_override("font_size", 24)
			_yazi.add_theme_color_override("font_color", Color("ffd9a0"))
			_yazi.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
			_yazi.add_theme_constant_override("outline_size", 7)
			_yazi.modulate.a = 0.0
			kat.add_child(_yazi)
		_yazi.text = GameState.pad_text(tr("UI_SAVUN_KALKAN" if ad == "kalkan" else "UI_SAVUN_ATIL"))
	_yazi_ad = ad
	if _yazi != null:
		_yazi.modulate.a = move_toward(_yazi.modulate.a, 1.0 if ad != "" else 0.0, delta * 7.0)


## Bölümün taş döngüsü (at_simdi) `_bana` yazmaz; elindeki taş oyuncunun üstüne gelecekse o da tehdittir
func _tas_bana(n: Node) -> bool:
	if str(n.get("silah")) != "tas" or not str(n.get("durum")) in ["al", "nisan"]:
		return false
	return _dibinde(n.get("_nokta"))


func _dibinde(yer: Vector3) -> bool:
	var o := oyuncu.global_position
	return yer != Vector3.INF and Vector2(yer.x - o.x, yer.z - o.z).length() < 1.3 and absf(yer.y - o.y) < 2.5


func _bagla(n: Node) -> void:
	var id := n.get_instance_id()
	_bagli[id] = true
	n.connect("atti", _atti.bind(id))
	n.connect("sonuc", _sonuc.bind(id))
	n.connect("dustu", _dustu.bind(id))


func _nis(id: int) -> Node:
	return instance_from_id(id) as Node if is_instance_id_valid(id) else null


## Elden çıktı: varana dek tehdit sürer (son anda atılan ya da kalkan kaldıran da kurtulur)
func _atti(yer: Vector3, id: int) -> void:
	var n := _nis(id)
	if n == null or not (bool(n.get("_bana")) or (str(n.get("silah")) == "tas" and _dibinde(yer))):
		return
	var el: Vector3 = n.call("_el_yeri") if str(n.get("silah")) != "mizrak" else (n.get("kisi") as Node3D).global_position
	_ucan.append({"yer": el, "tas": str(n.get("silah")) == "tas", "t": 0.2 if str(n.get("silah")) == "mizrak" else float(n.call("_ucus", el, yer)) + 0.12})


func _sonuc(ne: String, id: int) -> void:
	if ne != "kalkan":
		return
	var n := _nis(id)
	_tutan = id
	if n != null and str(n.get("silah")) == "mizrak":      # mızrak saplanmaz, iter; dustu gelmez
		_tutan = 0
		_darbe((n.get("kisi") as Node3D).global_position, 0.7, "mizrak")


func _dustu(yer: Vector3, id: int) -> void:
	if _tutan != id:
		return
	_tutan = 0
	var n := _nis(id)
	var tas := n != null and str(n.get("silah")) == "tas"
	var bas: Vector3 = _ucan[0]["yer"] if not _ucan.is_empty() else yer - oyuncu.global_basis.z
	if not _ucan.is_empty():
		_ucan.remove_at(0)
	if not tas:
		_sapla((yer - bas).normalized())
	_darbe(bas, 1.6 if tas else 1.0, "tas" if tas else "ok")


## Şu an yer'den gelen darbe kalkanda kalır mı (Nisanci isabet anında sorar). Oka göre karar verilir: tahmini uçuş süresi bir kare
## erken bitince "kalkan_yukari" yöne bakmadan açık kalıyor, arkadan gelen oku da tutuyordu
func tutar(yer: Vector3) -> bool:
	if is_instance_valid(_dovus):
		return bool(_dovus.get("blocking"))
	return yukari and _kapsar(yer)


## Bakılan yan (ya da çok dik gelen) örtülür
func _kapsar(yer: Vector3) -> bool:
	var to := yer - oyuncu.camera.global_position
	var yat := Vector2(to.x, to.z)
	if rad_to_deg(atan2(to.y, maxf(yat.length(), 0.01))) > TEPE:
		return true
	var on := -oyuncu.global_basis.z
	return absf(rad_to_deg(Vector2(on.x, on.z).angle_to(yat))) <= ORTU


func _dalis_ac(on: bool) -> void:
	if on == _dalis or not is_instance_valid(oyuncu):
		return
	_dalis = on
	oyuncu.dive_ready = maxi(0, oyuncu.dive_ready + (1 if on else -1))


# ------------------------------------------------------------------ darbe

func _darbe(yer: Vector3, guc: float, tur: String) -> void:
	tutulan += 1
	_sars_v += Vector3(randf_range(-0.25, 0.25), 0.15, 1.3) * guc
	oyuncu.shake(0.3 * guc)
	Audio.sfx("kalkan_darbe", -11.0 + 4.0 * (guc - 1.0) - 4.0, lerpf(1.0, 1.45 if tur != "tas" else 0.9, 0.35))
	if tur == "tas":
		_agir = 0.7      # taş kolu düşürür
		oyuncu.stagger(0.3)
	var yan := signf(oyuncu.global_basis.x.dot(yer - oyuncu.global_position))
	oyuncu.camera.rotation.z += deg_to_rad(1.6) * yan * guc
	tuttu.emit(tur)


## Ok kalkana girer: temreni iç yüzden bir karış çıkar, gövdesi dışarıda kalır; kalkan inince de üstündedir. En çok altı ok.
func _sapla(yol: Vector3) -> void:
	var pv: Node3D = _dovus.get("shield_pivot") if _dovus != null else _elde()
	if pv == null or not is_instance_valid(pv):
		return
	var y := (pv.global_basis.orthonormalized().inverse() * yol)
	y.z = maxf(y.z, 0.8)      # kalkan ona dönük: yandan sıyırmış gibi durmasın
	y = y.normalized()
	# Kayış, tutamak ve el orta kuşakta: ok üst boşluğa girer, arada bir alt kenara
	var a := randf_range(0.75, PI - 0.75)
	var r := randf_range(0.17, 0.24)
	var ust: bool = (pv.get_meta("oklar", []) as Array).is_empty() or randf() < 0.75      # ilk ok hep görünen yarıda
	var yer := Vector3(cos(a) * r, sin(a) * r * (1.0 if ust else -1.0), 0.0)
	var ok := MeshInstance3D.new()
	ok.mesh = Assault.arrow_mesh()
	ok.material_override = Crowd.material()
	ok.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pv.add_child(ok)
	ok.transform = Transform3D(Basis.looking_at(-y, Vector3.UP), yer - y * randf_range(0.27, 0.33))
	var l: Array = pv.get_meta("oklar", [])
	l.append(ok)
	while l.size() > EN_COK_OK:
		var eski = l.pop_front()
		if is_instance_valid(eski):
			(eski as Node).queue_free()
	pv.set_meta("oklar", l)
