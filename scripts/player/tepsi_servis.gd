extends "res://scripts/player/tepsi_tasi.gd"
## TEPSİYLE SERVİS: iki avuçta taşınan tepsi (tepsi_tasi.gd) ile denge oyunu (Carry: koşan, sert dönen döker) bir arada.
##   var s := TepsiServis.kur(player, tepsi, {"dok": func(c: Carry): …})      # tepsi dünyada dururken; yerinden ele gelir
##   s.tek_el(true)      # biriyle konuşurken: tepsi bele iner, sol el kenarında kalır, sağ el kâse uzatır · s.tek_el(false) geri
##   await s.koy(host, xf)      # yere/tezgâha bırakır · s.ver(kisi) karşıdakine geçirir (yerini çağıran ayarlar) · s.carry.spills
## Ayarlar: SERVIS tablosu ve tepsi_tasi.gd'nin AYAR'ı (kur'un üçüncü değeri).

const SERVIS := {
	"alcak": 0.36, "onde": 0.58,                 # önündekinin yüzü ve ateş tepsinin üstünden görünsün (m)
	"agirlik": 0.35, "dok": Callable(),          # Carry: ağırlık ve dökülünce çağrılan
	"bel": Vector3(0.0, -0.88, -0.5),            # tek elle beklerken tepsinin kameraya göre yeri
	"sol_el": Vector3(-0.28, 0.0, 0.03),         # o sırada sol yumruğun tepsiye göre yeri
	"kay": 0.45,                                 # bele inme süresi (sn)
}

var carry: Carry
var _yuk: Node3D      # denge göstergesi buna bağlı: tepsinin duruşunu Carry değil bu parça yönetir
var _tek := false
var _inis: Tween


static func kur(p: Player, t: Node3D, degis := {}) -> Node:
	if p == null or p.camera == null or t == null:
		return null
	var n: Node = (load("res://scripts/player/tepsi_servis.gd") as GDScript).new()
	n.name = "TepsiServis"
	n.player = p
	n.tepsi = t
	n.ayar = AYAR.merged(SERVIS, true).merged(degis, true)
	p.free_hold = Vector3.INF
	n._yuk = Node3D.new()
	n._yuk.set_meta("transient", true)
	p.camera.add_child(n._yuk)
	n._yuk.position = Vector3(0, -float(n.ayar["alcak"]), -float(n.ayar["onde"]))
	n.carry = Carry.attach(p, n._yuk, {"weight": n.ayar["agirlik"], "balance": true, "spill": n.ayar["dok"]})
	t.set_meta("tut_kip", "yok")
	n._ele()
	for k in t.get_children():
		if k is Node3D and String(k.name).begins_with(n.ayar["kase"]):
			var c: Node3D = n._sivi_ayir(k)
			if c:
				n._sivi.append(c)
	n._hiz = p.velocity
	n._yon = p.camera.global_rotation.y
	p.add_child(n)
	Audio.sfx("cloth", -14.0)
	return n


## Tepsi bulunduğu yerden iki avuca gelir
func _ele() -> void:
	_bas = tepsi.global_transform
	_gel = 0.0
	_ky = Vector3.INF
	_once = Vector3.INF
	player.hold_model(tepsi)
	tepsi.global_transform = _bas


## Tepsi oyuncunun "gösterdiği eşya" olmaktan çıkar: sağ el kendi işine döner, sol el boş yere uzanmaz
func _elden(yeni: Node) -> void:
	var g := tepsi.global_transform
	player.release_both()
	player.free_hold = Vector3.INF
	if tepsi.get_parent():
		tepsi.get_parent().remove_child(tepsi)
	if player._prop_item == tepsi:
		player._prop_item = null
	yeni.add_child(tepsi)
	tepsi.global_transform = g


func tek_el(on: bool) -> void:
	if on == _tek or _birak or not is_instance_valid(tepsi) or tepsi.get_parent() != player.camera:
		return
	_tek = on
	if _inis:
		_inis.kill()
	if not on:
		player.free_hold = Vector3.INF
		_ele()
		return
	_elden(player.camera)
	var sn := 0.05 if Handover.instant() else float(ayar["kay"])
	_inis = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_inis.tween_property(tepsi, "position", ayar["bel"], sn)
	_inis.tween_property(tepsi, "rotation", Vector3.ZERO, sn)


func koy(host: Node, hedef: Transform3D, sn := 0.7, egil := 0.0) -> void:
	if _inis:
		_inis.kill()
	_tek = false
	_dengesiz()
	await super(host, hedef, sn, egil)
	if is_instance_valid(player) and player._prop_item == tepsi:
		player._prop_item = null


func ver(host: Node) -> Node3D:
	if _inis:
		_inis.kill()
	set_process(false)
	_dengesiz()
	_elden(host)
	queue_free()
	return tepsi


func _dengesiz() -> void:
	if is_instance_valid(_yuk):
		_yuk.queue_free()      # Carry kendiliğinden çekilir (gösterge de)


func _exit_tree() -> void:
	_dengesiz()


func _process(delta: float) -> void:
	for i in range(_sivi.size() - 1, -1, -1):      # verilen kâsenin çorbası listeden düşer
		if not is_instance_valid(_sivi[i]):
			_sivi.remove_at(i)
	if not _tek:
		super(delta)
		return
	if not is_instance_valid(tepsi) or tepsi.is_queued_for_deletion() or tepsi.get_parent() != player.camera:
		player.free_hold = Vector3.INF
		queue_free()
		return
	player.free_hold = tepsi.position + (ayar["sol_el"] as Vector3)
