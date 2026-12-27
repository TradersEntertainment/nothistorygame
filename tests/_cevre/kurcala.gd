extends Node
## Kurcalayan bot: bölümü otomatik test kapalıyken, gerçek tuş olaylarıyla (InputEventKey / fare), hiç ışınlanmadan oynar ve
## bilerek yaramazlık yapar: 60 sn bekler, hedefin tersine gider, engelin yanından dolaşır, düşmanın dibine girer, işi yarıda
## bırakır. Gördüğü aksaklığı kendisi yazar. Hüküm vermez: "KB <bölüm> …" satırları okunup kareyle doğrulanır.
##   N=4000 SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kurcala.tscn --bolum=37o [--sure=222] [--tohum=1] [--hiz=3] [--yan=O] [--evre=stockade]
## --evre: bölümün kendi botu (autotest) o evreye kadar hızla oynar, sonra yönetim kurcalayana geçer (derin evreler için)
## --uslu: yaramazlık yapmaz, hiçbir sözü geçmez: ilk kez oynayan, dinleyen oyuncunun temposu. Donuk süre ölçümü (KONUS):
##   N=4000 SURE=240 FLOW_SURE=120 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kurcala.tscn --bolum=14 --hiz=1 --uslu --flowtrace
## --kip=bos: hiçbir iş yapmaz (yalnız sözü, kartı geçer, seçim yapar) · --kip=ters: işi bırakıp hedeften uzaklaşır · --kip=erken: her
## IsDurumu işini (scripts/level/is_durumu.gd) dünyada oyuncusuz bitirir, hedef hemen değişiyor mu bakar (IS ekibi)
## Kip bulguları: BOS_SONUCSUZ (45 sn boş durdu, dünyada bir şey olmadı), ISSIZ_ILERLEDI (hedef oyuncusuz değişti; haklı olabilir),
## ERKEN_KALDI (dünya bitti, hedef sürüyor), ERKEN_YOK (iş IsDurumu'na bağlı ama "erken" vermemiş)
## Bulgular: KARARMA, ISINLANDI, KISI_BELIRDI, KISI_KAYBOLDU, KISI_SICRADI, KISI_HAVADA, YUZ_KAMERADA, HAVADA, HEDEF60, HEDEF_GIZLI, E_ISLEMEDI, CIFT_TUS,
## KARANLIKTA_HASAR, KARANLIKTA_SES, DONUK, TAKILDI, DUSTU, COK_KARE (oyun durdu)

const YARAMAZ := ["bekle", "ters", "dolas", "dusman", "yarim"]
const GORUS := 32.0

var surucu := false
var kip := ""
var kip_sonuc := 0.0            # son görünen sonucun (IsDurumu kademesi, düşme, evre) anı
var kip_yaz := false
var kip_evre := ""
var erken_is := {}              # IsDurumu düğümü -> [ilk görüldüğü an, bitirildiği an, o anki hedef, ad]
var evre := ""                  # doluysa: buraya kadar bölümün kendi botu oynar
var bolum := "37o"
var sure := 222.0
var hiz := 3.0
var rng := RandomNumberGenerator.new()
var ilk: Node
var hud: Hud
var pl: Player
var t := 0.0                    # oyun saati (sn)
var t0_ms := 0
var tuslar := {}                # basılı tuş -> bırakma anı (oyun saati)
var sayac := {}
var yazilan := {}
var takili_say := {}             # hedef -> kaç kez takıldı
var takili_son := 1 << 30
var davranis := "normal"
var dav_son := 0.0
var dav_yer := Vector3.ZERO
var sira: Array = []
var yapildi := {}
var hedef_ad := ""
var hedef_t := 0.0
var hedef_uzak := 0.0
var hedef_yaz := 0
var gec_t := 0.0
var sec_t := 0.0
var e_t := 0.0
var e_ad := ""
var e_say := 0
var tik_t := 0.0
var yan := 1.0
var yan_t := 0.0
var takil_yer := Vector3.ZERO
var takil_t := 0.0
var mer_yon := 0
var foto := false
var kare_yol := ""              # doluysa (ekranlı koşu: arac/kurcala_kare.sh) her bulguda ve fotoğrafta oyuncunun ekranı kaydedilir
var kare_no := 0
var beceri: RefCounted          # --uslu: orta karar oyuncunun elleri (oyuncu_beceri.gd: tepki süresi, düello, tüfek, top, göstergeler)
var film: Node                  # --film=KLASÖR: ekran ve zaman çizelgesi (oyuncu_film.gd; arac/oyuncu_film.sh)
var film_yol := ""
var film_ara := 4.0
var oyun_sure := INF            # --oyun=SN: oyun saatiyle süre sınırı
var son_istem := ""
var tut_son := -9.0
var _in_re := RegEx.create_from_string("(?i)merdiven(den)?( \\S+)? in(?=$|\\W)|climb down")
var vizor_gor := false
var kalan: Array = []           # [bakılacak an, istem, hedef, ne] son etkileşim
var vardi_t := -1.0
var son_yon := Vector3.FORWARD
var takil_top := 0.0
var kac_t := 0.0
var kac_yon := Vector3.ZERO
var donuk_t := 0.0
var kara := false
var kara_yer := Vector3.ZERO
var kara_t := 0.0
var serbest_t := -9.0           # oyuncunun en son serbest olduğu an
var son_yer := Vector3.INF
var kisiler := {}
var kisi_t := 0.0
var kisi_son := 0.0
var esya := {}
var esya_t := 0.0
var denet_t := 0.0
var durum_t := 0.0
var ses_ad := ""
var zipla_t := -1.0
var e_basis := -9.0             # son E basışı; o an vizör açık mıydı, hangi söz ekrandaydı
var e_vizor := false
var e_soz := ""
var bitti := false
var uslu := false
var _e_re := RegEx.new()
var _c_re := RegEx.new()
var _h_re := RegEx.new()
var h_yazi := ""      # hedefte tuş yazan son yazı (_hedef_tusu)
var h_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_e_re.compile("(^|[\\s(\\[])E($|[\\s)\\]·:])")
	_h_re.compile("\\[([BF-RT-VX-Z])\\]")
	_c_re.compile("(^|[\\s(\\[])(?:C|Ctrl|CTRL)($|[\\s)\\]·:!])")
	if surucu:
		return
	var r: Node = load("res://tests/_cevre/kurcala.gd").new()
	r.surucu = true
	r.name = "Kurcala"
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()


