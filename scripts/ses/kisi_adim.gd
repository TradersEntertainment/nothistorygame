extends Node
## KİŞİ ADIMI: yürüyen kişinin ayak sesi. Bastığı zemini kendisi bulur (zemin_ses.gd), uzaklaştıkça söner, oyuncununkinden kısıktır.
##   const KisiAdim := preload("res://scripts/ses/kisi_adim.gd");  KisiAdim.kur(kisi)      # kişiyle birlikte silinir
## Ayarlar: AYAR tablosu. adim: iki basış arası yol (m) · db: zeminin kendi düzeyine eklenen · perde · uzak: bundan ötede çalmaz (m)

const ZeminSes := preload("res://scripts/ses/zemin_ses.gd")
const AYAR := {"adim": 0.74, "db": -8.0, "perde": 1.0, "uzak": 13.0}
const CESIT := 8
const ISINLANMA := 1.5      # bir adımda bundan çok yer değiştiren yürümemiştir

var a := {}
var kisi: Node3D
var _son := Vector3.INF
var _yol := 0.0


static func kur(k: Node3D, ayar := {}) -> Node:
	var n: Node = (load("res://scripts/ses/kisi_adim.gd") as GDScript).new()
	n.name = "KisiAdim"
	n.a = AYAR.merged(ayar, true)
	n.kisi = k
	k.add_child(n)
	return n


func _physics_process(_d: float) -> void:
	if not kisi.is_visible_in_tree():
		_son = Vector3.INF
		return
	var p := kisi.global_position
	var y := 0.0 if _son == Vector3.INF else Vector2(p.x - _son.x, p.z - _son.z).length()
	_son = p
	if y > ISINLANMA:
		return
	_yol += y
	if _yol < float(a["adim"]):
		return
	_yol = 0.0
	var kam := get_viewport().get_camera_3d()
	if kam == null or kam.global_position.distance_to(p) > float(a["uzak"]):
		return
	var z := ZeminSes.bul(kisi)
	Audio.sfx_at("footstep_%s_%d" % [z, randi_range(1, CESIT)], kisi, float(ZeminSes.ZEMIN.get(z, -13.0)) + float(a["db"]) + randf_range(-1.5, 0.8),
		float(a["perde"]) * randf_range(0.93, 1.05))
