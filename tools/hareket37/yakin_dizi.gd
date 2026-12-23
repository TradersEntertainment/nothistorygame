extends Node
## Hareket şeridi (görsel denetim aracı; YALNIZ deneme projesinde, yalnız YAKINDIZI=<klasör> ortamıyla açılır; ortam yoksa
## ilk karede kendini siler, oyuna hiçbir etkisi yok). Tek kare hareket kusurunu göstermez: seçilen kişinin
##   konus: konuştuğu replik başında (HUD simdiki satırı ya da talking yükselişi),
##   yuru : yürümeye başladığında (1. dizi) ve 1,5 sn'dir yürürken (2. dizi),
##   bos  : 1,2 sn'dir boşta dururken (konuşmuyor, kıpırdamıyor)
## N kare, oyun DURMADAN, 1/FPS oyun-zamanı aralıkla alınır. Her açı (YakinKare'nin açı hesabı: oyun = oyuncunun bakış
## yönünden 1,6 m, on34, yan) ayrı bir SubViewport kamerasıdır (aynı dünya, aynı ışık); oyuncu kamerası hiç yerinden
## oynamaz. Kişi+an başına en çok 2 dizi. Kareler JPG: <klasör>/kare/<bolum>_<kisi>_<an>/<aci>_<kk>.jpg + meta.json;
## şerit montajı (4x3) /root/is/w18/arac/serit.py ile.
## Ortam: DIZI_KIM (virgüllü alt dize süzgeci: spk, yüz, model adı, düğüm adı; boş = herkes), DIZI_N=12, DIZI_FPS=15,
## DIZI_ACI=oyun,on34,yan (+ekran: oyuncunun gerçek karesinden kişinin çevresi), DIZI_AN=konus,yuru,bos, DIZI_BOLUM (dosya
## adı), DIZI_MESAFE=12 (oyuncu kamerasından en çok; DIZI_KIM verilince 40), DIZI_BOY=640x480, DIZI_ZAMAN=sabit|gercek
## (sabit: xvfb yavaşsa çekim süresince Engine.time_scale düşürülür ki iki kare arası oyun zamanı 1/FPS olsun),
## DIZI_SEYREK1=1 (çekilen kişinin iskelet seyreltmesi çekim boyunca 1: yakından gören oyuncunun gördüğü), DIZI_KONUS_GEC=0.

var dir := ""
var kim: PackedStringArray = []
var N := 12
var FPS := 15.0
var _fps0 := 0.0
var acilar: PackedStringArray = []
var anlar: PackedStringArray = []
var mesafe := 12.0
var boy := Vector2i(640, 480)
var zaman_kip := "adim"     # adim | sabit | gercek
var seyrek1 := true
var konus_gec := 0.0
var bolum := ""

var _durum := {}          # iid -> durum sözlüğü
var _adlar := {}          # iid -> dosya adı
var _ad_say := {}
var _kisiler: Array = []
var _tara_t := 0.0
var _hud: Node = null
var _hud_t0 := -1
var _aktif := false
var _hedef: Node3D = null
var _subs: Array = []     # [aci, SubViewport, Camera3D]
var _cap_t := 0.0
var _cap_k := 0
var _al := false
var _ts0 := 1.0
var _ts_ben := -1.0
var _real_us := 0
var _real_dt := 1.0 / 15.0
var _gorevler: Array = []
var _saat := 0.0
var _sayac := {}          # "iid|an" -> kaç dizi
var _bekleyen: Array = []
var _hedef_an := ""
var _iptal := false
var _toplam := 0
var toplam_en_cok := 40
var ana3d_kapat := true
var _fiz0 := 60
var _fiz_ben := -1
var _adim0 := -1
var _adim_ben := -1
var _son_delta := 0.0
var _nabiz_us := 0
var _nabiz_saat := 0.0
var _nabiz_fiz := 0
var _nabiz_kare := 0
var _durdu_kare := 0
var _fiz_t := 0.0
# Örtme: hedefle bir kamera arasına giren başka kişi (10a: iç oğlanı yürürken Nihat önünden geçiyordu) yalnız o kameradan
# gizlenir: o kişinin ağları çekim boyunca ayrı görüntü katmanına alınır (bit 11: ana kamera, 12+i: i. alt kamera); hedefe
# dokunulmaz, oyun mantığı (görünürlük) değişmez. Karede "ortu" alanı kimin hangi açıda gizlendiğini yazar.
const ORTU_ANA := 1 << 11
const ORTU_KAM := 12
var ortu_gizle := true
var uzak := 60.0
var _iptal_neden := ""
var _ortu_aday: Array = []   # [kisi, [GeometryInstance3D...]]
var _ortu_esk := {}          # GeometryInstance3D -> asıl layers
var _ortu_kare: Array = []
# Duvar: kamera ile odak arasında sahne çarpışması (bölme, duvar) varsa açı aynalanır (ilk karede seçilir, dizi boyunca
# sabit) ya da kamera odağa yaklaştırılır (3'te Müfide bölmesinin içinde: on34/yan kareleri duvar ve dış karanlık)
var _aci_ayna := {}
var _aci_duvar := {}
var _aci_don := {}
var _son_carpan := ""
var _kam_not: Array = []


