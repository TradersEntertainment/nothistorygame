extends RefCounted
## Aynı tuş hem altyazıyı geçiyor hem iş yapıyor: E (kolda X) `advance` ve `interact`, Space (kolda A) `advance` ve
## `jump`, sol tık `advance` ve `kick`. Konuşmayı E ile geçen oyuncu aynı basışla 3'te geri dönüşsüz sorguyu başlatıyor,
## 8Y'de beyaz havluyu indirip ok yiyordu. Burada her karede "bu tuş şu an kimin" diye bakılır, tuş ötekinden alınır:
##   KONUSMA  altyazı açık: basış yalnız geçer; hemen ardındaki PAY_MS boyunca da iş başlatmaz (hızlı basan oyuncu)
##   IS       ekranda "[E] ..." istemi duruyor (konuşurken yapılan iş: dosya rafı, eşya, basılı tutma) ya da iş göstergesi
##            açık: basış yalnız işi yapar, konuşma kesilmez; altyazının köşesi de "Boşluk / Tık" yazar
##            Oyuncu serbestken Space de işindir: yürürken akan söz zıplayınca kesilmez.
##   IKISI    konuşma yok; ya da dövüş, kaçış, mini oyun: hiçbir tuş kilitlenmez
## Konuşma sürerken bir KİŞİYLE yeni konuşma başlatılmaz (istemi de o sırada saklanır): sırası gelince açılır.
## Kişinin elindekini almak, ona bir şey vermek, onu kaldırmak konuşma değil iştir: kutu `Props.is_kutusu` ile kurulur, kutusuz
## bekleyiş (Uzak.e_bekle) istemini `is_yazisi`na yazar; ikisinde de E işindir.
## Tespit vizörü açıkken (TespitCam) E yalnız deklanşördür: `interact` bölümden alınır, aynı tuş `tespit` eylemine bağlanır
## (37o'da tek basış hem fotoğraf çekiyor hem kanca atıyordu). Dövüşte sol tık yalnız kılıcın/tüfeğindir, sözü geçmez.
## Tuş, InputMap'teki olayın aygıt numarası eşleşmez yapılarak alınır: tuş adları (GameState.key_name) ve ayarlar bozulmaz,
## yoklayan (Input.is_action_just_pressed) ve olayla dinleyen bütün bölümler birlikte korunur. Basılı tuşa dokunulmaz.
## Seçim kartı kapanınca sayı tuşları SAYI_MS boyunca çantaya gitmez: kartta "1"e iki kez basan (ya da süresi dolduğu an
## basan) oyuncunun eline çantanın ilk eşyası geliyordu. Oyuncu `sayi_serbest()` diye sorar.
##
## Kurulum: Hud kendi içinde kurar (hud.tus); bölüm bir şey yazmaz, istemini hud.set_prompt("[E] …") ile verir, yeter.
## Ayar: yeni bir gösterge kendi düğümünü gruba koyar: "is_olcer" (açıkken E onundur) · "ritim_olcer" (açıkken Boşluk
## onundur; düğümde `enabled` değişkeni olur) · PAY_MS: söz bitince basışın iş başlatmadığı süre

enum {IKISI, IS, KONUSMA}

const PAY_MS := 450
const PAY_SINIR_MS := 1600       # hızlı basış payı uzatır ama altyazıdan sonra en çok bu kadar
const SAYI_MS := 400             # seçim kartı kapandıktan sonra sayı tuşlarının çantaya gitmediği süre
const KAPALI := 97               # hiçbir aygıtın numarası değil

