extends RefCounted
## KILIÇ DARBESİ: dövüş dışında tek bir kılıç vuruşu (ip, halat, çalı, çuval ağzı keser). Kılıç elde değilse kından çekilir,
## kalkar, bakılan noktaya iner; değdiği an iş yapılır, sonra kılıç indirilir (sol el doluysa kınına girer). Oyuncu kilitlenmez.
## Kur:  const KilicDarbe := preload("res://scripts/combat/kilic_darbe.gd")
##       await KilicDarbe.vur(player, hud, func() -> void: ip.kes(), {"kilic": "spathion", "kalsin": [mesale]})
## Ayar: kilic (Blades.SILAH adı) · kalsin (sol eldeki eşya: gizlenmez) · ses, ses_db (değdiği an) · yan (1: sağdan sola, -1: tersi) · kalkansiz (oyuncunun kalkanı yok)

const CEK := 0.16
const KALK := 0.2
const VUR := 0.13
const GERI := 0.2


## Döner: vuruldu mu (dövüşte, el işteyken ya da darbe sürerken vurulmaz)
static func vur(p: Player, hud: Node, degince: Callable, ayar := {}) -> bool:
	if p.combat or p.is_down or p.has_meta("kilic_darbesi"):
		return false
	if Stage.fast():
		degince.call()
		return true
	p.set_meta("kilic_darbesi", true)
	var eldeydi := p.has_kept_blade()
	var sol_dolu := p.free_hold != Vector3.INF
	var el := p._hand_shown
	if el:
		p.show_remote(false)
	var d := Duel.new()
	d.link_player = true
	hud.add_child(d)
	d.draw_blade(p, String(ayar.get("kilic", "spathion")))
	d._hand_back = d._hand_back or el
	for n: Variant in [p.free_hand] + (ayar.get("kalsin", []) as Array):      # sol eldeki meşale vuruşta da elde
		if is_instance_valid(n) and d._stowed.has(n):
			(n as Node3D).visible = true
			d._stowed.erase(n)
	if (sol_dolu or bool(ayar.get("kalkansiz", false))) and is_instance_valid(d.shield_pivot):
		d.shield_pivot.queue_free()
		d.shield_pivot = null
	var s := float(ayar.get("yan", 1.0))
	if not eldeydi:
		d.sword_pivot.position = Vector3(0.36, -0.75, -0.3)
		d.sword_pivot.rotation_degrees = Vector3(-30, 0, -20)
		Audio.sfx("kilic_cek", -9.0, 1.05)
		await _git(p, d, Vector3(0.38, -0.25, -0.5), Vector3(-15, 0, -25), CEK)
	await _git(p, d, Vector3(s * 0.42, 0.06, -0.36), Vector3(20, 0, -s * 62), KALK)
	Audio.sfx("iska", -5.0, 1.2)
	await _git(p, d, Vector3(s * 0.02, -0.16, -0.6), Vector3(-52, 0, s * 8), VUR * 0.55)
	if is_instance_valid(p) and p.is_inside_tree():
		Audio.sfx(String(ayar.get("ses", "balta")), float(ayar.get("ses_db", -8.0)), 1.08)
		p.shake(0.08)
		degince.call()
	await _git(p, d, Vector3(-s * 0.32, -0.22, -0.62), Vector3(-60, 0, s * 72), VUR * 0.45)
	await _git(p, d, Vector3(0.3, -0.42, -0.45), Vector3(-60, 0, 10), GERI)
	if is_instance_valid(p):
		p.remove_meta("kilic_darbesi")
	if is_instance_valid(d):
		d.stop()
		d.queue_free()
		if is_instance_valid(p) and sol_dolu:
			p.sheathe_blade()
			_bos_el_insin(p)
	return true


## Kılıç kına girince sağ el "geri gelir"; eşyası yoksa boş yumruk her darbeden sonra kalkıp inmesin, aşağıda kalsın
static func _bos_el_insin(p: Player) -> void:
	if p.hand == null or not p._hand_shown or not p._sag_bos():
		return
	if p._goster_tw and p._goster_tw.is_running():
		p._goster_tw.kill()
	p.hand.position = p._hand_base + Vector3(0.06, -0.55, 0.12)


static func _git(p: Player, d: Duel, yer: Vector3, aci: Vector3, sn: float) -> void:
	var t := 0.0
	var y0 := Vector3.INF
	var a0 := Vector3.ZERO
	while t < sn and is_instance_valid(p) and p.is_inside_tree() and is_instance_valid(d) and is_instance_valid(d.sword_pivot):
		if y0 == Vector3.INF:
			y0 = d.sword_pivot.position
			a0 = d.sword_pivot.rotation_degrees
		if not p.get_tree().paused:
			t += p.get_process_delta_time()
			var k := smoothstep(0.0, 1.0, minf(t / sn, 1.0))
			d.sword_pivot.position = y0.lerp(yer, k)
			d.sword_pivot.rotation_degrees = a0.lerp(aci, k)
			d._kilic_el_yerles()
		await p.get_tree().process_frame
