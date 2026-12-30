extends Node
## Müzik ve ses efektleri. Müzik sahneye göre kendiliğinden seçilir (bölüm → parça; sahne dosyasındaki music, ambience,
## steps meta alanları tablodan önce gelir: chapter8y.tscn),
## sahneler istediğinde music()/sfx() ile değiştirir. Dosya yoksa sessizce geçer.

const MUSIC_DIR := "res://assets/audio/music/"
const KUSATMA_DIR := "res://assets/muzik/"      # kuşatmanın yükselen parçaları (kaynak dosyası; içe aktarma istemez)
const SFX_DIR := "res://assets/audio/sfx/"
const CHAPTER_MUSIC := {"main": "theme", "chapter1": "garage", "chapter2": "chase", "chapter3": "bureau",
	"chapter4": "stealth", "chapter5": "garage", "chapter6": "camp_day", "chapter7": "bureau",
	"chapter8": "tension", "chapter9": "camp_day", "chapter10": "camp_day", "chapter10b": "foundry", "chapter10h": "byzantium", "chapter10z": "kitchen", "chapter10g": "galata", "chapter10a": "byzantium", "chapter16": "chicken", "chapter17": "sea_byzantine", "chapter18": "camp_day", "chapter19": "sea_byzantine", "chapter21": "tunnel", "chapter20": "siege_dread", "chapter22": "siege_dread_rise", "chapter23": "byzantium", "chapter24": "byzantium_evening", "chapter25": "camp_night", "chapter26": "siege_dread", "chapter27": "galata", "chapter0": "tension", "chapter10l": "tunnel", "chapter12b": "byzantium_evening", "chapter11": "confrontation",
	"chapter17o": "camp_night", "chapter32o": "camp_day", "chapter19o": "sea_ottoman", "chapter20o": "siege_muster", "chapter21o": "tunnel", "chapter22o": "siege_muster", "chapter24o": "camp_night", "chapter26o": "siege_muster", "chapter18b": "byzantium", "chapter36b": "siege_dread",
	# Kuşatmanın geri kalanı: tanımsızken önceki bölümün parçası sürüyordu (38O'da 26O'nun gece parçası öğlene dek çaldı)
	"chapter28o": "march_ottoman", "chapter29": "sea_byzantine", "chapter29o": "sea_ottoman", "chapter30": "siege_dread_rise", "chapter30o": "siege_muster",
	"chapter31o": "conquest_aftermath", "chapter33o": "march_ottoman", "chapter34o": "foundry", "chapter35o": "march_ottoman", "chapter37o": "siege_muster",
	"chapter38o": "sea_ottoman", "chapter39o": "conquest_aftermath", "chapter41o": "drill", "chapter42b": "drill_byzantine", "chapter43o": "audience",
	"chapter12": "audience", "chapter13": "garage", "chapter14": "bureau", "chapter15": "theme"}
## ElevenLabs ile üretilen yeni parçalar henüz yoksa eskisine düşülür (tools/music_gen.py)
const MUSIC_FALLBACK := {"stealth": "camp_night", "tension": "garage", "confrontation": "camp_night", "audience": "tender",
	"countdown": "chase", "walls_night": "camp_night", "tunnel": "camp_night", "foundry": "camp_day", "chicken": "chase",
	"halay_1977": "camp_day", "wedding_1977": "tender",
	# Kuşatmanın taraf parçaları (tools/music_gen.py) üretilene dek en yakın eski parçaya düşülür
	"march_ottoman": "camp_day", "battle_ottoman": "chase", "battle_byzantine": "walls_night", "sea_ottoman": "chase",
	"sea_byzantine": "walls_night", "walls_night_ottoman": "camp_night", "conquest_aftermath": "byzantium_evening",
	"siege_dread": "walls_night", "siege_dread_rise": "battle_byzantine", "siege_muster": "walls_night_ottoman", "siege_march": "battle_ottoman", "siege_assault": "battle_ottoman",
	"drill": "camp_day", "drill_byzantine": "byzantium"}
const CHAPTER_AMBIENCE := {"chapter32o": "crowd_camp", "chapter34o": "crowd_camp", "chapter1": "amb_rain", "chapter2": "amb_shore_day", "chapter3": "fluorescent", "chapter4": "night_camp",
	"chapter5": "city_2026", "chapter6": "crowd_camp", "chapter7": "fluorescent", "chapter8": "fluorescent",
	"chapter9": "crowd_camp", "chapter10": "crowd_camp", "chapter10b": "crowd_camp", "chapter10z": "crowd_camp", "chapter10g": "crowd_camp", "chapter11": "night_camp", "chapter20o": "amb_battle_o", "chapter22o": "amb_battle_o", "chapter24o": "amb_camp_night_o", "chapter13": "fluorescent",
	"chapter14": "fluorescent", "chapter15": "city_2026",
	# Kuşatma: gece surda rüzgâr, uzak konuşmalar, cırcır; denizde dalga; şehirde uzak kalabalık ve kuşlar
	"chapter17": "fluorescent", "chapter17o": "amb_sea_night", "chapter18": "amb_shore_day", "chapter18b": "amb_wall_day", "chapter19": "amb_sea_night",
	"chapter19o": "amb_sea_night", "chapter20": "amb_battle_b", "chapter21": "amb_wall_night", "chapter21o": "amb_tunnel", "chapter10l": "amb_tunnel",
	"chapter22": "amb_battle_b", "chapter36b": "amb_battle_b", "chapter23": "amb_city_day", "chapter24": "amb_city_day", "chapter25": "amb_camp_night_o",
	"chapter26": "amb_battle_b", "chapter26o": "amb_battle_o", "chapter10h": "amb_city_day",
	"chapter12b": "amb_wall_day", "chapter12": "crowd_camp", "chapter16": "crowd_camp", "chapter27": "amb_shore_day", "chapter0": "amb_wall_night",
	# Savaş ve deniz (ElevenLabs, tools/amb_gen.py): taraf ortam sesleri
	"chapter29": "amb_sea_battle", "chapter29o": "amb_sea_battle", "chapter30": "amb_battle_b", "chapter30o": "amb_battle_o",
	"chapter33o": "amb_shore_day", "chapter37o": "amb_battle_o", "chapter38o": "amb_sea_night", "chapter39o": "amb_city_day",
	"chapter41o": "crowd_camp", "chapter42b": "amb_city_day", "chapter43o": "crowd_camp"}