func kos() -> void:
	var tohum := 1
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--bolum": bolum = v
			"--sure": sure = float(v)
			"--hiz": hiz = float(v)
			"--tohum": tohum = int(v)
			"--evre": evre = v
			"--nan": nan_tam = true
			"--kip": kip = v
			"--uslu": uslu = true
			"--kare": kare_yol = v
			"--film": film_yol = v
			"--ara": film_ara = float(v)
			"--oyun": oyun_sure = float(v)
			"--takili": takili_son = int(v)
			"--eski":      # bölümün eski betiği (dosya yolu) bellekte onun yerine geçer: önce/sonra karşılaştırması
				var b: GDScript = load("res://scripts/chapter%s.gd" % bolum)
				b.source_code = FileAccess.get_file_as_string(v)
				print("KB eski betik: ", error_string(b.reload()))
			"--yan": GameState.flags["siege_side"] = v
	if film_yol != "":
		DirAccess.make_dir_recursive_absolute(film_yol)      # klasör yoksa kareler sessizce yazılmıyordu
		film = load("res://tests/_cevre/oyuncu_film.gd").new()
		film.kl = film_yol
		film.b = self
		film.ara = film_ara
		add_child(film)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	rng.seed = tohum * 7919
	if uslu:
		beceri = load("res://tests/_cevre/oyuncu_beceri.gd").new(self)
	sira = [] if uslu else YARAMAZ.duplicate()
	for i in (0 if uslu else tohum - 1):      # başka tohum başka yaramazlıkla başlar
		sira.append(sira.pop_front())
	GameState.autotest = evre != ""
	GameState.ensure_defaults_for(12 if bolum == "edirne" else maxi(1, bolum.to_int()))
	GameState.skip_title = true      # 1: başlık ekranı değil, bölümün kendisi
	if bolum == "edirne":
		GameState.flags["bureau_jump"] = "edirne"      # Yaratıcı menüsünün kısayolu: tanışma ve sözleşme geçilir
	get_tree().node_added.connect(_eklendi)
	t0_ms = Time.get_ticks_msec()
	# "edirne": Edirne Sarayı ayrı sahne değil, Bölüm 17'nin Büro önsözünün içinde oynanır
	GameState.change_scene("res://scenes/chapter%s.tscn" % bolum if bolum != "edirne" else Siege.PROLOGUE, false)


func yaz(tur: String, ayrinti: String, anahtar := "") -> void:
	sayac[tur] = int(sayac.get(tur, 0)) + 1
	var k := tur + (anahtar if anahtar != "" else ayrinti)
	yazilan[k] = int(yazilan.get(k, 0)) + 1
	# --takili=N: aynı hedefte N kez takılınca bölüm bırakılır (toplu tarama saatlerce aynı yerde beklemesin)
	if tur == "TAKILDI":
		takili_say[hedef_ad] = int(takili_say.get(hedef_ad, 0)) + 1
		if takili_say[hedef_ad] >= takili_son:
			_bitir.call_deferred("TAKILI_KALDI")
	if yazilan[k] > 2:      # aynı bulgu en çok iki kez
		return
	print("KB %s %.0f %s | %s | evre=%s bot=%s hedef=\"%s\" yer=%s" % [bolum, t, tur, ayrinti, ilk.get("phase") if is_instance_valid(ilk) else "?", davranis,
		hedef_ad.left(46), pl.global_position.snappedf(0.1) if is_instance_valid(pl) else "-"])
	_kare(tur)
	if film != null and tur != "NE_YAPACAGINI_ANLAMADI":
		film.yaz("BULGU", tur + " " + ayrinti)


func sade(m: String) -> String:
	return beceri.sade(m) if beceri != null else m


## Oyuncunun gördüğü ekran, arayüzüyle (görüntüsüz koşuda bir şey yapmaz)
func _kare(ad: String) -> void:
	if kare_yol == "" or DisplayServer.get_name() == "headless" or kare_no >= 40:
		return
	kare_no += 1
	var yol := "%s/%s_%03d_%s.jpg" % [kare_yol, bolum, int(t), ad]
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(yol, 0.88)


func _bitir(neden: String) -> void:
	if bitti:
		return
	bitti = true
	print("KB %s OZET %s | oyun %.0f sn, gercek %d sn | %s" % [bolum, neden, t, (Time.get_ticks_msec() - t0_ms) / 1000, str(sayac)])
	if film != null:
		film.son_yaz(neden)
	get_tree().quit()


# ---------------------------------------------------------------- tuşlar

func _olay(tus: int, basili: bool) -> void:
	if basili and film != null:
		film.tus(tus)
	if tus < 0:      # fare: -1 sol, -2 sağ
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT if tus == -1 else MOUSE_BUTTON_RIGHT
		m.pressed = basili
		m.position = get_viewport().get_visible_rect().size * Vector2(0.5, 0.35)
		Input.parse_input_event(m)
		return
	var e := InputEventKey.new()
	e.keycode = tus as Key
	e.physical_keycode = tus as Key
	e.pressed = basili
	Input.parse_input_event(e)


func bas(tus: int, ne_kadar := 0.09) -> void:
	if not tuslar.has(tus):
		if tus == KEY_E:
			e_basis = t
			e_vizor = hud.tus.kamera
			e_soz = str(hud.simdiki.get("anahtar", "")) if hud.line_open else ""
		_olay(tus, true)
	tuslar[tus] = t + ne_kadar


func birak(tus: int) -> void:
	if tuslar.erase(tus):
		_olay(tus, false)


func _yurume_birak() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		birak(k)


# ---------------------------------------------------------------- her kare

func _process(dt: float) -> void:
	if not surucu or bitti or t0_ms == 0:
		return
	if Time.get_ticks_msec() / 1000.0 > sure:      # motorun açılışından beri: bassiz.sh 240 sn'de keser, özet ondan önce yazılsın
		_bitir("SURE")      # makine süresi (oyun saati değil)
		return
	var sc := get_tree().current_scene
	if sc == null or not (sc.get("hud") is Hud) or not (sc.get("player") is Player):
		return
	if ilk == null:
		ilk = sc
		hud = sc.get("hud")
		pl = sc.get("player")
		pl.hurt_taken.connect(func(a: float):
			# Donukken: ekranda yapılacak bir tuş (kalkan, eğil) yazıyorsa haklıdır
			if hud.is_faded() or (pl.frozen and not hud._qte.visible and not hud._objective_box.visible):
				yaz("KARANLIKTA_HASAR", "%.0f can gitti (%s)" % [a, "kararma" if hud.is_faded() else "donuk"], "h"))
		pl.interacted.connect(func(id: String):      # tek E basışı iki iş mi yaptı
			kalan = [t + 2.0, hud._prompt.text, hedef_ad, id]
			if t - e_basis < 0.12 and e_vizor:
				yaz("CIFT_TUS", "E hem fotoğraf hem iş (%s)" % id, "ef")
			elif t - e_basis < 0.12 and e_soz != "" and (not hud.line_open or str(hud.simdiki.get("anahtar", "")) != e_soz):
				yaz("CIFT_TUS", "E hem sözü geçti hem iş yaptı (%s)" % id, "es"))
		print("KB %s basladi, kurulum %d sn" % [bolum, (Time.get_ticks_msec() - t0_ms) / 1000])
	if sc != ilk:
		_bitir("SAHNE_DEGISTI " + sc.scene_file_path.get_file())
		return
	if evre != "":
		if str(sc.get("phase")) != evre:
			return
		evre = ""
		GameState.autotest = false
		for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "interact", "jump", "dive"]:
			Input.action_release(a)
		print("KB %s evre basladi: %s (%d sn)" % [bolum, sc.get("phase"), (Time.get_ticks_msec() - t0_ms) / 1000])
	if Engine.time_scale >= 0.99 and not is_equal_approx(Engine.time_scale, hiz):
		Engine.time_scale = hiz
	if get_tree().paused:
		if Engine.get_process_frames() % 90 == 0:
			_olay(KEY_ESCAPE, true)
			_olay.call_deferred(KEY_ESCAPE, false)
		return
	t += dt
	for k in tuslar.keys():
		if t >= tuslar[k]:
			birak(k)
	for c in hud.get_children():
		if c is Flowchart:
			_bitir("BOLUM_BITTI sonuc=%s" % str(ilk.get("_outcome")))
			return
	if t > oyun_sure:
		_bitir("SURE_DOLDU evre=%s hedef=%s" % [ilk.get("phase"), hedef_ad.left(60)])
		return
	if beceri != null:
		beceri.ses_saati(dt)
	if not _saglam("oyun"):
		return
	_denetle(dt)
	_oyna(dt)
	_saglam("botun kendisi")


