extends RefCounted
## UzakHedef: oyuncuya nereye gideceğini, neyi beklediğini gösteren hazır beklemeler (hepsi static; bölüm değişkeni istemez).
## Kurulum: const Uzak := preload("res://scripts/npc/uzak_hedef.gd")
##   izle     söz sürerken konuşandan uzaklaşana hedefi gösterir, dönünce siler (hud.soz_akisi "menzil" sözü bekletir)
##   yolla    duvarın arkasındaki hedefe yolu gösterir: önce kapı, köşe; hedef görülünce kendisi
##   e_bekle  oyuncu yaklaşıp E'ye basana dek bekler, istemi yazar
## Ayarlar her işlevin başında yazar; ortak sınırlar (görüş arası, göz boyu, gövde eni) aşağıdaki sabitlerdedir

const Donus := preload("res://scripts/npc/donus.gd")


## Uzak.izle(hud, player, kisi, tr("…"), 9.0, func() -> bool: return not bitti[0])      # menzil: metre; surer false olunca biter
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


## Hedefe duvarın arkasından gidiliyorsa işaret önce geçilecek kapıyı ya da köşeyi gösterir (işaret duvarın içinden geçiriyor,
## oyuncu taşa yürüyordu). Hedef gözle görülünce ona geçer. surer false dönünce biter, kendi yazısını siler.
##   Uzak.yolla(hud, player, kisi, tr("…"), [kapının ağzı, köşe…], func() -> bool: return not vardi, {"boy": 1.9})
## duraklar: hedeften geriye doğru değil, yürüme sırasıyla (Vector3, yer düzeyi). ayar: boy (işaretin hedefin üstündeki yüksekliği)
static func yolla(hud: Node, player: Node3D, kim: Node3D, yazi: String, duraklar: Array, surer: Callable, ayar := {}) -> void:
	var son := -2
	while not gitti([hud, player, kim]) and bool(surer.call()):
		var i := duraklar.size()      # son durak hedefin kendisi; görülen en ilerideki durak seçilir
		while i > 0 and not gorulur(player, kim.global_position if i == duraklar.size() else duraklar[i]):
			i -= 1
		if i != son and (son == -2 or str(hud.get("_hedef_ham")) == yazi):
			son = i
			if i == duraklar.size():
				hud.call("set_objective", yazi, kim, float(ayar.get("boy", 1.9)))
			else:
				hud.call("set_objective", yazi, (duraklar[i] as Vector3) + Vector3(0, 1.3, 0))
		await player.get_tree().create_timer(YOLLA_ARA, false).timeout
	if is_instance_valid(hud) and hud.is_inside_tree():
		_sil(hud, yazi)


const YOLLA_ARA := 0.15         # sn: görüş bu arayla yoklanır
const GOZ_BOY := 1.35            # bakış yüksekliği (m): kuyu ve tezgâh üstünden görür, bahçe duvarı keser
const GOVDE_YAN := 0.42          # oyuncunun yarı eni ve biraz pay (m)


## Oyuncu yer'e dümdüz yürüyebilir mi: gövdesi eninde duvarsız görüyor mu. Yalnız gözden bakılırken kapı pervazının ardından
## görünen kişiye yürüyen oyuncu pervaza dayanıp kalıyordu. Yoldaki kişiler engel sayılmaz
static func gorulur(player: Node3D, yer: Vector3) -> bool:
	var a := Vector3(player.global_position.x, player.global_position.y + GOZ_BOY, player.global_position.z)
	var b := yer + Vector3(0, GOZ_BOY, 0)
	var yan := (b - a).cross(Vector3.UP).normalized() * GOVDE_YAN
	for s: float in [-1.0, 0.0, 1.0]:
		var q := PhysicsRayQueryParameters3D.create(a + yan * s, b + yan * s, 1)
		if player is CollisionObject3D:
			q.exclude = [(player as CollisionObject3D).get_rid()]
		var c := player.get_world_3d().direct_space_state.intersect_ray(q)
		if not c.is_empty() and not c["collider"] is CharacterBody3D and (c["position"] as Vector3).distance_to(q.to) > 0.6:
			return false
	return true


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
			hud.tus.is_yazisi = istem      # kişiden alınan, kişiye verilen de iştir: söz sürerken E bunundur
			hud.call("set_prompt", istem if yakin else "")
		yazili = yakin
		if yakin and Input.is_action_just_pressed("interact"):
			basti = true
			break
	if is_instance_valid(hud) and (yazili or basti):
		hud.call("set_prompt", "")
	return basti