## Ayak sesi zemini: ordugâh çimen, Büro ve kançılarya ahşap, gerisi taş
const CHAPTER_STEPS := {"chapter4": "grass", "chapter6": "grass", "chapter7": "grass", "chapter9": "grass", "chapter10": "grass", "chapter10b": "grass", "chapter10z": "grass", "chapter16": "grass",
	"chapter11": "grass", "chapter3": "office", "chapter10a": "wood", "chapter14": "wood", "chapter12": "wood", "chapter17": "office", "chapter19o": "wood", "chapter22o": "grass", "chapter24o": "grass", "chapter17o": "grass", "chapter18": "wood",
	"chapter41o": "soft", "chapter42b": "soft",
	# Açık arazi, toprak altı ve gemi: adı ve malzemesi olmayan katı burada taş değil (ADIM_ZEMIN taraması, 27 Aralık)
	"chapter8y": "grass", "chapter43o": "grass", "chapter32o": "grass", "chapter10l": "soft", "chapter20o": "soft", "chapter21": "soft", "chapter21o": "soft", "chapter28o": "soft",
	"chapter33o": "soft", "chapter34o": "soft", "chapter35o": "soft", "chapter36b": "soft", "chapter37o": "soft", "chapter19": "wood", "chapter29": "wood", "chapter29o": "wood"}      # talim meydanları sıkıştırılmış kum
const MUSIC_DB := -14.0
const AMBIENCE_DB := -20.0

var _music: Array[AudioStreamPlayer] = []
var _cur := 0
var _music_name := ""
var _music_tw: Tween
var _ambience: AudioStreamPlayer
var _ambience_name := "none"        # başlangıçta hiçbir şey çalmıyor ("" oda tonu demek)
var _sfx: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _scene_path := ""
var _scene_id := 0        # aynı bölüm yeniden açılınca ("Tekrar oyna", "Bölümün başına dön") yol aynı kalır, sahne değişir
var step_surface := "stone"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		p.bus = "Music"
		add_child(p)
		_music.append(p)
	_ambience = AudioStreamPlayer.new()
	_ambience.volume_db = AMBIENCE_DB
	_ambience.bus = "SFX"
	add_child(_ambience)
	for i in HAVUZ:
		var s := AudioStreamPlayer.new()
		s.bus = "SFX"
		add_child(s)
		_sfx.append(s)
	for i in HAVUZ_3D:
		var u := AudioStreamPlayer3D.new()
		u.bus = "SFX"
		u.process_mode = Node.PROCESS_MODE_PAUSABLE      # oyun durunca dünyanın sesi de durur
		u.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(u)
		_sfx3.append(u)
	var isci := preload("res://scripts/ses/is_sesi.gd").new()      # çalışan kişilerin çekiç, kürek, süpürge sesi
	isci.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(isci)
	var ates := preload("res://scripts/ses/ates_sesi.gd").new()      # yakındaki alevler çıtırdar
	ates.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ates)
	_soz_onceligi()


func _process(_delta: float) -> void:
	_akis_bak()
	for u in _sfx3:      # konumlu ses kaynağıyla birlikte gider
		if u.playing:
			var n: Variant = (_bilgi[u] as Array)[2]
			if is_instance_valid(n) and (n as Node3D).is_inside_tree():
				u.global_position = (n as Node3D).global_position
	# Sahne değişince bölümün müziğine geç
	var scene := get_tree().current_scene
	if scene == null or scene.get_instance_id() == _scene_id:
		return
	_scene_id = scene.get_instance_id()
	_scene_path = scene.scene_file_path
	var key := _scene_path.get_file().get_basename()
	# Gerilim düzeyi bölümündür: önceki bölümün düzeyi kalınca yeni bölümde ilk dövüşten sonra müzik en üst düzeyde takılı kalıyordu
	_int_base = ""
	_int_level = 0
	# Önceki sahnenin uzun efektleri (kalabalık uğultusu, patlama kuyruğu) yeni sahneye taşmasın
	for p in _sfx:
		if p.playing and p.stream and p.stream.get_length() > 4.0:
			p.stop()
	for u in _sfx3:
		u.stop()
	set_underwater(false)
	ambience(scene.get_meta("ambience") if scene.has_meta("ambience") else _level_ambience(scene, CHAPTER_AMBIENCE.get(key, "")))
	_ambience.volume_db = ROOM_DB if _ambience_name == "" else AMBIENCE_DB      # önceki sahne kısıp gittiyse (10b) aynı adlı ses kısık kalıyordu
	# Sahne kendi zeminini seçebilir (ordugâhtan gelen bölümün Bizans dalı taşta yürür; çimen sesi çıkıyordu)
	step_surface = scene.get_meta("steps") if scene.has_meta("steps") else CHAPTER_STEPS.get(key, "stone")
	# Sahne kendi parçasını seçebilir (ör. Bölüm 4: ordugâh ya da Bizans surları)
	if scene.has_meta("music"):
		music(scene.get_meta("music"))
	elif CHAPTER_MUSIC.has(key):
		music(CHAPTER_MUSIC[key])


