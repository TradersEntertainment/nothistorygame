extends Node
## Müzik ve ses efektleri. Müzik sahneye göre kendiliğinden seçilir (bölüm → parça; sahne dosyasındaki music, ambience,
## steps meta alanları tablodan önce gelir: chapter8y.tscn),
## sahneler istediğinde music()/sfx() ile değiştirir. Dosya yoksa sessizce geçer.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const CHAPTER_MUSIC := {"main": "theme", "chapter1": "garage", "chapter2": "chase", "chapter3": "bureau",
	"chapter4": "stealth", "chapter5": "garage", "chapter6": "camp_day", "chapter7": "bureau",
	"chapter8": "tension", "chapter9": "camp_day", "chapter10": "camp_day", "chapter10b": "foundry", "chapter10h": "byzantium", "chapter10z": "kitchen", "chapter10g": "galata", "chapter10a": "byzantium", "chapter16": "chicken", "chapter17": "sea_byzantine", "chapter18": "camp_day", "chapter19": "sea_byzantine", "chapter21": "tunnel", "chapter20": "battle_byzantine", "chapter22": "battle_byzantine", "chapter23": "byzantium", "chapter24": "byzantium_evening", "chapter25": "camp_night", "chapter26": "battle_byzantine", "chapter27": "galata", "chapter0": "tension", "chapter10l": "tunnel", "chapter12b": "byzantium_evening", "chapter11": "confrontation",
	"chapter17o": "camp_night", "chapter32o": "camp_day", "chapter19o": "sea_ottoman", "chapter20o": "battle_ottoman", "chapter21o": "tunnel", "chapter22o": "battle_ottoman", "chapter24o": "camp_night", "chapter26o": "battle_ottoman", "chapter18b": "byzantium", "chapter36b": "battle_byzantine",
	# Kuşatmanın geri kalanı: tanımsızken önceki bölümün parçası sürüyordu (38O'da 26O'nun gece parçası öğlene dek çaldı)
	"chapter28o": "march_ottoman", "chapter29": "sea_byzantine", "chapter29o": "sea_ottoman", "chapter30": "battle_byzantine", "chapter30o": "battle_ottoman",
	"chapter31o": "conquest_aftermath", "chapter33o": "march_ottoman", "chapter34o": "foundry", "chapter35o": "march_ottoman", "chapter37o": "battle_ottoman",
	"chapter38o": "sea_ottoman", "chapter39o": "conquest_aftermath", "chapter41o": "drill", "chapter42b": "drill_byzantine", "chapter43o": "audience",
	"chapter12": "audience", "chapter13": "garage", "chapter14": "bureau", "chapter15": "theme"}
## ElevenLabs ile üretilen yeni parçalar henüz yoksa eskisine düşülür (tools/music_gen.py)
const MUSIC_FALLBACK := {"stealth": "camp_night", "tension": "garage", "confrontation": "camp_night", "audience": "tender",
	"countdown": "chase", "walls_night": "camp_night", "tunnel": "camp_night", "foundry": "camp_day", "chicken": "chase",
	"halay_1977": "camp_day", "wedding_1977": "tender",
	# Kuşatmanın taraf parçaları (tools/music_gen.py) üretilene dek en yakın eski parçaya düşülür
	"march_ottoman": "camp_day", "battle_ottoman": "chase", "battle_byzantine": "walls_night", "sea_ottoman": "chase",
	"sea_byzantine": "walls_night", "walls_night_ottoman": "camp_night", "conquest_aftermath": "byzantium_evening",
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
	"chapter41o": "soft", "chapter42b": "soft"}      # talim meydanları sıkıştırılmış kum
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
	for i in 6:
		var s := AudioStreamPlayer.new()
		s.bus = "SFX"
		add_child(s)
		_sfx.append(s)


