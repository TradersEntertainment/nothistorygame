extends Node3D
## KUM BÖLÜMÜ: bir saha belgesi (.json/.kum) + küçük bir senaryo dosyasından OYNANIR bölüm. Gerçek oyuncu, hud, hedef yazısı ve işareti,
## kayıt noktası, duraklatma menüsü, --autotest botu hazır gelir; bölüm yazan kişi kod yazmaz.
## Kurulum: sahnenin köküne bu betiği tak, senaryo_yolu'nu ver (scenes/kum/ornek.tscn örnek)  ·  editörde Oynat (F6)
##   koddan: var b := preload("res://scripts/kum/bolum.gd").new(); b.senaryo_yolu = "res://…/ad.senaryo.json"; add_child(b)
## Senaryo: {"saha": "ad.json", "ad": "UI_…", "muzik": …, "ambiyans": …, "oyuncu": {"nokta": "baslangic"} (kılık dönemden gelir; ezmek için "bas", "kol"),
##   "kisiler": {"asci": "SPK_KADRI"}, "gizli": ["varlık adı"…], "adimlar": [{"tur": …}, …]}   (yollar senaryo dosyasının yanından)
##   "kareler": [["ad", "göz noktası", "bakılan nokta ya da varlık adı", bekleme sn]…]  pencereli bot koşusunda çekilecek bakışlar (kare=KLASÖR)
## Adımlar (TURLER). Hepsinde isteğe bağlı: "hedef": yazı anahtarı, "kayit": true (yenilince buradan başlar)
##   git    {nokta | tetik | varlik, yari}                    oyuncu oraya varınca biter
##   konus  {kisi, satirlar: [[konuşan, anahtar]…], yaklas}   yaklas (varsayılan true): önce yanına gidip E
##   al     {varlik, istem}      birak {nokta | varlik, istem, tuket}     iki elle taşınır, bırakılır ya da tüketilir
##   kullan {varlik, istem, sure}                             E (sure > 0: basılı tut)
##   bekle  {sn | tetik}         yuru {kisi, nokta, hiz, bekleme}         gez {kisi, dur}
##   dovus  {rakipler: [varlık adı…], silah, ustalik, can, dost, sure}    yenilgide son kayda döner
##   savas  {sure}               belgedeki taburlar çarpışır; biri dağılınca ya da süre dolunca geçer (KumSavas)
##   goster / gizle {varlik}     ses {ad, db}     kart {satirlar: [[anahtar, punto, renk]…], sn}
##   kod    {ad}                 ozel["ad"] Callable'ı beklenir: hazır adımların yetmediği yer
##   bitir  {sonraki}            sonraki sahne (.tscn); boşsa ana menü (denemede editör)
## Her bölümün KENDİ sahnesi olur: duraklat menüsündeki "Bölümün başına dön" o sahneyi yeniden açar. "ad" menüde bölüm adı olarak yazar.

signal kapandi                  # deneme bitti ya da Esc (editöre dönüş)
signal bitti
signal adim_basladi(no: int, adim: Dictionary)

const TURLER := ["git", "konus", "al", "birak", "kullan", "bekle", "yuru", "gez", "dovus", "savas", "goster", "gizle", "ses", "kart", "kod", "bitir"]
const Denetim := preload("res://scripts/kum/denetim.gd")
const KAYIT := "user://kum/bolum_kayit.cfg"
const KAYIT_BOT := "user://kum/bolum_kayit_bot.cfg"
const SAVAS := "res://scripts/kum/birlik_savas.gd"
const HAZIRLANAN := "kum_hazirlanan"
const YARI := 2.2

@export var senaryo_yolu := ""
var belge: KumBelge
var deneme := false             # editörden: Esc kapandi sinyali verir, kayıt tutulmaz
var senaryo := {}
var ozel := {}                  # "kod" adımları: ad → Callable(bolum)
var kum: KumSahne
var hud: Hud
var player: Player
var adim := -1
var hatalar: Array = []
var _tasinan: Node3D
var _tasinan_ad := ""
var _kayit_adim := 0
var _kayit_yer := Vector3.INF
var _kapaniyor := false
var _eski_meta := {}
var _bastan := false
static var _cikan := ""         # az önce kapanan bölümün sahnesi: hemen aynısı açılırsa "başa dön"dür, kayıttan sürmez
static var _bot_hata := false
static var _bot_yenildi := false      # ilk dövüşü bot bir kez yenilmiş sayar: kayıttan yeniden başlama denenir
static var _bot_asama := 0      # bot üç kez açar: başa dön, kayıttan sürdür, bitir


## Esc'yi menüden önce yakalar (son çocuk: girdiyi ilk o görür)
class Esc extends Node:
	signal basildi
	func _input(e: InputEvent) -> void:
		if e.is_action_pressed("pause") or (e is InputEventKey and e.pressed and (e as InputEventKey).keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			basildi.emit()


static func senaryo_oku(yol: String) -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(yol)) if FileAccess.file_exists(yol) else null
	if j is Dictionary:
		return j
	push_error("KUMREF senaryo=%s" % yol)
	print("KUMREF senaryo=%s" % yol)
	return {}


## Yol tam değilse senaryo dosyasının klasöründen
func _yol(p: String) -> String:
	return p if p.contains("://") or p.is_absolute_path() else senaryo_yolu.get_base_dir().path_join(p)


