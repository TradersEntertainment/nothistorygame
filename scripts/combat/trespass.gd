class_name Trespass
extends Node
## Düşman tarafına geçen oyuncu (Osmanlı bölümlerinde barikattan, gedikten, açık bir kapıdan şehre ya da surlar arasına
## giren): uyarı, içeriden savunucular bağırıp üstüne koşar; geri çıkmazsa birkaç saniyede yakalanır, kalkanlarla dövülüp
## dışarıya, güvenli yere atılır. Eskiden barikatın ardı boştu ve oyuncu şehirde dolaşabiliyordu (37o).
## Yakalama ancak bir savunucu GERÇEKTEN yetişince olur (sahibi, 26 Aralık: "bi kaç adım daha atıp ilerleyince ekran
## kararıyor bir anda"; süre dolunca kimse görünmeden kararıyordu). Yetişemeyen savunucular daha yakın, açık bir yerden
## yeniden çıkar. Güvenli yer yakınsa oyuncu kararmadan, kalkan darbesiyle geri itilir.
## Yetişen savunucu önce hamle yapar: mızrağını indirip geri çeker (HAMLE_KALK), sonra oyuncunun gideceği yere atılıp saplar (HAMLE_AT).
## Düz yürüyen, koşan, duran yakalanır; hamle kalkarken yana atılan (Boşluk + A/D, player/kacinma.gd) ellerinden kurtulur ve geri çıkabilir.
## Atılana yalnız hamledeki kanar: öbürleri gözleri ve mızraklarıyla oyuncuyu izler, uzaklaşırsa peşinden gelir.
## Kullanım: Trespass.attach(sahne, oyuncu, hud, içeride_mi, güvenli_yer, muhafız_çıkışı)
##   içeride_mi: func(p: Vector3) -> bool (boşsa byz_side); güvenli_yer: func() -> Vector3 (boşsa oyuncunun dışarıdaki
##   son sağlam yeri); muhafız_çıkışı: Vector3.INF ise oyuncunun girdiği yerin 8 m içerisi

## dovus (isteğe bağlı): func() -> bool. Savaş sürüyorsa (oyuncunun belinde kılıç varsa) yakalama yerine DÖVÜŞ olur: savunanlar
## üstüne yürür, oyuncu kılıcını çeker, kazanırsa nefes alır, daha kalabalığı gelir, yenilirse aynı güvenli yere atılır (combat/sur_nobeti.gd).
## Kullanım: Trespass.attach(…).savas(func() -> bool: return phase == "hucum")

const SurNobeti := preload("res://scripts/combat/sur_nobeti.gd")
const MizrakHamle := preload("res://scripts/npc/mizrak_hamle.gd")
const GRACE := 3.2            # uyarıdan sonra yakalanmaya kadar (sn)
const RUN := 5.2              # muhafızların koşusu (m/sn)
const HAMLE_YAKIN := 2.3      # bu kadar yaklaşan savunucu hamleye kalkar (m); öne uzanan mızrağın boyu 2,3 m
const HAMLE_DUR := 1.7        # hamle kalkarken en çok bu kadar sokulur (m): mızrağın ucu oyuncunun önünde kalır, görünür
const HAMLE_SON := 0.95       # atılış sonunda hedefe kalan (m): sap oyuncunun yanından geçer, kalkan önünde
const HAMLE_KALK := 0.45      # mızrağını indirip geri çekmesi (sn): atılmanın zamanı
const HAMLE_AT := 0.30        # öne atılışı (sn)
const HAMLE_ERIM := 1.1       # atıldığı yerin bu kadar yakınındaki tutulur (m)
const HAMLE_TOKEZ := 0.9      # boşa gidince tökezlemesi (sn)
const HAMLE_PAY := 1.5        # her kurtuluş süreye bu kadar ekler (sn), girişte en çok HAMLE_EN kez
const HAMLE_EN := 3
const SABIR := 12.0           # sayaç buna varınca yeni hamle yok, hep birden tutarlar: her hamlede atılan bile içeride 15-17 sn kalır
const HALKA := 2.15           # öbür savunucular hamle sürerken bu kadar açıkta durur (m)
const HALKA_ACIK := 3.6       # biri boşa saplarken öbürleri bu kadar yakındaysa yerinde döner, dönüş yolunu kapatmaz (kapatınca ikinci atılış tutuluyordu)
const SOKUL := 3.0            # daha uzaklaşanın peşinden bu hızla gelirler (m/sn)
const SAP_EGIM := 0.06        # öne yatan sapın aşağı eğimi (rad)
## Mızrağın duruşu (gövdeyi, sapı, elleri npc/mizrak_hamle.gd kurar): [öne yatma ağırlığı, bunun süresi (sn), geri −1 … uzanmış 1, bunun hızı (1/sn)]
const SAP := {"dik": [0.0, 0.5, -0.35, 2.0], "nobet": [1.0, 0.4, -0.35, 2.0], "geri": [1.0, 0.2, -1.0, 2.4], "ileri": [1.0, 0.1, 1.0, 13.0]}

