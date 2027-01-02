extends Node
## Açılış. Olağan açılışta ve menüye dönüşte: canlı perde → başlık → ana menü, hiçbir bölüm kurulmadan; oyunun geri kalanı menü
## ekrandayken arkada hazırlanır (veri/hazirlik.gd). Komut satırından bölüm istendiyse (--chapter=N ya da --chapter=10b), testte ve
## çekimde doğrudan o bölüm açılır.

const Hazirlik := preload("res://scripts/veri/hazirlik.gd")
const AcilisPerdesi := preload("res://scripts/ui/acilis_perdesi.gd")
const ANA_MENU := "res://scripts/ui/ana_menu.gd"
## Menüden önce iş parçacığında açılanlar: menünün betikleri ve iki canlı resmi
const ONCE := [ANA_MENU, "res://assets/art/menu/kusatma.jpg", "res://assets/art/menu/kusatma_derin.png", "res://assets/art/menu/garaj.jpg",
	"res://assets/art/menu/garaj_derin.png", "res://assets/art/posters/fez.svg"]

static var _ilk := true      # komut satırındaki bölüm yalnız oyun açılırken; sonraki girişler menüye dönüştür


func _ready() -> void:
	var ilk := _ilk
	_ilk = false
	if not GameState.autotest and GameState.shots_dir == "" and not GameState.exitcheck and not (ilk and GameState.start_verildi):
		_menu_ac(ilk)
		return
	Hazirlik.menude = false
	# --chapter=0: soğuk açılış (yeni oyunun ilk dakikası)
	var ch := GameState.start_chapter if GameState.start_chapter == 0 and GameState.start_scene == "" else maxi(GameState.start_chapter, 1)
	var path := GameState.start_scene if GameState.start_scene != "" else "res://scenes/chapter%d.tscn" % ch
	if not ResourceLoader.exists(path):
		# Bilinmeyen bölüm adı: oyuncu son geçerli bölüme düşer; sınamada sessizce başka bölüm koşup "PASS" yazması
		# hatayı gizliyordu (--chapter=36 → 15 açılıyor, doğrusu 36b)
		push_error("bilinmeyen bölüm: %s" % path)
		if GameState.autotest:
			print("AUTOTEST FAIL bilinmeyen bölüm %s" % path)
			get_tree().quit(1)
			return
		ch = clampi(ch, 1, GameState.LATEST_CHAPTER)
		path = "res://scenes/chapter%d.tscn" % ch
	if ch in preload("res://scripts/bolum_sirasi.gd").ORDER:
		GameState.ensure_defaults_for(12)     # kuşatma Bölüm 12 ile 13 arasındadır
		if path.ends_with("o.tscn"):
			GameState.flags["siege_side"] = "O"
	elif ch > 1:
		GameState.ensure_defaults_for(mini(ch, GameState.LATEST_CHAPTER))
	LoadingScreen.olcum_ac("acilis", true)      # G19: YUKLEMEAUDIT (yalnız ölçüm kipinde)
	get_tree().change_scene_to_file.call_deferred(path)


func _menu_ac(ilk: bool) -> void:
	Hazirlik.menude = Hazirlik.durum == Hazirlik.Durum.YOK
	set_meta("music", "garage")            # başlık ekranının müziği ve yağmuru (audio.gd okur)
	set_meta("ambience", "amb_rain")
	GameState.reset_run()
	GameState.deneme_kosusu = false        # Yaratıcı Menüsü'nün denemesi bitti
	GameState.review_goal = {}             # Vaka Dosyası'nın hedefi o oyunundu
	var perde := AcilisPerdesi.new()
	add_child(perde)
	await get_tree().process_frame
	await get_tree().process_frame         # perde çizilsin
	var tut: Array = []                    # menü kurulana dek bellekte kalsınlar
	var kalan: Array = ONCE.filter(func(y: String) -> bool: return ResourceLoader.exists(y) and ResourceLoader.load_threaded_request(y) == OK)
	var toplam := maxf(1.0, kalan.size())
	while not kalan.is_empty():
		await get_tree().process_frame
		for y: String in kalan.duplicate():
			if ResourceLoader.load_threaded_get_status(y) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				tut.append(ResourceLoader.load_threaded_get(y))
				kalan.erase(y)
		perde.pay = 1.0 - kalan.size() / toplam
	var m: Node = (load(ANA_MENU) as GDScript).new()
	add_child(m)
	perde.sol()
	Hazirlik.basla()
	if (await m.ac(ilk)) == 0:
		GameState.change_scene(m.YENI_OYUN, false)
