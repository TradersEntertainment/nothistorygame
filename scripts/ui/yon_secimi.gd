extends Node
## YÖN SEÇİMİ: seçenek kutusu açılmaz, oyun durmaz; oyuncu hangi yere doğru giderse onu seçer. Yolların işareti ve adı hedef satırında (Hud.set_objective).
##   var y: Node = (load("res://scripts/ui/yon_secimi.gd") as GDScript).call("kur", self, hud, tr("…hedef"), [[kiyi, tr("…")], [zincir_yonu, tr("…")]])
##   await y.secildi   (ya da her karede y.secilen: -1 daha seçilmedi) · yer: Vector3, Node3D ya da Callable · seçilince kendini siler

signal secildi(sira: int)

const AYAR := {
	"yol": 4.5,                  # bir yöne bu kadar metre giden onu seçmiş sayılır
	"h": 1.6,                    # işaretin yüksekliği
}

var ayar := {}
var secilen := -1
var gidilen := 0.0               # en çok yaklaşılan yöne kaç metre gidildi
var _yol: Array = []
var _p: Node3D
var _bas := Vector3.INF


static func kur(host: Node, hud: Hud, hedef: String, yollar: Array, p_ayar := {}) -> Node:
	var n: Node = (load("res://scripts/ui/yon_secimi.gd") as GDScript).new()
	var a := (AYAR as Dictionary).merged(p_ayar, true)
	n.set("ayar", a)
	n.set("_yol", yollar)
	n.name = "YonSecimi"
	host.add_child(n)
	hud.set_objective(hedef, null, float(a["h"]), yollar)
	return n


func _yer(v: Variant) -> Vector3:
	if v is Callable:
		return (v as Callable).call()
	return (v as Node3D).global_position if v is Node3D else v


func _process(_d: float) -> void:
	if not is_instance_valid(_p):
		_p = get_tree().get_first_node_in_group("player") as Node3D
		return
	if _bas == Vector3.INF:
		_bas = _p.global_position
	var gitti := (_p.global_position - _bas) * Vector3(1, 0, 1)
	gidilen = 0.0
	for i in _yol.size():
		var d := gitti.dot(((_yer(_yol[i][0]) - _bas) * Vector3(1, 0, 1)).normalized())
		if d > gidilen:
			gidilen = d
			if d >= float(ayar["yol"]):
				secilen = i
	if secilen >= 0:
		set_process(false)
		secildi.emit(secilen)
		queue_free()
