extends OmniLight3D
## EL DOLGUSU: ortam ışığı kısılmış odada ya da gecede oyuncunun kolu ve elindeki eşya simsiyah leke kalmasın. Yalnız kameraya
## bağlı görüntüleri aydınlatır (ayrı ışık katmanı); odaya, kişilere düşmez.
## var d: Node = (load("res://scripts/player/el_dolgu.gd") as GDScript).call("kur", player, {})      sonra: d.pay = 0..1 (0: kapalı)
## Ayar: "renk", "guc", "yer" (kameraya göre), "menzil".

const IsikKatman := preload("res://scripts/level/isik_katman.gd")
const KATMAN := 1 << 11      # boş bir katman (19 aynanın yansıma katmanı)
const AYAR := {"renk": Color(1.0, 0.86, 0.68), "guc": 0.35, "yer": Vector3(-0.25, 0.3, 0.12), "menzil": 1.7}

var ayar := {}
var pay := 0.0
var _t := 0.0
var _acik := false


static func kur(oyuncu: Player, p_ayar := {}) -> Node:
	var d: OmniLight3D = (load("res://scripts/player/el_dolgu.gd") as GDScript).new()
	d.set("ayar", (AYAR as Dictionary).merged(p_ayar, true))
	d.name = "ElDolgu"
	oyuncu.camera.add_child(d)
	return d


func _ready() -> void:
	light_cull_mask = KATMAN
	light_color = ayar["renk"]
	light_specular = 0.1
	omni_range = ayar["menzil"]
	omni_attenuation = 0.8
	shadow_enabled = false
	position = ayar["yer"]
	visible = false


func _process(d: float) -> void:
	light_energy = float(ayar["guc"]) * pay
	visible = pay > 0.02
	_t -= d
	if visible == _acik and (_t > 0.0 or not visible):
		return
	_t = 0.25      # eline yeni alınan eşya da katmana girsin
	if not (get_parent() as Camera3D).current:      # ara sahne kamerası: eller zaten çizilmiyor (player.gd _vm_sync)
		return
	_acik = visible
	IsikKatman.ver(get_parent(), KATMAN, visible)