func _ready() -> void:
	set_meta("kayitsiz", true)      # hikâye kaydına yazmaz; duraklat menüsünde "başa dön" bu sahneyi yeniden açar
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("senaryo=") and not deneme:
			senaryo_yolu = a.trim_prefix("senaryo=")
	if senaryo_yolu != "" and senaryo.is_empty():      # editör, kaydedilmemiş senaryoyu doğrudan verir
		senaryo = senaryo_oku(senaryo_yolu)
	if String(senaryo.get("ad", "")) != "":
		set_meta("baslik", String(senaryo["ad"]))
	_bastan = not deneme and _cikan != "" and _cikan == scene_file_path
	_cikan = ""
	if belge == null:
		belge = KumBelge.oku(_yol(String(senaryo.get("saha", senaryo_yolu.get_file().replace(".senaryo", "")))))
	var sc := get_tree().current_scene if deneme else self
	for m: Array in [["music", "muzik"], ["ambience", "ambiyans"]]:
		if senaryo.has(m[1]):
			_eski_meta[m[0]] = sc.get_meta(m[0]) if sc.has_meta(m[0]) else null
			sc.set_meta(m[0], senaryo[m[1]])
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	var kilik := oyuncu_kiligi()
	player.hand_style = String(kilik["kol"])
	add_child(player)
	player.frozen = true
	hud.set_fade(1.0)
	hud.set_fez(String(kilik["bas"]) == "fes")
	if String(kilik["bas"]) != "fes":
		player.outfit_enabled = false      # bu dönemde takılacak fes yok: kıyafet tuşu onu geri getirmesin
	if senaryo.has("telsiz"):          # Zaman Bürosu'yla konuşulan bölümde sinyal göstergesi (0–4)
		hud.set_signal(int(senaryo["telsiz"]))
	kum = KumSahne.new()
	kum.name = "Kum"
	add_child(kum)
	kum.kur(belge)
	kum.cevre_kur()
	kum.bagla()
	for ad: String in senaryo.get("kisiler", {}):
		var p := kum.kisi(ad)
		if p:
			p.set_meta("spk", senaryo["kisiler"][ad])
	for ad: String in senaryo.get("gizli", []):
		_goster(ad, false)
	hatalar = dogrula()
	for h: String in hatalar:
		push_error("KUMBOLUM " + h)
		print("KUMBOLUM hata " + h)
	if deneme:
		var e := Esc.new()
		e.basildi.connect(kapat)
		add_child(e)
	if GameState.autotest:
		Engine.time_scale = 3.0
	_calis()


func kapat() -> void:
	if _kapaniyor:
		return
	_kapaniyor = true
	kapandi.emit()


func _exit_tree() -> void:
	var sc := get_tree().current_scene if get_tree() else null
	if deneme and sc:
		for m: String in _eski_meta:
			if _eski_meta[m] == null:
				sc.remove_meta(m)
			else:
				sc.set_meta(m, _eski_meta[m])
	if not deneme and get_tree() and scene_file_path != "":
		_cikan = scene_file_path
		if not get_tree().root.child_entered_tree.is_connected(_giren):
			get_tree().root.child_entered_tree.connect(_giren)


## Kapanan bölümden sonra açılan ilk sahne: başkasıysa (ana menü) bölüme dönüş artık kayıttan sürer
static func _giren(n: Node) -> void:
	if n.scene_file_path == "":
		return
	if n.scene_file_path != _cikan:
		_cikan = ""
	(Engine.get_main_loop() as SceneTree).root.child_entered_tree.disconnect(_giren)


## Oyuncunun kılığı: dönem paketinin "oyuncu" alanı {"bas": "fes" | "", "kol": "tolga" | "nihat" | "hikmet"}; senaryonun "oyuncu" alanı onu ezer
func oyuncu_kiligi() -> Dictionary:
	var k := {"bas": "fes", "kol": "tolga"}
	if belge.donem != "":
		k.merge(KumKatalog.Donem.oku(belge.donem).get("oyuncu", {}), true)
	var o: Dictionary = senaryo.get("oyuncu", {})
	if o.has("fes"):
		k["bas"] = "fes" if bool(o["fes"]) else ""
	k.merge({"bas": o.get("bas", k["bas"]), "kol": o.get("kol", k["kol"])}, true)
	return k


# --- Denetim ----------------------------------------------------------------------------------------------------------

## Senaryodaki her ad belgede, her yazı çeviri tablosunda var mı
func dogrula() -> Array:
	return denetle(belge, senaryo, senaryo_yolu.get_base_dir())


## Yazı alanı düz yazı da olabilir (denerken); BÜYÜK_HARFLİ_ANAHTAR ise strings.csv'de olmalı
static func yazi_eksik(y: String) -> bool:
	return y != "" and y == y.to_upper() and y.contains("_") and not y.contains(" ") and String(TranslationServer.translate(y)) == y


