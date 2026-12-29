extends Node
## TOPRAĞI DİNLE: oyuncu eğilir, kulağını toprağa dayar (bakış serbest, ayağı yerinde). Derindeki kazının sesi gerçek yönünden gelir:
## yaklaştıkça ve o yöne dönünce açılır. Sesi duyamayan da bulsun diye duyulan yazıyla da söylenir.
## Kur:  _kulak = ToprakDinle.kur(self, player, hud, {"kaynak": Vector3, "menzil": 15.0, "duyulan": ["UI_…uzak", "UI_…orta", "UI_…yakin"]})
##       _kulak.birak()          # tuş bırakıldı: doğrulur, kendini siler; doğrulunca "kalkti" sinyali
## Ayar: kaynak (sesin yeri) · menzil (m; ötesi sessiz) · yazi (eğilirken) · yonel (menzilde ama başka yöne bakarken) · duyulan (uzak, orta,
##       yakın) · ses, ara (sn) · goz (eğilince göz yüksekliği) · egim (başın yana yatışı, radyan)

signal kalkti

const AYAR := {"kaynak": Vector3.ZERO, "menzil": 15.0, "yazi": "", "yonel": "", "duyulan": [], "ses": "kazma_uzak", "ara": 0.66,
	"goz": 0.5, "egim": 0.3}
const HIZ := 2.0             # eğilme ve doğrulma hızı (1/sn)
const YON := 0.8             # bu kadar dönükse ses "önünde" (kosinüs)

var a := {}
var p: Player
var hud: Node
var duydu := -1              # son duyulan kat (-1: ses yok)
var _k := 0.0
var _tut := true
var _vur := 0.25
var _goz0 := 1.6
var _yer: Node3D
var _son := ""


static func kur(host: Node, player: Player, h: Node, ayar := {}) -> Node:
	var n := new()
	n.a = AYAR.merged(ayar, true)
	n.p = player
	n.hud = h
	n.name = "ToprakDinle"
	host.add_child(n)
	return n


func _ready() -> void:
	_goz0 = p.eye_rest
	p.pinned = true
	p.stow_hands(true)      # elindeki cebe girer
	_yer = Node3D.new()
	add_child(_yer)
	_yer.global_position = a["kaynak"]
	Audio.sfx("bez", -10.0, 0.92)


func birak() -> void:
	_tut = false


func _process(delta: float) -> void:
	_k = move_toward(_k, 1.0 if _tut else 0.0, delta * HIZ)
	var m := smoothstep(0.0, 1.0, _k)
	p.eye_height = lerpf(_goz0, float(a["goz"]), m)
	p.camera.rotation.z = lerpf(0.0, float(a["egim"]), m)
	if not _tut:
		_yaz("")
		if _k <= 0.0:
			kalkti.emit()
			queue_free()
		return
	if _k < 0.85:
		_yaz(tr(a["yazi"]) if a["yazi"] != "" else "")
		return
	var v := (a["kaynak"] as Vector3) - p.global_position
	var u := Vector2(v.x, v.z).length()
	var on := -p.global_basis.z
	var don := Vector2(v.x, v.z).normalized().dot(Vector2(on.x, on.z).normalized()) if u > 1.0 else 1.0
	var guc := clampf(1.0 - u / float(a["menzil"]), 0.0, 1.0)
	if guc <= 0.0:
		duydu = -1
		_yaz(tr(a["yazi"]) if a["yazi"] != "" else "")
		return
	_vur -= delta
	if _vur <= 0.0:
		_vur = float(a["ara"])
		Audio.sfx_at(a["ses"], _yer, lerpf(-16.0, 1.0, guc) + lerpf(-9.0, 2.0, clampf(don, 0.0, 1.0)), 0.82)
	if don < YON:
		duydu = -1
		_yaz(tr(a["yonel"]) if a["yonel"] != "" else "")
		return
	var d: Array = a["duyulan"]
	duydu = 0 if guc < 0.34 else (1 if guc < 0.67 else 2)
	if d.size() > duydu:
		_yaz(tr(d[duydu]))


func _yaz(t: String) -> void:
	if t == _son:
		return
	_son = t
	hud.set_qte(t)


func _exit_tree() -> void:      # bölüm yarıda bıraktırırsa oyuncu eğik ve yerine mıhlı kalmaz
	if is_instance_valid(p):
		p.pinned = false
		p.stow_hands(false)
		p.eye_height = _goz0
		if p.camera:
			p.camera.rotation.z = 0.0
	if _son != "" and is_instance_valid(hud):
		hud.set_qte("")
