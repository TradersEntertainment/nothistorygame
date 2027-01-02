class_name Handover
## Eşya elden ele (Bölüm 6 ve 9'daki yardımcıların ortak hâli): karşıdakinin elinden Tolga'ya (take_from), Tolga'dan
## karşıdakinin eline (pass_to). Karşıdaki Person ya da Soldier olabilir (ikisinin de rig'i var). Otomatik testte
## (PACE dışında) anında geçer.


static func instant() -> bool:
	return GameState.autotest and not GameState.pace


## Eşya elden ele geçerken arada kol boyundan uzun mesafe varsa kayda yazar (Bölüm 12'de 6 m havada uçuyordu):
## uzaktakine biri taşır ya da veren yaklaşır.
const FLY_MAX := 2.2


static func audit_distance(n: Node, from: Vector3, to: Vector3) -> void:
	var d := from.distance_to(to)
	if d > FLY_MAX and n.is_inside_tree():
		var sc := n.get_tree().current_scene
		print("WARN_FLY_ITEM %s d=%.1f who=%s" % [sc.scene_file_path.get_file() if sc else "?", d, n.name])


static func wait(n: Node, s: float) -> void:
	if instant() or not n.is_inside_tree():
		await n.get_tree().process_frame
		return
	await n.get_tree().create_timer(s, false).timeout      # duraklatmada beklemez


## Bölüm beklerken kapandıysa (menüye dönüş, bölüm değişimi) sahne ya da oyuncu silinmiştir: sonrası yapılmaz
static func _gitti(scene, player) -> bool:
	return not is_instance_valid(scene) or not is_instance_valid(player) or not (scene as Node).is_inside_tree()


static func rig_of(node: Node) -> Rig:
	if node == null:
		return null
	var r = node.get("rig")
	return r as Rig if r is Rig else null


## W19M onarım 2 (plan adım 16 elden ele; çürütücü mv2): take_from'da veren eşyayı elinde oyuncunun eline uzatır, eşya
## ancak kalan yolu (ELLE_SN) gider. GDERI_OYUNCUYA0=1: eski yol (göğüsten 0,4 sn uçuş)
static var ELLE := not OS.has_environment("GDERI_OYUNCUYA0")
## Uzanan elden oyuncunun eline kalan yol (sn): 1-1,4 m'de duran verenin eli buluşmaya varır, kalan ≤ 0,2 m
const ELLE_SN := 0.2
## İki avuçla taşınan, yatık duran yumuşak eşya (Player.giysi_al)
const KATLI := ["kaftan", "apron"]