@warning_ignore("shadowed_variable")
static func denetle(belge: KumBelge, senaryo: Dictionary, klasor: String) -> Array:
	var out: Array = []
	var adlar := {}
	for n: Dictionary in belge.noktalar:
		adlar[String(n["ad"])] = "nokta"
	for t: Dictionary in belge.tetikler:
		adlar[String(t["ad"])] = "tetik"
	for v: Dictionary in belge.varliklar:
		if v.has("ad"):
			adlar[String(v["ad"])] = "varlik"
	var i := 0
	for a: Dictionary in senaryo.get("adimlar", []):
		var tur := String(a.get("tur", ""))
		if not TURLER.has(tur):
			out.append("adım %d: bilinmeyen tür '%s'" % [i, tur])
		for alan: String in ["nokta", "tetik", "varlik", "kisi"]:
			if a.has(alan) and not adlar.has(String(a[alan])):
				out.append("adım %d (%s): belgede '%s' yok" % [i, tur, a[alan]])
		for r: String in a.get("rakipler", []):
			if not adlar.has(r):
				out.append("adım %d (%s): belgede '%s' yok" % [i, tur, r])
		if tur == "bitir" and String(a.get("sonraki", "")) != "" and not (String(a["sonraki"]).ends_with(".tscn") and ResourceLoader.exists(String(a["sonraki"]) if String(a["sonraki"]).contains("://") else klasor.path_join(String(a["sonraki"])))):
			out.append("adım %d (bitir): sonraki sahne yok '%s'" % [i, a["sonraki"]])
		var yazi: Array = []
		for alan: String in ["hedef", "istem"]:
			if a.has(alan):
				yazi.append(String(a[alan]))
		for s: Array in a.get("satirlar", []):
			yazi.append_array([String(s[0]), String(s[1])] if tur == "konus" else [String(s[0])])
		for y: String in yazi:
			if yazi_eksik(y):
				out.append("adım %d (%s): yazı yok '%s'" % [i, tur, y])
		i += 1
	return out


# --- Akış -------------------------------------------------------------------------------------------------------------

func _calis() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _hazir_bekle()
	if not is_inside_tree() or _kapaniyor:
		return
	var adimlar: Array = senaryo.get("adimlar", [])
	_oyuncu_koy(_baslangic())
	_kayit_oku()
	if not GameState.autotest:
		preload("res://scripts/autoload/fare.gd").kilitle()
	await hud.fade_to(0.0, 0.8)
	if not is_inside_tree():
		return
	player.frozen = false
	if GameState.autotest and not deneme and not await _bot_acilis():
		return
	if adimlar.is_empty():
		hud.set_objective(tr("UI_KUM_OYNA_GEZ") if deneme else "")
		if GameState.autotest:
			await _bot_gez()
			_rapor(hatalar.is_empty())
		return
	var i := _kayit_adim
	for g in i:
		_hizli(adimlar[g])
	if _tasinan_ad != "":               # kayıt, eşya eldeyken alınmış
		_goster(_tasinan_ad, true)
		_ele_al(kum.varlik_adli(_tasinan_ad), _tasinan_ad)
	while i < adimlar.size():
		adim = i
		var a: Dictionary = adimlar[i]
		adim_basladi.emit(i, a)
		if GameState.autotest:
			print("KUMBOLUM adim=%d tur=%s t=%.1f" % [i, a.get("tur", ""), Time.get_ticks_msec() / 1000.0])
		var oldu: bool = await _adim(a)
		if not is_inside_tree() or _kapaniyor:
			return
		if not oldu:
			await _yeniden()
			if not is_inside_tree():
				return
			i = _kayit_adim
			if GameState.autotest:
				_bak(player.global_position.distance_to(_kayit_yer) < 3.0 and _tasinan == null and not player.frozen, "yenilince_kayittan adim=%d" % i)
			continue
		i += 1
		if bool(a.get("kayit", false)):
			_kayit_yaz(i)
			if GameState.autotest and not deneme and _bot_asama < 2 and scene_file_path != "":
				_bot_yeniden_ac()
				return
		if String(a.get("tur", "")) == "bitir":
			return
	await _bitir({})


func _adim(a: Dictionary) -> bool:
	var tur := String(a.get("tur", ""))
	var hedef := tr(String(a["hedef"])) if a.has("hedef") else ""
	match tur:
		"git":
			await _git(a, hedef)
		"konus":
			await _konus(a, hedef)
		"al":
			await _al(a, hedef)
		"birak":
			await _birak(a, hedef)
		"kullan":
			await _etkilesim(kum.varlik_adli(String(a["varlik"])), String(a.get("istem", "UI_KUM_OYNA_KULLAN")), hedef, float(a.get("sure", 0.0)))
		"bekle":
			if a.has("tetik"):
				await _git(a, hedef)
			else:
				if hedef != "":
					hud.set_objective(hedef)
				await get_tree().create_timer(float(a.get("sn", 1.0)), false).timeout
		"yuru":
			var p := _kisi(a)
			if p:
				_gezmeyi_kes(p)
				var hk := kum.zemine(kum.nokta(String(a["nokta"])).origin * Vector3(1, 0, 1))
				if bool(a.get("bekleme", false)):
					Stage.walk_on_ground(p, kum.to_global(hk), kum.zemin_y, float(a.get("hiz", 1.5)))
				else:
					await Stage.walk_on_ground(p, kum.to_global(hk), kum.zemin_y, float(a.get("hiz", 1.5)))
		"gez":
			var p := _kisi(a)
			if p and bool(a.get("dur", true)):
				_gezmeyi_kes(p)
		"dovus":
			return await _dovus(a, hedef)
		"savas":
			await _savas(a, hedef)
		"goster", "gizle":
			_goster(String(a["varlik"]), tur == "goster")
		"ses":
			Audio.sfx(String(a["ad"]), float(a.get("db", 0.0)))
		"kart":
			await _kart(a.get("satirlar", []), float(a.get("sn", 2.0)))
		"kod":
			var c: Callable = ozel.get(String(a.get("ad", "")), Callable())
			if c.is_valid():
				await c.call(self)
			else:
				print("KUMREF kod=%s" % a.get("ad", ""))
		"bitir":
			await _bitir(a)
	return true


