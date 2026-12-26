extends Node
## ELDEKİ ATIŞLIK: oyuncunun sağ elinde duran, atılınca elden çıkan, az sonra yenisi gelen nesne (kanca, taş, çömlek).
## Kurulum:  var e := ElAtisi.kur(player, func(kok): …modeli kok'a kur…, {"sap": [nokta, eksen]})
##           e.hazir = <atılabilir mi> (her kare)  ·  e.birak()      # telsiz ve öbür eşya kendiliğinden cebe girer, sonra döner
## Ayarlar:  AYAR tablosu (kameranın yerelinde, metre ve radyan)

const AYAR := {
	"sap": [Vector3.ZERO, Vector3.UP],      # modelin yerelinde yumruğun sardığı nokta ve sapın yönü
	"yer": Vector3(0.24, -0.27, -0.5),
	"aci": Vector3(-0.3, 0.35, -0.16),
	"asagi": -0.95,                         # el inince y
	"kalkis": 2.0, "inis": 5.0,             # m/sn
}

var hazir := false
var model: Node3D
var _a := {}


static func kur(player: Player, kurucu: Callable, ayar := {}) -> Node:
	var e: Node = load("res://scripts/player/el_atisi.gd").new()
	e.name = "ElAtisi"
	e._a = AYAR.merged(ayar, true)
	var m := Node3D.new()
	m.name = "Atislik"
	m.set_meta("tutus_sap", e._a["sap"])
	m.set_meta("tut_kip", "sap")
	player.hold_model(m)
	kurucu.call(m)
	var y: Vector3 = e._a["yer"]
	m.position = Vector3(y.x, float(e._a["asagi"]), y.z)
	m.rotation = e._a["aci"]
	m.visible = false
	e.model = m
	m.add_child(e)
	return e


func birak() -> void:
	if is_instance_valid(model):
		model.queue_free()


func _process(delta: float) -> void:
	var alt := float(_a["asagi"])
	model.visible = hazir
	model.position.y = move_toward(model.position.y, (_a["yer"] as Vector3).y if hazir else alt, delta * float(_a["kalkis"] if hazir else _a["inis"]))
