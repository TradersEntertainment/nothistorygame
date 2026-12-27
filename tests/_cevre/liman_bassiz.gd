extends Node
## bassiz.sh: film senaryosunu (liman_oyna.gd) görüntüsüz, hızlı oynatır; kareler alınmaz, yalnız akış ve hatalar görülür.
## Kullanım: bassiz.sh res://tests/_cevre/liman_bassiz.tscn <bölüm> <senaryo.gd> [hız] [ikinci bölüm] [ikinci senaryo]

var ch: Node
var o: Node


## Görüntüsüz koşuda ekran karesi hiç gelmez, deklanşör sonsuza dek beklerdi: basıldıysa çekildi sayılır
func _process(_d: float) -> void:
	if is_instance_valid(o) and is_instance_valid(o.ch):
		ch = o.ch
	var c: Variant = ch.get("cam") if is_instance_valid(ch) else null
	if is_instance_valid(c) and c.get("_busy") and not c.get("done"):
		c.set("done", true)
		c.set("active", false)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	ch = load("res://scripts/chapter%s.gd" % a[0]).new()
	add_child(ch)
	await get_tree().process_frame
	Engine.time_scale = float(a[2]) if a.size() > 2 else 3.0
	o = load("res://tests/_cevre/liman_oyna.gd").new()
	o.basla(ch, ch.get("player"), a[1], "user://bassiz_kare", [[a[3], a[4], "user://bassiz_kare2"]] if a.size() > 4 else [])