func _ready() -> void:
	if not OS.has_environment("YAKINDIZI"):
		queue_free()
		return
	dir = OS.get_environment("YAKINDIZI")
	DirAccess.make_dir_recursive_absolute(dir.path_join("kare"))
	var k := OS.get_environment("DIZI_KIM").strip_edges().to_lower()
	if k != "":
		kim = k.split(",", false)
	N = maxi(1, int(OS.get_environment("DIZI_N"))) if OS.has_environment("DIZI_N") else 12
	FPS = maxf(1.0, float(OS.get_environment("DIZI_FPS"))) if OS.has_environment("DIZI_FPS") else 15.0
	acilar = (OS.get_environment("DIZI_ACI") if OS.has_environment("DIZI_ACI") else "oyun,on34,yan").split(",", false)
	anlar = (OS.get_environment("DIZI_AN") if OS.has_environment("DIZI_AN") else "konus,yuru,bos").split(",", false)
	mesafe = float(OS.get_environment("DIZI_MESAFE")) if OS.has_environment("DIZI_MESAFE") else (40.0 if not kim.is_empty() else 12.0)
	if OS.has_environment("DIZI_BOY"):
		var b := OS.get_environment("DIZI_BOY").split("x")
		if b.size() == 2:
			boy = Vector2i(int(b[0]), int(b[1]))
	# adim (varsayılan): çekimde kare başına fizik adımı sınırı 60/FPS'e iner (Engine.max_physics_steps_per_frame); motor
	# süreç adımını da bu sınıra kırpar: xvfb'de her kare tam 1/FPS oyun zamanı, her fizik adımı 1/60 (15 FPS'te oynayan
	# oyuncu gibi). sabit: Engine.time_scale ile (eski). gercek: dokunulmaz (xvfb'de kareler 0,1-0,13 sn arayla)
	# kare (G43): oyun "--fixed-fps 60" ile her kare 1/60 sn ilerler (oyuncunun gördüğü akış); ana görüntünün 3B çizimi baştan
	# kapalı, alt kameralar yalnız alınacak karede çizer. Öbür kiplerde çekimden önceki kareler 0,1-0,2 sn'lik adımlarla
	# ilerliyor, kök sıçrıyor, şeridin başı o sıçramayı gösteriyordu (12 Nihat: gövde kökün 30 cm gerisinde)
	zaman_kip = OS.get_environment("DIZI_ZAMAN") if OS.get_environment("DIZI_ZAMAN") in ["adim", "sabit", "gercek", "kare"] else "adim"
	seyrek1 = OS.get_environment("DIZI_SEYREK1") != "0"
	konus_gec = float(OS.get_environment("DIZI_KONUS_GEC")) if OS.has_environment("DIZI_KONUS_GEC") else 0.0
	toplam_en_cok = int(OS.get_environment("DIZI_TOPLAM")) if OS.has_environment("DIZI_TOPLAM") else 40
	ortu_gizle = OS.get_environment("DIZI_ORTU") != "0"
	# Alt kameraların uzak düzlemi: yakın çekimde 60 m ötesi gerekmiyor; büyük sahnede (43o surlar, ordu) her açı bütün
	# sahneyi ve gölge geçişini yeniden çiziyordu (xvfb'de kare 7 sn)
	uzak = float(OS.get_environment("DIZI_UZAK")) if OS.has_environment("DIZI_UZAK") else 60.0
	# Çekim sürerken ana görüntünün 3B çizimi kapanır (xvfb'de kare süresi yarıya iner; yavaş çekimde duvar saatiyle
	# süren replik çekim bitmeden kapanmasın). "ekran" açısı istenirse ana görüntü çizilmeye devam eder.
	ana3d_kapat = OS.get_environment("DIZI_ANA3D") != "1" and not "ekran" in acilar
	if zaman_kip == "kare":
		get_tree().root.disable_3d = true
	bolum = OS.get_environment("DIZI_BOLUM")
	if bolum == "":
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--chapter="):
				bolum = a.substr(10)
	if bolum == "":
		bolum = "x"
	# En son işlenen düğüm: kamera, kişinin o karedeki son yerine ve pozuna göre konur
	process_priority = 1000000
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("YAKINDIZI acik dir=%s kim=%s N=%d fps=%.1f aci=%s an=%s mesafe=%.0f boy=%s zaman=%s" % [dir, ",".join(kim), N, FPS,
		",".join(acilar), ",".join(anlar), mesafe, str(boy), zaman_kip])


func _process(delta: float) -> void:
	var simdi := Time.get_ticks_usec()
	if _real_us > 0:
		_real_dt = lerpf(_real_dt, (simdi - _real_us) / 1e6, 0.5)
	_real_us = simdi
	_nabiz(simdi)
	if get_tree().paused:
		_durdu_kare += 1
		return
	_saat += delta
	_son_delta = delta
	if _aktif:
		_cekim_adim(delta)
	_tara_t -= delta
	if _tara_t <= 0.0:
		_tara_t = 0.5
		_tara()
	var aday := _tetik()
	if _aktif:
		# Çekim sürerken başlayan replik kaybolmasın: ilk konuşma adayı sıraya (çekim bitince, hâlâ konuşuyorsa başlar)
		for a in aday:
			if a[0] == 0 and _bekleyen.is_empty() and not (a[1] == _hedef and _hedef_an.begins_with("konus")) \
					and int(_sayac.get("%d|konus" % (a[1] as Node3D).get_instance_id(), 0)) < 2:
				_bekleyen = [a[1], a[3], _saat]
				# Replik başı önceliklidir: süren yürüme/boşta çekimi bırakılır (sonra yeniden alınabilir)
				if not _hedef_an.begins_with("konus"):
					_iptal = true
		return
	if _bekleyen.size() == 3:
		var bk: Node3D = _bekleyen[0]
		var gec: float = _saat - float(_bekleyen[2])
		var notu: String = _bekleyen[1]
		_bekleyen = []
		if is_instance_valid(bk) and _konusuyor(bk) and gec < 2.0:
			aday.push_front([0, bk, "konus", "%s (sirada %.2fsn)" % [notu, gec]])
	_sec(aday)


## Çekimde fizik adımlarının topladığı oyun zamanı (karede süreç zamanıyla karşılaştırılır: "ft" ~ "t" olmalı)
func _physics_process(delta: float) -> void:
	if _aktif and not _subs.is_empty():
		_fiz_t += delta


## Adayları tazeler: görünür kişi/asker, süzgece uyan, oyuncu kamerasına yakın
func _tara() -> void:
	if _hud == null or not is_instance_valid(_hud):
		_hud = get_tree().get_first_node_in_group("hud")
	var kam := get_viewport().get_camera_3d()
	_kisiler.clear()
	# Hikmet ayrı sınıf (scripts/npc/hikmet.gd), "persons" değil "persons_hikmet" grubunda (HUD.find_speaker da öyle arar)
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers") \
			+ get_tree().get_nodes_in_group("persons_hikmet"):
		var c := n as Node3D
		if c == null or not c.is_inside_tree() or not c.is_visible_in_tree() or c.get("rig") == null:
			continue
		if kam != null and kam.global_position.distance_to(c.global_position) > mesafe:
			continue
		if not kim.is_empty() and not _uyar(c):
			continue
		_kisiler.append(c)


func _uyar(c: Node3D) -> bool:
	var g := c.get_node_or_null("GDeri")
	var s := "%s|%s|%s|%s|%s" % [str(c.get_meta("spk", "")), str(c.get_meta("speaker", "")), str(c.get("face_id")),
		str(g.get("ad")) if g != null else "", c.name]
	s = s.to_lower()
	for k in kim:
		if k in s:
			return true
	return false