## Bozuk yer bekçisi: oyuncunun, kamerasının ya da bir kişinin yeri sayı olmaktan çıkarsa (NaN, sonsuz) ilk kareyi yazar ve
## koşuyu bitirir (34o: oyun sonsuz döngüde donup koşu yerini 25 dk tutuyordu). --nan: bütün sahneye her kare bakar
var nan_tam := false
func _saglam(kimden: String) -> bool:
	var bozuk: Array = []
	if not (pl.transform.is_finite() and pl.camera.transform.is_finite() and pl.velocity.is_finite()):
		bozuk.append(pl)
	for g: String in ["persons", "soldiers"]:
		for n: Node in get_tree().get_nodes_in_group(g):
			if n is Node3D and not (n as Node3D).transform.is_finite():
				bozuk.append(n)
	if bozuk.is_empty() and not nan_tam:
		return true
	for n: Node in get_tree().root.find_children("*", "Node3D", true, false):
		if not (n as Node3D).transform.is_finite() and not n in bozuk:
			bozuk.append(n)
		if bozuk.size() > 12:
			break
	if bozuk.is_empty():
		return true
	print("KB %s NAN %.2f sn, kaynak %s, dt=%.5f hız ölçeği=%.3f evre=%s göz boyu=%s" % [bolum, t, kimden, get_process_delta_time(), Engine.time_scale, ilk.get("phase"), pl.eye_height])
	for n: Node3D in bozuk:
		print("KB %s NAN %s (%s) yer=%s dönüş=%s ölçek=%s" % [bolum, n.get_path(), n.get_script().resource_path.get_file() if n.get_script() else n.get_class(), n.position, n.rotation, n.scale])
	_bitir("NAN")
	return false


# ---------------------------------------------------------------- oynayış

func _hedef() -> Variant:
	var p: Variant = hud.marker.target_position()
	var ss: Array = hud.marker.choice_positions()
	if p == null and not ss.is_empty():
		p = ss[0][0]
		if uslu:      # birkaç işaret varsa en yakınına gider
			for x: Array in ss:
				if pl.global_position.distance_to(x[0]) < pl.global_position.distance_to(p):
					p = x[0]
	return p


func _oyna(dt: float) -> void:
	var istem: String = hud._prompt.text if hud._prompt.visible else ""
	var qte: String = hud._qte.text if hud._qte.visible else ""
	if hud.kart_bekliyor or (hud._card != null and hud._card_live()):
		if t > gec_t:
			gec_t = t + 2.0
			bas(KEY_SPACE)
		return
	if hud.is_choosing():
		_yurume_birak()
		if sec_t == 0.0:
			sec_t = t + (rng.randf_range(2.5, 4.5) if uslu else 1.5)      # seçenekleri okur
		elif t > sec_t:
			sec_t = t + 1.5
			bas(KEY_1 + rng.randi() % maxi(1, mini(3, hud._choice_box.get_child_count())))
		return
	sec_t = 0.0
	if hud._keypad_active:      # tuş takımı: hedefte yazan yılı girer
		_yurume_birak()
		var yil := RegEx.create_from_string("\\d{4}").search(hud._objective.text)
		var yz: String = yil.get_string() if yil != null else "1453"
		var n: int = hud._keypad_value.length()
		if t > gec_t:
			gec_t = t + rng.randf_range(0.35, 0.7)
			bas(KEY_ENTER if n >= 4 else (KEY_0 + int(yz[n])))
		return
	if hud.line_open and t > gec_t and not uslu:      # sözü okuyup geçer: sırayla E, Space, sol tık
		gec_t = t + rng.randf_range(1.6, 3.2)
		if pl.frozen or rng.randf() < 0.3:
			bas([KEY_E, KEY_SPACE, -1][rng.randi() % 3])
	if kip == "bos" or kip == "ters":
		if kip == "bos" or pl.frozen or pl.is_down:
			_yurume_birak()
		elif davranis != "ters" or t > dav_son:
			_yaramazlik("ters", 14.0)
		if kip == "ters" and not pl.frozen and not pl.is_down:
			_yuru(dav_yer, dt)
		return
	if beceri != null:
		beceri.ilerleme(istem, qte)
		if beceri.adim(istem, qte, dt):
			return
	_hedef_tusu()
	_isler(istem, qte)
	if pl.frozen or pl.is_down:
		if beceri != null and not pl.is_down:
			beceri.goz_gez(dt)
		_yurume_birak()
		return
	if (beceri == null or istem == "") and _dovus():
		return
	if beceri != null:
		if beceri.saskin(dt) or beceri.ritimde(dt) or beceri.soze_bak(dt):
			return
		if istem != "" and beceri.istem_bekle(istem):      # istemi gören durur, basar; yanından geçip gitmez
			_yurume_birak()
			return
	_davran(dt)


## Hedefte köşeli ayraçla yazan tuş ("Fesi çıkar [H], sonra Kadri'yle konuş"): okuyan oyuncu gibi biraz sonra bir kez basar;
## hedef hiç değişmezse 25 sn'de bir yeniden dener. E ile C'nin yolu ayrı, yürüme tuşları zaten kullanılıyor
func _hedef_tusu() -> void:
	var yazi: String = hud._objective.text if hud._objective.visible else ""
	var bul := _h_re.search(yazi)
	if bul == null or pl.frozen or pl.is_down:
		return
	if yazi != h_yazi:
		h_yazi = yazi
		h_t = t + rng.randf_range(1.0, 2.0)
	elif t > h_t:
		h_t = t + 25.0
		bas(OS.find_keycode_from_string(bul.get_string(1)))