## Karşıdaki eşyayı uzatır, Tolga alır: önce onun elinde görünür, Tolga'ya doğru gelir, sonra Tolga'nın elinde
## (player.show_prop kind). scene: modelin geçerken bağlanacağı düğüm (bölüm sahnesi).
static func take_from(scene: Node3D, player: Player, node: Node3D, model: Node3D, kind: String, hold := 1.8) -> void:
	var rg := rig_of(node)
	var elde := ElEsya.eldeki(node as Person)
	if elde != null and elde != model and not model.is_inside_tree() and ElEsya.ayni(elde, model):
		model.queue_free()      # elinde tuttuğunu verir (onu kaldırıp aynısını yeniden çıkarıyordu)
		model = elde
	if rg and not instant():
		# Karşıdaki eşyayı gösterirken oyuncunun eli ve eşyası kadrajdan iner (eşyayı ve onu tutan eli örtmesin)
		player.tuck_hand(true)
		# W19M onarım 2: elden ele gelip verenin elinde duran düğüm yeniden tutulmaz (hold_item yerel dönüşünü sıfırlıyor: 12
		# _page_return'den sonra eşya iki karede 107° dönüyordu, oyun r12b devir 1 f58-f59)
		if not (ELLE and is_instance_valid(rg._held) and model.get_parent() == rg._held):
			rg.hold_item(model, false, false)
		await wait(scene, 0.9)
		if _gitti(scene, player):
			return
		player.tuck_hand(false)
		if not is_instance_valid(rg):
			rg = null
		if rg != null and is_instance_valid(model) and model.get_parent():
			var dest := player.camera.global_transform * Vector3(0.0, -0.25, -0.8)
			var gp := node as Person
			var elle := ELLE and gp != null and gp.is_inside_tree() and Person.DEVIR
			var uzatti := elle      # W19M4: uzatan veren her yolda bırakır (eşya yolda silinince kilit/uzatma kalıyordu)
			if elle:
				# W19M onarım 2 (plan adım 16): veren eşyalı elini oyuncunun eline uzatır (Person._uzat; elden ele devirdeki
				# gibi), eşya kalan kısa yolu gider. Eskiden eşya verenin göğsünden kameranın önüne 0,4 sn uçuyordu
				gp._uzat(dest, Person.DEVIR_UZAN)
				await wait(scene, Person.DEVIR_UZAN)
				if _gitti(scene, player):
					return
				if not is_instance_valid(model) or not model.get_parent():
					elle = false
				dest = player.camera.global_transform * Vector3(0.0, -0.25, -0.8)
			if elle and kind in KATLI and is_instance_valid(model) and model.get_parent():
				# Katlı giysi: aynı model iki avuçtan iki avuca, yatık (Player.giysi_al); veren boşalan ellerini indirip baş eğer
				Audio.sfx("cloth", -12.0, 1.3)
				var selam := func():
					if is_instance_valid(gp) and not gp.talking:
						gp.emote("nod")
				var birak := func():
					if is_instance_valid(rg):
						rg.release_item()
						rg._hold_check = 1
					if is_instance_valid(gp):
						gp._el_karis_bas(Person.DEVIR_BIRAK)
						gp._uzat_birak(Person.DEVIR_BIRAK, true)
						gp.get_tree().create_timer(Person.DEVIR_BIRAK + 0.1, false).timeout.connect(selam)
				await player.giysi_al(model, birak, hold)
				return
			if is_instance_valid(model) and model.get_parent():
				var gt := model.global_transform
				model.get_parent().remove_child(model)
				scene.add_child(model)
				model.global_transform = gt
				if is_instance_valid(rg):
					rg.release_item()
				if elle and is_instance_valid(rg) and is_instance_valid(gp):
					rg._hold_check = 1
					gp._el_karis_bas(Person.DEVIR_BIRAK)
					gp._uzat_birak(Person.DEVIR_BIRAK, true)
					uzatti = false
				var tw := scene.create_tween()
				audit_distance(node, gt.origin, dest)
				tw.tween_property(model, "global_position", dest, ELLE_SN if elle else 0.4).set_trans(Tween.TRANS_SINE)
				await tw.finished
				if _gitti(scene, player):
					return
			if uzatti and is_instance_valid(gp) and gp._devir_veren:
				gp._el_karis_bas(Person.DEVIR_BIRAK)
				gp._uzat_birak(Person.DEVIR_BIRAK, true)
	elif rg:
		rg.release_item()
	if is_instance_valid(model):
		model.queue_free()
	Audio.sfx("cloth" if kind in ["kaftan", "apron"] else "newspaper", -12.0, 1.3)
	player.show_prop(kind, hold)
	# Eşya geri çekilmeden sonraki iş başlamasın (kaftan: giyinme görüntüsünde kutu yüzün önünde kalıyordu)
	if _gitti(scene, player):
		return
	await wait(scene, maxf(1.0, hold + 0.7) if kind == "kaftan" else 1.0)


