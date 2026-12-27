extends LoadingScreen
## Örtülü geçişin yükleme perdesi yerine geçen kabuğu. GameState'in sahne değişimi (_change_with_loader) ve kurulum nabzı
## (LoadingScreen.nabiz) yükleme perdesini nasıl sürüyorsa bunu da öyle sürer; ekranı kendisi çizmez, örtüye haber verir:
## böylece siyah yükleme ekranı yerine çadır bezi, kapı ya da sis kalır. Arayüz: gecis (ortulu_gecis düğümü).
## Çizilen çocuğu yoktur: GameState'in kapanış solması (çocuk CanvasItem'lar) hiçbir şeyi soldurmaz.

var gecis: Node


func _init() -> void:
	super("")      # yol verilmez: kapak resmi ve başlık yüklenmez
	# Asıl perdenin siyah zemini, çarkı ve çubuğu atılır (görünen yalnız örtü)
	for c in get_children():
		remove_child(c)
		c.free()
	_kok = null
	_cover = null
	_bar_bg = null
	_label = null
	_spinner = null


func set_progress(p: float) -> void:
	if is_instance_valid(gecis):
		gecis.set("oran", maxf(float(gecis.get("oran")), p))


func gecik(_ms: int) -> void:
	pass


func gecikme_bitti() -> void:
	if is_instance_valid(gecis):
		gecis.call("_sahne_kuruldu")


func _process(delta: float) -> void:
	if is_instance_valid(gecis):
		gecis.call("_bekle_adim", delta)
