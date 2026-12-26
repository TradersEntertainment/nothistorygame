extends Node
## Oyuncu filmi (arac/oyuncu_film.sh): kurcalayan bot --uslu --hiz=1 ile gerçek tuşlarla oynarken ekranı her `ara` saniyede
## ve her hedef değişiminde kaydeder; film.txt'ye zaman çizelgesi yazar: HEDEF, ISTEM, UYARI, REPLIK, TUS, SECIM, CAN, KARARMA,
## DONUK (oyuncunun elinden alınan süre), YIKILDI/KALKTI, ISINLANMA, EVRE, ANLAMADI, BULGU, SON.
## Ses kulakla değil günlükten denetlenir: SES (efektin adı, dB, uzaklık), ADIM (ayağın altındaki zemin değişti), SESSIZ (hiçbir şey
## duyulmayan süre), PATLADI (ses tavana vurdu), SES_YOK (dosyası yok); KARE satırındaki ses=, o aradaki en yüksek düzeydir (dB).
## Hızlı anlarda SIK saniyede bir çeker: oyuncu merdivendeyken ve her dövüşün ilk SIK_DOVUS saniyesinde.

const TUS_AD := {KEY_E: "E", KEY_SPACE: "Boşluk", KEY_C: "C", KEY_F: "F", KEY_R: "R", KEY_G: "G", -1: "sol tık", -2: "sağ tık",
	KEY_1: "1", KEY_2: "2", KEY_3: "3", KEY_ESCAPE: "Esc"}

const SIK := 1.0
const SIK_DOVUS := 5.0
const DOVUS_ARA := 6.0        # bu kadar dövüşsüz geçince sonraki dövüş yenisi sayılır (sn)

const SESSIZ_DB := -48.0      # bunun altı duyulmaz sayılır
const SESSIZ_SN := 4.0
const TAVAN_DB := -0.3
const KENDI_ADIM := 2.2       # kameradan bu kadar yakındaki adım oyuncunundur (m)

var _cal := {}                # çalar -> son konumu (yeni çalış geri sarmasından anlaşılır)
var _adim := ""
var _tepe := -80.0
var _ses_t := 0.0
var _tavan_t := -99.0
var _yok := 0
var _dov_bas := -99.0
var _dov_son := -99.0
var b
var kl := ""
var ara := 4.0
var f: FileAccess
var n := 0
var son := -99.0
var hedef := ""
var istem := ""
var uyari := ""
var evre := ""
var can := -1.0
var kara := -1.0
var donuk := -1.0
var donuk_soz := false
var donuk_top := 0.0
var kara_top := 0.0
var yikildi := false
var yer := Vector3.INF
var goz := Vector3.INF
var _sn := RegEx.create_from_string("\\d+ sn")
var seri := 0
var yol := 0.0
var hud: Node
var _tus := -999
var _tus_n := 0
var _tus_t := 0.0
var _tus_ilk := 0.0
var _tus_ne := ""
var _kare_say := 0
var _kare_t := 0.0
var _secim := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	# Koşucu yarıda kalan denemeyi yeniden açar: önceki denemenin kareleri bu filme karışmasın
	if kl.contains("/film_o/"):
		for d in DirAccess.get_files_at(kl):
			if d.begins_with("0") and d.ends_with(".jpg"):
				DirAccess.remove_absolute(kl.path_join(d))
	f = FileAccess.open(kl.path_join("film.txt"), FileAccess.WRITE)
	if Audio.has_signal("efekt_caldi"):
		Audio.connect("efekt_caldi", _efekt)
	else:
		for p in Audio._sfx:
			_cal[p] = -1.0
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is AudioStreamPlayer3D:
			_cal[n] = -1.0)


func yaz(tur: String, metin: String) -> void:
	if f == null:
		return
	f.store_line("%6.1f  %s %s" % [b.t, tur, metin.replace("\n", " / ")])
	f.flush()