## Döngülü ve tek seferlik kopyalar ayrı önbellekte: aynı dosya (ör. crowd_camp) hem ordugâh ortam sesi (döngü)
## hem savaş efekti olarak çalınıyor; tek kaynak paylaşılınca efekt de döngüye girip bölümler boyu sürüyordu.
## Bölüm dosyası birden çok yere gidebiliyor (Bölüm 6: ordugâh ya da Bizans): açılışta kurulan seviye ortam sesini belirler.
const LEVEL_AMBIENCE := {"ByzCity": "amb_city_day", "Galata": "amb_shore_day"}


func _level_ambience(scene: Node, fallback: String) -> String:
	for c in scene.get_children():
		var sc: Script = c.get_script()
		if sc and LEVEL_AMBIENCE.has(sc.get_global_name()) and fallback != "amb_wall_day":      # surda (12B) sur rüzgârı
			return LEVEL_AMBIENCE[sc.get_global_name()]
	return fallback


func _load(path: String, loop: bool) -> AudioStream:
	var key := path + ("#loop" if loop else "")
	if _cache.has(key):
		return _cache[key]
	if not ResourceLoader.exists(path):
		_cache[key] = null
		return null
	var s: AudioStream = (load(path) as AudioStream).duplicate()
	_cache[key] = s
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = loop
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = loop
	return s


## Müziği yumuşak geçişle değiştirir. "" müziği susturur.
func music(track: String, fade := 1.5) -> void:
	if track == _music_name:
		return
	_music_name = track
	# Önceki geçiş bitmeden yenisi gelirse eskisi öldürülür: yoksa eski geçişin "sustur" komutu az önce başlayan
	# parçayı durduruyor ya da sesini -80 dB'ye çekiyordu; müzik dakikalarca susuyordu (ses denetimi: bölüm sonu akış
	# şeması 58 sn sessiz, 24'te byzantium_evening hiç çalmadı)
	if _music_tw and _music_tw.is_valid():
		_music_tw.kill()
	var old := _music[_cur]
	_cur = 1 - _cur
	var nu := _music[_cur]
	var tw := create_tween().set_parallel(true)
	_music_tw = tw
	tw.tween_property(old, "volume_db", -80.0, fade)
	var s := _music_stream(track) if track != "" else null
	if s != null:
		var ak := _bolumler(track)
		_akis_i = 0
		nu.stream = s
		nu.volume_db = -80.0
		nu.play(float(ak[0][1]) if not ak.is_empty() else 0.0)
		tw.tween_property(nu, "volume_db", MUSIC_DB, fade)
	elif nu.playing:
		# Öldürülen geçişin yarıda kalan parçası da sussun
		tw.tween_property(nu, "volume_db", -80.0, minf(fade, 0.8))
		tw.chain().tween_callback(nu.stop)
	tw.chain().tween_callback(old.stop)


## Yükselen parçalar düz döngüye girmez, bölümlerden kurulur: [dosya, başlangıç, bitiş]. Sırayla çalar, son bölüm yinelenir; her geçiş
## vuruşları üst üste gelen iki yer arasında, eşit güçlü. Böylece parça sondaki sönüşe hiç varmaz, sakin giriş yalnız bir kez duyulur.
const AKIS := {
	"siege_dread": [["siege_dread", 0.0, 110.94], ["siege_dread", 40.66, 110.94]],
	"siege_dread_rise": [["siege_dread_rise", 0.0, 110.67], ["siege_dread_rise", 26.66, 110.67]],
	# Hücumdan önceki bekleyiş: tek başına yanık ezgi, ardından yürüyüşün uzaktan gelen davulu
	"siege_muster": [["siege_muster", 0.0, 25.6], ["siege_assault", 0.0, 34.32], ["siege_assault", 0.57, 34.32]],
	"siege_march": [["siege_march", 0.0, 105.85], ["siege_march", 25.86, 105.85]],
	# Göğüs göğüse: davulun tek başına çaldığı giriş atlanır, gür yerinden başlar
	"siege_assault": [["siege_assault", 62.5, 106.92], ["siege_assault", 42.55, 106.92]],
}
const GECIS_SN := 2.5
var _akis_i := 0


## Parçanın bölümleri; dosyası yoksa boş (yedek parça düz döngüde çalar). HIZ: her karede sorulur; dosyanın varlığı diske değil listeye
## sorulur (Audio._process'in 0,36 ms'sinin 0,32'si buydu)
func _bolumler(track: String) -> Array:
	var l: Array = AKIS.get(_parca(track), [])
	return l if not l.is_empty() and DosyaVar.var_mi(KUSATMA_DIR + String(l[0][0]) + ".res") else []


