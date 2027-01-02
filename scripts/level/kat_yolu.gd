extends Node
## KAT YOLU: görevin yüksek katından (sur yolu, kule, teras) düşen ya da atlayan oyuncuya dönüş yolunu gösterir. Hedef satırı geçici
## olarak "Merdivenden sura çık" olur, işaret merdivenin dibinde durur; o kata dönünce bölümün o anki hedefi yerine gelir.
## Sahibi: "sağa sola kaçma, donma yok" (30o: kuleden atlayan oyuncu surun dibinde sekiz dakika "Kuleye tırman" yazısıyla kaldı,
## işaret 17 metre yukarıdaki kuleyi gösteriyordu).
##   const KatYolu := preload("res://scripts/level/kat_yolu.gd")
##   KatYolu.kur(self, player, hud, {"y": 12.0, "hedef": merdiven.point_at(merdiven.height), "yazi": tr("UI_OBJ26_CLIMB")})
## Ayarlar: "y" görev katının zemini (m) · "hedef" o katta varılacak yer: Node3D | Vector3 | Callable (oyuncunun katından oraya çıkan
##   merdiveni işaret kendi bulur) · "yazi" hedef satırı · "pay" bu kadar aşağıdaysa düşmüştür (2,5 m) · "bekle" bu kadar sürerse (0,7 sn)
##   · "surer" Callable() -> bool: şimdi geçerli mi (yoksa hep) · "yol" Callable(oyuncunun yeri) -> Variant: merdivensiz dönüş (rampa, taş
##   basamak) varsa hedef, yoksa null · "dustu", "dondu" Callable(): bölümün karşılığı

const YOL := "res://scripts/level/kat_yolu.gd"

var player: Player
var hud: Hud
var asagida := false           # okunur: dönüş yolu gösteriliyor
var kac := 0                   # okunur: kaç kez düştü
var _a := {"y": 0.0, "pay": 2.5, "bekle": 0.7, "yazi": "", "hedef": null, "surer": Callable(), "yol": Callable(), "dustu": Callable(), "dondu": Callable()}
var _t := 0.0


static func kur(sahne: Node, p: Player, h: Hud, ayar: Dictionary) -> Node:
	var n: Node = (load(YOL) as GDScript).new()
	n.name = "KatYolu"
	n.player = p
	n.hud = h
	n._a.merge(ayar, true)
	sahne.add_child(n)
	return n


func _process(dt: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(hud):
		return
	var p := player.global_position
	var s: Callable = _a["surer"]
	var gecerli: bool = not s.is_valid() or bool(s.call())
	if asagida:
		if not gecerli or (p.y > float(_a["y"]) - 0.5 and player.ladder == null):
			_bitir(gecerli)
		return
	if gecerli and p.y < float(_a["y"]) - float(_a["pay"]) and player.ladder == null and player.is_on_floor() and not player.frozen and not player.is_down and not hud.is_faded():
		_t += dt
	else:
		_t = 0.0
	if _t < float(_a["bekle"]):
		return
	_t = 0.0
	asagida = true
	kac += 1
	hud.hedef_tut(self)
	var y: Callable = _a["yol"]
	var h = y.call(p) if y.is_valid() else null
	hud.hedef_tutan_yaz(self, str(_a["yazi"]), h if h != null else ObjectiveMarker.merdivenle(_a["hedef"]))
	if (_a["dustu"] as Callable).is_valid():
		(_a["dustu"] as Callable).call()


func _bitir(dondu: bool) -> void:
	asagida = false
	hud.hedef_birak(self)
	if dondu and (_a["dondu"] as Callable).is_valid():
		(_a["dondu"] as Callable).call()


func _exit_tree() -> void:
	if asagida and is_instance_valid(hud):
		asagida = false
		hud.hedef_birak(self)