## Ekranda yazan tuşa basar (basılı tutulacaksa tutar); ritimde yeşil pencerede Space
func _isler(istem: String, qte: String) -> void:
	for m in (get_tree().get_nodes_in_group("ritim_olcer") if beceri == null else []):
		if m.enabled and not m._pressed_this and m.phase > 0.76 and m.phase < 0.88 and not tuslar.has(KEY_SPACE):
			bas(KEY_SPACE)
			zipla_t = t
			return
	for m in (hud.get_children() if beceri == null else []):      # güç çubuğu: yeşilde E; denge ibresi: A/D ile ortada tutar
		if m is KickMeter and m.visible and not tuslar.has(KEY_E):
			if KickMeter.zone(m.value) == "sweet" and t > e_t:
				bas(KEY_E)
				e_t = t + 0.8
			return
		elif m is BalanceMeter and m.visible and absf(m.value) > 0.12:
			bas(KEY_A if m.value > 0.0 else KEY_D, 0.12)
	if beceri == null and _c_re.search(qte) != null:      # kalkan, çömelme
		bas(KEY_C, 0.9)
	var y := qte if _e_var(qte) or qte.containsn("space") or qte.containsn("boşluk") else istem
	if beceri != null and sade(y) != son_istem:
		beceri.unut("i:" + son_istem)
		son_istem = sade(y)
	# İstem tutunca kayboluyor (39o: "E basılı: ipi sal") ama gösterge sürüyor: bırakmaz
	if beceri != null and istem == "" and t - tut_son < 0.6 and t - beceri.gosterge_t < 0.3:
		bas(KEY_E, 0.4)
		tut_son = t
		return
	if y == "" or t < e_t:
		return
	if beceri != null:
		if not beceri.tepki("i:" + son_istem) or not beceri.konusur_mu():
			return
		if _e_var(y) and (y.containsn("basılı") or y.containsn("hold")):      # istem durdukça tutar
			bas(KEY_E, 0.4)
			tut_son = t
			return
	if y.containsn("space") or y.containsn("boşluk"):
		e_t = t + 0.5
		bas(KEY_SPACE)
		zipla_t = t
	elif _e_var(y) and davranis != "bekle":
		var tut := y.containsn("basılı") or y.containsn("hold")
		if davranis == "yarim" and y == istem:      # işi yarıda bırakır: kısa tutar, dönüp gider
			bas(KEY_E, 0.7)
			e_t = t + 14.0
			_yaramazlik("ters", 9.0)
			return
		bas(KEY_E, 4.0 if tut else 0.09)
		e_t = t + (4.3 if tut else 1.3)
		var ad := istem + hedef_ad + str(ilk.get("phase"))
		if ad == e_ad and not hud.line_open and not pl.frozen:
			e_say += 1
			if e_say == 5:
				yaz("E_ISLEMEDI", "istem \"%s\" 5 basışta değişmedi" % y, y)
		else:
			e_ad = ad
			e_say = 0


func _e_var(s: String) -> bool:
	return s != "" and _e_re.search(s) != null


func _dovus() -> bool:
	if get_tree().get_nodes_in_group("active_duel").is_empty() and not pl.combat:
		return false
	var en: Node3D = null
	for d in get_tree().get_nodes_in_group("active_duel"):
		for x in d.enemies:
			if is_instance_valid(x) and x.alive() and (en == null or x.global_position.distance_to(pl.global_position) < en.global_position.distance_to(pl.global_position)):
				en = x
	if en != null:
		_bak(en.global_position + Vector3(0, 1.4, 0), 0.3)
		var u := en.global_position.distance_to(pl.global_position)
		_tut(KEY_W, u > 1.9)
	if t > tik_t:
		tik_t = t + rng.randf_range(0.5, 0.9)
		if rng.randf() < 0.3:
			bas(-2, 0.6)
		else:
			bas(-1)
	return true


## Çok kısa tutuş: nişan gibi ince ayarda
func _tut2(tus: int, on: bool) -> void:
	if on:
		bas(tus, 0.05)
	else:
		birak(tus)


func _tut(tus: int, on: bool) -> void:
	if on:
		bas(tus, 0.25)
	else:
		birak(tus)


## Fareyle bakar gibi: ekransız koşuda fare kilitlenmediği için bakış açısı doğrudan, insan hızıyla döner
func _bak(nokta: Vector3, k := 0.2) -> void:
	if not nokta.is_finite() or pl.frozen or (pl.combat and pl.lock_target != null):
		return
	var goz := pl.camera.global_position
	var d := nokta - goz
	if Vector2(d.x, d.z).length() < 0.05:
		return
	pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.z), k)
	pl.camera.rotation.x = lerpf(pl.camera.rotation.x, clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.3, 1.3), k)


func _yaramazlik(ad: String, ne_kadar: float) -> void:
	davranis = ad
	dav_son = t + ne_kadar
	takil_top = 0.0
	var h: Variant = _hedef()
	var y: Vector3 = (h - pl.global_position) if h is Vector3 else -pl.global_transform.basis.z * 10.0
	y.y = 0.0
	y = y.normalized() if y.length() > 0.1 else Vector3.FORWARD
	match ad:
		"ters": dav_yer = pl.global_position - y * 40.0
		"dolas": dav_yer = pl.global_position + y * 12.0 + y.cross(Vector3.UP) * (14.0 if rng.randf() < 0.5 else -14.0)
		"dusman":
			var en := _dusman()
			if en == null:
				davranis = "normal"
			else:
				dav_yer = en.global_position


func _dusman() -> Node3D:
	var iyi: Node3D = null
	for n in get_tree().get_nodes_in_group("soldiers") + get_tree().get_nodes_in_group("garrison"):
		var k := n as Node3D
		if k == null or not k.is_visible_in_tree() or absf(k.global_position.y - pl.global_position.y) > 4.0:
			continue
		if iyi == null or k.global_position.distance_to(pl.global_position) < iyi.global_position.distance_to(pl.global_position):
			iyi = k
	return iyi if iyi != null and iyi.global_position.distance_to(pl.global_position) < 40.0 else null


func _davran(dt: float) -> void:
	if davranis != "normal" and t > dav_son:
		davranis = "normal"
		hedef_t = maxf(hedef_t, t - 20.0)      # yaramazlık hedefin süresine tam sayılmaz
	if kip == "" and davranis == "normal" and hedef_ad != "" and t - hedef_t > 3.0 and not yapildi.has(hedef_ad) and not sira.is_empty():
		yapildi[hedef_ad] = true      # her hedefte bir yaramazlık
		var y: String = sira.pop_front()
		sira.append(y)
		if y == "yarim":
			davranis = "yarim"
			dav_son = t + 40.0
		else:
			_yaramazlik(y, {"bekle": 62.0, "ters": 12.0, "dolas": 16.0, "dusman": 14.0}[y])
	if davranis == "bekle":
		_yurume_birak()
		return
	var h: Variant = _hedef()
	if h == null and beceri != null:
		h = beceri.aranan()
	if davranis in ["ters", "dolas", "dusman"]:
		if davranis == "dusman":
			var en := _dusman()
			if en != null:
				dav_yer = en.global_position
		h = dav_yer
	if not h is Vector3:
		if beceri != null and (hud.is_talking() or t - hedef_t < 8.0):      # işaret yokken konuşanı dinler, bekler
			_yurume_birak()
			beceri.ara_ac()
			if not beceri.goz_gez(dt):
				beceri.ufuk(dt)
			return
		if t > dav_son or dav_yer.distance_to(pl.global_position) < 1.5:      # işaret yok: çevrede dolaşır
			dav_son = t + 9.0
			dav_yer = pl.global_position + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9))
		h = dav_yer
	_yuru(h, dt)


func istem_yok() -> bool:
	return not hud._prompt.visible or hud._prompt.text == ""