func _akis_bak() -> void:
	var l := _bolumler(_music_name) if AKIS.has(_parca(_music_name)) else []
	if l.is_empty():
		return
	var p := _music[_cur]
	var son := float(l[_akis_i][2])
	if not p.playing or p.get_playback_position() < son:
		return
	var gec := p.get_playback_position() - son
	_akis_i = mini(_akis_i + 1, l.size() - 1)
	if _music_tw and _music_tw.is_valid():
		_music_tw.kill()
	_cur = 1 - _cur
	var nu := _music[_cur]
	nu.stream = _load(KUSATMA_DIR + String(l[_akis_i][0]) + ".res", false)
	nu.volume_db = -80.0
	nu.play(float(l[_akis_i][1]) + gec)
	var tw := create_tween().set_parallel(true)
	_music_tw = tw
	tw.tween_method(func(x: float) -> void:
		nu.volume_db = MUSIC_DB + linear_to_db(maxf(sin(x * PI * 0.5), 0.0001))
		p.volume_db = MUSIC_DB + linear_to_db(maxf(cos(x * PI * 0.5), 0.0001)), 0.0, 1.0, GECIS_SN)
	tw.chain().tween_callback(p.stop)


## Kuşatma parçalarının büyük vuruşları (sn, dosyanın kendi saatinde): hücum, çarpma, top atışı gibi anlar sabit süreye değil müziğe kilitlensin
const VURUS := {
	"siege_muster": [4.98, 10.62, 14.53, 18.31, 22.95],
	"siege_march": [4.99, 9.99, 15.0, 21.68, 43.77, 58.4, 68.35, 75.01, 88.35],      # 4,99: bütün davullar birden girer (−34 → −18 dB)
	"siege_assault": [21.24, 24.99, 32.49, 39.99, 44.99, 51.27, 56.26, 67.5, 71.27, 92.49],
}


## Şu an çalan: [dosya adı, yeri (sn)]; susuyorsa ["", 0]
func muzik_yeri() -> Array:
	var p := _music[_cur]
	if not p.playing or p.stream == null:
		return ["", 0.0]
	var l := _bolumler(_music_name)
	return [String(l[_akis_i][0]) if not l.is_empty() else _parca(_music_name), p.get_playback_position()]


## Çalan parçanın sıradaki büyük vuruşuna kaç saniye var (en_az saniyeden yakınını atlar); vuruşu bilinmiyorsa ya da kalmadıysa -1
func vurusa(en_az := 0.0) -> float:
	var y := muzik_yeri()
	for v: float in VURUS.get(y[0], []):
		if v - float(y[1]) >= en_az:
			return v - float(y[1])
	return -1.0


## "tension" 2026'nın garajı için yapıldı (saat tıkırtısı, synth). 1453'te aynı adla istenince kuşatmanın gerilimi çalar.
const GARAJ_GERILIMI := ["chapter5", "chapter8"]

func _parca(track: String) -> String:
	if track == "tension" and not (_scene_path.get_file().get_basename() in GARAJ_GERILIMI):
		return "siege_dread"
	return track


## Savaş yoğunluğu: aynı bölümde gerilim arttıkça bir üst parçaya geçilir (0 sakin .. 3 göğüs göğüse). Bölüm
## kendi taban parçasıyla çağırmazsa çalan parça taban sayılır. Surun içi bekler ve boğulur, dışı cesaretlenir ve yürür.
const INTENSITY_TRACKS := {
	"walls_night": ["walls_night", "siege_dread", "siege_dread_rise", "siege_dread_rise"],
	"siege_dread": ["siege_dread", "siege_dread", "siege_dread_rise", "siege_dread_rise"],
	"walls_night_ottoman": ["walls_night_ottoman", "siege_muster", "siege_march", "siege_assault"],
	"siege_muster": ["siege_muster", "siege_muster", "siege_march", "siege_assault"],
	"siege_march": ["siege_march", "siege_march", "siege_march", "siege_assault"],
	"camp_day": ["camp_day", "confrontation", "confrontation", "chase"],
	"camp_night": ["camp_night", "confrontation", "confrontation", "chase"],
	"byzantium": ["byzantium", "siege_dread", "siege_dread_rise", "chase"],
}
var _int_base := ""
var _int_level := 0


## Gerilim ve nefes: kazanılan çatışmadan sonra müzik en sakin kademeye iner, `sn` sonra eski kademesine döner. Bu arada bölüm
## başka kademe ya da parça isterse o geçerlidir.
var _nefes_no := 0


func nefes(donus: int, sn := 22.0) -> void:
	intensity(0)
	if donus <= 0:
		return
	var no := _nefes_no
	var parca := _music_name
	if GameState.autotest:
		print("NEFES basladi donus=%d parca=%s" % [donus, parca])
	await get_tree().create_timer(sn, false).timeout
	if no == _nefes_no and parca == _music_name:
		intensity(donus)


func intensity(level: int, base := "") -> void:
	_nefes_no += 1
	if base == "walls_night" and _scene_path.get_file().get_basename().ends_with("o"):
		base = "walls_night_ottoman"      # Osmanlı bölümü: surun dışındayız
	if base != "":
		_int_base = base
	elif _int_base == "" or not (_music_name in INTENSITY_TRACKS.get(_int_base, [])):
		_int_base = _music_name
	var list: Array = INTENSITY_TRACKS.get(_int_base, [])
	if list.is_empty():
		return
	_int_level = clampi(level, 0, list.size() - 1)
	music(list[_int_level], 0.8)


