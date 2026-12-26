extends Node3D
## Surdan kaynar yağ dökme: ateşte kazan, başında iki adam; dibe düşman gelince kendileri döker, oyuncu da E ile döker.
## Kur:  preload("res://scripts/level/yag_dokme.gd").kur(host, yer, {ayar})      yer: kazanın yeri (yürüyüş yolu).
##       Dökülen yer verilmezse surun dibi aşağı bakan ışınla bulunur. Görünüş ve akış WallFight'tan (add_cauldron, pour).
## Ayar: yaw 0 (dışarı yönü, radyan; 0 = +Z), ileri 2,6 (dökülen yer kazandan bu kadar dışarıda, m), hedef Vector3.INF (elle yer),
##       ara 14 (iki döküş arası, sn), kendi true (düşman gelince kendileri döksün), tara 3,2 (düşman bu kadar yakındaysa, m),
##       oyuncu true (E ile dökebilir), yanan 2 (tutuşan en çok), dusman 1 (dövüşçü takımı), dokuldu: Callable(yer),
##       adam: Callable(ebeveyn, yer, yaw, sira) -> Person (kazanın başındaki iki kişi; verilmezse sur garnizonu).

const AYAR := {"yaw": 0.0, "ileri": 2.6, "hedef": Vector3.INF, "ara": 14.0, "kendi": true, "tara": 3.2, "oyuncu": true, "yanan": 2, "dusman": 1}
const HASAR := 40.0      # dibinde duran dövüşçünün yediği (tutuşanlar ayrıca kaçar)
const DERIN := 25.0      # sur dibi en çok bu kadar aşağıda aranır (m)

static var _sayac := 0
var ayar := {}
var dokum := 0
var kazan := {}
var _no := 0
var _is: WallFight
var _bekle := 2.0
var _bak_t := 0.0
var _oyuncu: Player
var _hud: Node


static func kur(host: Node3D, yer: Vector3, p_ayar := {}) -> Node3D:
	var n: Node3D = new()
	n.ayar = AYAR.merged(p_ayar, true)
	_sayac += 1
	n._no = _sayac
	host.add_child(n)
	n._kurul(yer)
	return n


func _kurul(yer: Vector3) -> void:
	_is = WallFight.new()
	add_child(_is)      # döküşün yerleri dünya konumunda: kök döndürülmez, yalnız kazan döner
	kazan = _is.add_cauldron(yer, _no * 10, ayar.get("adam", Callable()))
	(kazan["node"] as Node3D).rotation.y = float(ayar["yaw"])
	if ayar["oyuncu"]:
		Props.interactable(kazan["node"], _kimlik(), Vector3(2.6, 2.0, 2.4), Vector3(0, 1.0, -0.4))
	_bagla()


func _kimlik() -> String:
	return "yag%d" % _no


func _bagla() -> void:
	while is_inside_tree() and not is_instance_valid(_oyuncu):
		_oyuncu = get_tree().get_first_node_in_group("player") as Player
		_hud = get_tree().get_first_node_in_group("hud")
		if _oyuncu == null:
			await get_tree().process_frame
	if is_instance_valid(_oyuncu) and ayar["oyuncu"]:
		_oyuncu.focus_changed.connect(_bakti)
		_oyuncu.interacted.connect(_bas)


func hazir() -> bool:
	return _bekle <= 0.0 and float(kazan["t"]) < 0.0


## Yağın düşeceği yer
func dip() -> Vector3:
	if (ayar["hedef"] as Vector3).is_finite():
		return ayar["hedef"]
	var k: Node3D = kazan["node"]
	var bas := k.to_global(Vector3(0, 1.0, float(ayar["ileri"])))
	var q := PhysicsRayQueryParameters3D.create(bas, bas + Vector3.DOWN * DERIN, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h["position"] if not h.is_empty() else bas + Vector3.DOWN * 9.0


func dok() -> bool:
	if not hazir():
		return false
	var d := dip()
	_is.pour(kazan, d, int(ayar["yanan"]))
	_bekle = float(ayar["ara"])
	dokum += 1
	for n in get_tree().get_nodes_in_group("duellolar"):
		if n.get("team") == ayar["dusman"] and n.has_method("alive") and n.alive() and (n as Node3D).global_position.distance_to(d) < 1.8 and n.has_method("npc_hit"):
			n.call("npc_hit", -1, HASAR, (kazan["node"] as Node3D).global_position)
	var cb: Callable = ayar.get("dokuldu", Callable())
	if cb.is_valid():
		cb.call(d)
	return true


func _process(dt: float) -> void:
	_bekle -= dt
	_bak_t -= dt
	if not ayar["kendi"] or _bak_t > 0.0 or not hazir():
		return
	_bak_t = 0.5
	var d := dip()
	for n in get_tree().get_nodes_in_group("duellolar"):
		if n.get("team") == ayar["dusman"] and n.has_method("alive") and n.alive() and Vector2((n as Node3D).global_position.x - d.x, (n as Node3D).global_position.z - d.z).length() < float(ayar["tara"]):
			dok()
			return


func _bakti(id: String) -> void:
	if _hud and id == _kimlik():
		_hud.set_prompt(tr("UI_PROMPT_YAG_DOK") if hazir() else "")


func _bas(id: String) -> void:
	if id == _kimlik() and dok():
		_oyuncu.hand_gesture("push")
		_hud.set_prompt("")