var player: Player
var hud: Hud
var inside: Callable
var safe: Callable
var guards_from := Vector3.INF
var enabled := true
var caught := 0
var _t := -1.0
var _busy := false
var _guards: Array[Person] = []
var _home: Array[Vector3] = []
var _last_safe := Vector3.INF
var _sample := 0.0
var kurtuldu := 0             # bu girişte kaç hamleden kaçıldı
var _hamleci: Person
var _hamle := ""              # "" | "kalk" | "at" | "tokez"
var _hamle_t := 0.0
var _hamle_hedef := Vector3.INF
var _hamle_bas := Vector3.ZERO
var _hamle_atilma := 0        # hamle kalkarken oyuncunun atılma sayısı (artarsa kanmıştır)
var _yakindan := 0            # yetişemeyen savunucular kaç kez daha yakından çıktı
var _saplar := {}             # mızrağı dik olmayan savunucu → {"m": MizrakHamle, "sp": Node3D, "ne": SAP adı}
var _uyarimiz := ""               # ekrandaki uyarımızın anahtarı ("" : yok)
var _sahada := false          # görünen savunucu var
var nobet: Node               # SurNobeti (savas ile)
var _dovus := Callable()

const ITME := 11.0            # bu kadar yakındaki güvenli yere kararmadan itilir (m)


static func attach(scene: Node, p_player: Player, p_hud: Hud, p_inside := Callable(), p_safe := Callable(), from := Vector3.INF) -> Trespass:
	var t := Trespass.new()
	t.name = "Trespass"
	t.player = p_player
	t.hud = p_hud
	t.inside = p_inside if p_inside.is_valid() else Callable(Trespass, "byz_side")
	t.safe = p_safe
	t.guards_from = from
	scene.add_child(t)
	return t


## Savaş süren evrelerde yakalama yerine dövüş. opts: SurNobeti ayarları ("canli", "gorev", "dus", "zorluk", "dost"…)
func savas(p_dovus: Callable, opts := {}) -> Trespass:
	_dovus = p_dovus
	var o := {"icerde": inside, "musait": func() -> bool: return enabled and not _busy and bool(_dovus.call()), "disari": safe}
	o.merge(opts, true)
	nobet = SurNobeti.tak(get_parent() as Node3D, player, hud, o)
	return self


## Kuşatma boyunca Bizans'ın elindeki yer: surların içi (şehir) ve iki sur arası (peribolos). Dış surun önü, hendek ve
## ova dışarıdır; yerin altı (lağım tünelleri) sayılmaz.
static func byz_side(p: Vector3) -> bool:
	return p.y > -1.5 and p.z < LandWalls.OUTER_Z0 - 0.3 and p.z > World1453.TIP.z and p.x > World1453.HORN_S_X \
		and p.x < World1453.marmara_x(p.z)