func intensity_level() -> int:
	return _int_level


## Kısa vurgu sesi (stinger): efektlerin bileşimi; o sırada müzik bir an kısılır (Music bus'ına eklenen yükseltici).
const STINGERS := {
	"parry": [["kilic", 0.5, 1.0, 0.0], ["demir_kucuk", -5.0, 1.15, 0.06]],
	"hit": [["darbe", -7.0, 1.05, 0.0]],
	"hurt": [["darbe", -6.6, 0.85, 0.0], ["davul", -7.0, 1.15, 0.0]],
	"kill": [["davul", 0.4, 0.97, 0.0], ["savur", -7.4, 0.9, 0.05]],
	"victory": [["davul", 1.8, 0.95, 0.0], ["davul", 0.0, 0.95, 0.35], ["sevinc", -1.0, 1.0, 0.4]],
	"cannon": [["gumbur", 0.7, 0.9, 0.0]],
	"banner": [["davul", 0.4, 0.9, 0.0], ["davul", 0.4, 0.9, 0.45], ["sevinc", 3.0, 1.0, 0.5], ["can", -4.4, 0.85, 0.9]],
	"heart": [["davul", -13.0, 0.75, 0.0], ["davul", -17.0, 0.75, 0.22]],
	"warn": [["saat", -1.8, 0.93, 0.0], ["davul", -0.2, 1.07, 0.0]],
}
var _duck: AudioEffectAmplify
var _duck_tw: Tween


func stinger(name: String, duck_db := -7.0) -> void:
	for e in STINGERS.get(name, []):
		if float(e[3]) <= 0.0:
			_cal(e[0], null, e[1], e[2], 0.0, 0.0, true)
		else:
			get_tree().create_timer(float(e[3]), true, false, true).timeout.connect(_cal.bind(e[0], null, e[1], e[2], 0.0, 0.0, true))
	duck(duck_db, 0.45)


## Müziği kısa bir süre kısar (vurgu sesi, patlama, önemli replik).
func duck(db := -7.0, sec := 0.45) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus < 0:
		return
	if _duck == null:
		_duck = AudioEffectAmplify.new()
		AudioServer.add_bus_effect(bus, _duck)
	if _duck_tw and _duck_tw.is_valid():
		_duck_tw.kill()
	_duck.volume_db = db
	_duck_tw = create_tween()
	_duck_tw.set_ignore_time_scale(true)
	_duck_tw.tween_interval(sec * 0.4)
	_duck_tw.tween_property(_duck, "volume_db", 0.0, sec * 0.6)


## Önce ElevenLabs .mp3'ü, yoksa eski .ogg'u, o da yoksa yedek parçayı çalar.
func _music_stream(track: String) -> AudioStream:
	track = _parca(track)
	var ak := _bolumler(track)
	if not ak.is_empty():
		for b: Array in ak:      # sonraki bölümlerin dosyası da şimdiden okunur
			_load(KUSATMA_DIR + String(b[0]) + ".res", false)
		return _load(KUSATMA_DIR + String(ak[0][0]) + ".res", false)
	for ext in [".mp3", ".ogg"]:
		if ResourceLoader.exists(MUSIC_DIR + track + ext):
			return _load(MUSIC_DIR + track + ext, track not in ["credits", "explosion_slowmo", "wedding_1977"])
	if MUSIC_FALLBACK.has(track):
		return _music_stream(MUSIC_FALLBACK[track])
	return null


func current_music() -> String:
	return _music_name


## Döngülü ortam sesi (ordugâh kalabalığı, gece, şehir, floresan). "" susturur.
## "" sessizlik değil, kısık oda tonudur (amb_room, ROOM_DB): ortam sesi kapatılan iç mekânlarda replikler boşlukta
## çalıyor, "monolog dinliyor gibi" oluyordu (oyuncu bildirdi; AudioAudit "bare"/"drop"). Gerçek sessizlik: "none"
## (akış şeması gibi oyun dışı ekranlar).
const ROOM_TONE := "amb_room"
const ROOM_DB := -30.0


func ambience(name: String) -> void:
	if name == _ambience_name:
		return
	_ambience_name = name
	_ambience.stop()
	if name == "none":
		return
	var file := ROOM_TONE if name == "" else name
	_ambience.volume_db = ROOM_DB if name == "" else AMBIENCE_DB
	var s := _load(SFX_DIR + file + ".ogg", true)
	if s != null:
		_ambience.stream = s
		_ambience.play()


## Duraklatma (menü, büyük harita, foto kipi): oyun ağacındaki çalarları motor kendisi durdurur; her zaman işleyen
## çalarlar (müzik, ortam sesi, efekt havuzu, replik sesi, mırıltı) burada durur ve devamda kaldıkları yerden sürer.
## Eskiden menü açıkken müzik, ortam sesi ve süren replik çalmaya devam ediyordu. Ağaç durdurulduktan sonra çağrılır;
## menünün kendi sesleri (açılış, ayarlardaki Tolga yorumları) sonradan başladığı için çalar.
var _held: Array[Node] = []