func _yuru(h: Vector3, dt: float) -> void:
	var p := pl.global_position
	var d := h - p
	d.y = 0.0
	if pl.ladder != null:      # merdivende: binince yönünü seçer, inene dek değiştirmez (işaret çoğu kez merdivenin ortasında)
		if mer_yon == 0:
			mer_yon = 1 if h.y > p.y - 1.5 else -1
			if _in_re.search(hud._objective.text) != null or _in_re.search(son_istem) != null:      # "Merdivenden in": işaret merdivenin başında olsa da iner
				mer_yon = -1
		_tut(KEY_W, mer_yon > 0)
		_tut(KEY_S, mer_yon < 0)
		return
	mer_yon = 0
	if beceri != null and t >= kac_t:
		beceri.geri = false
	if beceri == null or not beceri.geri:
		birak(KEY_S)
	var dur: float = 1.3 if beceri == null else beceri.dur_uzak(h, d.length())
	if d.length() < dur and t >= kac_t:
		if vardi_t < 0.0:
			vardi_t = t
		# Kapı, eşik gibi yer: E'lik bir şey yoksa durup beklemez, geldiği yönde içinden geçer
		if t - vardi_t > 1.5 and pl.focus_id == "" and _odak(h) == h and (beceri == null or dur < 2.0 and not hud.line_open and (t - vardi_t > 5.0 or not hud.is_talking())):      # bağırışlar hiç susmayan savaşta sonsuza dek beklemez (37o kalas)
			vardi_t = -1.0
			kac_yon = son_yon
			kac_t = t + 1.6
		else:
			_yurume_birak()
			if beceri != null and istem_yok():
				beceri.ara_ac()
			_bak(_bakilan(h), 0.25)
			takil_t = 0.0
			if beceri != null and beceri.dibinde(h):      # dibinde ama istem yok: geri çekilip bakar
				kac_yon = -son_yon
				kac_t = t + 1.6
			return
	elif d.length() >= dur:
		vardi_t = -1.0
	var yon := d.normalized()
	if t >= kac_t:
		son_yon = yon
		if not pl.floating:      # suda ayak basılacak yer aranmaz (2: işaretin 19 m ötesinde bir sağa bir sola dönüp duruyordu)
			yon = _yol_yonu(p, h, yon)
	if t < kac_t:
		yon = kac_yon
		if beceri != null and beceri.geri:      # işarete baka baka geriler
			_bak(_bakilan(h), 0.2)
			_tut(KEY_S, true)
			birak(KEY_W)
			return
	elif yol.is_empty() and not pl.floating:
		yon = _acik_yon(yon)
	var goz := Vector3(p.x, p.y + 1.55, p.z)
	_bak(_bakilan(h) if d.length() < 2.6 or (beceri != null and yon.dot(d.normalized()) > 0.97) else goz + yon * 5.0, clampf(dt * 7.0, 0.02, 0.6))
	var ileri := -pl.global_transform.basis.z
	_tut(KEY_W, ileri.dot(yon) > 0.35)
	if pl.floating and pl.yuzme != null:      # suda nefesine bakar: azalınca yavaşlar, dolunca yine hızlanır
		soluk = pl.yuzme.nefes > (0.45 if soluk else 0.85)
	else:
		soluk = true
	_tut(KEY_SHIFT, d.length() > 14.0 and soluk and not hud._objective.text.containsn("koşma,"))      # "koşma, sert dönme" (26: yaralı taşırken)
	# Takılma: 2 sn'de 0,5 m gidemediyse zıplar ve yana kaçar
	takil_t += dt
	if takil_t > 2.0:
		if p.distance_to(takil_yer) < 0.5:
			takil_top += takil_t
			bas(KEY_SPACE)
			yan = -yan
			kac_yon = yon.rotated(Vector3.UP, yan * rng.randf_range(1.0, 2.2))
			kac_t = t + rng.randf_range(0.8, 2.4)
			if takil_top > 24.0 and davranis == "normal":
				yaz("TAKILDI", "hedefe %.0f m kala ilerleyemiyor (hedef %s) · önünde: %s" % [d.length(), h.snappedf(0.1), _onunde(h)], hedef_ad)
				takil_top = 0.0
		takil_yer = p
		takil_t = 0.0


## Hedefe giden düz çizgide gövdeyi ne tutuyor: ilk çarptığı düğümün adı ve yeri ("boş" = çarpışma yok, oyuncu başka nedenle yürümüyor)
func _onunde(h: Vector3) -> String:
	var v := Vector3(h.x - pl.global_position.x, 0, h.z - pl.global_position.z)
	var c := KinematicCollision3D.new()
	if not pl.test_move(pl.global_transform.translated(Vector3.UP * 0.05), v, c):
		return "boş (hız çarpanı %.2f, donuk %s)" % [pl.speed_mult, pl.frozen]
	var n: Node = c.get_collider()
	while n and n.name.begins_with("@") and n.get_parent() and n.get_parent() != get_tree().root:
		if n is Person:
			break
		n = n.get_parent()
	return "%s %s, %.1f m sonra" % [n.name if n else "?", (c.get_position()).snappedf(0.1), c.get_travel().length()]


# ---------------------------------------------------------------- yol arama
# Gözü olan biri kundağın, çadırın çevresini dolanır: önü kapalıysa 0,5 m'lik ızgarada gerçek çarpışmayla kısa bir yol arar

const HUCRE := 0.5
var yol: Array = []             # gidilecek noktalar
var yol_h := Vector3.INF
var yol_t := 0.0
var soluk := true


func _yol_yonu(p: Vector3, h: Vector3, duz: Vector3) -> Vector3:
	if t > yol_t or yol_h.distance_to(h) > 1.5:
		yol_h = h
		if _duz_acik(p, h):
			yol = []
			yol_t = t + 0.7
		else:
			yol = _yol_bul(p, h)
			yol_t = t + 2.5
	while not yol.is_empty() and Vector2(yol[0].x - p.x, yol[0].z - p.z).length() < 0.55:
		yol.pop_front()
	if yol.is_empty():
		return duz
	var v: Vector3 = yol[0] - p
	v.y = 0.0
	return v.normalized()


func _duz_acik(p: Vector3, h: Vector3) -> bool:
	var v := Vector3(h.x - p.x, 0, h.z - p.z)
	var n := int(minf(v.length() - 0.5, 9.0) / HUCRE)
	v = v.normalized() * HUCRE
	var y := p.y
	for i in range(1, n + 1):
		y = _basilir(Vector3(p.x, y, p.z) + Vector3(v.x, 0, v.z) * i)
		if y == INF:
			return false
	return true


## Orada ayakta durulabiliyorsa zeminin yüksekliği, yoksa INF (n.y: gelinen yükseklik)
func _basilir(n: Vector3) -> float:
	var sp := pl.get_world_3d().direct_space_state
	var c := sp.intersect_ray(PhysicsRayQueryParameters3D.create(n + Vector3(0, 0.6, 0), n + Vector3(0, -1.6, 0), pl.collision_mask, [pl.get_rid()]))
	if c.is_empty():
		return INF
	var y: float = (c.position as Vector3).y
	var q := PhysicsShapeQueryParameters3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.32
	k.height = 1.25
	q.shape = k
	q.collision_mask = pl.collision_mask
	q.exclude = [pl.get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, Vector3(n.x, y + 1.05, n.z))
	return INF if not sp.intersect_shape(q, 1).is_empty() else y


