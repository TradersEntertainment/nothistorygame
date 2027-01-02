extends RefCounted
## Dünyadaki bir eşya alınınca (ortak): oyuncunun boş eli uzanır (sağ el görünüyorsa sag_uzan.gd, yoksa sol el reach_grab), eşya avuca
## gelir, elle birlikte aşağı, çantaya iner.
## Eşya yerinde dönüp küçülerek yok oluyordu (1'in garajı, 8'in nalburu, yerden toplanan sayfalar).
##   preload("res://scripts/level/cantaya.gd").al(dugum, func() -> void: dugum.queue_free())
## Görüşün dışındaki eşyaya (ayak dibindeki sayfa) el uzanmaz. Oyuncu yoksa ya da otomatik testte hemen biter.

const SagUzan := preload("res://scripts/player/sag_uzan.gd")
const AVUC := Vector3(0.17, -0.2, -0.62)      # el görünmüyorsa: kameranın yerelinde uzanan avuç
const CANTA := Vector3(0.1, -0.85, -0.45)     # kalçadaki çanta, görüşün altı
const ELDE := Vector3(-0.01, 0.03, -0.07)     # elin düğümünden yumruğun ortasına (kameranın yerelinde)
const SOLDA := Vector3(0.01, 0.04, -0.07)
const AYAR := {"bekle": 0.14, "gel": 0.2, "in": 0.3}      # el yola çıkar, eşya avuca gelir, çantaya iner (sn)

static func al(n: Node3D, bitince: Callable) -> void:
	var pl := n.get_tree().get_first_node_in_group("player") as Player if n.is_inside_tree() else null
	if pl == null or pl.camera == null or GameState.autotest:
		bitince.call()
		return
	var g0 := n.global_position
	var r0 := n.rotation
	var el: Node3D = null
	var pay := ELDE
	if pl.camera.is_position_in_frustum(g0):
		if pl.hand != null and pl.hand.visible:
			el = pl.hand
			SagUzan.uzan(pl, g0)
		elif pl.free_hand != null and pl.free_hold == Vector3.INF \
				and not (is_instance_valid(pl._prop_item) and pl._prop_item.get_parent() == pl.camera):      # bırakılan eşya kayıtta kalabiliyor
			el = pl.free_hand
			pay = SOLDA
			pl.reach_grab(g0)
	# Eşya yakın kenarından tutulur: ortası yumruğun önünde, eninin yarısı kadar ileride (telefon ve kitap yumruğun içinden geçiyordu)
	var kutu: AABB = pl._yerel_kutu(n)
	var yon := (n.global_basis.inverse() * -pl.camera.global_basis.z).normalized().abs()
	var ileri := yon.dot(kutu.size) * 0.5 * 0.85
	var tw := n.create_tween()
	if el:
		tw.tween_interval(AYAR["bekle"])
	# k 0…1: yerinden avuca, 1…2: avuçtan çantaya
	var yol := func(k: float) -> void:
		if not is_instance_valid(pl) or not pl.is_inside_tree():
			return
		var g := pl.camera.global_transform
		n.rotation = r0 + Vector3(0.25, 0.45, 0.0) * k
		var avuc: Vector3 = el.global_position + g.basis * pay - g.basis.z * ileri if is_instance_valid(el) else g * AVUC
		avuc -= n.global_basis * kutu.get_center()
		n.global_position = g0.lerp(avuc, smoothstep(0.0, 1.0, k)).lerp(g * CANTA - g.basis.z * ileri, smoothstep(1.0, 2.0, k))
	tw.tween_method(yol, 0.0, 1.0, AYAR["gel"])
	if el and el == pl.free_hand:
		tw.tween_callback(pl.release_grab)
	tw.tween_method(yol, 1.0, 2.0, AYAR["in"])
	tw.tween_callback(bitince)