## Kayıttan açılırken geçilmiş adımların kalıcı izi
func _hizli(a: Dictionary) -> void:
	match String(a.get("tur", "")):
		"al":
			_tasinan_ad = String(a["varlik"])
			_goster(_tasinan_ad, false)
		"gizle":
			_goster(String(a["varlik"]), false)
		"goster":
			_goster(String(a["varlik"]), true)
		"birak":
			if not bool(a.get("tuket", a.has("varlik"))):
				_goster(_tasinan_ad, true)
				_yere_koy(_tasinan_ad, _birak_yeri(a))
			_tasinan_ad = ""
		"yuru":
			var p := _kisi(a)
			if p:
				_gezmeyi_kes(p)
				p.global_position = kum.to_global(kum.zemine(kum.nokta(String(a["nokta"])).origin * Vector3(1, 0, 1)))
		"dovus":
			for r: String in a.get("rakipler", []):
				_goster(r, false)


# --- Adımlar ----------------------------------------------------------------------------------------------------------

func _baslangic() -> Transform3D:
	var o: Dictionary = senaryo.get("oyuncu", {})
	var ad := String(o.get("nokta", ""))
	if ad == "":
		for n: Dictionary in belge.noktalar:
			if String(n["tur"]) == "baslangic":
				ad = String(n["ad"])
				break
	if ad != "":
		return kum.global_transform * kum.nokta(ad)
	return Transform3D(Basis(), Vector3(0, kum.zemin_y(0, 12), 12))


func _oyuncu_koy(xf: Transform3D) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = xf.origin + Vector3(0, 0.08, 0)
	player.face(xf.origin - xf.basis.z * 6.0 + Vector3(0, 1.6, 0))


func _kisi(a: Dictionary) -> Person:
	return kum.kisi(String(a.get("kisi", "")))


func _gezmeyi_kes(p: Node) -> void:
	var g := p.get_node_or_null("Gezen")
	if g:
		g.call("dur")


func _goster(ad: String, ac: bool) -> void:
	var k := kum.varlik_adli(ad)
	if k == null:
		return
	k.visible = ac
	k.process_mode = Node.PROCESS_MODE_INHERIT if ac else Node.PROCESS_MODE_DISABLED
	for c in k.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", not ac)


func _merkez(k: Node3D) -> Vector3:
	return k.global_transform * (k.get_meta("kum_aabb", AABB()) as AABB).get_center()


func _git(a: Dictionary, hedef: String) -> void:
	var gelen := [false]
	var yer := Vector3.ZERO
	var isaret: Node3D
	if a.has("tetik"):
		var t := kum.tetik_dugum(String(a["tetik"]))
		if t == null:
			return
		isaret = t
		kum.tetik(String(a["tetik"])).connect(func(n: Node) -> void:
			if n == player:
				gelen[0] = true)
	else:
		isaret = kum.nokta_dugum(String(a["nokta"])) if a.has("nokta") else kum.varlik_adli(String(a.get("varlik", "")))
		if isaret == null:
			return
	yer = isaret.global_position
	if hedef != "":
		hud.set_objective(hedef, isaret)
	var yari := float(a.get("yari", YARI))
	if GameState.autotest:
		await _bot_git(yer, 0.4)
		await _kare("%02d_git" % adim)
	while is_inside_tree() and not _kapaniyor and not gelen[0]:
		if not a.has("tetik") or GameState.autotest:
			var d := player.global_position - isaret.global_position
			if Vector2(d.x, d.z).length() < yari:
				break
		await get_tree().process_frame
	if hedef != "":
		hud.set_objective("")


func _istem_yazi(istem: String) -> String:
	var y := tr(istem)
	return GameState.tr_pad(istem) if y.begins_with("E") and y.substr(1, 1) in [":", " "] or y.begins_with("[E]") else "%s: %s" % [GameState.key_name("interact"), y]


## Varlığın üstünde E bekler. sure > 0: tuş basılı tutulur, istemde yüzde yazar. soz: kişiyle konuşma (değilse iş: başka söz
## sürerken de E bunundur)
func _etkilesim(k: Node3D, istem: String, hedef: String, sure := 0.0, yalniz_yaninda := false, soz := false) -> void:
	if k == null:
		return
	var ab: AABB = k.get_meta("kum_aabb", AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.6, 1)))
	var id := "kum:" + String(k.name)
	var boy := Vector3(maxf(ab.size.x + 0.15, 0.6), maxf(ab.size.y + 0.15, 0.8), maxf(ab.size.z + 0.15, 0.6))
	var g := Props.interactable(k, id, boy, ab.get_center()) if soz else Props.is_kutusu(k, id, boy, ab.get_center())
	if hedef != "":
		hud.set_objective(hedef, k, ab.size.y + 0.4)
	var yazi := _istem_yazi(istem)
	var st := {"basti": false}
	var bas := func(i: String) -> void:
		if i == id:
			st["basti"] = true
	player.interacted.connect(bas)
	if GameState.autotest:
		await _bot_git(_merkez(k), maxf(boy.x, boy.z) * 0.5 + 0.7)
		await _kare("%02d_%s" % [adim, id.get_slice(":", 1)])
		player.interacted.emit(id)
	var t := 0.0
	var yazili := false
	while is_inside_tree() and not _kapaniyor:
		if st["basti"]:
			if sure <= 0.0 or GameState.autotest:
				break
			if Input.is_action_pressed("interact") and player.focus_id == id:
				t += get_process_delta_time()
				hud.set_prompt("%s  %%%d" % [yazi, int(100.0 * t / sure)])
				if t >= sure:
					break
			else:
				t = 0.0
				st["basti"] = false
		var bak := player.focus_id == id
		if bak != yazili and not st["basti"]:
			yazili = bak
			hud.set_prompt(yazi if bak else "")
		await get_tree().process_frame
	hud.set_prompt("")
	if player.interacted.is_connected(bas):
		player.interacted.disconnect(bas)
	if is_instance_valid(g):
		g.queue_free()
	if hedef != "":
		hud.set_objective("")