func _yol_bul(p: Vector3, h: Vector3) -> Array:
	var bas_h := Vector2i(0, 0)
	var acik := {bas_h: 0.0}                  # hücre -> f
	var g := {bas_h: 0.0}
	var y := {bas_h: p.y}
	var once := {}
	var kapali := {}
	var iyi := bas_h
	var iyi_u := Vector2(h.x - p.x, h.z - p.z).length()
	for adim in 1600:
		if acik.is_empty():
			break
		var c := Vector2i.ZERO
		var en := INF
		for k: Vector2i in acik:
			if acik[k] < en:
				en = acik[k]
				c = k
		acik.erase(c)
		kapali[c] = true
		var u := Vector2(p.x + c.x * HUCRE - h.x, p.z + c.y * HUCRE - h.z).length()
		if u < iyi_u - 0.01:
			iyi_u = u
			iyi = c
		if u < 0.6:
			break
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var k := c + Vector2i(dx, dz)
				if (dx == 0 and dz == 0) or kapali.has(k):
					continue
				if not y.has(k):
					y[k] = _basilir(Vector3(p.x + k.x * HUCRE, y[c], p.z + k.y * HUCRE))
				if y[k] == INF or y[k] - y[c] > 0.5 or y[k] - y[c] < -1.3:
					continue
				var yeni: float = g[c] + HUCRE * (1.0 if dx == 0 or dz == 0 else 1.414)
				if yeni < g.get(k, INF):
					g[k] = yeni
					once[k] = c
					acik[k] = yeni + 1.5 * Vector2(p.x + k.x * HUCRE - h.x, p.z + k.y * HUCRE - h.z).length()
	var r: Array = []
	while once.has(iyi):
		r.push_front(Vector3(p.x + iyi.x * HUCRE, y[iyi], p.z + iyi.y * HUCRE))
		iyi = once[iyi]
	return r


## Hedefin dibindeki etkileşim kutusuna bakar (işaret çoğu zaman başın üstünde durur)
func _odak(h: Vector3) -> Vector3:
	var iyi := h
	var en := 2.2
	for g in get_tree().get_nodes_in_group("interact_govde"):
		var k := g as Node3D
		if k != null and k.is_visible_in_tree():
			var u := k.global_position.distance_to(h)
			if u < en:
				en = u
				iyi = k.global_position
	return iyi


func _bakilan(h: Vector3) -> Vector3:
	var o := _odak(h)
	return beceri.yuzu(h) if beceri != null and o == h else o


## Önü kapalıysa en küçük sapmayla açık yönü bulur; bir süre aynı yanda kalır
func _acik_yon(yon: Vector3) -> Vector3:
	for a: float in [0.0, 0.45, 0.9, 1.35, 1.8, 2.3]:
		for s: float in ([yan] if a == 0.0 else [yan, -yan]):
			var v := yon.rotated(Vector3.UP, a * s)
			if not _kapali(v):
				if a > 0.0 and t > yan_t:
					yan = s
					yan_t = t + 2.5
				return v
	return yon


func _kapali(v: Vector3) -> bool:
	var sp := pl.get_world_3d().direct_space_state
	var yan_v := v.cross(Vector3.UP) * 0.28
	for y: float in [0.45, 1.2]:
		for s: float in [-1.0, 1.0]:
			var a := pl.global_position + Vector3(0, y, 0) + yan_v * s
			var q := PhysicsRayQueryParameters3D.create(a, a + v * 1.5, pl.collision_mask, [pl.get_rid()])
			if not sp.intersect_ray(q).is_empty():
				return true
	var g := pl.global_position + v * 1.3 + Vector3(0, 0.6, 0)      # önünde zemin yoksa (3 m) o yöne gitmez
	return sp.intersect_ray(PhysicsRayQueryParameters3D.create(g, g + Vector3(0, -3.6, 0), pl.collision_mask, [pl.get_rid()])).is_empty()


# ---------------------------------------------------------------- denetim

func _denetle(dt: float) -> void:
	var yer := pl.global_position
	var a: float = hud._fade.color.a
	if not pl.frozen:
		serbest_t = t
	# Kararma: başladığı yer, bittiği yer
	if not kara and a > 0.6:
		kara = true
		kara_yer = son_yer if son_yer != Vector3.INF else yer
		kara_t = t
	elif kara and a < 0.3:
		kara = false
		var d := yer.distance_to(kara_yer)
		yaz("KARARMA", "%.1f sn, oyuncu %.0f m yer değiştirdi, kararmadan %s serbestti" % [t - kara_t, d, "hemen önce" if kara_t - serbest_t < 0.8 else "önce değil,"], "%d" % int(t))
	if son_yer != Vector3.INF and not kara and a < 0.3 and not hud.is_faded():
		var hizi := yer.distance_to(son_yer) / maxf(dt, 0.001)
		if yer.distance_to(son_yer) > 1.6 and hizi > 25.0:
			yaz("ISINLANDI", "%.1f m, kararma yok (%s)" % [yer.distance_to(son_yer), "donuk" if pl.frozen else "serbest"], "%d" % int(t / 5.0))
	son_yer = yer
	if yer.y < -40.0:
		yaz("DUSTU", "dünyanın altına düştü", "d")
	# Ritimde Space aynı anda zıplatıyor mu
	if zipla_t > 0.0 and t - zipla_t < 0.25 and pl.velocity.y > 2.0:
		yaz("CIFT_TUS", "Space hem iş hem zıplama (%s)" % (hud._qte.text if hud._qte.visible else hud._prompt.text).left(40), "space")
		zipla_t = -1.0
	# Kapkara ekranda ayak üstü söz
	if a > 0.95 and hud.is_talking() and not hud.line_open and not pl.frozen:
		var sa: String = str(hud.simdiki.get("anahtar", ""))
		if sa != ses_ad:
			ses_ad = sa
			yaz("KARANLIKTA_SES", sa)
	# Donuk ama söz, kart, seçim yok
	if pl.frozen and not hud.is_talking() and not hud.line_open and not hud.is_choosing() and not hud.is_faded() and not hud._qte.visible:
		donuk_t += dt
		if donuk_t > 20.0:
			yaz("DONUK", "20 sn söz ve tuş yok, oyuncu donuk")
			donuk_t = -40.0
	else:
		donuk_t = minf(donuk_t, 0.0) if donuk_t < 0.0 else 0.0
	_hedef_denet()
	# İş yapıldı, hedef değişti ama eski istem duruyor (37o: zil alındıktan sonra "E: zili al")
	if not kalan.is_empty() and t > kalan[0]:
		if kalan[1] != "" and hud._prompt.visible and hud._prompt.text == kalan[1] and hedef_ad != kalan[2] and hedef_ad != "" and not hud.tus.vizor:
			yaz("ISTEM_KALDI", "\"%s\" işi yapıldı, 2 sn sonra istem hâlâ ekranda (%s)" % [kalan[1], kalan[3]], kalan[1])
		kalan = []
	if hud.tus.kamera and not vizor_gor:
		print("KB %s %.0f VIZOR acildi, istem \"%s\"" % [bolum, t, hud.prompt_text()])
		_kare("VIZOR")
	vizor_gor = hud.tus.kamera
	var fm: Variant = ilk.get("cam")      # fotoğraf gerçek E ile çekildi mi (vizör ile bölümün işi karışmasın)
	if not foto and typeof(fm) == TYPE_OBJECT and is_instance_valid(fm) and fm is TespitCam and fm.done:
		foto = true
		print("KB %s %.0f FOTO cekildi, son E basışı %.1f sn önce, vizör %s" % [bolum, t, t - e_basis, e_vizor])
		_kare("FOTO")
	if kip != "":
		_kip_denet()
	kisi_t -= dt
	if kisi_t <= 0.0:
		kisi_t = 0.12
		_kisi_denet(a)
	esya_t -= dt
	if esya_t <= 0.0:
		esya_t = 1.0
		_esya_denet()
	denet_t -= dt
	if denet_t <= 0.0:
		denet_t = 1.5
		if a < 0.3:
			hud._ground_audit(8)
	durum_t -= dt
	if durum_t <= 0.0:
		durum_t = 20.0
		print("KB %s %.0f durum evre=%s yer=%s donuk=%s can=%.0f bot=%s hedef=\"%s\" istem=\"%s\" kare/sn=%d" % [bolum, t, ilk.get("phase"), yer.snappedf(0.1), pl.frozen, pl.hp,
			davranis, hedef_ad.left(50), hud._prompt.text.left(30), Engine.get_frames_per_second()])