## Tolga eşyayı uzatır, karşıdakinin eline geçer ve orada kalır (bırakmak için release).
## read: alan kişi eşyayı okur (okuma pozu: göğüs önünde, yüzü kendine dönük; 3'te Hikmet kartviziti okur)
static func pass_to(scene: Node3D, player: Player, node: Node3D, model: Node3D, read := false) -> void:
	# Replikte elde gösterilen eşya (kartvizit, mektup) karşıdakine geçen eşyadır: elde bir kopyası kalmaz (3'te Hikmet
	# kartı okurken Nihat'ın elinde de duruyordu). Hemen ağaçtan çıkar (çıkışta _stow(false) şimdi çalışır, aşağıda gizlenir)
	if is_instance_valid(player._prop_item):
		var it := player._prop_item
		player._prop_item = null
		if it.get_parent():
			it.get_parent().remove_child(it)
		it.queue_free()
	# Uzanan elde telefon/kumanda/tarayıcı görünmesin (bir el iki şey tutmaz): el geri çekilince çıkar. El göğüs hizasına
	# uzanır ve hemen döner ("give", 0,78 sn): "show" eli yüz hizasında 1,35 sn tutuyordu, 3'te kart Hikmet'e geçtikten
	# sonra tarayıcılı el Hikmet'in yüzünün önünde kalıyordu
	player._stow(true)
	player.tarayici_gizle(true)
	if Person.FX3E_DEVIR and node is Person and (node as Person).giyili_mi() and await player.el_ver_basla(model):
		# W20 FX-E (3. tur, #3d): yaprak oyuncunun iki parmağının arasında gelir, karşıdaki tutunca oyuncu bırakır (elin
		# eşyası ve tarayıcısı el_ver_birak'ta geri çıkar)
		await (node as Person).receive_item(model, model.global_position, read, true, player)
		if is_instance_valid(player):
			player.el_ver_birak(0.0)
		return
	var geri := func():
		if not is_instance_valid(player):
			return
		player._stow(false)
		player.tarayici_gizle(false)
	scene.get_tree().create_timer(0.05 if instant() else 0.85, false).timeout.connect(geri)
	player.hand_gesture("give")
	var from := player.camera.global_transform * Vector3(0.05, -0.2, -0.6)
	if node is Person:
		await (node as Person).receive_item(model, from, read)
		return
	var rg := rig_of(node)
	if rg == null:
		model.queue_free()
		return
	scene.add_child(model)
	model.global_position = from
	audit_distance(node, from, node.global_position + Vector3(0, 1.25, 0))
	var tw := scene.create_tween()
	tw.tween_property(model, "global_position", node.global_position + Vector3(0, 1.25, 0) + node.global_transform.basis.z * 0.35,
			0.05 if instant() else 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if _gitti(scene, player) or not is_instance_valid(rg) or not is_instance_valid(model):
		return
	rg.hold_item(model, read)


## Elindekini dik duracak biçimde yere (taşa, sofraya) bırakır; asker de olur. Elinde hold_item eşyası duran kişinin kolları
## kilitlidir: "sit", "sit_ground" işi başlamaz, kişi ayakta kalır. Oturacaksa önce bu: await Handover.yere_koy(kisi, nokta)
static func yere_koy(node: Node3D, nokta: Vector3, sure := 0.6) -> Node3D:
	var rg := rig_of(node)
	if rg == null or rg._held == null or rg._held.get_child_count() == 0 or not rg._held.get_child(0) is Node3D:
		return null
	var m := rg._held.get_child(0) as Node3D
	var boy := m.global_basis.get_scale()
	var k := ElEsya.kutu(m)
	var b := Basis(Vector3.UP, node.global_rotation.y).scaled(boy)
	var yer := Transform3D(b, nokta - b * Vector3(k.get_center().x, k.position.y, k.get_center().z))
	if node is Person:
		return await ElEsya.koy(node as Person, yer)
	var ilk := m.global_transform
	m.reparent(node.get_parent())
	rg.birak_ham()
	if instant():
		m.global_transform = yer
		return m
	var tw := m.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(w: float) -> void: m.global_transform = ilk.interpolate_with(yer, w), 0.0, 1.0, sure)
	await tw.finished
	return m if is_instance_valid(m) else null


static func release(node: Node3D) -> void:
	var rg := rig_of(node)
	if rg:
		rg.release_item()


## Çanta eşyasının modeli, ele sığacak boyda.
static func item_model(id: String) -> Node3D:
	var m := Items.build(id)
	m.scale = Vector3.ONE * 0.6
	return m


## Mühürlü mektup: katlanmış kâğıt, kırmızı mühür.
static func letter_model() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.22, 0.14, 0.006), Vector3.ZERO, Color("efe2c4"))
	Props.cyl(n, 0.022, 0.008, Vector3(0, -0.01, 0.005), Color("a8182a"), Vector3(90, 0, 0), 12)
	EsyaModel.k38(n, "esya_mektup", EsyaModel.GOSTER["letter"][1])
	Props.strip_outlines(n)
	return n


## Katlanmış kaftan: kırmızı kumaş, altın şeritli.
static func kaftan_model() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.34, 0.08, 0.26), Vector3.ZERO, Color("8a2b22"))
	for z in [-0.1, 0.1]:
		Props.box(n, Vector3(0.35, 0.082, 0.025), Vector3(0, 0, z), Color("d8a840"))
	EsyaModel.k38(n, "esya_katli_kaftan", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 0, 1)})
	Props.strip_outlines(n)
	return n


## Katlanmış aşçı önlüğü: beyaz keten, bağcığı üstünde.
static func apron_model() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.28, 0.06, 0.2), Vector3.ZERO, Color("f3efe4"))
	Props.box(n, Vector3(0.3, 0.012, 0.02), Vector3(0, 0.035, -0.06), Color("c9bfa8"))
	EsyaModel.k38_el(n, "onluk_katli", Transform3D(Basis.IDENTITY, Vector3(0, -0.03, 0)))
	Props.strip_outlines(n)
	return n