func _konus(a: Dictionary, hedef: String) -> void:
	var p := _kisi(a)
	if p and bool(a.get("yaklas", true)):
		_gezmeyi_kes(p)
		await _etkilesim(kum.varlik_adli(String(a["kisi"])), String(a.get("istem", "UI_KUM_OYNA_KONUS")), hedef, 0.0, false, true)
	if not is_inside_tree() or _kapaniyor:
		return
	player.frozen = true
	var eski: Node3D = p.look_target if p else null
	if p:
		p.look_target = player
		player.face(p.global_position + Vector3(0, 1.5, 0))
	if GameState.autotest:
		get_tree().create_timer(0.6, false).timeout.connect(_kare.bind("%02d_konus" % adim))
	await hud.say_chain(a.get("satirlar", []))
	if not is_inside_tree():
		return
	if p:
		p.look_target = eski
	player.frozen = false


func _al(a: Dictionary, hedef: String) -> void:
	var ad := String(a["varlik"])
	var k := kum.varlik_adli(ad)
	await _etkilesim(k, String(a.get("istem", "UI_KUM_OYNA_AL")), hedef)
	if k == null or not is_inside_tree() or _kapaniyor:
		return
	_ele_al(k, ad)
	Audio.sfx("al", -4.5, 0.96)


func _ele_al(k: Node3D, ad: String) -> void:
	if k == null:
		return
	_tasinan = k
	_tasinan_ad = ad
	for c in k.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", true)
	var ab: AABB = k.get_meta("kum_aabb", AABB())
	k.get_parent().remove_child(k)
	player.camera.add_child(k)
	# Göğüs hizasında, kucakta: üst yüzü göz altında, eller iki yanından
	k.transform = Transform3D(Basis(), Vector3(0, -0.42 - ab.end.y, -0.42 - ab.size.z * 0.5) - Vector3(ab.get_center().x, 0, ab.get_center().z))
	Props.strip_outlines(k)
	Carry.attach(player, k, {"weight": clampf(ab.size.length() * 0.7, 0.3, 1.0)})
	var y := ab.position.y + ab.size.y * 0.45
	player.hold_both(Vector3(ab.position.x, y, ab.get_center().z), Vector3(ab.end.x, y, ab.get_center().z), k)
	_yuk_hizi(true)


## Yük elde: adlı çarpan (çamurun ya da başka işin yavaşlığını silmez)
func _yuk_hizi(ac: bool) -> void:
	if player.has_method("hiz_ver"):
		if ac:
			player.call("hiz_ver", "yuk", 0.8)
		else:
			player.call("hiz_al", "yuk")


func _birak_yeri(a: Dictionary) -> Node3D:
	return kum.nokta_dugum(String(a["nokta"])) if a.has("nokta") else kum.varlik_adli(String(a.get("varlik", "")))


## Eldekini bırakır: düğüm sahaya döner (yeri _yere_koy ya da _geri_koy verir)
func _elden_birak() -> void:
	if _tasinan == null:
		return
	player.release_both()
	_yuk_hizi(false)
	_tasinan.get_parent().remove_child(_tasinan)
	kum.get_node("Varliklar").add_child(_tasinan)
	_tasinan = null
	_tasinan_ad = ""


## Varlık belgedeki boyuyla, verilen yerde yere (yamaca) oturur
func _yere_koy(ad: String, yer: Node3D) -> void:
	var k := kum.varlik_adli(ad)
	var v := belge.varlik_adli(ad)
	if k == null or v.is_empty() or yer == null:
		return
	k.transform = kum.yer({"kayit": v["kayit"], "konum": kum.to_local(yer.global_position) * Vector3(1, 0, 1), "yaw": rad_to_deg(yer.rotation.y), "olcek": v["olcek"]})
	for c in k.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", false)


## Yenilgi: kayıttan sonra yapılanlar geri sarılır (alınan eşya yerine döner, beliren saklanır, yenilen rakip kalkar)
func _geri_sar(a: Dictionary) -> void:
	match String(a.get("tur", "")):
		"al":
			var ad := String(a["varlik"])
			if _tasinan_ad == ad:
				_elden_birak()
			_goster(ad, true)
			var k := kum.varlik_adli(ad)
			if k:
				k.transform = kum.yer(belge.varlik_adli(ad))
		"goster":
			_goster(String(a["varlik"]), false)
		"gizle":
			_goster(String(a["varlik"]), true)
		"dovus":
			for r: String in a.get("rakipler", []):
				_goster(r, true)


func _birak(a: Dictionary, hedef: String) -> void:
	var yer := _birak_yeri(a)
	await _etkilesim(yer, String(a.get("istem", "UI_KUM_OYNA_KULLAN")), hedef)
	if yer == null or _tasinan == null or not is_inside_tree() or _kapaniyor:
		return
	var ad := _tasinan_ad
	_elden_birak()
	if bool(a.get("tuket", a.has("varlik"))):
		_goster(ad, false)
	else:
		_yere_koy(ad, yer)
	Audio.sfx("land_pot", -6.0, 0.8)


