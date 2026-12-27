extends RefCounted
## Söz, oyuncu konuşandan uzaklaşınca bekler (hud.soz_akisi "menzil"); ekranda hedef yoksa oyuncu neyi beklediğini bilmez.
## Söz sürdükçe izler: uzaklaşana hedefi gösterir, dönünce siler.
##   var bitti := [false]
##   Uzak.izle(hud, player, emperor, tr("UI_OBJ30_KONUS"), 9.0, func() -> bool: return not bitti[0])

const Donus := preload("res://scripts/npc/donus.gd")


static func izle(hud: Node, player: Node3D, kim: Node3D, yazi: String, menzil: float, surer: Callable) -> void:
	var uzak := false
	while is_instance_valid(player) and player.is_inside_tree() and is_instance_valid(kim) and bool(surer.call()):
		var d := player.global_position.distance_to(kim.global_position)
		if not uzak and d > menzil and str(hud.get("_hedef_ham")) == "":      # başka bir iş hedefini ezmez
			uzak = true
			hud.call("set_objective", yazi, kim, 2.0)
		elif uzak and d < menzil - 1.5:
			uzak = false
			_sil(hud, yazi)
		await player.get_tree().process_frame
	if uzak and is_instance_valid(hud) and hud.is_inside_tree():
		_sil(hud, yazi)


## Yalnız kendi yazdığını siler: söz bitince aynı karede yazılan sıradaki iş ("meşaleyi al") siliniyor, oyuncu hedefsiz kalıyordu
static func _sil(hud: Node, yazi: String) -> void:
	if str(hud.get("_hedef_ham")) == yazi:
		hud.call("set_objective", "")


## Static beklemelerde her await'ten sonra: düğümlerden biri silindi ya da sahneden çıktı mı (öyleyse iş bırakılır)
static func gitti(dugumler: Array) -> bool:
	for n: Variant in dugumler:
		if not is_instance_valid(n) or not (n as Node).is_inside_tree():
			return true
	return false


const VEREN_SURE := 3.0         # sn: veren bu sürede dönemezse (dar yer) istem yine çıkar
const VEREN_GORUNEN := 0.7      # sn: kök dönse de görünen gövde bu kadar arkadan gelir (Donus)


## Oyuncu yer'e r metre yaklaşıp E'ye basana dek bekler, istemi gösterir (test: hemen döner)
##   await Uzak.e_bekle(hud, player, func(): return kisi.global_position, 2.4, tr("…"), {"gor": 50.0, "don": 1.4})
## ayar: gor (derece; verilirse istem yalnız yer görüşteyken yazılır), don (sn; yer görüşte değilse baş baştan bir kez ona döner:
## biri arkadan gelip bir şey uzatınca istem boşlukta çıkıyordu), boy (bakılan noktanın yer'den yüksekliği), surer (Callable -> bool:
## yanlış olunca iş kapanır, istem silinir), veren (Node3D: eşyayı uzatan kişi; beklerken yüzü oyuncuda kalır, istem
## o döndükten sonra çıkar: sırtı dönükken eşyası alınmaz).
## Döner: E'ye basıldı mı (iş kapandıysa false; test: true)
static func e_bekle(hud: Node, player: Node3D, yer: Callable, r: float, istem: String, ayar := {}) -> bool:
	var surer: Callable = ayar.get("surer", Callable())
	var basti: bool = GameState.autotest
	var gor := float(ayar.get("gor", 360.0))
	var don := float(ayar.get("don", 0.0))
	var boy := Vector3(0, float(ayar.get("boy", 1.35)), 0)
	var veren: Node3D = ayar.get("veren")
	var veren_sn := 0.0      # veren bu kadardır dönüyor
	var yazili := false      # yalnız kendi istemini siler: uzaktayken başka işin istemine dokunmaz
	while not GameState.autotest:
		if gitti([hud, player]):      # bölüm menüden kapandı: static bekleme sahneyle birlikte düşmez
			return false
		await player.get_tree().process_frame
		if gitti([hud, player]):
			return false
		if surer.is_valid() and not bool(surer.call()):
			break
		if player.get_tree().paused:
			continue
		var sirti := false
		if is_instance_valid(veren) and veren.is_inside_tree():
			var y := player.global_position - veren.global_position
			var ust := veren.get_parent() as Node3D      # güverte gibi dönen yerde: ebeveyn çerçevesinde
			if ust:
				y = ust.global_basis.inverse() * y
			Donus.adim(veren, atan2(y.x, y.z), player.get_process_delta_time())
			veren_sn += player.get_process_delta_time()
			sirti = veren_sn < VEREN_SURE and (veren_sn < VEREN_GORUNEN or absf(angle_difference(veren.rotation.y, atan2(y.x, y.z))) > 0.8)
		var p: Vector3 = yer.call()
		var ara := p - player.global_position
		var yakin := not sirti and Vector2(ara.x, ara.z).length() < r and absf(ara.y) < 2.4
		if gor < 360.0 or don > 0.0:
			var kam: Camera3D = player.get("camera")
			var h := (p + boy - kam.global_position).normalized()
			var on := -kam.global_basis.z
			var aci := rad_to_deg(on.angle_to(h))
			yakin = yakin and aci < gor
			if don > 0.0:
				var dt := player.get_process_delta_time()
				don = don - dt if aci > 14.0 else 0.0
				player.call("face", kam.global_position + on.lerp(h, 1.0 - exp(-5.0 * dt)).normalized() * 10.0)
		if yakin or yazili:
			hud.call("set_prompt", istem if yakin else "")
		yazili = yakin
		if yakin and Input.is_action_just_pressed("interact"):
			basti = true
			break
	if is_instance_valid(hud) and (yazili or basti):
		hud.call("set_prompt", "")
	return basti