func _kip_denet() -> void:
	var ev := str(ilk.get("phase"))
	if ev != kip_evre:
		if kip_evre != "" and kip != "erken":
			print("KB %s %.0f ISSIZ_ILERLEDI evre %s -> %s" % [bolum, t, kip_evre, ev])
		kip_evre = ev
		kip_sonuc = t
		kip_yaz = false
	if pl.frozen or pl.is_down or hud.is_faded() or hedef_ad == "":
		kip_sonuc = t
		kip_yaz = false
	for n in get_tree().get_nodes_in_group("is_durumu"):
		var no: int = n.get_instance_id()      # düğüm iş bitince silinir
		if not erken_is.has(no):
			erken_is[no] = [t, -1.0, "", str(n.get("ad"))]
			n.connect("kademe", func(i: int) -> void:
				kip_sonuc = t
				kip_yaz = false
				print("KB %s %.0f BOS_SONUC %s kademe %d" % [bolum, t, n.get("ad"), i]))
		var e: Array = erken_is[no]
		if kip == "erken" and e[1] < 0.0 and t - e[0] > 3.0 and not pl.frozen:
			e[1] = t
			e[2] = hedef_ad
			if not n.call("erken_bitir"):
				yaz("ERKEN_YOK", e[3])
				e[1] = INF
	for no in erken_is.keys():
		var e: Array = erken_is[no]
		if e[1] >= 0.0 and e[1] != INF:
			if hedef_ad != e[2] or pl.frozen:
				print("KB %s %.0f ERKEN_TAMAM %s: hedef %.1f sn sonra değişti" % [bolum, t, e[3], t - e[1]])
				e[1] = INF
			elif t - e[1] > 6.0:
				yaz("ERKEN_KALDI", "%s: dünya 6 sn önce bitti, hedef sürüyor" % e[3], e[3])
				e[1] = INF
	if kip != "erken" and not kip_yaz and t - kip_sonuc > 45.0:
		kip_yaz = true
		yaz("BOS_SONUCSUZ", "45 sn iş yapılmadı, dünyada görünen sonuç yok", hedef_ad)


func _hedef_denet() -> void:
	var ham: String = hud._objective.text.replace("\n", " ") if hud._objective_box.visible else ""
	var ad := ""
	for c in ham:
		if not c in "0123456789":
			ad += c
	var h: Variant = _hedef()
	var u := pl.global_position.distance_to(h) if h is Vector3 else -1.0
	if ad != hedef_ad:
		hedef_ad = ad
		hedef_t = t
		hedef_uzak = u
		hedef_yaz = 0
		e_say = 0
	if ad == "":
		return
	if pl.frozen or hud.is_faded() or davranis == "bekle":
		return
	if t - hedef_t > 60.0 * (hedef_yaz + 1):
		hedef_yaz += 1
		yaz("HEDEF60", "%d sn değişmedi; hedefe %.0f m (başta %.0f m)%s" % [int(t - hedef_t), u, hedef_uzak, ", İŞARET YOK" if u < 0.0 else ""], ad + str(hedef_yaz))
	var hd: Variant = hud.marker.target
	if typeof(hd) == TYPE_OBJECT and is_instance_valid(hd) and hd is Node3D and hd.is_inside_tree() and not hd.is_visible_in_tree():
		yaz("HEDEF_GIZLI", "işaret görünmeyen düğümü gösteriyor: " + Hud.audit_src(hd), ad)


func _gorunur(k: Node3D, nokta: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not cam.is_position_in_frustum(nokta) or cam.global_position.distance_to(nokta) > GORUS:
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, nokta, 0xFFFFFFFF, [pl.get_rid()])
	var c := cam.get_world_3d().direct_space_state.intersect_ray(q)
	if c.is_empty():
		return true
	return (c.position as Vector3).distance_to(nokta) < 0.7 or (is_instance_valid(k) and c.collider is Node and k.is_ancestor_of(c.collider))


const YUZ_YAKIN := 0.45      # birinin başı kameraya bu kadar yakınsa ekranı yüz kaplar (37o'da ekran bir azabın başının içindeydi)

func _kisi_denet(a: float) -> void:
	var simdi := {}
	var arasi := maxf(t - kisi_son, 0.05)      # ağır karede iki bakış arası uzar: koşan kişi sıçramış sayılmasın
	kisi_son = t
	var acik := a < 0.3 and not hud.is_faded() and t > 4.0
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var k := n as Node3D
		if k == null or simdi.has(k.get_instance_id()):
			continue
		var id := k.get_instance_id()
		var g := k.is_visible_in_tree()
		var p := k.global_position
		var e: Array = kisiler.get(id, [])
		var bilgi := "%s spk=%s %s" % [k.name if e.is_empty() else e[2], k.get_meta("spk", ""), Hud.audit_src(k).left(90)] if e.is_empty() or g != e[0] or p.distance_to(e[1]) > 1.2 else str(e[3])
		if acik and g and k.global_basis.y.y > 0.8 and (k.global_transform * Vector3(0, 1.6, 0)).distance_to(pl.camera.global_position) < YUZ_YAKIN:
			yaz("YUZ_KAMERADA", "%s, oyuncu %s, donuk=%s" % [bilgi, "yürüyor" if pl.horizontal_speed() > 0.5 else "duruyor", pl.frozen], "yuz" + str(id))
		if acik and kara_t < t - 1.5 and not e.is_empty():
			if g and not e[0] and _gorunur(k, p + Vector3(0, 1.2, 0)):
				yaz("KISI_BELIRDI", "%.0f m önde: %s" % [p.distance_to(pl.global_position), bilgi], bilgi)
			elif not g and e[0] and _gorunur(k, (e[1] as Vector3) + Vector3(0, 1.2, 0)):
				yaz("KISI_KAYBOLDU", "%.0f m önde: %s" % [(e[1] as Vector3).distance_to(pl.global_position), bilgi], bilgi)
			elif g and e[0] and p.distance_to(e[1]) > maxf(2.2, 14.0 * arasi) and _gorunur(k, p + Vector3(0, 1.2, 0)) and _gorunur(k, (e[1] as Vector3) + Vector3(0, 1.2, 0)):
				yaz("KISI_SICRADI", "%.1f m: %s" % [p.distance_to(e[1]), bilgi], bilgi)
		elif acik and kara_t < t - 1.5 and e.is_empty() and g and not kisiler.is_empty() and _gorunur(k, p + Vector3(0, 1.2, 0)):
			yaz("KISI_BELIRDI", "yeni kuruldu, %.0f m önde: %s" % [p.distance_to(pl.global_position), bilgi], bilgi)
		if acik and g and p.distance_to(pl.global_position) < HAVADA_UZAK:
			_kisi_havada(k, p, bilgi)
		simdi[id] = [g, p, k.name, bilgi]
	if acik and kara_t < t - 1.5:
		for id in kisiler:
			if not simdi.has(id) and kisiler[id][0] and _gorunur(null, (kisiler[id][1] as Vector3) + Vector3(0, 1.2, 0)):
				yaz("KISI_KAYBOLDU", "silindi, %.0f m önde: %s" % [(kisiler[id][1] as Vector3).distance_to(pl.global_position), kisiler[id][3]], str(kisiler[id][3]))
	kisiler = simdi