func tus(k: int) -> void:
	if not TUS_AD.has(k):
		return
	if k == _tus and b.t - _tus_t < 2.5:      # art arda aynı tuş tek satırda toplanır
		_tus_n += 1
		_tus_t = b.t
		return
	_tus_dok()
	_tus = k
	_tus_ne = istem if istem != "" else uyari
	_tus_ilk = b.t
	_tus_n = 1
	_tus_t = b.t


func _tus_dok() -> void:
	if _tus != -999 and f != null:
		f.store_line("%6.1f  TUS %s%s%s" % [_tus_ilk, TUS_AD[_tus], " x%d (%.0f sn)" % [_tus_n, _tus_t - _tus_ilk] if _tus_n > 1 else "", ("  (ekranda: %s)" % _tus_ne) if _tus_ne != "" else ""])
	_tus = -999


func _process(_d: float) -> void:
	if b == null or b.ilk == null or not is_instance_valid(b.hud) or b.bitti:
		return
	var h: Hud = b.hud
	var p: Player = b.pl
	if h != hud:
		hud = h
		h.line_shown.connect(func(key: String) -> void: yaz("REPLIK", "%s: %s%s" % [key, tr(key), "  (donuk)" if p.frozen else ""]))
	if _tus != -999 and b.t - _tus_t > 2.5:
		_tus_dok()
	_kare_say += 1
	_sesler()
	var yeni: String = h._hedef_ham if h._objective_box.visible else ""
	if yeni != hedef:
		if b.sade(yeni) != b.sade(hedef):
			son = minf(son, b.t - ara + 0.7)      # yazı yerine otursun, sonra kare
		if _sn.sub(yeni, "", true) != _sn.sub(hedef, "", true):      # geri sayan saniye her sn yazılmaz
			yaz("HEDEF", yeni if yeni != "" else "(yok)")
		hedef = yeni
	var i: String = h._prompt.text if h._prompt.visible else ""
	if b.sade(i) != b.sade(istem) and i != "":
		yaz("ISTEM", i)
	istem = i
	var q: String = h._qte.text if h._qte.visible else ""
	if b.sade(q) != b.sade(uyari) and q != "":
		yaz("UYARI", q)
	uyari = q
	var e := str(b.ilk.get("phase"))
	if e != evre:
		yaz("EVRE", e)
		evre = e
	if can >= 0.0 and p.hp < can - 1.0:
		yaz("CAN", "%.0f -> %.0f" % [can, p.hp])
	can = p.hp
	if p.is_down != yikildi:
		yikildi = p.is_down
		yaz("YIKILDI" if yikildi else "KALKTI", "yer=%s" % p.global_position.snappedf(0.1))
	if h.is_choosing() != _secim:
		_secim = h.is_choosing()
		if _secim:
			var ss: PackedStringArray = []
			for c in h._choice_box.get_children():
				if c is Button or c is Label:
					ss.append(str(c.text))
			yaz("SECIM", " | ".join(ss))
	var k: bool = h._fade.color.a > 0.6
	if k and kara < 0.0:
		kara = b.t
	elif not k and kara >= 0.0:
		kara_top += b.t - kara
		yaz("KARARMA", "%.1f sn" % (b.t - kara))
		kara = -1.0
	if p.frozen and donuk < 0.0:
		donuk = b.t
		donuk_soz = false
	elif p.frozen:
		donuk_soz = donuk_soz or h.line_open
	elif donuk >= 0.0:
		donuk_top += b.t - donuk
		if b.t - donuk >= 1.0:
			yaz("DONUK", "%.1f sn%s" % [b.t - donuk, " (konuşma)" if donuk_soz else ""])
		donuk = -1.0
	var g: Vector3 = p.camera.global_position
	if yer != Vector3.INF:
		var m := goz.distance_to(g)      # gözün sıçraması (gövde atlayıp kamera süzülüyorsa oyuncu görmez)
		yol += minf(yer.distance_to(p.global_position), 1.0)
		if m > 3.0:
			yaz("ISINLANMA", "%.1f m%s" % [m, " (kararmada)" if k else ""])
			seri = 0 if k else 3
	yer = p.global_position
	goz = g
	if seri > 0:      # göz önünde sıçrama: art arda üç kare daha
		seri -= 1
		_cek()
	elif b.t - son >= (minf(SIK, ara) if _hizli_an(p) else ara):
		son = b.t
		_cek()


