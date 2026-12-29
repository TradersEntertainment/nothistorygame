extends Node3D
## Pişmiş kişinin sahnesi: içinde oyna(ad) olan düğüm; yerini ve yönünü bu düğüm verir (ileri −z). Ad pişmiş klibin adı ya da oyundaki eski adıdır.
const F := preload("res://pismis/figur_oku.gd")
const ES := {"idle": "dur", "idle2": "dur2", "walk": "yuru", "run": "kos", "cheer": "sevin", "flinch": "irkil", "crouch": "comel", "talk": "konus_r",
	"talk_l": "konus_l", "explain": "anlat", "point": "goster", "ram": "tokmak_it", "ladle": "kepce_sur", "carry": "tasi", "fold_arms": "dur"}

@export var figur := ""
var _t
var _k


func _enter_tree() -> void:
	if _t != null:
		return
	_t = F.Topluluk.new(F.al(figur), 1)
	_t.top_level = true
	add_child(_t)
	_k = _t.ekle(global_position, 0.0)
	_yaz()


func oyna(ad: String, gecis := 0.25, hiz := 1.0) -> void:
	_k.oyna(ES.get(ad, ad), gecis, hiz)


func var_mi(ad: String) -> bool:
	return _k.f.klip.has(ES.get(ad, ad))


func _yaz() -> void:
	_k.yer = global_position
	_k.yon = global_rotation.y + PI
	_k.gorunur = is_visible_in_tree()


func _process(_dt: float) -> void:
	_yaz()