var hud                          # Hud
var e := IKISI
var bosluk := IKISI
var tik := IKISI
var _son_ms := -100000           # payı başlatan son basış
var _satir_ms := -100000         # altyazıyı ya da kartı geçen son basış
var _is_var := false             # uygulanmayı bekleyen tuş var (parmak hâlâ üstünde)
var _pl: Node
var kamera := false              # TespitCam yazar: vizör açık ve ekrandaki istem deklanşörün
var vizor := false               # vizör açık (hedef uzakta olsa da): bölümün boş istemi deklanşörünkini silmez
var _kamera_son := false
var _kamera_kare := -1           # E'nin gerçekten deklanşöre geçtiği kare
var _e_re := RegEx.new()
var _b_re := RegEx.new()
var is_ms := -100000             # E ya da eşya tuşunun basılı olduğu son an
var istem_donukta := false       # ekrandaki istem oyuncu donukken yazıldı: bölüm ondan iş bekliyor (odak istemi donukta yazılmaz)
var secim_ms := -100000          # seçim kartının açık olduğu son an
var is_yazisi := ""            # bu istem ekrandayken bakılan kişi de olsa E işindir (kutusuz bekleyiş yazar)
var _soz_alan := {}            # süren konuşmada söz alanlar (konuşmacı anahtarı ya da kişi)
var _kisi_id := ""
var _kisi_govde := 0
var _kisi := false


func _init(h) -> void:
	hud = h
	_e_re.compile("(^|[\\s(\\[])E($|[\\s)\\]·:'’,])")
	_b_re.compile("(^|[\\s(\\[])(Space|SPACE|Boşluk)($|[\\s)\\]·:'’,])")


## Hud.set_prompt'tan: yeni istem yazılmadan hemen önce
func istem_yazildi(yazi: String) -> void:
	if yazi == hud._istem_ham:
		return
	if not is_instance_valid(_pl) or not _pl.is_inside_tree():
		_pl = hud.get_tree().get_first_node_in_group("player") if hud.is_inside_tree() else null
	istem_donukta = yazi != "" and _pl != null and _pl.frozen


## Altyazı ya da kart bir basışla geçildi
func gecti() -> void:
	_son_ms = Time.get_ticks_msec()
	_satir_ms = _son_ms


func adim() -> void:
	var simdi := Time.get_ticks_msec()
	_soz_alan_yaz()
	if hud.is_choosing():
		secim_ms = simdi
	if Input.is_action_pressed("interact") or Input.is_action_pressed("use_item"):
		is_ms = simdi
	if Input.is_action_just_pressed("advance") and simdi - _son_ms < PAY_MS and simdi - _satir_ms < PAY_SINIR_MS:
		_son_ms = simdi
	var yeni := _bak(simdi)
	if yeni != [e, bosluk, tik]:
		e = yeni[0]
		bosluk = yeni[1]
		tik = yeni[2]
		_is_var = true
		hud.devam_yenile()
	if kamera != _kamera_son:
		_kamera_son = kamera
		_kamera_kare = -1
		if kamera:
			_deklansor_kur()
		_is_var = true
	if _is_var:
		_uygula()


## Sayı tuşu çantanın mı (seçim kartı açık değil ve az önce kapanmadı)
func sayi_serbest() -> bool:
	return Time.get_ticks_msec() - secim_ms >= SAYI_MS


## Vizör açıkken deklanşöre basıldı mı. Tuş bölümden alınana dek (parmak hâlâ E'de, ya da aynı kare) sayılmaz.
func deklansor() -> bool:
	return kamera and _kamera_kare >= 0 and Engine.get_process_frames() > _kamera_kare and e != KONUSMA \
		and Input.is_action_just_pressed("tespit")


func _deklansor_kur() -> void:
	if not InputMap.has_action("tespit"):
		InputMap.add_action("tespit", 0.35)
	InputMap.action_erase_events("tespit")
	for a in InputMap.action_get_events("interact"):
		var k: InputEvent = a.duplicate()
		k.device = int(a.get_meta("aygit", 0)) if a.device == KAPALI else a.device
		InputMap.action_add_event("tespit", k)