## Belgedeki askerler kılıç çeker (aynı yerde, aynı modelle). Yenilgi: false
func _dovus(a: Dictionary, hedef: String) -> bool:
	var tanim: Array = []
	var gizlenen: Array = []
	for ad: String in a.get("rakipler", []):
		var v := belge.varlik_adli(ad)
		var p := kum.kisi(ad)
		if p == null:
			continue
		var rol: Dictionary = KumKatalog.Donem.hepsi("roller").get(String((v["ayar"] as Dictionary).get("rol", "")), {})
		var d := Duelist.new({"n": int(v["tohum"]) % 1000}, String(a.get("silah", rol.get("kilic", "spathion"))), clampf(float(a.get("ustalik", 0.35)) + GameState.diff("foe_skill"), 0.1, 0.95))
		if p.has_meta("gderi_model"):
			d.body.set_meta("gderi_model", p.get_meta("gderi_model"))
		d.name_key = String(a.get("ad", "SPK_SOLDIER"))
		d.damage = 18.0 * GameState.diff("foe_dmg")
		d.max_hp = float(a.get("can", 80.0)) * GameState.diff("foe_hp")
		d.hp = d.max_hp
		d.position = to_local(p.global_position)
		d.rotation.y = p.global_rotation.y
		_goster(ad, false)
		gizlenen.append(ad)
		add_child(d)
		tanim.append({"duelist": d})
	if tanim.is_empty():
		return true
	if GameState.autotest:
		get_tree().create_timer(1.5, false).timeout.connect(_kare.bind("%02d_dovus" % adim))
	if hedef != "":
		hud.set_objective(hedef)
	var r := {}
	if GameState.autotest and not deneme and not _bot_yenildi:
		_bot_yenildi = true
	else:
		r = await StoryDuel.fight(self, hud, player, tanim, String(a.get("oyuncu_silahi", "kilij")), float(a.get("ustalik", 0.35)), float(a.get("sure", 90.0)),
		{"allies": int(a.get("dost", 0)), "rally": 0.0})
	if not is_inside_tree():
		return true
	if hedef != "":
		hud.set_objective("")
	print("KUMBOLUM dovus kazandi=%s sure=%.1f" % [r.get("won"), float(r.get("time", 0.0))])
	if not bool(r.get("won", false)):
		for t: Dictionary in tanim:
			if is_instance_valid(t["duelist"]):
				(t["duelist"] as Node).queue_free()
		for ad: String in gizlenen:
			_goster(ad, true)
		return false
	return true


## Kare kare hazırlanan varlıklar (tabur figürleri) yerine oturana dek bölüm adı kartta durur; önbellekteyse hiç beklemez
func _hazir_bekle() -> void:
	if get_tree().get_nodes_in_group(HAZIRLANAN).is_empty():
		return
	var ad := tr(String(senaryo.get("ad", "")))
	if ad != "" and not GameState.autotest:
		hud.card([[ad, 40, Color("f2e6c9")]], 0.1)
	var t0 := Time.get_ticks_msec()
	var en_cok := 240000 if GameState.autotest else 60000
	while is_inside_tree() and not _kapaniyor and Time.get_ticks_msec() - t0 < en_cok and not get_tree().get_nodes_in_group(HAZIRLANAN).is_empty():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	var kalan := get_tree().get_nodes_in_group(HAZIRLANAN).size()
	if GameState.autotest:
		_bak(kalan == 0, "birlikler_hazir sn=%.1f kalan=%d" % [(Time.get_ticks_msec() - t0) / 1000.0, kalan])
	elif ad != "":
		hud.clear_card()


func _savas(a: Dictionary, hedef: String) -> void:
	if not ResourceLoader.exists(SAVAS):
		print("KUMREF savas parcasi yok")
		return
	if hedef != "":
		hud.set_objective(hedef)
	var gd: GDScript = load(SAVAS)
	var s: Node = gd.call("bul", kum)
	gd.call("oynat", kum)
	var st := {"kazanan": "", "bitti": false}
	if GameState.autotest:
		for sn: int in [4, 12, 20, 30, 42]:
			get_tree().create_timer(sn, false).timeout.connect(func() -> void:
				if not st["bitti"]:
					_savas_karesi(s, "%02d_savas_%02d" % [adim, sn]))
	s.connect("bitti", func(k: String) -> void:
		st["kazanan"] = k
		st["bitti"] = true, CONNECT_ONE_SHOT)
	var kalan := float(a.get("sure", 240.0)) if not GameState.autotest else minf(float(a.get("sure", 240.0)), 150.0)
	while is_inside_tree() and not _kapaniyor and not st["bitti"] and kalan > 0.0:
		await get_tree().process_frame
		kalan -= get_process_delta_time()
	if not is_inside_tree():
		return
	if not st["bitti"]:
		gd.call("durdur", kum)
	print("KUMBOLUM savas bitti=%s kazanan=%s sayim=%s" % [st["bitti"], st["kazanan"], str(s.call("sayim")) if s.has_method("sayim") else ""])
	if GameState.autotest:
		await _savas_karesi(s, "%02d_savas_bitis" % adim)
		if not is_inside_tree():
			return
		_bak(st["bitti"], "savas_bitti kazanan=%s" % st["kazanan"])
	if hedef != "" and is_inside_tree():
		hud.set_objective("")