func _ready() -> void:
	# Üç savunucu: kalkan ve mızrak, Bizans miğferi. Oyuncu içeri girene dek görünmez (koşarak gelir)
	for i in 3:
		var g := Person.new({"coat": [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96")][i], "pants": Color("3a3a40"), "hat": "helm",
			"mustache": i != 1, "beard": i == 0, "skin": Color("e0b08a")})
		g.set_meta("no_talk", true)
		g.set_meta("no_rally", true)
		g.visible = false
		get_parent().add_child.call_deferred(g)
		g.ready.connect(func(): g.equip("spear_shield", Color("5a2a24")), CONNECT_ONE_SHOT)
		_guards.append(g)
		_home.append(Vector3.ZERO)


func _process(delta: float) -> void:
	if not _saplar.is_empty():
		_sap_adim(delta)
	if not enabled or _busy or player == null or not is_instance_valid(player):
		if not enabled and not _busy:
			_kapat()
		return
	# Kara ara sahnede ve düelloda bakmaz: gedikte dövüşte cephe hattı oynaktır (rakibin peşinden moloz dilinin içine
	# birkaç adım girilir)
	if player.frozen or hud.is_faded() or not get_tree().get_nodes_in_group("active_duel").is_empty():
		if _hamle != "" or _uyarimiz != "":      # hamlenin ortasında söz, kararma ya da düello başladı: "yana atıl" yazısı ve hamle duruşu asılı kalıyordu
			_hamle_birak()
			_indir()
			_yaz("")
		return
	if nobet != null and (nobet.hal == "dovus" or _dovus.call()):
		_kapat()
		return
	var p := player.global_position
	var is_in: bool = inside.call(p)
	# Dışarıdaki son sağlam yer (güvenli yer verilmemişse oyuncu buraya atılır)
	_sample -= delta
	if not is_in and _sample <= 0.0 and player.is_on_floor():
		_sample = 0.5
		_last_safe = p + Vector3(0, 0.05, 0)
	if is_in:
		if _t < 0.0:
			_t = 0.0
			_alarm(p)
		elif _uyarimiz == "":          # sözün, kararmanın ardından hâlâ içeride
			_yaz("UI_TRESPASS_WARN")
		_t += delta
		var near := _hamle_adim(delta, p) if not GameState.autotest else false
		for g in _guards:
			if not is_instance_valid(g) or not g.visible or (g == _hamleci and _hamle in ["at", "tokez"]):
				continue
			var hd := _hamle_hedef if g == _hamleci and _hamle_hedef != Vector3.INF else p      # atılana hamledeki kanar, eski yere gider
			var to := hd - g.global_position
			to.y = 0.0
			var hiz := RUN
			if not GameState.autotest:
				# İnsan oyuncu: ilk yetişen hamleye kalkar, öbürleri bir adım açıkta, mızrağı önde bekler ve gözü oyuncudadır
				if _hamle == "" and to.length() < HAMLE_YAKIN and _t < SABIR:
					_hamle_kalk(g)
				if _hamle != "" and g != _hamleci:
					_sap(g, "nobet")
					g.look_target = player
					var bosa := _hamle_hedef != Vector3.INF
					if to.length() < (HALKA_ACIK if bosa else HALKA):
						continue
					if bosa:
						hiz = SOKUL
				elif _hamle != "" and to.length() < HAMLE_DUR:
					continue
			elif to.length() < 1.3:
				near = true
				continue
			# Katıların (barikat, moloz katmanı) içinden geçmez; görünen zemine basar
			var step := Unclip.free_step(g, to.normalized() * minf(hiz * delta, to.length() - 1.2))
			var np := g.global_position + step
			var fy := Unclip.floor_y(g, np, 0.9, 2.5)
			if not is_nan(fy):
				np.y = fy
			g.global_position = np
		if near:
			_catch()
		elif _t >= GRACE and _hamle == "":
			if _t < SABIR and _yakindan < 2 and _yakindan_cik(p):
				_yakindan += 1
				_t = GRACE - 1.8
			else:
				_catch()
	else:
		if _t >= 0.0:
			# Geri çıktı: uyarı kalkar, muhafızlar olduğu yerde durur
			_kes()
			if kurtuldu > 0:
				_kurtuldun()
		_send_home()


## Uyarı ve savunucuların çıkışı: verilen yerden ya da oyuncunun girdiği yerin içerisinden (katı olmayan, zemini olan)
func _alarm(p: Vector3) -> void:
	_sahada = true
	_yaz("UI_TRESPASS_WARN")
	Audio.sfx("bagir", -1.0, 1.05)
	var base := guards_from
	if base != Vector3.INF:      # verilen çıkış yeri yeni surda bir kulenin içine düşebiliyor: orada kapalı kalıp hiç gelmiyorlardı
		var by := Unclip.floor_y(player, base, 1.5, 3.0)
		if is_nan(by) or Unclip.in_solid(player, Vector3(base.x, by + 0.9, base.z), 0.3) or not _acik(Vector3(base.x, by, base.z), p):
			base = Vector3.INF
	if base == Vector3.INF:
		base = p + Vector3(0, 0, -8.0)
		for d: float in [8.0, 6.0, 4.0, 2.5]:
			var c := p + Vector3(0, 0, -d)
			var fy := Unclip.floor_y(player, c, 3.0, 4.0)
			if not is_nan(fy) and not Unclip.in_solid(player, Vector3(c.x, fy + 0.9, c.z), 0.3):
				base = Vector3(c.x, fy, c.z)
				break
	for i in _guards.size():
		var g := _guards[i]
		if not is_instance_valid(g):
			continue
		var h := base + Vector3(-1.6 + i * 1.6, 0, -1.2 * (i % 2))
		var fy := Unclip.floor_y(player, h, 1.5, 3.0)
		_home[i] = Vector3(h.x, base.y if is_nan(fy) else fy, h.z)
		g.global_position = _home[i]
		g.visible = true


## Arada duvar var mı: iki ayak noktası göğüs yüksekliğinde birbirini görüyor mu (kişiler sayılmaz)
func _acik(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, 1.1, 0), b + Vector3(0, 1.1, 0))
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["collider"] as Node).get_parent() is Person