## [E'nin, Space'in, sol tıkın sahibi]
func _bak(simdi: int) -> Array:
	if hud.get_tree().paused:
		return [IKISI, IKISI, IKISI]
	var acik: bool = hud.line_open or hud._chain_running > 0 or hud.kart_bekliyor
	var pay := simdi - _son_ms < PAY_MS
	if not acik and not pay:
		return [IKISI, IKISI, IKISI]
	if not is_instance_valid(_pl) or not _pl.is_inside_tree():
		_pl = hud.get_tree().get_first_node_in_group("player")
	var donuk: bool = _pl != null and _pl.frozen
	# Kürek, halat, çekiç ritmi: Space işin
	var ritim := false
	for m in hud.get_tree().get_nodes_in_group("ritim_olcer"):
		if m.enabled:
			ritim = true
	var qte: String = hud._qte.text if hud._qte.visible else ""
	if hud._qte_ham in [hud.tr("UI_CONTINUE"), hud.tr("UI_CONTINUE_PAD")]:
		qte = ""                             # "E / Boşluk / Tık: devam" iş değil, sözü geçmenin ipucu (1): yazı E'yi sözden alıyordu
	var kol := GameState.pad
	# Oyuncu serbestken akan konuşmada Space yalnız zıplatır (aynı basış repliği de kesiyordu); E, Enter ve tık geçer
	var b := KONUSMA
	if ritim or _b_re.search(qte) != null or (qte != "" and _b_re.search(hud._qte_ham) != null) or (kol and qte.contains("A")):
		b = IS
	elif acik and not donuk:
		b = IS
	var y := _bak_e(donuk, pay, qte, b)
	if kol and not ritim and y[0] == IS and y[1] == IS and acik and not donuk:
		y[1] = IKISI          # kolda X işin: konuşmayı geçecek düğme (A) kalsın
	return y


func _bak_e(donuk: bool, pay: bool, qte: String, b: int) -> Array:
	if hud.konusurken_is or _e_var(qte) or (qte != "" and _e_var(hud._qte_ham)) or _gosterge_acik():
		return [IS, b, KONUSMA]
	# Kaçış, dövüş, mini oyun: kilit yok
	if (_pl != null and _pl.combat) or (hud._chase_box.visible and not donuk) or hud.mini_oyun_acik():
		return [IKISI, b if b == IS else IKISI, IS if _pl != null and _pl.combat else IKISI]
	# Donukken elle iş (28o, 10b'de söz akarken E bekleyen adım): istem donukken yazıldıysa E işindir; söz Space ya da tıkla geçer
	if donuk and not pay and istem_donukta and hud._prompt.text != "" and _e_var(hud._istem_ham):
		return [IS, b, KONUSMA]
	if pay or donuk:
		return [KONUSMA, b, KONUSMA]
	if _e_var(hud._istem_ham) and hud._prompt.text != "" and not _kisiye_bakiyor():
		return [IS, b, KONUSMA]
	return [KONUSMA, b, KONUSMA]


func _e_var(t: String) -> bool:
	return t != "" and (_e_re.search(t) != null or (GameState.pad and (t.contains("[X") or t.begins_with("X"))))


func _gosterge_acik() -> bool:
	for m in hud.get_tree().get_nodes_in_group("is_olcer"):
		if (m as CanvasItem).is_visible_in_tree():
			return true
	return false


func _soz_alan_yaz() -> void:
	if hud.line_open:
		_soz_alan[hud.simdiki.get("spk", "")] = true
		_soz_alan[hud.simdiki.get("kisi")] = true
	elif hud._chain_running <= 0 and hud._say_waiting <= 0:
		_soz_alan.clear()


## Kişinin KENDİ sözü sürüyor mu: şimdi o söylüyor, ya da bu konuşmada söz aldı ve konuşma bitmedi (Tolga'nın karşılığı, sıradaki
## satır). Ayak üstü söz (street_bark) de sayılır. Sınırlı işler (Props.sinirli_is) bunu sorar.
func sozu_suruyor(kisi: Node3D) -> bool:
	if not is_instance_valid(kisi):
		return false
	if hud.is_talking() and is_instance_valid(hud.last_line_who) and hud.last_line_who == kisi:
		return true
	return _soz_alan.has(kisi) or (kisi.has_meta("spk") and _soz_alan.has(kisi.get_meta("spk")))