func hold(on: bool) -> void:
	if on:
		_hold_in(get_tree().root)
		return
	for p in _held:
		if is_instance_valid(p):
			p.set("stream_paused", false)
	_held.clear()


func _hold_in(n: Node) -> void:
	for c in n.get_children():
		if (c is AudioStreamPlayer or c is AudioStreamPlayer2D or c is AudioStreamPlayer3D) and c.can_process() \
				and c.get("playing") and not c.get("stream_paused"):
			c.set("stream_paused", true)
			_held.append(c)
		_hold_in(c)


func held() -> bool:
	return not _held.is_empty()


## Efektler tabloyla çalar (scripts/ses/efekt_tablo.gd): ad bir iş ("cuval_birak"), kayıt ailesi ("cuval") ya da eski ad ("land_thud") olabilir.
## Havuz öncelikli: doluysa en önemsiz, en eski ses yerini verir (eskiden 6 çalar doluyken yeni ses sessizce düşüyordu).
## Aynı ses 60 ms içinde aynı yerden ikinci kez gelirse üst üste binmez, yüksek olanı kalır.
const Tablo := preload("res://scripts/ses/efekt_tablo.gd")
const DosyaVar := preload("res://scripts/veri/dosya_var.gd")
const HAVUZ := 20
const HAVUZ_3D := 28
const BINME_MS := 60
signal efekt_caldi(ad: String, dosya: String, yer: Variant, db: float)      # ses günlüğü (film, denetim)
var sayac := {"calan": 0, "dusen": 0, "kesilen": 0, "birlesen": 0, "yok": 0}
var _sfx3: Array[AudioStreamPlayer3D] = []
var _bilgi := {}        # çalar → [öncelik, başladığı an (ms), izlediği düğüm]
var _son := {}          # aile → [an (ms), çalar, yer]
var _sfx_tek := {}      # ad → tek dosyası var mı (yoksa _1, _2, …); her çağrıda diske sorulmaz


## Yeni bölümler bunu çağırır: Audio.efekt("cuval_birak", dugum). yer: düğüm ya da nokta (boş: ekranın önünde); db_ek tablodaki seviyeye eklenir
func efekt(ad: String, yer: Variant = null, db_ek := 0.0, perde_ek := 1.0) -> Node:
	return _cal(ad, yer, db_ek + (float(Tablo.AILE[ad][1]) if Tablo.AILE.has(ad) else 0.0), perde_ek)


var _son_cal := 0      # son efektin anı (ms)


## Oyuncunun el hareketi (Player.hand_gesture: reach, show, give, throw, pour, write, rub, mouth): o işin kendi sesi yoksa hafif el sesi
func el(tur: String) -> void:
	const EL := {"reach": "el_uzan", "show": "el_ver", "give": "el_ver", "throw": "el_at", "toss": "el_at", "pour": "el_dok", "write": "el_yaz", "rub": "el_sur", "mouth": "el_agiz"}
	if not EL.has(tur):
		return
	await get_tree().create_timer(0.14, false).timeout
	if Time.get_ticks_msec() - _son_cal > 320:
		efekt(EL[tur])


## Ekranın önünde çalan efekt (oyuncunun kendi eli, arayüz). Ayak sesi gibi çeşitli olanların adı "_1".."_8" olmadan verilir.
func sfx(name: String, volume_db := -6.0, pitch := 1.0) -> void:
	_cal(name, null, volume_db, pitch)


func _cal(ad: String, yer: Variant, db: float, perde: float, birim := 0.0, menzil := 0.0, vurgu := false) -> Node:
	var c: Array = Tablo.coz(ad, perde)
	var aile: String = c[0]
	var a: Array = c[3]
	db += float(c[1])
	perde = float(c[2]) * randf_range(1.0 - float(a[2]), 1.0 + float(a[2]))
	var nokta := Vector3.ZERO
	var dugum: Node3D = null
	var gec := 0.0
	if yer != null:
		if yer is Vector3:
			nokta = yer
		elif is_instance_valid(yer) and yer is Node3D and (yer as Node3D).is_inside_tree():
			dugum = yer
			nokta = dugum.global_position
		else:
			return null
		var kam := get_viewport().get_camera_3d()
		var uz := kam.global_position.distance_to(nokta) if kam else 0.0
		for u: Array in Tablo.UZAK.get(aile, []):
			if uz >= float(u[0]):
				aile = u[1]
				a = Tablo.AILE[aile]
				break
		if menzil <= 0.0:
			birim = float(a[3])
			menzil = float(a[4])
		if uz > menzil:
			return null
		if uz > 17.0 and aile in Tablo.GECIKEN:      # önce ışık ve duman, sonra ses
			gec = uz / 340.0
	db = minf(db, float(a[6]))
	if gec > 0.0:
		get_tree().create_timer(gec, false).timeout.connect(_cal_simdi.bind(ad, aile, a, dugum, nokta, true, db, perde, birim, menzil, true, _scene_id))
		return null
	return _cal_simdi(ad, aile, a, dugum, nokta, yer != null, db, perde, birim, menzil, vurgu, _scene_id)