## Savunucular oyuncuya 4-6 m'den, arada duvar olmayan ve zemini olan bir yerden yeniden çıkar (önce oyuncunun arkası)
func _yakindan_cik(p: Vector3) -> bool:
	var ark: float = atan2(player.global_transform.basis.z.x, player.global_transform.basis.z.z)
	for r: float in [5.5, 4.2]:
		for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, PI]:
			var c := p + Vector3(sin(ark + a), 0, cos(ark + a)) * r
			var fy := Unclip.floor_y(player, c, 1.6, 2.6)
			if is_nan(fy) or not inside.call(Vector3(c.x, fy, c.z)) or Unclip.in_solid(player, Vector3(c.x, fy + 0.9, c.z), 0.3):
				continue
			c.y = fy
			if not _acik(c, p):
				continue
			var yan := Vector3(cos(ark + a), 0, -sin(ark + a))
			for i in _guards.size():
				var g := _guards[i]
				if not is_instance_valid(g) or (g.visible and g.global_position.distance_to(p) < r):
					continue
				var h := c + yan * (i - 1) * 0.9
				var hy := Unclip.floor_y(player, h, 1.2, 2.0)
				g.global_position = c if is_nan(hy) or Unclip.in_solid(player, Vector3(h.x, hy + 0.9, h.z), 0.3) else Vector3(h.x, hy, h.z)
				g.visible = true
			Audio.sfx_at("bagir", c, 5.0)
			return true
	return false


## Kovalamayı bırakan muhafızlar, oyuncu uzaklaşınca ya da görmüyorken yerlerine döner (gözden çıkar)
func _send_home() -> void:
	if not _sahada:
		return
	_sahada = false
	var cam := get_viewport().get_camera_3d()
	for i in _guards.size():
		var g := _guards[i]
		if not is_instance_valid(g) or not g.visible:
			continue
		var far := g.global_position.distance_to(player.global_position) > 22.0
		if far or cam == null or not cam.is_position_in_frustum(g.global_position + Vector3(0, 1.0, 0)):
			g.global_position = _home[i]
			g.visible = false
		else:
			_sahada = true


## Ekrandaki uyarı. Boşu yalnız kendi yazımızı siler (araya giren sahnenin yazısı kalır)
func _yaz(anahtar: String) -> void:
	if anahtar == "" and (_uyarimiz == "" or hud._qte_ham != tr(_uyarimiz)):
		_uyarimiz = ""
		return
	_uyarimiz = anahtar
	hud.set_qte(tr(anahtar) if anahtar != "" else "")


## Kovalama biter: yazı, hamle ve mızraklar iner; savunucular olduğu yerde kalır
func _kes() -> void:
	_t = -1.0
	_yakindan = 0
	_yaz("")
	_hamle_birak()
	_indir()


## Mızraklar dikleşir, gözler oyuncudan ayrılır
func _indir() -> void:
	for g in _guards:
		if is_instance_valid(g):
			_sap(g, "dik")
			if g.look_target == player:
				g.look_target = null


## Kural susturuldu (enabled = false) ya da dövüş başladı: süren kovalama kesilir, savunucular görülmezken çekilir
func _kapat() -> void:
	if _t >= 0.0:
		_kes()
	_send_home()


# ---------------------------------------------------------------- savunucunun hamlesi

