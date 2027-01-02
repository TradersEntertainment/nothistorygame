extends Node
## EL YÜZÜ ÖRTMEZ: biri konuşurken oyuncunun elindeki eşya onun yüzünün önüne gelirse el iner, konuşma bitince kalkar. Oyuncu o
## sırada eşya seçer ya da kullanırsa el hemen döner ve o konuşmada bir daha inmez.
## Kurulum:  ElOrtmez.bak(player, hud, konusan)      # her sözün başında; Hud kendisi çağırır, bölüm bir şey yazmaz
## Ayarlar:  VARSAYILAN tablosu

const VARSAYILAN := {
	"bas": 0.15,        # başın yarıçapı (m)
	"pay": 0.006,       # eşyayla baş arasında bırakılan boşluk (ekran boyunun oranı)
	"sabir": 0.25,      # bu kadar sn üst üste örterse iner (bakış dönerken bir an kesişmesi sayılmaz)
	"ara": 1.2,         # son sözden bu kadar sn sonra el kalkar
	"uzak": 8.0,        # bundan uzaktan seslenen için el inmez (yüzü zaten seçilmiyor)
}
const AD := "ElOrtmez"

var oyuncu: Player
var hud: Node
var kisi: Node3D
var indi := false
var _a := VARSAYILAN
var _t := 0.0
var _bos := 0.0
var _held := 0
var _cepte := false       # inen elin eşyası gizlendi (el kadrajdan çıkınca)
var _istedi := false      # oyuncu elini geri istedi: bu konuşmada karışılmaz


static func bak(player: Player, h: Node, konusan: Node3D, ayar := {}) -> void:
	var n := player.get_node_or_null(AD)
	if n == null:
		n = (load("res://scripts/player/el_ortmez.gd") as GDScript).new()
		n.name = AD
		n.oyuncu = player
		player.add_child(n)
	if not ayar.is_empty():
		n._a = VARSAYILAN.merged(ayar, true)
	n.hud = h
	n.kisi = konusan
	n._t = 0.0
	n.set_process(true)


func _process(delta: float) -> void:
	if not is_instance_valid(hud) or not is_instance_valid(oyuncu):
		set_process(false)
		return
	var suruyor: bool = hud.line_open or hud.is_choosing()
	_bos = 0.0 if suruyor else _bos + delta
	if indi:
		var istek: bool = oyuncu.held != _held or Input.is_action_just_pressed("use_item")
		if istek or _bos >= float(_a["ara"]):
			_istedi = istek
			indi = false
			_kaldir()
		return
	if _bos >= float(_a["ara"]):
		_istedi = false
		set_process(false)      # sıradaki söz yeniden açar
		return
	if not suruyor or _istedi or not is_instance_valid(kisi) or not _elde():
		_t = 0.0
		return
	var bas: Vector3 = hud._head_of(kisi)
	var ortuyor := oyuncu.camera.global_position.distance_to(bas) < float(_a["uzak"]) and orter(oyuncu.camera, _eldekiler(), bas, float(_a["bas"]), float(_a["pay"]))
	_t = _t + delta if ortuyor else 0.0
	if _t >= float(_a["sabir"]):
		_t = 0.0
		indi = true
		_held = oyuncu.held
		_indir()


## El eşyayla birlikte iner, eşya ancak el kadrajdan çıkınca gizlenir (tuck_hand eşyayı o anda siliyor, el boş ve açık iniyordu)
func _indir() -> void:
	oyuncu._tuck_n += 1
	await get_tree().create_timer(0.28, false).timeout
	if indi and not _cepte and is_instance_valid(oyuncu):
		_cepte = true
		oyuncu._stow(true)


func _kaldir() -> void:
	oyuncu._tuck_n = maxi(0, oyuncu._tuck_n - 1)
	if _cepte:
		_cepte = false
		oyuncu._stow(false)


## El boşta duran bir eşyayı mı tutuyor (iki elle iş, dövüş, gösterilen eşya, süren el hareketi, zaten inmiş el değil)
func _elde() -> bool:
	if oyuncu._hand_tween != null and oyuncu._hand_tween.is_running():
		return false      # eşyayı gösteriyor: hareket eli tutarken inemez, yalnız eşya kayboluyor, boş el havada kalıyordu
	return oyuncu._hand_shown and oyuncu.hand != null and oyuncu.hand.visible and oyuncu._tuck_n == 0 and oyuncu._stow_n == 0 \
		and not oyuncu.hand_tuck and not oyuncu.combat and not oyuncu._item_busy and oyuncu._both_r == Vector3.INF \
		and not is_instance_valid(oyuncu.tarayici) and oyuncu.camera != null and oyuncu.camera.current


func _eldekiler() -> Array:
	var l: Array = []
	for m: Variant in [oyuncu._held_model, oyuncu._remote_model]:
		if is_instance_valid(m) and (m as Node3D).is_visible_in_tree():
			l.append(m)
	return l


## Eşyaların ekrandaki kutusu başın dairesine değiyor mu
static func orter(kam: Camera3D, esyalar: Array, bas: Vector3, yaricap: float, pay := 0.0) -> bool:
	if esyalar.is_empty() or kam.is_position_behind(bas):
		return false
	var o := kam.unproject_position(bas)
	var r := kam.unproject_position(bas + kam.global_basis.x.normalized() * yaricap).distance_to(o) + kam.get_viewport().get_visible_rect().size.y * pay
	for e: Node3D in esyalar:
		var kutu := Rect2()
		var ilk := true
		var aglar: Array = e.find_children("*", "GeometryInstance3D", true, false)
		if e is GeometryInstance3D:
			aglar.append(e)
		for g: GeometryInstance3D in aglar:
			if not g.is_visible_in_tree():
				continue
			var ab := g.get_aabb()
			for i in 8:
				var k: Vector3 = g.global_transform * ab.get_endpoint(i)
				if kam.is_position_behind(k):
					continue
				var p := kam.unproject_position(k)
				if ilk:
					kutu = Rect2(p, Vector2.ZERO)
					ilk = false
				else:
					kutu = kutu.expand(p)
		if not ilk and o.distance_to(o.clamp(kutu.position, kutu.end)) < r:
			return true
	return false