## Dosya adı: spk (SPK_ öneki atılır) > yüz > model adı + sıra
func _ad(c: Node3D) -> String:
	var iid := c.get_instance_id()
	if _adlar.has(iid):
		return _adlar[iid]
	var a := str(c.get_meta("spk", c.get_meta("speaker", "")))
	if a.begins_with("SPK_"):
		a = a.substr(4)
	a = a.to_lower()
	if a == "" and str(c.get("face_id")) not in ["", "<null>"]:
		a = str(c.get("face_id"))
	if a == "" and c.is_in_group("persons_hikmet"):
		a = "hikmet"
	if a == "":
		var g := c.get_node_or_null("GDeri")
		a = str(g.get("ad")) if g != null else str(c.name)
		var n: int = _ad_say.get(a, 0) + 1
		_ad_say[a] = n
		a = "%s-%d" % [a, n]
	a = a.replace(" ", "").replace("/", "-").replace("_", "-")
	_adlar[iid] = a
	return a


func _konusuyor(c: Node3D) -> bool:
	if c.get("talking") == true:
		return true
	if _hud != null and is_instance_valid(_hud) and _hud.get("line_open") == true:
		var s = _hud.get("simdiki")
		if s is Dictionary and s.get("kisi") == c:
			return true
	return false


func _tetik() -> Array:
	# Yeni replik (HUD): konuşan kişi aday listesindeyse
	var hud_kisi: Node3D = null
	if _hud != null and is_instance_valid(_hud):
		var s = _hud.get("simdiki")
		if s is Dictionary and int(s.get("t0", -1)) != _hud_t0:
			_hud_t0 = int(s.get("t0", -1))
			var kk = s.get("kisi")
			if kk is Node3D and is_instance_valid(kk):
				hud_kisi = kk
	var aday: Array = []    # [oncelik, kisi, an, not]
	for c in _kisiler:
		if not is_instance_valid(c) or not c.is_inside_tree():
			continue
		var iid: int = c.get_instance_id()
		var d: Dictionary = _durum.get(iid, {})
		if d.is_empty():
			d = {"konus": false, "yuru_t": -1.0, "bos_t": -1.0, "son_bos": -1e9, "yuru2": false, "v": 0.0, "is": "", "don": 0.0}
			_durum[iid] = d
		var konus := _konusuyor(c)
		var rg = c.get("rig")
		var v: float = rg.speed if rg != null else 0.0
		# a) replik başı
		var kbas: bool = (c == hud_kisi) or (konus and not d["konus"])
		d["konus"] = konus
		if kbas and "konus" in anlar:
			aday.append([0, c, "konus", _hud_satir() if c == hud_kisi else "talking"])
		# b) yürüme: başlangıç (hız 0,2'yi geçti) ve 1,5 sn sürmüş yürüyüş
		if v > 0.2:
			if d["yuru_t"] < 0.0:
				d["yuru_t"] = _saat
				d["yuru2"] = false
				if "yuru" in anlar:
					aday.append([1, c, "yuru", "baslangic v=%.2f" % v])
			elif not d["yuru2"] and _saat - d["yuru_t"] > 1.5 and v > 0.35 and "yuru" in anlar:
				aday.append([1, c, "yuru", "yururken v=%.2f" % v])
		elif v < 0.1:
			d["yuru_t"] = -1.0
		# G43: durma (en az 0,5 sn yürümüş kişi hızını yitirirken), yerinde dönme, oturma/kalkma (iş değişimi)
		var isi := str(rg.activity) if rg != null else ""
		var gd: Node = c.get_node_or_null("GDeri")
		var vk := _hiz(c).length()
		if "dur" in anlar and vk < d["v"] * 0.85 and d["v"] > 0.7 and v < d["v"] * 0.5 and d["yuru_t"] >= 0.0 and _saat - d["yuru_t"] > 0.5:
			aday.append([0.5, c, "dur", "durma v=%.2f" % d["v"]])
			d["v"] = 0.0
		d["v"] = maxf(vk, float(d["v"]) * 0.97)
		var ofs: float = absf(float(gd.get("_don_ofs"))) if gd != null and gd.get("_don_ofs") != null else 0.0
		if "don" in anlar and ofs > 0.5 and float(d["don"]) <= 0.5 and vk < 0.3:
			aday.append([0.5, c, "don", "donme %.0f" % rad_to_deg(ofs)])
		d["don"] = ofs
		if "is" in anlar and isi != d["is"] and (isi in Rig.SEATED or d["is"] in Rig.SEATED):
			aday.append([0.5, c, "is", "%s>%s" % [d["is"], isi]])
		d["is"] = isi
		# c) boşta: konuşmuyor, kıpırdamıyor, 1,2 sn
		if v < 0.1 and not konus:
			if d["bos_t"] < 0.0:
				d["bos_t"] = _saat
			elif _saat - d["bos_t"] > 1.2 and _saat - d["son_bos"] > 8.0 and "bos" in anlar:
				aday.append([2, c, "bos", "bos %.1fsn" % (_saat - d["bos_t"])])
		else:
			d["bos_t"] = -1.0
	return aday


func _sec(aday: Array) -> void:
	if aday.is_empty():
		return
	aday.sort_custom(func(a, b): return a[0] < b[0])
	for a in aday:
		var c: Node3D = a[1]
		# Bölüm sınırı yalnız yürüme/boşta dizilerine: replik başı hiç sınıra takılmaz (3'te 33 kişinin boşta dizisi sınırı
		# doldurup sonraki replikleri engelliyordu)
		if a[2] != "konus" and _toplam >= toplam_en_cok:
			continue
		var key := "%d|%s" % [c.get_instance_id(), a[2]]
		var n: int = _sayac.get(key, 0)
		if n >= 2:
			continue
		_sayac[key] = n + 1
		var d: Dictionary = _durum[c.get_instance_id()]
		if a[2] == "yuru" and str(a[3]).begins_with("yururken"):
			d["yuru2"] = true
		if a[2] == "bos":
			d["son_bos"] = _saat
		_basla(c, a[2] if n == 0 else "%s%d" % [a[2], n + 1], str(a[3]))
		return


func _hud_satir() -> String:
	var s = _hud.get("simdiki") if _hud != null and is_instance_valid(_hud) else null
	return str(s.get("anahtar", "")) if s is Dictionary else ""


func _basla(c: Node3D, an: String, notu: String) -> void:
	_aktif = true
	_iptal = false
	if not an.begins_with("konus"):
		_toplam += 1
	_hedef = c
	_hedef_an = an
	_cek(c, an, notu)