func _process(_delta: float) -> void:
	# Sahne değişince bölümün müziğine geç
	var scene := get_tree().current_scene
	if scene == null or scene.get_instance_id() == _scene_id:
		return
	_scene_id = scene.get_instance_id()
	_scene_path = scene.scene_file_path
	var key := _scene_path.get_file().get_basename()
	# Önceki sahnenin uzun efektleri (kalabalık uğultusu, patlama kuyruğu) yeni sahneye taşmasın
	for p in _sfx:
		if p.playing and p.stream and p.stream.get_length() > 4.0:
			p.stop()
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
		nu.stream = s
		nu.volume_db = -80.0
		nu.play()
		tw.tween_property(nu, "volume_db", MUSIC_DB, fade)
	elif nu.playing:
		# Öldürülen geçişin yarıda kalan parçası da sussun
		tw.tween_property(nu, "volume_db", -80.0, minf(fade, 0.8))
		tw.chain().tween_callback(nu.stop)
	tw.chain().tween_callback(old.stop)


## Savaş yoğunluğu: aynı bölümde gerilim arttıkça bir üst parçaya geçilir (0 sakin .. 3 göğüs göğüse). Bölüm
## kendi taban parçasıyla çağırmazsa çalan parça taban sayılır. Yeni dosya gerekmez: mevcut parçalar sıralanır.
const INTENSITY_TRACKS := {
	"walls_night": ["walls_night", "tension", "confrontation", "chase"],
	"camp_day": ["camp_day", "tension", "confrontation", "chase"],
	"camp_night": ["camp_night", "tension", "confrontation", "chase"],
	"byzantium": ["byzantium", "tension", "confrontation", "chase"],
}
var _int_base := ""
var _int_level := 0


func intensity(level: int, base := "") -> void:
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
	"parry": [["kick_metal", -1.0, 1.9, 0.0], ["kick_metal", -6.0, 2.6, 0.06]],
	"hit": [["land_thud", -3.0, 1.4, 0.0]],
	"hurt": [["land_thud", -1.0, 0.7, 0.0], ["drum_boom", -14.0, 1.6, 0.0]],
	"kill": [["drum_boom", -4.0, 0.9, 0.0], ["whoosh_fly", -8.0, 0.7, 0.05]],
	"victory": [["drum_boom", -2.0, 0.8, 0.0], ["drum_boom", -4.0, 0.8, 0.35], ["crowd_camp", -6.0, 1.1, 0.4]],
	"cannon": [["drum_boom", -2.0, 0.6, 0.0]],
	"banner": [["drum_boom", -2.0, 0.7, 0.0], ["drum_boom", -2.0, 0.7, 0.45], ["crowd_camp", -2.0, 1.0, 0.5], ["church_bell", -14.0, 0.5, 0.9]],
	"heart": [["drum_boom", -10.0, 0.45, 0.0], ["drum_boom", -14.0, 0.45, 0.22]],
	"warn": [["timer_tick", -4.0, 0.8, 0.0], ["drum_boom", -8.0, 1.2, 0.0]],
}
var _duck: AudioEffectAmplify
var _duck_tw: Tween


func stinger(name: String, duck_db := -7.0) -> void:
	for e in STINGERS.get(name, []):
		if float(e[3]) <= 0.0:
			sfx(e[0], e[1], e[2])
		else:
			get_tree().create_timer(float(e[3]), true, false, true).timeout.connect(sfx.bind(e[0], e[1], e[2]))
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


## Tek seferlik efekt. Ayak sesi gibi varyasyonlu olanlar için ad "_1".."_8" olmadan verilir.
var _sfx_tek := {}      # ad → tek dosyası var mı (yoksa _1, _2, …); her çağrıda diske sorulmaz


func sfx(name: String, volume_db := -6.0, pitch := 1.0) -> void:
	var path := SFX_DIR + name + ".ogg"
	if not _sfx_tek.has(name):
		_sfx_tek[name] = ResourceLoader.exists(path)
	if not _sfx_tek[name]:
		path = SFX_DIR + "%s_%d.ogg" % [name, _cesit(name)]
	var s := _load(path, false)
	if s == null:
		return
	for p in _sfx:
		if not p.playing and not p.stream_paused:
			p.stream = s
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return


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
## silinebilir.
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
	p.play()
	return p


## Konumlu efekt: uzaktaki karakterin çay karıştırması kulağa dibimizde gibi gelmesin.
func sfx_at(name: String, at: Node3D, volume_db := -6.0, pitch := 1.0) -> void:
	if at == null or not at.is_inside_tree():
		return
	var s := _load(SFX_DIR + name + ".ogg", false)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.unit_size = 2.5
	p.max_distance = 18.0
	p.bus = "SFX"
	at.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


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