const HAVADA_UZAK := 30.0      # bu kadar yakındaki kişilerin ayağının altına bakılır (m)
const HAVADA_BOS := 1.0        # altındaki boşluk bundan çoksa havadadır (merdiven basamağı, alçak eşya sayılmaz)
const HAVADA_BAKIS := 3        # art arda bu kadar bakışta havadaysa yazılır (düşen, atlayan sayılmaz)
var havada := {}

## Havada yürüyen, duran kişi: ayağının altında HAVADA_BOS'tan yakın hiçbir şey yok. Tırmanan, taşınan, uçurulan işaretlidir, sayılmaz.
func _kisi_havada(k: Node3D, p: Vector3, bilgi: String) -> void:
	var id := k.get_instance_id()
	var ana := k.get_parent()
	for m in ["climber", "airborne", "no_ground", "carried"]:
		if k.has_meta(m) or (ana != null and ana.has_meta(m)):
			return
	if ana is Duelist and not ((ana as Duelist)._climb as Dictionary).is_empty():
		return
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -14, 0), 1)
	var bosluk := 0.0
	for i in 6:
		var c := k.get_world_3d().direct_space_state.intersect_ray(q)
		if c.is_empty():
			break      # altında hiç çarpışma yok (uzak ova): zemin bilinmez
		if c.collider is CharacterBody3D or k.is_ancestor_of(c.collider) or (ana != null and ana.is_ancestor_of(c.collider) and ana is Duelist):
			q.exclude = q.exclude + [(c.collider as CollisionObject3D).get_rid()]
			continue
		bosluk = p.y - (c.position as Vector3).y
		break
	if bosluk < HAVADA_BOS or _merdivende(p) or not _gorunur(k, p + Vector3(0, 1.2, 0)):
		havada.erase(id)
		return
	havada[id] = int(havada.get(id, 0)) + 1
	if havada[id] == HAVADA_BAKIS:
		var ek := ""
		if ana is Duelist:
			ek = " düellocu: durum=%d takım=%d yol=%d devir=%s" % [(ana as Duelist).state, (ana as Duelist).team, (ana as Duelist).path.size(), not (ana as Duelist).devir.is_empty()]
		yaz("KISI_HAVADA", "altı %.1f m boş, %.0f m önde, yer=%s işaret=%s%s: %s" % [bosluk, p.distance_to(pl.global_position), p.snappedf(0.1), k.get_meta_list(), ek, bilgi], bilgi)


## Merdivene yakın mı (tırmanan, inen): yatay uzaklığı merdivenin boyunca alınır, eğik merdivende de tutar
func _merdivende(p: Vector3) -> bool:
	for m in get_tree().get_nodes_in_group("ladder"):
		var l := m as Ladder
		if l == null or not l.is_inside_tree():
			continue
		var bas := l.global_position
		var son := l.global_transform * (Basis(Vector3.RIGHT, deg_to_rad(-l.tilt)) * Vector3(0, l.height, 0))
		if Geometry3D.get_closest_point_to_segment(p, bas, son).distance_to(p) < 1.2:
			return true
	return false


## Oyun sürerken eklenen ya da oynatılan eşya: hareket edip duran ama altında, yanında hiçbir şey olmayan havadadır
func _eklendi(n: Node) -> void:
	if ilk == null or t < 1.0 or not n is Node3D or n is Light3D or n is CPUParticles3D or n is GPUParticles3D or n is Camera3D or n is AudioStreamPlayer3D:
		return
	if n.get_parent() == ilk or (n is MeshInstance3D and n.get_parent() != null and n.get_parent().get_parent() == ilk and not n.get_parent() is Person):
		if esya.size() < 1500 and not n is Person and not n is Soldier:
			esya[n.get_instance_id()] = [Vector3.INF, 0, 0, false]


func _esya_denet() -> void:
	for id in esya.keys():
		var n := instance_from_id(id) as Node3D
		if n == null or not n.is_inside_tree() or n.is_queued_for_deletion():
			esya.erase(id)
			continue
		var e: Array = esya[id]
		if e[3] or not n.is_visible_in_tree():
			continue
		var p := n.global_position
		if e[0] == Vector3.INF or p.distance_to(e[0]) > 0.02:
			e[1] += 1
			e[2] = 0
		else:
			e[2] += 1
		e[0] = p
		if e[1] >= 2 and e[2] == 5 and p.distance_to(pl.global_position) < 45.0:
			var k := _kutu(n)
			if k.size == Vector3.ZERO or k.size.length() > 6.0:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = k.size + Vector3.ONE * 0.5
			q.shape = b
			q.transform = Transform3D(Basis.IDENTITY, k.get_center() - Vector3(0, 0.12, 0))
			var degen := false
			for c in pl.get_world_3d().direct_space_state.intersect_shape(q, 8):
				if not n.is_ancestor_of(c.collider) and c.collider != n:
					degen = true
			var alt := pl.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(k.get_center(), k.get_center() + Vector3(0, -12, 0)))
			if not degen and not alt.is_empty():      # altında hiç çarpışma yoksa (uzak ova) zemin bilinmez, sayılmaz
				var bosluk: float = k.position.y - (alt.position as Vector3).y
				if bosluk > 0.35:
					e[3] = true
					yaz("HAVADA", "%s %s boy %s, altı %.1f m boş (%s)" % [Hud.audit_src(n).left(100), p.snappedf(0.1), k.size.snappedf(0.1), bosluk, (alt.collider as Node).name], str(n.name).rstrip("0123456789") + str(k.size.snappedf(0.2)))


func _kutu(n: Node3D) -> AABB:
	var r := AABB()
	var ilk_m := true
	for m in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		var g := m as MeshInstance3D
		if g.mesh == null or not g.is_visible_in_tree():
			continue
		var b := g.global_transform * g.get_aabb()
		r = b if ilk_m else r.merge(b)
		ilk_m = false
	return r