## Odaktaki şey konuşulacak bir kişi mi: kutusu kişinin üstünde ya da kişi kutunun içinde duruyor (iş kutusu sayılmaz)
func _kisiye_bakiyor() -> bool:
	if _pl == null or _pl.focus_id == "" or (is_yazisi != "" and hud._istem_ham == is_yazisi):
		return false
	if _pl.focus_id.begins_with("npc:"):
		return true
	var g: Node3D = _pl.odak_govde()
	if g == null:
		return false
	if g.has_meta("is_kutusu"):      # koşulu tutmayan iş kutusu konuşmadır
		return not Props.is_mi(g)
	if _pl.focus_id == _kisi_id and int(g.get_instance_id()) == _kisi_govde:
		return _kisi
	_kisi_id = _pl.focus_id
	_kisi_govde = int(g.get_instance_id())
	_kisi = false
	var n: Node = g
	for i in 5:
		n = n.get_parent()
		if n == null:
			break
		if n.is_in_group("persons") or n.is_in_group("persons_hikmet"):
			_kisi = true
			return true
	for grup in ["persons", "persons_hikmet"]:
		for k in hud.get_tree().get_nodes_in_group(grup):
			var k3 := k as Node3D
			if k3 == null or not k3.is_visible_in_tree():
				continue
			var d := k3.global_position - g.global_position
			if Vector2(d.x, d.z).length() < 0.55 and absf(d.y) < 2.2:
				_kisi = true
				return true
	return false


func _uygula() -> void:
	_is_var = false
	_paylas("interact", e)
	_paylas("jump", bosluk)
	_paylas("kick", tik)
	_paylas("sword_attack", tik)
	_paylas("gun_fire", tik)
	if kamera:
		for a in InputMap.action_get_events("interact"):
			_ver(a, false)
		if not _is_var and _kamera_kare < 0:
			_kamera_kare = Engine.get_process_frames()


## `advance` ile ortak tuşlar: IS iken konuşmadan, KONUSMA iken işten alınır
func _paylas(eylem: String, sahip: int) -> void:
	for a in InputMap.action_get_events(eylem):
		for k in InputMap.action_get_events("advance"):
			if _ayni(a, k):
				_ver(a, sahip != KONUSMA)
				_ver(k, sahip != IS)


func _ayni(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return (a as InputEventKey).physical_keycode == (b as InputEventKey).physical_keycode
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	return false


func _ver(ev: InputEvent, acik: bool) -> void:
	if (ev.device != KAPALI) == acik:
		return
	if _basili(ev):
		_is_var = true            # parmak kalkınca (yoksa eylem basılı takılı kalır)
		return
	if acik:
		ev.device = int(ev.get_meta("aygit", 0))
	else:
		ev.set_meta("aygit", ev.device)
		ev.device = KAPALI


func _basili(ev: InputEvent) -> bool:
	if ev is InputEventKey:
		return Input.is_physical_key_pressed((ev as InputEventKey).physical_keycode)
	if ev is InputEventMouseButton:
		return Input.is_mouse_button_pressed((ev as InputEventMouseButton).button_index)
	if ev is InputEventJoypadButton:
		return Input.is_joy_button_pressed(int(ev.get_meta("aygit", 0)) if ev.device == KAPALI else maxi(ev.device, 0),
			(ev as InputEventJoypadButton).button_index)
	return false


## Sahne değişirken tuşlar olduğu gibi geri verilir (InputMap bölümler arasında ortaktır)
func birak() -> void:
	kamera = false
	vizor = false
	_kamera_son = false
	_kamera_kare = -1
	for eylem in ["interact", "jump", "kick", "advance", "sword_attack", "gun_fire"]:
		for ev in InputMap.action_get_events(eylem):
			if ev.device == KAPALI:
				ev.device = int(ev.get_meta("aygit", 0))
	e = IKISI
	bosluk = IKISI
	tik = IKISI