## Çekim: N kare, her karede her açının görüntüsü; oyun durmaz
func _cek(c: Node3D, an: String, notu: String) -> void:
	var ad := _ad(c)
	# Duran ve konuşan kişi 0,7 sn'de heykel gibi okunuyordu: nefes ve ağırlık aktarımı görünsün diye üç kat seyrek (kare kipinde)
	if _fps0 <= 0.0:
		_fps0 = FPS
	FPS = _fps0 / 3.0 if zaman_kip == "kare" and (an.begins_with("bos") or an.begins_with("konus")) else _fps0
	var klasor := dir.path_join("kare").path_join("%s_%s_%s" % [bolum, ad, an])
	DirAccess.make_dir_recursive_absolute(klasor)
	var meta := {"bolum": bolum, "kisi": ad, "an": an, "not": notu, "N": N, "fps": FPS, "acilar": Array(acilar),
		"spk": str(c.get_meta("spk", "")), "model": "", "kareler": [], "saat0": _saat, "zaman": zaman_kip}
	var g := c.get_node_or_null("GDeri")
	if g != null:
		meta["model"] = str(g.get("ad"))
	if an.begins_with("konus") and konus_gec > 0.0:
		await get_tree().create_timer(konus_gec, false).timeout
	print("YAKINDIZI basla %s %s %s (%s) t=%.2f" % [bolum, ad, an, notu, _saat])
	var root := get_tree().root
	var eski := get_viewport().get_camera_3d()
	# Oyuncunun gölge gövdesi ve kameraya bağlı birinci şahıs eşyaları yakın açılarda görünmesin (YakinKare ile aynı)
	var gizli: Array = []
	for s in root.find_children("ShadowBody", "Node3D", true, false):
		if (s as Node3D).visible:
			(s as Node3D).visible = false
			gizli.append(s)
	_subs.clear()
	for aci in acilar:
		if aci == "ekran":
			_subs.append([aci, null, null])
			continue
		var sv := SubViewport.new()
		sv.size = boy
		if aci == "ayakyan":
			# Diz altı: yürüyenin yolu boyunca yatık kadraj
			var ew := _yol_boyu(c) + 1.0
			if ew * boy.y / boy.x > 0.75:
				sv.size = Vector2i(int(boy.x * 1.6), int(boy.x * 1.6 * 0.72 / ew))
		sv.msaa_3d = root.msaa_3d
		sv.screen_space_aa = root.screen_space_aa
		sv.positional_shadow_atlas_size = root.positional_shadow_atlas_size
		sv.render_target_update_mode = SubViewport.UPDATE_DISABLED if zaman_kip == "kare" else SubViewport.UPDATE_ALWAYS
		sv.audio_listener_enable_3d = false
		var kam := Camera3D.new()
		kam.fov = 38.0
		kam.near = 0.05
		kam.far = uzak
		kam.cull_mask &= ~(1 << 18)
		kam.cull_mask &= ~(ORTU_ANA | (7 << ORTU_KAM))
		kam.cull_mask |= 1 << (ORTU_KAM + _subs.size())
		if eski != null:
			kam.environment = eski.environment
			kam.attributes = eski.attributes
		sv.add_child(kam)
		add_child(sv)
		kam.current = true
		_subs.append([aci, sv, kam])
	_ortu_kur(c)
	_aci_ayna.clear()
	_aci_duvar.clear()
	_sabit.clear()
	var ana3d0 := root.disable_3d
	if ana3d_kapat:
		root.disable_3d = true
	_cap_t = -1.0
	_cap_k = 0
	_ts0 = Engine.time_scale
	_ts_ben = -1.0
	_fiz0 = Engine.physics_ticks_per_second
	_fiz_ben = -1
	_adim0 = Engine.max_physics_steps_per_frame
	_adim_ben = -1
	var duvar0 := Time.get_ticks_msec()
	_cekim_adim(0.0)
	var kareler: Array = []
	var resimler: Array = []    # [yol, Image]
	var bos_kare := 0
	while _cap_k < N and is_instance_valid(c) and c.is_inside_tree() and not _iptal:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(c) or not c.is_inside_tree() or _iptal:
			break
		if not _al:
			bos_kare += 1
			continue
		_al = false
		var k := _cap_k
		_cap_k += 1
		for s in _subs:
			var img: Image = null
			if s[1] == null:
				img = _ekran(c)
			else:
				img = (s[1] as SubViewport).get_texture().get_image()
			if img != null and not img.is_empty():
				resimler.append([klasor.path_join("%s_%02d.jpg" % [s[0], k]), img])
		kareler.append(_olc(c, k))
		# Yürüme dizisinde kişi 5 karede (~0,3 sn) yerinden kıpırdamadıysa hız sahtedir (ışınlanma/yerleştirme sonrası
		# rig.speed tepesi, yürüyüş sonu sönümü): dizi bırakılır, hak geri verilir
		if an.begins_with("yuru") and k == 4 and kareler[0].has("p") and kareler[4].has("p"):
			var q0: Array = kareler[0]["p"]
			var q4: Array = kareler[4]["p"]
			if Vector2(float(q4[0]) - float(q0[0]), float(q4[2]) - float(q0[2])).length() < 0.03:
				_iptal = true
				_iptal_neden = "yerinde: konum sabit, v=%.2f" % float(kareler[0]["v"])
				break
	# Toparla: kameralar kalkar, gizlenenler geri gelir, zaman ölçeği geri
	for s in _subs:
		if s[1] != null:
			(s[1] as SubViewport).queue_free()
	_subs.clear()
	for s in gizli:
		if is_instance_valid(s):
			s.visible = true
	_ortu_birak()
	if _ts_ben >= 0.0 and is_equal_approx(Engine.time_scale, _ts_ben):
		Engine.time_scale = _ts0
	_ts_ben = -1.0
	if _fiz_ben > 0 and Engine.physics_ticks_per_second == _fiz_ben:
		Engine.physics_ticks_per_second = _fiz0
	_fiz_ben = -1
	if _adim_ben > 0 and Engine.max_physics_steps_per_frame == _adim_ben:
		Engine.max_physics_steps_per_frame = _adim0
	_adim_ben = -1
	if ana3d_kapat:
		root.disable_3d = ana3d0
	var duvar := (Time.get_ticks_msec() - duvar0) / 1000.0
	if _iptal:
		_sayac["%d|%s" % [c.get_instance_id() if is_instance_valid(c) else 0, an.rstrip("0123456789")]] = \
			maxi(0, int(_sayac.get("%d|%s" % [c.get_instance_id() if is_instance_valid(c) else 0, an.rstrip("0123456789")], 1)) - 1)
		if not an.begins_with("konus"):
			_toplam -= 1
		print("YAKINDIZI iptal %s %s %s (%s) kare=%d" % [bolum, ad, an, _iptal_neden if _iptal_neden != "" else "replik basi oncelikli", kareler.size()])
		_iptal_neden = ""
		_hedef = null
		_iptal = false
		_aktif = false
		return
	meta["duvar_sn"] = duvar
	meta["kareler"] = kareler
	# Kişinin gerçek yer değiştirmesi (rig.speed ışınlanma/yerleştirme sonrası da yükselir: 10a Fatih "yuru" yerinde kaldı)
	if kareler.size() >= 2 and kareler[0].has("p") and kareler[-1].has("p"):
		var pa: Array = kareler[0]["p"]
		var pb: Array = kareler[-1]["p"]
		var yer := Vector2(float(pb[0]) - float(pa[0]), float(pb[2]) - float(pa[2])).length()
		meta["yer_m"] = snappedf(yer, 0.01)
		if an.begins_with("yuru") and yer < 0.05:
			meta["not"] = str(meta["not"]) + " | YERINDE: konum sabit, hiz sahte"
			print("YAKINDIZI yerinde %s %s %s (rig.speed yuksek, konum %.2f m)" % [bolum, ad, an, yer])
	meta["atlanan_kare"] = bos_kare
	var yol := klasor.path_join("meta.json")
	var mj := JSON.stringify(meta, " ")
	var id := WorkerThreadPool.add_task(_kaydet.bind(resimler, yol, mj), false, "yakin_dizi kaydet")
	_gorevler.append(id)
	print("YAKINDIZI bitti %s %s %s kare=%d atlanan=%d t=%.2f duvar=%.1fsn" % [bolum, ad, an, kareler.size(), bos_kare, _saat, duvar])
	_hedef = null
	_aktif = false