func _cal_simdi(ad: String, aile: String, a: Array, dugum: Variant, nokta: Vector3, konumlu: bool, db: float, perde: float, birim: float, menzil: float, vurgu: bool, sahne: int) -> Node:
	if sahne != _scene_id:
		return null
	var ms := Time.get_ticks_msec()
	if _son.has(aile) and not vurgu:
		var o: Array = _son[aile]
		if ms - int(o[0]) < BINME_MS and (o[1] as Node).is_class("AudioStreamPlayer3D") == konumlu and (not konumlu or (o[2] as Vector3).distance_to(nokta) < 4.0):
			o[1].volume_db = maxf(o[1].volume_db, db)
			sayac["birlesen"] += 1
			return o[1]
	var s := _akis(aile)
	if s == null:
		sayac["yok"] += 1
		return null
	var p: Node = _yer_ac(_sfx3 if konumlu else _sfx, int(a[5]))
	if p == null:
		return null
	p.stream = s
	p.volume_db = db
	p.pitch_scale = perde
	if konumlu:
		p.unit_size = birim
		p.max_distance = menzil
		p.max_db = db + (1.5 if birim < 5.0 else 0.0)      # burun dibindeki kaynak 8 dB yükselip sözü bastırıyordu
		p.global_position = nokta
	_bilgi[p] = [int(a[5]), ms, dugum if is_instance_valid(dugum) else null]
	_son[aile] = [ms, p, nokta]
	p.play()
	var kam := get_viewport().get_camera_3d()
	if not konumlu or (kam != null and kam.global_position.distance_to(nokta) < 3.0):
		_son_cal = ms
	sayac["calan"] += 1
	efekt_caldi.emit(ad, aile, nokta if konumlu else null, db)
	return p


## Boş çalar; hepsi doluysa yeni sesten önemsiz (ya da eşit) olanların en eskisi susar
func _yer_ac(havuz: Array, onem: int) -> Node:
	var aday: Node = null
	var en := [99, 0]
	for p: Node in havuz:
		if p.stream_paused:
			continue
		if not p.playing:
			return p
		var b: Array = _bilgi.get(p, [1, 0, null])
		if int(b[0]) < int(en[0]) or (int(b[0]) == int(en[0]) and int(b[1]) < int(en[1])):
			en = b
			aday = p
	if aday == null or int(en[0]) > onem:
		sayac["dusen"] += 1
		return null
	sayac["kesilen"] += 1
	aday.stop()
	return aday


func _akis(aile: String) -> AudioStream:
	if not _sfx_tek.has(aile):
		_sfx_tek[aile] = ResourceLoader.exists(SFX_DIR + aile + ".ogg")
	return _load(SFX_DIR + (aile if _sfx_tek[aile] else "%s_%d" % [aile, _cesit(aile)]) + ".ogg", false)


## Konuşma sürerken efekt ve ortam sesi hafif iner (söz bastırılmasın); müzikteki kompresörün yumuşağı
func _soz_onceligi() -> void:
	var i := AudioServer.get_bus_index("SFX")
	if i < 0 or AudioServer.get_bus_index("Voice") < 0:
		return
	var k := AudioEffectCompressor.new()
	k.sidechain = &"Voice"
	k.threshold = -32.0
	k.ratio = 1.2      # gerçekte söz sürerken 4-7 dB iner (1,5 yazılınca 9-13 dB iniyordu: Godot payı 2,08 ile çarpar; ölçüm: kompresor_dene)
	k.attack_us = 20000.0
	k.release_ms = 350.0
	AudioServer.add_bus_effect(i, k, 0)
	# Top, şahi ve göçük: duyulmayan 40 Hz altı karışımın yerini yiyordu (bölüm 20'de efektler sözün 3 dB üstünde), atılır; çok gür
	# an yarı yarıya basılır, hafif sesler aynı kalır
	var alt := AudioEffectHighPassFilter.new()
	alt.cutoff_hz = 40.0
	alt.db = AudioEffectFilter.FILTER_12DB
	AudioServer.add_bus_effect(i, alt, 0)
	var g := AudioEffectCompressor.new()
	g.threshold = -12.0
	g.ratio = 1.32      # Godot eşiği aşan payı 2,08 ile çarpar: 1,32 yazılınca gerçekte 2:1 basar (2,0 yazılınca top 11 dB eziliyordu)
	g.attack_us = 4000.0
	g.release_ms = 250.0
	AudioServer.add_bus_effect(i, g)


## Çeşitli sesin sıradaki numarası: kaç dosyası varsa o kadar, aynısı arka arkaya gelmez
var _cesit_n := {}      # ad → [adet, son numara]

func _cesit(name: String) -> int:
	if not _cesit_n.has(name):
		var n := 1
		while ResourceLoader.exists(SFX_DIR + "%s_%d.ogg" % [name, n + 1]):
			n += 1
		_cesit_n[name] = [n, 0]
	var c: Array = _cesit_n[name]
	var i := randi_range(1, c[0])
	if i == c[1]:
		i = i % int(c[0]) + 1
	c[1] = i
	return i


## Konumlu döngü (yangın çıtırtısı): düğüme bağlı çalar, düğümle birlikte gider. Döndürülen çaların sesi kısılıp
## silinebilir. Döngü dosyaları: ates, yangin, teker, kizak, ruzgar ve eski döngüler (adı tablodan çevrilmez).
func loop_at(name: String, at: Node3D, volume_db := -8.0) -> AudioStreamPlayer3D:
	if at == null or not at.is_inside_tree():
		return null
	var s := _load(SFX_DIR + name + ".ogg", true)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = volume_db
	p.unit_size = 4.0
	p.max_distance = 40.0
	p.bus = "SFX"
	at.add_child(p)
	if name in ["yangin", "ates"]:
		p.add_to_group("ates_dongu")      # ates_sesi.gd aynı ateşi ikinci kez çalmaz
	p.play(randf() * s.get_length())      # yan yana iki ateş aynı anda aynı çıtırtıyı çalmasın
	efekt_caldi.emit(name, name, at, volume_db)      # film ve kayıt günlüğünde döngü de görünsün
	return p


