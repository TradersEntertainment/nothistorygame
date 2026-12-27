extends Node
## BOT İZLE: bir bölümün botu nerede bekliyor. Bölümü kendi botuyla açar, 5 sn'de bir kare hızını, son sözü, oyuncunun hâlini ve
## bölümün son eklenen düğümlerini yazar ("takıldı mı, yavaş mı" sorusu için; bölüme dokunmaz).
## Kurulum: bassiz.sh res://tests/_cevre/bot_izle.tscn --chapter=15 --autotest=stay

var _t := 0
var _kare := 0
var _soz := ""
var _hud: Node


func _ready() -> void:
	_t = Time.get_ticks_msec()
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null      # yoksa sahne değişince izleyen de silinir
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Oyunun kendi açılışı (boot.gd): çanta ve önceki bölümlerin sonuçları kurulur. Bölüm sahnesi doğrudan açılınca çanta boş kalıyordu
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _process(_d: float) -> void:
	_kare += 1
	var s := get_tree().current_scene
	var h: Variant = s.get("hud") if s != null and s != self else null
	if h is Node and h != _hud:
		_hud = h
		_hud.connect("line_shown", func(k: String) -> void:
			_soz = k
			print("IZLE %6.1f soz %s" % [Time.get_ticks_msec() * 0.001, k]))
	var simdi := Time.get_ticks_msec()
	if simdi - _t < 5000:
		return
	var p := get_tree().get_first_node_in_group("player")
	var son: Array = []
	if s != null:
		for c in s.get_children().slice(-5):
			son.append(str(c.name).left(24))
	print("IZLE %6.1f kare/sn %.1f soz %s acik=%s donuk=%s olcek=%.1f dugum=%d son=%s" % [simdi * 0.001, _kare * 1000.0 / (simdi - _t), _soz,
		_hud.get("line_open") if is_instance_valid(_hud) else "-", p.get("frozen") if p else "-", Engine.time_scale, get_tree().get_node_count(), son])
	_t = simdi
	_kare = 0