static func _kaydet(resimler: Array, yol: String, mj: String) -> void:
	for r in resimler:
		(r[1] as Image).save_jpg(r[0], 0.92)
	var f := FileAccess.open(yol, FileAccess.WRITE)
	if f != null:
		f.store_string(mj)
		f.close()


## Çekim sürerken her kare (en son işlenen düğüm): kameraları kişiye göre koy, bu karenin alınıp alınmayacağına karar ver,
## xvfb yavaşsa bir sonraki karenin oyun zamanı adımı 1/FPS olsun diye zaman ölçeğini ayarla
func _cekim_adim(delta: float) -> void:
	if not is_instance_valid(_hedef) or _subs.is_empty():
		_al = false
		return
	if _cap_t < 0.0:
		_cap_t = 0.0
		_fiz_t = 0.0
	else:
		_cap_t += delta
	if seyrek1:
		var g := _hedef.get_node_or_null("GDeri")
		if g != null and g.get("_seyrek") != null and int(g.get("_seyrek")) > 1:
			g.set("_seyrek", 1)
			g.set("_seyrek_t", 0.5)
	_yerlestir_hepsi()
	_al = _cap_t + 0.25 / FPS >= _cap_k / FPS
	if zaman_kip == "kare" and _al:
		for s in _subs:
			if s[1] != null:
				(s[1] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	if zaman_kip == "adim":
		# Kademeli (8 -> 6 -> 4): adım bir karede yarıya inince hız ölçümü (Rig.speed: önceki karenin yer değişimi / bu
		# karenin adımı) sıçrıyor, yürüyen kişi bir an "run"a geçiyordu
		var hedef_s := maxi(1, roundi(Engine.physics_ticks_per_second / FPS))
		var simdi_s := _adim_ben if _adim_ben > 0 else Engine.max_physics_steps_per_frame
		var yeni := maxi(hedef_s, mini(simdi_s, int(floor(simdi_s / 1.25))))
		Engine.max_physics_steps_per_frame = yeni
		_adim_ben = yeni
	elif zaman_kip == "sabit":
		if _ts_ben >= 0.0 and not is_equal_approx(Engine.time_scale, _ts_ben):
			_ts0 = Engine.time_scale      # oyun kendisi değiştirdi (ör. bölüm hızlandırması)
		var hedef_ts := clampf((1.0 / FPS) / maxf(_real_dt, 1e-4), 0.02, 1.0) * _ts0
		# Yumuşak geçiş: kare adımı bir karede 3-4 kat küçülünce (0,25 -> 0,067 sn) hız ölçümü (Rig.speed: önceki karenin
		# yer değişimi / bu karenin adımı; tween kişiyi Rig'den sonra yürütür) o kat sıçrıyor, yürüyen kişi "run"a geçiyordu
		# (s1 10a Nihat v=2,06). Kare başına en çok %25 değişir; ilk kareler daha seyrek aralıklı olur (t yazılı)
		var onceki := _ts_ben if _ts_ben > 0.0 else minf(_ts0, _son_delta / maxf(_real_dt, 1e-4))
		hedef_ts = clampf(hedef_ts, onceki / 1.25, onceki * 1.25)
		Engine.time_scale = hedef_ts
		_ts_ben = hedef_ts
		# Fizik adımı da oyun zamanında 1/60 kalsın: adım sayısı gerçek süreden hesaplanır (kare başına en çok 8); yavaş
		# karede sınır aşılınca Walker'ın yürüttüğü kişi süreç zamanına göre geri kalıyor, hız düşük ölçülüyordu
		if _fiz_ben > 0 and Engine.physics_ticks_per_second != _fiz_ben:
			_fiz0 = Engine.physics_ticks_per_second
		var f := clampi(roundi(_fiz0 * hedef_ts / maxf(_ts0, 1e-4)), 1, _fiz0)
		Engine.physics_ticks_per_second = f
		_fiz_ben = f


## Beş saniyede bir (duvar saati): oyun zamanı, zaman ölçeği, kare süresi, kare başına fizik adımı, durdu mu
func _nabiz(simdi: int) -> void:
	if _nabiz_us == 0:
		_nabiz_us = simdi
		_nabiz_saat = _saat
		_nabiz_fiz = Engine.get_physics_frames()
		_nabiz_kare = Engine.get_process_frames()
		return
	if simdi - _nabiz_us < 5000000:
		return
	var dw := (simdi - _nabiz_us) / 1e6
	var dk := maxi(1, Engine.get_process_frames() - _nabiz_kare)
	print("YAKINDIZI nabiz duvar=%.1f oyun=%.2f kare=%d durdu=%d fiz/kare=%.2f ts=%.2f fiz_hz=%d adim=%d kare_sn=%.3f aktif=%s" % [dw,
		_saat - _nabiz_saat, dk, _durdu_kare, float(Engine.get_physics_frames() - _nabiz_fiz) / dk, Engine.time_scale,
		Engine.physics_ticks_per_second, Engine.max_physics_steps_per_frame, dw / dk, str(_aktif)])
	_durdu_kare = 0
	_nabiz_us = simdi
	_nabiz_saat = _saat
	_nabiz_fiz = Engine.get_physics_frames()
	_nabiz_kare = Engine.get_process_frames()


## YakinKare._yerlestir'in açı hesabı (ofs kişinin yönünde, odaktan)
func _kam_yer(ofs: Vector3) -> Vector3:
	var gb := _hedef.global_basis.orthonormalized()
	return YakinKare._odak(_hedef) + gb.x * ofs.x + Vector3.UP * ofs.y + gb.z * ofs.z


## a'dan b'ye sahnede boş mesafe (kişi, asker, oyuncu, at gövdeleri sayılmaz: onları örtme katmanı halleder)
func _bos_mesafe(a: Vector3, b: Vector3) -> float:
	var w := get_viewport().world_3d
	if w == null:
		return a.distance_to(b)
	var ss := w.direct_space_state
	if ss == null:
		return a.distance_to(b)
	var haric: Array[RID] = []
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(a, b)
		q.exclude = haric
		var r := ss.intersect_ray(q)
		if r.is_empty():
			return a.distance_to(b)
		var co = r.get("collider")
		if co is Node and _kisi_parcasi(co):
			haric.append(r["rid"])
			continue
		_son_carpan = str((co as Node).get_path()) if co is Node else str(co)
		return a.distance_to(r["position"])
	return a.distance_to(b)


## Odağın çevresindeki görünen çarpışmasız eşya (kişi değil): odağı içine almayan ağ kutuları
func _engeller(o: Vector3, r: float) -> Array:
	var out: Array = []
	for g in get_tree().current_scene.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or m.global_position.distance_to(o) > r + 4.0 or _kisi_parcasi(m):
			continue
		var kutu := m.get_aabb()
		if kutu.size.length() * m.global_basis.get_scale().x < 0.25 or kutu.grow(0.05).has_point(m.global_transform.affine_inverse() * o):
			continue
		out.append([m.global_transform.affine_inverse(), kutu])
	return out


static func _kapali(engel: Array, a: Vector3, b: Vector3) -> bool:
	for e: Array in engel:
		var k: AABB = e[1]
		if k.intersects_segment((e[0] as Transform3D) * a, (e[0] as Transform3D) * b):
			return true
	return false


static func _kisi_parcasi(n: Node) -> bool:
	var p := n
	while p != null:
		if p.is_in_group("persons") or p.is_in_group("soldiers") or p.is_in_group("player") \
				or p.is_in_group("persons_hikmet") or p is Horse:
			return true
		p = p.get_parent()
	return false


## G43: tamyan (yandan tam boy) ve ayakyan (yandan diz altı) DÜNYAYA SABİT kameradır: çekimin başında kişinin gidiş yönüne dik,
## yolunun ortasına kurulur ve kıpırdamaz; basan taban karede yerinde kalmıyorsa kayıyordur
var _sabit := {}

func _hiz(c: Node3D) -> Vector3:
	var g := c.get_node_or_null("GDeri")
	var v: Vector3 = g.get("_vel34") if g != null and g.get("_vel34") is Vector3 else Vector3.ZERO
	return Vector3(v.x, 0.0, v.z)


func _yol_boyu(c: Node3D) -> float:
	return minf(_hiz(c).length() * (N - 1) / FPS, 4.0)


## Ayağın o yanında, kesme düzlemiyle kişi arasında duran görünür ağ var mı (kişi, zemin ve geniş kabuklar sayılmaz)
func _ag_engel(o: Vector3, y: Vector3, u: float) -> int:
	var say := 0
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if not m.is_visible_in_tree() or m.mesh == null or m.global_position.distance_squared_to(o) > 400.0 or _kisi_parcasi(m):
			continue
		var k := m.global_transform * m.get_aabb()
		if k.size.x > 6.0 or k.size.z > 6.0 or k.end.y < o.y:
			continue
		if k.has_point(o):
			if (k.get_center() - o).dot(y) > 0.05:
				say += 2
		elif k.intersects_segment(o, o + y * u) or k.intersects_segment(o, o + y * u + Vector3.UP * 0.15):
			say += 2
		elif u > 1.0 and k.intersects_segment(o + Vector3.UP * 1.0, o + Vector3.UP * 1.1 + y * u):
			say += 1
	return mini(say, 6)


func _sabit_kur(aci: String, sv: SubViewport, kam: Camera3D) -> void:
	var v := _hiz(_hedef)
	var yol := _yol_boyu(_hedef)
	var on := v.normalized() if yol > 0.15 else _hedef.global_basis.z.normalized()
	on = Vector3(on.x, 0.0, on.z).normalized()
	var yan := Vector3.UP.cross(on)
	var ayak := aci == "ayakyan"
	var en := yol + (1.0 if ayak else 1.35)
	var bo := maxf(en * float(sv.size.y) / float(sv.size.x), 0.72 if ayak else 2.05)
	var orta := _hedef.global_position + on * yol * 0.5
	var bak := orta + Vector3.UP * bo * 0.4
	var ideal := bo * 0.5 / tan(deg_to_rad(13.0))
	var sec := yan
	var bos := -1.0
	for y: Vector3 in [yan, -yan]:
		var b := _bos_mesafe(bak + Vector3.UP * 0.2, bak + y * ideal + Vector3.UP * (0.3 if ayak else 0.2))
		b -= 10.0 * _ag_engel(orta + Vector3.UP * 0.12, y, 0.9 if ayak else 1.2)      # katısı olmayan ağ (odun, ot) ayağı kapatıyordu
		if b > bos + 0.3 or y == yan:
			bos = b
			sec = y
	if OS.has_environment("DIZI_YAN"):      # tek ağda birleşmiş engeller (odun yığını) kutudan seçilmiyor: yan elle verilir
		sec = yan * float(OS.get_environment("DIZI_YAN"))
	var u := ideal      # G43: önündeki engel yakın kesme düzlemiyle kesilir (aşağıda); kamera yaklaşınca ayak kadrajdan çıkıyordu
	kam.fov = rad_to_deg(2.0 * atan(bo * 0.5 / u))
	kam.global_position = bak + sec * u + Vector3.UP * (0.3 if ayak else 0.15)
	kam.look_at(bak, Vector3.UP)
	# G43: önünü kapatan direk, kule, kalabalık kesilir (yakın kesme düzlemi kişinin az önünde); kişinin arkası olduğu gibi
	if aci in ["tamyan", "ayakyan"]:
		kam.near = maxf(0.05, kam.global_position.distance_to(bak) - (1.0 if aci == "tamyan" else 0.6))
	_sabit[aci] = kam.global_transform


func _yerlestir_hepsi() -> void:
	_kam_not = []
	if not is_instance_valid(_hedef):
		return
	var eski := get_viewport().get_camera_3d()
	for s in _subs:
		if s[2] == null:
			continue
		if str(s[0]) in ["tamyan", "ayakyan"]:
			if not _sabit.has(s[0]):
				_sabit_kur(str(s[0]), s[1], s[2])
			continue
		var ofs := Vector3.INF
		match str(s[0]):
			"on34":
				ofs = Vector3(1.8, 0.55, 1.2) if YakinKare._binici(_hedef) else Vector3(0.8, 0.3, 1.7)
			"yan":
				ofs = Vector3(2.2, 0.35, 0.1) if YakinKare._binici(_hedef) else Vector3(1.6, 0.2, 0.4)
			"on":
				ofs = Vector3(0.0, 0.3, 1.9)
			"arka":
				ofs = Vector3(0.6, 0.35, -1.8)
			_:
				ofs = Vector3.INF
		if ofs == Vector3.INF and eski == null:
			ofs = Vector3(0.8, 0.3, 1.7)
		var aci := str(s[0])
		# G38: on34 ve yan kadrajı kalçada kesiyordu, boşta ve yürürken eller görünmüyordu: %22 uzak, 13 cm aşağı (baş ve diz
		# arası). DIZI_ELLER0=1: eskisi
		var eller := aci in ["on34", "yan"] and not YakinKare._binici(_hedef) and not OS.has_environment("DIZI_ELLER0")
		if eller:
			ofs *= 1.22
		# Yalnız yön seçimi (kamera yaklaştırılmaz: görünmez çarpışma kutuları da ışını kesiyor, 3'te Müfide'de 0,4 m'ye
		# inen kamera yalnız göğsü gösterdi). Asıl açı kapalıysa aynası, o da kapalıysa asıl açı kalır ("duvar?" yazılır).
		if ofs != Vector3.INF:
			if not _aci_ayna.has(aci):
				var o0 := YakinKare._odak(_hedef)
				var p0 := _kam_yer(ofs)
				var p1 := _kam_yer(Vector3(-ofs.x, ofs.y, ofs.z))
				_son_carpan = ""
				var a0 := _bos_mesafe(o0, p0)
				var carpan0 := _son_carpan
				var a1 := _bos_mesafe(o0, p1)
				var L0 := o0.distance_to(p0)
				_aci_ayna[aci] = a0 < L0 - 0.05 and a1 > a0 + 0.05
				if a0 < L0 - 0.05:
					print("YAKINDIZI duvar %s %s %s asil=%.2f/%.2f ayna=%.2f carpan=%s" % [bolum, _ad(_hedef), aci, a0, L0, a1,
						carpan0])
				_aci_duvar[aci] = a0 < L0 - 0.05 and a1 < L0 - 0.05
				# G38: iki yan da kapalıysa ya da araya çarpışmasız eşya (dolap, dosya yığını) giriyorsa yakın bir yatay açı aranır
				_aci_don.erase(aci)
				var engel := _engeller(o0, L0 + 0.5)
				var secili := Vector3(-ofs.x if _aci_ayna[aci] else ofs.x, ofs.y, ofs.z)
				if _aci_duvar[aci] or _kapali(engel, o0, _kam_yer(secili)):
					var r := Vector2(ofs.x, ofs.z).length()
					var az := atan2(ofs.x, ofs.z)
					for d: float in [0.0, -0.17, 0.17, -0.35, 0.35, -0.52, 0.52, -0.7]:
						for isr: float in [1.0, -1.0]:
							var v := Vector3(sin(az + d) * r * isr, ofs.y, cos(az + d) * r)
							var p := _kam_yer(v)
							if not _aci_don.has(aci) and _bos_mesafe(o0, p) >= L0 - 0.05 and not _kapali(engel, o0, p):
								_aci_don[aci] = v
								_aci_duvar[aci] = false
			if _aci_don.has(aci):
				ofs = _aci_don[aci]
				_kam_not.append(aci + ":don%d" % roundi(rad_to_deg(atan2(ofs.x, ofs.z))))
			elif _aci_ayna[aci]:
				ofs.x = -ofs.x
				_kam_not.append(aci + ":ayna")
			elif _aci_duvar.get(aci, false):
				_kam_not.append(aci + ":duvar?")
		YakinKare._yerlestir(s[2], _hedef, ofs, eski)
		if eller:
			(s[2] as Camera3D).global_position.y -= 0.13
	_ortu_guncelle()


## Hedefin 4 m çevresindeki başka kişiler (oyuncunun gövdesi dahil) ve ağları
func _ortu_kur(c: Node3D) -> void:
	_ortu_aday.clear()
	_ortu_esk.clear()
	if not ortu_gizle:
		return
	var adaylar := get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers") \
		+ get_tree().get_nodes_in_group("persons_hikmet") + get_tree().get_nodes_in_group("player")
	for n in adaylar:
		var p := n as Node3D
		if p == null or p == c or not p.is_inside_tree() or c.is_ancestor_of(p) or p.is_ancestor_of(c):
			continue
		if p.global_position.distance_to(c.global_position) > 4.0:
			continue
		var gis: Array = []
		for g in p.find_children("*", "GeometryInstance3D", true, false):
			# Hedefin elindeki eşya başkasının altında olabilir (verilirken): ona dokunulmaz
			if c.is_ancestor_of(g):
				continue
			gis.append(g)
		if not gis.is_empty():
			_ortu_aday.append([p, gis])


## Her kare: hangi kişi hangi kameranın görüşünü (kamera -> hedefin göğsü) kesiyor; o kameradan gizle
func _ortu_guncelle() -> void:
	_ortu_kare = []
	if _ortu_aday.is_empty() or not is_instance_valid(_hedef):
		return
	var odak := YakinKare._odak(_hedef)
	for a in _ortu_aday:
		if not is_instance_valid(a[0]):
			continue
		var p := a[0] as Node3D
		if p == null or not p.is_inside_tree():
			continue
		var gor := ORTU_ANA
		var ortenler: Array = []
		for i in _subs.size():
			var kam = _subs[i][2]
			if kam == null:
				continue
			var k0: Vector3 = (kam as Camera3D).global_position
			if _ortuyor(p, k0, odak) or (str(_subs[i][0]) in ["tamyan", "ayakyan"] and _onunde(p, kam as Camera3D)):
				ortenler.append(str(_subs[i][0]))
			else:
				gor |= 1 << (ORTU_KAM + i)
		for g in a[1]:
			if not is_instance_valid(g):
				continue
			var gi := g as GeometryInstance3D
			if ortenler.is_empty():
				if _ortu_esk.has(gi):
					gi.layers = _ortu_esk[gi]
					_ortu_esk.erase(gi)
				continue
			if not _ortu_esk.has(gi):
				_ortu_esk[gi] = gi.layers
			gi.layers = gor
		if not ortenler.is_empty():
			_ortu_kare.append("%s@%s" % [_ad(p) if p.get("rig") != null else str(p.name), "+".join(ortenler)])


## Sabit yan kamerada hedefin önünde (kameraya daha yakın) duran ve kadrajda ona 0,9 m'den yakın kişi: bacağı örter
func _onunde(p: Node3D, kam: Camera3D) -> bool:
	var a := kam.global_transform.affine_inverse() * (p.global_position + Vector3.UP * 0.8)
	var b := kam.global_transform.affine_inverse() * (_hedef.global_position + Vector3.UP * 0.8)
	return -a.z < -b.z - 0.05 and -a.z > -0.4 and absf(a.x * b.z / minf(a.z, -0.2) - b.x) < 0.9


## Kişinin gövdesi (ayak 0,2 m'den baş 1,8 m'ye, 0,35 m yarıçaplı dikey sütun) kamera-odak doğru parçasını kesiyor mu
static func _ortuyor(p: Node3D, k0: Vector3, odak: Vector3) -> bool:
	var d := odak - k0
	var L := d.length()
	if L < 0.01:
		return false
	for h in [0.4, 0.8, 1.2, 1.6]:
		var q: Vector3 = p.global_position + Vector3.UP * h
		var t := clampf((q - k0).dot(d) / (L * L), 0.0, 1.0)
		# Hedefin hemen yanındaki (odaktan 0,3 m içinde) değil, aradaki
		if t * L > L - 0.3:
			continue
		if q.distance_to(k0 + d * t) < 0.38:
			return true
	return false


func _ortu_birak() -> void:
	for gi in _ortu_esk:
		if is_instance_valid(gi):
			(gi as GeometryInstance3D).layers = _ortu_esk[gi]
	_ortu_esk.clear()
	_ortu_aday.clear()
	_ortu_kare = []


## Oyuncunun gerçek karesinden kişinin çevresi (DIZI_ACI içinde "ekran")
func _ekran(c: Node3D) -> Image:
	var vp := get_viewport()
	var kam := vp.get_camera_3d()
	var img := vp.get_texture().get_image()
	if img == null or img.is_empty() or kam == null:
		return img
	var ust := c.global_position + Vector3.UP * 1.9
	var alt := c.global_position
	if kam.is_position_behind(ust) or kam.is_position_behind(alt):
		return img
	var pu := kam.unproject_position(ust)
	var pa := kam.unproject_position(alt)
	var sc := Vector2(img.get_size()) / vp.get_visible_rect().size
	var h := maxf(absf(pa.y - pu.y) * sc.y * 1.15, 120.0)
	var w := h * float(boy.x) / float(boy.y)
	var m := (pu + pa) * 0.5 * sc
	var r := Rect2i(Vector2i(int(m.x - w * 0.5), int(m.y - h * 0.5)), Vector2i(int(w), int(h)))
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if r.size.x < 8 or r.size.y < 8:
		return img
	var o := img.get_region(r)
	o.resize(boy.x, boy.y, Image.INTERPOLATE_BILINEAR)
	return o


## Karenin ölçüleri (şeritte köşe yazısı + meta.json)
func _olc(c: Node3D, k: int) -> Dictionary:
	var rg = c.get("rig")
	var g := c.get_node_or_null("GDeri")
	var o := {"k": k, "t": snappedf(_cap_t, 0.001), "ft": snappedf(_fiz_t, 0.001), "hz": Engine.physics_ticks_per_second, "real_dt": snappedf(_real_dt, 0.001), "ts": snappedf(Engine.time_scale, 0.001), "adim": Engine.max_physics_steps_per_frame,
		"v": snappedf(float(rg.speed) if rg != null else 0.0, 0.01), "konus": _konusuyor(c), "busy": c.get("_busy") == true}
	if rg != null:
		o["act"] = str(rg.activity)
		if rg.has_method("jest_agirlik"):
			o["jr"] = snappedf(rg.jest_agirlik("r"), 0.01)
			o["jl"] = snappedf(rg.jest_agirlik("l"), 0.01)
		o["tut"] = rg.get("_held") != null and is_instance_valid(rg.get("_held"))
	if g != null:
		o["w2"] = snappedf(float(g.get("_w2")), 0.01)
		o["anim"] = str(g.get("_anim"))
		o["seyrek"] = int(g.get("_seyrek"))
		o["yaw"] = snappedf(rad_to_deg(c.global_rotation.y), 0.1)
		o["ofs"] = snappedf(rad_to_deg(float(g.get("_don_ofs"))), 0.1)
		var ap = g.get("ap")
		if ap != null and is_instance_valid(ap):
			o["cal"] = str((ap as AnimationPlayer).current_animation)
	o["satir"] = _hud_satir() if o["konus"] else ""
	var gp := c.global_position
	o["p"] = [snappedf(gp.x, 0.01), snappedf(gp.y, 0.01), snappedf(gp.z, 0.01)]
	if g != null:
		var sk = g.get("skel")
		if sk is Skeleton3D and is_instance_valid(sk) and (sk as Skeleton3D).get_bone_count() > 0:
			var s3 := sk as Skeleton3D
			var kp: Vector3 = s3.global_transform * s3.get_bone_global_pose(0).origin
			o["pk"] = [snappedf(kp.x, 0.01), snappedf(kp.y, 0.01), snappedf(kp.z, 0.01)]
	var ak := get_viewport().get_camera_3d()
	if ak != null:
		var ap3 := ak.global_position
		o["pc"] = [snappedf(ap3.x, 0.01), snappedf(ap3.y, 0.01), snappedf(ap3.z, 0.01)]
	if not _ortu_kare.is_empty():
		o["ortu"] = ",".join(_ortu_kare)
	if not _kam_not.is_empty():
		o["kam"] = ",".join(_kam_not)
	return o


func _exit_tree() -> void:
	_ortu_birak()
	for id in _gorevler:
		WorkerThreadPool.wait_for_task_completion(id)
	_gorevler.clear()
	if _ts_ben >= 0.0 and is_equal_approx(Engine.time_scale, _ts_ben):
		Engine.time_scale = _ts0
	if _adim_ben > 0 and Engine.max_physics_steps_per_frame == _adim_ben:
		Engine.max_physics_steps_per_frame = _adim0