## Bot karesi: iki tarafın birbirine en yakın yerinin ucuna geçip çarpışmaya bakar (kare hep savaşı gösterir)
func _savas_karesi(s: Node, ad: String) -> void:
	if DisplayServer.get_name() == "headless" or not is_instance_valid(s) or not s.has_method("hedefler"):
		return
	var yer := {}
	for v: Dictionary in belge.varliklar:
		if String(v["kayit"]) == "tabur":
			var t := String((v["ayar"] as Dictionary).get("taraf", ""))
			if not yer.has(t):
				var l: Array = s.call("hedefler", t, 500.0, 500)
				yer[t] = l.map(func(h: Node3D) -> Vector3: return h.global_position)
	var dolu: Array = yer.values().filter(func(l: Array) -> bool: return not l.is_empty())
	if dolu.is_empty():
		await _kare(ad)
		return
	var a: Vector3 = dolu[0][0]
	var b := a + Vector3(0, 0, -1)
	if dolu.size() > 1:
		var en := INF
		for p: Vector3 in dolu[0]:
			for q: Vector3 in dolu[1]:
				var u := p.distance_squared_to(q)
				if u < en:
					en = u
					a = p
					b = q
	var orta := (a + b) * 0.5
	var ileri := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var yan := ileri.cross(Vector3.UP)
	var uc := 0.0
	for l: Array in dolu:
		for p: Vector3 in l:
			if absf((p - orta).dot(ileri)) < 20.0:
				uc = maxf(uc, (p - orta).dot(yan))
	var goz := orta + yan * (uc + 5.0)
	player.global_position = Vector3(goz.x, kum.zemin_y(goz.x, goz.z) + 0.05, goz.z)
	player.face(orta + yan * (uc - 6.0) + Vector3(0, 1.2, 0))
	await _kare(ad)


func _kart(satirlar: Array, sn: float) -> void:
	var l: Array = []
	for s: Array in satirlar:
		l.append([tr(String(s[0])), int(s[1]) if s.size() > 1 else 28, Color(String(s[2])) if s.size() > 2 else Color("f2e6c9")])
	await hud.card(l, sn)
	if is_inside_tree():
		hud.clear_card()


func _bitir(a: Dictionary) -> void:
	hud.set_objective("")
	player.frozen = true
	_kayit_sil()
	bitti.emit()
	await hud.fade_to(1.0, 0.8)
	if not is_inside_tree():
		return
	if GameState.autotest:
		_rapor(hatalar.is_empty())
		return
	var s := String(a.get("sonraki", ""))
	if deneme or s == "":
		await _kart([["UI_KUM_OYNA_BITTI", 34]], 1.4)
		if not is_inside_tree():
			return
	if deneme:
		kapat()
	elif s != "":
		GameState.change_scene(_yol(s))
	else:
		GameState.change_scene("res://scenes/main.tscn")


# --- Kayıt noktası ----------------------------------------------------------------------------------------------------

func _kayit_oku() -> void:
	_kayit_adim = 0
	_kayit_yer = player.global_position
	if deneme or senaryo_yolu == "":
		return
	if _bastan:
		_kayit_sil()
		return
	var c := ConfigFile.new()
	if c.load(_kayit_dosya()) == OK:
		var b := senaryo_yolu.get_file()
		_kayit_adim = clampi(int(c.get_value(b, "adim", 0)), 0, maxi((senaryo.get("adimlar", []) as Array).size() - 1, 0))
		if _kayit_adim > 0:
			_kayit_yer = c.get_value(b, "yer", _kayit_yer)
			player.global_position = _kayit_yer


func _kayit_yaz(no: int) -> void:
	_kayit_adim = no
	_kayit_yer = player.global_position
	if deneme or senaryo_yolu == "":
		return
	DirAccess.make_dir_recursive_absolute(KAYIT.get_base_dir())
	var c := ConfigFile.new()
	c.load(_kayit_dosya())
	c.set_value(senaryo_yolu.get_file(), "adim", no)
	c.set_value(senaryo_yolu.get_file(), "yer", _kayit_yer)
	c.save(_kayit_dosya())


func _kayit_dosya() -> String:
	return KAYIT_BOT if GameState.autotest else KAYIT


func _kayit_sil() -> void:
	if deneme or senaryo_yolu == "":
		return
	var c := ConfigFile.new()
	if c.load(_kayit_dosya()) == OK and c.has_section(senaryo_yolu.get_file()):
		c.erase_section(senaryo_yolu.get_file())
		c.save(_kayit_dosya())


## Yenilgi: kararır, son kayıt noktasından yeniden
func _yeniden() -> void:
	player.frozen = true
	await hud.fade_to(1.0, 0.7)
	if not is_inside_tree():
		return
	var adimlar: Array = senaryo.get("adimlar", [])
	for i in range(adim, _kayit_adim - 1, -1):
		_geri_sar(adimlar[i])
	player.global_position = _kayit_yer
	player.velocity = Vector3.ZERO
	player.hp = Player.MAX_HP
	await hud.fade_to(0.0, 0.7)
	if is_inside_tree():
		player.frozen = false


# --- Bot --------------------------------------------------------------------------------------------------------------

func _bot_git(yer: Vector3, dur: float) -> void:
	await Stage.walk_player(player, yer, dur, Vector3.INF, 8.0)
	if not is_inside_tree():
		return
	var p := player.global_position
	player.global_position.y = maxf(kum.zemin_y(p.x, p.z), p.y if absf(p.y - yer.y) < 1.5 else -INF) + 0.05
	var yn := Vector3(yer.x - p.x, 0, yer.z - p.z)
	if yn.length() < 1.2:             # vardı: ayağının dibine değil, ileriye bakar
		yn = yn.normalized() if yn.length() > 0.1 else -player.global_basis.z
		player.face(p + yn * 4.0 + Vector3(0, 1.3, 0))
	else:
		player.face(yer + Vector3(0, 0.6, 0))
	await get_tree().physics_frame
	await get_tree().physics_frame