## Kartvizit, yatık (yazılı yüz +Y): "buro" (mavi bant) ya da "sigorta" (Tolga'nın, kırmızı kenar)
static func card_model(tur := "sigorta") -> Node3D:
	var c := Node3D.new()
	Props.box(c, Vector3(0.09, 0.055, 0.003), Vector3.ZERO, Color("fbf8f0"), Vector3(90, 0, 0))
	if tur == "buro":
		Props.box(c, Vector3(0.09, 0.008, 0.0035), Vector3(0, 0.0005, -0.021), Color("2a4a8a"), Vector3(90, 0, 0))
	else:
		Props.box(c, Vector3(0.006, 0.055, 0.0035), Vector3(-0.042, 0.0005, 0), Color("b3262d"), Vector3(90, 0, 0))
	EsyaModel.k38_el(c, "kart_" + tur, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
	return c


## Elde tutulan çay: ince belli bardak, tabağı ve kaşığı (kök tabağın altı).
static func tea_glass() -> Node3D:
	var tea := Node3D.new()
	Props.cyl(tea, 0.05, 0.01, Vector3.ZERO, Color("f0ece4"), Vector3.ZERO, 10)
	Props.cyl(tea, 0.028, 0.08, Vector3(0, 0.045, 0), Color("a0301a"), Vector3.ZERO, 8, 0.022)
	EsyaModel.k38(tea, "esya_cay_bardagi", {"e": EsyaModel._DUZ_E, "k": Vector3(0, 1, 0)})
	tea.set_meta("kaba", true)      # dolu bardak cebe girmez (ElEsya)
	return tea


## Tüfek (fitilli el topu): ahşap kundak, demir namlu.
static func rifle_model() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.06, 0.07, 0.9), Vector3(0, 0, 0.1), Color("6a4a2a"))
	Props.cyl(n, 0.018, 0.7, Vector3(0, 0.04, -0.3), Color("3a3a40"), Vector3(90, 0, 0), 6)
	EsyaModel.k38(n, "esya_fitilli_tufek", {"e": EsyaModel._DUZ_E, "k": Vector3(0, 0, 1), "y": "merkez"})
	Props.strip_outlines(n)
	return n


## "Al şunu": veren kişi tüfeği uzatır, Tolga'nın eline geçer (tüfek elde kendiliğinden beliriyordu). Veren uzaksa
## önce yanına gelir (eşya 2 m'den uzağa uçmaz).
## model: tufek_goster'in önceden verenin eline koyduğu tüfek
static func hand_rifle(scene: Node3D, player: Player, giver: Node3D, model: Node3D = null) -> void:
	if giver == null or not is_instance_valid(giver) or not giver.is_inside_tree():
		return
	var to := player.global_position
	to.y = giver.global_position.y
	var gap := giver.global_position.distance_to(to)
	if gap > 1.6:
		var tw := scene.create_tween()
		tw.tween_property(giver, "global_position", giver.global_position.move_toward(to, gap - 1.1), 0.05 if instant() else minf(1.6, (gap - 1.1) / 1.4))
		await tw.finished
		if _gitti(scene, player) or not is_instance_valid(giver):
			return
	player.face(giver.global_position + Vector3(0, 1.4, 0))
	await take_from(scene, player, giver, model if is_instance_valid(model) else rifle_model(), "rifle", 0.6)


## "Al şunu" sözü başlarken tüfek verenin elindedir (söz bitince boş elde beliriyordu); döneni hand_rifle'a verilir
static func tufek_goster(giver: Node3D) -> Node3D:
	var rg := rig_of(giver)
	if rg == null or instant():
		return null
	var m := rifle_model()
	rg.hold_item(m, false, false)
	return m


## Büro formu: gri başlıklı, satırlı kâğıt (Form Z-1, "toprak altında kalma formu").
static func form_model() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.21, 0.29, 0.004), Vector3.ZERO, Color("f4f1ea"))
	# Başlık ve satırlar yalnız ön yüzde (+z, 1 mm): 5 mm kalınlıkta (z −0,002…+0,003) arka yüzle aynı düzlemdeydiler, arka
	# yüz de yazılı görünüyordu (12: Fatih formu doğru tutarken oyuncu satırları görüp "arkasını okuyor" sanıyordu; inceleme9)
	Props.box(n, Vector3(0.21, 0.035, 0.001), Vector3(0, 0.12, 0.0025), Color("5a6470"))
	for k in 6:
		Props.box(n, Vector3(0.16, 0.004, 0.001), Vector3(-0.01, 0.06 - k * 0.03, 0.0025), Color("8a8f98"))
	EsyaModel.k38_el(n, "form_z")
	Props.strip_outlines(n)
	return n
