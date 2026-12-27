extends Node
## REFAKAT: önde yol gösteren, yanlarda koruma (ya da muhafız) ile yürüyüş; oyuncu serbesttir, geride kalırsa öndeki durur, bekler.
## Kurulum: var r := Refakat.kur(host, oyuncu, onder, [nokta…], {"yanlar": [{"kisi": p, "talim": t, "yer": Vector2(-1.3, -0.8)}, …]})
##   yanlar: "yer" oyuncuya göre (x sağı, y gerisi; eksi: önü) · "talim" (kum/birlik_talim.gd, isteğe bağlı): tüfekli yürür, süngüsü "poz"da
##   r.bekliyor: öndeki durdu (söz de beklesin: hud.soz_akisi "bekle") · sinyal vardi · r.bitir() herkesi bırakır, tüfekliler durur
## Ayarlar: AYAR tablosu.

signal vardi

const Yoldas := preload("res://scripts/npc/yoldas.gd")
const Eslikci := preload("res://scripts/npc/eslikci.gd")
const KisiAdim := preload("res://scripts/ses/kisi_adim.gd")
const Efekt := preload("res://scripts/kum/birlik_efekt.gd")
const AYAR := {"hiz": 1.45, "hizli": 2.4, "geri": 5.2, "yakin": 3.4, "yanlar": [], "poz": "capraz", "dur_poz": "tut",
	"damla": 0.0}                    # > 0: ıslak namlulardan bu aralıkla (sn) su damlar

var a := {}
var onder: Node3D
var oyuncu: Player
var bekliyor: bool:
	get: return is_instance_valid(_y) and _y.bekliyor
var bitti := false
var _y: Node
var _e: Array = []
var _dam := 1.0


static func kur(host: Node, o: Player, p_onder: Node3D, yol: Array, ayar := {}) -> Node:
	var r: Node = (load("res://scripts/level/refakat.gd") as GDScript).new()
	r.name = "Refakat"
	r.a = AYAR.merged(ayar, true)
	r.onder = p_onder
	r.oyuncu = o
	host.add_child(r)
	r._basla(yol)
	return r


func _basla(yol: Array) -> void:
	if onder.get_node_or_null("KisiAdim") == null:
		KisiAdim.kur(onder)
	for q: Dictionary in a["yanlar"]:
		var e := Eslikci.kur(self, q["kisi"], oyuncu, {"yerler": [q["yer"], (q["yer"] as Vector2) + Vector2(0, 1.6)], "kalk": 3.2, "kalk_yururken": 0.45, "hiz": 1.5})
		_e.append(e)
		if q.has("talim"):
			q["talim"].yuru(true)
			q["talim"].yap(a["poz"], 0.6)
	_y = Yoldas.onden(onder, oyuncu, yol, {"hiz": a["hiz"], "hizli": a["hizli"], "geri": a["geri"], "yakin": a["yakin"]})
	_y.vardi.connect(func() -> void:
		bitti = true
		vardi.emit())


## Yardımcının eşlikçisi (yerini değiştirmek için)
func yan(i: int) -> Node:
	return _e[i]


## Varınca yanlardakiler oyuncunun arkasına açılır: tüfekleri önünü kesmez
func arkaya(yan_m := 1.7, geri_m := 1.4) -> void:
	for i in _e.size():
		var y: Vector2 = a["yanlar"][i]["yer"]
		var s := 1.0 if y.x >= 0.0 else -1.0
		_e[i].a["yerler"] = [Vector2(s * yan_m, geri_m), Vector2(s * (yan_m + 0.5), geri_m + 0.8)]


func _process(delta: float) -> void:
	if float(a["damla"]) <= 0.0:
		return
	_dam -= delta
	if _dam > 0.0:
		return
	_dam = float(a["damla"]) * randf_range(0.5, 1.3)
	var l: Array = (a["yanlar"] as Array).filter(func(q: Dictionary) -> bool: return q.has("talim") and is_instance_valid(q["talim"]))
	if not l.is_empty():
		var t: Node = l.pick_random()["talim"]
		Efekt.su(onder.get_parent(), t.agiz, t.yon, 0.18)


func bitir() -> void:
	if is_instance_valid(_y):
		_y.dur()
	for e: Variant in _e:
		if is_instance_valid(e):
			e.dur()
	for q: Dictionary in a["yanlar"]:
		if q.has("talim") and is_instance_valid(q["talim"]):
			q["talim"].yuru(false)
			q["talim"].yap(a["dur_poz"], 0.7)
	queue_free()