func _sesler() -> void:
	for c in _cal.keys():
		if not is_instance_valid(c):
			_cal.erase(c)
			continue
		var y: float = c.get_playback_position() if c.playing else -1.0
		if y >= 0.0 and (_cal[c] < 0.0 or y < _cal[c] - 0.02) and c.stream != null:
			_efekt("", _ses_adi(c.stream), c.global_position if c is AudioStreamPlayer3D else null, c.volume_db)
		_cal[c] = y
	var say: Variant = Audio.get("sayac")
	if say is Dictionary and int(say.get("yok", 0)) > _yok:
		_yok = int(say["yok"])
		yaz("SES_YOK", "dosyası olmayan efekt istendi (toplam %d)" % _yok)
	var db := AudioServer.get_bus_peak_volume_left_db(0, 0)
	_tepe = maxf(_tepe, db)
	if db > TAVAN_DB and b.t - _tavan_t > 2.0:
		_tavan_t = b.t
		yaz("PATLADI", "ses tavana vurdu (%.1f dB)" % db)
	if db > SESSIZ_DB or get_tree().paused:
		if b.t - _ses_t > SESSIZ_SN:
			yaz("SESSIZ", "%.0f sn hiçbir ses duyulmadı" % (b.t - _ses_t))
		_ses_t = b.t


## Oyun sesleri kopyalayarak çalar (yolu boş kalır): ad, ses önbelleğinden bulunur
func _ses_adi(a: AudioStream) -> String:
	var y: String = a.resource_path
	if y == "":
		var k: Variant = Audio._cache.find_key(a)
		y = str(k).get_slice("#", 0) if k != null else ""
	return y.get_file().get_basename().rstrip("0123456789").trim_suffix("_")


func _efekt(istenen: String, dosya: String, nokta: Variant, db: float) -> void:
	var kam := get_viewport().get_camera_3d()
	var uz := kam.global_position.distance_to(nokta) if nokta is Vector3 and kam != null else 0.0
	if dosya.begins_with("footstep_"):
		var z := dosya.trim_prefix("footstep_")
		if z != _adim and z != "slipper" and uz < KENDI_ADIM:
			_adim = z
			yaz("ADIM", "%s (%.0f dB)" % [z, db])
	elif dosya != "":
		yaz("SES", "%s%s %.0f dB%s" % [dosya, " (istenen %s)" % istenen if istenen != "" and istenen != dosya else "", db, " %.0f m" % uz if nokta is Vector3 else ""])


func _hizli_an(p: Player) -> bool:
	if p.combat or not get_tree().get_nodes_in_group("active_duel").is_empty():
		if b.t - _dov_son > DOVUS_ARA:
			_dov_bas = b.t
		_dov_son = b.t
	return p.ladder != null or b.t - _dov_bas < SIK_DOVUS


func _cek() -> void:
	if DisplayServer.get_name() == "headless":
		return
	n += 1
	var no := n
	var z: float = b.t
	var hizi := _kare_say / maxf(Time.get_ticks_msec() / 1000.0 - _kare_t, 0.01)
	_kare_say = 0
	_kare_t = Time.get_ticks_msec() / 1000.0
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	im.save_jpg(kl.path_join("%04d_%04ds.jpg" % [no, int(z)]), 0.86)
	yaz("KARE", "%04d yer=(%.0f, %.1f, %.0f) yol=%.0f kare/sn=%.0f ses=%.0f" % [no, yer.x, yer.y, yer.z, yol, hizi, _tepe])
	_tepe = -80.0


func son_yaz(neden: String) -> void:
	_tus_dok()
	if donuk >= 0.0:
		donuk_top += b.t - donuk
	yaz("SON", "%s | %d sn, %d kare, donuk %d sn, kararma %d sn, yürünen %d m | evre=%s hedef=\"%s\" istem=\"%s\" yer=%s | %s" % [neden, int(b.t), n, int(donuk_top), int(kara_top),
		int(yol), evre, hedef, istem, yer.snappedf(0.1), str(b.sayac)])
	f = null