## Savunucunun mızrağı hangi duruşa gitsin (SAP); oraya _sap_adim götürür, hamle yarıda kesilse de sap tek karede sıçramaz
func _sap(g: Person, ne: String) -> void:
	if _saplar.has(g):
		_saplar[g]["ne"] = ne
	elif ne != "dik":
		_saplar[g] = {"m": MizrakHamle.new(1), "sp": g.find_child("Spear", true, false), "ne": ne}


func _sap_adim(delta: float) -> void:
	for g in _saplar.keys():
		if not is_instance_valid(g):
			_saplar.erase(g)
			continue
		var s: Dictionary = _saplar[g]
		var m: MizrakHamle = s["m"]
		var a: Array = SAP[s["ne"]]
		m.h = move_toward(m.h, a[2], delta * float(a[3]))
		m.k = move_toward(m.k, a[0], delta / float(a[1])) if g.visible else 0.0
		if MizrakHamle.olur(g, s["sp"]):
			m.yaz(g, s["sp"], SAP_EGIM)
		else:      # kadro modeli giyili değil: bebeğin iki sabit duruşu
			g.rig.activity = "" if m.k <= 0.0 else ("thrust_b" if m.h > 0.3 else "thrust_a")
		if m.k <= 0.0:
			_saplar.erase(g)


func _hamle_kalk(g: Person) -> void:
	_hamleci = g
	_hamle = "kalk"
	_hamle_t = 0.0
	_hamle_hedef = Vector3.INF
	_hamle_atilma = player.kacinma.sayi
	g.look_target = player
	_sap(g, "geri")
	Audio.sfx_at("bagir", g, -3.0, 1.12)
	_yaz("UI_KACIN_MUHAFIZ")


## Hamlenin bir karesi. true: oyuncu tutuldu
func _hamle_adim(delta: float, p: Vector3) -> bool:
	if _hamle == "":
		return false
	if not is_instance_valid(_hamleci) or not _hamleci.visible:
		_hamle_birak()
		return false
	_hamle_t += delta
	var g := _hamleci
	match _hamle:
		"kalk":
			# Hamle kalktıktan sonra atılan: savunucu onun eski yürüyüşüne göre gideceği yere bakakalır
			if _hamle_hedef == Vector3.INF and player.kacinma.sayi > _hamle_atilma:
				_hamle_hedef = player.kacinma.basladi + player.kacinma.onceki_hiz * HAMLE_AT
				g.look_target = null
			if _hamle_t >= HAMLE_KALK:
				if _hamle_hedef == Vector3.INF:
					_hamle_hedef = p + Vector3(player.velocity.x, 0, player.velocity.z).limit_length(RUN) * HAMLE_AT
				_hamle = "at"
				_hamle_t = 0.0
				_hamle_bas = g.global_position
				g.look_target = null
				g.face_toward(_hamle_hedef)
				_sap(g, "ileri")
				Audio.sfx_at("iska", g, 0.0, 0.9)
		"at":
			var to := _hamle_hedef - _hamle_bas
			to.y = 0.0
			var yol := to.normalized() * maxf(0.0, to.length() - HAMLE_SON) * clampf(_hamle_t / HAMLE_AT, 0.0, 1.0)
			_yurut(g, _hamle_bas + yol - g.global_position)
			var ara := Vector2(p.x - g.global_position.x, p.z - g.global_position.z).length()
			if ara < 0.75 and not player.diving():      # üstüne geldi (geri dönen); havada yanından geçen kurtulur
				return true
			if _hamle_t >= HAMLE_AT:
				var h := Vector2(p.x - _hamle_hedef.x, p.z - _hamle_hedef.z).length()
				if h <= HAMLE_ERIM and ara < HAMLE_ERIM + 0.6:
					return true
				_hamle = "tokez"
				_hamle_t = 0.0
				kurtuldu += 1
				if kurtuldu <= HAMLE_EN:
					_t = maxf(0.0, _t - HAMLE_PAY)
				if not GameState.stats.has("kacinma_ogrenildi"):
					GameState.bump_stat("kacinma_ogrenildi")
				Audio.sfx_at("zirh", g, -4.0)
				_yaz("UI_TRESPASS_WARN")
		"tokez":
			# Boşa giden mızrağın ardından bir adım daha sürüklenir, sonra doğrulup oyuncuyu arar
			var hiz := 2.0 * (1.0 - _hamle_t / 0.3)
			if hiz > 0.0 and Vector2(p.x - g.global_position.x, p.z - g.global_position.z).length() > 1.0:
				_yurut(g, (_hamle_hedef - _hamle_bas).slide(Vector3.UP).normalized() * hiz * delta)
			if _hamle_t > 0.4 and g.look_target == null:
				_sap(g, "nobet")
				g.look_target = player
			if _hamle_t >= HAMLE_TOKEZ:
				_hamle_birak()
	return false