## Konumlu efekt: uzaktaki karakterin çay karıştırması kulağa dibimizde gibi gelmesin. at: düğüm ya da nokta.
## birim, menzil (m) verilmezse tablodan gelir; top ve tüfek uzaklığa göre başka kayıtla, ışığından sonra duyulur.
func sfx_at(name: String, at: Variant, volume_db := -6.0, pitch := 1.0, birim := 0.0, menzil := 0.0) -> void:
	if at != null:
		_cal(name, at, volume_db, pitch, birim, menzil)


## Adım: zemin ayağın altından okunur (scripts/ses/zemin_ses.gd), çarpan kişinin ayağındakinden gelir. "Çim" örneği tiz bir çınlamaydı ve
## öbür zeminlerden 10 dB yüksekti (ordugâhta herkes "çın çın" yürüyordu): bütün zeminler yeni kayıtla, kulağa eşit düzeyde.
const ZeminSes := preload("res://scripts/ses/zemin_ses.gd")
const TERLIKLI := ["chapter1", "chapter2"]      # Tolga ilk iki bölümde terlikle; sonra bağcıklı ayakkabı (halk da öyle der)

func step(who := "", kisi: Node3D = null) -> void:
	var z := step_surface if kisi == null else ZeminSes.bul(kisi) if kisi is CharacterBody3D else ZeminSes.kati(kisi)      # merdivende basamağın kendisi
	var db: float = ZeminSes.ZEMIN.get(z, -13.0) + randf_range(-1.5, 0.8)
	# Tavuk (Bölüm 16, Sinerji): küçük, hızlı, tırnaklı tıpırtı (insan adımı gibi duyuluyordu)
	if who == "chicken":
		sfx("footstep_" + z, db - 9.0, randf_range(1.75, 1.95))
		return
	sfx("footstep_" + z, db - (2.0 if who in ["tolga", "hikmet"] else 0.0), randf_range(0.95, 1.05))
	# Terlik: sert zeminde topuğun hafif "şıp"ı adımın üstüne biner
	if z in ["stone", "wood", "office"] and (who == "hikmet" or (who == "tolga" and _scene_path.get_file().get_basename() in TERLIKLI)):
		sfx("footstep_slipper", -25.0 + randf_range(-1.5, 0.5), randf_range(0.88, 1.0))


# ---------------------------------------------------------------- mekân akustiği

## Seslendirme stüdyoda kuru kaydedildi: garajda da bozkırda da aynı duyuluyordu. Her seviye kendi
## mekânını bildirir; "Voice" veri yoluna uygun yankı verilir.
##   "room": garaj, büro, dükkân, hücre · "hall": otağ, arşiv, kilise · "outdoor": ordugâh, şehir, surlar
const SPACES := {
	"room": {"size": 0.22, "damp": 0.65, "wet": 0.10, "pre": 8.0, "hp": 0.0},
	"hall": {"size": 0.62, "damp": 0.45, "wet": 0.16, "pre": 28.0, "hp": 0.1},
	"outdoor": {"size": 0.08, "damp": 0.8, "wet": 0.035, "pre": 40.0, "hp": 0.3},
}
var voice_space_kind := ""


func voice_space(kind: String) -> void:
	if kind == voice_space_kind or not SPACES.has(kind):
		return
	voice_space_kind = kind
	var bus := AudioServer.get_bus_index("Voice")
	if bus < 0:
		return
	var rv: AudioEffectReverb = null
	for i in AudioServer.get_bus_effect_count(bus):
		var e := AudioServer.get_bus_effect(bus, i)
		if e is AudioEffectReverb:
			rv = e
	if rv == null:
		rv = AudioEffectReverb.new()
		AudioServer.add_bus_effect(bus, rv)
	var c: Dictionary = SPACES[kind]
	rv.room_size = c["size"]
	rv.damping = c["damp"]
	rv.wet = c["wet"]
	rv.dry = 1.0
	rv.predelay_msec = c["pre"]
	rv.hipass = c["hp"]
	rv.spread = 0.6


## Sualtı: müzik ve efektler boğuklaşır (alçak geçiren süzgeç; konuşma ve telsiz net kalır).
func set_underwater(on: bool) -> void:
	for b in ["Music", "SFX"]:
		var bi := AudioServer.get_bus_index(b)
		if bi == -1:
			continue
		var fx := -1
		for i in AudioServer.get_bus_effect_count(bi):
			if AudioServer.get_bus_effect(bi, i) is AudioEffectLowPassFilter:
				fx = i
		if fx == -1:
			if not on:
				continue
			var lp := AudioEffectLowPassFilter.new()
			lp.cutoff_hz = 650.0
			AudioServer.add_bus_effect(bi, lp)
			fx = AudioServer.get_bus_effect_count(bi) - 1
		AudioServer.set_bus_effect_enabled(bi, fx, on)