## Açılışta: 0 = eski bot kaydı silinir; 1 = "başa dön" gerçekten baştan mı; 2 = kayıttan mı sürüyor. Olmadıysa hata yazar
func _bot_acilis() -> bool:
	match _bot_asama:
		0:
			_kayit_sil()
			_kayit_adim = 0
			await _bakislar()
			await _kurulum_bak()
			_oyuncu_koy(_baslangic())
		1:
			_bak(_bastan and _kayit_adim == 0 and GameState.kayitsiz_sahne() != "", "basa_don adim=%d" % _kayit_adim)
		2:
			_bak(not _bastan and _kayit_adim > 0, "kayittan_surdur adim=%d" % _kayit_adim)
	return true


## Senaryonun "kareler" listesi: oyuncu göz noktasında durur, bakar, çekilir
func _bakislar() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for k: Array in senaryo.get("kareler", []):
		await _bot_git(kum.nokta_dugum(String(k[1])).global_position, 0.0)
		player.global_position = kum.nokta_dugum(String(k[1])).global_position + Vector3(0, 0.05, 0)
		var ad := String(k[2])                      # bakılan: nokta (göz hizası) ya da adlı varlık (ortası)
		player.face(_merkez(kum.varlik_adli(ad)) if not belge.varlik_adli(ad).is_empty() else kum.nokta_dugum(ad).global_position + Vector3(0, 1.5, 0))
		await get_tree().create_timer(float(k[3]) if k.size() > 3 else 0.5, false).timeout
		var hd := _merkez(kum.varlik_adli(ad)) if not belge.varlik_adli(ad).is_empty() else kum.nokta_dugum(ad).global_position + Vector3(0, 1.5, 0)
		if not Denetim.goruste(player.camera, hd):
			_bak(false, "kare_%s bakilan=%s goruste_degil" % [k[0], ad])
		await _kare("bakis_" + String(k[0]))


## Belgede yazan her şey gerçekten geldi mi: gelmeyeni görmeyen bot PASS diyemez
func _kurulum_bak() -> void:
	var e := Denetim.eksikler(kum, senaryo.get("gizli", []))
	for h: String in e:
		print("KUMBOLUM eksik " + h)
	_bak(e.is_empty(), "kurulum varlik=%d eksik=%d" % [belge.varliklar.size(), e.size()])
	if DisplayServer.get_name() == "headless":
		return
	for v: Dictionary in belge.varliklar:            # tabur, kamera ona bakarken asker çiziyor mu
		if String(v["kayit"]) != "tabur":
			continue
		var d := kum.varlik_dugum(String(v["kimlik"]))
		if d == null:
			continue
		var m := _merkez(d)
		var goz := m + d.global_basis.z.normalized() * 24.0
		player.global_position = Vector3(goz.x, kum.zemin_y(goz.x, goz.z) + 0.05, goz.z)
		player.face(m)
		await get_tree().create_timer(0.6, false).timeout
		if not is_inside_tree():
			return
		var say := Denetim.tabur_cizimi(d)
		var ist := int((v["ayar"] as Dictionary).get("sayi", 1))
		_bak(say >= ist * 0.5, "tabur %s cizilen=%d sayi=%d" % [v["kimlik"], say, ist])


func _bak(ok: bool, ad: String) -> void:
	print("KUMBOLUM %s %s" % ["ok" if ok else "FAIL", ad])
	if not ok:
		hatalar.append(ad)
		_bot_hata = true


## 0 → duraklat menüsünün yolu (başa dön); 1 → ana menüden dönmüş gibi (kayıttan)
func _bot_yeniden_ac() -> void:
	_bot_asama += 1
	print("KUMBOLUM yeniden_ac asama=%d" % _bot_asama)
	if _bot_asama == 1:
		GameState.restart_chapter()
	else:
		tree_exited.connect(func() -> void: _cikan = "", CONNECT_ONE_SHOT)
		GameState.change_scene(scene_file_path, false)


## Oyuncunun gözünden kare ("kare=KLASÖR" argümanıyla, pencereli koşuda)
func _kare(ad: String) -> void:
	var kl := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kare="):
			kl = a.trim_prefix("kare=")
	if kl == "" or DisplayServer.get_name() == "headless":
		return
	for i in 4:
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
	DirAccess.make_dir_recursive_absolute(kl)
	var r := get_viewport().get_texture().get_image()
	var ok := not Denetim.kare_bos(r) and r.save_png(kl.path_join(ad + ".png")) == OK
	if not ok:
		_bak(false, "kare_%s bos ya da yazilamadi" % ad)


func _bot_gez() -> void:
	for n: Dictionary in belge.noktalar:
		await _bot_git(kum.nokta_dugum(String(n["ad"])).global_position, 0.5)
		if player.global_position.y < kum.zemin_y(player.global_position.x, player.global_position.z) - 0.5:
			hatalar.append("oyuncu zeminin altında: %s" % n["ad"])


func _rapor(ok: bool) -> void:
	Engine.time_scale = 1.0
	ok = ok and not _bot_hata
	var ad := senaryo_yolu.get_file().get_slice(".", 0) if senaryo_yolu != "" else "gezinti"
	if deneme:
		print("KUMBOLUM %s %s" % ["PASS" if ok else "FAIL", ad])
		kapat()
		return
	print("AUTOTEST %s chapter=kum_%s adim=%d hata=%d" % ["PASS" if ok else "FAIL", ad, adim, hatalar.size()])
	get_tree().quit(0 if ok else 1)