## Hamle biter; mızrak nöbet duruşuna iner (kovalama biterse _kes dikleştirir)
func _hamle_birak() -> void:
	if is_instance_valid(_hamleci) and _saplar.has(_hamleci):
		_sap(_hamleci, "nobet")
	_hamleci = null
	_hamle = ""
	_hamle_hedef = Vector3.INF


## Katıların içinden geçmeden, görünen zemine basarak ilerletir
func _yurut(g: Person, adim: Vector3) -> void:
	adim.y = 0.0
	var np := g.global_position + Unclip.free_step(g, adim)
	var fy := Unclip.floor_y(g, np, 0.9, 2.5)
	if not is_nan(fy):
		np.y = fy
	g.global_position = np


## Kendi ayağıyla dışarı çıktı: can gitmez, kısa yazı
func _kurtuldun() -> void:
	kurtuldu = 0
	_yaz("UI_KACIN_KURTULDU")
	await get_tree().create_timer(2.0, false).timeout
	if is_inside_tree() and _t < 0.0 and not _busy and _uyarimiz == "UI_KACIN_KURTULDU":
		_yaz("")


## Yakalanma: kalkan darbesi, kararma, kart; oyuncu güvenli yere atılır (biraz yaralı)
func _catch() -> void:
	_busy = true
	caught += 1
	kurtuldu = 0
	_hamleci = null          # mızrak uzanmış kalır: ekran kararana (ya da oyuncu savrulana) dek geri sıçramaz
	_hamle = ""
	_hamle_hedef = Vector3.INF
	_yaz("")
	Audio.sfx("kilic_kalkan", -1.5, 0.93)
	Audio.sfx("darbe", -7.5, 0.90)
	Fx.trauma(0.6)
	player.frozen = true
	if GameState.autotest:
		print("TRESPASS caught=%d at=%s" % [caught, player.global_position.snapped(Vector3.ONE * 0.1)])
	var yer: Vector3 = safe.call() if safe.is_valid() else _last_safe
	if yer != Vector3.INF and player.global_position.distance_to(yer) < ITME and _acik(player.global_position, yer):
		await _it(yer)
		return
	await hud.fade_to(1.0, 0.35)
	for i in _guards.size():
		if is_instance_valid(_guards[i]):
			_guards[i].visible = false
	var to: Vector3 = safe.call() if safe.is_valid() else _last_safe
	if to != Vector3.INF:
		player.global_position = to
		player.velocity = Vector3.ZERO
	player.hurt(12.0, Vector3.INF, true)
	await hud.card([[tr("UI_TRESPASS_CAUGHT"), 24, Color("f2e6c9")]], 2.2 if not GameState.autotest else 0.3)
	hud.clear_card()
	await hud.fade_to(0.0, 0.35)
	player.frozen = false
	_kes()
	_busy = false


## Kalkan darbesi: oyuncu görerek geri savrulur (kararma yok), yazı ekranda kalır; savunucular eşikte durup kalkan tutar
func _it(yer: Vector3) -> void:
	var a := player.global_position
	var sure := clampf(a.distance_to(yer) / 9.0, 0.45, 1.1)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(player):
			var n := a.lerp(yer, k)
			var fy := Unclip.floor_y(player, n, 1.4, 3.0)
			n.y = (n.y if is_nan(fy) else fy) + sin(k * PI) * 0.35 + 0.05
			player.global_position = n, 0.0, 1.0, sure).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	player.global_position = yer
	player.velocity = Vector3.ZERO
	Audio.sfx("inis", -8.0, 0.96)
	player.hurt(12.0, Vector3.INF, true)
	player.frozen = false
	_kes()
	_yaz("UI_TRESPASS_CAUGHT")
	_busy = false
	await get_tree().create_timer(2.4 if not GameState.autotest else 0.3, false).timeout
	if _t < 0.0 and not _busy and _uyarimiz == "UI_TRESPASS_CAUGHT":
		_yaz("")
